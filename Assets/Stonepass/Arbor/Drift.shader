Shader "DigTPS/Arbor/Drift" {
 Properties { _BaseMap("Base",2D)="white"{} _BaseColor("Tint",Color)=(1,1,1,1) _Cutoff("Cutoff",Float)=0 _Cull("Cull",Float)=0 }
 SubShader {
 Tags{"RenderPipeline"="UniversalPipeline" "RenderType"="Opaque"}
 Pass {
  Tags{"LightMode"="UniversalForwardOnly"}
  Cull Off
  HLSLPROGRAM
  #pragma vertex vert
  #pragma fragment frag
  #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
  #include "../Lode/Weather.hlsl"
  struct In {float3 xyz:POSITION;float3 n:NORMAL;};
  struct Out {float4 clip:SV_POSITION;float3 p:TEXCOORD0;};
  Out vert(In i){Out o;float3 w=TransformObjectToWorld(i.xyz);o.clip=TransformWorldToHClip(w);float3 p=w-float3(728.12,2.38,644.27);
   o.p=float3(dot(p.xz,float2(-.515038,.857167)),p.y,dot(p.xz,float2(-.857167,-.515038)));return o;}
  half4 frag(Out i):SV_Target {
   float3 p=i.p;
   float3 nn=normalize(cross(ddy(p),ddx(p)));
   float3 center=float3(5.25,2.21,p.z);
   nn*=sign(dot(nn,center-p));
   float2 uv=float2(p.z+.64*p.x,.86*p.y+.174*p.z+.21*p.x);
   uv+=.27*float2(silt(uv*.57),silt(uv*.91+2.41));
   float a=silt(.63*uv),b=silt(uv*2.93+.46*a);
   float c=silt(11.9*uv+.57*b);
   float bed=abs(frac(.89*uv.y+.35*a+.096*b+.024*c)-.5);
   float flake=1.-smoothstep(.004,.033,bed);
   float3 rock=float3(.262,.216,.192)*(.51+.4*a+.28*b+.2*c-.27*flake);
   float fold=silt(uv*float2(.63,1.18)+.31*b);
   float joint=fold+.14*b+.041*c-.592;
   float edge=1.-smoothstep(.002,.024,abs(joint));
   float offset=1.-smoothstep(.004,.044,abs(joint-.039));
   float accent=smoothstep(.32,.72,b+.19*c);
   float chip=silt(uv*float2(4.2,6.83)+.3*a);
   float grain=silt(uv*39.+.8*c);
   rock*=.81+.333*fold+.18*(grain-.5)+.36*(chip-.5)+accent*(-.64*edge+.31*offset);
   rock=lerp(rock*float3(.74,.82,.94),rock*float3(1.16,1.021,.93),smoothstep(.27,.77,b+.21*c));
   float3 d0=p-float3(p.x>5.25?7.87:2.63,2.94,p.z>17.6?20.46:14.66);
   float3 d1=p-float3(2.63,2.94,23.36);
   float3 d2=p-float3(9.03,2.95,28.26);
   float light=2.07/(1.+dot(d0,d0))+.82/(1.+dot(d1,d1))+.67/(1.+dot(d2,d2));
   float3 toward=-normalize(d0+.01);
   light*=.51+.69*saturate(dot(toward,nn));
   float depth=1.-smoothstep(15.,32.,p.z);
   float3 col=rock*(float3(.087,.104,.143)*depth+float3(1.,.56,.253)*light*(.96+.04*sin(3.61*_Time.y)));
   col*=1.-.982*smoothstep(26.4,31.5,p.z);
   col*=.68+.32*smoothstep(0.,1.4,p.y);
   float postD=min(abs(p.z-20.97),min(abs(p.z-18.11),min(abs(p.z-23.9),abs(p.z-26.3))));
   col*=1.-.56*(1.-smoothstep(.22,.82,postD));
   col+=float3(.003,.005,.008)*(.42+.58*depth);
   float collar=(1.-smoothstep(.02,.59,p.y+chip*.14))*(1.-smoothstep(.0,.73,abs(abs(p.x-5.25)-3.07)));
   col=lerp(col,col*float3(.39,.57,.29),collar);
   return half4(col,1);
  }
  ENDHLSL
 }
 UsePass "Universal Render Pipeline/Lit/DepthOnly"
 UsePass "Universal Render Pipeline/Lit/DepthNormals"
 }
}
