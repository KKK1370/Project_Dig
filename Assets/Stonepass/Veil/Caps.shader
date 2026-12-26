Shader "DigTPS/Veil/Caps"{
Properties{_Reflections("Reflections",Cube)="black"{}}
SubShader{
Tags{"RenderPipeline"="UniversalPipeline" "RenderType"="Opaque" "Queue"="Geometry"}
Pass{
 Tags {"LightMode"="UniversalForwardOnly"}
 Cull Off
 HLSLPROGRAM
 #pragma target 4.0
 #pragma vertex vert
 #pragma fragment frag
 #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
 #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/DeclareDepthTexture.hlsl"
 #include "Weather.hlsl"
 TEXTURECUBE(_Reflections);SAMPLER(sampler_Reflections);
 static const float3 hub=float3(727.12,0,709.27);
 struct A{float4 p:POSITION;float3 n:NORMAL;float4 c:COLOR;float2 uv:TEXCOORD0;};
 struct B{float4 p:SV_POSITION;float3 w:TEXCOORD0;float3 n:TEXCOORD1;float4 c:COLOR;float2 uv:TEXCOORD2;};
 float hash(float2 x){float3 f=frac(x.xyx*float3(.1031,.1063,.0973));f+=dot(f,f.yzx+33.33);return frac((f.x+f.y)*f.z);}
 float noise(float2 p){float2 a=floor(p),u=frac(p);u=u*u*(3.-2.*u);return lerp(lerp(hash(a),hash(a+float2(1,0)),u.x),lerp(hash(a+float2(0,1)),hash(a+1.),u.x),u.y);}
 B vert(A i){
    B o;float3 w=TransformObjectToWorld(i.p.xyz);

    o.w=w-hub;o.n=TransformObjectToWorldNormal(i.n);o.p=TransformWorldToHClip(w);o.c=i.c;o.uv=i.uv;return o;
 }
 half4 frag(B i):SV_Target{
   float3 p=i.w,eye=_WorldSpaceCameraPos-hub;
   float d=distance(p,eye),t=_Time.y;
   float3 ray=(p-eye)/max(.0001,d);

   float3 n=normalize(i.n);
   float light=.39+.28*n.y+.12*n.x;
   float glow=smoothstep(.08,.83,i.c.a);
   float breathing=.88+.122*sin(.91*t+.47*p.x+.51*p.z);
   float3 col=i.c.rgb*(float3(.34,.49,.61)*light+glow*glow*breathing*.64);
   col+=float3(.017,.129,.111)*pow(1.-saturate(abs(dot(ray,n))),3.)*glow;
   float pores=noise(float2(p.x+.58*p.z,p.y+.41*p.z)*41.);
   float flesh=noise(float2(p.x-.7*p.z,p.y-.69*p.z)*10.4);
   col*=.78+.248*flesh+.135*pores;
   col+=float3(.22,.41,.32)*smoothstep(.78,.92,pores)*glow;
   if(i.uv.x>1.4){
     float petal=pow(.5+.5*cos(6.283185*(i.uv.x-2.)*36.),3.);
     float gills=1.-smoothstep(.12,.34,i.uv.y);
     float crown=smoothstep(.28,.98,i.uv.y);
     col+=float3(.033,.169,.136)*gills*(.59+petal);
     col+=i.c.rgb*pow(1.-saturate(abs(dot(ray,n))),3.)*.82;
     col+=float3(.029,.196,.113)*smoothstep(.42,.78,i.uv.y)*(1.-smoothstep(.71,.98,i.uv.y))*smoothstep(.59,.8,flesh);
     col*=1.09-.42*crown;
   }
   if(i.uv.x<-.1) {
     float piles=.5+.5*sin(31.*i.uv.y+1.3*sin(i.uv.x*8.));
     col*=.56+.43*piles;
     col+=float3(.021,.097,.067)*smoothstep(.81,.94,i.uv.y);
   }
   col*=1.-.42*smoothstep(9.,40.,p.z);
   return half4(caveAir(col,p,d),1);
 }
 ENDHLSL
}
}}
