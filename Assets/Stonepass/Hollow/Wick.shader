Shader "DigTPS/Hollow/Wick" {
SubShader {
 Tags {"Queue"="Transparent+5" "RenderType"="Transparent" "RenderPipeline"="UniversalPipeline"}
 Pass {
   Blend One One
   Cull Off ZWrite Off
   HLSLPROGRAM
   #pragma vertex vert
   #pragma fragment frag
   #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
   struct A { float4 p:POSITION; float2 uv:TEXCOORD0; };
   struct V { float4 p:SV_POSITION; float2 uv:TEXCOORD0; float opacity:TEXCOORD1; };
   V vert(A i){
    V o;float3 c=TransformWorldToView(TransformObjectToWorld(float3(0,0,0)));
    o.uv=i.uv*2.-1.; o.opacity=smoothstep(.55,1.6,-c.z)*(1.-smoothstep(34.,75.,-c.z));
    float3 w=TransformObjectToWorld(float3(0,0,0));
    float t=_Time.y+.86*w.x+.49*w.z;
    float f=.082*sin(4.22*t)+.058*sin(9.4*t+.8*sin(t*1.8))+.03*sin(19.1*t);
    o.opacity*=1.+f;
    c.xy+=o.uv*float2(.109,.163)*(1.+.4*f);c.y+=.043*f;c.z+=.142;
    o.p=mul(UNITY_MATRIX_P,float4(c,1.));return o;}
   half4 frag(V i):SV_Target{
    float d=length(i.uv);
    float falloff=pow(saturate(1.-d),3.5);
    return half4(float3(2.55,1.24,.28)*(1.-smoothstep(.18,.72,d))*i.opacity,1.);}
   ENDHLSL
 }
}}
