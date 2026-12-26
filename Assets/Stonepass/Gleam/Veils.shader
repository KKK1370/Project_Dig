Shader "DigTPS/Gleam/Veils"{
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
 #include "../Prism/Weather.hlsl"
 TEXTURECUBE(_Reflections);SAMPLER(sampler_Reflections);
 static const float3 hub=float3(727.12,0,709.27);
 struct A{float4 p:POSITION;float3 n:NORMAL;float4 c:COLOR;float2 uv:TEXCOORD0;};
 struct B{float4 p:SV_POSITION;float3 w:TEXCOORD0;float3 n:TEXCOORD1;float4 c:COLOR;float2 uv:TEXCOORD2;};
 float hash(float2 x){float3 f=frac(x.xyx*float3(.1031,.1063,.0973));f+=dot(f,f.yzx+33.33);return frac((f.x+f.y)*f.z);}
 float noise(float2 p){float2 a=floor(p),u=frac(p);u=u*u*(3.-2.*u);return lerp(lerp(hash(a),hash(a+float2(1,0)),u.x),lerp(hash(a+float2(0,1)),hash(a+1.),u.x),u.y);}

 float _PreviewTime;

 B vert(A i){
    B o;float3 w=TransformObjectToWorld(i.p.xyz);
    float t=_Time.y+_PreviewTime;
    float id=i.uv.x; float phase=i.uv.y;
    float h=hash(float2(id,37.)),a=hash(float2(id,9.27));
    float2 uv=i.n.xy;
    float2 scale=0.;
    o.c=i.c;
    if(i.c.a<.36){
      float u=frac(t*(.52+.59*h)+a*5.);
      w+=float3(-u*(.4+.73*h),(.29+1.55*h)*u,(a-.5)*1.79*u);
      scale=(.16+.77*u)*(.65+h);
      o.c.a=sin(3.14159*u)*.026;
      if(w.x<hub.x-65.){scale*=1.72;w.y+=.47*u;o.c.a*=1.23;}
    }else{
      float age=frac((t+phase)/28.)*28.-h*2.27;
      float u=saturate(age/(1.7+.86*a));
      w+=float3(a-.5,-.76,u*(.88-h))*u*2.-float3(0.,9.16*u*u,0.);
      scale=(.13+.61*u)*(.47+h);
      o.c.a=sin(3.14159*u)*.157;
    }
    w+=mul((float3x3)UNITY_MATRIX_I_V,float3(uv*scale,0));
    o.w=w-hub;o.uv=uv;o.n=float3(id,phase,0.);o.p=TransformWorldToHClip(w);return o;
 }
 half4 frag(B i):SV_Target{
    float3 p=i.w;
    float grain=noise(i.uv*2.83+float2(.54*_Time.y,i.n.x));
    float raw=SampleSceneDepth(GetNormalizedScreenSpaceUV(i.p));
    float fade=saturate((LinearEyeDepth(raw,_ZBufferParams)+TransformWorldToView(hub+p).z)*4.);
    float edge=1.-smoothstep(.02,1.,length(i.uv)+.31*(grain-.49));
    return half4(caveAir(i.c.rgb,p,distance(_WorldSpaceCameraPos-hub,p)),fade*edge*i.c.a*(.42+.81*grain));
 }
 ENDHLSL
}
}}
