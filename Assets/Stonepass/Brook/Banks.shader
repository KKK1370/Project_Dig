Shader "DigTPS/Brook/Stone and root" {
 Properties { _Grain("Grain",2D)="gray"{} _Wood("Wood",Float)=0 _Cull("Cull",Float)=0 _Cutoff("Cutoff",Float)=0 }
 SubShader {
  Tags {"RenderPipeline"="UniversalPipeline" "RenderType"="Opaque"}
  Pass {
   Tags {"LightMode"="UniversalForwardOnly"} Cull Off
   HLSLPROGRAM
   #pragma vertex vert
   #pragma fragment frag
   #pragma multi_compile_fragment _ _SCREEN_SPACE_OCCLUSION
   #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
   #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"
   #include "../Lode/Weather.hlsl"
   #include "../Thimble/Workshop.hlsl"
   float _Wood;
   struct A{float4 p:POSITION;float3 n:NORMAL;float4 c:COLOR;float2 uv:TEXCOORD0;};
   struct B{float4 p:SV_POSITION;float3 w:TEXCOORD0;float3 n:TEXCOORD1;float4 c:COLOR;float2 uv:TEXCOORD2;};
   B vert(A i){B o;o.w=TransformObjectToWorld(i.p.xyz);o.n=TransformObjectToWorldNormal(i.n);o.p=TransformWorldToHClip(o.w);o.c=i.c;o.uv=i.uv;return o;}
   half4 frag(B i):SV_Target{
    float3 p=i.w-float3(727.12,0.,709.27);
    float3 n=normalize(i.n),v=GetWorldSpaceNormalizeViewDir(i.w);
    float face=saturate(.45+.56*dot(n,normalize(float3(-.8,.58,-.32))));
    float3 grain=cork(p,n,.093),cloud=cork(p,n,.023);
    float ao=GetScreenSpaceAmbientOcclusion(GetNormalizedScreenSpaceUV(i.p)).indirectAmbientOcclusion;
    float3 col;
    if(_Wood>.5){
      float a=i.uv.x+sin(.82*i.uv.y+i.uv.x*12.56)*.022;
      float ridge=.5+.5*sin(6.283*9.*a+.59*sin(i.uv.y*2.61+1.7)+.54*grain.g);
      float fine=.5+.5*cos(6.283*23.*a+sin(i.uv.y*3.19)+.82*cloud.g);
      float fissure=smoothstep(.81,.99,ridge+.14*grain.b);
      col=i.c.rgb*float3(.47,.58,.67)*(.33+.69*face)*(.92+.13*fine-.34*fissure+.18*cloud.g);
      col+=float3(.021,.023,.037)*(.82-.47*face);
      float moss=smoothstep(.4,.84,n.y+.46*cloud.b+.37*grain.g+.14*sin(.96*p.z+.72*p.x));
      col=lerp(col,float3(.072,.114,.035)*(.28+.88*face)*(.82+.49*cloud.g),.89*moss);
            float split=sin(6.283*4.*a+.49*sin(2.1*i.uv.y+.31*grain.r));
      col*=.88+.19*split+.16*grain.b;
      col*=.63+.37*i.c.a;
      col+=float3(.008,.013,.013);
      col*=.82+.16*saturate(.6*n.y+.4)+.12*cloud.b;
      if(p.x<0.) col*=float3(.52,.62,.72);
    }else{
      float3 facet=normalize(cross(ddy(p),ddx(p)));if(dot(facet,n)<0.)facet=-facet;
      n=normalize(lerp(n,facet,.32));
      float daylight=smoothstep(-86.,-75.,p.x);
      float sky=saturate(.48+.62*dot(n,normalize(float3(.74,.61,-.35))));
      float ridged=sin(4.7*p.y+.66*p.x+.29*p.z+.56*sin(1.2*p.z)+.31*cloud.b);
      float band=smoothstep(.6,1.,ridged+.3*grain.g);
      col=lerp(float3(.009,.019,.036),float3(.147,.135,.101),sky*daylight);
      col+=float3(.009,.028,.037)*(.29+.71*sky);
      col*=.85+.17*band+.32*cloud.g+.12*grain.b;
      float moss=smoothstep(.44,.93,n.y+.36*grain.g+.41*cloud.b);
      col=lerp(col,col*float3(.54,1.13,.58),moss);
      float pool=saturate(1.-smoothstep(-1.8,1.86,p.y));
      float light=.5+.5*sin(3.9*p.x+5.2*p.z+6.2*p.y+.8*sin(3.*p.z+_Time.y)+_Time.y*1.53);
      col+=float3(.001,.065,.086)*pool*(.46+.54*light)*daylight;
      col+=float3(.014,.124,.099)*exp(-.37*dot(p-float3(-83.7,-.9,17.8),p-float3(-83.7,-.9,17.8)));
      float outer=smoothstep(-80.6,-76.9,p.x);
      float3 sunRock=float3(.079,.071,.061)*(.59+.63*sky+.48*cloud.g+.25*grain.b);
      sunRock*=.86+.14*sin(2.62*p.y+.67*p.z+.56*grain.g+.16*cloud.r);
      col=lerp(col,sunRock*(1.-.34*band)+float3(.009,.013,.016),outer*.88);
      col*=.65+.35*smoothstep(-2.,-.66,p.y);
      float ripple=abs(sin(2.1*p.z+3.52*p.y+.46*_Time.y+sin(2.02*p.y+.53*p.x-.78*_Time.y))+.65*cos(3.11*p.x-2.67*p.y+.53*_Time.y+.65*sin(2.8*p.z)));
      float caustic=1.-smoothstep(.01,.235,ripple);
      col+=float3(.009,.067,.074)*caustic*(.36+.64*light)*(1.-outer)*(1.-smoothstep(-.86,1.74,p.y));
    }
    col*=.95+.28*grain.g+.14*grain.r;
    col+=float3(.096,.067,.034)*pow(saturate(1.-abs(dot(v,n))),3.)*face;
    return half4(caveAir(col*(.33+.67*ao),p,distance(_WorldSpaceCameraPos,i.w)),1);
   }
   ENDHLSL
  }
  UsePass "Universal Render Pipeline/Lit/ShadowCaster"
  UsePass "Universal Render Pipeline/Lit/DepthOnly"
  UsePass "Universal Render Pipeline/Lit/DepthNormals"
 }
}
