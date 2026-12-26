Shader "DigTPS/Thimble/Dwarf"
{
    Properties
    {
        _Fabric("Cloth area",Float)=0
        [MainTexture] _BaseMap("Albedo",2D)="white"{}
        [MainColor] _BaseColor("Tint",Color)=(1,1,1,1)
        _Fill("Shadow fill",Range(0,1))=.29
        _Smoothness("Smoothness",Range(0,1))=.08
        _Metallic("Metallic",Float)=0
        _Cutoff("Cutoff",Float)=.5
        _Cull("Cull",Float)=2
        _Surface("Surface",Float)=0
        _ZWrite("ZWrite",Float)=1
        _AlphaToMask("Alpha to coverage",Float)=0
        _SpecColor("Specular",Color)=(.2,.2,.2,1)
    }
    SubShader
    {
        Tags { "RenderType"="Opaque" "RenderPipeline"="UniversalPipeline" }
        Pass
        {
            Tags { "LightMode"="UniversalForwardOnly" }
            HLSLPROGRAM
            #pragma target 3.5
            #pragma vertex LitPassVertex
            #pragma fragment LitPassFragment
            #pragma multi_compile _ _MAIN_LIGHT_SHADOWS _MAIN_LIGHT_SHADOWS_CASCADE _MAIN_LIGHT_SHADOWS_SCREEN
            #pragma multi_compile _ _ADDITIONAL_LIGHTS_VERTEX _ADDITIONAL_LIGHTS
            #pragma multi_compile_fragment _ _ADDITIONAL_LIGHT_SHADOWS
            #pragma multi_compile_fragment _ _SHADOWS_SOFT _SHADOWS_SOFT_LOW _SHADOWS_SOFT_MEDIUM _SHADOWS_SOFT_HIGH
            #pragma multi_compile _ _CLUSTER_LIGHT_LOOP
            #pragma multi_compile_fragment _ _SCREEN_SPACE_OCCLUSION
            #pragma multi_compile_fog
            #include "Packages/com.unity.render-pipelines.universal/Shaders/LitInput.hlsl"
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"
            #include "Workshop.hlsl"
            half _Fill, _Fabric;
            half4 DwarfLighting(InputData input, SurfaceData surface)
            {
                half4 shaded = UniversalFragmentPBR(input,surface);
                half3 a = surface.albedo;
                // Skin and sclera are light in green and blue. Exclude the red cap,
                // orange beard, dark irises and brows which share the same atlas.
                half skin = smoothstep(.24h,.46h,a.g) * smoothstep(.08h,.245h,a.b);
                half white = smoothstep(.70h,.89h,a.b);
                half ratio = dot(shaded.rgb,half3(.28h,.61h,.11h)) / max(.05h,dot(a,half3(.28h,.61h,.11h)));
                half shadow = 1.0h - smoothstep(.06h,1.04h,ratio);
                half3 bounce = lerp(half3(1.21h,.89h,.735h),half3(.82h,.82h,.8h),white);
                half wrap = .77h + .23h * saturate(.48h + dot(input.normalWS, half3(0,1,0))*.64h + dot(input.normalWS,input.viewDirectionWS)*.28h);
                shaded.rgb += a * bounce * (_Fill*skin*shadow*wrap);
                // Preserve baked facial features and the local fills near the wagon.
                Light light = GetMainLight(input.shadowCoord);
                float3 n = normalize(input.normalWS);
                float3 v = normalize(input.viewDirectionWS);
                float nl = dot(n,light.direction);
                float sun = light.shadowAttenuation * light.distanceAttenuation;
                float k = saturate(.22+.79*nl) * sun;
                float band = aureoleBand(k);
                float3 fill = lerp(float3(.36,.338,.5),float3(.61,.594,.726),smoothstep(-.56,.72,n.y));
                float3 paint = a * (fill + float3(.884,.692,.402)*band);
                float faceMask = saturate(_Fill*3.4*skin);
                float mixWeight = lerp(.21,.14,faceMask);
                float3 result = lerp(shaded.rgb, paint, mixWeight);
                result = aureoleShade(result,n,v,light.direction,k,.45,.94-.52*faceMask);
                float bounceEdge = (1.-smoothstep(.04,.34,abs(dot(n,v))))*smoothstep(-.46,.59,n.y);
                result+=float3(.205,.124,.045)*bounceEdge*(.25+.75*band)*(1.-faceMask);
                // Red cap or cloth, keeping eyes, boots, leather and skin readable.
                float red=smoothstep(.075,.21,a.r-a.g*1.76)*(1.-smoothstep(.075,.235,a.g));
                float wool=_Fabric>1.5?1.:(_Fabric>.5?smoothstep(.012,.07,a.g-a.r):red*saturate(3.*_Fill));
                // A broad, smooth grazing sheen keeps the felt soft at every camera distance.
                float cap = saturate(red + step(1.5, _Fabric));
                float rim = pow(saturate(1. - abs(dot(n,v))), 2.22);
                float crown = smoothstep(-.3,.9,n.y);
                float3 dye = lerp(float3(.70,.81,.87),float3(.88,.49,.43),cap);
                float3 cloth = result * dye * (_Fabric > 1.5 ? .85 : 1.);
                float3 edgeTint = lerp(float3(.19,.29,.20),float3(.56,.23,.086),cap);
                cloth += edgeTint * rim * (.14+.7*crown) * (.58+.42*k);
                result = lerp(result, cloth, wool);
                return half4(result,shaded.a);
            }
            #define UniversalFragmentPBR DwarfLighting
            #include "Packages/com.unity.render-pipelines.universal/Shaders/LitForwardPass.hlsl"
            #undef UniversalFragmentPBR
            ENDHLSL
        }
        UsePass "Universal Render Pipeline/Lit/ShadowCaster"
        UsePass "Universal Render Pipeline/Lit/DepthOnly"
        UsePass "Universal Render Pipeline/Lit/DepthNormals"
    }
}
