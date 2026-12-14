using UnityEngine;

public static class AguitaSceneBootstrap
{
    [RuntimeInitializeOnLoadMethod(RuntimeInitializeLoadType.AfterSceneLoad)]
    static void BuildScene()
    {
        if (GameObject.Find("AGUITA - Pool Demo") != null) return;

        var root = new GameObject("AGUITA - Pool Demo");
        var waterShader = Shader.Find("Custom/CartoonPoolWater_URP");
        var waterMat = waterShader != null ? new Material(waterShader) : MakeMaterial("Water Fallback", new Color(0.08f, 0.55f, 0.78f));

        var camera = Camera.main;
        if (camera == null) camera = Object.FindFirstObjectByType<Camera>();
        if (camera != null)
        {
            camera.transform.position = new Vector3(7.6f, 8.5f, -9.5f);
            camera.transform.LookAt(new Vector3(0, 0.2f, 0));
            camera.orthographic = true;
            camera.orthographicSize = 6.4f;
            camera.clearFlags = CameraClearFlags.SolidColor;
            camera.backgroundColor = new Color(0.94f, 0.69f, 0.42f);
        }

        var light = Object.FindFirstObjectByType<Light>();
        if (light == null)
        {
            var lightObject = new GameObject("Soft Sun");
            light = lightObject.AddComponent<Light>();
            light.type = LightType.Directional;
            lightObject.transform.rotation = Quaternion.Euler(48, -32, 0);
        }
        light.intensity = 1.25f;

        var ground = GameObject.CreatePrimitive(PrimitiveType.Plane);
        ground.name = "Warm Sand Ground";
        ground.transform.SetParent(root.transform);
        ground.transform.position = new Vector3(0, -0.3f, 0);
        ground.transform.localScale = new Vector3(2.3f, 1, 2.3f);
        ground.GetComponent<Renderer>().material = MakeMaterial("Sand", new Color(0.86f, 0.59f, 0.32f));

        var rim = GameObject.CreatePrimitive(PrimitiveType.Cylinder);
        rim.name = "Ivory Pool Rim";
        rim.transform.SetParent(root.transform);
        rim.transform.position = new Vector3(0, 0.02f, 0);
        rim.transform.localScale = new Vector3(8.2f, 0.16f, 8.2f);
        rim.GetComponent<Renderer>().material = MakeMaterial("Pool Rim", new Color(0.96f, 0.94f, 0.84f));

        var basin = GameObject.CreatePrimitive(PrimitiveType.Cylinder);
        basin.name = "Blue Pool Basin";
        basin.transform.SetParent(root.transform);
        basin.transform.position = new Vector3(0, -0.12f, 0);
        basin.transform.localScale = new Vector3(7.95f, 0.16f, 7.95f);
        basin.GetComponent<Renderer>().material = MakeMaterial("Basin", new Color(0.16f, 0.42f, 0.66f));

        var water = new GameObject("Cartoon Water Surface");
        water.transform.SetParent(root.transform);
        water.transform.position = new Vector3(0, 0.14f, 0);
        var filter = water.AddComponent<MeshFilter>();
        filter.sharedMesh = CreateGrid(100, 7.8f);
        var renderer = water.AddComponent<MeshRenderer>();
        renderer.sharedMaterial = waterMat;

        MakePrimitive(root.transform, PrimitiveType.Cube, "Floating Wooden Object",
            new Vector3(1.0f, 0.38f, 0.55f), new Vector3(1.65f, 0.24f, 1.15f),
            new Color(0.62f, 0.34f, 0.12f), Quaternion.Euler(0, 24, 0));
        MakePrimitive(root.transform, PrimitiveType.Sphere, "Rock 1",
            new Vector3(2.7f, 0.42f, -2.7f), new Vector3(0.85f, 1.0f, 0.75f),
            new Color(0.43f, 0.43f, 0.45f), Quaternion.Euler(12, 25, 18));
        MakePrimitive(root.transform, PrimitiveType.Sphere, "Rock 2",
            new Vector3(3.35f, 0.34f, -2.4f), new Vector3(0.9f, 0.72f, 0.75f),
            new Color(0.52f, 0.50f, 0.48f), Quaternion.Euler(8, 15, 22));

        CreateLifebuoy(root.transform);
        RenderSettings.ambientLight = new Color(0.72f, 0.76f, 0.82f);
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
        var mesh = new Mesh { name = "Subdivided Water Grid" };
        mesh.vertices = vertices; mesh.uv = uv; mesh.triangles = triangles;
        mesh.RecalculateNormals(); mesh.RecalculateBounds();
        return mesh;
    }

    static void CreateLifebuoy(Transform parent)
    {
        var center = new Vector3(-1.25f, 0.32f, -0.8f);
        for (int i = 0; i < 12; i++)
        {
            float a = i * Mathf.PI * 2f / 12f;
            var part = GameObject.CreatePrimitive(PrimitiveType.Sphere);
            part.name = "Lifebuoy Segment";
            part.transform.SetParent(parent);
            part.transform.position = center + new Vector3(Mathf.Cos(a) * 0.68f, 0, Mathf.Sin(a) * 0.68f);
            part.transform.localScale = new Vector3(0.48f, 0.2f, 0.48f);
            part.GetComponent<Renderer>().material = MakeMaterial("Lifebuoy", i % 3 == 0 ? new Color(0.9f,0.12f,0.1f) : Color.white);
        }
    }

    static void MakePrimitive(Transform parent, PrimitiveType type, string name, Vector3 position,
        Vector3 scale, Color color, Quaternion rotation)
    {
        var obj = GameObject.CreatePrimitive(type);
        obj.name = name; obj.transform.SetParent(parent);
        obj.transform.position = position; obj.transform.localScale = scale; obj.transform.rotation = rotation;
        obj.GetComponent<Renderer>().material = MakeMaterial(name + " Material", color);
    }

    static Material MakeMaterial(string name, Color color)
    {
        var shader = Shader.Find("Universal Render Pipeline/Lit");
        if (shader == null) shader = Shader.Find("Standard");
        var material = new Material(shader) { name = name, color = color };
        return material;
    }
}