Shader "DigTPS/Raven/Valley"{
Properties{
_RavenBank("Cave floor and contacts",2D)="black"{}
_Grain("Handmade grain",2D)="gray"{}
_Apron("Removable boulder contact",2D)="black"{} _Banks("Banks",2D)="black"{}
_Ties("Track bed",Vector)=(6.5,19,.55,1)
_AxleOcclusion("Wagon footprint",2D)="black"{}
_GroundAO("Soil contact",2D)="black"{}
_Contact("Root shadows",2D)="black"{}
_Reflections("Lake panorama", Cube)="black"{}
_Bathymetry("Shallows",2D)="white"{}
_Ore("Seam",Float)=0
_Fronds("Canopy projection",2D)="white"{}
_Roots("Understory",2D)="white"{}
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
#include "../Lode/Weather.hlsl"
 #include "RavenBank.hlsl"
struct A{float4 vertex:POSITION;float4 col:COLOR;float3 norm:NORMAL;};
struct B{float4 vertex:SV_POSITION;float4 col:COLOR;float3 w:TEXCOORD0;float fog:TEXCOORD1;float3 n:TEXCOORD2;};
B vert(A a){B o;o.w=TransformObjectToWorld(a.vertex.xyz);o.n=TransformObjectToWorldNormal(a.norm);o.vertex=TransformWorldToHClip(o.w);o.fog=ComputeFogFactor(o.vertex.z);o.col=a.col;return o;}
TEXTURE2D(_Fronds); SAMPLER(sampler_Fronds);TEXTURE2D(_Roots);SAMPLER(sampler_Roots);TEXTURE2D(_Bed); TEXTURE2D(_Soil); SAMPLER(sampler_Soil);
TEXTURE2D(_Stone); TEXTURE2D(_Grass);TEXTURE2D(_RockN);TEXTURE2D(_SoilN);TEXTURE2D(_Waves);
TEXTURECUBE(_Reflections);SAMPLER(sampler_Reflections);
TEXTURE2D(_Bathymetry);SAMPLER(sampler_Bathymetry);
TEXTURE2D(_GroundAO);TEXTURE2D(_Contact); SAMPLER(sampler_Contact);
TEXTURE2D(_Apron); SAMPLER(sampler_Apron); float _Zone;float _Ore;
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
#include "../Timber/CutFace.hlsl"
#include "../Hollow/Patina.hlsl"
#include "../Arbor/Minerals.hlsl"
#include "../Glade/Clay.hlsl"
#include "../Gleam/Workshop.hlsl"
float4 _ThimbleFeet;
float vistaTrack(float2 shaft){
 float x=abs(dot(shaft,float2(-.515038,.857167))-5.25);
 float z=dot(shaft,float2(-.857167,-.515038));
 float off=abs(z-(12.84+clamp(round((z-12.84)/.78),0.,15.)*.78));
 float sleeper=1.-smoothstep(.006,.16,length(max(0.,float2(x-1.00,off-.089))));
 float rail=(1.-smoothstep(.062,.33,abs(x-.67)))*smoothstep(12.59,12.85,z)*(1.-smoothstep(24.9,25.1,z));
 float cart=1.-smoothstep(.44,1.29,length(float2(x,(z-16.08)*.61)));
 return (1.-.69*sleeper)*(1.-.46*rail)*(1.-.51*cart);
}
half4 frag(B i):SV_Target{
 float3 n=normalize(i.n);
 float3 world=i.w;
 float dist=distance(_WorldSpaceCameraPos,world);
 float2 p=world.xz+float2(.65,.95)*world.y;
 float3 tint=i.col.rgb;
 float3 emission=0.;
 float2 site=world.xz-float2(727.12,709.27);
 if(_Zone<.5 && dist<27.){
  float2 cr=site*float2(5.,6.);
  float2 grainSlope=float2(wave(cr),wave(cr+13.5))-.5;
  grainSlope+=.38*(float2(wave(cr*2.6),wave(cr.yx*2.8))-.5);
  n=normalize(n+float3(grainSlope.x,0.,grainSlope.y)*(.31*(1.-smoothstep(9.,27.,dist))));
 }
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
   mirror=pow(max(0.,mirror),1.11)*float3(.98,.975,.965);
   float3 soil=SAMPLE_TEXTURE2D(_Soil,sampler_Soil,q*.35+bend*.33).rgb;
   float3 base=lerp(float3(.044,.56,.45),float3(.013,.216,.276),smoothstep(.14,1.95,depth));
   base=lerp(float3(.16,.158,.091)+soil*.45,base,smoothstep(.0,.58,depth+.053*gust));
   float spec=pow(saturate(dot(rv,light.direction)),263.);
   float foam=1.-smoothstep(.006,.06,abs(depth-.046-.039*sin(3.*q.x+4.*q.y-t*1.7)-bend.x*.53));
   base*=float3(.84,1.075,1.21);
   float3 water=lerp(base*(.74+.34*gust),mirror,.145+.569*fr)+spec*light.color*1.67+.157*foam*gust+float3(.24,.34,.39)*max(0.,ring);
   return half4(MixFog(water*(.795+.205*FernLight(world)),saturate((408.-dist)/373.)),1);}

 float2 q=site;
 float laneClay=0.;
 float weather=FernLight(world);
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
  float grit=wave(q*6.7+float2(.3,b)*.56);
  float brush=(grit-.5)*.48+(wave(q*13.7)-.5)*.21;
  float feather=.063*(patches-.51)+.069*(wave(q*.86+.59*a)-.51)+.023*brush;
  float grass=smoothstep(-.059,.004,tint.g-tint.r+.048*(paint-.52)+feather);
  float shoulder=2.04+.29*sin(q.y*.72)+.86*(a-.5)+.31*(b-.5)+brush;
  float lane=smoothstep(-75.,-69.3,q.y)*(1.-smoothstep(-49.,-37.,q.y));
  grass=lerp(grass,smoothstep(shoulder-.56,shoulder+.67,road+feather*5.8),lane*(1.-smoothstep(4.,6.8,road)));
  float h=saturate(.4*patches+.47*paint+.22*tint.g);
  float3 green=lerp(float3(.069,.204,.083),float3(.329,.429,.127),smoothstep(.22,.64,h));
  green=lerp(green,float3(.133,.261,.078),.80*smoothstep(3.6,10.,world.y)+.31*cool);
  float3 clay=lerp(float3(.276,.164,.111),float3(.628,.334,.159),smoothstep(.29,.63,h));
  // Flecks of ochre, dry moss and grit fade away on oblique views.
  float crisp=1.-smoothstep(.016,.081,length(fwidth(q)));
  float2 hand=q+float2(.018,-.027)*wave(q*5.41);
  float scatter=wave(hand*12.62);
  float gravel=wave(hand*23.7);
  float edgeGrain=wave(hand*4.75);
  float margin=1.-smoothstep(.04,.69,abs(road-shoulder));
  float mixed=smoothstep(.34,.68,.62*edgeGrain+.27*scatter+.11*gravel);
  grass=lerp(grass,mixed,margin*.7*lane);
  float gritty=(scatter-.5)*.31+(gravel-.5)*.23;
  float dust=smoothstep(.54,.76,scatter+.24*(gravel-.5));
  float contrast=(.39*(edgeGrain-.5)*.81+gritty)*crisp;
  clay*=1.+contrast*.246;
  clay=lerp(clay,float3(.97,.606,.32),dust*.077*crisp);
  green*=1.+.29*contrast+.077*(wave(q*.72)-.5);
  green=lerp(green,float3(.55,.414,.073),crisp*.088*dust);
  float pathFray=smoothstep(.8,3.86,road)*(1.-smoothstep(5.3,7.1,road))*lane;
  grass=lerp(grass,smoothstep(.29,.65,grass+.54*(wave(q*1.056+.57*a)-.51)+.33*(wave(q*3.29)-.47)),pathFray*.89);
  laneClay=1.-grass;
  float lip=4.*grass*(1.-grass); green=lerp(green,float3(.31,.285,.113),.49*lip);
  float motes=smoothstep(.71,.86,grit)*smoothstep(.37,.64,b);
  float garden=smoothstep(.078,.71,weather+.4*route(world-float3(727.12,0,709.27))+.33*patches);
  green=lerp(float3(.115,.166,.155),green,garden);
  float3 albedo=lerp(clay,green,grass)*(1.-lip*.115+.088*motes);
  float shore=1.-smoothstep(-2.33,-1.47,world.y+.22*b);
  albedo=lerp(albedo,float3(.41,.303,.183),shore);
  float contact=SAMPLE_TEXTURE2D_LOD(_Bed,sampler_Soil,q/216.+.5,1.6).r;
  float gust=FernPulse(q);
  float2 flutter=q+float2(.13,.082)*sin(dot(q,float2(.47,.252))-1.81*_Time.y)+float2(.07,-.071)*sin(.93*_Time.y+q.y);
  float canopy=1.-SAMPLE_TEXTURE2D(_Fronds,sampler_Fronds,q/176.+.5).r;
  float specks=wave(flutter*2.13)+.37*wave(flutter*4.94)+.14*wave(flutter*.55);
  float opening=smoothstep(.736,1.054,specks);
  sun*=.87+.13*opening;
  float sunlit=aureoleBand(sun*saturate(.16+dot(light.direction,n)));
  float3 shade=lerp(float3(.185,.189,.269),float3(.118,.208,.223),grass);
  col=albedo*(shade+float3(1.108,.887,.546)*sunlit)+float3(.023,.028,.042)*(1.-sunlit);
  col*=(.878+.169*paint+.062*smoothstep(.43,.67,b)+.074*smoothstep(.43,.71,wave(q*5.76)))*lerp(.48,1.,contact);
  col*=1.+.185*gust*grass*sunlit;
  float cover=SAMPLE_TEXTURE2D_LOD(_Roots,sampler_Roots,q/176.+.5,4.2).r;
  float hollow=.57*smoothstep(.06,.89,1.-cover);
  col=lerp(col,col*float3(1.23,.766,.516),saturate(hollow*1.64)*grass);
  col*=lerp(float3(.126,.179,.286),float3(1.,1.,1.),1.-saturate(1.13*hollow))*(.81+.19*saturate(tint.g*4.4));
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
   float ndl=dot(n,normalize(lerp(light.direction,float3(-.71,.83,-.47),hero*.907)));
   float lightness=(.53*smoothstep(.152,.88,ndl)+.47*saturate(ndl*1.41-.168))*sun;
   if(hero>.5){
     float tilt=loc.y-.23*loc.x+1.88*wave(plate*.105)+.22*a;
     float ledge=frac((tilt-1.4)*.129);
     float lip=smoothstep(.12,.33,ledge)*(1.-smoothstep(.39,.68,ledge));
     float face=ndl-.445+.29*lip-.132*low+.178*smoothstep(10.,20.,loc.y)+.09*n.y;
     lightness=(.46*smoothstep(.09,.385,face)+.54*smoothstep(-.12,.73,face))*sun;
     crack+=.731*(1.-smoothstep(.007,.031,abs(ledge-.159)))*smoothstep(.36,.64,wave(plate*.112+11.));
   }
   float3 shade=lerp(float3(.061,.07,.128),float3(.187,.157,.218),saturate(.46+.54*n.y+.38*ndl+.2*(low-.5)));
   float3 high=lerp(float3(.618,.345,.195),float3(1.515,.851,.387),smoothstep(.44,1.,ndl));
   col=lerp(shade,high,aureoleBand(lightness));
   col*=lerp(.717,1.07,smoothstep(-.48,.75,n.y));
   col*=.949+.09*paint+.084*(wave(plate*.36)-.5);
   col*=1.-.493*saturate(crack)-.159*indent;
   if(hero>.5){
    // Offset, tapered fractures run across individual beds.
    float dx=loc.x-0.61*loc.y+0.12*loc.z+2.8*wave(plate*.18)+.49*a;
    float fracture=abs(frac(dx*.068)-.5)*14.71;
    float reach=smoothstep(.39,.63,wave(plate*.089+7.36))*(1.-smoothstep(.17,.43,cutDist));
    float split=1.-smoothstep(.01,.03+.143*reach,fracture);
    col*=1.-.64*split*reach;
   }
   if(hero>.5)col*=float3(1.003,.975,.936)*lerp(.71,1.04,smoothstep(.1,13.,loc.y));
   if(hero<.5){
    float2 facet=plate*.98+low*.3;
    float stria=wave(float2(facet.x*.75+.089*b,facet.y*2.83+.17*low));
    float grain=wave(plate*6.8+.36*a);
    float facing=smoothstep(.34,.72,low*.52+stria*.41+grain*.07);
    col*=.903+.13*facing+.028*grain+.044*stria;
    col+=float3(.074,.041,.02)*lightness*facing;
    col*=1.-.21*smoothstep(.53,.79,stria)*(1.-smoothstep(.034,.081,cutDist));
    float baseShadow=1.-smoothstep(.12,1.7,loc.y-2.32+.45*low);
    col*=1.-.237*baseShadow*(1.-smoothstep(10.,24.,length(loc.xz-float2(-10.,-69.))));

    col*=lerp(.54,1.15,saturate(tint.r*3.6));
    float moss=_Ore>.5?smoothstep(.44,.62,n.y+.35*(a-.5))*smoothstep(.28,.56,patches):0.;
    col=lerp(col,lerp(float3(.032,.12,.086),float3(.422,.589,.061),lightness),moss*.91);
    if(_Ore>.5 && length(q)>43.){
      // Sparse malachite staining along a broken band of quartz.
      float stratum=world.y+.123*q.x-.208*q.y+.73*low+.264*a+.085*b;
      float dz=abs(frac(stratum*.174)-.5)*5.747;
      float strength=smoothstep(.436,.732,wave(plate*.093+8.)+.164*(low-.5))*(1.-smoothstep(.36,.81,n.y));
      float width=.055+.245*wave(plate*.52)+.074*paint;
      float age=strength*(1.-smoothstep(width*.5,width*2.23,dz));
      float mineral=strength*(1.-smoothstep(width*.27,width,dz));
      float glint=smoothstep(.34,.694,b*.62+a*.38);
      col=lerp(col,float3(.044,.145,.14)*(.68+lightness),age*.77);
      float3 quartz=lerp(float3(.067,.291,.254),float3(.569,.604,.464),glint);
      col=lerp(col,quartz*(.451+.736*lightness),mineral*.88);
    }
   }else{
    col*=lerp(float3(.59,.645,.86),float3(1.,1.,1.),smoothstep(-.6,6.,loc.y+.96*low));
   }
 }else{
   // Light planes cut through the spurs. Keep the back ridge cool.
   float band=tint.r;
   float3 planeN=normalize(cross(ddy(world),ddx(world)));
   if(dot(planeN,n)<0.)planeN=-planeN;
   float3 slope=normalize(lerp(n,planeN,.39));
   float2 ridgeUV=q*.056+float2(.025,.036)*world.y;
   float folds=wave(ridgeUV)+.26*wave(2.87*ridgeUV);
   float lightFace=dot(slope,normalize(float3(-.798,.663,-.38)));
   float face=.65*smoothstep(-.04,.51,lightFace+.143*(folds-.6))+.35*saturate(.36+lightFace);
   float rock=smoothstep(4.,24.,world.y+folds*12.-slope.y*19.);
   float3 dark=lerp(float3(.021,.089,.082),float3(.092,.105,.187),rock);
   float3 day=lerp(float3(.188,.258,.106),float3(.401,.291,.232),rock);
   float3 stone=lerp(dark,day,face);
   float eroded=wave(ridgeUV*2.25+folds*.59+world.y*.062);
   float strata=frac(.068*world.y+dot(q,float2(.012,-.01))+.386*folds);
   float shoulder=smoothstep(.19,.3,strata)*(1.-smoothstep(.31,.63,strata));
   stone*=.772+.287*eroded+.158*shoulder;
   stone+=.033*shoulder*smoothstep(.39,.69,eroded)*float3(1.,.765,.46);
   float faults=wave(q*.167+world.y*.049)+.13*folds;
   float ledge=frac(world.y*.127+.41*folds+.014*dot(q,float2(.73,.24)));
   stone*=.819+.224*folds+.12*faults-.097*(1.-smoothstep(.017,.097,ledge))*smoothstep(.39,.74,faults);
   float2 ledges=float2(dot(q,float2(.71,.64))*.263,world.y*.332+.24*eroded);
   float fractures=wave(ledges+folds*.67);
   float bench=smoothstep(.57,.683,fractures)*smoothstep(.22,.7,folds);
   stone*=1.+.13*bench-.12*smoothstep(.34,.54,fractures)*rock;
   float cap=world.y+8.4*(faults-.53)+9.*slope.y+7.*(folds-.59);
   float snow=smoothstep(87.,93.,cap)*smoothstep(.13,.56,slope.y+.183*folds);
   stone=lerp(stone,lerp(float3(.277,.331,.498),float3(1.08,.841,.586),face),snow*.86);
   float air=.158+.283*band+.122*smoothstep(78.,305.,dist)+.133*(1.-smoothstep(9.,48.,world.y));
   return half4(lerp(stone,float3(.249,.411,.589),air),1);}
 col*=lerp(.51,1.,ao);
 float3 locP=world-float3(727.12,0,709.27);
 float beam=windowLight(locP);
 float gold=route(locP);
 float back=exp(-.007*dot(site-float2(-10.,-71.),site-float2(-10.,-71.)));
 float3 airLight=nearWater(locP);
 if(_Zone<.5){
   float pool=exp(-.045*(site.x-6.)*(site.x-6.)-.016*(site.y+60.)*(site.y+60.));
   float steep=smoothstep(.31,.74,1.-n.y);
   col=lerp(col,float3(.113,.106,.154)*(.5+paint),steep);
   float3 moss=col*float3(.059,.184,.224)+float3(.003,.011,.02);
   float lit=max(beam,gold*(.36+.198*patches));
   float3 warmth=lerp(float3(1.064,.867,.719),float3(1.51,1.186,.632),beam);
   col=lerp(moss,col*warmth,lit)+back*col*float3(.236,.13,.077)+.29*pool*airLight;
   float2 ue=site+float2(.36,.29)*(b-.5)+.097*(paint-.55);
   float beds=wave(ue*float2(.63,1.19)+.49*patches);
   float chip=wave(ue*float2(2.83,4.94));
   float mossMask=smoothstep(.33,.689,beds+.53*(a-.54)+.21*(chip-.51))*smoothstep(-.092,-.018,tint.g-tint.r+.026*(b-.5));
   float shade=.77+.35*chip+.091*wave(ue*11.);
   col=lerp(col,col*float3(.71,1.09,.827)*shade+.009*float3(.5,.97,.47),.88*mossMask);
   float wet=smoothstep(.39,.71,.66*patches+.34*beds+.14*(chip-.5)+.26*pool);
   col*=1.-.34*wet;
   float low=smoothstep(.958,.999,n.y);
   float2 riv=ue*float2(.64,1.22);
   float basin=wave(riv+1.87)+.28*(beds-.51)+.099*(chip-.54)+.08*(a-.5);
   float puddle=low*smoothstep(.718,.817,basin)*(1.-.85*mossMask)*smoothstep(-1.9,-.47,world.y);
   float2 rr=site+float2(.07,.033)*sin(.92*_Time.y+site.y);
   float ripple=wave(rr*float2(6.,13.))-.5;
   float3 rv=reflect(-view,normalize(float3(.04*ripple,1.,.021*(b-.5))));
   float spec=pow(saturate(1.-view.y),3.);
   float2 target=site+rv.xz*(39.-world.y)/max(.12,rv.y);
   float opening=1.-smoothstep(.72,1.25,length((target-float2(10,-7))/float2(19,14)));
   float3 shine=float3(.022,.056,.082)+float3(.04,.112,.171)*spec+float3(.32,.219,.099)*opening;
   col=lerp(col,col*.28+shine*(.81+.4*ripple),puddle*.91);
   col+=shine*wet*.147*spec*low;
   float fleck=leafSun(skyPlane(locP)+float2(1.23,-.59));
   float glitter=smoothstep(.36,.68,.56*patches+.44*beds);
   col*=1.+(fleck-.48)*(.41*gold+.25*beam);
   col+=float3(.097,.054,.011)*glitter*fleck*(gold+.57*beam)*sun;
   col*=1.-.27*pool*(1.-smoothstep(2.23,2.32,world.y));
   float4 contactData=SAMPLE_TEXTURE2D(_Contact,sampler_Contact,site/168.+.5);
   float2 aoShade=contactData.rg;
   float tuft=smoothstep(.35,.65,.64*beds+.2*b+.19*chip);
   float spread=smoothstep(-.075,-.016,tint.g-tint.r+.021*(paint-.5));
   float blend=4.*spread*(1.-spread);
   col=lerp(col,float3(.076,.076,.038)*(.57+lit)*(.64+.37*tuft),blend*.39);
   col=lerp(col,col*float3(.68,1.14,.75),tuft*spread*.47);
   float2 tc=site+float2(.131,-.092)*wave(site*.79);
   float fine=wave(13.13*tc);
   float flakes=wave(35.77*tc);
   float pepper=smoothstep(.66,.84,flakes)*smoothstep(.21,.65,fine);
   float vein=wave(float2(tc.x+tc.y*.61,tc.y-tc.x*.71)*float2(4.56,12.48));
   float cut=abs(vein-.5);
   float focus=1.-smoothstep(8.,27.,dist);
   float broken=1.-smoothstep(.006,.058,cut);
   float relief=.15*(fine-.5)+.073*(flakes-.51)+.18*(vein-.5)+.047*pepper-.034*broken;
   float mantle=smoothstep(.27,.724,patches+.29*(chip-.54)+.2*(fine-.52));
   col*=1.+.43*relief*focus*(1.-puddle)+.27*(mantle-.5);
   col=lerp(col,col*float3(.74,.869,.901),wet*(.62+.3*mantle));
   col=lerp(col,float3(.025,.032,.042)*(.55+.51*chip),.18*wet*mantle);
   float transition=smoothstep(.09,.88,tuft+.32*(fine-.5)+.21*(flakes-.5));
   float matMix=smoothstep(.11,.72,.24*spread+.49*tuft+.54*(mantle-.51)+.19*(chip-.57));
   col=lerp(col,col*float3(.55,1.15,.81)+float3(.005,.016,.006),matMix*(.42+.22*transition)*(1.-.88*gold)*(1.-puddle));
   float scatter=smoothstep(.65,.89,chip*.44+fine*.29+flakes*.34);
   col+=float3(.023,.018,.011)*scatter*(.2+.8*lit)*focus*(1.-puddle);
   col=lerp(col,col*float3(1.17,.98,.84)+float3(.019,.004,.0),gold*.67);
   // Retain the large painted shapes; use colour-neutral texture detail on the near ground.
   float2 soilUV=site*.287+float2(.029*patches,.043*b);
   float2 sodUV=float2(dot(site,float2(.81,-.59)),dot(site,float2(.59,.81)))*.452+.034*paint;
   float3 dirt=SAMPLE_TEXTURE2D(_Soil,sampler_Soil,soilUV).rgb;
   float3 dirtBase=SAMPLE_TEXTURE2D_BIAS(_Soil,sampler_Soil,soilUV,3.9).rgb;
   float3 turf=SAMPLE_TEXTURE2D(_Grass,sampler_Soil,sodUV).rgb;
   float3 turfBase=SAMPLE_TEXTURE2D_BIAS(_Grass,sampler_Soil,sodUV,3.7).rgb;
   float soilMicro=clamp(dot((dirt-dirtBase)/(dirtBase+.075),float3(.31,.5,.19)),-.46,.48);
   float turfMicro=clamp((turf.g-turfBase.g)/(turfBase.g+.065),-.46,.5);
   float3 gritN=UnpackNormal(SAMPLE_TEXTURE2D(_SoilN,sampler_Soil,soilUV));
   float greenBed=saturate(.85*mossMask+.47*matMix-.34*gold);
   float small=lerp(soilMicro,turfMicro,greenBed);
   float surface=dot(gritN.xy,float2(-.38,.62));
   float heroDetail=(1.-smoothstep(5.,22.,dist))*(1.-.93*puddle);
   col*=1.+heroDetail*(small*.425+surface*(.094-.056*greenBed)+.04*(flakes-.52));
   col*=1.-.39*aoShade.r;
   col+=float3(.047,.026,.119)*contactData.b;
   col+=float3(.022,.08,.093)*contactData.a*spec;
   col+=float3(.006,.139,.116)*aoShade.g*(.65+.41*fine)*(1.-.52*aoShade.r);
   col+=float3(.003,.012,.014)*wet*low*focus;
   float2 flank=float2(site.y*.83+site.x*.66,locP.y+.24*site.y);
   float faint=wave(flank*.37);
   float gritSlope=wave(flank*float2(1.03,4.74)+.29*faint);
   float seamSlope=wave(flank*float2(.25,1.91)+.49*faint);
   float3 slate=float3(.011,.022,.036)*(.29+faint*.73+.49*gritSlope+.46*seamSlope);
   slate+=float3(.002,.008,.003)*smoothstep(.42,.59,faint+.16*gritSlope);
   col=lerp(col,slate,smoothstep(.23,.61,1.-n.y));
   col+=float3(.004,.048,.036)*aoShade.g;
   float4 area=basins(locP);
   float bankLine=exp(-1.4*abs(locP.y+2.27))*area.x;
   float underfoot=wet*low*(1.-.86*mossMask);
   float sheen=saturate(.68*puddle+.34*underfoot+.35*bankLine);
   float3 dampNormal=normalize(n+float3(.086*(fine-.51)+.03*ripple,0,.079*(chip-.5)));
   float3 dampReflection=reflect(-view,dampNormal);
   float3 reflected=SAMPLE_TEXTURECUBE_LOD(_Reflections,sampler_Reflections,dampReflection,3.33-2.26*puddle).rgb;
   float grazing=pow(1.-saturate(dot(dampNormal,view)),3.);
   float3 gleam=lerp(float3(.58,.79,1.),float3(1.,.78,.46),saturate(area.w+gold));
   col+=sheen*(reflected*(.076+.23*grazing)+gleam*opening*(.041+.091*grazing)*(.35+.65*fine));
   col+=minerals(locP,n)*(.16+.21*mantle+.26*sheen);
   col+=float3(.009,.038,.006)*area.y*mossMask*(.55+.45*beds);
   col+=float3(.11,.055,.019)*area.w*max(0.,.49+.46*chip)*exp(-.018*abs(site.x+8.)*abs(site.x+8.));
   col=lerp(col,schist(col,locP,n,a,b),steep*.4);
   col=approach(col,locP,n,view,dist,greenBed,wet,small,surface);
   col=earthSkin(col,locP,n,dist,greenBed,wet,small,puddle);
 }else if(_Zone>3.5){
   float cap=smoothstep(.3,1.,beam*.464+.62*smoothstep(10.,19.,locP.y)+.11*a);
   float3 indirect=col*float3(.312,.426,.619)+float3(.011,.015,.032);
   float3 key=col*float3(1.77,1.197,.777)+float3(.325,.132,.033)*smoothstep(11.,19.,locP.y+.83*a);
   col=lerp(indirect,key,.07+.93*aureoleBand(cap));
   col+=float3(.076,.049,.023)*beam*exp(-max(0.,locP.y)*.59);
   col+=float3(.005,.016,.032)*exp(-.28*max(0.,locP.y));
   float2 cutUV=float2(locP.x+.72*locP.z,locP.y-.186*locP.x+.26*locP.z);
   float mineral=wave(cutUV*float2(.57,1.38)+.246*b);
   float vein=wave(cutUV*float2(1.27,4.36)+.38*mineral+.47*a);
   float rockGrain=wave(cutUV*11.3+.37*b);
   float layerMark=smoothstep(.42,.74,.61*mineral+.32*vein+.16*rockGrain);
   float wetFace=1.-smoothstep(.4,4.2,locP.y+.87*mineral);
   col*=.878+.157*layerMark+.062*vein+.042*(rockGrain-.5);
   col*=lerp(float3(.71,.854,.942),float3(1.,1.,1.),1.-wetFace);
   float3 pulp=cork(locP,n,.064);
   float3 chips=cork(locP,n,.198);
   float value=dot(col,float3(.29,.56,.15));
   float3 ochre=float3(.104,.061,.038)*(.78+.33*n.y)+value*float3(.925,.694,.48);
   col=lerp(col*float3(1.16,.947,.76),ochre,.56);
   col+=float3(.19,.116,.039)*smoothstep(.51,.89,cap);
   col*=max(.35,1.+.28*pulp.g+.41*pulp.b+.38*chips.g+.32*chips.b+.29*chips.r);
   float seamX=locP.x+.13*locP.z+.16;
   float seamY=11.+.368*seamX+.005*seamX*seamX+.14*sin(.94*seamX)+.27*wave(locP.xy*.99);
   float mark=abs(locP.y-seamY);
   float slice=(1.-smoothstep(.015,.095+.037*vein,mark))*(1.-smoothstep(5.,14.,abs(seamX+2.)))*(1.-smoothstep(-19.,-9.,locP.z));
   col*=1.-.67*slice;
   col=aureoleShade(col,n,view,light.direction,cap,.25,1.);
   float floorY=SAMPLE_TEXTURE2D_LOD(_Apron,sampler_Apron,(locP.xz*2.+80.5)/161.,0.).r;
   float floorGap=max(0.,locP.y-floorY);
   col*=1.-float3(.78,.73,.64)*(.54*exp(-floorGap*4.6)+.46*exp(-floorGap*.86));
   return half4(lerp(col,float3(.045,.091,.143),.11*saturate(dist/63.)),1);
 }else{
   float3 dark=col*float3(.055,.136,.264)+float3(.002,.008,.018);
   dark+=float3(.004,.021,.022)*smoothstep(.11,.89,n.y);
   float emerald=smoothstep(.69,.792,wave(locP.xz*.184+locP.y*.083)+.18*paint);
   float seam=abs(frac(.16*locP.y+.054*locP.x+.097*locP.z+.12*a+.19*patches+.023*b+.012*wave(p*7.))-.5);
   dark+=float3(.068,.274,.211)*emerald*(1.-smoothstep(.001,.014,seam))*(.18+.72*smoothstep(.37,.77,paint));
   col=lerp(dark,col*float3(1.86,1.35,.65),beam);
   col+=.52*airLight+.41*gold*col+back*float3(.033,.018,.009);
   float2 slip=float2(locP.x+.59*locP.z,locP.y+.28*locP.z-.14*locP.x);
   float bedrock=wave(slip*float2(.82,3.66)+.38*a);
   float foliation=wave(slip*float2(3.16,11.)+.17*b);
   col*=.915+.136*bedrock+.045*foliation;
   float bend=wave(slip*.145);
   float riftDistance=abs(frac(.203*slip.y+.068*slip.x+.59*bend+.054*bedrock)-.5);
   float joints=abs(frac(.131*slip.x-.054*slip.y+.28*bend+.039*foliation)-.5);
   float worn=(1.-smoothstep(.006,.024,riftDistance))*smoothstep(.32,.66,bedrock+.27*foliation);
   col*=.83+.371*bend-.092*worn-.13*(1.-smoothstep(.002,.012,joints))*smoothstep(.32,.66,bend);
   col=schist(col,locP,n,a,b);
   col+=col*.69*gold+float3(.117,.068,.024)*gold*saturate(n.y);
 }
 col+=reflectedRipples(locP)+slits(locP)*(.39+.61*saturate(n.y));
 if(dist<55.)col+=.57*torch(world,n);
 col+=lanternSpill(locP)*(.48+.51*saturate(n.y))+.48*northLight(locP);
 float2 shaft=world.xz-float2(728.12,644.27);
 if(_Zone<.5){
   float embed=SAMPLE_TEXTURE2D(_GroundAO,sampler_Contact,locP.xz/168.+.5).r;
   col*=1.-.68*embed;
 }
 if(_Zone<.5){
   float2 wUV=(locP.xz-float2(-4.69,-76.11))/15.+.5;
   float2 shade=SAMPLE_TEXTURE2D(_AxleOcclusion,sampler_AxleOcclusion,wUV).rg;
   float3 dim=float3(.77,.69,.51);
   col*=1.-dim*shade.g;
   col*=(1.-.79*shade.r)*vistaTrack(shaft);
 }else if(_Zone>2.5&&_Zone<3.5){
   col=cutFace(col,locP,n,world,dist);
   float3 fn=cross(ddy(world),ddx(world));
   fn*=rsqrt(max(dot(fn,fn),1e-18))*sign(dot(fn,n));
   col=cleave(col,locP,n,fn,dist);
 }
 col=lampFade(col,locP,n);
 if(_Zone>.5&&_Zone<3.5)col=riverRock(locP,n,col);
 if(_Zone>2.5 && _Zone<3.5)col=lerp(col,rockSkin(col,locP,n,dist,0.),.56);
 if(_Zone<.5||(_Zone>2.5&&_Zone<3.5)){
    col=stainFoot(locP,n,col,1.-step(.5,_Zone));
    col=exposure(locP,n,col);
 }
 float facingSun=saturate(dot(n,light.direction)*.74+.33);
 float lightField=saturate(beam*.58+facingSun*(.26+.35*sun)+.41*gold);
 col=aureoleShade(col,n,view,light.direction,lightField,_Zone<.5?.006:.132,.95);
 if(_Zone<.5){
    float3 chip=flecks(locP.xz*.326).rgb-.5;
    float3 corkDust=flecks(locP.xz*.114).rgb-.5;
    float track=laneClay;
    float y=dot(col,float3(.26,.61,.13));
    float tx=dot(shaft,float2(-.515038,.857167))-5.25;
    float tz=dot(shaft,float2(-.857167,-.515038));
    float rebed=(1.-smoothstep(.9,1.85,abs(tx)+.22*(paint-.45)))*smoothstep(4.5,6.8,tz)*(1.-smoothstep(12.14,12.8,tz));
    float3 baseEarth=float3(.223,.162,.085)*(.80+.32*paint+.14*a);
    col=lerp(col,baseEarth,rebed*.83);
    y=dot(col,float3(.26,.61,.13));
    float3 feltGrass=float3(.79,.88,.292)*y+float3(.037,.052,.004);
    float3 loam=(y+.037)*float3(1.48,.906,.55);
    col=lerp(col,lerp(feltGrass,loam,track),.64);
    col*=max(.37,1.+chip.r*.33+chip.g*.36+chip.b*.31+.27*corkDust.g+.21*corkDust.b);
    float trailX=site.x-1.7+6.1*smoothstep(-71.,-46.,site.y);
    float spot=exp(-.064*trailX*trailX-.0023*(site.y+63.)*(site.y+63.));
    col*=.825+.293*sun;
    col+=float3(.162,.081,.023)*spot*sun*(.73+.42*corkDust.g);
    // Low-contrast clay washes, pooled moisture follows ground height near both shores.
    float2 soilUV=site*float2(.31,.48)+float2(.33*patches,.21*paint);
    float wash=.6*wave(soilUV)+.4*wave(soilUV*2.7+.18*a);
    float mud=smoothstep(.41,.72,wash+.16*(a-.5)+.07*(b-.5));
    float bankR=1.-smoothstep(4.,12.,length((site-float2(10.,-59.))*float2(1.,.57)));
    float bankL=1.-smoothstep(12.,27.,length((site-float2(-61.,23.))*float2(1.,.78)));
    float soak=max(bankR*(1.-smoothstep(2.32,3.38,world.y)),bankL*(1.-smoothstep(-2.2,-.57,world.y)));
    float damp=saturate(soak*(.36+.64*mud)+.37*mud*track);
    col=lerp(col,col*float3(.85,.66,.57),track*mud*.61);
    col*=lerp(float3(1.,1.,1.),float3(.41,.57,.69),damp);
    float sheen=pow(saturate(dot(reflect(-view,n),normalize(float3(.22,.37,.89)))),23.);
    col+=float3(.074,.093,.11)*sheen*damp;
    // Bounce from the two lamps on the outer arch.
    float2 yardP=site-float2(1.,-65.);
    float2 porch=float2(dot(yardP,float2(-.515038,.857167))-5.25,dot(yardP,float2(-.857167,-.515038))-14.32);
    float2 toPost=float2(abs(porch.x)-2.62,porch.y);
    float bounce=exp(-dot(toPost,toPost)*.106)*smoothstep(.2,.89,n.y);
    col+=float3(.217,.073,.017)*bounce*(.84+.28*wash)*(.97+.03*sin(4.22*_Time.y))*ao;
    float toe=SAMPLE_TEXTURE2D(_Apron,sampler_Apron,site/88.+.5).r;
        float steepBack=smoothstep(70.,85.,-site.y)*(1.-smoothstep(.54,.96,n.y));
    col=lerp(col,col*float3(.33,.38,.53)+float3(.006,.011,.021),steepBack);
    col*=1.-float3(.92,.89,.82)*sqrt(toe);
    col*=bootShadow(world,n);
   }else col=carvedStone(col,locP,n,view,dist,lightField);
   float win=smoothstep(-12.,-55.,locP.x)*(1.-smoothstep(36.,76.,abs(locP.z-3.)));
 if(_Zone<.5){
   float bed=.52*wave(site*.76+.37*patches)+.29*wave(site*1.63)+.19*wave(site*5.65+.28*paint);
   float tintMask=smoothstep(.22,.75,bed);
   float edgeFade=1.-smoothstep(7.,19.,length(site-float2(1.,-68.)));
   float streak=.57*wave(site*float2(.77,1.67)+.58*a)+.27*wave(site*2.41+.35*b)+.16*wave(site*6.64);
   float loamy=smoothstep(.42,.72,streak+.125*(paint-.5));
   col=lerp(col,col*float3(.57,.67,.64),edgeFade*loamy*.62);
   float growth=smoothstep(.42,.69,bed+.34*(streak-.46))*(1.-smoothstep(.41,.92,laneClay));
   col+=edgeFade*growth*float3(.041,.056,.002);
   col+=edgeFade*laneClay*float3(.038,.024,.014)*smoothstep(.41,.66,bed-.17*loamy);
   col*=lerp(float3(.72,.75,.77),float3(1.11,1.07,.94),tintMask);
   float pathShadow=1.-smoothstep(3.,16.,length(site-float2(-1.,-69.)));
   float dapple=smoothstep(.25,.71,.67*wave(site*.52+.33*patches)+.33*wave(site*1.24));
   float carpet=smoothstep(.43,.71,bed+.33*(streak-.46)+.13*wave(site*11.1))*(1.-smoothstep(.31,.81,laneClay));
   float soilWet=smoothstep(.47,.76,streak+.26*(patches-.52)+.18*(wave(site*.39+.26*a)-.5))*laneClay;
   col=lerp(col,col*float3(.62,.96,.55)+float3(.016,.031,.006),.8*carpet);
   col*=1.-float3(.36,.27,.15)*soilWet;
   col+=float3(.044,.054,.072)*soilWet*pow(1.-saturate(dot(view,n)),3.)*(.35+.64*bed);
   col*=lerp(1.,.67+.38*dapple,pathShadow);
 }
 if(_Zone<.5){
    float4 imprint=bankData(site);
    float2 strokes=float2(.83*site.x+.55*site.y,-.55*site.x+.83*site.y);
    float clod=wave(strokes*float2(2.44,5.81)+float2(paint,b)*.47);
    float scuff=wave(strokes*float2(6.7,15.21)+clod*.81);
    float upClose=1.-smoothstep(11.,33.,dist);
    float split=laneClay+.24*(clod-.5)+.12*(scuff-.5);
    float soilLine=smoothstep(.36,.62,split);
    float edge=1.-smoothstep(.05,.47,abs(laneClay-.51));
    float3 ochre=float3(1.29,.926,.68), turf=float3(.83,1.09,.56);
    float bedLight=dot(col,float3(.27,.63,.1));
    col=lerp(col,lerp(turf,ochre,soilLine)*bedLight,.51*edge);
    col*=1.+upClose*(.19*(clod-.5)+.134*(scuff-.5))*(.66+.34*soilLine);
    float dampRim=imprint.b*(.57+.43*clod);
    col=lerp(col,col*float3(.76,1.03,.77),dampRim);
    col*=1.-.46*imprint.b-.26*imprint.a*(1.-imprint.b);
 } else if(_Zone>2.5&&_Zone<3.5){
    float fault=wave(float2(locP.x*.37+locP.z*.28,locP.y*.41+locP.z*.15));
    col=bankStone(col,locP,n,view,fault,b);
 }

 if(_Zone<2.5)col*=float3(.83,.891,.934);
 col+=win*float3(.026,.064,.073)*(.24+.76*saturate(dot(n,normalize(float3(-1,.65,.4)))));
 float3 outCol=caveAir(col,locP,dist);
 if(_Zone<.5)outCol=lerp(outCol,col,.23);
 return half4(outCol,1);}
ENDHLSL
}
UsePass "Universal Render Pipeline/Lit/ShadowCaster"
UsePass "Universal Render Pipeline/Lit/DepthOnly"
UsePass "Universal Render Pipeline/Lit/DepthNormals"
}}
