Shader "DigTPS/Veil/Slits"{
Properties{[HideInInspector]_PreviewTime("Preview",Float)=0
_Reflections("Reflections",Cube)="black"{}}
SubShader{
Tags{"RenderPipeline"="UniversalPipeline" "RenderType"="Transparent" "Queue"="Transparent+6"}
Pass{
 Tags {"LightMode"="UniversalForwardOnly"}
 Blend One One Cull Front ZWrite Off ZTest Always
 HLSLPROGRAM
 #pragma target 4.0
 #pragma vertex vert
 #pragma fragment frag
 #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
 #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/DeclareDepthTexture.hlsl"
 #include "Weather.hlsl"
 TEXTURECUBE(_Reflections);SAMPLER(sampler_Reflections);
 static const float3 hub=float3(727.12,0,709.27);
 struct A{float4 p:POSITION;float3 n:NORMAL;float4 c:COLOR;float2 uv:TEXCOORD0;};
 struct B{float4 p:SV_POSITION;float3 w:TEXCOORD0;float3 n:TEXCOORD1;float4 c:COLOR;float2 uv:TEXCOORD2;};
 float hash(float2 x){float3 f=frac(x.xyx*float3(.1031,.1063,.0973));f+=dot(f,f.yzx+33.33);return frac((f.x+f.y)*f.z);}
 float noise(float2 p){float2 a=floor(p),u=frac(p);u=u*u*(3.-2.*u);return lerp(lerp(hash(a),hash(a+float2(1,0)),u.x),lerp(hash(a+float2(0,1)),hash(a+1.),u.x),u.y);}

 float _PreviewTime;

 B vert(A i){
    B o;float3 w=TransformObjectToWorld(i.p.xyz);
    o.w=w-hub;o.p=TransformWorldToHClip(w);o.uv=i.uv;o.c=i.c;o.n=i.n;return o;
 }
 half4 frag(B i):SV_Target {
   float3 eye=_WorldSpaceCameraPos-hub,ray=normalize(i.w-eye);
   float d=distance(i.w,eye);
   float raw=SampleSceneDepth(GetNormalizedScreenSpaceUV(i.p));
   float stop=LinearEyeDepth(raw,_ZBufferParams)*d/max(.01,-TransformWorldToView(i.w+hub).z);
   float2 a=eye.xz-i.uv-float2(.35,.69)*eye.y;
   float2 b=ray.xz-float2(.35,.69)*ray.y;
   float m=-dot(a,b)/max(.00001,dot(b,b));
   float2 nearPt=a+b*m;
   float halfWidth=sqrt(max(0.,9.-dot(nearPt,nearPt))/max(.00001,dot(b,b)));
   float first=max(0.,m-halfWidth),last=min(min(m+halfWidth,d),stop);
   if(last<=first)return 0;
   float stepLen=(last-first)/21.;
   float total=0.;
   float jitter=.43+.14*hash(floor(i.p.xy));
   [unroll]for(int j=0;j<21;j++){
     float t=first+(j+jitter)*stepLen;
     float y=eye.y+t*ray.y;
     float2 q=a+t*b;
     float rot=q.x+.41*q.y+.19*sin(.42*_Time.y+i.uv.x);
     float f=exp(-.57*dot(q,q))*(.24+.48*exp(-17.*abs(rot-.47))+.56*exp(-29.*abs(rot+.52))+.24*sin(rot*9.8+sin(.47*_Time.y)));
     total+=f*smoothstep(-1.,17.,y)*(1.-smoothstep(33.,43.2,y));
   }
   return half4(i.c.rgb*(total*stepLen*.094),0);
 }
 ENDHLSL
}
}}
