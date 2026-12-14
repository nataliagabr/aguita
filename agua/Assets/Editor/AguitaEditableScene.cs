using UnityEditor;
using UnityEditor.SceneManagement;
using UnityEngine;
using UnityEngine.SceneManagement;
using System.IO;

public static class AguitaEditableScene
{
    const string RootName = "AGUITA - Pool Demo";
    const string AssetFolder = "Assets/AguitaGenerated";

    [MenuItem("Aguita/Build Editable Pool Scene")]
    public static void Build()
    {
        EnsureFolder("Assets", "AguitaGenerated");
        EnsureFolder(AssetFolder, "Materials");
        EnsureFolder(AssetFolder, "Meshes");

        var old = GameObject.Find(RootName);
        if (old != null) Undo.DestroyObjectImmediate(old);

        var root = new GameObject(RootName);
        Undo.RegisterCreatedObjectUndo(root, "Build Aguita Pool");

        var groundMat = MaterialAsset("Sand", new Color(0.86f, 0.59f, 0.32f));
        var rimMat = MaterialAsset("Pool Rim", new Color(0.96f, 0.94f, 0.84f));
        var basinMat = MaterialAsset("Pool Basin", new Color(0.16f, 0.42f, 0.66f));
        var woodMat = MaterialAsset("Wood", new Color(0.62f, 0.34f, 0.12f));
        var rockMat = MaterialAsset("Rock", new Color(0.46f, 0.45f, 0.44f));
        var redMat = MaterialAsset("Lifebuoy Red", new Color(0.9f, 0.12f, 0.1f));
        var whiteMat = MaterialAsset("Lifebuoy White", Color.white);
        var waterMat = WaterMaterial();

        var environment = Group("Environment", root.transform);
        var pool = Group("Pool", root.transform);
        var props = Group("Props", root.transform);

        var ground = GameObject.CreatePrimitive(PrimitiveType.Plane);
        Setup(ground, "Ground - Sand", environment.transform, new Vector3(0, -0.34f, 0), new Vector3(5f, 1, 5f), groundMat);

        var rim = GameObject.CreatePrimitive(PrimitiveType.Cylinder);
        Setup(rim, "Pool Rim - Editable", pool.transform, new Vector3(0, 0.02f, 0), new Vector3(13.4f, 0.16f, 13.4f), rimMat);

        var basin = GameObject.CreatePrimitive(PrimitiveType.Cylinder);
        Setup(basin, "Pool Basin", pool.transform, new Vector3(0, -0.12f, 0), new Vector3(13.1f, 0.16f, 13.1f), basinMat);

        var water = new GameObject("Water Surface - 12 x 12");
        Undo.RegisterCreatedObjectUndo(water, "Create Water Surface");
        water.transform.SetParent(pool.transform);
        water.transform.position = new Vector3(0, 0.14f, 0);
        var filter = Undo.AddComponent<MeshFilter>(water);
        var mesh = CreateGrid(160, 12.6f);
        const string meshPath = AssetFolder + "/Meshes/WaterGrid.asset";
        if (AssetDatabase.LoadAssetAtPath<Mesh>(meshPath) != null) AssetDatabase.DeleteAsset(meshPath);
        AssetDatabase.CreateAsset(mesh, meshPath);
        filter.sharedMesh = AssetDatabase.LoadAssetAtPath<Mesh>(meshPath);
        var waterRenderer = Undo.AddComponent<MeshRenderer>(water);
        waterRenderer.sharedMaterial = waterMat;

        MakePrimitive(props.transform, PrimitiveType.Cube, "Floating Wooden Object",
            new Vector3(1.4f, 0.38f, 0.65f), new Vector3(2.0f, 0.28f, 1.3f), woodMat, Quaternion.Euler(0, 24, 0));
        MakePrimitive(props.transform, PrimitiveType.Sphere, "Rock 1",
            new Vector3(4.6f, 0.42f, -4.5f), new Vector3(1.0f, 1.1f, 0.9f), rockMat, Quaternion.Euler(12, 25, 18));
        MakePrimitive(props.transform, PrimitiveType.Sphere, "Rock 2",
            new Vector3(5.2f, 0.34f, -3.8f), new Vector3(1.0f, 0.78f, 0.85f), rockMat, Quaternion.Euler(8, 15, 22));
        CreateLifebuoy(props.transform, redMat, whiteMat);

        var camera = Camera.main;
        if (camera == null) camera = Object.FindFirstObjectByType<Camera>();
        if (camera != null)
        {
            Undo.RecordObject(camera.transform, "Position Pool Camera");
            camera.transform.position = new Vector3(12.0f, 13.0f, -15.0f);
            camera.transform.LookAt(new Vector3(0, 0.2f, 0));
            Undo.RecordObject(camera, "Set Pool Camera");
            camera.orthographic = true;
            camera.orthographicSize = 10.5f;
            camera.clearFlags = CameraClearFlags.SolidColor;
            camera.backgroundColor = new Color(0.94f, 0.69f, 0.42f);
            EditorUtility.SetDirty(camera);
        }

        var light = Object.FindFirstObjectByType<Light>();
        if (light != null)
        {
            Undo.RecordObject(light, "Set Pool Lighting");
            light.intensity = 1.25f;
            light.transform.rotation = Quaternion.Euler(48, -32, 0);
            EditorUtility.SetDirty(light);
        }

        Selection.activeGameObject = root;
        EditorSceneManager.MarkSceneDirty(SceneManager.GetActiveScene());
        AssetDatabase.SaveAssets();
        Debug.Log("Aguita: cena criada na Hierarchy. Todos os objetos podem ser editados no modo Scene.");
    }

    static GameObject Group(string name, Transform parent)
    {
        var go = new GameObject(name);
        Undo.RegisterCreatedObjectUndo(go, "Create " + name);
        go.transform.SetParent(parent);
        return go;
    }

    static void Setup(GameObject go, string name, Transform parent, Vector3 pos, Vector3 scale, Material mat)
    {
        Undo.RegisterCreatedObjectUndo(go, "Create " + name);
        go.name = name;
        go.transform.SetParent(parent);
        go.transform.position = pos;
        go.transform.localScale = scale;
        go.GetComponent<Renderer>().sharedMaterial = mat;
    }

    static void MakePrimitive(Transform parent, PrimitiveType type, string name, Vector3 position,
        Vector3 scale, Material material, Quaternion rotation)
    {
        var go = GameObject.CreatePrimitive(type);
        Setup(go, name, parent, position, scale, material);
        go.transform.rotation = rotation;
    }

    static void CreateLifebuoy(Transform parent, Material red, Material white)
    {
        var group = Group("Lifebuoy - 12 Segments", parent);
        var center = new Vector3(-2.0f, 0.34f, -1.3f);
        for (int i = 0; i < 12; i++)
        {
            float a = i * Mathf.PI * 2f / 12f;
            var part = GameObject.CreatePrimitive(PrimitiveType.Sphere);
            Setup(part, "Segment " + (i + 1).ToString("00"), group.transform,
                center + new Vector3(Mathf.Cos(a) * 0.82f, 0, Mathf.Sin(a) * 0.82f),
                new Vector3(0.55f, 0.22f, 0.55f), i % 3 == 0 ? red : white);
        }
    }

    static Mesh CreateGrid(int subdivisions, float size)
    {
        int side = subdivisions + 1;
        var vertices = new Vector3[side * side];
        var uv = new Vector2[vertices.Length];
        var triangles = new int[subdivisions * subdivisions * 6];
        for (int z = 0; z < side; z++)
        for (int x = 0; x < side; x++)
        {
            int i = z * side + x;
            float u = x / (float)subdivisions;
            float v = z / (float)subdivisions;
            vertices[i] = new Vector3((u - 0.5f) * size, 0, (v - 0.5f) * size);
            uv[i] = new Vector2(u, v);
        }
        int t = 0;
        for (int z = 0; z < subdivisions; z++)
        for (int x = 0; x < subdivisions; x++)
        {
            int i = z * side + x;
            triangles[t++] = i; triangles[t++] = i + side; triangles[t++] = i + 1;
            triangles[t++] = i + 1; triangles[t++] = i + side; triangles[t++] = i + side + 1;
        }
        var mesh = new Mesh { name = "Water Grid 160x160" };
        mesh.indexFormat = UnityEngine.Rendering.IndexFormat.UInt32;
        mesh.vertices = vertices; mesh.uv = uv; mesh.triangles = triangles;
        mesh.RecalculateNormals(); mesh.RecalculateBounds();
        return mesh;
    }

    static Material WaterMaterial()
    {
        var shader = Shader.Find("Custom/CartoonPoolWater_URP");
        if (shader == null) shader = Shader.Find("Universal Render Pipeline/Lit");
        var mat = new Material(shader) { name = "Cartoon Water" };
        mat.color = new Color(0.08f, 0.55f, 0.78f);
        const string path = AssetFolder + "/Materials/CartoonWater.mat";
        AssetDatabase.DeleteAsset(path);
        AssetDatabase.CreateAsset(mat, path);
        return AssetDatabase.LoadAssetAtPath<Material>(path);
    }

    static Material MaterialAsset(string name, Color color)
    {
        var shader = Shader.Find("Universal Render Pipeline/Lit");
        if (shader == null) shader = Shader.Find("Standard");
        var mat = new Material(shader) { name = name, color = color };
        string safe = name.Replace(" ", "");
        string path = AssetFolder + "/Materials/" + safe + ".mat";
        AssetDatabase.DeleteAsset(path);
        AssetDatabase.CreateAsset(mat, path);
        return AssetDatabase.LoadAssetAtPath<Material>(path);
    }

    static void EnsureFolder(string parent, string child)
    {
        string path = parent + "/" + child;
        if (!AssetDatabase.IsValidFolder(path)) AssetDatabase.CreateFolder(parent, child);
    }
}
