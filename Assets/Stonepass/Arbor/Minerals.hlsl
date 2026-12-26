#ifndef ARBOR_SURFACES
#define ARBOR_SURFACES
TEXTURE2D(_Banks); SAMPLER(sampler_Banks);
// Blend three world projections continuously even on sheer and overhanging faces.
float grainPlanes(float3 p,float3 weight){
 return dot(weight,float3(silt(p.zy),silt(p.xz),silt(p.xy)));
}
float3 exposure(float3 p,float3 n,float3 rgb){
 float l=dot(rgb,float3(.23,.68,.09));
 float nearRim=1.-smoothstep(28.,68.,length((p.xz-float2(8,-7))*float2(.96,1.11)));
 float fire=1.-smoothstep(5.,15.,length(p.xz-float2(-12,-69)));
 float day=saturate((.22+.78*nearRim)*smoothstep(.087,.41,l)+.23*nearRim*saturate(n.y));
 float distanceBack=smoothstep(26.,78.,length(p.xz));
 float blue=(1.-smoothstep(.057,.26,l))*(1.-fire)*distanceBack*lerp(.44,1.,smoothstep(1.,7.,p.y));
 float3 dusk=rgb*float3(.923,.913,1.132)+float3(.004,.001,.012);
 float3 shade=lerp(rgb,dusk,blue*.88);
 return lerp(shade,shade*float3(1.172,1.047,.863)+float3(.009,.003,0),day);
}
float3 stainFoot(float3 p,float3 n,float3 col,float ground){
 float3 bank=SAMPLE_TEXTURE2D_LOD(_Banks,sampler_Banks,(p.xz+.0625)/192.+.5,0.).rgb;
 float h=p.y+8.-48.*dot(bank.rg,float2(65280./65535.,255./65535.));
 float fine=silt(p.xz*6.67+p.y*.88);
 float wear=silt(p.xz*1.23+p.y*.61);
 float s=saturate(.74*wear+.26*fine);
 float spread=1.-smoothstep(0.,.18+.37*s,h-.13*(fine-.36));
 float cover=lerp(spread*saturate(.46+bank.b),bank.b,ground)*(1.-smoothstep(90.,95.,max(abs(p.x),abs(p.z))));
 float soil=smoothstep(.09,.83,.78*s+.17*n.y);
 float moss=smoothstep(.37,.71,s+.13*n.y+.11*ground);
 float3 soot=col*float3(.67,.54,.427)+float3(.016,.01,.004);
 float3 fern=col*float3(.46,.72,.31)+float3(.026,.039,.007)*(.28+.94*fine);
 col=lerp(col,lerp(soot,fern,moss),cover*(.37+.44*soil));
 col*=1.-.27*cover*cover;
 return col;
}
float3 rockSkin(float3 col,float3 p,float3 n,float d,float falls){
 float3 wt=pow(abs(n),3.5);
 wt/=max(.0001,wt.x+wt.y+wt.z);
 float3 q=float3(p.x-.24*p.z,p.y+.126*p.x-.22*p.z,p.z+.31*p.x);
 float broad=grainPlanes(q*float3(.211,.341,.211),wt);
 float flow=grainPlanes(q.zxy*float3(.413,.413,.713)+.71*broad,wt.zxy);
 float3 drift=q+float3(.31*broad,.74*flow,.31*broad);
 float glaze=grainPlanes(drift*float3(.73,1.72,.73),wt);
 float grain=grainPlanes(drift*2.95+.27*glaze,wt);
 float contour=grainPlanes(drift*float3(.361,.21,.361)+.1*grain,wt);
 float fault=contour+.19*glaze+.032*grain-.603;
 float bed=abs(frac(.295*drift.y+.59*broad+.07*glaze)-.5);
 float aa=min(.049,.61*fwidth(fault));
 float vein=1.-smoothstep(.003,.016+aa,abs(fault));
 float shelf=1.-smoothstep(.004,.024+aa,bed);
 float fade=1.-smoothstep(46.,118.,d);
 float bevel=(1.-smoothstep(.003,.029+aa,abs(fault-.027)));
 float broken=smoothstep(.34,.63,.62*flow+.24*grain+.29*broad);
 float coarse=clamp(.68*(broad-.5)+.44*(flow-.5),-.34,.34);
 float detail=.32*(glaze-.5)+.217*(grain-.5);
 float3 surface=col*(1.+coarse*.74+fade*(detail+.16*bevel*broken-.48*vein*broken-.184*shelf*glaze));
 float light=saturate(.42+.58*dot(n,normalize(float3(-.44,.69,.29))));
 surface+=float3(.017,.017,.022)*light*smoothstep(.48,.83,grain+.24*glaze)*fade;
 float drip=smoothstep(.47,.81,grainPlanes(q*float3(1.28,.115,1.28)+.39*flow,wt));
 float lichen=smoothstep(.32,.74,.46*n.y+.3*grain+.41*glaze+.24*broad);
 float3 spring=surface*float3(.92,.881,.951)*(.94+.14*light-.32*drip);
 spring=lerp(spring,spring*float3(.83,1.11,.76)+float3(.014,.019,.003)*(.25+grain),lichen*.61);
 spring+=float3(.026,.067,.071)*light*drip*glaze;
 surface=lerp(surface,spring,falls);
 return lerp(col,surface,lerp(.63,.88,falls));
}
#endif
