Shader "DigTPS/Traverse/Wood"{
Properties{_Reflections("Reflections",Cube)="black"{}}
SubShader{
Tags{"RenderPipeline"="UniversalPipeline" "RenderType"="Opaque" "Queue"="Geometry"}
Pass{
 Tags {"LightMode"="UniversalForwardOnly"}
 Cull Back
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
#include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"
 #pragma multi_compile _ _MAIN_LIGHT_SHADOWS _MAIN_LIGHT_SHADOWS_CASCADE
 #pragma multi_compile_fragment _ _SHADOWS_SOFT _SHADOWS_SOFT_LOW _SHADOWS_SOFT_MEDIUM _SHADOWS_SOFT_HIGH
 B vert(A i){
    B o;float3 w=TransformObjectToWorld(i.p.xyz);
    if(i.c.a>.71&&i.c.a<.82)w.x+=i.uv.x*(.16*sin(i.uv.x*6.-_Time.y*2.)+.075*sin(i.uv.y*3.+i.uv.x*11.-_Time.y*4.3));
    o.w=w-hub;o.n=TransformObjectToWorldNormal(i.n);o.p=TransformWorldToHClip(w);o.c=i.c;o.uv=i.uv;return o;
 }
 half4 frag(B i):SV_Target{
   float3 n=normalize(i.n);float3 p=i.w;
   float d=distance(p+hub,_WorldSpaceCameraPos);
   Light sun=GetMainLight(TransformWorldToShadowCoord(p+hub));
   float3 eye=normalize(_WorldSpaceCameraPos-p-hub);
   float2 uv=i.uv;
   float broad=noise(uv*float2(1.47,5.2));
   float twill=uv.y+.023*broad+.007*noise(uv*float2(2.8,11.));
   float thin=noise(float2(uv.x*2.6,twill*67.));
   float knot=length(float2(.77,1.74)*(frac(uv*float2(.46,2.6)+.5)-.5));
   float growth=sin(twill*138.+4.6*broad+1.7*exp(-8.*knot));
   float detail=.69+.34*broad+.23*thin+.055*growth-.29*(1.-smoothstep(.012,.115,knot));
   float3 base=i.c.rgb;
   float lit=saturate(dot(n,normalize(float3(.65,.88,-.33))));
   float3 light=float3(.37,.463,.56)*(.78+.24*n.y)+float3(1.01,.766,.437)*(.16+.61*lit)*(.61+.39*sun.shadowAttenuation);
   float3 color=base*light*lerp(detail,.86+.24*thin,smoothstep(.16,.47,i.c.a));
   float metal=step(.43,i.c.a)*(1.-step(.66,i.c.a));
   color+=metal*float3(.33,.341,.354)*pow(saturate(dot(eye,reflect(normalize(float3(-.62,-.93,.38)),n))),23.);
   color+=base*.117*pow(1.-saturate(dot(n,eye)),2.);
   color*=.7+.3*smoothstep(.36,2.4,p.y);
   if(i.c.a>.91)color=base*float3(5.,3.38,1.8)*(1.+.073*sin(_Time.y*4.36));
   if(i.c.a>.7&&i.c.a<.85)color=base*1.46;
   return half4(caveAir(color,p,d),1);
 }
 ENDHLSL
}
UsePass "Universal Render Pipeline/Lit/ShadowCaster"
UsePass "Universal Render Pipeline/Lit/DepthOnly"
UsePass "Universal Render Pipeline/Lit/DepthNormals"
}}
