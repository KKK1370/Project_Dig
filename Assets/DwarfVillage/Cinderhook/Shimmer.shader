Shader "DwarfVillage/CinderHeat" {
 SubShader {
 Tags{"RenderPipeline"="UniversalPipeline" "Queue"="Transparent-50" "RenderType"="Transparent"}
 Pass {
 ZWrite Off Cull Off Blend SrcAlpha OneMinusSrcAlpha
 HLSLPROGRAM
 #pragma vertex VS
 #pragma fragment PS
 #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
 #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/DeclareOpaqueTexture.hlsl"
 struct Data{float4 p:POSITION;float2 uv:TEXCOORD0;half4 c:COLOR;};
 struct Out{float4 p:SV_POSITION;float2 uv:TEXCOORD0;half a:COLOR;};
 Out VS(Data i){Out o;o.p=TransformObjectToHClip(i.p.xyz);o.uv=i.uv;o.a=i.c.a;return o;}
 half4 PS(Out i):SV_Target{
    float2 st=GetNormalizedScreenSpaceUV(i.p);
    float2 q=i.uv*2-1;
    float a=(1.-smoothstep(.06,.95,dot(q,q)))*i.a;
    float t=_Time.y;
    float2 flow=float2(sin(st.y*146.-t*6.+sin(st.x*71.+t)),cos(98.*st.x+st.y*113.-t*3.));
    return half4(SampleSceneColor(st+flow*float2(.0017,.0023)),a);
 }
 ENDHLSL
 }
 }
}
