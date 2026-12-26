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
float windowLight(float3 p){
 float2 uv=skyPlane(p)/float2(19.,14.);
 float r=length(uv)+.038*sin(p.x*1.6+p.z*.37)+.053*sin(p.z*.81+.15*p.x);
 return 1.-smoothstep(.71,1.25,r);
}
float FernLight(float3 w){return windowLight(w-float3(727.12,0,709.27));}
float3 caveAir(float3 col,float3 local,float dist){
 float depth=1.-exp(-.0115*max(0.,dist-12.));
 float3 air=lerp(float3(.006,.083,.165),float3(.009,.029,.081),smoothstep(3.,38.,local.y));
 return lerp(col,air,depth*.90);
}
float route(float3 p){
 return exp(-.0105*p.x*p.x-.0036*(p.z+61.)*(p.z+61.));
}
float3 nearWater(float3 p){
 float pool=exp(-.023*(p.x-9.)*(p.x-9.)-.007*(p.z+58.)*(p.z+58.));
 float ripple=.72+.18*sin(p.x*2.1+p.z*1.2+_Time.y)+.1*sin(p.y*3.4+p.z-.74*_Time.y);
 return float3(.0,.184,.193)*pool*ripple;
}
#endif
