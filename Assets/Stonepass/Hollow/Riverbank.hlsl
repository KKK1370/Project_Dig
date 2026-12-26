#ifndef HOLLOW_RIM
#define HOLLOW_RIM
float3 poolRim(float3 col,float3 p,float3 n,float3 v){
 float inlet=1.-smoothstep(7.,10.,length((p.xz-float2(11.,-58.))/float2(.92,1.58)));
 float other=smoothstep(37.,51.,-p.x)*smoothstep(-6.,11.,p.z);
 float level=lerp(-2.26,2.287,inlet);
 float2 w=p.xz+float2(.72,-.56)*p.y;
 float body=silt(w*2.4+.17);
 float speck=silt(w*12.1+.33*body);
 float slope=silt(float2(.93*p.x+1.29*p.z,p.y*.27)+.36*body);
 float fall=1.-smoothstep(.87,3.42,length((p.xz-float2(14.03,-56.95))/float2(1.55,.87)));
 float wide=max(1.-smoothstep(1.,4.,length(p.xz-float2(-76.98,15.94))),1.-smoothstep(1.,4.,length(p.xz-float2(-74.01,27.23))));
 float splash=max(fall,wide);
 float h=p.y-level+.118*(body-.54)+.034*(speck-.5);
 float wet=(1.-smoothstep(.046,.41+.41*slope,h))*max(inlet,other);
 wet=max(wet,splash*(.33+.67*slope)*(1.-smoothstep(2.8,6.,h)));
 float spec=pow(saturate(dot(n,normalize(v+normalize(float3(-.46,.96,.32))))),23.);
 float fres=pow(1.-saturate(dot(n,v)),3.);
 float3 damp=col*float3(.42,.58,.64)*(.94+.19*speck);
 damp+=float3(.158,.302,.358)*(.54*spec+.28*fres+.12*body)*(.52+.69*slope);
 float waterEdge=1.-smoothstep(.005,.041,abs(h-.033-.016*sin(3.*_Time.y+.92*p.x)));
 damp+=float3(.072,.122,.118)*waterEdge*(.31+.69*body);
 return lerp(col,damp,saturate(wet));
}
#endif
