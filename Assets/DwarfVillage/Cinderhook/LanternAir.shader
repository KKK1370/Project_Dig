Shader "DwarfVillage/Cinderhook/Lantern air" {
 SubShader {
  Tags{"RenderPipeline"="UniversalPipeline" "Queue"="Transparent+20" "RenderType"="Transparent"}
  Pass {
   ZWrite Off Cull Off Blend One One
   HLSLPROGRAM
   #pragma vertex vert
   #pragma fragment frag
   #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
   #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/DeclareDepthTexture.hlsl"
   struct In { float4 p:POSITION;float4 data:COLOR; };
   struct Out { float4 clip:SV_POSITION;float2 uv:TEXCOORD0;float3 glow:TEXCOORD1; };
   Out vert(In v) {
      Out o;
      float3 p=TransformWorldToView(TransformObjectToWorld(v.p.xyz));
      float r=v.data.b*8.;
      int kind=int(v.data.a*255+.5);
      float depth=-p.z;
      o.uv=v.data.xy*2.-1.;
      float2 screen=ComputeScreenPos(mul(UNITY_MATRIX_P,float4(p,1))).xy/max(.01,depth);
      float nearest=LinearEyeDepth(SampleSceneDepth(saturate(screen)),_ZBufferParams);
      float soft=smoothstep(.48,1.54,depth)*(1.-smoothstep(.16*r,.32*r,depth-nearest));
      p.xy+=o.uv*r*(kind==0?.64:.57);
      p.z+=.19*r;
      o.clip=mul(UNITY_MATRIX_P,float4(p,1));
      float3 amber=kind==2?float3(.225,.046,.003):float3(.103,.051,.014);
      o.glow=soft*(kind==1?float3(.005,.022,.023):amber);
      return o;
   }
   half4 frag(Out i):SV_Target{
      float r=dot(i.uv,i.uv);
      float falloff=(exp(-4.5*r)+1.55*exp(-23.*r))*(1.-smoothstep(.42,1.,r));
      return half4(i.glow*falloff*(.96+.04*sin(_Time.y*2.24)),0);
   }
   ENDHLSL
  }
 }
}
