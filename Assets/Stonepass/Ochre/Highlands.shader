Shader "DigTPS/Ochre/Valley"{
Properties{
_Reflections("Lake panorama", Cube)="black"{}
_Bathymetry("Shallows",2D)="white"{}
_Ore("Seam",Float)=0
_Bed("Grounding",2D)="white"{}
_Soil("Soil",2D)="white"{}
_Stone("Rocks",2D)="white"{}
_Grass("Grass",2D)="white"{}
[Normal]_RockN("Rock normal",2D)="bump"{}
[Normal]_SoilN("Soil normal",2D)="bump"{}
[Normal]_Waves("Waves",2D)="bump"{}
 _Zone("Zone",Float)=0 _BaseMap("Map",2D)="white"{} _BaseColor("Tint",Color)=(1,1,1,1) _Cull("Cull",Float)=2 _Cutoff("Clip",Float)=0}
SubShader{
Tags{"RenderType"="Opaque" "RenderPipeline"="UniversalPipeline"}
Pass{
Tags{"LightMode"="UniversalForwardOnly"}
HLSLPROGRAM
#pragma vertex vert
#pragma fragment frag
#pragma multi_compile_fog
#pragma multi_compile_fragment _ _SCREEN_SPACE_OCCLUSION
#pragma multi_compile _ _MAIN_LIGHT_SHADOWS _MAIN_LIGHT_SHADOWS_CASCADE
#pragma multi_compile_fragment _ _SHADOWS_SOFT _SHADOWS_SOFT_LOW _SHADOWS_SOFT_MEDIUM _SHADOWS_SOFT_HIGH
#include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
#include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"
struct A{float4 vertex:POSITION;float4 col:COLOR;float3 norm:NORMAL;};
struct B{float4 vertex:SV_POSITION;float4 col:COLOR;float3 w:TEXCOORD0;float fog:TEXCOORD1;float3 n:TEXCOORD2;};
B vert(A a){B o;o.w=TransformObjectToWorld(a.vertex.xyz);o.n=TransformObjectToWorldNormal(a.norm);o.vertex=TransformWorldToHClip(o.w);o.fog=ComputeFogFactor(o.vertex.z);o.col=a.col;return o;}
TEXTURE2D(_Bed); TEXTURE2D(_Soil); SAMPLER(sampler_Soil);
TEXTURE2D(_Stone); TEXTURE2D(_Grass);TEXTURE2D(_RockN);TEXTURE2D(_SoilN);TEXTURE2D(_Waves);
TEXTURECUBE(_Reflections);SAMPLER(sampler_Reflections);
TEXTURE2D(_Bathymetry);SAMPLER(sampler_Bathymetry);
float _Zone;float _Ore;
float Hash(float2 p){float3 q=frac(float3(p.xyx)*float3(.103,.111,.137));q+=dot(q,q.yzx+32.15);return frac((q.x+q.z)*q.y);}
float wave(float2 p){float2 t=floor(p),u=frac(p);u=u*u*(3.-2.*u);return lerp(lerp(Hash(t),Hash(t+float2(1,0)),u.x),lerp(Hash(t+float2(0,1)),Hash(t+1),u.x),u.y);}
float circleWave(float2 p,float t,float period,float phase){
 float tick=t/period+phase;
 float age=frac(tick)*period;
 float2 jitter=(float2(Hash(floor(tick)+phase),Hash(floor(tick)-4.3))-.5)*3.1;
 float d=length(p-jitter);
 float x=d-age*.85;
 float weight=smoothstep(0.,.21,age)*(1.-smoothstep(.21,2.45,age));
 float front=smoothstep(-.51,-.14,x)*(1.-smoothstep(0.,.105,x));
 return weight*front*sin(x*34.);
}
float3 torch(float3 w,float3 n){
 float3 q=w-float3(728.12,5.25,644.27);
 float2 u=float2(dot(q.xz,float2(-.515038,.857167)),dot(q.xz,float2(-.857167,-.515038)));
 float2 off=float2(2.62-abs(u.x-5.25),2.9-abs(u.y-17.22));
 float ds=dot(off,off)+q.y*q.y;
 float hot=saturate(1.-ds*.053);
 float3 delta=float3(-.515038,0,.857167)*off.x*sign(u.x-5.25)+float3(-.857167,0,-.515038)*off.y*sign(u.y-17.22);
 delta.y=-q.y;
 float t=_Time.y+step(5.25,u.x)*1.71+step(17.22,u.y)*3.13;
 float flutter=1.+.075*sin(t*4.22)+.048*sin(t*9.4+.8*sin(t*1.8))+.025*sin(t*19.1);
 return flutter*float3(1.,.416,.086)*(5.7*hot*hot/(.45+ds))*(.35+.65*saturate(dot(n,normalize(delta+.0005))));
}
half4 frag(B i):SV_Target{
 float3 n=normalize(i.n);
 float3 world=i.w;
 float dist=distance(_WorldSpaceCameraPos,world);
 float2 p=world.xz+float2(.65,.95)*world.y;
 float3 tint=i.col.rgb;
 float3 emission=0.;
 float2 site=world.xz-float2(727.12,709.27);
 float cool=smoothstep(28.,52.,-site.x)*smoothstep(-15.,11.,site.y);
 float2 wagon=site-float2(-4.68,-76.11);
 float warm=1.-smoothstep(1.8,10.5,length(wagon));
 float3 view=GetWorldSpaceNormalizeViewDir(world);
 Light light=GetMainLight(TransformWorldToShadowCoord(world));
 if(_Zone>1.5&&_Zone<2.5){
   float t=_Time.y;
   float2 q=world.xz-float2(727.12,709.27);
   float2 bath=(q*2.+256.5)/513.;
   float depth=4.*SAMPLE_TEXTURE2D(_Bathymetry,sampler_Bathymetry,bath).r;
   float2 w1=UnpackNormal(SAMPLE_TEXTURE2D(_Waves,sampler_Soil,world.xz*.142-float2(.017,.009)*t)).xy;
   float2 w2=UnpackNormal(SAMPLE_TEXTURE2D(_Waves,sampler_Soil,world.zx*.318+float2(-.022,.007)*t)).yx;
   float gust=wave(q*.29-float2(.34,.14)*t);
   float2 bend=(w1+w2)*(.024+.062*gust)+float2(.006,.01)*sin(q.x*5.+q.y*2.-t*2.);
   float ring=0.;
   if(dist<52.){
     ring=circleWave(q-float2(-56.8,20.7),t,6.7,.06)+circleWave(q-float2(-60.3,26.1),t,7.31,.55)+circleWave(q-float2(-61.2,12.9),t,9.15,.21)+circleWave(q-float2(-66.3,29.8),t,6.51,.76)+circleWave(q-float2(-65.7,21.7),t,8.65,.31);
     ring*=smoothstep(.08,.47,depth)*(1.-smoothstep(29.,50.,dist));bend+=float2(.03,.086)*ring;
   }
   float3 wn=normalize(float3(bend.x,1,bend.y));
   float3 rv=reflect(-view,wn);
   float fr=pow(1.-saturate(dot(view,wn)),3.);
   float2 uv=q+float2(61.9,-23.7);
   float3 lookup=normalize(rv+float3(uv.x,0,uv.y)/36.);
   lookup.y=max(.006,lookup.y);
   float3 mirror=SAMPLE_TEXTURECUBE_LOD(_Reflections,sampler_Reflections,lookup,.51+.81*gust).rgb;
   mirror=pow(max(0.,mirror),1.11)*float3(.84,.954,1.04);
   float3 soil=SAMPLE_TEXTURE2D(_Soil,sampler_Soil,q*.35+bend*.33).rgb;
   float3 base=lerp(float3(.044,.56,.45),float3(.008,.225,.345),smoothstep(.14,1.95,depth));
   base=lerp(float3(.16,.158,.091)+soil*.45,base,smoothstep(.0,.58,depth+.053*gust));
   float spec=pow(saturate(dot(rv,light.direction)),263.);
   float foam=1.-smoothstep(.006,.06,abs(depth-.046-.039*sin(3.*q.x+4.*q.y-t*1.7)-bend.x*.53));
   base*=float3(.84,1.075,1.21);
   float3 water=lerp(base*(.74+.34*gust),mirror,.136+.67*fr)+spec*light.color*1.67+.157*foam*gust+float3(.24,.34,.39)*max(0.,ring);
   return half4(MixFog(water,saturate((322.-dist)/303.)),1);}

 float2 q=site;
 float sun=light.shadowAttenuation;
 float ao=GetScreenSpaceAmbientOcclusion(GetNormalizedScreenSpaceUV(i.vertex)).indirectAmbientOcclusion;
 float a=wave(p*.64);
 float b=wave(p*2.57+.54*a);
 float paint=.47*a+.29*b+.24*wave(p*6.);
 float patches=wave(q*.201+.24*a+.12*b);
 float3 col;
 if(_Zone<.5){
  // Grass and ochre meet in a ragged but unbroken edge.
  float centre=1.75-6.3*smoothstep(-69.,-47.,q.y)+.61*sin(.28*(q.y+70.));
  float road=abs(q.x-centre);
  float grass=smoothstep(-.061,-.015,tint.g-tint.r+.051*(paint-.52));
  float shoulder=2.04+.26*sin(q.y*.72)+1.32*(a-.5)+.49*(b-.5)+.25*(wave(q*9.)-.5);
  float lane=smoothstep(-75.,-69.3,q.y)*(1.-smoothstep(-49.,-37.,q.y));
  grass=lerp(grass,smoothstep(shoulder-.225,shoulder+.143,road),lane*(1.-smoothstep(4.,6.8,road)));
  float h=saturate(.4*patches+.47*paint+.22*tint.g);
  float3 green=lerp(float3(.217,.301,.028),float3(.502,.565,.061),smoothstep(.22,.64,h));
  green=lerp(green,float3(.148,.305,.061),.80*smoothstep(3.6,10.,world.y)+.31*cool);
  float3 clay=lerp(float3(.827,.276,.061),float3(1.098,.418,.137),smoothstep(.29,.63,h));
  float3 albedo=lerp(clay,green,grass);
  float shore=1.-smoothstep(-2.33,-1.47,world.y+.22*b);
  albedo=lerp(albedo,float3(.41,.303,.183),shore);
  float contact=SAMPLE_TEXTURE2D(_Bed,sampler_Soil,q/216.+.5).r;
  float sunlit=sun*saturate(.16+dot(light.direction,n));
  float3 shade=lerp(float3(.152,.197,.345),float3(.066,.204,.303),grass);
  col=albedo*(shade+float3(.98,.883,.61)*sunlit)+float3(.011,.034,.067)*(1.-sunlit);
  col*=(.878+.169*paint+.062*smoothstep(.43,.67,b)+.074*smoothstep(.43,.71,wave(q*5.76)))*lerp(.48,1.,contact);
  col*=.81+.19*saturate(tint.g*4.4);
 }else if(_Zone>2.5){
   // Cut sandstone. Strata wrap around all sides of the monolith.
   float hero=step(3.5,_Zone);
   float3 loc=world-float3(727.12,0,709.27);
   float2 plate=float2(loc.x+.37*loc.z,loc.y+.34*loc.z);
   float low=wave(plate*.139);
   float layer=loc.y-.178*loc.x+.036*loc.z+1.59*wave(plate*.082)+.48*wave(plate*.26)+.088*(a-.5);
   float t=frac(layer*lerp(.324,.164,hero)+.135*low+.46);
   float cutDist=abs(t-.5);
   float gate=smoothstep(.287,.68,low*.67+.33*wave(plate*.253));
   float crack=gate*(1.-smoothstep(.002,.019+fwidth(t)*.14,cutDist));
   float shelf=smoothstep(.01,.064,t-.5)*(1.-smoothstep(.066,.239,t-.5))*gate;
   float indent=smoothstep(.005,.037,.5-t)*(1.-smoothstep(.036,.156,.5-t))*gate;
   float joint=abs(frac((loc.x+loc.z*.86-loc.y*.5+1.68*low+.33*a)*.092)-.5);
   crack+=.73*(1.-smoothstep(.001,.009,joint))*smoothstep(.51,.79,wave(plate*.211))*(1.-smoothstep(.19,.45,cutDist));
   n=normalize(n+float3(.022*(b-.5),.41*shelf-.33*indent+.095*(low-.5),.013*(a-.5)));
   float ndl=dot(n,light.direction);
   float lightness=(.53*smoothstep(.152,.88,ndl)+.47*saturate(ndl*1.41-.168))*sun;
   if(hero>.5){
     float tilt=loc.y-.23*loc.x+1.88*wave(plate*.105)+.22*a;
     float ledge=frac((tilt-1.4)*.129);
     float lip=smoothstep(.12,.33,ledge)*(1.-smoothstep(.39,.68,ledge));
     float face=ndl-.445+.29*lip-.132*low+.178*smoothstep(10.,20.,loc.y)+.09*n.y;
     lightness=(.46*smoothstep(.09,.385,face)+.54*smoothstep(-.12,.73,face))*sun;
     crack+=.731*(1.-smoothstep(.007,.031,abs(ledge-.159)))*smoothstep(.36,.64,wave(plate*.112+11.));
   }
   float3 shade=lerp(float3(.049,.074,.173),float3(.176,.181,.279),saturate(.46+.54*n.y+.38*ndl+.2*(low-.5)));
   float3 high=lerp(float3(.54,.353,.242),float3(1.45,.854,.496),smoothstep(.44,1.,ndl));
   col=lerp(shade,high,lightness);
   col*=lerp(.717,1.07,smoothstep(-.48,.75,n.y));
   col*=.949+.09*paint+.084*(wave(plate*.36)-.5);
   col*=1.-.664*saturate(crack)-.159*indent;
   if(hero>.5){
    // Offset, tapered fractures run across individual beds.
    float dx=loc.x-0.61*loc.y+0.12*loc.z+2.8*wave(plate*.18)+.49*a;
    float fracture=abs(frac(dx*.068)-.5)*14.71;
    float reach=smoothstep(.39,.63,wave(plate*.089+7.36))*(1.-smoothstep(.17,.43,cutDist));
    float split=1.-smoothstep(.01,.03+.143*reach,fracture);
    col*=1.-.64*split*reach;
   }
   if(hero>.5)col*=float3(.935,.971,1.02)*lerp(.71,1.04,smoothstep(.1,13.,loc.y));
   if(hero<.5){
    col*=lerp(.54,1.15,saturate(tint.r*3.6));
    float moss=_Ore>.5?smoothstep(.44,.62,n.y+.35*(a-.5))*smoothstep(.28,.56,patches):0.;
    col=lerp(col,lerp(float3(.032,.12,.086),float3(.422,.589,.061),lightness),moss*.91);
   }else{
    col*=lerp(float3(.59,.645,.86),float3(1.,1.,1.),smoothstep(-.6,6.,loc.y+.96*low));
   }
 }else{
   float lit=saturate(.36+.69*dot(n,light.direction));
   col=lerp(float3(.045,.194,.382),float3(.112,.43,.81),lit);
   return half4(lerp(col,float3(.201,.536,1.05),.08+.76*smoothstep(122.,349.,dist)),1);}
 col*=lerp(.52,1.,ao);
 if(dist<48.) col+=.39*torch(world,n);
 float2 yard=world.xz-float2(728.12,644.27);
 float dark=smoothstep(13.9,23.9,dot(yard,float2(-.857167,-.515038)))*(1.-smoothstep(2.8,3.55,abs(dot(yard,float2(-.515038,.857167))-5.25)));
 col*=1.-dark*.95;col*=1.-.42*smoothstep(9.,15.,dot(yard,float2(-.857167,-.515038)))*(1.-smoothstep(3.,6.,abs(dot(yard,float2(-.515038,.857167))-5.25)));
 float fog=1.-exp(-.0093*max(0.,dist-22.));
 if(_Zone>3.5) fog*=.18;
 return half4(lerp(col,float3(.067,.369,.738),fog),1);}
ENDHLSL
}
UsePass "Universal Render Pipeline/Lit/ShadowCaster"
UsePass "Universal Render Pipeline/Lit/DepthOnly"
UsePass "Universal Render Pipeline/Lit/DepthNormals"
}}
