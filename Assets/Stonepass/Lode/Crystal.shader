Shader "DigTPS/Lode/Crystal"{
Properties{_Reflections("Reflections",Cube)="black"{}}
SubShader{
Tags{"RenderPipeline"="UniversalPipeline" "RenderType"="Transparent" "Queue"="Transparent-80"}
Pass{
 Tags {"LightMode"="UniversalForwardOnly"}
 Cull Off ZWrite On
 HLSLPROGRAM
 #pragma target 4.0
 #pragma vertex vert
 #pragma fragment frag
 #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
 #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/DeclareDepthTexture.hlsl"
 #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/DeclareOpaqueTexture.hlsl"
 #include "Weather.hlsl"
 TEXTURECUBE(_Reflections);SAMPLER(sampler_Reflections);
 static const float3 hub=float3(727.12,0,709.27);
 struct A{float4 p:POSITION;float3 n:NORMAL;float4 c:COLOR;float2 uv:TEXCOORD0;float4 base:TEXCOORD1;float4 axis:TEXCOORD2;float4 side:TEXCOORD3;};
 struct B{float4 p:SV_POSITION;float3 w:TEXCOORD0;float3 n:TEXCOORD1;float4 c:COLOR;float2 uv:TEXCOORD2;float4 base:TEXCOORD3;float4 axis:TEXCOORD4;float4 side:TEXCOORD5;};
 float hash(float2 x){float3 f=frac(x.xyx*float3(.1031,.1063,.0973));f+=dot(f,f.yzx+33.33);return frac((f.x+f.y)*f.z);}
 float noise(float2 p){float2 a=floor(p),u=frac(p);u=u*u*(3.-2.*u);return lerp(lerp(hash(a),hash(a+float2(1,0)),u.x),lerp(hash(a+float2(0,1)),hash(a+1.),u.x),u.y);}
 B vert(A i){
    B o;float3 w=TransformObjectToWorld(i.p.xyz);

    o.base=i.base;o.axis=i.axis;o.side=i.side;o.w=w-hub;o.n=TransformObjectToWorldNormal(i.n);o.p=TransformWorldToHClip(w);o.c=i.c;o.uv=i.uv;return o;
 }
 half4 frag(B i):SV_Target{
   float3 p=i.w,eye=_WorldSpaceCameraPos-hub;
   float d=distance(p,eye),t=_Time.y;
   float3 ray=(p-eye)/max(.0001,d);

   float3 n=normalize(i.n);
   if(dot(ray,n)>0.)n=-n;
   float h=i.axis.w;
   float rw=max(.03,i.base.w);
   float3 offset=p-i.base.xyz;
   float3 up=i.axis.xyz;
   float3 right=i.side.xyz;
   float3 forward=cross(right,up);
   float v=saturate(dot(offset,up)/h);
   float3 rayIn=refract(ray,n,.651);
   // Clip the transmitted ray to the six side planes and the tapered cap.
   float path=h*1.53;
   float3 rear=-n;
   float taper=(1.-i.side.w)*rw/h;
   float crown=i.side.w*rw/(.23*h);
   float2 local=float2(dot(offset,right),dot(offset,forward))/rw;
   float edge=1.;
   [unroll] for(int j=0;j<6;j++){
      float phi=(j+.5)*1.04719755;
      float2 X=float2(cos(phi),sin(phi));
      float3 plane=right*X.x+forward*X.y;
      float3 nn=plane+up*taper*.866025;
      float3 capN=plane+up*crown*.866025;
      float denom=dot(rayIn,nn);
      float travel=(.866025*rw-dot(offset,nn))/max(.0001,denom);
      if(denom>.001 && travel>rw*.02 && travel<path){path=travel;rear=normalize(nn);}
      denom=dot(rayIn,capN);
      travel=(.866025*crown*h-dot(offset,capN))/max(.0001,denom);
      if(denom>.001 && travel>rw*.02 && travel<path){path=travel;rear=normalize(capN);}
      edge=min(edge,length(local-float2(cos(phi-.523599),sin(phi-.523599))*min(1.-v*(1.-i.side.w),max(.0,1.-v)*i.side.w/.23)));
   }
   float baseHit=-dot(offset,up)/min(-.001,dot(rayIn,up));
   if(dot(rayIn,up)<-.001&&baseHit>0.&&baseHit<path){path=baseHit;rear=-up;}
   float3 hit=offset+path*rayIn;
   float3 inner=reflect(rayIn,rear);
   float3 key=normalize(float3(-.47,.83,-.31));
   float3 reflection=SAMPLE_TEXTURECUBE_LOD(_Reflections,sampler_Reflections,reflect(ray,n),1.1).rgb;
   float3 depthColor=SAMPLE_TEXTURECUBE_LOD(_Reflections,sampler_Reflections,inner,1.76).rgb;
   float clarity=hash(floor(i.base.xz*53.));
   float violet=saturate((i.c.r-i.c.g+.064)*3.+.29*smoothstep(22.,48.,p.z));
   violet=saturate(violet+.58*(clarity-.5));
   float3 tint=lerp(float3(.035,.564,.613),float3(.366,.154,.744),violet);
   float3 hue=lerp(tint,normalize(max(.001,i.c.rgb)),.26);
   float3 attenuation=exp(-float3(1.48,1.28,1.21)*(.95-.75*hue)*path/rw);
   float fres=pow(1.-saturate(-dot(ray,n)),3.);
   float3 refl=reflect(ray,n);
   float direct=pow(saturate(dot(refl,key)),67.);
   float glint=pow(saturate(dot(inner,normalize(float3(-.58,.44,.51)))),13.);
   float3 mid=(offset+hit)*.5/rw;
   float2 lattice=float2(dot(mid,right)+.46*dot(mid,forward),dot(mid,up));
   float fracture=abs(sin(lattice.y*2.37-lattice.x+.41*noise(lattice*2.2)));
   float vein=(1.-smoothstep(.003,.038,fracture))*smoothstep(.36,.69,noise(lattice*1.86));
   float layer=noise(lattice*float2(1.9,.71));
   float planes=saturate(.44+.56*dot(n,key));
   float transmission=saturate(.48+.51*dot(rear,key));
   float3 col=hue*(.059+.18*planes+.25*transmission+.137*layer+.24*vein);
   col+=attenuation*(.026+.87*depthColor+.76*glint+.13*transmission);
   col+=hue*(.146+.17*transmission)*smoothstep(.32,.86,v);
   float crownLight=smoothstep(.73,.96,v)*(.34+.61*clarity);
   float polish=1.-smoothstep(.004,.037+min(.043,d*.001),edge);
   col+=float3(.58,.79,1.)*(polish*.31+direct*1.4+crownLight*(.12+.31*planes)+.1*glint);
   float facetLight=saturate(dot(inner,normalize(float3(-.36,.86,-.36))));
   col+=hue*(.08+.44*facetLight)*smoothstep(.41,.77,layer+.21*transmission);
   col+=fres*(.61*reflection+.2*hue);
   col*=smoothstep(-.11,.43,v)*(.87+.29*planes);
   // Sample the opaque cave at the exit ray. Reject geometry in front of the gem.
   float2 uvScreen=GetNormalizedScreenSpaceUV(i.p);
   float2 bend=mul((float3x3)UNITY_MATRIX_V,rayIn-ray).xy;
   float2 through=uvScreen+bend*min(.115,.59*path/max(.3,d));
   float2 clampBorder=smoothstep(.0,.037,min(uvScreen,1.-uvScreen));
   through=saturate(lerp(uvScreen,through,clampBorder.x*clampBorder.y));
   float z=LinearEyeDepth(SampleSceneDepth(through),_ZBufferParams);
   float front=-TransformWorldToView(p+hub).z;
   float3 scene=SampleSceneColor(lerp(uvScreen,through,step(front,z)));
   float glass=(.135+.51*clarity)*(1.-fres)*(.42+.58*smoothstep(.05,.33,v))*(1.-.63*polish);
   float3 body=scene*(.71+.44*hue)+.15*hue*layer;
   col*=.87+.13*clarity;
   col+=hue*(.26*vein+.23*polish);
   col=lerp(caveAir(col,p,d),body,glass);
   return half4(col,1);
 }
 ENDHLSL
}
UsePass "Universal Render Pipeline/Lit/DepthOnly"
UsePass "Universal Render Pipeline/Lit/DepthNormals"
UsePass "Universal Render Pipeline/Lit/ShadowCaster"
}}
