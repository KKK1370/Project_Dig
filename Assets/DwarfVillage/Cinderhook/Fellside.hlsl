#ifndef CINDER_FELLSIDE
#define CINDER_FELLSIDE
#include "../../Stonepass/Gleam/Workshop.hlsl"
#include "../../Stonepass/Raven/RavenBank.hlsl"
TEXTURE2D(_Soil);SAMPLER(sampler_Soil);
TEXTURE2D(_SoilN);TEXTURE2D(_Grass);
TEXTURE2D(_Grounding);
TEXTURE3D(_Firelight);

float redHeat(float2 p){
    p*=_Survey.xz;
    float west=smoothstep(18.6,22.27,-p.x);
    float bank=lerp(-12.+2.1*sin(.18*p.x)+.057*p.x,-13.46+.3346*(p.x+21.78),west);
    float channel=abs(p.y-bank)+west*(.796+.47*sin(.71*p.x));
    float creek=abs(p.x-12.-2.3*sin(p.y*.24)-.128*p.y)+max(0.,-10.-p.y);
    return min(channel-.47*sin(.71*p.x),creek+.44-.39*sin(.89*p.y))+20.*smoothstep(27.,32.,abs(p.x));
}
#include "CinderAtmosphere.hlsl"
float3 meltRock(float3 p,float t,bool fall){
    float3 local=TransformWorldToObject(p);
    // Anchor the falls to their own side axis. Follow the bend over the lip as well as the drop.
    float2 course=float2(local.x+.34*local.z,local.y+.73*local.z+t*2.62);
    float2 st=fall?course*float2(1.83,.351):p.xz*float2(.72,.68)+float2(.086,.052)*t;
    float swirl=n2(st*1.42+t*.073)+.28*n2(st*4.9-t*.09);
    float2 q=st+float2(.46,.37)*swirl;
    float flicker=n2(q*2.8-t*.12);
    float v=.72*n2(q)+.23*flicker+.096*n2(q*9.);
    float3 flow=lerp(float3(.48,.029,.003),float3(1.86,.346,.009),smoothstep(.19,.58,v));
    flow+=float3(.83,.93,.21)*smoothstep(.54,.85,v);
    if(!fall){
        float bank=redHeat(p.xz);
        // Dark raft-like patches collect on the cooler edges of the runnels.
        float2 crustUV=p.xz*.83+float2(.034,.029)*t;
        float2 folded=crustUV+.29*n2(crustUV*1.71)+.093*n2(crustUV*4.23);
        float score=n2(folded)+.18*n2(folded*4.37)+.063*n2(folded*11.2);
        float bankEdge=smoothstep(.41,1.81,bank+.22*n2(p.xz*2.91));
        float slab=score+.21*bankEdge-.04*v;
        float seam=abs(n2(folded*2.31)-.51);
        float crack=(1.-smoothstep(.004,.029+fwidth(seam),seam))*smoothstep(.49,.79,score);
        float plate=smoothstep(.59,.673,slab)-.46*crack;
        float3 clink=lerp(float3(.17,.031,.01),float3(.035,.027,.026),smoothstep(.58,.77,slab));
        clink*=.46+.53*flicker+.51*flecks(p.xz*.28).g+.26*n2(folded*13.1);
        float3 copper=flow*float3(.76,.64,.53)+float3(.245,.079,.008)*smoothstep(.48,.61,slab);
        flow=lerp(copper,clink,saturate(plate));
    }else{
        float2 fallUV=float2(st.x+.36*swirl+.12*sin(st.y*1.6+st.x*3.),st.y);
        float streak=n2(fallUV*float2(3.5,1.04))+.19*n2(7.71*fallUV);
        float chill=n2(fallUV*float2(2.1,2.9)+.44*swirl)+.39*n2(fallUV*float2(6.3,5.8));
        flow=lerp(flow,float3(.143,.028,.014),smoothstep(.82,1.14,chill)*.82);
        flow*=.37+.54*smoothstep(.24,.89,streak+.18*v);
        flow+=float3(.85,.443,.074)*smoothstep(.68,1.03,streak);
        float crust=smoothstep(.88,1.63,abs(local.x)+.25*(chill-.56)+.17*(swirl-.51));
        float crustBreak=smoothstep(.58,.96,streak+.18*swirl-.16*chill);
        float3 side=lerp(float3(.081,.019,.011),float3(.82,.117,.019),crustBreak);
        float skin=smoothstep(.79,1.04,chill+.12*streak)*(.52+.37*crust);
        flow=lerp(flow*float3(.83,.744,.61),float3(.091,.021,.009),skin);
        flow=lerp(flow,side*(.56+.43*swirl),crust*(.96-.16*crustBreak));
    }
    return flow;
}
float3 quartz(float3 tint,float3 p,float3 N,float3 V,float3 L,float shadow,float2 uv,float2 faceUV){
    float rim=pow(1.-saturate(abs(dot(N,V))),2.4);
    float edge=pow(saturate(dot(N,normalize(L+V))),57.);
    float2 st=float2(.86*uv.x+.24*p.y,.41*p.y-.28*uv.x);
    float plane=n2(st*.58)+.39*n2(st*1.92)+.06*n2(st*7.);
    float3 inclusion=cork(p,N,.088);
    float ice=smoothstep(.28,1.19,plane+.21*inclusion.b);
    float strata=1.-smoothstep(.007,.039,abs(plane-.70));
    // Dust and darker inclusions follow the facets into the base of each shard.
    float foot=1.-smoothstep(.026,.28,tint.g+tint.b*.43);
    float depth=saturate(.15+.31*dot(N,L)+.29*N.y+.37*ice);
    float3 teal=lerp(float3(.016,.071,.083),float3(.108,.373,.337),depth);
    float spark=pow(saturate(dot(reflect(-V,N),normalize(float3(.18,.97,.5)))),24.);
    float3 lit=(teal+.267*tint)*(.66+.31*shadow+.22*ice);
    float wisps=n2(st*float2(1.4,4.7)+.36*plane)+.21*n2(st*12.6);
    float cloud=smoothstep(.57,1.12,wisps+.16*inclusion.g);
    lit=lerp(lit,lit*float3(.82,.80,.79)+float3(.085,.105,.102),.69*cloud);
    lit+=float3(.136,.412,.392)*(.31*rim+.085*strata+.073*smoothstep(15.,23.,p.y));
    float facet=smoothstep(.21,.72,tint.b+tint.g*.45);
    float growth=smoothstep(.16,.69,tint.g+tint.b*.21);
    lit+=float3(.082,.196,.181)*growth*(.32+.78*facet);
    lit+=float3(.065,.096,.106)*pow(saturate(1.-abs(dot(N,V))),3.)*(.56+.54*ice);
    lit=lerp(lit,float3(.047,.082,.07)*(.95+.32*cloud),foot*.835);
    lit+=float3(.62,.88,.84)*(edge*.89+spark*.22)*shadow*(1.-foot*.88);
    if(faceUV.x>1.5){
        // Position inside one prism face. The two sloping edges meet at the tip.
        float u=faceUV.x-(faceUV.x>3.5?4.:2.), y=faceUV.y;
        float across=min(u,1.-u)-.5*max(0.,y-1.);
        float cut=min(across,abs(y-1.)*1.43);
        float aa=max(fwidth(cut),.0006);
        float bevel=(1.-smoothstep(.001,.012+aa,cut))*(1.-smoothstep(.042,.21,aa));
        if(faceUV.x>3.5)bevel=0.;
        float shine=(.23+.42*saturate(N.y)+.52*saturate(dot(L,N)))*(.39+.67*ice);
        float side=saturate(dot(N,float3(.87,.27,-.33))*.6+.44);
        float2 bandUV=float2(uv.x*.41+p.z*.26,p.y*.48+.16*p.x-.17*p.z);
        float fault=bandUV.y+.46*n2(bandUV*.87)+.12*n2(bandUV*2.81);
        float band=abs(frac(fault*.73)-.5);
        float fleck=n2(bandUV*3.45);
        float streak=(1.-smoothstep(.006,.032+fwidth(fault),band))*smoothstep(.27,.73,fleck);
        float brightSide=smoothstep(.51,.77,u*.46+y*.53+.15*side);
        float internal=smoothstep(.17,.68,abs(u-.58+.23*side)+.16*ice);
        float3 mineral=lerp(float3(.004,.045,.071),float3(.065,.463,.43),
                        saturate(.31*side+.44*y+.32*ice-.18));
        mineral*=.49+.36*side+.44*brightSide+.18*internal+.14*fleck;
        float core=smoothstep(.52,1.,y)*(.33+.67*ice);
        mineral+=core*float3(.027,.099,.104)+float3(.048,.103,.082)*streak;
        float top=smoothstep(.965,1.4,y);
        float prism=abs(u-.58+.16*dot(V,N))+.23*y;
        float splitPlane=smoothstep(.387,.547,prism+.157*ice+.036*fleck+.084*side+.038*inclusion.g);
        float depthPlane=smoothstep(.02,.91,side+.131*fleck);
        mineral*=.776+.239*splitPlane+.287*depthPlane;
        lit=lerp(lit,mineral,.61-.34*top);
        lit+=float3(.156,.372,.346)*bevel*shine*(.34+.66*smoothstep(.19,.94,y));
        lit+=float3(.071,.151,.126)*top*(.36+.83*saturate(dot(L,N)));
    }
    return lit;
}
float3 packedEarth(float3 p,float3 tint,float heat,float occlusion, inout float3 N){
    float2 q=p.xz;
    float2 wind=float2(n2(q*.33),n2(q*.23+31.))-.5;
    float2 drift=q+.71*wind;
    float a=n2(drift*.467)+.18*n2(drift*2.65)+.091*n2(drift*7.);
    float b=n2(drift*.19)+.35*n2(drift*1.35);
    float2 uv=q*.287+wind*.055;
    float3 dirt=SAMPLE_TEXTURE2D(_Soil,sampler_Soil,uv).rgb;
    float3 dull=SAMPLE_TEXTURE2D_BIAS(_Soil,sampler_Soil,uv,3.9).rgb;
    float3 peat=SAMPLE_TEXTURE2D(_Grass,sampler_Soil,uv*.68).rgb;
    float3 sod=SAMPLE_TEXTURE2D_BIAS(_Grass,sampler_Soil,uv*.68,3.9).rgb;
    float3 normal=UnpackNormal(SAMPLE_TEXTURE2D(_SoilN,sampler_Soil,uv));
    N=normalize(N+.139*float3(normal.x,0,normal.y));
    float3 grain=flecks(q*.185).rgb-.5;
    float road=smoothstep(.078,.75,tint.b+.24*(b-.67)+.17*(a-.59));
    float worn=saturate(.68*smoothstep(.097,.38,tint.g+.11*(b-.67)+.063*(a-.59))+.44*road);
    float moss=smoothstep(.609,.87,b+.21*(a-.61)+.12*grain.g+.29*occlusion);
    moss*=smoothstep(2.4,5.9,heat)*(1.-.94*worn);
    float speck=clamp(dot(lerp((dirt-dull)/(dull+.075),(peat-sod)/(sod+.072),moss),float3(.31,.5,.19)),-.46,.48);
    float3 basalt=lerp(float3(.043,.047,.054),float3(.181,.13,.081),smoothstep(.23,.91,a));
    float3 dust=lerp(float3(.192,.128,.076),float3(.476,.313,.156),smoothstep(.21,1.06,a));
    float3 earth=lerp(basalt,dust,worn)*(.69+.45*b+.27*grain.r);
    float mottle=smoothstep(.31,.97,a+.41*grain.g);
    float verge=smoothstep(.2,.58,b+.18*a)-.76*smoothstep(.56,.94,b+.18*a);
    earth*=lerp(float3(.92,.91,.94),float3(1.25,1.21,1.14),mottle*.63+road*.36);
    float fines=smoothstep(.292,.835,a+.19*grain.g-.14*b);
    earth*=1.-.182*road*(1.-fines);
    earth=lerp(earth,float3(.102,.08,.066),saturate(.42*occlusion+.14*verge+.115*road));
    earth=lerp(earth,earth*float3(.72,1.22,.43)+float3(.027,.052,.004),moss);
    return earth*max(.42,1.+.61*speck+.34*grain.g+.21*grain.b);
}
float3 roadStone(float3 tint,float3 p,float3 N){
    float2 q=p.xz;
    float clay=n2(q*.81)+.27*n2(q*5.9)+.145*n2(q*14.);
    float3 flaw=cork(p,N,.231);
    float edge=abs(n2(q*float2(.81,1.19)+.098*clay)-.46);
    float fissure=(1.-smoothstep(.001,.012+fwidth(edge),edge))*smoothstep(.69,.93,clay);
    float3 base=lerp(tint*float3(.91,.929,1.01),float3(.134,.114,.106),smoothstep(.7,1.045,clay)*.59);
    return base*(.7+.37*clay+.31*flaw.r+.29*flaw.g-.42*fissure)*(.68+.32*saturate(N.y));
}
float3 cliffFace(float3 p,float3 tint,float3 N,float3 V,float h,float heat){
    float3 fine=cork(p,N,.189);
    float3 grain=cork(p,N,.059);
    float2 r=float2(.8*p.x+.58*p.z,p.y-.13*p.x+.162*p.z);
    float lobe=n2(r*.29)+.26*n2(r*.78)+.087*n2(r*3.);
    float bed=r.y+.694*lobe+.36*grain.g+.034*fine.g;
    float split=abs(n2(float2(r.x*.154,bed*.43))-.574);
    float fracture=(1.-smoothstep(.003,.017+fwidth(split),split))*smoothstep(.46,.96,lobe);
    float facing=saturate(.27+.77*N.y+.21*grain.g);
    float lum=dot(tint,float3(.28,.59,.13));
    float3 slate=lerp(float3(.047,.071,.083),float3(.19,.19,.153),saturate(.81*lobe+.49*grain.b-.17));
    float3 rock=lerp(slate,tint,.34)*(.57+.59*min(1.,4.6*lum)+.29*facing);
    float shelf=smoothstep(.36,.89,N.y+.17*grain.g+.29*grain.b+.13*fine.g);
    float olive=shelf*smoothstep(.42,.91,lobe+.32*grain.b)*smoothstep(2.1,5.7,heat);
    rock=lerp(rock,rock*float3(.86,1.19,.56)+float3(.027,.032,.003),olive*.81);
    rock*=.78+.29*lobe+.11*smoothstep(.44,.87,n2(r*.39+grain.b));
    rock*=.63+.37*smoothstep(.01,.83,h+.22*fine.g);
    rock*=max(.36,.95+.33*grain.g+.21*grain.b+.25*fine.r+.31*fine.g+.18*fine.b);
    // Low contrast, interrupted bedding follows a shallow slope across the larger faces.
    float area=smoothstep(8.,17.,length(p.xz)+.43*p.y);
    float level=p.y+.14*p.x-.052*p.z+.69*lobe+.13*grain.b+.019*fine.g;
    float warp=n2(float2(.14*r.x,.264*level))-.5;
    float splitBed=abs(frac(level*.316+.16*warp)-.5)*3.16;
    float strength=smoothstep(.32,.84,lobe+.21*grain.b)*area;
    float groove=1.-smoothstep(.004,.037+fwidth(splitBed),splitBed);
    float stratum=n2(float2(r.x*.16,level*1.15))-.5;
    rock*=1.+strength*(.397*stratum-.39*groove);
    rock*=1.-.128*strength*(1.-smoothstep(.04,.31,splitBed));
    float lintel=level*1.43+.235*n2(r*.69);
    float tier=n2(float2(r.x*.138,lintel))-.5;
    float cleft=abs(n2(float2((p.x*.89+p.z*.63)+.087*bed,bed*.134)*.63+.135*lobe)-.48);
    float broken=(1.-smoothstep(.001,.014+fwidth(cleft),cleft))*smoothstep(.54,.84,lobe+grain.g*.45+.19*tier);
    float edge=1.-smoothstep(.0,.061+fwidth(cleft),cleft);
    rock*=1.+area*(.29*tier-.217*broken-.079*edge+.26*smoothstep(.57,.93,warp+.32));
    float plane=smoothstep(.093,.74,abs(N.y));
    float faceCut=smoothstep(.41,.536,n2(float2(.23*r.x+.104*p.z,.53*level))+.16*grain.r);
    float rust=smoothstep(.49,.88,tier+.71*warp+.18*facing);
    rock=lerp(rock,rock*float3(1.34,1.035,.78),.54*rust*area);
    float bench=1.-smoothstep(.013,.16,splitBed);
    rock*=1.+area*(.143*(faceCut-.53)+.147*(plane-.41)-.245*strength*bench);
    return rock*(1.-.41*fracture);
}
// Both ranges reuse the valley rock treatment. Lift the distant shadow
// values separately so the nearer ironstone reads against the skyline.
float3 mountainLight(float3 p,float3 base,float3 N,float3 V,float3 L,int tier){
    bool farRidge=tier==22;
    float3 plane=normalize(cross(ddy(p),ddx(p)));
    plane*=dot(plane,N)<0.?-1.:1.;
    N=normalize(lerp(N,plane,farRidge?.34:.225));
    float dist=distance(_WorldSpaceCameraPos,p);
    float3 bed=cliffFace(p,base,N,V,15.,16.);
    float2 stratum=float2(p.x*.83+p.z*.45,p.y+.29*p.z-.16*p.x);
    float stone=n2(stratum*.061+.4*n2(p.xz*.083))-.5;
    float iron=smoothstep(.28,.64,n2(.025*stratum+stone*.18));
    float3 tint=lerp(float3(.125,.144,.157),float3(.254,.204,.164),iron);
    float3 rock=lerp(.42*tint+.58*base,bed,farRidge?.316:.48);
    float vein=stratum.y*1.13+stratum.x*.31+2.18*stone;
    float band=abs(n2(float2(.063*stratum.x,.174*vein))-.52);
    rock*=1.-.127*(1.-smoothstep(.006,.091+fwidth(band),band));
    float reach=smoothstep(17.,farRidge?84.:47.,p.y+stone*6.);
    float facing=saturate(dot(L,N)*.982+.065);
    float rim=pow(saturate(dot(L,-V)),3.8);
    float3 ambient=lerp(float3(.219,.304,.387),float3(.56,.633,.656),saturate(N.y));
    float3 light=ambient+float3(1.31,1.12,.841)*facing*(.893+.58*reach);
    float3 diffuse=light*rock*(.95+.27*stone+.09*reach);
    float fault=n2(float2(stratum.x*.051+p.y*.068,stratum.y*.12-p.z*.012));
    float amber=smoothstep(.456,.746,fault+.26*stone);
    diffuse*=.94+.13*amber;
    float facet=smoothstep(.422,.732,N.y+.24*stone+.096*amber);
    diffuse+=float3(.104,.086,.059)*reach*facet*(.66+.57*facing);
    float3 air=lerp(float3(.164,.255,.332),float3(.516,.454,.329),rim);
    float depth=farRidge?.457+.204*smoothstep(105.,254.,dist):.079+.27*smoothstep(36.,148.,dist);
    if(tier==27)depth=.197+.191*smoothstep(55.,197.,dist);
    depth+=(farRidge?.228:.129)*(1.-reach);
    float gap=1.-smoothstep(18.,farRidge?83.:54.,p.y);
    if(farRidge)air+=float3(.015,.031,.039)*gap;
    if(tier==27)air*=float3(.93,.93,.95);
    float3 ridgeLight=lerp(diffuse,air,depth)+float3(.061,.051,.031)*rim;
    return ridgeLight*lerp(1.,float3(1.1,.718,.512),_CinderTime.y)*lerp(1.,float3(.126,.178,.337),_CinderTime.x);
}
float3 timber(float3 base,float2 cut) {
    float2 a=cut*float2(.74,9.);
    float knot=smoothstep(.61,.93,n2(cut*float2(1.92,4.86)));
    float curl=n2(a*.83)+.18*n2(a*2.6);
    cut.y+=.036*curl+.049*knot+.027*sin(cut.x*1.41)+.009*n2(a*4.8);
    float grain=n2(cut*float2(1.5,33.))+.39*n2(cut*float2(4.6,92.));
    float wear=smoothstep(.64,1.35,grain+.17*curl);
    float3 dust=flecks(cut*float2(.12,.6)).rgb-.5;
    float rain=n2(cut*float2(1.7,5.8))+.22*n2(cut*float2(3.,17.2));
    float scored=abs(n2(cut*float2(.77,22.)+curl*.29)-.53);
    base*=1.+.21*(rain-.57)-.23*(1.-smoothstep(.0,.024+fwidth(scored),scored))*smoothstep(.43,.87,knot+rain*.41);
    base=lerp(base,base*float3(1.37,1.42,1.27)+float3(.028,.013,.007),wear);
    base*=.73+.39*grain+.19*dust.r+.28*dust.b-.12*knot;
    return base*float3(1.16,1.051,1.01);
}
#endif
