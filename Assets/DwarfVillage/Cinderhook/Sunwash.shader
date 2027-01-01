Shader "DwarfVillage/Cinderhook" {
 Properties{
    _Survey("World to village",Vector)=(1,1,1,1)
    _Grain("Workshop grain",2D)="gray"{}
    _Soil("Soil",2D)="gray"{}
    _Grass("Turf",2D)="gray"{}
    _SoilN("Soil relief",2D)="bump"{}
    _Firelight("Local light",3D)="black"{}
    _Grounding("Grounding",2D)="black"{}
    _BaseMap("White",2D)="white"{} _BaseColor("Tint",Color)=(1,1,1,1) _Cull("Faces",Float)=0 _Cutoff("Clip",Float)=0}
 SubShader{
  Tags{"RenderType"="Opaque" "RenderPipeline"="UniversalPipeline"}
  Pass{
   Tags{"LightMode"="UniversalForwardOnly"}
   Cull Off
   HLSLPROGRAM
   #pragma target 4.5
   #pragma vertex vert
   #pragma fragment frag
   #pragma multi_compile _ _MAIN_LIGHT_SHADOWS _MAIN_LIGHT_SHADOWS_CASCADE _MAIN_LIGHT_SHADOWS_SCREEN
   #pragma multi_compile_fragment _ _SHADOWS_SOFT _SHADOWS_SOFT_LOW _SHADOWS_SOFT_MEDIUM _SHADOWS_SOFT_HIGH
   #pragma multi_compile_fragment _ _SCREEN_SPACE_OCCLUSION
   #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
   #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"
   struct A{float4 pos:POSITION;float3 n:NORMAL;float4 tint:COLOR;float2 plank:TEXCOORD0;};
   struct B{float4 p:SV_POSITION;float3 w:TEXCOORD0;float3 n:TEXCOORD1;half4 tint:COLOR;float2 plank:TEXCOORD2;};
   float4 _CinderEvening;
   B vert(A a){
    B o;o.w=TransformObjectToWorld(a.pos.xyz);
    o.n=TransformObjectToWorldNormal(a.n);
    if(abs(a.tint.a*255.-9.)<.3){
      float flicker=sin(8.61*_Time.y+o.w.x*14.7+o.w.z*22.)+.48*sin(15.*_Time.y+o.w.z*6.);
      o.w.xy+=float2(.05,.13)*saturate(o.w.y-1.66)*flicker;
    }
    if(abs(a.tint.a*255.-13.)<.3){o.w.z+=.047*sin(o.w.x*2.+_Time.y*2.21+o.w.y*2.7+o.w.z);o.w.y+=.018*sin(_Time.y*2.14+o.w.x*1.9+o.w.z);}
    if(abs(a.tint.a*255.-28.)<.3){
      float t=_Time.y;
      float phase=dot(o.w.xz,float2(.47,.29));
      float breeze=.66+.31*sin(.43*t-.25*phase)+.13*cos(.82*t+.37*phase);
      float gust=breeze*(sin(1.43*t-phase)+.36*sin(3.06*t+o.w.y*3.+a.plank.y*4.));
      float freeEdge=saturate(a.plank.x);
      o.w.xyz+=freeEdge*float3(.082*gust,.028*abs(gust),.14*gust);
    }
    o.p=TransformWorldToHClip(o.w);o.plank=a.plank;o.tint=a.tint;return o;
   }
   float h(float2 uv){float3 q=frac(uv.xyx*float3(.1437,.1453,.1379));q+=dot(q,q.zxy+19.278); return frac((q.x+q.y)*q.z);}
   float n2(float2 uv){float2 s=floor(uv),a=frac(uv);a=a*a*(3.-2.*a);
    return lerp(lerp(h(s),h(s+float2(1,0)),a.x),lerp(h(s+float2(0,1)),h(s+1.),a.x),a.y);}
   float4 _Survey;
   #include "Fellside.hlsl"
   half4 frag(B i, bool face:SV_IsFrontFace):SV_Target{
    float3 p=i.w,N=normalize(i.n)*(face?1.:-1.),V=GetWorldSpaceNormalizeViewDir(p);
    int k=int(i.tint.a*255+.5);
    if(k==28)k=12;
    float2 uv=float2(p.x+p.z*.67,p.y-p.z*.73+p.x*.14);
    float3 base=SRGBToLinear(i.tint.rgb);
    float t=_Time.y;
    Light key=GetMainLight(TransformWorldToShadowCoord(p));
    float3 L=key.direction;
    float shadow=key.shadowAttenuation;
    if(k==26||k==27||k==22)return half4(mountainLight(p,base,N,V,L,k),1.);
    if(k==15||k==8)return half4(atmosphere(meltRock(p,t,k==15),p,V,L),1.);
    if(k==17){
       float3 stone=quartz(base,p,N,V,L,shadow,uv,i.plank);
       float beacon=smoothstep(10.,13.,p.y)*(1.-smoothstep(6.,10.,length(p.xz-float2(5.,31.))));
       float pulse=.5+.5*sin(.92*t-p.y*.27);
       stone+=_CinderTime.x*beacon*float3(.033,.558,.85)*(.13+.71*pulse*pulse)*(.78+.29*N.y);
       return half4(atmosphere(stone,p,V,L),1.);
    }
    if(k==20){
       float3 local=TransformWorldToObject(p);
       float2 hearth=local.xy*float2(.68,.65)-float2(0.,.39);
       float soot=smoothstep(.12,1.19,length(hearth));
       float coal=n2(uv*4.3+t*.16)+.23*n2(uv*13.-t*.19);
       float2 brick=local.xy*float2(1.62,3.8);
       brick.x+=.5*floor(brick.y);
       float2 gap=abs(frac(brick)-.5);
       float joint=smoothstep(.411,.507,max(gap.x,gap.y));
       float3 back=lerp(float3(1.59,.314,.028),float3(.048,.014,.007),soot);
       back*=(.43+coal)*(.98-.43*joint);
       back+=float3(.39,.074,.002)*smoothstep(.66,.93,coal)*(1.-soot);
       return half4(atmosphere(back,p,V,L),1.);
    }
    if(k==23){
       float flick=.967+.034*sin(t*2.7+p.x*.74)+.047*sin(t*1.59+p.z*2.84);
       float3 glow=base*float3(1.83,1.52,1.19)*(.85+.204*abs(dot(V,N)))*flick;
       return half4(atmosphere(glow,p,V,L),1);
    }
    if(k==5){
       float room=i.plank.x;
       float glass=saturate(i.plank.y);
       float sun=saturate(dot(L,N))*shadow;
       float light=smoothstep(.23,.86,room*.70+.3*n2(.33*p.xz))*(1.-.38*sun);
       float3 sky=lerp(float3(.063,.092,.119),float3(.204,.328,.399),glass);
       float3 hearth=base*float3(1.65,1.16,.86)*(.67+.46*light);
       float3 glazing=lerp(sky,hearth,.28+.69*light-.146*glass);
       glazing+=float3(.153,.206,.227)*(.27+sun)*glass*glass;
       glazing+=.14*pow(1.-saturate(dot(N,V)),3.);
       float3 centre=TransformObjectToWorld(float3(0,0,0));
       float zone=h(floor(centre.xz*1.58));
       float off=1.-smoothstep(21.14+zone*2.,21.53+zone*2.,_CinderTime.z);
       if(_CinderTime.z<6.25)off=smoothstep(5.09+zone*.59,6.25,_CinderTime.z);
       float lightOn=smoothstep(.4*zone,.31+.4*zone,_CinderTime.x+.31*_CinderTime.y)*max(off,step(zone,.182));
       // The bed clock stays at 21:30. The street settles after arrival,
       // leaving some night workers' lights on and a warm ember in the others.
       float shut=smoothstep(4.+zone*39.,6.8+zone*39.,_CinderEvening.x);
       lightOn*=1.-.924*shut*step(.28,zone);
       float3 lampGlow=float3(1.68,.637,.143)*(.61+.39*room)*(.905+.086*glass);
       glazing=lerp(lerp(glazing,float3(.038,.061,.126)*(.51+glass),_CinderTime.x),lampGlow,lightOn);
       return half4(atmosphere(glazing,p,V,L),1.);
    }
    if(k==9){
       float bright=.88+.15*n2(uv*5.+t*.84)+.057*sin(5.*t+uv.x);
       float3 flame=base*float3(3.12,1.83,.85)*bright;
       flame*=.37+.92*n2(uv*4.1-float2(0.,t*1.98));
       return half4(atmosphere(flame,p,V,L),1.);
    }
    float3 grid=p*_Survey.xyz;
    float4 bed=SAMPLE_TEXTURE2D_LOD(_Grounding,sampler_LinearClamp,grid.xz/float2(144.,88.)+.5,0);
    float height=grid.y-(dot(bed.rg,float2(255.,1.))*.125-4.);
    float hot=redHeat(p.xz);
    float3 st=(grid+float3(72,2,44))/float3(144,19.2,88);
    float outside=smoothstep(.45,.5,max(abs(st.x-.5),max(abs(st.z-.5),abs(st.y-.5))));
    float4 touch=SAMPLE_TEXTURE3D_LOD(_Firelight,sampler_LinearClamp,st+N*float3(.00236,.017,.00385),0)*(1.-outside);
    float3 spill=SAMPLE_TEXTURE3D_LOD(_Firelight,sampler_LinearClamp,st,0).rgb*(1.-outside);
    float3 lightLeak=spill.x*float3(1.,.435,.096)*1.66+spill.y*float3(.036,.32,.325)+spill.z*float3(2.7,.598,.077);
    float ao=GetScreenSpaceAmbientOcclusion(GetNormalizedScreenSpaceUV(i.p)).indirectAmbientOcclusion;
    float groundShadow=1.-.56*bed.b-.41*bed.a;
    float contact=k==2?max(.19,groundShadow):(1.-.57*smoothstep(.04,.67,touch.a));
    if(k==21){
       float clay=n2(.93*grid.xz+.17*n2(6.4*grid.xz));
       float margin=1.-smoothstep(-.007,.026,height+.018*(clay-.61));
       float3 dust=lerp(float3(.15,.104,.071),float3(.346,.233,.138),clay);
       base=lerp(roadStone(base,p,N),dust,.74*margin);
       contact=lerp(contact,max(.19,groundShadow),margin);
    }
    if(k==2)base=packedEarth(grid,base,hot,bed.a,N);
    if(k==3||k==16||k==18){
       float3 plane=normalize(cross(ddy(p),ddx(p)));
       plane*=dot(plane,N)<0.?-1.:1.;
       float escarpment=smoothstep(7.,18.,length(p.xz)+.37*height);
       float bevel=smoothstep(.87,.999,dot(plane,N));
       N=normalize(lerp(N,plane,(.105+.29*escarpment)*smoothstep(.27,4.9,height)*(.61+.39*bevel)));
       base=cliffFace(p,base,N,V,height,hot);
    }
    if(k==1||k==11||k==14){
       base=timber(base,i.plank);
       float2 plank=i.plank;
       float bleach=n2(plank*float2(.81,4.9)+.33*n2(plank*2.73))+.15*n2(uv*.81);
       float sunward=saturate(.37+.43*N.y+.37*dot(N,L));
       float rain=smoothstep(.36,.96,bleach)*sunward;
       float grey=dot(base,float3(.26,.57,.17));
       float wash=smoothstep(.29,.75,n2(p.xz*.37+p.y*.078)+.15*(bleach-.52));
       base=lerp(base,grey*float3(1.06,.977,.91)+float3(.056,.049,.038),saturate(.43*rain+.41*wash*sunward));
       base*=lerp(float3(.8,.755,.74),float3(1.08,1.03,.966),wash);
       float grime=1.-smoothstep(.04,.53,height+.124*(bleach-.56));
       base*=1.-grime*.387;
    }
    if(k==25){
       float lay=i.plank.x*10.7+i.plank.y*3.;
       float visible=1.-smoothstep(.16,.57,fwidth(lay));
       float ridge=sin(6.2831853*lay);
       float ply=1.-smoothstep(-1.,-.58,ridge);
       float grain=n2(i.plank*float2(39.,24.))-.5;
       base*=.86+(.107*ridge-.18*ply+.22*grain)*visible;
    }
    if(k==24){
       float soot=n2(uv*float2(3.7,.74))+.25*n2(uv*11.1);
       float deposit=1.-smoothstep(.24,.82,soot);
       float3 stone=cork(p,N,.235);
       base*=.86+.35*soot+.23*stone.g+.22*stone.r;
       base=lerp(base,float3(.024,.021,.021),deposit*.52);
       base+=float3(.026,.021,.017)*smoothstep(.69,.89,soot);
    }
    if(k==6){
       float scatter=.53*shadow+.16*abs(dot(N,L));
       return half4(atmosphere(base*(float3(.4,.53,.39)+key.color*scatter)*ao,p,V,L),1.);
    }
    float3 grain=cork(p,N,.19);
    float relief=saturate(dot(N,L));
    float patina=n2(uv*1.43+.36*n2(uv*4.5))+.17*grain.g;
    if(k==4){
       float copper=smoothstep(.057,.32,base.r-base.g);
       float3 worn=lerp(float3(.125,.084,.058),float3(.09,.176,.139),copper);
       float scratches=n2(uv*float2(3.8,72.)+.46*patina);
       base=lerp(base,worn,.62*smoothstep(.49,.86,patina)*(.69+.47*scratches));
       base+=float3(.038,.029,.019)*smoothstep(.855,.98,scratches)*patina;
       base*=max(.47,.77+.41*patina+.23*grain.g+.19*grain.r);
    }
    if(k==12||k==13)base*=1.05+.27*grain.g+.17*grain.b;
    if(k==2||k==21||k==1||k==3||k==11){
        float smith=1.-smoothstep(2.45,7.05,length(grid.xz-float2(5.8,-5.85)));
        float market=1.-smoothstep(3.1,9.,length(grid.xz-float2(-12.6,4.6)));
        float home=smoothstep(6.8,12.,grid.y);
        float broken=n2(grid.xz*2.56)+.263*n2(grid.xz*7.7);
        base*=lerp(1.,float3(.638,.582,.562),smith*saturate(1.47-.173*height)*saturate(.36+.69*broken));
        base*=lerp(1.,float3(1.094,1.023,.82),market);
        if(k==11||k==1)base*=lerp(1.,float3(.864,1.055,1.086),home*.78);
        if((k==2||k==21)&&N.y>.52){
            float2 a=float2(grid.x+14.55,grid.z-3.12);
            float bend=a.y-.185*a.x-.32*sin(a.x*.517);
            float rut=abs(abs(bend+.043*broken)-.577);
            float track=smoothstep(0.,1.5,a.x)*(1.-smoothstep(6.,10.34,a.x));
            float2 lay=grid.xz-float2(3.1,-16.1);
            float rut2=abs(abs(lay.y-.2*lay.x-.26*sin(.9*lay.x))-.595);
            float track2=smoothstep(2.,3.78,lay.x)*(1.-smoothstep(6.,8.5,lay.x));
            float cut=max(track*(1.-smoothstep(.024,.155,rut)),track2*(1.-smoothstep(.024,.155,rut2)));
            base*=1.-.42*cut*saturate(broken+.12);
        }
        if((k==1||k==3)&&N.y>.69){
            float3 local=TransformWorldToObject(p);
            float traffic=(1.-smoothstep(.29,1.19,abs(local.x)))*smoothstep(-3.92,-2.12,local.z)*(1.-smoothstep(-.26,1.12,local.z));
            base=lerp(base,base*1.34+float3(.034,.022,.012),traffic*saturate(.3+broken)*.71);
        }
    }
    float open=saturate(N.y*.59+.48);
    float3 sky=lerp(float3(.102,.163,.19),float3(.407,.515,.547),open);
    sky*=lerp(1.,float3(1.06,.718,.667),_CinderTime.y)*lerp(1.,float3(.151,.206,.333),_CinderTime.x);
    float3 indirect=sky*base+float3(.002,.006,.011)*open;
    // Grazing walls and downward faces receive reflected light from the
    // valley floor, even out of direct sunlight. Keep moonlit shadows cool.
    float under=saturate(.28-.79*N.y)*(1.-shadow*saturate(dot(N,L)));
    float3 reflected=lerp(float3(.163,.118,.082),float3(.034,.046,.076),_CinderTime.x);
    indirect+=(base+.031)*reflected*under;
    float3 lit=base*key.color*saturate(dot(N,L)*.94+.068)*1.02*shadow;
    if(k==12||k==13||k==6)lit=key.color*base*(.28+.54*abs(dot(N,L)))*shadow;
    float3 col=indirect+lit;
    float rim=pow(1.-saturate(dot(N,V)),3.);
    if(k==4){
       float3 metal=lerp(float3(.47,.72,.91),float3(1.,.61,.194),smoothstep(.051,.24,base.r-base.g));
       float gleam=pow(saturate(dot(N,normalize(V+L))),32.);
       col+=metal*(.51*gleam*shadow+.055*rim+.046*open*open)*(.46+.91*patina);
       col+=lightLeak*(.18+.37*rim);
    }else if(k==16||k==3||k==1||k==11){
       col=aureoleShade(col,N,V,L,relief*shadow,.84,.82);
    }
    if(k==19)col=base*float3(.47,.36,.37);
    float ember=exp(-1.43*max(0.,hot-.542))*exp(-1.07*max(0.,height+.45));
    lightLeak+=float3(2.48,.473,.039)*ember*(.9-.72*N.y);
    col+=lightLeak*(base+.099)*(1.+_CinderTime.x*.48);
    col*=lerp(.27,1.,ao)*contact*bootShadow(p,N);
    // Stacked contact shadows can crush the grain of dark wood and stone.
    // Only lift the toe of the response, retaining both albedo and occlusion.
    if(k==1||k==11||k==14||k==3||k==16||k==18){
       float deep=1.-smoothstep(0.,.049,dot(col,float3(.213,.715,.072)));
       float3 fill=lerp(float3(.051,.046,.04),float3(.037,.041,.06),_CinderTime.x);
       col+=(.058+min(base,.2))*fill*deep*(.68+.32*ao*contact);
    }
    if(_CinderAir.w>.003&&(k==21||k==2||k==1||k==11)&&N.y>.69){
       float wet=_CinderAir.w*smoothstep(.16,.81,n2(p.xz*.93)+.19*n2(p.xz*4.3));
       wet*=k==21?1.:(k==2?.51:.37);
       float refl=pow(1.-saturate(dot(N,V)),2.);
       float streak=pow(saturate(dot(N,normalize(L+V))),42.)*shadow;
       float3 skyGlow=lerp(float3(.208,.308,.372),float3(.042,.081,.144),_CinderTime.x);
       col=col*(1.-.27*wet)+wet*((.13+.86*refl)*skyGlow+.32*key.color*streak+lightLeak*(.13+.51*refl));
    }
    if(k==2&&_RavenLeftSole.w>.5){
       float3 delta=p-(_RavenLeftSole.xyz+_RavenRightSole.xyz)*.5;
       col*=1.-.49*exp2(-dot(delta.xz,delta.xz)*9.-delta.y*delta.y*5.);
    }
    return half4(atmosphere(col,p,V,L),1);
   }
   ENDHLSL
  }
  UsePass "Universal Render Pipeline/Lit/ShadowCaster"
  UsePass "Universal Render Pipeline/Lit/DepthOnly"
  UsePass "Universal Render Pipeline/Lit/DepthNormals"
 }
}
