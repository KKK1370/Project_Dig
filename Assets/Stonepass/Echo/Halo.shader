Shader "DigTPS/Echo/Light veil" {
Properties { [HDR]_Glow("Color",Color)=(1,.45,.1,1) }
SubShader {
 Tags {"RenderPipeline"="UniversalPipeline" "Queue"="Transparent+22" "RenderType"="Transparent"}
 Pass {
  Cull Off Blend One One ZWrite Off
  HLSLPROGRAM
  #pragma vertex vert
  #pragma fragment frag
  #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
  struct B { float4 pos:SV_POSITION;float3 uv:TEXCOORD0; };
  float4 _Glow;
  B vert(float4 a:POSITION) {
    B o; float3 ctr=TransformWorldToView(TransformObjectToWorld(float3(0,0,0)));
    float size=length(mul((float3x3)UNITY_MATRIX_M,float3(1,0,0)));
    o.uv=float3(a.xy*2.,smoothstep(.57,2.1,-ctr.z));
    ctr.xy+=a.xy*size;ctr.z+=size*.105;
    o.pos=mul(UNITY_MATRIX_P,float4(ctr,1.));return o;
  }
  half4 frag(B i):SV_Target {
    float r=dot(i.uv.xy,i.uv.xy);
    float k=(exp(-5.1*r)+1.92*exp(-33.*r))*(1.-smoothstep(.38,1.,r));
    return half4(_Glow.rgb*(k*i.uv.z*(.94+.06*sin(_Time.y*2.24))),0);
  }
  ENDHLSL
 }
}
}
