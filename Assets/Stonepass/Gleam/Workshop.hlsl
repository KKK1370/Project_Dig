#ifndef THIMBLE_INCLUDED
#define THIMBLE_INCLUDED
// Directional grain from a seamless, mip-filtered sheet of cork and wool.
TEXTURE2D(_Grain); SAMPLER(sampler_Grain);
float4 flecks(float2 p){return SAMPLE_TEXTURE2D(_Grain,sampler_Grain,p);}
float3 cork(float3 p, float3 n, float sc){
 float3 w=pow(abs(n),4.); w/=max(.001,w.x+w.y+w.z);
 return (flecks(p.zy*sc+.34).rgb*w.x+flecks(p.xz*sc).rgb*w.y+flecks(p.xy*sc+.78).rgb*w.z)-.5;
}
float aureoleBand(float x){ return smoothstep(-.15,1.13,x); }
float3 aureoleShade(float3 c,float3 n,float3 v,float3 l,float key,float scale,float amount){
 float wrap=saturate(.48+.48*dot(n,l));
 float rim=pow(saturate(1.-abs(dot(n,v))),3.3);
 float3 tint=lerp(float3(1.045,.937,.996),float3(1.064,1.014,.951),saturate(key));
 float3 lit=c*tint*(.92+.16*wrap);
 lit+=float3(1.,.64,.28)*rim*scale*wrap*(.12+.88*key);
 return lerp(c,lit,amount);
}
float3 carvedStone(float3 c,float3 p,float3 n,float3 v,float d,float daylight){
 float3 a=cork(p,n,.132);
 float3 b=cork(p,n,.039);
 float facing=saturate(dot(n,normalize(float3(-.42,.77,-.46)))*.52+.44);
 float y=dot(c,float3(.28,.59,.13));
 float3 grey=lerp(float3(.775,.720,.861),float3(1.12,.958,.756),facing*.64+.36*daylight);
 float3 clay=grey*(.013+y*1.09);
  // A broken growth line across sheltered shelves. Keep the cut faces visible.
 float2 strata=float2(.8*p.x+.58*p.z,p.y-.23*p.x+.32*p.z);
 float lobe=.5+.25*sin(dot(p.xz,float2(1.05,.71))+.61*sin(strata.y))+.25*sin(strata.y*1.83+.74*sin(.96*strata.x));
 float guard=smoothstep(.18,.86,n.y+.27*b.b+.19*a.g);
 float matEdge=smoothstep(.33,.68,lobe+.42*b.b+.27*a.b+.13*b.g);
 float moss=guard*matEdge*smoothstep(.016,.109,y+.022)*(1.-smoothstep(14.,25.,p.y));
 float3 stone=lerp(c,clay,.77);
 stone*=.82+.315*facing+.234*b.g+.17*b.b;
  float3 velvet=lerp(float3(.38,.68,.39),float3(.87,1.17,.51),saturate(lobe+b.g+.23*n.y));
 stone=lerp(stone,stone*velvet+float3(.019,.031,.002),moss*.94);
 stone*=max(.31,1.+a.r*.28+a.g*.36+a.b*.35);
 float keylight=1.-smoothstep(22.,46.,abs(p.z+52.));
 stone+=float3(.143,.089,.042)*keylight*smoothstep(.42,.86,facing)*(.19+.81*n.y*n.y);
 stone+=float3(.104,.073,.04)*daylight*pow(1.-saturate(abs(dot(v,n))),3.);
 float rear=smoothstep(72.,87.,-p.z)*(1.-smoothstep(18.,34.,abs(p.x)));
 float deep=smoothstep(83.,99.,-p.z);
 float shelter=saturate(.44+.58*dot(n,normalize(float3(.48,.73,.51))));
 float plane=.52+.48*sin(.33*p.x-.87*p.y+.37*p.z+.83*sin(.46*p.x+.28*p.y));
 float3 slate=lerp(float3(.31,.39,.57),float3(.93,.97,1.01),shelter);
 stone=lerp(stone,stone*slate*(.82+.26*plane)+float3(.037,.032,.018)*shelter*shelter*plane,rear);
 stone=lerp(stone,stone*float3(.25,.38,.56)+float3(.005,.013,.036),deep*rear);
 float wetZone=max(1.-smoothstep(.6,3.8,distance(p.xz,float2(12.49,-56.94))),1.-smoothstep(.6,3.7,distance(p.xz,float2(-76.98,15.94))));
 stone=lerp(stone,stone*float3(.37,.6,.74)+float3(.001,.012,.014),wetZone*(1.-smoothstep(3.,7.,p.y+.59*lobe)));
 return stone;
}
#endif
