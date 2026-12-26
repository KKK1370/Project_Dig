Shader "DigTPS/Veil/Bats"{
Properties{[HideInInspector]_PreviewTime("Preview",Float)=0
_Reflections("Reflections",Cube)="black"{}}
SubShader{
Tags{"RenderPipeline"="UniversalPipeline" "RenderType"="Transparent" "Queue"="Transparent+6"}
Pass{
 Tags {"LightMode"="UniversalForwardOnly"}
 Blend SrcAlpha OneMinusSrcAlpha Cull Off ZWrite Off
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
   B o;
   float id=i.uv.x,k=i.uv.y,t=_Time.y+_PreviewTime;
   float a=hash(float2(id,73.)),b=hash(float2(7.,id));
   float s=frac((t+52.)/76.)*76.-id*.128;
   float u=saturate(s/(7.7+a*.88));
   float arc=3.14159*u;
   float flap=sin((31.+3.7*a)*t+id*4.1);
   float3 local=i.p.xyz;
   float span=abs(local.x);
   float arm=min(span,.21),hand=max(0.,span-.21);
   float elbow=.91*flap+.18;
   float wrist=1.08*sin((31.+3.7*a)*t+id*4.1-1.02)-.21;
   if(k>.5){
     local.x=sign(local.x)*(arm*cos(elbow)+hand*cos(wrist));
     local.y+=arm*sin(elbow)+hand*sin(wrist);
     local.z-=hand*(.33+.22*cos(wrist));
   }
   float3 center=float3(-34.+75.*u,31.-14.2*sin(arc)+2.*sin(arc*2.),-23.6-15.3*sin(arc));
   center+=float3(0.,3.7*(b-.5)+.43*sin(t*3.+id),4.4*(a-.5)+.71*cos(2.*t+id));
   float3 f=normalize(float3(75.,-44.6*cos(arc)+12.5*cos(2.*arc),-48.*cos(arc)));
   float3 side=normalize(cross(float3(0,1,0),f));
   float3 n=cross(f,side);
   float tilt=.33*cos(arc+.41)+.25*sin(2.*t+id);
   float3 w=hub+center+(local.x*(side*cos(tilt)+n*sin(tilt))+local.y*(n*cos(tilt)-side*sin(tilt))+local.z*f)*(1.25+.41*b);
   o.p=TransformWorldToHClip(w);o.w=w-hub;o.n=i.n;o.c=i.c;o.c.a=smoothstep(0.,.098,u)*(1.-smoothstep(.88,1.,u));o.uv=i.uv;
   if(o.c.a<=.001)o.p=float4(0.,0.,0.,1.);
   return o;
 }
 half4 frag(B i):SV_Target{
   float d=distance(i.w,_WorldSpaceCameraPos-hub);
   return half4(caveAir(i.c.rgb*(.34+.25*windowLight(i.w)),i.w,d*.49),i.c.a);
 }
 ENDHLSL
}
}}
