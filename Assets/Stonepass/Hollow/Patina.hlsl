#ifndef HOLLOW_SURFACE
#define HOLLOW_SURFACE
// Position in the mine frame, in metres with origin at the entrance yard.
float3 mineFrame(float3 p){
 float2 v=p.xz-float2(1,-65);
 return float3(dot(v,float2(-.515038,.857167)),p.y-2.38,dot(v,float2(-.857167,-.515038)));
}
float3 approach(float3 col,float3 p,float3 n,float3 eye,float dist,float green,float damp,float grit,float ridges){
 float2 soil=p.xz;
 float nearMask=(1.-smoothstep(7.,22.,dist))*smoothstep(.51,.91,n.y);
 float2 rot=float2(dot(soil,float2(.833,-.553)),dot(soil,float2(.553,.833)));
 float fine=silt(10.7*rot+.4);
 float chips=silt(rot*float2(39.2,32.8)+.49*fine);
 float drifts=silt(rot*float2(.72,.94)+.146*fine);
 float grains=silt(19.*rot+.54*drifts);
 float tight=smoothstep(.29,.76,drifts+.21*(fine-.5)+.14*(grains-.5));
 float path=(1.-.76*green);
 float low=smoothstep(.16,.86,damp*.86+.31*tight+.082*(grains-.5));
 float micro=(.17*(fine-.5)+.19*(chips-.5)+.19*(grains-.5)+.32*grit+.17*ridges);
 float ridge=smoothstep(.56,.83,grains+.14*(chips-.53))*(1.-smoothstep(.002,.028,fwidth(p.x)+fwidth(p.z)));
 col*=1.+nearMask*(.62+.38*path)*(micro*(1.-.55*low)+.16*ridge);
 col*=lerp(float3(1.036,1.028,1.013),float3(.736,.786,.837),nearMask*path*low);
 float glint=pow(saturate(dot(normalize(float3(.31,.86,.37)+eye),normalize(n+float3(.14*(fine-.5),0,.12*(grains-.5))))),42.);
 col+=float3(.084,.088,.089)*nearMask*low*glint;
 // Wheel contact centres, sampled from the four wheels at rest.
 float2 v=soil-float2(-3.66,-76.34);
 float u=dot(v,float2(.956,-.293));
 float lat=dot(v,float2(.293,.956));
 float tail=max(-u-1.54,0.);
 lat-=.034*tail*tail+.036*(fine-.5)+.09*(drifts-.5);
 float field=(1.-smoothstep(1.46,2.47,u)) * smoothstep(-9.2,-4.01,u+.72*(drifts-.5));
 float delta=abs(lat)-1.484+.024*(chips-.5);
 float cut=1.-smoothstep(.053,.232,abs(delta));
 float berm=1.-smoothstep(.018,.115,abs(delta-.207));
 float edge=1.-smoothstep(.016,.094,abs(delta+.165));
 float swept=1.-smoothstep(1.33,2.45,abs(lat));
 float marks=field*saturate(.89+.41*(drifts-.51)+.21*(chips-.5))*smoothstep(.57,.95,n.y);
 col=lerp(col,col*float3(.86,.78,.67),swept*marks);
 col*=1.+marks*(.31*berm-.12*edge-cut*(.61+.115*grains));
 col+=marks*cut*float3(.007,.01,.014)*(.56+.44*fine);
 return col;
}
float3 cleave(float3 col,float3 p,float3 n,float3 face,float dist){
 float3 q=mineFrame(p);
 float zone=(1.-smoothstep(11.,21.,abs(q.x+5.)))*smoothstep(3.,8.,q.z)*(1.-smoothstep(18.,30.,q.z))*(1.-smoothstep(9.,18.,q.y));
 zone=max(zone,(1.-smoothstep(10.,32.,dist))*.71);
 zone*=1.-smoothstep(31.,54.,dist);
 float2 uv=float2(p.x*.76+p.z*.71, p.y-.176*p.x+.093*p.z);
 float a=silt(.83*uv+.23);
 float b=silt(uv*float2(3.7,2.6)+.56*a);
 float f=silt(uv*13.6+.93*b);
 float h=uv.y+.36*(a-.5)+.09*(b-.5)+.018*(f-.5);
 float ledge=abs(frac(.66*h+.12*uv.x+.086*a)-.5);
 float slab=abs(frac(.421*uv.x-.206*h+.61*a+.04*(b-.5))-.5);
 float cut=min(ledge,slab*.83);
 float activeFace=smoothstep(.36,.71,b*.46+a*.48+.12*f);
 float split=(1.-smoothstep(.003,.02+.78*min(.027,fwidth(cut)),cut))*activeFace;
 float lip=(1.-smoothstep(.004,.029,abs(cut-.032)))*activeFace;
 float3 sun=normalize(float3(-.56,.71,.37));
 float planes=clamp(dot(face-n,sun),-.61,.61);
 float grain=(f-.5)*.127+(b-.5)*.184;
 float3 stone=col*(1.+planes*.46+grain-.44*split+.137*lip);
 float base=(1.-smoothstep(.03,.78,q.y+.17*(b-.5)))*smoothstep(4.,10.,q.z)*(1.-smoothstep(17.,21.,q.z));
 stone*=1.-base*.21;
 return lerp(col,stone,zone);
}
float3 lampFade(float3 col,float3 p,float3 n){
 float3 q=mineFrame(p);float x=abs(q.x-5.25);
 float tunnel=smoothstep(14.86,24.9,q.z)*(1.-smoothstep(2.72,3.8,x))*(1.-smoothstep(7.12,9.1,p.y));
 float3 d=q-float3(3.01,2.69,23.32);
 float ds=dot(d,d);
 float flicker=.97+.042*sin(3.61*_Time.y)+.011*sin(13.65*_Time.y);
 float warmth=(1.-smoothstep(1.,22.,ds))*flicker/(.86+.86*ds);
 col*=1.-tunnel*.943;
 col+=tunnel*(float3(.003,.005,.009)+float3(.73,.298,.053)*warmth);
 return col;
}
#endif
