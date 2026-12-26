Shader "DigTPS/Honey/Haze"{
SubShader{Tags{"Queue"="Transparent+4" "RenderType"="Transparent" "RenderPipeline"="UniversalPipeline"}
 Pass{
  Blend One One
  Cull Off ZWrite Off
  HLSLPROGRAM
  #pragma vertex vert
  #pragma fragment frag
  #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
  #include "Weather.hlsl"
  struct A{float4 p:POSITION;float4 c:COLOR;float2 uv:TEXCOORD0;float3 axis:NORMAL;};
  struct B{float4 p:SV_POSITION;float4 c:COLOR;float2 uv:TEXCOORD0;float3 w:TEXCOORD1;};
  B vert(A i){
    B o;float3 w=TransformObjectToWorld(i.p.xyz);float3 v=GetWorldSpaceNormalizeViewDir(w);
    bool fog=i.c.a>.7;
    float3 right=fog?float3(0,1,0):normalize(cross(i.axis,v)+.0001);
    w+=right*(i.uv.x*(fog?1.:1.26)+(fog?0.:.127*sin(.36*_Time.y+.163*w.z)));
    o.p=TransformWorldToHClip(w);o.uv=float2(sign(i.uv.x),i.uv.y);
    o.w=w;o.c=i.c;return o;}
  half4 frag(B i):SV_Target{
    float x=i.uv.x;float u=i.uv.y;
    float t=_Time.y*.27;
    float d=distance(i.w,_WorldSpaceCameraPos);
    float f=saturate(1.-x*x);
    float a=smoothstep(0.,.23,min(u,1.-u))*smoothstep(1.8,5.8,d)*(1.-smoothstep(38.,103.,d));
    if(i.c.a>.7){
      float b=.56+.21*sin(i.w.x*.43+i.w.z*.28-t)+.16*sin(i.w.z*.68+i.w.x*.18+t*.7)+.07*sin(i.w.x*1.4-t);
      return half4(i.c.rgb*(a*f*f*b*.019*smoothstep(-2.254,-1.75,i.w.y)),1);}
    float rays=.66+.061*sin(8.*x+.48*sin(t+i.w.z*.16))+.043*sin(13.*x-t);
    float flicker=.84+.16*sin(t*1.86+i.w.x*.22+i.w.z*.11);
    return half4(i.c.rgb*(a*pow(f,2.36)*rays*flicker*.119*pow(FernLight(i.w),2.5)),1);}
  ENDHLSL
 }
}}
