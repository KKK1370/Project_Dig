Shader "DigTPS/Gully/Granite"{
Properties{_Bank("Ground height",2D)="black" {} [Normal]_RockN("Relief",2D)="bump" {} _BaseMap("Rock",2D)="white" {} _BaseColor("Tint",Color)=(1,1,1,1) _Cutoff("Cut", Float)=0 _Cull("Cull",Float)=2}
SubShader{
Tags {"RenderType"="Opaque" "RenderPipeline"="UniversalPipeline" }
Pass{
Tags {"LightMode"="UniversalForwardOnly"}
HLSLPROGRAM
#pragma vertex vert
#pragma fragment frag
#pragma multi_compile_fog
#pragma multi_compile _ _MAIN_LIGHT_SHADOWS _MAIN_LIGHT_SHADOWS_CASCADE _MAIN_LIGHT_SHADOWS_SCREEN
#pragma multi_compile_fragment _ _SHADOWS_SOFT _SHADOWS_SOFT_LOW _SHADOWS_SOFT_MEDIUM _SHADOWS_SOFT_HIGH
#pragma multi_compile_fragment _ _SCREEN_SPACE_OCCLUSION
#include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
#include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"
TEXTURE2D(_Bank);SAMPLER(sampler_Bank);
TEXTURE2D(_RockN);SAMPLER(sampler_RockN);
TEXTURE2D(_BaseMap);SAMPLER(sampler_BaseMap);
struct attr {float4 pos:POSITION;float3 norm:NORMAL;};
struct vary {float4 p:SV_POSITION;float3 w:TEXCOORD0;float3 n:TEXCOORD1;float fog:TEXCOORD2;};
vary vert(attr v){vary o;o.w=TransformObjectToWorld(v.pos.xyz);o.p=TransformWorldToHClip(o.w);o.n=TransformObjectToWorldNormal(v.norm);o.fog=ComputeFogFactor(o.p.z);return o;}
half3 cliff(float3 q,float3 a){
 return SAMPLE_TEXTURE2D(_BaseMap,sampler_BaseMap,q.xy).rgb*a.z+SAMPLE_TEXTURE2D(_BaseMap,sampler_BaseMap,q.yz).rgb*a.x+SAMPLE_TEXTURE2D(_BaseMap,sampler_BaseMap,q.zx).rgb*a.y;}
float gritHash(float3 p){
 p=frac(p*.1031);p+=dot(p,p.yzx+33.33);
 return frac((p.x+p.y)*p.z);}
float grit(float3 p){
 float3 g=floor(p),r=frac(p);r=r*r*(3.-2.*r);
 float4 row=float4(gritHash(g),gritHash(g+float3(0,1,0)),gritHash(g+float3(0,0,1)),gritHash(g+float3(0,1,1)));
 g.x++;
 float4 nextRow=float4(gritHash(g),gritHash(g+float3(0,1,0)),gritHash(g+float3(0,0,1)),gritHash(g+float3(0,1,1)));
 float4 vals=lerp(row,nextRow,r.x);
 return lerp(lerp(vals.x,vals.y,r.y),lerp(vals.z,vals.w,r.y),r.z);}
half4 _BaseColor;
half4 frag(vary i):SV_Target{
 float3 n=normalize(i.n);float3 a=n*n;a=a*a;a/=a.x+a.y+a.z;

 float3 loc=i.w-float3(725,0,710);
 float k=grit(loc*.24)+.46*grit(loc*.72);
 float3 base=cliff(i.w*float3(.175,.255,.175),a);
 float3 detail=cliff(i.w*.78,a);
 float luma=dot(base,float3(.25,.6,.15));
 float grain=dot(detail,float3(.33,.48,.19));
 float layer=grit(loc*float3(.15,.61,.17)+k*.63);
 float vein=smoothstep(.365,.395,layer)*(1.-smoothstep(.43,.5,layer));
 float warm=smoothstep(.27,1.12,k+.24*layer);
 float3 stone=lerp(float3(.133,.138,.142),float3(.301,.264,.211),warm);
 stone*=clamp(.873+.25*luma+.123*grain+.11*(layer-.52)-.043*vein,.8,1.14);
 float damp=saturate((5.5-i.w.y)*.22);
 float moss=smoothstep(.78,1.09,k*.47+.44*max(0,n.y)+.39*damp+.16*grain)*saturate(1.27-.068*i.w.y);
 stone=lerp(stone,float3(.088,.116,.053)*(.91+.35*grain),.73*moss);
 stone*=1.-.181*damp;
 float slab=grit(loc*float3(.215,.69,.223)+float3(.38*k,.45*k+.079*loc.z,.23*k));
 float fracture=grit(loc*float3(.49,.09,.53)+.25*k);
 float crack=1.-smoothstep(.009,.037,abs(fracture-.48));
 float crease=1.-smoothstep(.022,.073,abs(slab-.46));
 float layerTint=.79+.25*slab+.115*fracture+.07*k;
 stone*=layerTint-.119*crack*smoothstep(.51,.76,slab)-.138*crease*smoothstep(.19,.69,fracture);
 stone+=float3(.028,.019,.009)*smoothstep(.45,.97,slab);
 float3 coarse=i.w*.091;
 float2 xy=UnpackNormal(SAMPLE_TEXTURE2D(_RockN,sampler_RockN,coarse.xy)).xy;
 float2 zy=UnpackNormal(SAMPLE_TEXTURE2D(_RockN,sampler_RockN,coarse.zy)).xy;
 float2 xz=UnpackNormal(SAMPLE_TEXTURE2D(_RockN,sampler_RockN,coarse.xz)).xy;
 float3 relief=float3(0,zy.y,zy.x)*a.x+float3(xz.x,0,xz.y)*a.y+float3(xy,0)*a.z;
 float erosion=grit(loc*float3(2.14,5.68,2.81)+k*1.97);
 float speck=grit(loc*8.5);
 float micro=lerp(.104,.032,smoothstep(22.,86.,distance(i.w,_WorldSpaceCameraPos)));
 stone*=1.+(erosion-.5)*.16+(speck-.5)*micro+(grain-.21)*.13;

// Terrain-relative splash line and streaks that follow the rock face.
 float floorY=SAMPLE_TEXTURE2D(_Bank,sampler_Bank,(i.w.xz-float2(584,564))/256.).r;
 float above=i.w.y-floorY;
 float3 drip=loc*float3(1.18,.083,1.18)+erosion*.054+layer*.3;
 float water=.64*grit(drip)+.36*grit(drip*3.2);
 float stain=smoothstep(.48,.69,water)*smoothstep(.29,.63,slab+.22*layer)*(1.-saturate(n.y))*(1.-smoothstep(5.,18.,above));
 float silt=1.-smoothstep(.02,.76+grain,above+.45*(erosion-.52)+.64*(layer-.53));
 float lichen=smoothstep(.53,.72,.45*water+.24*erosion+.23*grain+.21*max(n.y,0)+.13*k)*(1.-smoothstep(1.2,5.,above));
 stone=lerp(stone, float3(.079,.105,.047)*(.54+erosion*.8+grain*.5),lichen*.82);
 stone=lerp(stone,stone*float3(.65,.61,.51)+float3(.028,.017,.007),silt);
 stone*=1.-.28*stain-.16*silt;
 stone*=.97+.19*(erosion-.35)+.17*(layer-.5);
 n=normalize(n+relief*.52);
 stone*=_BaseColor.rgb;
 Light sun=GetMainLight(TransformWorldToShadowCoord(i.w));
 float ao=GetScreenSpaceAmbientOcclusion(GetNormalizedScreenSpaceUV(i.p)).indirectAmbientOcclusion;
 float3 light=float3(.283,.353,.458)*(.91+n.y*.38)+sun.color*(.67*saturate(dot(n,sun.direction)+.065)*sun.shadowAttenuation);
 return half4(MixFog(stone*light*lerp(.38,1.,ao),i.fog),1);
}
ENDHLSL
}
UsePass "Universal Render Pipeline/Lit/ShadowCaster"
UsePass "Universal Render Pipeline/Lit/DepthOnly"
UsePass "Universal Render Pipeline/Lit/DepthNormals"
}}
