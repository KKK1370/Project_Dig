Shader "DigTPS/Raven/Lake"{
Properties{_Wick("Boat lantern",Vector)=(0,0,0,0) _Reflections("Reflections",Cube)="black"{}}
SubShader{
Tags{"RenderPipeline"="UniversalPipeline" "RenderType"="Transparent" "Queue"="Transparent-50"}
Pass{
 Tags {"LightMode"="UniversalForwardOnly"}
 Blend SrcAlpha OneMinusSrcAlpha Cull Off ZWrite Off
 HLSLPROGRAM
 #pragma target 4.0
 #pragma vertex vert
 #pragma fragment frag
 #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
 #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/DeclareDepthTexture.hlsl"
 #include "../Lode/Weather.hlsl"
 TEXTURECUBE(_Reflections);SAMPLER(sampler_Reflections);
 float4 _Wick; static const float3 hub=float3(727.12,0,709.27);
 struct A{float4 p:POSITION;float3 n:NORMAL;float4 c:COLOR;float2 uv:TEXCOORD0;};
 struct B{float4 p:SV_POSITION;float3 w:TEXCOORD0;float3 n:TEXCOORD1;float4 c:COLOR;float2 uv:TEXCOORD2;};
 float hash(float2 x){float3 f=frac(x.xyx*float3(.1031,.1063,.0973));f+=dot(f,f.yzx+33.33);return frac((f.x+f.y)*f.z);}
 float noise(float2 p){float2 a=floor(p),u=frac(p);u=u*u*(3.-2.*u);return lerp(lerp(hash(a),hash(a+float2(1,0)),u.x),lerp(hash(a+float2(0,1)),hash(a+1.),u.x),u.y);}
 float3 wavelet(float2 p,float2 origin,float age){
   float2 delta=p-origin;
   float len=length(delta);
   float front=len-age*.83;
   float train=smoothstep(-.38,-.11,front)*(1.-smoothstep(.012,.098,front));
   float env=(1.-smoothstep(.24,1.73,age))*smoothstep(.011,.105,age)*train;
   return float3(delta/max(.001,len)*sin(41.*front),.49+.51*cos(41.*front))*env;
 }
 B vert(A i){
    B o;float3 w=TransformObjectToWorld(i.p.xyz);

    o.w=w-hub;o.n=TransformObjectToWorldNormal(i.n);o.p=TransformWorldToHClip(w);o.c=i.c;o.uv=i.uv;return o;
 }
 half4 frag(B i):SV_Target{
   float3 p=i.w,eye=_WorldSpaceCameraPos-hub;
   float d=distance(p,eye),t=_Time.y;
   float3 ray=(p-eye)/max(.0001,d);
   float2 uv=GetNormalizedScreenSpaceUV(i.p);
 float raw=SampleSceneDepth(uv);
 float faceZ=max(.01,-TransformWorldToView(hub+p).z);
 float thickness=max(0.,LinearEyeDepth(raw,_ZBufferParams)-faceZ)*d/faceZ;
 float depth=thickness*max(.125,-ray.y);
 float2 v=mul(float2x2(.791,.612,-.612,.791),p.xz);v+=.344*float2(sin(.53*t+v.y*1.54),cos(v.x*.812+.217*t));
 float w=noise(v*1.38+float2(.25,-.177)*t)+.341*noise(3.43*v+.33*t);
 float a=noise(v*float2(1.38,5.73)+.45*w-.386*t);
 float b=noise(v*float2(3.91,1.46)+.72*w+.417*t);
 float3 ring=0;
 float poolEdge=distance(p.xz,float2(12.36,-56.93));
 if(p.x>0.){
   ring=wavelet(p.xz,float2(7.46,-61.74),dripAge(0))+wavelet(p.xz,float2(9.08,-57.81),dripAge(1))+wavelet(p.xz,float2(8.33,-63.51),dripAge(2));
   ring+=wavelet(p.xz,float2(12.35,-56.93),frac(.847*t)*1.43)*.72;
 }else{
   ring=wavelet(p.xz,float2(-56.8,20.7),dripAge(3))+wavelet(p.xz,float2(-60.3,26.1),dripAge(4));
 }
 if(p.x>0.) {
   ring+=.72*wavelet(p.xz,float2(11.86,-55.74),frac(t*.93+.16)*1.21);
   ring+=.67*wavelet(p.xz,float2(12.48,-58.04),frac(t*.81+.47)*1.23);
   ring+=wavelet(p.xz,float2(7.08,-54.41),dripAge(5));
 }else ring+=wavelet(p.xz,float2(-57.24,15.81),dripAge(6));
 float ageA=t-_TraverseRippleA.w,ageB=t-_TraverseRippleB.w;
 if(ageA>=0&&ageA<1.72&&abs(_TraverseRippleA.y-p.y)<.32)ring+=wavelet(p.xz,_TraverseRippleA.xz,ageA)*1.29;
 if(ageB>=0&&ageB<1.72&&abs(_TraverseRippleB.y-p.y)<.32)ring+=wavelet(p.xz,_TraverseRippleB.xz,ageB);
 float basinMask=smoothstep(-28.,-9.,p.x);
 float2 longWave=float2(sin(dot(p.xz,float2(.84,.51))-.67*t),cos(dot(p.xz,float2(-.43,1.17))+.52*t));
 float waterFall=1.-smoothstep(.6,4.8,poolEdge);
 float2 bend=ring.xy*.052+longWave*.013+float2(a-.5,b-.5)*(.03+.035*basinMask+.081*waterFall);
 float2 west0=p.xz-float2(-76.72,15.87),west1=p.xz-float2(-73.75,27.16);
 float2 emanate=p.x>0.?p.xz-float2(12.24,-56.93):(dot(west0,west0)<dot(west1,west1)?west0:west1);
 float rdist=length(emanate);
 float envelope=1.-smoothstep(.33,4.2+2.*(1.-basinMask),rdist);
 float swell=sin(9.23*rdist-5.24*t+1.77*w)+.47*sin(15.*rdist-8.63*t+1.13*b);
 bend+=emanate/max(.13,rdist)*(.053*envelope*swell)+longWave*.007;
 float3 n=normalize(float3(bend.x,1,bend.y));
 float3 r=reflect(ray,n);
 float shallow=1.-smoothstep(.021,.68,depth);
 float3 reflectCol=SAMPLE_TEXTURECUBE_LOD(_Reflections,sampler_Reflections,r,.62+.38*waterFall).rgb;
 float3 col=lerp(float3(.002,.049,.081),float3(.023,.252,.196),shallow);
 col*=.597+.38*noise(v*.72);
 float pools=1.-smoothstep(.2,1.,length((p.xz-float2(10.76,-59.))/float2(5.5,10.6)));
 col=lerp(col,col*float3(.65,.59,.84),pools*.79);
 col+=float3(.003,.061,.071)*(1.-pools)*shallow;
 float light=exp(-.091*pow(abs(p.x-7.),2.))*(1.-smoothstep(6.,15.,abs(p.z+60.)));
 float snell=pow(saturate(1.+dot(n,ray)),4.);
 col+=.146*snell*float3(.121,.414,.621);
 float3 skyMirror=reflectCol*(.29+.465*snell);
 col=lerp(col*float3(.52,.85,1.02),col,basinMask)+skyMirror;
 col+=float3(.001,.036,.056)*(1.-basinMask)*(.53+.41*w);
 col+=float3(.003,.035,.006)*basinMask*shallow;
 float shine=smoothstep(.66,.884,a+.28*(w-.545))*smoothstep(.35,.65,b);
 float2 hit=p.xz+r.xz*((39.-p.y)/max(.01,r.y))-float2(10,-7);
 float window=(1.-smoothstep(.62,1.17,length(hit/float2(19.,13.))))*saturate(r.y*7.);
 col+=float3(.97,.774,.489)*window*(.36+.39*b)*(.46+.54*snell);
 float threads=1.-smoothstep(.0,.066,abs(a-b));
 col+=float3(.081,.298,.29)*threads*shallow*.107;
 col+=float3(.5,1.12,.95)*shine*(.009+.034*shallow);
 col+=float3(1.44,.93,.308)*light*shine*pow(saturate(dot(normalize(float2(-.38,1.)),normalize(ray.xz))),4.);
 col+=float3(.027,.247,.216)*(1.-smoothstep(.0,.171,depth))*(.27+.67*a);
 float spray=1.-smoothstep(.06,1.01,poolEdge+.33*(b-.5));
 col+=float3(.32,.57,.56)*(.39*ring.z+spray*(.25+.43*a));
 float sprayMask=(1.-smoothstep(.13,1.42,poolEdge+.27*(w-.51)));
 float suds=noise(p.xz*8.73+.27*sin(5.*t+p.x)+a*1.17);
 float froth=smoothstep(.35,.79,suds+.16*sin(26.*poolEdge-7.57*t));
 float sprayLine=sin(22.*poolEdge-6.44*t+4.8*a);
 float eddy=(1.-smoothstep(.15,2.28,poolEdge+.68*(a-.51)))*smoothstep(.25,.86,suds+.23*sprayLine);
 col+=float3(.58,.88,.81)*(sprayMask*(.119+.47*froth)+.26*eddy);
 col+=reflectCol*.094*snell;
 float3 sunDir=normalize(float3(10,39,-7)-p);
 float specular=pow(saturate(dot(r,sunDir)),245.);
 col+=float3(1.09,.76,.38)*specular*(.12+.39*w);
 float cascadeDst=min(distance(p.xz,float2(-76.98,15.94)),distance(p.xz,float2(-74.01,27.23)));
 float crest=(1.-smoothstep(.44,2.49,cascadeDst+.71*(suds-.48)))*(.42+.54*suds);
 float churn=1.-smoothstep(.12,.97,abs(cascadeDst-1.41-.51*(suds-.5)));
 crest+=churn*.48*smoothstep(.31,.76,suds+.19*sprayLine);
 col+=float3(.31,.55,.61)*crest;
 col+=float3(.11,.26,.28)*(1.-smoothstep(.98,3.5,cascadeDst))*smoothstep(.61,.97,sin(15.*cascadeDst-6.*t+2.*b));
 // Let thin drifting crests gather along the bank, interrupted by deeper water.
 float bank=smoothstep(.004,.023,depth)*(1.-smoothstep(.032,.174,depth));
 float2 flex=p.xz+float2(.028*sin(1.4*t+.81*p.z),.041*cos(1.31*t+p.x));
 float islands=noise(2.14*flex+.59*a);
 float ribbons=noise(float2(5.44,9.31)*flex+.67*islands+.28*b);
 float lace=1.-smoothstep(.012,.119,abs(depth-.056-.062*(a-.5)-.035*(islands-.5)));
 float radius=min(cascadeDst,poolEdge*1.53);
 float surge=sin(10.2*radius-5.9*t+2.7*w+1.36*a);
 float rolling=smoothstep(.19,.77,suds+.22*surge)*(1.-smoothstep(.47,2.63,radius+.45*(w-.5)));
 col=lerp(col,float3(.73,.93,.89),rolling*.47);
 crest=max(crest,rolling*.87);
 float rush=max(1.-smoothstep(.29,2.96,poolEdge),1.-smoothstep(.5,3.13,cascadeDst));
 float drift=noise(2.7*flex+.34*w+.32*t);
 float foam=bank*lace*smoothstep(.34,.73,.55*islands+.45*ribbons)*(1.-smoothstep(12.,28.,d));
 float whitewater=rush*smoothstep(.53,.78,.44*drift+.42*ribbons+.22*a);
 float beaded=foam*.22+whitewater*.44;
 col+=float3(.57,.802,.756)*beaded;
 float edgeLight=(.105+.18*snell)*(.41+.69*islands);
 col+=reflectCol*edgeLight+float3(.016,.047,.061)*snell;
 col*=float3(.758,.96,1.084);
 float3 lightDir=normalize(float3(-.31,.761,.67)-ray);
 float glisten=pow(saturate(dot(lightDir,n)),52.);
 col+=float3(1.53,1.181,.77)*glisten+.088*reflectCol;
 float margin=smoothstep(.0,.23+.12*islands,depth);
 col=lerp(col*float3(.92,.83,.71)+float3(.016,.014,.009),col,margin);
 float2 offset=p.xz-float2(-56.6,16.4);
 float2 hullUV=float2(dot(offset,float2(.5,.866)),dot(offset,float2(-.866,.5)));
 float hull=length(hullUV/float2(2.78,.96));
 col*=1.-.65*(1.-smoothstep(.69,1.39,hull));
 col+=float3(.051,.133,.124)*(1.-smoothstep(.01,.095,abs(hull-1.-.117*(w-.61))))*a;
 float3 mirrorLamp=float3(_Wick.x,2.*p.y-_Wick.y,_Wick.z)-eye;
 float trail=length(cross(normalize(mirrorLamp),ray))*length(mirrorLamp);
 float shimmer=exp(-3.22*trail)*(.16+.84*smoothstep(.21,.76,a+.59*(b-.52)));
 col+=float3(3.42,1.49,.254)*shimmer+float3(.49,.18,.044)*exp(-.58*dot(offset,offset));
 float spume=smoothstep(.32,.84,suds*.58+drift*.24+.19*a+.23*swell);
 col+=float3(.26,.38,.37)*spume*envelope*(.81+.34*drift);
 col+=reflectCol*.028*(.73+.27*cos(t*.8+v.x));
 beaded+=.29*spume*envelope;
 float transparency=lerp(smoothstep(.0,.104+.052*islands,depth),1.,saturate(rush+crest));
 return half4(caveAir(col,p,d),transparency*saturate(.084+beaded*.62+.035*snell+.81*crest+.33*eddy+.57*sprayMask+.107*snell+.49*(1.-shallow)+.16*snell+.185*window+.118*smoothstep(.0,.19,depth)));
 }
 ENDHLSL
}
}}
