using UnityEngine;
using UnityEngine.Rendering;

public class PoolDemoBuilder : MonoBehaviour
{
    [Header("Scene look")]
    public Material waterMaterial;
    public Color sandColor = new Color(0.86f, 0.59f, 0.32f);
    public Color poolRimColor = new Color(0.96f, 0.94f, 0.84f);

    void Start()
    {
        if (FindObjectOfType<Camera>() == null) CreateCamera();
        RenderSettings.ambientLight = new Color(0.72f, 0.76f, 0.82f);
        RenderSettings.fog = false;
        CreateLight();
        CreateGround();
        CreatePool();
        CreateProps();
    }

    void CreateCamera()
    {
        var go = new GameObject("Main Camera");
        var cam = go.AddComponent<Camera>();
        go.tag = "MainCamera";
        go.transform.position = new Vector3(7.6f, 8.5f, -9.5f);
        go.transform.LookAt(new Vector3(0, 0.3f, 0));
        cam.orthographic = true;
        cam.orthographicSize = 6.4f;
        cam.clearFlags = CameraClearFlags.SolidColor;
        cam.backgroundColor = new Color(0.94f,0.69f,0.42f);
        cam.allowHDR = true;
        cam.allowMSAA = true;
    }

    void CreateLight()
    {
        var go = new GameObject("Soft Sun");
        var light = go.AddComponent<Light>();
        light.type = LightType.Directional;
        light.intensity = 1.25f;
        go.transform.rotation = Quaternion.Euler(48,-32,0);
    }

    void CreateGround()
    {
        var ground = GameObject.CreatePrimitive(PrimitiveType.Plane);
        ground.name = "Warm Sand Ground";
        ground.transform.position = new Vector3(0,-0.28f,0);
        ground.transform.localScale = new Vector3(2.3f,1,2.3f);
        ground.GetComponent<Renderer>().material = MakeMat("Sand",sandColor,0.05f);
    }

    void CreatePool()
    {
        var rim = GameObject.CreatePrimitive(PrimitiveType.Cylinder);
        rim.name = "Ivory Pool Rim";
        rim.transform.position = new Vector3(0,0.02f,0);
        rim.transform.localScale = new Vector3(8.2f,0.16f,8.2f);
        rim.GetComponent<Renderer>().material = MakeMat("Pool Rim",poolRimColor,0.1f);

        var basin = GameObject.CreatePrimitive(PrimitiveType.Cylinder);
        basin.name = "Blue Pool Basin";
        basin.transform.position = new Vector3(0,-0.12f,0);
        basin.transform.localScale = new Vector3(7.95f,0.16f,7.95f);
        basin.GetComponent<Renderer>().material = MakeMat("Basin",new Color(0.16f,0.42f,0.66f),0.2f);

        var water = GameObject.CreatePrimitive(PrimitiveType.Cylinder);
        water.name = "PROCEDURAL WATER - assign CartoonPoolWater shader";
        water.transform.position = new Vector3(0,0.13f,0);
        water.transform.localScale = new Vector3(7.82f,0.035f,7.82f);
        var mr = water.GetComponent<MeshRenderer>();
        if (waterMaterial != null) mr.material = waterMaterial;
        else mr.material = MakeMat("Temporary Water",new Color(0.1f,0.55f,0.8f),0.75f);
        water.GetComponent<Collider>().enabled = false;
    }

    void CreateProps()
    {
        Vector3 ringCenter = new Vector3(-1.25f,0.32f,-0.8f);
        for(int s=0;s<12;s++)
        {
            float a=(s/12f)*Mathf.PI*2;
            var seg=GameObject.CreatePrimitive(PrimitiveType.Sphere);
            seg.name="Lifebuoy segment";
            seg.transform.position=ringCenter+new Vector3(Mathf.Cos(a)*0.68f,0,Mathf.Sin(a)*0.68f);
            seg.transform.localScale=new Vector3(0.48f,0.20f,0.48f);
            seg.GetComponent<Renderer>().material=MakeMat("Lifebuoy "+s,(s%3==0)?Color.red:Color.white,0.25f);
        }
        var hole=GameObject.CreatePrimitive(PrimitiveType.Cylinder);
        hole.name="Lifebuoy center shadow";
        hole.transform.position=ringCenter+Vector3.down*0.09f;
        hole.transform.localScale=new Vector3(0.63f,0.015f,0.63f);
        hole.GetComponent<Renderer>().material=MakeMat("Ring center",new Color(0.08f,0.28f,0.5f),0.1f);
        hole.GetComponent<Collider>().enabled=false;

        var raft=GameObject.CreatePrimitive(PrimitiveType.Cube);
        raft.name="Floating wooden object";
        raft.transform.position=new Vector3(1.0f,0.39f,0.55f);
        raft.transform.rotation=Quaternion.Euler(0,24,0);
        raft.transform.localScale=new Vector3(1.65f,0.24f,1.15f);
        raft.GetComponent<Renderer>().material=MakeMat("Warm wood",new Color(0.62f,0.34f,0.12f),0.12f);

        CreateRock(new Vector3(2.7f,0.42f,-2.7f),new Vector3(0.85f,1.35f,0.75f));
        CreateRock(new Vector3(3.35f,0.34f,-2.4f),new Vector3(0.9f,0.72f,0.75f));
    }

    void CreateRock(Vector3 p, Vector3 scale)
    {
        var r=GameObject.CreatePrimitive(PrimitiveType.Cube);
        r.name="Low-poly gray rock";
        r.transform.position=p; r.transform.localScale=scale;
        r.transform.rotation=Quaternion.Euler(12,25,18);
        r.GetComponent<Renderer>().material=MakeMat("Rock",new Color(0.43f,0.43f,0.45f),0.15f);
    }

    Material MakeMat(string n, Color c, float smooth)
    {
        Shader s=Shader.Find("Universal Render Pipeline/Lit");
        if(s==null) s=Shader.Find("Standard");
        var m=new Material(s); m.name=n; m.color=c;
        if(m.HasProperty("_Smoothness")) m.SetFloat("_Smoothness",smooth);
        return m;
    }
}