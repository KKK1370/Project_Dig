Shader "DwarfVillage/Cinderhook/High pass" {
 SubShader {
  Tags {"Queue"="Background" "RenderType"="Background" "PreviewType"="Skybox"}
  Cull Off ZWrite Off
  Pass {
   HLSLPROGRAM
   #pragma vertex vert
   #pragma fragment frag
   #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
   struct Output {float4 p:SV_POSITION;float3 ray:TEXCOORD0;};
   Output vert(float4 p:POSITION){ Output o;o.p=TransformObjectToHClip(p.xyz);o.ray=p.xyz;return o; }
   float hash(float2 p){float3 a=frac(p.xyx*.1031);a+=dot(a,a.yzx+33.33);return frac((a.x+a.y)*a.z);}
   float cloud(float2 p){
     float2 r=floor(p),f=frac(p);f*=f*(3.-2.*f);
     return lerp(lerp(hash(r),hash(r+float2(1,0)),f.x),lerp(hash(r+float2(0,1)),hash(r+1),f.x),f.y);
   }
   float4 _CinderTime;
   float4 _CinderAir;
   float4 _CinderEvening;
   float meteor(float3 d){
     float now=_CinderEvening.x;
     float n=floor(now/31.);
     float seed=hash(float2(n+7.,_CinderEvening.z+2.));
     float t=now-31.*n-(n<.5?6.:3.+17.*seed);
     if(t<0.||t>1.38||d.y<.16)return 0.;
     float a=(n<.5?0.:6.283*seed);
     float3 forward=float3(sin(a),0,cos(a));
     float3 right=float3(cos(a),0,-sin(a));
     float z=dot(d,forward);
     if(z<.38)return 0.;
     float2 uv=float2(dot(d,right),d.y)/z;
     float2 along=normalize(float2(1.,-.47));
     float2 rel=uv-float2(-.32,.96)-along*t*.68;
     float back=-dot(rel,along);
     float w=abs(dot(rel,float2(-along.y,along.x)));
     float tip=exp2(-18000.*dot(rel,rel));
     float streak=exp2(-w*370.-max(0.,back)*12.)*smoothstep(-.006,.002,back);
     return (.96*streak+2.4*tip)*smoothstep(0.,.15,t)*(1.-smoothstep(.84,1.38,t));
   }
   float4 frag(Output i):SV_Target{
     float3 d=normalize(i.ray);float h=saturate(d.y);
     float sun=saturate(dot(d,normalize(_MainLightPosition.xyz)));
     float3 c=lerp(float3(.056,.166,.263),float3(.157,.438,.613),exp(-3.2*h*h));
     c=lerp(c,float3(.99,.76,.47),exp(-5.1*h));
     float2 st=d.xz/(h+.105)*float2(1.89,2.95)+float2(.006,0)*_Time.y;
     float body=cloud(st)+.28*cloud(st*2.6)+.096*cloud(st*6.7);
     float lit=cloud(st+.08)+.21*cloud(st*2.6+.15);
     float3 milk=lerp(float3(1.09,.896,.644),float3(.494,.557,.61),smoothstep(.69,1.03,lit));
     c=lerp(c,milk,.77*smoothstep(.76,.917,body+.039*cloud(st*17.))*smoothstep(.01,.24,h));
     c+=float3(1.,.721,.359)*(.42*pow(sun,5.)+.57*pow(sun,18.)+.65*pow(sun,104.)+3.1*smoothstep(.9995,.9997,sun));
     float night=_CinderTime.x,amber=_CinderTime.y;
     c=lerp(c,lerp(float3(.077,.066,.193),float3(1.24,.438,.14),exp(-3.25*h))+.193*milk*smoothstep(.63,.97,body)+float3(1,.57,.14)*pow(sun,18.)*1.21,amber);
     float2 stars=d.xz/(.26+h)*145.;
     float spark=step(.984,hash(floor(stars)))*(1-smoothstep(.014,.125,length(frac(stars)-.5)));
     float3 dark=lerp(float3(.006,.012,.049),float3(.061,.093,.193),exp(-4.*h));
     float cloudCover=smoothstep(.76,1.09,body);
     dark+=float3(.037,.041,.066)*cloudCover+.9*spark*smoothstep(.065,.18,h)*(1.-cloudCover);
     float3 bank=lerp(float3(.476,.546,.58),float3(.157,.244,.317),saturate(h*.81+body*.57));
     c=lerp(c,bank,saturate(_CinderAir.x*.96+_CinderAir.z*.28));
     if(night>.75)dark+=meteor(d)*float3(.69,.88,1.)*(1.-.75*cloudCover);
     dark=lerp(dark,bank*.13,_CinderAir.x);
     return float4(lerp(c,dark,smoothstep(.05,1.,night)),1);
   }
   ENDHLSL
  }
 }
}
