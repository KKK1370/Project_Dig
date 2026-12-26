Shader "DigTPS/Raven/Stream"{
Properties{_Reflections("Reflections",Cube)="black"{}}
SubShader{
Tags{"RenderPipeline"="UniversalPipeline" "RenderType"="Transparent" "Queue"="Transparent-24"}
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
 #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/DeclareOpaqueTexture.hlsl"
 TEXTURECUBE(_Reflections);SAMPLER(sampler_Reflections);
 static const float3 hub=float3(727.12,0,709.27);
 struct A{float4 p:POSITION;float3 n:NORMAL;float4 c:COLOR;float2 uv:TEXCOORD0;};
 struct B{float4 p:SV_POSITION;float3 w:TEXCOORD0;float3 n:TEXCOORD1;float4 c:COLOR;float2 uv:TEXCOORD2;};
 float hash(float2 x){float3 f=frac(x.xyx*float3(.1031,.1063,.0973));f+=dot(f,f.yzx+33.33);return frac((f.x+f.y)*f.z);}
 float noise(float2 p){float2 a=floor(p),u=frac(p);u=u*u*(3.-2.*u);return lerp(lerp(hash(a),hash(a+float2(1,0)),u.x),lerp(hash(a+float2(0,1)),hash(a+1.),u.x),u.y);}

 B vert(A i){
   B o;
   float3 w=TransformObjectToWorld(i.p.xyz);
   o.uv=i.uv;o.c=i.c;o.c.g=i.c.a;
   if(i.c.a>.5){
     float k=floor((i.uv.x+2.)*.25);
     o.uv.x-=k*4.;
     float2 size=float2(.014,.069);
     if(i.c.a>.84){
       float h=hash(float2(k,37.));
       float u=frac(_Time.y*(1.36+1.61*h)+.732*k);
       float3 arc=float3(-.8,0,.63*sin(k*57.));
       if(w.x<hub.x-60.)arc.x=1.13;
       w+=arc*u*(.44+.76*h)+float3(0.,2.93*u*(1.-u)*(.28+.84*h),0.);
       o.c.a=(1.-u*u)*.89;
       size=float2(.009,.021)*(.48+h);
     }else{
       float elapsed=dripAge(k)-(2.13+.319*k);
       float height=34.;
       float duration=min(2.63,2.13+.319*k); float fallTime=clamp(duration+elapsed,0.,duration);w.y+=4.905*(duration*duration-fallTime*fallTime);
       o.c.a=.91*smoothstep(.0,.079,fallTime);
       size=float2(.023,.047+.064*fallTime);
     }
     w+=mul((float3x3)UNITY_MATRIX_I_V,float3(o.uv*size,0));
   }else {
     float x=i.uv.x,y=i.uv.y,t=_Time.y;
     float curtain=w.x<hub.x-60.?1.:0.;
     float surge=noise(float2(x*3.24,y*.87-t*3.9))-.5;
     float drift=(.007+curtain*.049)*sin(t*1.82+y*1.02);
     float plume=sin(t*1.09+y*.68+w.x*.28)+.58*sin(t*1.91+y*.44);
     w.z+=(x-.5)*(.12+curtain*.31)*plume;
     w.z+=drift+(.046+curtain*.135)*surge;
     w.x+=(.037+curtain*.12)*surge;
   }
   o.w=w-hub;o.p=TransformWorldToHClip(w);o.n=i.n;return o;
 }
 half4 frag(B i):SV_Target{
   if(i.c.g>.5){
     return half4(.66,.983,1.02,i.c.a*(1.-smoothstep(.18,1.,length(i.uv))));
   }
   float2 uv=i.uv;float t=_Time.y;
   float d=distance(i.w+hub,_WorldSpaceCameraPos);
   float high=step(60.,-i.w.x);
   float baseH=lerp(2.287,-2.26,high);
   float air=uv.y;
   float travel=lerp(air*.76,sqrt(air+.36)*1.39,high);
   float charge=noise(float2(uv.x*3.4,travel*1.63-1.74*t));
   float sweep=noise(float2(uv.x*6.5+.46*charge,air*1.8-4.22*t));
   float2 u=float2(uv.x+.074*(sweep-.5)+.134*(charge-.5),travel-t*1.93);
   float twist=noise(float2(uv.x*8.+charge,air*2.45-t*6.1));
   float depth=noise(u*float2(5.71,2.42));
   float fold=noise(u*float2(14.5,3.32)+.54*depth);
   float bubble=noise(float2(uv.x*24.+sweep,air*7.9-12.8*t));
   float banks=abs(2.*uv.x-1.)+.31*(sweep-.5)+.18*(charge-.5);
   float rim=1.-smoothstep(.56,1.03,banks+.17*(twist-.5));
   float tear=1.-smoothstep(.13,.41,twist*.47+sweep*.53);
   float splash=1.-smoothstep(.0,.78+high*.87,i.w.y-baseH+.24*(charge-.5));
   float turn=(1.-high)*(1.-smoothstep(.04,.39,abs(i.w.y-3.62)));
   float milk=saturate(.08+smoothstep(.24,.8,depth)*.36+.35*fold+.38*splash+.21*turn+.19*(bubble-.54));
   float glass=smoothstep(.42,.89,fold*.52+depth*.48);
   float3 col=lerp(float3(.035,.192,.223),float3(.55,.869,.878),milk);
   col+=float3(.245,.254,.238)*(glass+.43*splash+.25*turn);
   float fade=rim*saturate(.39+.52*charge+.21*fold+.24*splash+.22*turn-.45*tear);
   float spray=turn*smoothstep(.39,.74,bubble+.29*charge)+.27*splash*twist;
   col+=float3(.29,.36,.31)*spray;
   col*=.82+.21*twist+.13*fold;
   float2 suv=GetNormalizedScreenSpaceUV(i.p);
   float3 behind=SampleSceneColor(saturate(suv+float2(depth-.5,sweep-.5)*.021));
   col=lerp(col,behind*float3(.68,1.08,1.23),.33*(1.-splash)*(1.-glass));
   // Accelerating filaments through a translucent sheet, aerated only at the ledges.
   float run=sqrt(max(.01,air+.24))*2.04-t*2.62;
   float x=uv.x+.026*(charge-.5)+.032*(sweep-.5);
   float flow=noise(float2(x*12.,run*1.23));
   float silk=noise(float2(29.*x+.32*flow,run*2.37));
   float filament=smoothstep(.52,.85,.66*flow+.34*silk);
   float mist=saturate(splash*.86+.58*turn)*(.33+.67*smoothstep(.19,.82,bubble));
   float3 fallTint=lerp(float3(.018,.127,.153),float3(.098,.37,.41),.73*flow+.27*depth);
   fallTint=lerp(fallTint,behind*float3(.58,.99,1.13),.25);
   col=lerp(fallTint,col,.24+.42*filament+.22*mist);
   col+=float3(.22,.34,.32)*filament+.33*mist*float3(.94,1.,.96);
   fade=rim*saturate(.23+.18*charge+.44*filament+.38*mist+.11*fold-.16*tear);
   float folds=pow(saturate(.76*flow+.24*silk),2.);
   float weir=saturate(.36+filament+.21*charge);
   col+=float3(.147,.26,.274)*(.21+.73*folds+.48*weir+.57*splash);
   float runout=1.-smoothstep(.14,1.16+high*.83,i.w.y-baseH+.35*(sweep-.5));
   float aeration=runout*smoothstep(.22,.8,.65*bubble+.35*depth);
   col=lerp(col,float3(.57,.863,.89),aeration*.73);
   fade=saturate(fade*1.068+rim*(.082+.062*flow+.172*runout));
   col*=.87+.11*flow;
   col=lerp(col,behind*float3(.58,.88,.95),.11*(1.-filament)*(1.-mist));
   // Slower broad braids separate into clear channels and fast, aerated ribbons.
   float bend=uv.x+.038*sin(1.27*t+1.9*travel+uv.x*5.)+.052*(charge-.5);
   float braid=noise(float2(bend*6.2,travel*.82-t*1.32));
   float strands=noise(float2(bend*18.6+braid*.6,run*1.52));
   float gap=smoothstep(.49,.75,.57*braid+.43*strands)*(1.-.91*runout);
   float ridge=smoothstep(.59,.87,.57*strands+.26*flow+.17*depth);
   fade*=1.-.56*gap;
   float sheet=high*rim*(1.-runout)*(.16+.13*braid);
   fade=lerp(fade,.86,sheet);
   col+=float3(.045,.108,.115)*sheet;
   col*=lerp(float3(.64,.84,.91),float3(1.,1.,1.),saturate(.84*ridge+.85*runout+.47*turn));
   col+=float3(.41,.45,.4)*ridge*rim;
   col=lerp(col,float3(.78,.93,.86),.35*aeration);
   return half4(lerp(caveAir(col,i.w,d),col,.19*high),saturate(fade+.23*ridge*rim));
 }
 ENDHLSL
}
}}
