Shader "Custom/CartoonPoolWater_URP"
{
    Properties
    {
        _ShallowColor("Shallow Water", Color) = (0.18,0.78,0.82,1)
        _DeepColor("Deep Water", Color) = (0.035,0.22,0.48,1)
        _SurfaceHighlight("Surface Highlight", Color) = (0.48,0.92,0.96,1)
        _ColorVariation("Color Variation", Range(0,1)) = 0.72
        _HighlightStrength("Highlight Strength", Range(0,1)) = 0.18
        _FoamColor("Foam", Color) = (1,1,1,1)
        _WaveScale("Wave Scale", Range(1,40)) = 13
        _WaveSpeed("Wave Speed", Range(0,3)) = 0.65
        _WaveStrength("Wave Strength", Range(0,0.15)) = 0.035
        _SecondaryWaveStrength("Secondary Wave Strength", Range(0,0.1)) = 0.018
        _WaveDetail("Wave Detail", Range(0,2)) = 0.8
        _WaveDirection("Wave Direction", Range(0,6.28318)) = 0.7
        _CausticScale("Caustic Scale", Range(1,30)) = 12
        _CausticStrength("Caustic Strength", Range(0,2)) = 0.65
        _FoamAmount("Wave Foam Amount", Range(0,1)) = 0.42
        _IntersectionFoam("Intersection Foam", Range(0,1)) = 0.8
        _Distortion("Refraction Distortion", Range(0,0.08)) = 0.018
        _Opacity("Opacity", Range(0.1,1)) = 0.96
    }
    SubShader
    {
        Tags { "RenderPipeline"="UniversalPipeline" "RenderType"="Transparent" "Queue"="Transparent" }
        Pass
        {
            Name "WaterForward"
            Tags { "LightMode"="UniversalForward" }
            Blend SrcAlpha OneMinusSrcAlpha
            ZWrite Off
            Cull Off

            HLSLPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #pragma multi_compile_fog
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/DeclareOpaqueTexture.hlsl"
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/DeclareDepthTexture.hlsl"

            CBUFFER_START(UnityPerMaterial)
            float4 _ShallowColor, _DeepColor, _SurfaceHighlight, _FoamColor;
            float _ColorVariation, _HighlightStrength;
            float _WaveScale, _WaveSpeed, _WaveStrength, _SecondaryWaveStrength, _WaveDetail, _WaveDirection;
            float _CausticScale, _CausticStrength;
            float _FoamAmount, _IntersectionFoam, _Distortion, _Opacity;
            CBUFFER_END

            struct Attributes { float4 positionOS:POSITION; float2 uv:TEXCOORD0; };
            struct Varyings { float4 positionHCS:SV_POSITION; float2 uv:TEXCOORD0; float3 positionWS:TEXCOORD1; float4 screenPos:TEXCOORD2; float fog:TEXCOORD3; };

            float hash21(float2 p) { p=frac(p*float2(123.34,456.21)); p+=dot(p,p+45.32); return frac(p.x*p.y); }
            float noise21(float2 p)
            {
                float2 i=floor(p), f=frac(p); f=f*f*(3-2*f);
                return lerp(lerp(hash21(i),hash21(i+float2(1,0)),f.x),
                            lerp(hash21(i+float2(0,1)),hash21(i+1),f.x),f.y);
            }

            // Camadas de ondas em direções diferentes para evitar movimento uniforme.
            float waveHeight(float2 p, float time)
            {
                float2 dir1=float2(cos(_WaveDirection),sin(_WaveDirection));
                float2 dir2=float2(cos(_WaveDirection+1.35),sin(_WaveDirection+1.35));
                float2 dir3=float2(cos(_WaveDirection-0.9),sin(_WaveDirection-0.9));
                float f=_WaveScale*0.12;
                float a=sin(dot(p,dir1)*f+time)*_WaveStrength;
                float b=sin(dot(p,dir2)*f*1.75-time*1.27)*_SecondaryWaveStrength;
                float c=sin(dot(p,dir3)*f*2.6+time*0.73)*(_SecondaryWaveStrength*0.42);
                return a+b+c;
            }

            Varyings vert(Attributes v)
            {
                Varyings o;
                float3 p=v.positionOS.xyz;
                float t=_Time.y*_WaveSpeed;
                p.y+=waveHeight(p.xz,t);
                VertexPositionInputs pos=GetVertexPositionInputs(p);
                o.positionHCS=pos.positionCS; o.positionWS=pos.positionWS; o.uv=v.uv;
                o.screenPos=ComputeScreenPos(pos.positionCS); o.fog=ComputeFogFactor(pos.positionCS.z);
                return o;
            }
            half4 frag(Varyings i):SV_Target
            {
                float2 uv=i.uv;
                float t=_Time.y*_WaveSpeed;
                float2 dir1=float2(cos(_WaveDirection),sin(_WaveDirection));
                float2 dir2=float2(cos(_WaveDirection+1.35),sin(_WaveDirection+1.35));
                float2 waveUV=uv*_WaveScale;
                float waveA=sin(dot(waveUV,dir1)*0.72+t);
                float waveB=sin(dot(waveUV,dir2)*1.18-t*1.27);
                float waveC=sin(dot(waveUV,float2(-dir1.y,dir1.x))*1.65+t*0.73);
                float waveSignal=waveA*0.52+waveB*0.31+waveC*0.17;
                float ripple=waveSignal*0.5+0.5;

                float n1=noise21(uv*_WaveScale+float2(t*0.22,-t*0.13));
                float n2=noise21(uv*_WaveScale*1.8+float2(-t*0.17,t*0.21));

                // Etapa 2: gradiente de profundidade estilizado e variação suave de cor.
                float depthMask=saturate((uv.y*0.72+0.18)+(n1-0.5)*0.22);
                float colorPattern=saturate((n1*0.55+n2*0.30+ripple*0.15-0.5)*_ColorVariation+depthMask);
                float3 water=lerp(_DeepColor.rgb,_ShallowColor.rgb,colorPattern);
                float surfaceMask=pow(saturate(ripple*0.72+n2*0.28),5.0)*_HighlightStrength;
                water=lerp(water,_SurfaceHighlight.rgb,surfaceMask);

                float2 screenUV=i.screenPos.xy/max(i.screenPos.w,0.0001);
                float2 distortion=float2(n1-n2, n2-n1)*_Distortion;
                float3 scene=SampleSceneColor(saturate(screenUV+distortion));
                float sceneDepth=LinearEyeDepth(SampleSceneDepth(saturate(screenUV)),_ZBufferParams);
                float surfaceDepth=LinearEyeDepth(i.screenPos.z/max(i.screenPos.w,0.0001),_ZBufferParams);
                float depthGap=max(0,sceneDepth-surfaceDepth);
                float contact=1-smoothstep(0.015,0.22,depthGap);

                float ca1=noise21(uv*_CausticScale+float2(t*0.25,-t*0.18));
                float ca2=noise21(uv*_CausticScale*1.7+float2(-t*0.2,t*0.27));
                float caustic=pow(saturate(1-abs(ca1-ca2)*3.2),5)*_CausticStrength;

                float crest=pow(saturate(abs(ripple-0.5)*2.0),5);
                float foam=saturate((crest-0.55)*3.0)*_FoamAmount;
                foam=max(foam,contact*_IntersectionFoam);

                float3 col=lerp(water,scene,0.16);
                col+=caustic*float3(0.42,0.75,0.9);
                col=lerp(col,_FoamColor.rgb,saturate(foam));
                col=MixFog(col,i.fog);
                return half4(col,_Opacity);
            }
            ENDHLSL
        }
    }
    FallBack Off
}