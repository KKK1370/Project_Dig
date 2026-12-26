Shader "DigTPS/Brook/Minnow"{
 Properties{_Atlas("Palette",2D)="white"{} _Tone("Fin tint",Color)=(1,1,1,1) _Phase("Phase",Float)=0 _Cull("Cull",Float)=2 _Cutoff("Cutoff",Float)=0}
 SubShader{
 Tags {"RenderType"="Opaque" "RenderPipeline"="UniversalPipeline"}
 Pass{
  Tags{"LightMode"="UniversalForwardOnly"}
  HLSLPROGRAM
  #pragma vertex vert
  #pragma fragment frag
  #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
  TEXTURE2D(_Atlas); SAMPLER(sampler_Atlas);
  float4 _Tone; float _Phase;
  struct B{float4 clip:SV_POSITION;float3 n:TEXCOORD0;float2 uv:TEXCOORD1;float3 world:TEXCOORD2;float z:TEXCOORD3;};
  B vert(float4 p:POSITION,float3 n:NORMAL,float2 uv:TEXCOORD0){
    B o;float u=saturate(.5-p.z);float wave=_Time.y*10.7+_Phase*1.87-4.65*u;
    float flex=.169*u*u+.012;
    p.x+=flex*sin(wave);p.z+=.043*u*u*u*sin(wave)*sin(wave);
    n.z+=n.x*(.338*u*sin(wave)-4.65*flex*cos(wave));
    o.world=TransformObjectToWorld(p.xyz);o.clip=TransformWorldToHClip(o.world);o.n=TransformObjectToWorldNormal(n);o.uv=uv;o.z=p.z;return o;
  }
  half4 frag(B i):SV_Target{
    float3 raw=SAMPLE_TEXTURE2D(_Atlas,sampler_Atlas,i.uv).rgb;
    float3 n=normalize(i.n),v=GetWorldSpaceNormalizeViewDir(i.world);
    float rim=pow(saturate(1.-abs(dot(v,n))),2.);
    float stripe=saturate(.54+.5*n.y);
    float3 paint=lerp(float3(1.,.813,.465),_Tone.rgb,stripe);
    float y=dot(raw,float3(.24,.62,.14));
    float3 col=paint*(.31+.74*y+.23*stripe);
    col*=.58+.48*saturate(.5+.57*dot(n,normalize(float3(-.42,.86,.35))));
    col+=float3(.132,.23,.22)*rim;
    col+=float3(.54,.41,.25)*pow(saturate(dot(n,normalize(v+float3(.36,.8,.26)))),25.);
    col*=lerp(.072,1.,smoothstep(.009,.044,y));
    return half4(col+float3(.005,.022,.029),1);
  }
  ENDHLSL
 }
 UsePass "Universal Render Pipeline/Lit/DepthOnly"
 UsePass "Universal Render Pipeline/Lit/DepthNormals"
 }
}
