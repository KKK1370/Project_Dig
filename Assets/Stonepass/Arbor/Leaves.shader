Shader "DigTPS/Arbor/Leaves" {
 SubShader {
 Tags{"RenderPipeline"="UniversalPipeline" "RenderType"="Opaque"}
 Pass {
  Tags{"LightMode"="UniversalForwardOnly"}
  Cull Off
  HLSLPROGRAM
  #pragma vertex vert
  #pragma fragment frag
  #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
  struct A{float3 p:POSITION;float4 c:COLOR;};
  struct B{float4 clip:SV_POSITION;float3 w:TEXCOORD0;float4 c:TEXCOORD1;};
  B vert(A i){B o; float3 p=TransformObjectToWorld(i.p);
    p.xz+=.067*float2(sin(.67*_Time.y+.86*p.x+.45*p.z),cos(.54*_Time.y+.79*p.z+.34*p.x));
    o.w=p;o.clip=TransformWorldToHClip(p);o.c=i.c;return o;}
  half4 frag(B i):SV_Target {
   float3 normal=normalize(cross(ddy(i.w),ddx(i.w)));
   float lit=abs(dot(normal,normalize(float3(.34,.88,-.28))));
   float3 col=i.c.rgb*float3(1.3,1.08,.85)*(.26+.75*lit);
   col+=float3(.094,.071,.012)*smoothstep(0.,.45,i.c.a)*lit;
   return half4(col+float3(.011,.021,.027),1);
  }
  ENDHLSL
 }
 }
}
