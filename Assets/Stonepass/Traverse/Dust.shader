Shader "DigTPS/Traverse/Dust"{
Properties{_Reflections("Reflections",Cube)="black"{}}
SubShader{
Tags{"RenderPipeline"="UniversalPipeline" "RenderType"="Transparent" "Queue"="Transparent+12"}
Pass{
 Tags {"LightMode"="UniversalForwardOnly"}
 Blend SrcAlpha OneMinusSrcAlpha Cull Off ZWrite Off
 HLSLPROGRAM
 #pragma target 4.0
 #pragma vertex vert
 #pragma fragment frag
 #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
 #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/DeclareDepthTexture.hlsl"
 #include "Weather.hlsl"
 TEXTURECUBE(_Reflections);SAMPLER(sampler_Reflections);
 static const float3 hub=float3(727.12,0,709.27);
 struct A{float4 p:POSITION;float3 n:NORMAL;float4 c:COLOR;float2 uv:TEXCOORD0;};
 struct B{float4 p:SV_POSITION;float3 w:TEXCOORD0;float3 n:TEXCOORD1;float4 c:COLOR;float2 uv:TEXCOORD2;};
 float hash(float2 x){float3 f=frac(x.xyx*float3(.1031,.1063,.0973));f+=dot(f,f.yzx+33.33);return frac((f.x+f.y)*f.z);}
 float noise(float2 p){float2 a=floor(p),u=frac(p);u=u*u*(3.-2.*u);return lerp(lerp(hash(a),hash(a+float2(1,0)),u.x),lerp(hash(a+float2(0,1)),hash(a+1.),u.x),u.y);}

 B vert(A i){
  B o;float age=saturate((_Time.y-_TraverseDust.w)*2.48);
  float3 w=TransformObjectToWorld(i.p.xyz*(.69+age*1.67));
  w.y+=age*.183;w.x+=.045*age;
  w+=mul((float3x3)UNITY_MATRIX_I_V,float3(i.uv*i.c.a*(.32+age*.99),0));
  o.p=TransformWorldToHClip(w);o.uv=i.uv;o.n=i.n;o.w=w;o.c=i.c;return o;
 }
 half4 frag(B i):SV_Target{
    float age=saturate((_Time.y-_TraverseDust.w)*2.48);
    float alpha=(1.-smoothstep(.06,1.,length(i.uv)))*(.25+noise(4.*i.uv))*(1.-age);
    return half4(i.c.rgb,alpha*.31);
 }
 ENDHLSL
}
}}
