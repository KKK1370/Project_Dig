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
float FernLight(float3 w){
 float2 q=w.xz-float2(727.12,709.27)-w.y*float2(.7313,.3433);
 q-=float2(.87,.335)*_Time.y;
 float banks=sin(.135*q.x+.057*q.y+.77*sin(.13*q.y))+.56*sin(.221*q.y-.056*q.x+.61*sin(q.x*.247));
 banks+=.147*sin(.42*q.x+.231*q.y)+.083*cos(.62*q.y-.35*q.x);
 return 1.-.298*smoothstep(.21,1.23,banks);
}
#endif
