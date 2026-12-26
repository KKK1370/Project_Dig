Shader "DigTPS/Raven/Motes"{
SubShader{
 Tags{"RenderPipeline"="UniversalPipeline" "RenderType"="Transparent" "Queue"="Transparent+14"}
 Pass{
 Blend SrcAlpha OneMinusSrcAlpha ZWrite Off Cull Off
 HLSLPROGRAM
 #pragma vertex vert
 #pragma fragment frag
 #pragma target 3.5
 #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
 struct A{float4 p:POSITION;float3 n:NORMAL;float2 uv:TEXCOORD0;};
 struct B{float4 p:SV_POSITION;float2 uv:TEXCOORD0;half4 color:COLOR;};
 B vert(A i){
  B o;float3 w=TransformObjectToWorld(i.p.xyz);
  float2 spec=i.n.xy/max(.00001,i.n.z);
  float id=round(spec.y),t=_Time.y;
  float h=frac(id*.6180339),g=frac((id+.4)*.754877),k=frac(id*.3317);
  float2 scale;float d=distance(_WorldSpaceCameraPos,w);
  if(spec.x<.1){
    float phase=t*(.43+.21*g)+h*6.283;
    float flicker=.5+.5*sin(phase*1.83+6.28*k);
    w+=float3(.55*sin(phase),.65*cos(.72*phase),.52*cos(phase+h));
    scale=min(.078,.025+.038*g+.00029*d);
    o.color=half4(1.97,1.43,.59,(.13+.52*flicker*flicker)*smoothstep(3.,9.,d));
  }else{
    float high=step(.5,spec.x);
    float velocity=(1.2+g*1.75)*(.97+high*.84);
    float span=2.*velocity/9.81;
    float u=frac(t/span+h),age=u*span;
    float phi=3.4*k-1.7;
    w+=float3((2.*high-1.)*cos(phi),0,sin(phi))*age*(.94+1.74*h);
    w.y+=age*(velocity-4.905*age)+.025;
    scale=float2(.018,.03+.013*abs(velocity-9.81*age))*(.62+.66*g)*(.84+high);
    o.color=half4(.72,.97,1.08,.77*sin(3.14159*u)*smoothstep(.2,1.,d));
    if(k<.18){
      scale=(.12+.31*u)*(.54+.75*high);
      o.color=half4(.63,.87,.89,.18*sin(3.14159*u));
    }
  }
  w+=mul((float3x3)UNITY_MATRIX_I_V,float3(i.uv*scale,0));
  o.p=TransformWorldToHClip(w);o.uv=i.uv;return o;
 }
 half4 frag(B i):SV_Target{
   float f=saturate(1.-dot(i.uv,i.uv));
   return half4(i.color.rgb,i.color.a*f*f);
 }
 ENDHLSL
 }
}}
