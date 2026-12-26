Shader "DigTPS/Arbor/Slate" {
Properties {
 _Banks("Banks",2D)="black"{}
 _Contact("Contact",2D)="black"{}
 _BaseMap("Base",2D)="white"{}
 _BaseColor("Base",Color)=(1,1,1,1)
 _Cutoff("Cut",Float)=0
 _Cull("Cull",Float)=2
}
SubShader {
 Tags { "RenderPipeline"="UniversalPipeline" "RenderType"="Opaque" }
 Pass {
  Tags { "LightMode"="UniversalForwardOnly" }
  HLSLPROGRAM
  #pragma vertex vert
  #pragma fragment frag
  #pragma multi_compile_fragment _ _SCREEN_SPACE_OCCLUSION
  #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
  #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"
  #include "../Lode/Weather.hlsl"
  #include "Minerals.hlsl"
  TEXTURE2D(_Contact); SAMPLER(sampler_Contact);
  struct A { float3 p:POSITION; float3 n:NORMAL; float4 c:COLOR; };
  struct B { float4 pos:SV_POSITION; float3 p:TEXCOORD0; float3 n:TEXCOORD1; float4 c:COLOR; };
  B vert(A i){
   B o;
   float3 w=TransformObjectToWorld(i.p);
   o.p=w-float3(727.12,0,709.27);
   o.pos=TransformWorldToHClip(w);
   o.n=TransformObjectToWorldNormal(i.n);
   o.c=i.c;
   return o;
  }
  float grainHash(float2 p){
   float3 q=frac(p.xyx*float3(.1031,.1030,.0973));
   q+=dot(q,q.yzx+33.33);
   return frac((q.x+q.y)*q.z);
  }
  float grain(float2 p){
   float2 f=frac(p),b=floor(p);
   f=f*f*(3.-2.*f);
   return lerp(lerp(grainHash(b),grainHash(b+float2(1,0)),f.x),
               lerp(grainHash(b+float2(0,1)),grainHash(b+1.),f.x),f.y);
  }
  half4 frag(B i):SV_Target{
   float3 p=i.p,n=normalize(i.n);
   float d=distance(_WorldSpaceCameraPos-float3(727.12,0,709.27),p);
   float3 faceN=normalize(cross(ddy(p),ddx(p)));
   if(dot(faceN,n)<0.)faceN=-faceN;
   n=normalize(lerp(n,faceN,.62));
   float2 uv=p.xz+float2(.49,-.84)*p.y;
   float2 warp=float2(grain(uv*1.57),grain(uv.yx*2.31+18.4))-.5;
   float2 stone=uv+.17*warp;
   float bed=grain(stone*2.13);
   float fleck=grain(float2(stone.x*.76+stone.y*.65,stone.y*.76-stone.x*.65)*6.72);
   float fine=grain(uv*19.2+warp*1.87);
   float dust=(grain(uv*46.1)-.5)*(1.-smoothstep(2.,6.,d));
   float patina=.51*bed+.26*fleck+.14*fine+.09*grain(uv*34.);
   float seam=grain(stone*1.51)+.24*grain(uv*4.9)+.056*fine;
   float abrasion=smoothstep(.34,.67,fleck+.13*(bed-.46));
   float split=(1.-smoothstep(.002,.013,abs(seam-.594)))*abrasion*smoothstep(.25,.79,bed);
   float lip=(1.-smoothstep(.002,.02,abs(seam-.566)))*abrasion;
   float moss=smoothstep(.53,.81,patina+.068*dust)*smoothstep(.27,.92,n.y);
   float face=saturate(.42+.51*n.y-.25*n.x+.11*n.z);
   float plane=saturate(dot(n,normalize(float3(-.61,.74,-.32))));
   float shade=.26+.32*face+.38*plane+.21*smoothstep(.46,.94,n.y);
   shade*=.97+.129*smoothstep(.43,.59,bed+.23*(fleck-.5))-.4*split+.18*lip;
   float3 col=lerp(float3(.047,.061,.074),float3(.105,.119,.127),smoothstep(.0,1.19,patina));
   col=lerp(col,float3(.069,.108,.072),.64*moss);
   col*=shade*(.84+.66*i.c.r+.081*(fine-.5)+.128*dust);
   float edgeWear=smoothstep(.05,.37,i.c.a);
   float toe=1.-smoothstep(.0,.093,i.c.a);
   float wear=grain(uv*5.+.55*warp)*.62+.38*fine;
   col*=.96+.22*(wear-.44)+.18*edgeWear-.44*toe;
   col+=edgeWear*float3(.014,.012,.008)*smoothstep(.36,.68,wear);
   float key=saturate(1.12*windowLight(p)+.77*route(p));
   col=lerp(col*.56,col*float3(2.69,1.76,1.04),key);
   col+=minerals(p,n)*.28+lanternSpill(p)*.43+northLight(p)*.37+reflectedRipples(p)*.39;
   float foot=SAMPLE_TEXTURE2D(_Contact,sampler_Contact,p.xz/168.+.5).r;
   float ao=GetScreenSpaceAmbientOcclusion(GetNormalizedScreenSpaceUV(i.pos)).indirectAmbientOcclusion;
   col*=lerp(.58,1.,ao)*(1.-foot*lerp(.51,.16,face));
   return half4(caveAir(stainFoot(p,n,col,0.),p,d),1);
  }
  ENDHLSL
 }
 UsePass "Universal Render Pipeline/Lit/ShadowCaster"
 UsePass "Universal Render Pipeline/Lit/DepthOnly"
 UsePass "Universal Render Pipeline/Lit/DepthNormals"
}
}
