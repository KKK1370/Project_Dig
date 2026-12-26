Shader "DigTPS/Veil/Sparks"{
Properties{_Reflections("Reflections",Cube)="black"{}}
SubShader{
Tags{"RenderPipeline"="UniversalPipeline" "RenderType"="Transparent" "Queue"="Transparent+12"}
Pass{
 Tags {"LightMode"="UniversalForwardOnly"}
 Blend One One Cull Off ZWrite Off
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
 B vert(A i){
    B o;float3 w=TransformObjectToWorld(i.p.xyz);
    float3 delta=w-hub-_TraversePulse.xyz;float age=_Time.y-_TraversePulse.w;
 if(age>=0&&age<1.22)w+=normalize(delta+float3(.01,.04,0))*sin(age*6.2)*exp(-age*2.1)*(1.-smoothstep(1.,7.,length(delta)))*1.82;
 float3 basePos=w-hub;
 float2 flock=floor((basePos.xz+float2(.624,.571))/4.7);
 float lead=hash(flock)*6.28;
 float3 leader=float3(cos(.67*_Time.y+lead),.39*sin(.83*_Time.y+lead),sin(.53*_Time.y+lead));
 w+=leader*float3(1.32,1.,1.1);
 float f=(w.z*3.45+w.x*.232)+.71*lead;
 w+=float3(.61*sin(f+_Time.y*.887)+.23*cos(f*.58+_Time.y*1.84),.39*sin(f*.45+_Time.y*1.27)+.164*cos(f+_Time.y*2.17),.588*cos(f+_Time.y*.931));
 w+=mul((float3x3)UNITY_MATRIX_I_V,float3(i.uv*i.c.a,0));
    o.w=w-hub;o.n=TransformObjectToWorldNormal(i.n);o.p=TransformWorldToHClip(w);o.c=i.c;o.uv=i.uv;return o;
 }
 half4 frag(B i):SV_Target{
   float3 p=i.w,eye=_WorldSpaceCameraPos-hub;
   float d=distance(p,eye),t=_Time.y;
   float3 ray=(p-eye)/max(.0001,d);
   float r=length(i.uv);
 float glint=(1.-smoothstep(.011,.082,r))*3.8+exp(-r*5.1)*.512;
 return half4(i.c.rgb*glint*(.095+.905*smoothstep(-.4,.96,sin(1.7*p.y+p.x+2.3*p.z+t*1.68)))*smoothstep(.61,2.62,d)*(1.-smoothstep(16.,40.,d)),0);
 }
 ENDHLSL
}
}}
