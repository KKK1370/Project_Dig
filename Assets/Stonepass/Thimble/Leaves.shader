Shader "DigTPS/Thimble/Canopy"{
Properties{_Grain("Handmade grain",2D)="gray"{} _Contact("Root shadows",2D)="black"{}  _Pine("Pine",Float)=0 _Grass("Grass",Float)=0 _BaseMap("Albedo",2D)="white" {} _BaseColor("Tint",Color)=(1,1,1,1) _Cutoff("Cut",Float)=0 _Cull("Cull",Float)=0}
SubShader{Tags{"RenderType"="Opaque" "RenderPipeline"="UniversalPipeline"}
HLSLINCLUDE
#include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
#include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"
#include "../Lode/Weather.hlsl"
#include "Workshop.hlsl"
struct A{float4 vertex:POSITION;float4 col:COLOR;float3 norm:NORMAL;float2 uv:TEXCOORD0;};
struct B{float4 vertex:SV_POSITION;float4 col:COLOR;float3 w:TEXCOORD0;float fog:TEXCOORD1;float3 n:TEXCOORD2;float2 uv:TEXCOORD3;};
TEXTURE2D(_Contact); SAMPLER(sampler_Contact);
half _Pine,_Grass,_Cutoff;
B vert(A a){B o;float3 w=TransformObjectToWorld(a.vertex.xyz);
float2 local=w.xz-float2(727.12,709.27);
float t=_Time.y;
float pulse=FernPulse(local);
float stiffness=a.col.a;
float2 downwind=float2(.94,.346+.114*sin(t*.66+local.y*.17));
float sway=sin(dot(local,float2(.326,.116))-t*1.34);
float rustle=sin(local.x*3.1+local.y*1.4+w.y*2.38-t*4.38);
float3 q=w-float3(727.12,0,709.27);
if(a.uv.x>1.5) {
 float2 drape=pendulum(q,saturate(a.uv.y));
 w.xz+=.21*drape+.044*saturate(a.uv.y)*draught(q.xz);
 w.y+=.043*dot(drape,drape);
} else {
 float wave=.061*sin(.73*t-.37*local.x+.48*local.y)+.058*sway+.109*pulse+.009*rustle;
 float flex=pow(saturate(a.uv.y),1.46)*(_Grass>.5?.54:.68);
 w.xz+=downwind*flex*wave;
 w.y-=.029*flex*flex*(abs(sway)+pulse);
}
o.n=TransformObjectToWorldNormal(a.norm);o.w=w;o.vertex=TransformWorldToHClip(w);o.fog=ComputeFogFactor(o.vertex.z);o.uv=a.uv;o.col=a.col;return o;}
TEXTURE2D(_BaseMap);SAMPLER(sampler_BaseMap);

void ClipFoliage(B i){
 if(_Pine<.5)clip(SAMPLE_TEXTURE2D(_BaseMap,sampler_BaseMap,i.uv).a-_Cutoff);
}
ENDHLSL
Pass{Tags {"LightMode"="UniversalForwardOnly"} Cull Off
HLSLPROGRAM
#pragma vertex vert
#pragma fragment frag
#pragma multi_compile_fog
#pragma multi_compile_fragment _ _SCREEN_SPACE_OCCLUSION
#pragma multi_compile _ _MAIN_LIGHT_SHADOWS _MAIN_LIGHT_SHADOWS_CASCADE
#pragma multi_compile_fragment _ _SHADOWS_SOFT _SHADOWS_SOFT_LOW _SHADOWS_SOFT_MEDIUM _SHADOWS_SOFT_HIGH
half4 frag(B i):SV_Target{
if(_Pine<.5){half4 mask=SAMPLE_TEXTURE2D(_BaseMap,sampler_BaseMap,i.uv);clip(mask.a-_Cutoff);i.col.rgb*=1.22*mask.r/max(mask.a,.35);}
Light sun=GetMainLight(TransformWorldToShadowCoord(i.w));
float3 n=normalize(i.n);
float3 v=GetWorldSpaceNormalizeViewDir(i.w);
float ao=GetScreenSpaceAmbientOcclusion(GetNormalizedScreenSpaceUV(i.vertex)).indirectAmbientOcclusion;
float d=distance(_WorldSpaceCameraPos,i.w);

float3 tint=i.col.rgb;
if(_Grass>.5)tint*=float3(.901,.898,1.101);
if(i.col.a>.5&&_Grass<.5&&_Pine>.5)tint=lerp(tint,dot(tint,float3(.27,.632,.098)).xxx,.086);
float ndl=dot(n,sun.direction);
float lightness=(.44*smoothstep(-.24,.431,ndl)+.56*saturate(ndl+.184));
lightness=aureoleBand(lightness);
float sky=saturate(.54+.46*n.y);
float3 shade=float3(.196,.262,.408)*(.63+.37*sky);
float3 col;
if(_Grass>.5){
 float k=smoothstep(.0,.82,i.col.a);
 lightness=lerp(.38,1.,k)*(.69+.31*lightness);
 shade=float3(.122,.228,.325);
}
float lit=lightness*sun.shadowAttenuation*FernLight(i.w);
float rim=pow(1.-saturate(abs(dot(n,v))),3.)*i.col.a;
col=tint*(shade+float3(1.376,.993,.658)*lit);
col+=float3(.008,.026,.047)*(1.-lit)+.154*rim*tint*lit;
if(_Pine>.5&&_Grass<.5){
 float foliage=smoothstep(.24,.31,i.col.a)*(1.-smoothstep(.61,.64,i.col.a));
 float gold=step(1.29*tint.g,tint.r);
 float3 wrapped=lerp(float3(.185,.227,.293),float3(.582,.432,.182),gold)+float3(.956,.805,.571)*(.45*sky+.55*lit);
 float3 leaf=tint*wrapped+float3(.002,.013,.018);
 leaf+=gold*float3(.266,.147,.012)*pow(sky,1.86);
 leaf+=float3(.173,.086,.016)*lit*tint.g;
 if(i.uv.x>2.5)leaf*=.646+.258*sky+.224*lit+.074*i.uv.y;
 col=lerp(col,leaf,foliage);
 if(i.col.a>.505&&i.col.a<.523)col=tint*float3(1.215,.79,.793)*(.78+.54*lit);

}
if(i.uv.x>1.5){
  float edging=pow(1.-saturate(abs(dot(v,n))),2.35);
  col*=.85+.197*smoothstep(.01,.816,i.uv.y);
  col+=tint*float3(.28,.201,.087)*edging*saturate(n.y+.35)*i.col.a;
}
if(_Grass>.5)col*=1.+.29*FernPulse(i.w.xz-float2(727.12,709.27))*i.col.a;
col*=lerp(.59,1.,ao);
float3 l=i.w-float3(727.12,0,709.27);
float beam=windowLight(l);
float glow=route(l);
float3 shadowCol=col*float3(.095,.278,.335)+float3(.003,.007,.011);
float3 plant=lerp(shadowCol,col*float3(1.49,1.141,.518),saturate(beam+.469*glow));
plant+=.081*nearWater(l);
 if(_Grass>.5)plant*=float3(1.16,1.12,1.05);
 if(i.col.a<.05&&_Grass<.5)plant+=.093*glow*tint;
 if(i.col.a>.622&&_Pine>.5&&_Grass<.5)
    plant+=i.col.rgb*float3(1.79,1.83,1.64)*(.94+.183*sin(l.y+1.61*_Time.y+l.x));
 plant*=1.+.255*glow;
 if(_Grass>.5)plant*=float3(.77,.90,1.);
 if(i.col.a>.62&&_Pine>.5&&_Grass<.5)plant*=.71;
 plant*=1.+(leafSun(skyPlane(l))-.49)*(.35*glow+.16*beam);
float2 occ=SAMPLE_TEXTURE2D(_Contact,sampler_Contact,l.xz/168.+.5).rg;
 float3 q=l*float3(11.3,15.2,10.5);
 float mottled=sin(q.x+.41*q.z)*sin(.778*q.y+q.z)+.5*cos(2.67*q.z+.81*q.y+q.x);
 float coarse=frac(sin(dot(floor(l.xz*52.+l.y*.23),float2(53.77,24.91)))*3143.54);
 float grit=frac(sin(dot(floor(l.xz*97.+l.y*.58),float2(17.21,34.49)))*1793.67);
 float mantle=1.-smoothstep(.15,.25,i.col.a);
 plant*=1.+mantle*(.35*(coarse-.5)+.206*(grit-.5))*(1.-smoothstep(1.9,8.,d));
 plant+=mantle*float3(.006,.027,.014)*smoothstep(.22,.73,n.y)*saturate(.32+mottled*.45);
 float toe=1.-smoothstep(.035,.5,i.col.a);
 plant*=1.-occ.r*(.22+.28*toe);
 plant+=float3(.003,.119,.086)*occ.g;
 plant*=.948+.112*mottled*(1.-smoothstep(6.,24.,d));
 plant=lerp(plant,plant*float3(1.19,.934,.853),.64);
 if(_Pine>.5&&_Grass<.5&&i.col.a>.62)plant*=.61;
 plant=lerp(plant,plant*float3(.78,.82,.72)+float3(.012,.007,.002),.47*toe);float springs=(1.-smoothstep(2.,6.7,distance(l.xz,float2(12.3,-57.))))*(1.-smoothstep(2.37,3.05,l.y));
 float gloss=pow(saturate(dot(n,normalize(v+float3(-.46,.75,.42)))),14.);
 plant*=1.-.34*toe*occ.r;
 plant+=lanternSpill(l)*.58+northLight(l)*.63;
 plant=lerp(plant,plant*float3(.56,.81,.91)+float3(.127,.264,.289)*(.022+.33*gloss+.18*rim),springs);
 plant+=reflectedRipples(l)*.69+slits(l)*.48;float4 zones=basins(l);
 float green=smoothstep(.015,.104,tint.g-tint.r+.019)*smoothstep(.06,.32,i.col.a);
 float lightBack=pow(saturate(dot(-v,normalize(float3(10.,39.,-7.)-l))),4.);
 plant+=minerals(l,n)*.47;
 plant+=green*(.42+.58*sky)*float3(.032,.081,.012)*(.28+zones.y*.84+.53*beam);
 plant+=float3(.32,.36,.061)*lightBack*green*(.18+.53*glow+.28*beam);
 plant+=float3(.006,.025,.012)*green*rim;
 float liveLeaf=max(green,_Grass>.5?1.:0.);
 float curl=saturate(.41+.42*n.y-.31*n.x+.26*n.z);
 float tip=_Grass>.5?smoothstep(.06,.96,i.col.a):smoothstep(.283,.357,i.col.a);
 float rootShade=_Grass>.5?smoothstep(.015,.49,i.col.a):.83+.17*tip;
 float warmth=saturate(.55*beam+.34*glow+.08);
 float3 radiance=float3(.127,.144,.028)*warmth+float3(.008,.018,.012);
 plant=lerp(plant,plant*(.56+.39*curl+.18*tip)*(.42+.58*rootShade)+radiance*curl*tip,liveLeaf);
 float petals=smoothstep(.493,.505,i.col.a)*(1.-smoothstep(.54,.618,i.col.a));
 if(_Grass<.5)plant*=1.+petals*(.57*curl-.27);
 if(_Grass<.5&&i.col.a<.03)plant=riverRock(l,n,plant);
 if(i.uv.y>=0.){
   float rib=1.-smoothstep(.012,.082,abs(i.uv.x-.5));
   float border=smoothstep(.34,.49,abs(i.uv.x-.5));
   float young=smoothstep(.04,.91,i.uv.y);
   float nearLeaf=1.-smoothstep(3.8,15.,d);
   float thin=lightBack*(.26+.74*warmth)*(.26+.74*young);
   plant*=lerp(float3(.75,.92,1.02),float3(.94,.977,.93),young);
   plant*=.90+.13*young+nearLeaf*(.136*rib-.065*border);
   plant+=float3(.28,.235,.047)*thin*(.42+.49*border);
   plant+=float3(.016,.021,.002)*nearLeaf*rib*young;
 }
 plant=aureoleShade(plant,n,v,sun.direction,.54*beam+.46*lightness,.091,.81);
 float3 paper=flecks(l.xz*.64+l.y*.21).rgb-.5;
 float sunlit=saturate(.49+.35*n.y+.39*beam);
 float3 chartreuse=lerp(float3(.48,.56,.21),float3(1.38,1.15,.45),sunlit);
 plant=plant*chartreuse+float3(.062,.065,.007)*sunlit*saturate(i.uv.y*1.4);
 plant*=.96+.64*paper.g+.43*paper.r;
 return half4(caveAir(plant,l,d),1);}
ENDHLSL
}

Pass{
 Tags{"LightMode"="ShadowCaster"}
 Cull Off ColorMask 0 ZWrite On
 HLSLPROGRAM
 #pragma vertex cast
 #pragma fragment castFrag
 #pragma multi_compile_vertex _ _CASTING_PUNCTUAL_LIGHT_SHADOW
 float3 _LightDirection;
 float3 _LightPosition;
 B cast(A a){
  B o=vert(a);
  #if defined(_CASTING_PUNCTUAL_LIGHT_SHADOW)
    float3 light=normalize(_LightPosition-o.w);
  #else
    float3 light=_LightDirection;
  #endif
  o.vertex=ApplyShadowClamping(TransformWorldToHClip(ApplyShadowBias(o.w,o.n,light)));return o;
 }
 half4 castFrag(B i):SV_Target {ClipFoliage(i);return 0;}
 ENDHLSL
}
Pass{
 Tags{"LightMode"="DepthOnly"}
 Cull Off ColorMask R ZWrite On
 HLSLPROGRAM
 #pragma vertex vert
 #pragma fragment depthOnly
 half4 depthOnly(B i):SV_Target{ClipFoliage(i);return i.vertex.zzzz;}
 ENDHLSL
}
Pass{
 Tags{"LightMode"="DepthNormals"}
 Cull Off ZWrite On
 HLSLPROGRAM
 #pragma vertex vert
 #pragma fragment normalFrag
 #pragma multi_compile_fragment _ _GBUFFER_NORMALS_OCT
 half4 normalFrag(B i):SV_Target{
   ClipFoliage(i);
   #if defined(_GBUFFER_NORMALS_OCT)
      return half4(PackFloat2To888(saturate(PackNormalOctQuadEncode(normalize(i.n))*.5+.5)),0);
   #else
      return half4(normalize(i.n),0);
   #endif
 }
 ENDHLSL
}
}}
