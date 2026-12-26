Shader "DigTPS/Amber/Motes" {
SubShader { Tags {"Queue"="Transparent+7" "RenderType"="Transparent" "RenderPipeline"="UniversalPipeline"}
 Pass { Blend One One
 Cull Off ZWrite Off
 HLSLPROGRAM
 #pragma vertex vert
 #pragma fragment frag
 #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
 struct A {float4 p:POSITION;float2 uv:TEXCOORD0;float4 col:COLOR;};
 struct B {float4 p:SV_POSITION;float2 uv:TEXCOORD0;float a:TEXCOORD1;};
 B vert(A i){
 B o;float3 w=TransformObjectToWorld(i.p.xyz);float k=i.col.r*93.;
 float t=_Time.y*(.46+.52*i.col.g)+k;
 float cycle=frac(t*.063);
 w+=float3((cycle-.5)*4.8+.27*sin(t),.36*sin(t*.87)+.18*cos(2.*t),1.76*(cycle-.5)+.26*cos(t*.7));
 float3 v=TransformWorldToView(w);
 o.uv=2.*i.uv-1.;
 o.a=smoothstep(.6,2.,-v.z)*(1.-smoothstep(5.,13.,-v.z))*smoothstep(.0,.23,min(cycle,1.-cycle))*(.14+.32*pow(.5+.5*sin(t*1.58),3.));
 v.xy+=o.uv*(.008+.012*i.col.b);
 o.p=mul(UNITY_MATRIX_P,float4(v,1.));return o;}
 half4 frag(B i):SV_Target{float d=saturate(1.-dot(i.uv,i.uv));return half4(float3(1,.814,.488)*i.a*d*d,1);}
 ENDHLSL
 }
}}
