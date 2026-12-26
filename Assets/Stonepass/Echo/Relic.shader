Shader "DigTPS/Echo/Relic"{
Properties {
 _BaseMap("Palette",2D)="white"{}
 _Grain("Surface",2D)="gray"{}
 _Offering("Local light",Vector)=(0,0,0,0) _Mode("Stone, wood, lantern, amber",Float)=0
 _Cull("Cull",Float)=2
 _Cutoff("Cutoff",Float)=0
}
SubShader{
 Tags{"RenderType"="Opaque" "RenderPipeline"="UniversalPipeline"}
 Pass{
  Tags{"LightMode"="UniversalForwardOnly"}
  HLSLPROGRAM
  #pragma vertex vert
  #pragma fragment frag
  #pragma multi_compile_fragment _ _SCREEN_SPACE_OCCLUSION
  #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
  #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"
  #include "../Lode/Weather.hlsl"
  #include "../Thimble/Workshop.hlsl"
  TEXTURE2D(_BaseMap);SAMPLER(sampler_BaseMap);
  float _Mode;float4 _Offering;
  struct A {float4 vertex:POSITION;float3 normal:NORMAL;float2 uv:TEXCOORD0;};
  struct B {float4 clip:SV_POSITION;float3 world:TEXCOORD0;float3 normal:TEXCOORD1;float2 uv:TEXCOORD2;float3 obj:TEXCOORD3;};
  B vert(A i){
   B o;o.obj=i.vertex.xyz;o.world=TransformObjectToWorld(o.obj);o.clip=TransformWorldToHClip(o.world);
   o.normal=TransformObjectToWorldNormal(i.normal);o.uv=i.uv;return o;
  }
  half4 frag(B i):SV_Target{
   float3 p=i.world-float3(727.12,0.,709.27);
   float3 view=GetWorldSpaceNormalizeViewDir(i.world);
   float dist=distance(i.world,_WorldSpaceCameraPos);
   float3 n=normalize(i.normal);
   float3 ink=SAMPLE_TEXTURE2D(_BaseMap,sampler_BaseMap,i.uv).rgb;
   float t=_Time.y;
   float pulse=.87+.13*sin(t*1.39);
   float glint=pow(saturate(1.-abs(dot(n,view))),3.);
   float ao=GetScreenSpaceAmbientOcclusion(GetNormalizedScreenSpaceUV(i.clip)).indirectAmbientOcclusion;
   float3 grain=cork(p,n,.123);
   float3 c;
   if(_Mode<.5){
     float3 l=normalize(float3(-.72,.76,-.53));
     float face=saturate(.39+.69*dot(n,l));
     float3 key=lerp(float3(.018,.032,.052),float3(.178,.149,.119),face);
     float3 broad=cork(p,n,.027);
     float k=.5+.25*sin(p.y*3.1+.59*p.x+1.7*sin(.82*p.z))+.18*sin(.83*p.x+.67*p.z-p.y)+broad.b*.49;
     float moss=smoothstep(.44,.78,k+.51*grain.g+.26*broad.g)*smoothstep(.04,.64,n.y+.2*k);
     c=key*(.48+.94*ink.g)*(.84+.32*k+.34*broad.g+.24*grain.g+.16*grain.r);
     c=lerp(c,c*float3(.57,1.05,.42)+float3(.018,.032,.003),moss*.9);
     c+=float3(.035,.082,.096)*glint*(.26+.74*face);
     c*=1.-.39*smoothstep(48.,51.,p.x)*(1.-smoothstep(2.,5.,p.y));float3 heart=float3(-2.,7.4,49.)-p;
     c+=float3(1.17,.48,.075)*pulse*saturate(dot(n,normalize(heart)))/(1.+dot(heart,heart)*.67);
     float3 sea=_Offering.xyz-p;
     float teal=saturate(dot(n,normalize(sea))*.74+.26);
     c*=.65+.35*smoothstep(-.51,.34,n.y);
     c+=float3(.029,.81,.69)*(.17+.83*teal)*(.91+.09*sin(t*1.39))/(1.+dot(sea,sea)*1.44);
     c*=.28+.72*ao;
     float rune=max(smoothstep(.15,.55,min(ink.r,ink.b)-ink.g),smoothstep(.22,.54,ink.g-ink.r));
     float3 fire=lerp(float3(.036,.63,.54),float3(2.34,.864,.135),smoothstep(21.,43.,p.z));
          float awake=1.-smoothstep(5.,17.,dist);
     float life=.78+.16*sin(t*1.39+.24*p.y)+.26*awake;
     c=lerp(c,fire*life*(.86+.36*k+.26*grain.g),rune);
   }else if(_Mode<1.5){
     float3 lamp=_Offering.xyz-p;
     float wash=1./(.56+dot(lamp,lamp));
     float wood=.9+.07*sin(98.*i.obj.y+3.*sin(i.obj.x*3.5)+grain.g*4.)+.29*grain.g;
     c=ink*wood*(float3(.69,.89,1.23)*(.59+.62*n.y)+float3(4.2,2.26,.9)*wash*(.21+.79*saturate(dot(n,normalize(lamp)))));
     c+=float3(.064,.115,.164)*(.18+.82*glint)*(.75+.25*n.y);
     c*=smoothstep(-2.51,-1.91,p.y)*.72+.28;
     c*=.4+.6*ao;
   }else if(_Mode<2.5){
     c=lerp(float3(.035,.033,.04)+.065*saturate(n.y)+.079*glint,float3(4.7,1.82,.17)*(.93+.07*sin(t*3.74)),smoothstep(.18,.74,ink.r-ink.b));
   }else{
     float fac=saturate(.5+.5*dot(n,normalize(float3(-.6,.56,-.41))));
     float core=exp(-2.4*abs(p.y-7.4-.129*sin(t*1.39)));
     float ev=pow(saturate(dot(reflect(-view,n),normalize(float3(-.51,.42,-.72)))),14.);
     c=lerp(float3(.33,.047,.008),float3(2.28,.94,.105),fac*fac);
     c+=float3(1.59,.47,.07)*(core*.56+glint*.72)+float3(2.23,1.51,.89)*ev;
     float hot=saturate(.57+dot(n,normalize(float3(-.34,.68,.71)))*.48);
     float refraction=.5+.5*sin(i.obj.y*4.7+i.obj.x*2.8+dot(n,view)*6.4+1.4*t);
     float rim=pow(1.-saturate(dot(view,n)),2.2);
     float side=smoothstep(.29,.9,hot+.23*refraction);
     c=lerp(float3(.149,.022,.006),float3(1.08,.18,.015),fac);
     c+=float3(1.51,.61,.029)*side+float3(1.78,.89,.235)*(core*.43+rim*.71+ev);
     if(p.x>26.) c=float3(.006,.053,.076)+float3(.024,.48,.38)*fac+float3(.157,.76,.74)*(side*.77+rim*.67+ev);
     c*=pulse;
   }
   return half4(caveAir(c,p,dist),1.);
  }
  ENDHLSL
 }
 UsePass "Universal Render Pipeline/Lit/ShadowCaster"
 UsePass "Universal Render Pipeline/Lit/DepthOnly"
 UsePass "Universal Render Pipeline/Lit/DepthNormals"
}
}
