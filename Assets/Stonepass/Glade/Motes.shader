Shader "DigTPS/Glade/Motes"{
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
 #include "../Traverse/Weather.hlsl"
 TEXTURECUBE(_Reflections);SAMPLER(sampler_Reflections);
 static const float3 hub=float3(727.12,0,709.27);
 struct A{float4 p:POSITION;float3 n:NORMAL;float4 c:COLOR;float2 uv:TEXCOORD0;};
 struct B{float4 p:SV_POSITION;float3 w:TEXCOORD0;float3 n:TEXCOORD1;float4 c:COLOR;float2 uv:TEXCOORD2;};
 float hash(float2 x){float3 f=frac(x.xyx*float3(.1031,.1063,.0973));f+=dot(f,f.yzx+33.33);return frac((f.x+f.y)*f.z);}
 float noise(float2 p){float2 a=floor(p),u=frac(p);u=u*u*(3.-2.*u);return lerp(lerp(hash(a),hash(a+float2(1,0)),u.x),lerp(hash(a+float2(0,1)),hash(a+1.),u.x),u.y);}
 B vert(A i){
    B o;float3 w=TransformObjectToWorld(i.p.xyz);
    float3 delta=w-hub-_TraversePulse.xyz;float age=_Time.y-_TraversePulse.w; if(age>=0&&age<1.22)w+=normalize(delta+float3(.01,.04,0))*sin(age*6.2)*exp(-age*2.1)*(1.-smoothstep(1.,7.,length(delta)))*1.82;float f=w.z*3.45+w.x*.232;
 float seed=hash(w.xz+w.y*.202);
 float time=_Time.y*(.28+seed*.32);
 float wave=sin(time+f);
 w+=float3(.33*wave+.48*sin(.41*time+f),.91*sin(.51*time+2.47*f)+.139*wave,.31*cos(.89*time+f)+.18*sin(time*.67+w.y));
 float3 q=w-hub;
 float shaft=1.-smoothstep(2.3,10.,length(q.xz-float2(-5.,-32.)-(q.y-11.)*float2(.53,.83)));
 float warmth=shaft*smoothstep(2.,13.,q.y);
 float visibility=.24+.68*warmth+.32*smoothstep(.33,.95,wave);
 w+=mul((float3x3)UNITY_MATRIX_I_V,float3(i.uv*i.c.a*(.59+.51*seed),0));
 i.c.rgb=lerp(i.c.rgb,float3(1.,.85,.46),.82*warmth)*visibility;
    o.w=w-hub;o.n=TransformObjectToWorldNormal(i.n);o.p=TransformWorldToHClip(w);o.c=i.c;o.uv=i.uv;return o;
 }
 half4 frag(B i):SV_Target{
   float3 p=i.w,eye=_WorldSpaceCameraPos-hub;
   float d=distance(p,eye),t=_Time.y;
   float3 ray=(p-eye)/max(.0001,d);
   float r=length(i.uv);
 float glint=1.74*exp(-63.*r*r)+.215*exp(-6.6*r*r);
 float blink=.68+.26*sin(1.37*p.y+t*.71)+.06*sin(.47*t+2.*p.x);
 return half4(i.c.rgb*glint*blink*smoothstep(.64,3.8,d)*(1.-smoothstep(47.,83.,d)),0);
 }
 ENDHLSL
}
}}
