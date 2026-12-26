Shader "DigTPS/Gleam/Oak and Iron" {
 Properties {
  _Part ("Part",Float)=0
  _BaseMap("Base",2D)="white"{}
  _BaseColor("Tint",Color)=(1,1,1,1)
  _Cutoff("Clip",Float)=0
  _Cull("Cull",Float)=2
 }
 SubShader {
  Tags {"RenderPipeline"="UniversalPipeline" "RenderType"="Opaque"}
  Pass {
   Tags {"LightMode"="UniversalForwardOnly"}
   HLSLPROGRAM
   #pragma target 3.5
   #pragma vertex vert
   #pragma fragment frag
   #pragma multi_compile_fragment _ _SCREEN_SPACE_OCCLUSION
   #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
   #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"
   #include "../Lode/Weather.hlsl"
   #include "../Aureole/Aureole.hlsl"
   struct A {float3 p:POSITION;float3 n:NORMAL;};
   struct B {float4 clip:SV_POSITION;float3 w:TEXCOORD0;float3 normal:TEXCOORD1;float3 op:TEXCOORD2;float3 dim:TEXCOORD3;float3 face:TEXCOORD4;float seed:TEXCOORD5;};
   float _Part;
   float3 yard(float3 p) {
    return float3(dot(p.xz,float2(-.515038,.857167)),p.y,dot(p.xz,float2(-.857167,-.515038)));
   }
   B vert(A a){
    B o;
    o.w=TransformObjectToWorld(a.p);
    o.clip=TransformWorldToHClip(o.w);
    o.normal=TransformObjectToWorldNormal(a.n);
    o.dim=float3(length(unity_ObjectToWorld._m00_m10_m20),length(unity_ObjectToWorld._m01_m11_m21),length(unity_ObjectToWorld._m02_m12_m22));
    o.op=a.p*o.dim;
    o.face=normalize(a.n/max(o.dim,.0001));
    float3 base=TransformObjectToWorld(float3(0,0,0));
    o.seed=siltHash(floor((base.xz+base.y)*16.1));
    return o;
   }
   float coldIron(float3 q,float3 n,float seed){
    float2 st=float2(q.x+.72*q.z,q.y+.37*q.z-.27*q.x);
    float stain=silt(st*2.73+seed);
    float dross=silt(st*12.3+.31*stain);
    return .47*stain+.34*dross+.19*silt(st*51.+.27*dross);
   }
   half4 frag(B i):SV_Target{
    float3 q=yard(i.w-float3(728.12,2.38,644.27));
    float3 n=normalize(yard(i.normal));
    float3 eye=yard(GetWorldSpaceNormalizeViewDir(i.w));
    float dist=distance(i.w,_WorldSpaceCameraPos);
    float ao=GetScreenSpaceAmbientOcclusion(GetNormalizedScreenSpaceUV(i.clip)).indirectAmbientOcclusion;
    float cart=1.-step(.5,_Part);
    float metal=step(3.5,_Part);
    float3 local=i.op, face=normalize(i.face);
    float3 dim=i.dim;
    float3 edge=dim*.5-abs(local);
    float crossEdge=min(max(edge.x,edge.y),min(max(edge.x,edge.z),max(edge.z,edge.y)));
    float eased=1.-smoothstep(.012,.061,crossEdge);
    float3 sunDir=normalize(float3(-.51,.78,-.41));
    float ambient=saturate(.55+.45*n.y);
    float key=saturate(.35+.65*dot(n,sunDir));
    float3 lampPos=float3(q.x<5.25?2.59:7.91,2.83,q.z<17.1?14.18:19.98);
    float3 delta=lampPos-q;
    float ds=dot(delta,delta);
    float lobe=1.-smoothstep(1.8,47.,ds);
    float3 lamp=normalize(delta+.0001);
    float flutter=1.+.043*sin(_Time.y*4.22+step(5.25,q.x)*1.71)+.021*sin(_Time.y*8.15);
    float attenuation=flutter*lobe*4.22/(1.62+ds);
    float light=attenuation*(.34+.66*saturate(dot(n,lamp)));
    float3 warm=float3(1.,.56,.232);
    float3 diffuse=float3(.203,.24,.304)*(.62+.47*ambient)+float3(.432,.343,.246)*(.33+.67*key);
    diffuse+=warm*light*1.46;
    float3 c=0.;

    float seed=i.seed;

    if(metal<.5){
     float2 sectionXY;float across;float axis;float end=0.;float seam=0.;float rim=0.;float scuff=eased;float board=0.;
     if(cart>.5){
       // Each board follows the long axis of its own side of the tub.
       float3 tub=q-float3(5.295,0,9.147);
       axis=abs(n.x)>.58?tub.z:tub.x;
       across=q.y;
       if(abs(n.y)>.76){across=tub.x;axis=tub.z;}
       float plank=(across-.946)/.254;
       board=floor(plank);
       seed=siltHash(float2(board+.42,1.+floor(dot(round(n),float3(9,4,13)))));
       sectionXY=float2(axis,(frac(plank)-.5)*.254);
       across=sectionXY.y;
       float bevel=frac(plank);
       float aa=min(.091,fwidth(plank)*.57);
       seam=1.-smoothstep(.008,.035+aa,min(bevel,1.-bevel));
       rim=(1.-smoothstep(.009,.052+aa,abs(bevel-.056)))*(1.-smoothstep(.04,.43,aa));
       scuff=.77*rim+.56*smoothstep(2.03,2.2,q.y);
     }else{
       bool upright=_Part<1.5;
       axis=upright?local.y:local.x;
       sectionXY=upright?local.xz:local.yz;
       float2 side=upright?face.xz:face.yz;
       across=abs(side.x)>abs(side.y)?sectionXY.y:sectionXY.x;
       end=smoothstep(.78,.96,abs(upright?face.y:face.x));
     }
     float U=axis+seed*7.6;
     float V=across+.84*seed;
     float2 st=float2(U,V);
     float stain=silt(st*float2(1.37,4.34));
     float warp=silt(st*float2(1.14,9.57)+stain*.42);
     float t=U*.677+.04;
     float knotId=siltHash(float2(floor(t),floor(5.*seed)+.51));
     float2 r=float2((frac(t)-.5)*.97,(across-.147*(knotId-.5))*2.14);
     r.y+=.016*(warp-.5);
     float len=length(r);
     float strength=smoothstep(.21,.65,knotId);
     float bend=exp(-82.*dot(r,r))*strength;
     float curve=V+.034*(warp-.5)+.049*(stain-.5)+r.y*bend*.82;
     float fibre=silt(float2(U*2.46,curve*68.));
     float band=silt(float2(U*.88,curve*21.4+.25*warp));
     float hair=silt(float2(U*8.74,curve*194.+.91*fibre));
     float pin=silt(float2(U*6.7,curve*382.+hair));
     float rays=sin(284.*curve+2.9*fibre+.62*warp);
     float grainAA=1.-smoothstep(.002,.019,fwidth(curve));
     float ring=length((sectionXY+float2(seed-.41,.34))*float2(.84,1.));
     float split=(1.-smoothstep(.017,.085,abs(fibre-.22)))*smoothstep(.34,.66,band)*smoothstep(.28,.79,stain);
     float heart=1.-smoothstep(.023,.064,len+.013*(hair-.5));
     float knot=heart*strength+.25*bend*sin(154.*len+hair*3.);
     float dry=(.087*rays+.236*(hair-.5)+.17*(pin-.5)-.37*split)*grainAA;
     float fleck=silt(st*float2(7.45,11.3)+.38*warp);
     float body=.49+.33*band+.25*fibre+.264*stain+.15*fleck+dry-.61*knot;
     float cut=.85+.083*sin(178.*ring+2.88*warp)+.18*hair;
     body=lerp(body,cut,end);
     float3 base=lerp(float3(.227,.083,.027),float3(.466,.222,.084),saturate(.69*seed+.33*stain));
     if(_Part>2.5)base*=float3(.43,.40,.414);
     if(cart>.5)base*=float3(1.01,.94,.86);
     float dust=smoothstep(.37,.79,.68*stain+.32*hair);
     base=lerp(base,float3(.571,.331,.163),saturate(scuff*(.32+.36*dust)+.17*dust));
     float grime=lerp(.54,1.,smoothstep(.0,.68,q.y+.18*warp));
     if(_Part>2.5)grime=.57+.22*max(n.y,0.);
     float join=1.;
     if(cart>.5){
       float2 distanceToStrap=abs(abs(q.xz-float2(5.25,9.16))-float2(.573,.881));
       float contact=abs(n.x)>.58?distanceToStrap.y:distanceToStrap.x;
       join*=.48+.52*smoothstep(.068,.144,contact);
       join*=.5+.50*smoothstep(.032,.169,abs(q.y-2.21));
       join*=.70+.30*smoothstep(.74,1.49,q.y);
     }else if(_Part<1.5){
       float brace=min(abs(q.y-4.1),min(abs(q.y-3.),abs(q.y-.38)));
       join*=.64+.36*smoothstep(.082,.157,brace);
     }
     if(cart>.5)join*=.93+.18*stain;
     float3 tint=base*body*(1.-.76*seam+.27*rim)*join*grime;
     c=tint*diffuse;
     c+=float3(.139,.075,.028)*pow(saturate(dot(n,normalize(eye+sunDir))),17.)*(.15+.34*hair+.51*scuff);
     c+=warm*(.11*attenuation)*pow(saturate(dot(n,normalize(eye+lamp))),11.);
    }else{
      float wheel=step(5.5,_Part)*(1.-step(6.5,_Part));
      float rail=step(4.5,_Part)*(1.-step(5.5,_Part));
      float hoop=step(6.5,_Part);
      float st=coldIron(q,n,seed);
      float rim=pow(1.-saturate(dot(n,eye)),3.5);
      float forge=silt(float2(12.*q.y+2.1*q.x,6.32*q.z+1.53*q.x));
      float buff=silt(float2(q.x*62.+q.y*11.,q.z*3.5+.52*q.y));
      float rust=smoothstep(.45,.761,st+.104*forge);
      float tracks=rail*smoothstep(.45,.97,n.y)*(1.-smoothstep(.019,.067,abs(abs(q.x-5.25)-.67)));
      float polish=saturate(.12+.46*rim+.23*buff+.7*tracks+.32*wheel*abs(n.y)+.14*eased);
      float hub=0.;
      if(wheel>.5){
        float radius=length(q.yz-float2(.57,q.z<9.14?8.59:9.66));
        hub=1.-smoothstep(.072,.086,radius);
        polish+=.16*smoothstep(.245,.296,radius);
      }
      if(hoop>.5)polish+=.23*smoothstep(.24,.81,abs(n.y));
      float3 steel=lerp(float3(.047,.058,.074),float3(.184,.209,.243),saturate(polish));
      steel=lerp(steel,float3(.193,.069,.023),rust*(.81-.68*polish));
      steel=lerp(steel,float3(.383,.189,.064),hub);
      float3 refl=reflect(-eye,n);
      float env=pow(saturate(refl.y*.43-.496*refl.z+.32),3.);
      float warmGlint=pow(saturate(dot(n,normalize(eye+lamp))),23.)*attenuation;
      float sunGlint=pow(saturate(dot(n,normalize(eye+sunDir))),37.);
      c=steel*diffuse*(.84+.213*forge+.39*(st-.5));
      c+=(float3(.14,.183,.219)*env+warm*(.4*warmGlint+.37*sunGlint))*(.33+.78*polish);
      c+=float3(.132,.117,.089)*rim*(.32+.36*buff);
      c+=float3(.009,.008,.007)*saturate(polish);
      if(wheel>.5){
        float rad=length(q.yz-float2(.57,q.z<9.14?8.59:9.66));
        float lip=1.-smoothstep(.003,.013,abs(rad-.251));
        float shine=smoothstep(.24,.285,rad)*max(0.,n.y+.18);
        c*=.396+.46*shine+.11*smoothstep(.21,.25,rad)+.25*hub;
        c+=float3(.082,.094,.105)*lip*(.51+.49*forge)+hub*float3(.083,.045,.018)*(.22+forge);
      }else if(rail>.5){
        c*=.46+.49*tracks;
        c+=float3(.067,.067,.067)*tracks*(.58+.42*forge);
      }else c*=.81;
    }
    float tunnelFade=lerp(1.,.085,smoothstep(15.9,25.1,q.z));
    tunnelFade*=1.-.947*smoothstep(25.1,32.1,q.z);
    float3 wick=q-float3(2.63,2.94,23.36);
    float wickPower=(1.-smoothstep(1.,16.,dot(wick,wick)))/(1.+dot(wick,wick));
    c+=float3(1.12,.471,.137)*wickPower*(.95+.07*sin(3.61*_Time.y));
    c+=float3(.182,.067,.014)*flutter*lobe*(.26+.74*saturate(dot(n,lamp)))*smoothstep(8.,13.,q.z);float3 finalColor=c*lerp(.37,1.,ao)*tunnelFade;
    float3 lampKey=normalize(lerp(sunDir,lamp,saturate(attenuation*.62)));
    finalColor=aureoleShade(finalColor,n,eye,lampKey,saturate(.22+.66*dot(n,lampKey)+.44*attenuation),.074,.72);
    return half4(caveAir(finalColor,i.w-float3(727.12,0,709.27),dist),1);
   }
   ENDHLSL
  }
  UsePass "Universal Render Pipeline/Lit/ShadowCaster"
  UsePass "Universal Render Pipeline/Lit/DepthOnly"
  UsePass "Universal Render Pipeline/Lit/DepthNormals"
 }
}
