Shader "DigTPS/Oculus/Summits"{
SubShader{
 Tags{"RenderPipeline"="UniversalPipeline" "RenderType"="Opaque"}
 Pass{
 Cull Off
 HLSLPROGRAM
 #pragma vertex vert
 #pragma fragment frag
 #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
 struct A{float4 p:POSITION;float3 n:NORMAL;float4 c:COLOR;};
 struct B{float4 p:SV_POSITION;float3 n:TEXCOORD0;float3 w:TEXCOORD1;float layer:TEXCOORD2;};
 B vert(A i){B o;o.p=TransformObjectToHClip(i.p.xyz);o.n=i.n;o.w=i.p.xyz;o.layer=i.c.a;return o;}
 half4 frag(B i):SV_Target{
   float3 n=normalize(i.n+.00001);
   float3 f=normalize(cross(ddy(i.w),ddx(i.w)));
   n=normalize(n*.62+.38*f*sign(dot(n,f)));
   n*=sign(n.x+.44*n.y);
   float light=saturate(dot(n,normalize(float3(.20,.58,-.79))));
   float h=i.w.y;
   float l=i.layer;
   float3 stone=lerp(float3(.025,.081,.179),float3(.286,.337,.316),light*light*.81);
   float snow=smoothstep(98.,126.,h+12.*n.y+4.*sin(.28*i.w.z+.16*h));
   stone=lerp(stone,float3(.647,.769,.929)*(.64+.5*light),snow);
   float3 pine=lerp(float3(.011,.075,.067),float3(.124,.227,.064),light*light);
   float3 col=lerp(pine,stone,smoothstep(37.,71.,h+6.*sin(i.w.z*.11)));
   float air=(.094+.427*(1.-l))+.17*(1.-smoothstep(8.,82.,h));
   return half4(lerp(col,float3(.126,.321,.563),air),1);
 }
 ENDHLSL
 }
}}
