Shader "DwarfVillage/Hearthlight"
{
 Properties {
   _Contact("Footprints",2D)="white"{}
   _Span("Half extents",Vector)=(4,4,4,0)
   _Hearth("Fire",Vector)=(0,1,2,1)
   _Skylight("Window",Vector)=(0,2,2,1)
   _Lamps("Lanterns XZ",Vector)=(0,0,0,0)
   _Gem("Accent",Vector)=(0,2,0,0)
   _BaseMap("White",2D)="white"{} _BaseColor("Tint",Color)=(1,1,1,1) _Cull("Faces",Float)=0 _Cutoff("Clip",Float)=0
 }
 SubShader {
  Tags{"RenderType"="Opaque" "RenderPipeline"="UniversalPipeline"}
  Pass {
   Tags{"LightMode"="UniversalForwardOnly"}
   Cull Off
   HLSLPROGRAM
   #pragma target 4.5
   #pragma vertex vert
   #pragma fragment frag
   #pragma multi_compile_fragment _ _SCREEN_SPACE_OCCLUSION
   #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
   #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"
   TEXTURE2D(_Contact); SAMPLER(sampler_Contact);
   float4 _CinderhookFoot;
   CBUFFER_START(UnityPerMaterial)
   float4 _Span, _Hearth, _Skylight, _Lamps, _Gem;
   CBUFFER_END
   struct A{float3 p:POSITION;float3 n:NORMAL;float4 c:COLOR;float2 uv:TEXCOORD0;};
   struct B{float4 p:SV_POSITION;float3 local:TEXCOORD0;float3 n:TEXCOORD1;half4 c:COLOR;float2 uv:TEXCOORD2;};
   B vert(A a){
     B o; o.c=a.c;o.n=a.n;o.uv=a.uv;
     if(abs(a.c.a*255.-9.)<.3){
       float gust=sin(9.1*_Time.y+11.*a.p.z+3.*a.p.x)+.45*sin(17.*_Time.y+12.*a.p.x);
       a.p.xy+=float2(.035,.084)*gust*saturate(a.p.y-.45);
     }
     o.local=a.p; o.p=TransformObjectToHClip(a.p);return o;
   }
   float h(float2 uv){float3 q=frac(uv.xyx*float3(.1437,.1453,.1379));q+=dot(q,q.zxy+19.278);return frac((q.x+q.y)*q.z);}
   float noise2(float2 uv){float2 s=floor(uv),a=frac(uv);a=a*a*(3.-2.*a);
    return lerp(lerp(h(s),h(s+float2(1,0)),a.x),lerp(h(s+float2(0,1)),h(s+1.),a.x),a.y);}
   float lightAt(float3 d,float3 n,float3 v,float metal){
     float r=dot(d,d);
     float3 l=d*rsqrt(r+.0001);
     float spec=pow(saturate(dot(n,normalize(l+v))),24)*metal;
     return (.15+.85*saturate(dot(n,l)) + 2.5*spec)/(1.+.89*r);
   }
   #include "CinderAtmosphere.hlsl"
   half4 roomSurface(B i,bool face){
     float3 p=i.local,N=normalize(i.n)*(face?1.:-1.),V=normalize(TransformWorldToObject(_WorldSpaceCameraPos.xyz)-p);
     int k=int(i.c.a*255+.5);
     float2 uv=float2(p.x+.69*p.z,p.y+p.z*.93-.09*p.x);
     float3 base=SRGBToLinear(i.c.rgb);
     float t=_Time.y;float wave=.96+.054*sin(9.*t)+.031*cos(14.*t);
     if(k==9)return half4(base*float3(4.1,2.1,1.)*wave*(.87+.28*sin(11.*p.y+9.*p.x+7.*t)),1);
     if(k==23||k==5)return half4(base*float3(4.2,2.47,1.56)*wave,1);
     if(k==30){
        float v=smoothstep(_Skylight.y-.57,_Skylight.y+.57,p.y);
        float3 day=lerp(float3(1.13,.85,.56),base*1.06,v);
        return half4(lerp(day*lerp(1.,float3(1.2,.61,.366),_CinderTime.y),float3(.048,.12,.259)*(.63+.46*v),_CinderTime.x),1);
     }
     float skin=noise2(uv*26.)-.5;
     if(k==1||k==11){
        float2 g=i.uv;
        g.y+=.031*noise2(g*float2(1.5,5.))+.015*sin(3.*g.x+5.*g.y);
        base*=.84+.26*noise2(g*float2(2.,26.))+.09*noise2(g*float2(5.,111.))+.054*skin;
     }else if(k==3||k==16){
        float chip=noise2(uv*3.8+noise2(uv*2.)*.39);
        base*=.77+.29*chip+.16*noise2(uv*12.)+.105*skin;
     }else base*=1.+.099*skin;
     float m=(k==4||k==17)?1.:.035;
     float3 sky=float3(.153,.183,.244)*(.79+.21*N.y);
     float3 key=float3(1.,.408,.135);
     float3 light=sky+key*(lightAt(_Hearth.xyz-p,N,V,m)*_Hearth.w*wave);
     light+=float3(.53,.81,1.)*_Skylight.w*lightAt(_Skylight.xyz-p,N,V,m)*(1.-.79*_CinderTime.x);
     light+=float3(.17,.88,.89)*_Gem.w*lightAt(_Gem.xyz-p,N,V,m);
     float3 a=float3(_Lamps.x,_Span.w,_Lamps.y),b=float3(_Lamps.z,_Span.w,_Lamps.w);
     light+=float3(1.,.59,.294)*3.38*(lightAt(a-p,N,V,m)+lightAt(b-p,N,V,m));
     float floorAO=SAMPLE_TEXTURE2D(_Contact,sampler_Contact,.5+.5*p.xz/_Span.xz).r;
     float shade=lerp(floorAO,1.,smoothstep(.055,.46,p.y));
     float2 wall=_Span.xz-abs(p.xz);
     shade*=.74+.26*smoothstep(.0,.56,p.y+max(0.,N.y)*.56);
     shade*=.76+.24*smoothstep(0.,.62,min(wall.x+abs(N.x),wall.y+abs(N.z)));
     #if defined(_SCREEN_SPACE_OCCLUSION)
        shade*=GetScreenSpaceAmbientOcclusion(GetNormalizedScreenSpaceUV(i.p)).indirectAmbientOcclusion;
     #endif
     float3 r1=p-float3(0,1.53,-_Span.z);
     light+=float3(1.,.56,.21)*3.39/(.69+dot(r1,r1))*(1.-.79*_CinderTime.x);
     float3 feet=TransformObjectToWorld(p)-_CinderhookFoot.xyz;
     shade*=1.-_CinderhookFoot.w*.62*exp2(-dot(feet.xz,feet.xz)*7.-feet.y*feet.y*4.);
     float3 col=base*light*shade;
     float3 viewOS=TransformWorldToObject(_WorldSpaceCameraPos.xyz);
     float3 ray=p-viewOS;
     float dist2=max(.001,dot(ray,ray));
     float3 a0=a-viewOS,b0=b-viewOS;
     float3 da=a0-ray*saturate(dot(a0,ray)/dist2),db=b0-ray*saturate(dot(b0,ray)/dist2);
     float3 glow=_Hearth.xyz-viewOS;
     float3 coals=glow-ray*saturate(dot(glow,ray)/dist2);
     col+=float3(1.,.33,.067)*(.18*saturate(_Hearth.w)*exp2(-dot(coals,coals)*2.26)*wave+.194*(exp2(-dot(da,da)*7.2)+exp2(-dot(db,db)*7.2)));
     col*=1.-.25*smoothstep(_Span.y*.47,_Span.y,p.y);
     col=lerp(col,float3(.056,.071,.083),min(.11,.011*sqrt(dist2)));
     if(k==17)col+=base*float3(.64,1.15,1.24)+.26*pow(1.-saturate(dot(N,V)),3.);
     if(k==4)col+=float3(.14,.093,.045)*pow(1.-saturate(dot(N,V)),3.);
     return half4(col+.003,1);
   }
   half4 frag(B i,bool face:SV_IsFrontFace):SV_Target{
     float3 col=roomSurface(i,face).rgb;
     // Keep the hearth clear indoors. From the street, even the ceiling and
     // lamps behind the lintel should recede into the same air as the facade.
     float2 outside=max(abs(TransformWorldToObject(_WorldSpaceCameraPos).xz)-_Span.xz,0.);
     float blend=smoothstep(3.5,11.,length(outside));
     if(blend>0.){
        float3 p=TransformObjectToWorld(i.local);
        float3 bounce=float3(.055,.027,.011)*(.87+.36*_CinderTime.x);
        float3 distant=atmosphere(col+bounce,p,GetWorldSpaceNormalizeViewDir(p),GetMainLight().direction);
        col=lerp(col,distant,blend);
     }
     return half4(col,1);
   }
   ENDHLSL
  }
  UsePass "Universal Render Pipeline/Lit/DepthOnly"
  UsePass "Universal Render Pipeline/Lit/DepthNormals"
 }
}
