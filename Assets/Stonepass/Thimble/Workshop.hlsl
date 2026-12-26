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
 float moss=smoothstep(.5,.76,n.y+.47*b.g+.34*a.g)*smoothstep(.06,.145,y+.03);
 float3 stone=lerp(c,clay,.77);
 stone*=.82+.315*facing+.234*b.g+.17*b.b;
 stone=lerp(stone,stone*float3(.91,1.14,.48)+float3(.041,.048,.002),.74*moss);
 stone*=max(.31,1.+a.r*.28+a.g*.36+a.b*.35);
 float keylight=1.-smoothstep(22.,46.,abs(p.z+52.));
 stone+=float3(.143,.089,.042)*keylight*smoothstep(.42,.86,facing)*(.19+.81*n.y*n.y);
 stone+=float3(.104,.073,.04)*daylight*pow(1.-saturate(abs(dot(v,n))),3.);
 return stone;
}
#endif
