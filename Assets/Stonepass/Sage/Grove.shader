Shader "DigTPS/Sage/Canopy"{
Properties{ _Pine("Pine",Float)=0 _Grass("Grass",Float)=0 _BaseMap("Albedo",2D)="white" {} _BaseColor("Tint",Color)=(1,1,1,1) _Cutoff("Cut",Float)=0 _Cull("Cull",Float)=0}
SubShader{Tags{"RenderType"="Opaque" "RenderPipeline"="UniversalPipeline"}
Pass{Tags {"LightMode"="UniversalForwardOnly"} Cull Off
HLSLPROGRAM
#pragma vertex vert
#pragma fragment frag
#pragma multi_compile_fog
#pragma multi_compile_fragment _ _SCREEN_SPACE_OCCLUSION
#pragma multi_compile _ _MAIN_LIGHT_SHADOWS _MAIN_LIGHT_SHADOWS_CASCADE
#pragma multi_compile_fragment _ _SHADOWS_SOFT _SHADOWS_SOFT_LOW _SHADOWS_SOFT_MEDIUM _SHADOWS_SOFT_HIGH
#include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
#include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"
struct A{float4 vertex:POSITION;float4 col:COLOR;float3 norm:NORMAL;float2 uv:TEXCOORD0;};
struct B{float4 vertex:SV_POSITION;float4 col:COLOR;float3 w:TEXCOORD0;float fog:TEXCOORD1;float3 n:TEXCOORD2;float2 uv:TEXCOORD3;};
B vert(A a){B o;float3 w=TransformObjectToWorld(a.vertex.xyz);
float swell=sin(dot(w.xz,float2(.38,.27))-_Time.y*1.42)+.45*sin(dot(w.xz,float2(-.13,.29))-_Time.y*2.4);
float phase=w.x*.89+w.z*.46;

float season=sin(.237*_Time.y+.5*sin(_Time.y*.48)+dot(w.xz,float2(-.047,-.018)));
float front=smoothstep(-.6,.87,sin(dot(w.xz,float2(.182,.074))-_Time.y*.91+sin(w.x*.32+w.z*.07)*.52));
float gust=.21+(.91+.43*season)*front+.14*sin(.32*w.z+_Time.y*1.34);
w.xz+=float2(1,.42+.18*sin(_Time.y*.81+phase*.1))*gust*a.col.a*(.056+.076*swell+.025*sin(phase-_Time.y*2.3)+.009*sin(w.z*2-_Time.y*4.35));
o.n=TransformObjectToWorldNormal(a.norm);o.w=w;o.vertex=TransformWorldToHClip(w);o.fog=ComputeFogFactor(o.vertex.z);o.uv=a.uv;o.col=a.col;return o;}
TEXTURE2D(_BaseMap);SAMPLER(sampler_BaseMap);half _Pine,_Grass,_Cutoff;
half4 frag(B i):SV_Target{
if(_Pine<.5){half4 mask=SAMPLE_TEXTURE2D(_BaseMap,sampler_BaseMap,i.uv);clip(mask.a-_Cutoff);i.col.rgb*=1.22*mask.r/max(mask.a,.35);}
Light sun=GetMainLight(TransformWorldToShadowCoord(i.w));
float3 n=normalize(i.n);
float3 v=GetWorldSpaceNormalizeViewDir(i.w);
float ao=GetScreenSpaceAmbientOcclusion(GetNormalizedScreenSpaceUV(i.vertex)).indirectAmbientOcclusion;
float d=distance(_WorldSpaceCameraPos,i.w);

float3 tint=i.col.rgb;
if(_Grass>.5)tint*=float3(.82,.893,1.19);
if(i.col.a>.5&&_Grass<.5&&_Pine>.5)tint=lerp(tint,dot(tint,float3(.27,.632,.098)).xxx,.086);
float ndl=dot(n,sun.direction);
float lightness=(.44*smoothstep(-.24,.431,ndl)+.56*saturate(ndl+.184));
float sky=saturate(.54+.46*n.y);
float3 shade=float3(.151,.284,.528)*(.63+.37*sky);
float3 col;
if(_Grass>.5){
 float k=smoothstep(.0,.82,i.col.a);
 lightness=lerp(.38,1.,k)*(.69+.31*lightness);
 shade=float3(.071,.24,.45);
}
float lit=lightness*sun.shadowAttenuation;
float rim=pow(1.-saturate(abs(dot(n,v))),3.)*i.col.a;
col=tint*(shade+float3(1.243,.981,.762)*lit);
col+=float3(.008,.026,.047)*(1.-lit)+.154*rim*tint*lit;
if(_Pine>.5&&_Grass<.5){
 float foliage=smoothstep(.24,.31,i.col.a)*(1.-smoothstep(.61,.64,i.col.a));
 float gold=step(1.29*tint.g,tint.r);
 float3 wrapped=lerp(float3(.139,.224,.336),float3(.582,.432,.182),gold)+float3(.83,.81,.63)*(.45*sky+.55*lit);
 float3 leaf=tint*wrapped+float3(.002,.013,.018);
 leaf+=gold*float3(.266,.147,.012)*pow(sky,1.86);
 leaf+=float3(.173,.086,.016)*lit*tint.g;
 col=lerp(col,leaf,foliage);
 if(i.col.a>.505&&i.col.a<.523)col=tint*float3(1.215,.79,.793)*(.78+.54*lit);

}
col*=lerp(.63,1.,ao);
float mist=1.-exp(-.011*max(0.,d-22.));
return half4(lerp(col,float3(.104,.305,.519),mist),1);}
ENDHLSL
}
UsePass "Universal Render Pipeline/Lit/ShadowCaster"
UsePass "Universal Render Pipeline/Lit/DepthOnly"
UsePass "Universal Render Pipeline/Lit/DepthNormals"
}}
