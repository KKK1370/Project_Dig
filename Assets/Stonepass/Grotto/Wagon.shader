Shader "DigTPS/Grotto/Wagon"{
Properties{
 _BaseMap("Albedo",2D)="white"{}
 _MetallicGlossMap("Fittings",2D)="black"{}
 _BaseColor("Tint",Color)=(1,1,1,1)
 _Cull("Cull",Float)=2 _Cutoff("Clip",Float)=0
}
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
#include "Weather.hlsl"
struct A{float4 vertex:POSITION;float2 uv:TEXCOORD0;float3 normal:NORMAL;};
struct B{float4 vertex:SV_POSITION;float3 w:TEXCOORD0;float2 uv:TEXCOORD1;float3 n:TEXCOORD2;float fog:TEXCOORD3;};
B vert(A a){B o;o.w=TransformObjectToWorld(a.vertex.xyz);o.n=TransformObjectToWorldNormal(a.normal);o.vertex=TransformWorldToHClip(o.w);o.fog=ComputeFogFactor(o.vertex.z);o.uv=a.uv;return o;}
TEXTURE2D(_BaseMap);SAMPLER(sampler_BaseMap);
TEXTURE2D(_MetallicGlossMap);
half4 frag(B i):SV_Target{
 float3 base=SAMPLE_TEXTURE2D_BIAS(_BaseMap,sampler_BaseMap,i.uv,.73).rgb;
 float3 broad=SAMPLE_TEXTURE2D_LOD(_BaseMap,sampler_BaseMap,i.uv,2.2).rgb;
 float metal=SAMPLE_TEXTURE2D(_MetallicGlossMap,sampler_BaseMap,i.uv).r;
 float3 n=normalize(i.n);
 float3 v=GetWorldSpaceNormalizeViewDir(i.w);
 Light sun=GetMainLight(TransformWorldToShadowCoord(i.w));
 float ao=GetScreenSpaceAmbientOcclusion(GetNormalizedScreenSpaceUV(i.vertex)).indirectAmbientOcclusion;
 float t=dot(n,sun.direction);
 float lit=(.24*smoothstep(-.18,.48,t)+.76*saturate(t+.114))*FernLight(i.w)*sun.shadowAttenuation;
 float3 albedo=lerp(base,broad,.81);
 float y=dot(albedo,float3(.275,.634,.091));
 float3 plank=lerp(albedo,float3(.176,.079,.034)+float3(.58,.391,.21)*y,.32);
 float3 iron=lerp(albedo,float3(.127,.169,.224),.58);
 float3 color=lerp(plank,iron,smoothstep(.12,.77,metal));
 float3 shade=float3(.406,.39,.46)*(.94+.24*n.y);
 float3 reflection=float3(.071,.11,.157)*metal*(.27+.73*saturate(n.y));
 float3 spec=pow(saturate(dot(normalize(v+sun.direction),n)),19.)*(.031+.21*metal)*FernLight(i.w)*sun.shadowAttenuation*float3(1.,.833,.632);
 float3 col=color*(shade*float3(.51,.59,.76)+float3(1.32,.814,.453)*(.061+.228*saturate(t)))+spec+.39*reflection;
 return half4(MixFog(col*lerp(.4,1.,ao),i.fog),1);}
ENDHLSL
}
UsePass "Universal Render Pipeline/Lit/ShadowCaster"
UsePass "Universal Render Pipeline/Lit/DepthOnly"
UsePass "Universal Render Pipeline/Lit/DepthNormals"
}}
