Shader "DigTPS/Alpenglow/Canopy"{
Properties{ _Pine("Pine",Float)=0 _Grass("Grass",Float)=0 _BaseMap("Albedo",2D)="white" {} _BaseColor("Tint",Color)=(1,1,1,1) _Cutoff("Cut",Float)=0 _Cull("Cull",Float)=0}
SubShader{Tags{"RenderType"="Opaque" "RenderPipeline"="UniversalPipeline"}
HLSLINCLUDE
#include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
#include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"
#include "Weather.hlsl"
struct A{float4 vertex:POSITION;float4 col:COLOR;float3 norm:NORMAL;float2 uv:TEXCOORD0;};
struct B{float4 vertex:SV_POSITION;float4 col:COLOR;float3 w:TEXCOORD0;float fog:TEXCOORD1;float3 n:TEXCOORD2;float2 uv:TEXCOORD3;};
half _Pine,_Grass,_Cutoff;
B vert(A a){B o;float3 w=TransformObjectToWorld(a.vertex.xyz);
float2 local=w.xz-float2(727.12,709.27);
float t=_Time.y;
float pulse=FernPulse(local);
float stiffness=a.col.a;
float2 downwind=float2(.94,.346+.114*sin(t*.66+local.y*.17));
float sway=sin(dot(local,float2(.326,.116))-t*1.34);
float rustle=sin(local.x*3.1+local.y*1.4+w.y*2.38-t*4.38);
float move=stiffness*(.034+.183*pulse+.038*sway+.019*rustle);
if(_Grass>.5){
 move*=.824;
 w.y-=.039*pulse*stiffness;
}else if(a.uv.x>1.5){
 float factor=a.uv.y;
 move=(.072*sway+.203*pulse+.041*sin(t*.94+.46*w.y))*factor*factor+stiffness*(.027*rustle+.046*pulse);
 w.y-=.044*stiffness*rustle;
}else move*=.64;
w.xz+=move*downwind;
o.n=TransformObjectToWorldNormal(a.norm);o.w=w;o.vertex=TransformWorldToHClip(w);o.fog=ComputeFogFactor(o.vertex.z);o.uv=a.uv;o.col=a.col;return o;}
TEXTURE2D(_BaseMap);SAMPLER(sampler_BaseMap);

void ClipFoliage(B i){
 if(_Pine<.5)clip(SAMPLE_TEXTURE2D(_BaseMap,sampler_BaseMap,i.uv).a-_Cutoff);
}
ENDHLSL
Pass{Tags {"LightMode"="UniversalForwardOnly"} Cull Off
HLSLPROGRAM
#pragma vertex vert
#pragma fragment frag
#pragma multi_compile_fog
#pragma multi_compile_fragment _ _SCREEN_SPACE_OCCLUSION
#pragma multi_compile _ _MAIN_LIGHT_SHADOWS _MAIN_LIGHT_SHADOWS_CASCADE
#pragma multi_compile_fragment _ _SHADOWS_SOFT _SHADOWS_SOFT_LOW _SHADOWS_SOFT_MEDIUM _SHADOWS_SOFT_HIGH
half4 frag(B i):SV_Target{
if(_Pine<.5){half4 mask=SAMPLE_TEXTURE2D(_BaseMap,sampler_BaseMap,i.uv);clip(mask.a-_Cutoff);i.col.rgb*=1.22*mask.r/max(mask.a,.35);}
Light sun=GetMainLight(TransformWorldToShadowCoord(i.w));
float3 n=normalize(i.n);
float3 v=GetWorldSpaceNormalizeViewDir(i.w);
float ao=GetScreenSpaceAmbientOcclusion(GetNormalizedScreenSpaceUV(i.vertex)).indirectAmbientOcclusion;
float d=distance(_WorldSpaceCameraPos,i.w);

float3 tint=i.col.rgb;
if(_Grass>.5)tint*=float3(.901,.898,1.101);
if(i.col.a>.5&&_Grass<.5&&_Pine>.5)tint=lerp(tint,dot(tint,float3(.27,.632,.098)).xxx,.086);
float ndl=dot(n,sun.direction);
float lightness=(.44*smoothstep(-.24,.431,ndl)+.56*saturate(ndl+.184));
float sky=saturate(.54+.46*n.y);
float3 shade=float3(.196,.262,.408)*(.63+.37*sky);
float3 col;
if(_Grass>.5){
 float k=smoothstep(.0,.82,i.col.a);
 lightness=lerp(.38,1.,k)*(.69+.31*lightness);
 shade=float3(.122,.228,.325);
}
float lit=lightness*sun.shadowAttenuation*FernLight(i.w);
float rim=pow(1.-saturate(abs(dot(n,v))),3.)*i.col.a;
col=tint*(shade+float3(1.376,.993,.658)*lit);
col+=float3(.008,.026,.047)*(1.-lit)+.154*rim*tint*lit;
if(_Pine>.5&&_Grass<.5){
 float foliage=smoothstep(.24,.31,i.col.a)*(1.-smoothstep(.61,.64,i.col.a));
 float gold=step(1.29*tint.g,tint.r);
 float3 wrapped=lerp(float3(.185,.227,.293),float3(.582,.432,.182),gold)+float3(.956,.805,.571)*(.45*sky+.55*lit);
 float3 leaf=tint*wrapped+float3(.002,.013,.018);
 leaf+=gold*float3(.266,.147,.012)*pow(sky,1.86);
 leaf+=float3(.173,.086,.016)*lit*tint.g;
 if(i.uv.x>2.5)leaf*=.646+.258*sky+.224*lit+.074*i.uv.y;
 col=lerp(col,leaf,foliage);
 if(i.col.a>.505&&i.col.a<.523)col=tint*float3(1.215,.79,.793)*(.78+.54*lit);

}
if(i.uv.x>1.5){
  float edging=pow(1.-saturate(abs(dot(v,n))),2.35);
  col*=.85+.197*smoothstep(.01,.816,i.uv.y);
  col+=tint*float3(.28,.201,.087)*edging*saturate(n.y+.35)*i.col.a;
}
if(_Grass>.5)col*=1.+.29*FernPulse(i.w.xz-float2(727.12,709.27))*i.col.a;
col*=lerp(.59,1.,ao);
float mist=1.-exp(-.0066*max(0.,d-31.));
return half4(lerp(col,float3(.162,.276,.416),mist),1);}
ENDHLSL
}

Pass{
 Tags{"LightMode"="ShadowCaster"}
 Cull Off ColorMask 0 ZWrite On
 HLSLPROGRAM
 #pragma vertex cast
 #pragma fragment castFrag
 #pragma multi_compile_vertex _ _CASTING_PUNCTUAL_LIGHT_SHADOW
 float3 _LightDirection;
 float3 _LightPosition;
 B cast(A a){
  B o=vert(a);
  #if defined(_CASTING_PUNCTUAL_LIGHT_SHADOW)
    float3 light=normalize(_LightPosition-o.w);
  #else
    float3 light=_LightDirection;
  #endif
  o.vertex=ApplyShadowClamping(TransformWorldToHClip(ApplyShadowBias(o.w,o.n,light)));return o;
 }
 half4 castFrag(B i):SV_Target {ClipFoliage(i);return 0;}
 ENDHLSL
}
Pass{
 Tags{"LightMode"="DepthOnly"}
 Cull Off ColorMask R ZWrite On
 HLSLPROGRAM
 #pragma vertex vert
 #pragma fragment depthOnly
 half4 depthOnly(B i):SV_Target{ClipFoliage(i);return i.vertex.zzzz;}
 ENDHLSL
}
Pass{
 Tags{"LightMode"="DepthNormals"}
 Cull Off ZWrite On
 HLSLPROGRAM
 #pragma vertex vert
 #pragma fragment normalFrag
 #pragma multi_compile_fragment _ _GBUFFER_NORMALS_OCT
 half4 normalFrag(B i):SV_Target{
   ClipFoliage(i);
   #if defined(_GBUFFER_NORMALS_OCT)
      return half4(PackFloat2To888(saturate(PackNormalOctQuadEncode(normalize(i.n))*.5+.5)),0);
   #else
      return half4(normalize(i.n),0);
   #endif
 }
 ENDHLSL
}
}}
