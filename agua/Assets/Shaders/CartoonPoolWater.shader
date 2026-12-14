Shader "Custom/CartoonPoolWater_URP"
{
    Properties
    {
        _ShallowColor("Shallow Water", Color) = (0.18,0.78,0.82,1)
        _DeepColor("Deep Water", Color) = (0.035,0.22,0.48,1)
        _SurfaceHighlight("Surface Highlight", Color) = (0.48,0.92,0.96,1)
        _ColorVariation("Color Variation", Range(0,1)) = 0.72
        _HighlightStrength("Highlight Strength", Range(0,1)) = 0.18
        _FoamColor("Foam Highlight", Color) = (1,1,1,1)
        _FoamShadowColor("Foam Shadow", Color) = (0.62,0.88,0.91,1)
        _FoamAmount("Wave Foam Amount", Range(0,1)) = 0.55
        _FoamThreshold("Foam Crest Threshold", Range(0,0.95)) = 0.48
        _FoamSoftness("Foam Edge Softness", Range(0.01,0.5)) = 0.16
        _FoamTextureScale("Foam Texture Scale", Range(2,60)) = 26
        _FoamBreakup("Foam Texture Breakup", Range(0,1)) = 0.58
        _FoamSpeed("Foam Drift Speed", Range(0,2)) = 0.32
        _WaveScale("Wave Scale", Range(1,40)) = 13
        _WaveSpeed("Wave Speed", Range(0,3)) = 0.65
        _WaveStrength("Wave Strength", Range(0,0.15)) = 0.035
        _SecondaryWaveStrength("Secondary Wave Strength", Range(0,0.1)) = 0.018
        _WaveDetail("Wave Detail", Range(0,2)) = 0.8
        _WaveDirection("Wave Direction", Range(0,6.28318)) = 0.7
        _CausticScale("Caustic Scale", Range(1,30)) = 12
        _CausticStrength("Caustic Strength", Range(0,2)) = 0.65
        _CausticSpeed("Caustic Speed", Range(0,3)) = 0.55
        _CausticWidth("Caustic Line Width", Range(0.01,0.3)) = 0.075
        _CausticSoftness("Caustic Softness", Range(0.01,0.4)) = 0.12
        _CausticColor("Caustic Light Color", Color) = (0.48,0.88,1,1)
        _IntersectionFoam("Intersection Foam Amount", Range(0,1)) = 1
        _ContactFoamColor("Contact Foam Color", Color) = (0.88,0.98,1,1)
        _ContactFoamWidth("Contact Foam Edge Width", Range(0.005,0.15)) = 0.018
        _ContactFoamSoftness("Contact Foam Edge Softness", Range(0.005,0.2)) = 0.055
        _ContactFoamDepth("Contact Foam Depth Range", Range(0.05,3)) = 1.5
        _ContactFoamTextureScale("Contact Foam Texture Scale", Range(2,80)) = 26
        _ContactFoamBreakup("Contact Foam Breakup", Range(0,1)) = 0.62
        _ContactFoamSpeed("Contact Foam Drift Speed", Range(0,2)) = 0.28
        _Distortion("Refraction Distortion", Range(0,0.08)) = 0.018
        _RefractionStrength("Refraction Strength", Range(0,1)) = 0.72
        _RefractionDetail("Refraction Texture Detail", Range(1,50)) = 22
        _RefractionTint("Underwater Color Tint", Color) = (0.32,0.78,0.88,1)
        _RefractionTintStrength("Tint Strength", Range(0,1)) = 0.22
        _RefractionDepthFade("Depth Fade", Range(0.1,5)) = 1.4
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
            float4 _ShallowColor, _DeepColor, _SurfaceHighlight, _FoamColor, _FoamShadowColor;
            float _ColorVariation, _HighlightStrength;
            float _WaveScale, _WaveSpeed, _WaveStrength, _SecondaryWaveStrength, _WaveDetail, _WaveDirection;
            float4 _CausticColor;
            float _CausticScale, _CausticStrength, _CausticSpeed, _CausticWidth, _CausticSoftness;
            float4 _RefractionTint, _ContactFoamColor;
            float _ContactFoamWidth, _ContactFoamSoftness, _ContactFoamDepth;
            float _ContactFoamTextureScale, _ContactFoamBreakup, _ContactFoamSpeed;
            float _FoamAmount, _FoamThreshold, _FoamSoftness, _FoamTextureScale, _FoamBreakup, _FoamSpeed;
            float _IntersectionFoam, _Distortion, _Opacity;
            float _RefractionStrength, _RefractionDetail, _RefractionTintStrength, _RefractionDepthFade;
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

            // Rede de caustics procedural: bordas entre células de Voronoi animadas.
            // O resultado cria linhas de luz irregulares, em vez de manchas de ruído.
            float causticNetwork(float2 p, float time)
            {
                float2 cell = floor(p);
                float2 local = frac(p);
                float nearest = 10.0;
                float secondNearest = 10.0;

                [unroll]
                for (int y = -1; y <= 1; y++)
                {
                    [unroll]
                    for (int x = -1; x <= 1; x++)
                    {
                        float2 neighbor = float2(x, y);
                        float2 id = cell + neighbor;
                        float2 randomPoint = float2(
                            hash21(id + 17.13),
                            hash21(id + 43.71)
                        );
                        float2 drift = 0.12 * float2(
                            sin(time + hash21(id + 5.2) * 6.2831),
                            cos(time * 0.83 + hash21(id + 9.8) * 6.2831)
                        );
                        float distanceToPoint = length(neighbor + randomPoint + drift - local);

                        if (distanceToPoint < nearest)
                        {
                            secondNearest = nearest;
                            nearest = distanceToPoint;
                        }
                        else if (distanceToPoint < secondNearest)
                        {
                            secondNearest = distanceToPoint;
                        }
                    }
                }

                float edge = secondNearest - nearest;
                float lines = 1.0 - smoothstep(_CausticWidth,
                                               _CausticWidth + _CausticSoftness,
                                               edge);
                return pow(saturate(lines), 2.2);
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

                // Textura procedural em camadas: pequenas ondulações que quebram a imagem
                // vista através da água, sem depender de arquivos de imagem externos.
                float refractionNoiseA = noise21(uv * _RefractionDetail + float2(t * 0.31, -t * 0.22));
                float refractionNoiseB = noise21(uv * (_RefractionDetail * 1.73) + float2(-t * 0.19, t * 0.27));
                float2 refractionPattern = float2(
                    (refractionNoiseA - 0.5) + (refractionNoiseB - 0.5) * 0.45,
                    (refractionNoiseB - 0.5) - (refractionNoiseA - 0.5) * 0.45
                );
                float2 distortion = refractionPattern * _Distortion;

                float rawSceneDepth = SampleSceneDepth(saturate(screenUV));
                float sceneDepth = LinearEyeDepth(rawSceneDepth, _ZBufferParams);
                float surfaceDepth = LinearEyeDepth(i.screenPos.z/max(i.screenPos.w,0.0001), _ZBufferParams);
                float depthGap = max(0, sceneDepth - surfaceDepth);
                float depthVisibility = saturate(depthGap / max(_RefractionDepthFade, 0.001));

                float3 sceneStraight = SampleSceneColor(saturate(screenUV));
                float3 sceneBentA = SampleSceneColor(saturate(screenUV + distortion));
                float3 sceneBentB = SampleSceneColor(saturate(screenUV - distortion * 0.65));
                float3 sceneBent = lerp(sceneBentA, sceneBentB, 0.35);
                float refractionMask = saturate(_RefractionStrength * depthVisibility);
                float3 refractedScene = lerp(sceneStraight, sceneBent, refractionMask);
                refractedScene = lerp(refractedScene, refractedScene * _RefractionTint.rgb, _RefractionTintStrength * depthVisibility);

                // Espuma de arrebentacao no contato com objetos.
                // Procuramos silhuetas proximas em varias direcoes e distancias.
                // A largura acompanha a resolucao; o ruido animado quebra a faixa
                // em linguas e pequenas manchas, como espuma chegando na areia.
                float2 px = 1.0 / _ScreenParams.xy;
                float maxFoamRadius = clamp(_ContactFoamWidth * _ScreenParams.y, 6.0, 30.0);
                float2 contactDirs[8] = {
                    float2(1,0), float2(-1,0), float2(0,1), float2(0,-1),
                    normalize(float2(1,1)), normalize(float2(-1,1)),
                    normalize(float2(1,-1)), normalize(float2(-1,-1))
                };
                float nearestContactEdge = 1000.0;
                [unroll]
                for (int d = 0; d < 8; d++)
                {
                    [unroll]
                    for (int r = 0; r < 3; r++)
                    {
                        float radius = maxFoamRadius * (0.34 + 0.33 * r);
                        float2 sampleUV = saturate(screenUV + contactDirs[d] * px * radius);
                        float sampleDepthRaw = SampleSceneDepth(sampleUV);
                        float sampleEyeDepth = LinearEyeDepth(sampleDepthRaw, _ZBufferParams);
                        float surfaceDelta = abs(sampleEyeDepth - surfaceDepth);
                        float silhouetteDelta = abs(sampleEyeDepth - sceneDepth);

                        // O vizinho precisa ser uma silhueta de objeto proxima
                        // do nivel da agua, nao apenas o fundo da piscina.
                        float nearWaterline = 1.0 - smoothstep(0.04, _ContactFoamDepth, surfaceDelta);
                        float isObjectEdge = smoothstep(0.035, 0.16, silhouetteDelta);
                        if (nearWaterline * isObjectEdge > 0.18)
                            nearestContactEdge = min(nearestContactEdge, radius);
                    }
                }

                float contactBand = 1.0 - smoothstep(maxFoamRadius * 0.30,
                                                     maxFoamRadius,
                                                     nearestContactEdge);
                float contactTime = _Time.y * _ContactFoamSpeed;
                float2 contactUV = uv * _ContactFoamTextureScale;
                float contactNoiseA = noise21(contactUV + float2(contactTime * 0.42, -contactTime * 0.28));
                float contactNoiseB = noise21(contactUV * 1.85 + float2(-contactTime * 0.24, contactTime * 0.31));
                float contactNoiseC = noise21(contactUV * 0.62 + float2(contactTime * 0.15, contactTime * 0.19));
                float contactNoise = contactNoiseA * 0.46 + contactNoiseB * 0.36 + contactNoiseC * 0.18;
                float breakupLow = lerp(0.12, 0.34, _ContactFoamBreakup);
                float breakupHigh = lerp(0.78, 0.58, _ContactFoamBreakup);
                float foamIslands = smoothstep(breakupLow, breakupHigh, contactNoise);
                float foamSwash = 0.82 + 0.18 * sin(_Time.y * 2.1 + contactNoiseA * 6.2831);
                float contact = contactBand * lerp(0.22, 1.0, foamIslands) * foamSwash;

                float causticTime = _Time.y * _CausticSpeed;
                float2 causticUV = uv * _CausticScale;
                causticUV += float2(causticTime * 0.18, -causticTime * 0.13);
                causticUV += float2(n1 - 0.5, n2 - 0.5) * 0.42;
                float caustic = causticNetwork(causticUV, causticTime) * _CausticStrength;

                // Espuma nas cristas: considera apenas a parte alta da onda,
                // com bordas quebradas por um padrão procedural animado.
                float foamTime = _Time.y * _FoamSpeed;
                float2 foamUV = uv * _FoamTextureScale;
                float foamNoiseA = noise21(foamUV + float2(foamTime * 0.35, -foamTime * 0.22));
                float foamNoiseB = noise21(foamUV * 1.9 + float2(-foamTime * 0.18, foamTime * 0.29));
                float foamTexture = foamNoiseA * 0.68 + foamNoiseB * 0.32;
                float crestSignal = waveSignal + (foamTexture - 0.5) * _FoamBreakup;
                float crestFoam = smoothstep(_FoamThreshold,
                                             _FoamThreshold + _FoamSoftness,
                                             crestSignal);
                crestFoam *= smoothstep(0.05, 0.45, waveSignal + 0.25);
                float foam = crestFoam * _FoamAmount;
                float contactFoam = saturate(contact * _IntersectionFoam);
                foam = max(foam, contactFoam);

                float foamTextureDetail = saturate((foamTexture - 0.34) * 1.8);
                float3 foamTint = lerp(_FoamShadowColor.rgb, _FoamColor.rgb, foamTextureDetail);

                float sceneMix = saturate(0.12 + refractionMask * 0.62);
                float3 col = lerp(water, refractedScene, sceneMix);
                col += caustic * _CausticColor.rgb;
                col=lerp(col,foamTint,saturate(foam));
                col=lerp(col,_ContactFoamColor.rgb,contactFoam);
                col=MixFog(col,i.fog);
                return half4(col,_Opacity);
            }
            ENDHLSL
        }
    }
    FallBack Off
}