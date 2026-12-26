Shader "DigTPS/Raven/Aperture"{
Properties{_Reflections("Reflections",Cube)="black"{}}
SubShader{
Tags{"RenderPipeline"="UniversalPipeline" "RenderType"="Transparent" "Queue"="Transparent+5"}
Pass{
 Tags {"LightMode"="UniversalForwardOnly"}
 Blend One One Cull Front ZTest Always ZWrite Off
 HLSLPROGRAM
 #pragma target 4.0
 #pragma vertex vert
 #pragma fragment frag
 #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
 #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/DeclareDepthTexture.hlsl"
 #include "../Rill/Weather.hlsl"
 TEXTURECUBE(_Reflections);SAMPLER(sampler_Reflections);
 static const float3 hub=float3(727.12,0,709.27);
 struct A{float4 p:POSITION;float3 n:NORMAL;float4 c:COLOR;float2 uv:TEXCOORD0;};
 struct B{float4 p:SV_POSITION;float3 w:TEXCOORD0;float3 n:TEXCOORD1;float4 c:COLOR;float2 uv:TEXCOORD2;};
 float hash(float2 x){float3 f=frac(x.xyx*float3(.1031,.1063,.0973));f+=dot(f,f.yzx+33.33);return frac((f.x+f.y)*f.z);}
 float noise(float2 p){float2 a=floor(p),u=frac(p);u=u*u*(3.-2.*u);return lerp(lerp(hash(a),hash(a+float2(1,0)),u.x),lerp(hash(a+float2(0,1)),hash(a+1.),u.x),u.y);}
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
 float stop=LinearEyeDepth(raw,_ZBufferParams)*d/max(-TransformWorldToView(p+hub).z,.01);
 float2 u=skyPlane(eye)/float2(17.3,12.3);
 float2 v=(ray.xz-float2(.35,.69)*ray.y)/float2(17.3,12.3);
 float k=dot(v,v)+.000001;
 float m=-dot(u,v)/k;
 float2 centre=u+v*m;
 float h2=1.38-dot(centre,centre);
 if(h2<=0.)return 0;
 float h=sqrt(h2/k);
 float low=max(0.,m-h),high=min(min(stop,m+h),d);
 if(high<=low)return 0;
 float2 gust=draught(float2(1.,0.));
 float stepLen=(high-low)/32.;
 float amount=0.,cool=0.;
 float jitter=frac(52.982*frac(dot(floor(i.p.xy),float2(.06711056,.00583715))));
 [loop]for(int j=0;j<32;j++){
    float f=low+(j+jitter)*stepLen;
    float3 q=eye+ray*f;
    float falloff=(.065+.935*smoothstep(4.,23.,q.y))*(1.-smoothstep(38.8,41.,q.y));
    float2 sky=u+v*f;
    float radial=dot(sky,sky);
    float stripe=sky.x+.123*sky.y-.187+.022*gust.x+.011*gust.y*sky.y;
    float warp=stripe+.029*sin(sky.y*6.3+stripe*7.1+.36*t)+.012*cos(9.1*stripe+t*.2);
    float penumbra=.5+.5*sin(8.27*sky.y-5.*stripe+.43*t);
    float layer=.083*sin(warp*71.+.57*cos(16.*sky.y))+.16*sin(warp*28.+penumbra);
    float narrow=exp(-55.*abs(warp+.232+.018*gust.y))*.512;
    float mainBeam=exp(-10.6*abs(warp-.087))*(.68+.22*penumbra);
    float edgeBeam=.43*exp(-24.5*abs(warp-.315))+.32*exp(-43.*abs(warp+.131));
    float focus=.086+.368*exp(-5.83*radial)+narrow+mainBeam+edgeBeam;
    float brighten=(.42+.029*q.y)*(.971+.075*sin(t*.62+stripe*13.)+.051*cos(t*.83+sky.y*19.));
    amount+=falloff*focus*max(.13,.706+layer*1.32)*brighten*(1.-smoothstep(.57,1.26,radial));
    cool+=falloff*(1.-smoothstep(.18,1.38,radial));
 }
 float bloom=pow(saturate(dot(ray,normalize(float3(.35,1.,.69)))),4.);
 float3 col=stepLen*(float3(.040,.0194,.0057)*amount*(.92+bloom)+float3(.00054,.00035,.00026)*cool);
 return half4(col,0);
 }
 ENDHLSL
}
}}
