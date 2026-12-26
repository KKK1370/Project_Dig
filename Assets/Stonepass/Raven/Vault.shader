Shader "DigTPS/Raven/Vault"{
Properties{
_RavenBank("Cave floor and contacts",2D)="black"{}
_Gallery("West gallery",Float)=0 _Grain("Handmade grain",2D)="gray"{} _Banks("Banks",2D)="black"{} _Falls("Falls",Float)=0 _Reflections("Reflections",Cube)="black"{}}
SubShader{
Tags{"RenderPipeline"="UniversalPipeline" "RenderType"="Opaque" "Queue"="Geometry"}
 Cull Off
 ZWrite On
 HLSLINCLUDE
 #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
 #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/DeclareDepthTexture.hlsl"
 #include "../Lode/Weather.hlsl"
 #include "RavenBank.hlsl"
 #include "../Hollow/Riverbank.hlsl"
 #include "../Arbor/Minerals.hlsl"
 #include "../Gleam/Workshop.hlsl"
 float _Falls, _Gallery;
 TEXTURECUBE(_Reflections);SAMPLER(sampler_Reflections);
 static const float3 hub=float3(727.12,0,709.27);
 struct A{float4 p:POSITION;float3 n:NORMAL;float4 c:COLOR;float2 uv:TEXCOORD0;};
 struct B{float4 p:SV_POSITION;float3 w:TEXCOORD0;float3 n:TEXCOORD1;float4 c:COLOR;float2 uv:TEXCOORD2;};
 float hash(float2 x){float3 f=frac(x.xyx*float3(.1031,.1063,.0973));f+=dot(f,f.yzx+33.33);return frac((f.x+f.y)*f.z);}
 float noise(float2 p){float2 a=floor(p),u=frac(p);u=u*u*(3.-2.*u);return lerp(lerp(hash(a),hash(a+float2(1,0)),u.x),lerp(hash(a+float2(0,1)),hash(a+1.),u.x),u.y);}
 B vert(A i){
    B o;float3 w=TransformObjectToWorld(i.p.xyz);

    float3 q=w-hub;
    if(_Gallery>.5){
      w.x+=.59*sin(.74*q.y+.32*q.x)+.34*sin(.49*q.z+.91*q.y);
      w.z+=.56*sin(.45*q.y+.53*q.x);
      w.y+=.43*sin(.79*q.x+.63*q.z);
    }
    o.w=w-hub;o.n=TransformObjectToWorldNormal(i.n);o.p=TransformWorldToHClip(w);o.c=i.c;o.uv=i.uv;return o;
 }
// Screen-space mist, AO and focus must see the same surface as the colour pass.
 ENDHLSL
 Pass {
  Name "DepthOnly"
  Tags { "LightMode"="DepthOnly" }
  ColorMask R
  HLSLPROGRAM
  #pragma target 4.0
  #pragma vertex vert
  #pragma fragment depthFragment
  float depthFragment(B i):SV_Target { return i.p.z; }
  ENDHLSL
 }
 Pass {
  Name "DepthNormals"
  Tags { "LightMode"="DepthNormalsOnly" }
  HLSLPROGRAM
  #pragma target 4.0
  #pragma vertex vert
  #pragma fragment normalsFragment
  #pragma multi_compile_fragment _ _GBUFFER_NORMALS_OCT
  half4 normalsFragment(B i):SV_Target {
    float3 n=normalize(i.n);
    #if defined(_GBUFFER_NORMALS_OCT)
      return half4(PackFloat2To888(saturate(PackNormalOctQuadEncode(n)*.5+.5)),0);
    #else
      return half4(n,0);
    #endif
  }
  ENDHLSL
 }
 Pass {
  Tags {"LightMode"="UniversalForwardOnly"}
  HLSLPROGRAM
  #pragma target 4.0
  #pragma vertex vert
  #pragma fragment frag

 half4 frag(B i):SV_Target{
   float3 p=i.w,eye=_WorldSpaceCameraPos-hub;
   float d=distance(p,eye),t=_Time.y;
   float3 ray=(p-eye)/max(.0001,d);
   float3 n=normalize(i.n);
 float3 facet=normalize(cross(ddy(p),ddx(p)));
 n=normalize(lerp(n,facet*sign(dot(n,facet)),.255));
 float2 uv=float2(p.x+.642*p.z,p.y+.335*p.z-.248*p.x);
 float a=noise(uv*.129),b=noise(uv*.367+.26*a);
 float brush=a*.56+.29*b+.15*noise(uv*1.14);
 float lamina=frac(.193*p.y+.079*p.z-.027*p.x+.39*a+.109*b);
 float ledge=smoothstep(.03,.17,lamina)*(1.-smoothstep(.21,.46,lamina));
 float3 toLight=normalize(float3(10,39,-7)-p);
 float lit=saturate(dot(n,toLight)*.75+.25);
 float az=length((p.xz-float2(10,-7))/float2(19,13));
 float lip=1.-smoothstep(1.,1.51,az+.12*brush);
 // The imported formations do not use the cave mesh's vertex colour channels.
 if(_Gallery>.5){
   float2 plane=float2(p.x+.49*p.z,p.y+.21*p.x-.31*p.z);
   float cloud=noise(plane*.194+.52*a);
   float r=noise(plane*float2(.53,1.6)+.72*cloud);
   float ledges=frac((p.y-.18*p.x+.24*p.z)*.197+.37*cloud+.046*r);
   float ridge=smoothstep(.03,.19,ledges)*(1.-smoothstep(.34,.75,ledges));
   float ambient=saturate(.33+.67*dot(n,normalize(float3(.73,.63,.44))));
   float depth=smoothstep(84.,98.,-p.z);
   float3 cool=float3(.012,.023,.043);
   float3 rock=lerp(cool,float3(.088,.088,.095),ambient*(.55+.45*ambient));
      float fracture=abs(frac(.103*plane.x+.05*p.y+.28*cloud+.035*r)-.5);
   rock*=.57+.42*cloud+.37*ridge+.15*r;
   rock*=1.-.31*(1.-smoothstep(.003,.027,fracture))*smoothstep(.29,.67,cloud);
   rock+=float3(.023,.017,.009)*ridge*ambient*cloud;
   rock*=.42+.58*smoothstep(8.,16.,p.y+cloud*2.);
   rock=lerp(rock,float3(.011,.022,.047),.7*depth);
   rock+=float3(.043,.048,.009)*smoothstep(.48,.83,n.y+.16*r)*smoothstep(.24,.72,cloud);
   float3 grain=cork(p,n,.071);
   rock*=1.+.27*grain.g+.18*grain.b;
   return half4(caveAir(bankStone(rock,p,n,-ray,brush,r),p,d),1);
 }
 float3 base=lerp(float3(.002,.004,.014),float3(.055,.088,.127),lit*lit);
 base*=.56+.69*brush+.065*ledge;
 base+=float3(.112,.056,.022)*exp(-.057*distance(p,float3(10,39,-7)))*(.19+lit);
 base*=i.c.rgb+.16;
 float cleft=1.-smoothstep(.016,.158,max(i.c.r,max(i.c.g,i.c.b)));
 base*=1.-.91*cleft;
 float warm=smoothstep(34.,41.,p.y)*lip;
 base+=float3(.836,.469,.127)*warm*(.109+.9*lit);
 float ore=abs(frac(.084*p.y+.023*p.x-.017*p.z+.173*a+.15*b)-.5);
 float glints=smoothstep(.621,.751,brush)*smoothstep(12.,21.,p.y);
 base+=(1.-cleft)*glints*(1.-smoothstep(.001,.012,ore))*float3(.018,.098,.083)*(1.-lip);
 if(i.c.a>.7){
  base=i.c.rgb*(float3(.162,.252,.239)+float3(1.37,1.07,.328)*(.32+.68*lit));
  base+=float3(.358,.241,.024)*smoothstep(.33,.91,i.c.g);
 }
 if(i.c.a<.69){
   float2 axis=float2(.82*p.x+.58*p.z,p.y+.316*p.x-.147*p.z);
   float2 u=axis+float2(.26,.22)*a+.096*b;
   float s1=noise(u*float2(.74,2.93)+.28*brush);
   float s2=noise(u*float2(2.67,8.89)+.46*s1);
   float s3=noise(u*13.62+.33*s2);
   float lane=frac(u.y*.565+.316*a+.127*s1+.05*s2);
   float macro=abs(frac(.061*(p.x+.47*p.z-.37*p.y)+.138*a+.025*s1)-.5);
   float seam=(1.-smoothstep(.001,.011,macro))*smoothstep(.18,.62,b);
   float divide=(1.-smoothstep(.013,.086,abs(lane-.51)))*smoothstep(.36,.63,a+.17*s1);
   float marble=smoothstep(.22,.69,.55*s1+.22*s2+.17*s3+.16*a);
   float steep=smoothstep(.28,.76,n.y+.34*(b-.5));
   float satin=pow(1.-saturate(abs(dot(ray,n))),3.42);
   base*=.64+.357*marble+.18*s2+.15*s3;
   base*=1.-.255*seam-.07*divide;
   base+=float3(.011,.022,.032)*satin*(.26+s1);
   float bank=1.-smoothstep(3.6,9.4,distance(p.xz,float2(14.,-56.)));
   float wet=bank*(1.-smoothstep(2.32,4.95,p.y+.32*a));
   base+=bank*float3(.024,.048,.04)*(.34+marble)*(.32+.85*steep);
   base=lerp(base,base*float3(.57,.89,.626)+float3(.021,.043,.012)*s2,steep*bank*smoothstep(.36,.64,brush+.24*s1));
   base+=wet*float3(.017,.066,.067)*(.27+.68*steep+.42*satin)*(.66+.41*s2);
 }
 float rise=smoothstep(12.,43.,p.z);
 float ridges=noise(float2(p.x-.64*p.z,p.y*.74)*.155);
 float cuts=abs(frac(.11*(p.x+.7*p.z)+.034*p.y+.42*ridges+.035*b)-.5);
 float strata=abs(frac(.21*p.y+.035*p.z-.057*p.x+.68*ridges+.037*brush)-.5);
 float mask=(1.-smoothstep(.006,.027,cuts))*smoothstep(.33,.6,brush);
 base*=1.-.15*mask-.063*(1.-smoothstep(.01,.044,strata))*smoothstep(.26,.64,b);
 base=lerp(base,base*float3(1.41,.918,1.28),rise);
 base+=northLight(p)*.71+lanternSpill(p)*.42;
 float wetStreak=noise(float2(1.37*uv.x,.28*uv.y)+a);
 float rug=step(.57,i.c.a)*(1.-step(.65,i.c.a));
 float verdant=smoothstep(.29,.64,n.y+.54*(wetStreak-.51)+.52*(brush-.45));
 float mossy=saturate(rug+.42*verdant*(1.-smoothstep(12.,23.,p.y))*(1.-cleft));
 base=lerp(base,base*float3(.49,.91,.43)+float3(.01,.019,.011)*(.16+.91*brush+.41*wetStreak),mossy);
 if(i.c.a<.25 && cleft<.52)base=schist(base,p,n,a,b);
 if(i.c.a>.7)base+=float3(.144,.094,.015)*saturate(n.y*.65+.35)*lip;
 base+=reflectedRipples(p)+.51*slits(p);
 base*=.95+.047*noise(uv*5.13)+.044*noise(uv*12.37);float3 result=lerp(caveAir(base,p,d),base,lip*.93);
 result+=float3(.008,.029,.018)*smoothstep(4.,11.,p.x)*(1.-smoothstep(-49.,-40.,p.z))*(.36+.61*lit);result*=1.-.38*cleft*(1.-smoothstep(39.,83.,d));
 result=lerp(result,float3(.007,.059,.116),cleft*smoothstep(42.,108.,d)*.84);
 result+=float3(.012,.036,.062)*pow(1.-saturate(abs(dot(ray,n))),3.)*smoothstep(20.,32.,p.y)*(.26+lit)*(1.-cleft);
 if(i.c.a<.25)result=riverRock(p,n,result);
 result=poolRim(result,p,n,-ray);
 result=lerp(result,rockSkin(result,p,n,d,_Falls),.53);
 result=stainFoot(p,n,result,0.);
 result=exposure(p,n,result);
 float3 sunDir=normalize(float3(.35,1.,.69));
 result=aureoleShade(result,n,-ray,sunDir,saturate(.22+.37*lit+.22*dot(sunDir,n)+.32*lip),.108,.89);
 result=carvedStone(result,p,n,-ray,d,lit);
  float westLight=(1.-smoothstep(12.,51.,length((p.zy-float2(22.,28.))*float2(.78,1.))))*smoothstep(-42.,-86.,p.x);
 float skylip=length((p.xz-float2(8.6,-6.54))/float2(20.,15.));
 float bandSun=(1.-smoothstep(1.,1.34,skylip))*smoothstep(34.,41.,p.y);
 float shade=saturate(.48+.52*dot(n,normalize(float3(-88.,32.,22.)-p)));
 float dampStone=saturate(.23+.67*n.y+.57*(brush-.4));
 result*=lerp(float3(.45,.62,.71),float3(.88,.91,.95),saturate(.22+bandSun+.31*westLight));
 float westFace=smoothstep(-57.,-75.,p.x)*(1.-smoothstep(44.,60.,abs(p.z-21.)));
 float ridgeShade=.47+.53*saturate(dot(n,normalize(float3(.18,.76,-.51))));
 result*=lerp(1.,ridgeShade*(.83+.35*brush),westFace);
 result+=westFace*float3(.032,.049,.019)*smoothstep(.32,.69,n.y+.47*(brush-.5));
 result+=float3(.021,.064,.094)*westLight*(.19+.74*shade)*(.66+.61*a);
 result+=float3(.26,.129,.037)*bandSun*(.21+.82*lit);
 float mossCover=smoothstep(.19,.63,.73*dampStone+.47*a+.27*b-.24)*smoothstep(33.,39.,p.y)*(1.-smoothstep(1.13,1.48,skylip));
 if(i.c.a<.7)result=lerp(result,result*float3(.47,.73,.18)+float3(.186,.23,.017)*(.38+.62*lit),.83*mossCover);
 else result=lerp(result,result*float3(.82,1.04,.57),.8*bandSun);
 float springFace=smoothstep(11.,14.,p.x)*(1.-smoothstep(18.,22.,p.x))*smoothstep(-68.,-63.,p.z)*(1.-smoothstep(-51.,-46.,p.z))*smoothstep(4.,6.,p.y);
 float fault=abs(p.z+59.2-.37*(p.y-6.)+.52*abs(p.y-8.)+.23*(brush-.48));
 float fault2=abs(p.z+53.1+.24*(p.y-8.)+.22*(a-.5));
 float joint=1.-smoothstep(.034,.17,min(fault,fault2));
 result*=1.-.62*springFace*joint;
 result+=float3(.036,.03,.018)*springFace*smoothstep(.22,.69,n.y+.19*brush)*(.46+.61*b);
 float highSeep=smoothstep(12.,14.,p.x)*(1.-smoothstep(19.,23.,p.x))*smoothstep(-72.,-67.,p.z)*(1.-smoothstep(-53.,-47.,p.z));
 float faceSlope=smoothstep(.13,.66,n.y+.24*(b-.5));
 float darkStreak=noise(float2(.79*p.z-.14*p.y,.24*p.y)+.33*brush);
 result*=1.-.29*highSeep*smoothstep(.4,.71,darkStreak)*(1.-faceSlope);
 result+=float3(.032,.047,.012)*highSeep*faceSlope*smoothstep(.41,.77,brush+.18*a);
 float litMask=smoothstep(.044,.31,dot(result,float3(.33,.5,.17)));
 result*=lerp(float3(.67,.79,.85),float3(1.02,1.015,.992),litMask);
 result+=float3(.003,.008,.012)*(1.-litMask);
 float mistBand=min(length((p.xz-float2(-78.5,16.))*.78),length((p.xz-float2(-75.4,27.6))*.85));
 float springBand=length(float2(p.x-.88*p.y-10.32,p.z+56.92));
 float wetZone=max((1.-smoothstep(.74,2.64,springBand))*(1.-smoothstep(5.,6.4,p.y)),(1.-smoothstep(1.03,3.9,mistBand))*(1.-smoothstep(11.,17.,p.y)));
 float wetRock=saturate(wetZone*(.67+.42*b));
 result*=lerp(float3(1.,1.,1.),float3(.42,.69,.8),wetRock);
 result+=wetRock*float3(.061,.134,.16)*pow(1.-saturate(abs(dot(n,ray))),2.2)*(.36+.71*brush);
 float vault=smoothstep(15.,31.,p.y);
 float rake=saturate(.46+.54*dot(n,normalize(float3(9.,30.,-6.)-p)));
 result+=float3(.012,.028,.034)*vault*(.16+.84*rake)*(.32+.78*brush)*(1.-bandSun);
 result*=1.-.19*vault*(1.-rake)*(1.-brush);
 if(p.y<24.) result=bankStone(result,p,n,-ray,brush,wetStreak);
 return half4(result,1);
 }
 ENDHLSL
}
}}
