Shader "DigTPS/Fern/Flight" {
SubShader { Tags {"RenderPipeline"="UniversalPipeline" "RenderType"="Opaque"}
 Pass {Cull Off
 HLSLPROGRAM
 #pragma vertex vert
 #pragma fragment frag
 #pragma multi_compile_fog
 #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
 #include "Weather.hlsl"
 struct A {float4 p:POSITION;float4 col:COLOR;float2 uv:TEXCOORD0;float3 bone:TEXCOORD1;};
 struct V {float4 p:SV_POSITION;float3 col:COLOR;float fog:TEXCOORD0;};
 float2 turn(float2 v,float a){float s,c;sincos(a,s,c);return float2(c*v.x-s*v.y,s*v.x+c*v.y);}
 V vert(A a){
  V o;float3 p=a.p.xyz;
  float t=_Time.y;float id=a.uv.y;float seed=id*22.31;float3 u=a.bone;
  float3 light=1.;float side=sign(u.x);
  if(a.uv.x<.5){
    float angle=t*.209+(id<4.5?.62:2.35)+.085*id+.046*sin(seed+t*.63);
    u*=1.09;
    float3 forward=normalize(float3(-25.*sin(angle),2.32*cos(2.*angle),14.*cos(angle)));
    float3 right=normalize(cross(float3(0,1,0),forward));
    float3 normal=cross(forward,right);
    float span=abs(u.x);
    float flaps=smoothstep(.22,.89,sin(t*1.49+seed));
    float beat=t*14.2+seed-.67*span;
    if(a.col.a>.2){
     u.xy=turn(u.xy,side*(.12+.49*flaps*sin(beat)+.052*cos(t*3.6+seed)));
     u.z+=flaps*span*.047*sin(beat+1.7);
    }
    u.xy=turn(u.xy,.23+.17*sin(angle*2.+seed));
    p+=float3(25.*cos(angle),1.29*sin(2.*angle+.13*id)+.49*cos(seed+t),14.*sin(angle));
    p+=right*u.x+normal*u.y+forward*u.z;
  }else if(a.uv.x<1.5){
    float glide=t*(.94+.18*sin(seed))+seed;
    float tilt=.7+.8*sin(t*(41.+4.1*cos(seed))+seed+.93*sin(3.2*t+seed));
    if(a.col.a>.2)u.xy=turn(u.xy,side*tilt);
    u.yz=turn(u.yz,.19*cos(2.*glide)-.07);
    u.xz=turn(u.xz,glide+.38*sin(2.*glide));
    p+=float3(.76*cos(glide)+.23*sin(1.43*glide),.17*sin(2.63*glide)+.071*sin(5.37*t+seed),.61*sin(glide)+.21*cos(1.78*glide))+u;
    light=float3(1.62,1.43,1.27)*(.76+.32*cos(tilt));
  }else{
    float age=frac(.113*t+.026*sin(seed)*t+seed);
    float phase=age*6.28318+seed;
    float fade=smoothstep(.0,.12,min(age,1.-age));
    u.xy=turn(u.xy,phase*2.+sin(phase*4.)*.9);
    u.xz=turn(u.xz,seed+phase*1.9);
    float gust=FernPulse(p.xz+age*float2(5.1,1.76));
    float fall=6.87*(1.-age)+.169*sin(phase*4.)+.42*gust;
    p+=float3(6.44*age-.87+.68*cos(phase*2.)+.86*gust,fall,2.19*age+.74*sin(phase*2.))+u*fade*1.28;
    light=.68+.32*cos(phase*3.);
  }
  o.p=TransformObjectToHClip(p);o.fog=ComputeFogFactor(o.p.z);o.col=a.col.rgb*light;return o;
 }
 half4 frag(V i):SV_Target{return half4(MixFog(i.col,i.fog),1);}
 ENDHLSL
 }
}}
