Shader "DwarfVillage/CairnMist"{
 SubShader{
  Tags{"RenderPipeline"="UniversalPipeline" "Queue"="Transparent" "RenderType"="Transparent"}
  Pass{
   Blend SrcAlpha OneMinusSrcAlpha
   ZWrite Off
   Cull Off
   HLSLPROGRAM
   #pragma vertex vert
   #pragma fragment frag
   #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
   struct A { float3 pos:POSITION; float2 uv:TEXCOORD0; half4 col:COLOR; };
   struct B { float4 p:SV_POSITION;float2 uv:TEXCOORD0;half4 col:COLOR; };
   B vert(A i){B o;o.p=TransformObjectToHClip(i.pos);o.uv=i.uv;o.col=i.col;return o;}
   half4 frag(B i):SV_Target{
     float2 uv=i.uv*2-1;
     float d=length(uv)+.064*sin(8.*uv.x+sin(uv.y*9.))+.074*cos(9.*uv.y+uv.x*3.);
     return half4(i.col.rgb,i.col.a*(1.-smoothstep(.094,.878,d)));
   }
   ENDHLSL
  }
 }
}
