#ifndef FERN_WEATHER_INCLUDED
#define FERN_WEATHER_INCLUDED
// All movement is in metres on the same wind field. Project to a common
// light plane so the moving penumbra continues up cliffs and trees.
float FernPulse(float2 p){
 float t=_Time.y;
 float phase=dot(p,float2(.41,.154))-.987*t+.54*sin(.52*p.y-.22*t)+.27*cos(.28*p.x+.18*t);
 float streak=sin(phase)+.27*sin(phase*2.24+1.54)+.17*sin(.84*p.y-.61*t);
 return smoothstep(.06,1.075,streak)*(.73+.27*sin(.387*t+.053*p.y));
}

// The roof window is centred above (10,-7); its footprint falls on the stone.
float2 skyPlane(float3 p){return p.xz-float2(.35,.69)*p.y+float2(3.4,33.45);}
float2 draught(float2 p){
 float t=_Time.y;
 return float2(.71*sin(.73*t+.164*p.y)+.21*cos(1.17*t+.5*p.x),.34*cos(.68*t+.25*p.x)+.11*sin(.87*t+.27*p.y));
}
float leafSun(float2 q){
 float2 p=q+draught(q);
 float w=sin(2.19*p.x+.63*p.y+1.7*sin(.72*p.y))+.63*cos(2.27*p.y-.92*p.x)+.46*sin(4.1*p.x+.55*p.y);
 return smoothstep(-.77,.72,w);
}
float windowLight(float3 p){
 float2 uv=skyPlane(p)/float2(19.,14.);
 float r=length(uv)+.038*sin(p.x*1.6+p.z*.37)+.053*sin(p.z*.81+.15*p.x);
 float motion=leafSun(uv*float2(19.,14.));
 return (1.-smoothstep(.71,1.25,r+.032*(.5-motion)))*(1.-.23*smoothstep(.43,1.,r)*(1.-motion));
}
float FernLight(float3 w){return windowLight(w-float3(727.12,0,709.27));}
float4 _TraversePulse, _TraverseRippleA, _TraverseRippleB, _TraverseDust;
// Shared colour of light bounced from water, the crystal beds and the entrance.
float4 basins(float3 p){
 float4 d=float4(-p.x+.16*p.z,p.x-.39*p.z,p.z,-p.z);
 return smoothstep(float4(29.,23.,18.,54.),float4(53.,36.,47.,75.),d)
       *float4(smoothstep(-36.,-6.,p.z),1.-smoothstep(-52.,-27.,p.z),1.,1.-smoothstep(-6.,11.,p.x));
}
float3 minerals(float3 p,float3 n){
 float4 k=basins(p);
 float side=saturate(.57+.36*n.y-.13*n.z);
 float3 cold=float3(.009,.011,.037)*(.43+.57*side);
 cold+=float3(.003,.054,.051)*k.x*(.64+.36*n.x);
 cold+=float3(.006,.043,.015)*k.y;
 cold+=float3(.037,.012,.081)*k.z;
 cold+=float3(.067,.025,.006)*k.w;
 return cold*side*(1.-smoothstep(9.,36.,p.y));
}
float3 schist(float3 c,float3 p,float3 n,float a,float b){
 float2 st=float2(p.x*.77+p.z*.52,p.y+.106*p.x-.15*p.z);
 float phase=st.y+.54*sin(st.x*.48+st.y*.11)+.83*a+.26*b;
 float strata=sin(phase*1.79+.44*sin(phase*.84));
 float split=abs(sin(phase*1.795+.415*sin(st.y*.84)));
 float lip=1.-smoothstep(.018,.145,split);
 float upper=smoothstep(.09,.37,split)*(1.-smoothstep(.37,.74,split))*step(0.,strata);
 float cuts=abs(sin(st.x*.58-st.y*.16+.43*sin(.74*st.y)+.76*a));
 float joint=(1.-smoothstep(.008,.072,cuts))*smoothstep(.26,.7,b);
 float z=1.-smoothstep(.4,.93,n.y);
 float frost=smoothstep(.25,.85,n.y+.26*sin(phase*2.1));
 float key=saturate(dot(n,normalize(float3(-.48,.76,-.399))));
 float3 body=c*(.96+.13*strata*z+.13*upper+.12*key);
 body+=float3(.026,.041,.056)*(.18+.81*key)*(.22+.87*frost+.27*upper)*(.64+.56*b);
 body+=minerals(p,n)*(.41+.65*a);
 body*=1.-z*(.39*lip*(.47+.63*a)+.42*joint);
 float humid=basins(p).y;
 body=lerp(body,body*float3(.57,.8,.51)+float3(.015,.046,.008)*(.4+.61*b),humid*frost*smoothstep(.4,.7,a+.21*b));
 return body;
}
float2 pendulum(float3 p,float u){
 float t=_Time.y;
 float phase=.31*p.x+.113*p.z-.44*u;
 float swing=sin(.69*t+phase)+.34*sin(1.19*t+.48*phase+1.6*u);
 return float2(swing,.46*cos(.54*t+phase+.64*u))*u*u;
}
float3 caveAir(float3 col,float3 local,float dist){
 float depth=1.-exp(-.0115*max(0.,dist-12.));
 float3 air=lerp(float3(.006,.083,.165),float3(.009,.029,.081),smoothstep(3.,38.,local.y));
 float3 view=_WorldSpaceCameraPos-float3(727.12,0.,709.27);
 float3 q=lerp(local,view,.19);
 float drift=sin(.34*q.x+.11*q.z+.16*_Time.y+1.35*sin(.27*q.z-.088*_Time.y))+.61*sin(.17*q.x-.29*q.z-.125*_Time.y);
 float h=q.y-.36-.79*drift-.48*sin(q.z*.18+q.x*.139);
 float mist=smoothstep(5.,36.,dist)*exp(-.147*h*h)*(.033+.091*smoothstep(-.47,1.38,drift));
 mist+=smoothstep(9.,36.,dist)*exp(-.13*(q.y+1.88)*(q.y+1.88))*.046;
 float north=smoothstep(16.,49.,local.z);
 float grove=smoothstep(25.,54.,-local.x);
 air+=north*float3(.019,-.021,.016)+grove*float3(.0,.019,-.013);
 float3 haze=lerp(float3(.109,.254,.288),float3(.213,.145,.27),north);
 float4 k=basins(local);
 air+=float3(.029,-.003,.068)*k.z+float3(.009,.033,-.009)*k.x+float3(.029,.013,.0)*k.w;
 haze=lerp(haze,float3(.05,.29,.31),k.x*.65);
 return lerp(lerp(col,air,depth*.797),haze,mist*.71);
}
float3 lanternSpill(float3 p){
 float3 q=p-float3(-4.7,3.63,-74.7);
 float3 w=p-float3(-13.8,4.21,-67.2);
 float k=exp2(-.113*dot(q,q))+.92*exp2(-.108*dot(w,w));
 return float3(.397,.149,.037)*k*(.95+.053*sin(3.1*_Time.y+.81*p.x));
}
float3 northLight(float3 p){
 float3 q=p-float3(-11.,6.,50.);
 float3 h=p-float3(17.,4.,49.);
 return float3(.086,.036,.182)*exp2(-.015*dot(q,q))+float3(.031,.058,.175)*exp2(-.012*dot(h,h));
}
float route(float3 p){
 return exp(-.0105*p.x*p.x-.0036*(p.z+61.)*(p.z+61.));
}
float3 reflectedRipples(float3 p) {
 float2 g=float2(p.x+.64*p.z,p.y-.47*p.z);
 float e=distance(p.xz,float2(11.87,-57.22));
 float side=1.-smoothstep(3.,9.,e);
 float west=(1.-smoothstep(3.,14.,abs(p.x+84.)))*(1.-smoothstep(3.,23.,abs(p.z-21.)));
 float wet=max(side*(1.-smoothstep(2.42,6.95,p.y)),west*(1.-smoothstep(-2.,3.,p.y)));
 float t=_Time.y;
 g+=.13*sin(2.2*g.yx+.88*t)+.14*cos(g*.91-.47*t);
 g*=1.45;
 float field=sin(g.x*4.37+g.y*1.29+t*.77)+.71*sin(g.y*6.7-g.x*1.32-.82*t)+.92*cos(g.y*2.43+.58*t+1.45*g.x);
 return float3(.058,.193,.166)*wet*(.039+(.135+.061*sin(3.4*g.x-t+g.y))*exp(-4.1*field*field)+.071*exp(-4.5*abs(field+.6*sin(g.y*1.7+t))));
}
float3 slits(float3 p){
 float2 g=p.xz-float2(.35,.69)*p.y;
 float2 a=g-float2(-46.,-14.);
 float2 b=g-float2(39.,-27.);
 float2 c=g-float2(-21.,39.);
 float m=.094*exp(-.163*dot(a,a))+.079*exp(-.24*dot(b,b))+.063*exp(-.21*dot(c,c));
 return float3(1.,.765,.438)*m*(.44+.57*leafSun(g));
}
float3 nearWater(float3 p){
 float pool=exp(-.023*(p.x-9.)*(p.x-9.)-.007*(p.z+58.)*(p.z+58.));
 float ripple=.72+.18*sin(p.x*2.1+p.z*1.2+_Time.y)+.1*sin(p.y*3.4+p.z-.74*_Time.y);
 return float3(.0,.184,.193)*pool*ripple;
}
float dripAge(float i){
 float period=2.13+.319*i;
 return frac(_Time.y/period+.236*i)*period;
}
#endif
