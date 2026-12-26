Shader "DigTPS/Mica/Valley"{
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
float soilCrack(float2 p){
 float2 cell=floor(p),pt=frac(p);
 float n1=4.,n2=4.;
 [unroll]for(int j=-1;j<=1;j++)[unroll]for(int k=-1;k<=1;k++){
  float2 o=float2(j,k);float2 h=o+cell;
  float2 v=o+.5+.87*(float2(Hash(h),Hash(h+51.3))-.5)-pt;
  float a=dot(v,v);n2=min(n2,max(n1,a));n1=min(n1,a);
 }
 return sqrt(n2)-sqrt(n1);
}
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
   float3 base=lerp(float3(.043,.245,.191),float3(.009,.078,.102),smoothstep(.14,1.95,depth));
   base=lerp(float3(.16,.158,.091)+soil*.45,base,smoothstep(.0,.58,depth+.053*gust));
   float spec=pow(saturate(dot(rv,light.direction)),263.);
   float foam=1.-smoothstep(.006,.06,abs(depth-.046-.039*sin(3.*q.x+4.*q.y-t*1.7)-bend.x*.53));
   base*=float3(.84,1.075,1.21);
   float3 water=lerp(base*(.74+.34*gust),mirror,.17+.71*fr)+spec*light.color*1.67+.157*foam*gust+float3(.24,.34,.39)*max(0.,ring);
   return half4(MixFog(water,saturate((322.-dist)/303.)),1);}
 float moist=0.;float a=wave(p*float2(.72,1.28));
 float b=wave(p*float2(4.1,5.1)+a*.78);
 float grain=wave(p*float2(18.7,22.1));
 float texel=(1.-smoothstep(.3,1.1,length(fwidth(p)*19.)));
 tint*=.862+.172*a+.102*b+.128*(grain-.5)*texel;
 if(_Zone<.5){
  float2 uv=i.w.xz*.273+.021*a;
  float2 local=world.xz-float2(727.12,709.27);
  float sweep=smoothstep(-76.,-70.,local.y)*(1.-smoothstep(-54.,-42.,local.y));
  float centre=1.75-6.3*smoothstep(-69.,-47.,local.y)+.61*sin(.28*(local.y+70.));
  float worn=abs(abs(local.x-centre+.054*(a-.5))-1.01);
  float rut=(1.-smoothstep(.045,.21,worn))*sweep*(.42+.58*wave(p*.53));
  float3 gravel=SAMPLE_TEXTURE2D(_Soil,sampler_Soil,uv).rgb;
  float3 turf=SAMPLE_TEXTURE2D(_Grass,sampler_Soil,uv*.79).rgb;
  float meadow=smoothstep(-.057,.013,tint.g-tint.r+.038*(a-.5)+.023*(b-.5));
  float3 detail=lerp(gravel,turf,meadow);
  float shadeDtl=dot(detail,float3(.299,.587,.114));
  float rain=wave(p*.131)+.38*(a-.5)+.26*(b-.5);
  tint*=lerp(.65,1.36,smoothstep(.014,.206,shadeDtl));
  tint*=lerp(float3(.746,.799,.87),float3(1.06,1.,.94),smoothstep(.17,.74,rain));
  tint=lerp(tint,detail*.72,.125);
  tint*=lerp(float3(1.065,.985,.945),float3(.757,.918,.929),meadow);
  if(dist<26.){
    float dirt=(1.-meadow*.96)*(1.-smoothstep(12.,26.,dist));
    float broken=wave(local*.511+grain*.063);
    float dry=smoothstep(.45,.73,broken*.8+grain*.2);
    float2 warped=local*float2(2.2,2.64)+.22*float2(b,grain)+.076*wave(local*12.);
    float crack=soilCrack(warped);
    float joint=(1.-smoothstep(.005,.064,crack));
    tint*=1.-.51*joint*dry*dirt;
    tint+=.022*dry*dirt*smoothstep(.041,.085,crack)*(1.-smoothstep(.085,.135,crack));
    moist=dirt*(1.-smoothstep(.24,.414,broken+.11*(a-.5)+.09*(grain-.5)));
    tint*=lerp(float3(1.,1.,1.),float3(.51,.568,.635),moist);
   }
  float contact=SAMPLE_TEXTURE2D(_Bed,sampler_Soil,local/216.+.5).r;
  float verge=sweep*smoothstep(1.3,2.78,abs(local.x-centre)+.85*(a-.5)+.47*(b-.5))*(1.-smoothstep(3.,6.,abs(local.x-centre)));
  float patch=smoothstep(.33,.62,.58*wave(local*.48)+.21*a+.21*b);
  tint=lerp(tint,turf*float3(.46,.66,.375)+float3(.049,.081,.008),verge*patch*.67);
  tint*=1.-rut*.235-.16*patch*(1.-meadow);
  float wet=1.-smoothstep(-2.29,-1.76,world.y+.15*(b-.5));
  tint=lerp(tint,float3(.078,.071,.042)+gravel*.25,wet*.81);
  tint*=lerp(float3(.37,.423,.476),float3(1.,1.,1.),contact);
  float3 grainN=UnpackNormal(SAMPLE_TEXTURE2D(_SoilN,sampler_Soil,uv));
  n=normalize(n+float3(grainN.x,.0,grainN.y)*.31);}
 if(_Zone>2.5){
  float3 a3=pow(abs(n),4.);a3/=max(.001,dot(a3,float3(1,1,1)));
  float3 loc=world*.142+.006*b;
  float levels=world.y+.189*world.x-.079*world.z+.42*wave(p*.48)+.084*a;
  float bedding=wave(float2(levels*1.67,world.z*.105));
  float split=(1.-smoothstep(.025,.136,abs(frac(levels*.657)-.5)))*smoothstep(.3,.69,wave(p*.41));
  tint*=lerp(float3(.63,.729,.854),float3(1.09,1.025,.93),.45*bedding+.55*wave(p*.215))*(1.-split*.44);
  float ledge=smoothstep(.09,.43,n.y+.51*(a-.5))*smoothstep(.4,.69,.62*wave(p*.39)+.38*b);
  tint=lerp(tint,tint*float3(.512,.755,.32),ledge*.81);
  float3 detail=SAMPLE_TEXTURE2D(_Stone,sampler_Soil,loc.xy).rgb*a3.z+SAMPLE_TEXTURE2D(_Stone,sampler_Soil,loc.zy).rgb*a3.x+SAMPLE_TEXTURE2D(_Stone,sampler_Soil,loc.xz).rgb*a3.y;
  float3 coarse=UnpackNormal(SAMPLE_TEXTURE2D(_RockN,sampler_Soil,loc.xy));
  float3 small=UnpackNormal(SAMPLE_TEXTURE2D(_RockN,sampler_Soil,loc.zy*3));
  float face=dot(detail,float3(.3,.59,.11));
  tint*=.55+1.04*smoothstep(.021,.275,face);
  tint*=.89+.18*wave(world.xy*float2(.19,1.24)+.3*a);
  tint=lerp(tint,tint*float3(.46,.68,.28),smoothstep(.56,.82,n.y)*smoothstep(.28,.72,a));
  n=normalize(n+.46*(coarse.xyz-float3(0,0,1))+.24*(small.zyx-float3(1,0,0)));}
 if(_Zone>2.5){
    float moss=smoothstep(.39,.74,a*.67+.33*b)*smoothstep(.12,.67,n.y+.25*(a-.5));
    tint=lerp(tint,float3(.077,.119,.033)*(.48+.64*b+.42*grain),moss*.81);
    if(_Ore>.5){
     float3 q=world-float3(727.12,0,709.27);
     float2 cut=float2(q.x*.62+q.z*.94,q.y);
     float low=wave(cut*.31);
     float thread=q.y+.32*q.x+.17*q.z+.68*low+.24*wave(cut*2.38)+.048*wave(cut*9.65);
     float fork=abs(frac(thread*.232+.039*low)-.5)*3.54;
     float seam=min(fork,abs(fork-.52*low+.21*b)*1.92);
     float gate=smoothstep(.408,.723,low*.45+.55*wave(cut*.7))*(1.-smoothstep(.32,.86,n.y));
     float rim=gate*(1.-smoothstep(.065,.29,seam));
     float band=gate*(1.-smoothstep(.015,.062+.036*b,seam));
     float flake=smoothstep(.27,.64,grain*.6+b*.4);
     tint=lerp(tint,float3(.018,.101,.084),rim*.64);
     tint=lerp(tint,lerp(float3(.084,.295,.246),float3(.627,.341,.074),flake),band*.88);
     emission+=band*(.27+.73*flake)*float3(.128,.075,.036);
    }
 }
 float shade=light.shadowAttenuation;
 float filtered=wave(world.xz*.39-float2(.15,.063)*_Time.y)+.16*wave(world.xz*2.-.22*_Time.y);
 shade*=1.-.23*smoothstep(.45,.76,filtered)*smoothstep(3.,11.,abs(world.x-727.12));
 float diffuse=saturate(dot(n,light.direction)*.81+.19);
 float ao=GetScreenSpaceAmbientOcclusion(GetNormalizedScreenSpaceUV(i.vertex)).indirectAmbientOcclusion;
 float3 sky=float3(.218,.296,.437)*(.81+.31*n.y);
 sky+=warm*float3(.14,.082,.033)+cool*float3(.006,.063,.098);
 float3 col=tint*(sky*lerp(.34,1.,ao)+.75*light.color*diffuse*shade*lerp(.71,1.,ao));
 col+=moist*(.038*sky+.17*pow(saturate(dot(normalize(view+light.direction),n)),32.)*light.color*shade+.052*pow(1.-saturate(dot(n,view)),3.));
 if(_Zone>.5&&_Zone<1.5){
   float haze=.089+.385*smoothstep(94.,315.,dist)+.155*(1.-smoothstep(5.,68.,world.y));
   float crease=wave(world.xz*.036+world.y*.014)*.72+.28*wave(world.xz*.155);
   col*=.69+.56*crease+.28*saturate(dot(n,light.direction));
   col+=float3(.084,.092,.108)*smoothstep(39.,87.,world.y+17.*(crease-.5));
   col=lerp(col,float3(.162,.262,.40),haze);
   col=lerp(col,float3(.45,.611,.749),saturate(.00229*(dist-114)));
   return half4(col,1);}
 float mist= (1.-exp(-.0053*max(0.,dist-17.)))*saturate(1.-world.y*.032);
 col=lerp(col+emission,lerp(float3(.286,.414,.503),float3(.211,.452,.529),cool),mist*.56);
 col*=lerp(float3(1.,1.,1.),float3(1.2,1.061,.933),warm);
 col+=warm*float3(.026,.009,.001)*saturate(n.y);
 if(dist<48.) col+=tint*torch(world,n);
 float2 yard=world.xz-float2(728.12,644.27);
 float dark=smoothstep(13.9,23.9,dot(yard,float2(-.857167,-.515038)))*(1.-smoothstep(2.8,3.55,abs(dot(yard,float2(-.515038,.857167))-5.25)));
 col*=1.-dark*.945;
 return half4(MixFog(col,i.fog),1);}
ENDHLSL
}
UsePass "Universal Render Pipeline/Lit/ShadowCaster"
UsePass "Universal Render Pipeline/Lit/DepthOnly"
UsePass "Universal Render Pipeline/Lit/DepthNormals"
}}
