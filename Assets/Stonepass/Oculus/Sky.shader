Shader "DigTPS/Oculus/Sky"{
SubShader {Tags {"Queue"="Background" "RenderType"="Background" "PreviewType"="Skybox"}
Cull Off ZWrite Off
Pass {
CGPROGRAM
#pragma target 3.5
#pragma vertex vert
#pragma fragment frag
#include "UnityCG.cginc"
struct v2f{float4 p:SV_POSITION;float3 d:TEXCOORD0;};
v2f vert(float4 pos:POSITION){v2f o;o.p=UnityObjectToClipPos(pos);o.d=pos.xyz;return o;}

float hash(float2 x){
 float3 p=frac(x.xyx*float3(.1031,.103,.0973));
 p+=dot(p,p.yzx+33.33);
 return frac((p.x+p.y)*p.z);
}
float noise(float2 p){
 float2 a=floor(p),u=frac(p);
 u=u*u*(3.-2.*u);
 return lerp(lerp(hash(a),hash(a+float2(1,0)),u.x),lerp(hash(a+float2(0,1)),hash(a+1.),u.x),u.y);
}
float oval(float2 p,float x,float y,float w,float h){
  float2 q=(p-float2(x,y))/float2(w,h);
  return (1.-length(q))*h;
}
float joinPuffs(float a,float b){
 float w=max(.063-abs(a-b),0.);
 return max(a,b)+w*w/.252;
}
// A bank has a flat, gently curved underside and a sunward scalloped rim.
float3 bank(float3 sky, float angle,float pitch,float drift,float count,float base,float height,float shuffle,float opacity,float sun){
 float cell=(angle+drift)*count/6.2831853+shuffle;
 float id=floor(cell);
 id-=floor(id/count)*count;
 float seed=frac(sin(6.2831853*(id+.23)/count*3.+shuffle)*7.8);
 float r=frac(8.17*seed+.063);
 float h=height*(.51+.55*seed)*(.875+.125*cos((id+.68)*12.56637/count));
 float2 p=float2((frac(cell)-.5)*2.,(pitch-base+.089*(r-.5))/h);
 p.x*=1.155+.309*r+.1*sin(6.2831853*(id+.54)/count*2.);
 p.x+=.025*sin(5.*p.y+seed*6.)+.179*(seed-.5);
 if(abs(p.x)>1.01||p.y<-.43||p.y>1.47)return sky;
 float2 uv=p*float2(7.,3.2)+seed*44.;
 float brush=noise(uv)+.49*noise(uv*2.16)+.209*noise(uv*4.16)-.8495;
 p.x+=.047*brush;
 p.y+=.061*brush+.033*noise(uv*float2(3.,1.));
 p.y+=.022*sin(12.*p.x+seed*7.)+.045*p.x;

 float mid=lerp(-.24,.18,seed);
 float body=oval(p,.01,.086,.684,.177);
 body=joinPuffs(body,oval(p,mid,.297,.285,.62+.17*seed));
 body=joinPuffs(body,oval(p,-.357,.204,.197,.296+.213*seed));
 body=joinPuffs(body,oval(p,.287,.266,.213,.49-.208*seed));
 body=joinPuffs(body,oval(p,.499,.134,.125,.174));
 body=joinPuffs(body,oval(p,-.57,.09,.094,.11));
 body=joinPuffs(body,oval(p,mid+.227,.37,.127,.21+.165*r));
 body=joinPuffs(body,oval(p,mid-.149,.451,.12,.247+.108*(1.-r)));
 body=joinPuffs(body,oval(p,-.478,.246,.112,.116+.143*(1.-r)));
 body=joinPuffs(body,oval(p,.581,.09,.129,.097+.061*r));
 body=joinPuffs(body,oval(p,-.691,.046,.124,.049));
 body=min(body,p.y+.072+.019*cos(5.*p.x));
 float fleck=oval(p,.802,.137+.107*r,.044+.064*seed,.046+.041*seed);
 float a=max(body,fleck);
 float shadow=oval(p,.078,-.038,.609,.244);
 shadow=joinPuffs(shadow,oval(p,mid+.088,.067,.178,.36));
 shadow=joinPuffs(shadow,oval(p,.373,.018,.164,.216));
 shadow+=.054*brush;
 float edge=1.-smoothstep(.012,.102,a);
 float rim=edge*smoothstep(.13,.55,p.y);
 float3 milk=lerp(float3(.905,.696,.555),float3(1.238,.966,.717),smoothstep(.058,.89,p.y+.18*brush));
 float3 lilac=lerp(float3(.458,.505,.667),float3(.734,.621,.615),.24+.52*sun);
 float3 col=lerp(milk,lilac,smoothstep(-.079,.045,shadow)*.83);
 // Sunlit lobes overlap broad blue-grey shade on the underside.
 float cap=oval(p,mid-.066,.534,.207,.355);
 float side=oval(p,.238,.31,.153,.197);
 float rear=oval(p,-.358,.31,.152,.248);
 float3 honey=float3(1.251,.979,.747);
 float3 shade=float3(.466,.536,.683);
 float lobe=max(max(cap,side),rear)+.025*brush;
 col=lerp(col,shade,.43*smoothstep(-.143,.022,lobe)*(1.-smoothstep(.08,.19,lobe)));
 float light=smoothstep(.021,.136,lobe);
 col=lerp(col,honey,.46*light);
 float scallop=max(oval(p,mid-.091,.136,.278,.197),oval(p,.306,.059,.19,.151));
 col=lerp(col,float3(.659,.649,.716),.59*smoothstep(-.053,.034,scallop+.023*brush));
 col*=.88+.134*smoothstep(.01,.6,p.y+.052*brush);
 float cup=oval(p,mid+.069,.443,.162,.32);
 col=lerp(col,float3(.742,.636,.612),.205*smoothstep(-.12,.078,cup-.043*brush)*(1.-smoothstep(.28,.69,p.y)));
 col+=.044*brush;
 col+=float3(.35,.255,.137)*(rim+sun*.51);
 return lerp(sky,col,opacity*smoothstep(-.016,.021,a));
}
float4 frag(v2f i):SV_Target{
 float3 d=normalize(i.d);
 float h=saturate(d.y);
 float solar=saturate(dot(d,normalize(float3(.37,.45,1.))));
 float3 sky=lerp(float3(.066,.192,.704),float3(.115,.324,.636),exp(-3.45*h*h));
 sky=lerp(sky,float3(.916,.786,.596),exp(-8.8*h));
 float halo=.071*pow(solar,21.)+.28*pow(solar,78.)+.42*pow(solar,321.);
 sky+=float3(1.,.74,.391)*(halo+1.64*smoothstep(.99892,.99918,solar));
 if(h>.025&&h<.971){
   float pitch=asin(h);
   float angle=atan2(d.x,d.z);
   float t=_Time.y;
   sky=bank(sky,angle,pitch,-.0032*t,12.,.129,.107,.342,.51,solar);
   sky=bank(sky,angle,pitch,-.006*t,7.,.211,.155,.073,.971,solar);
   sky=bank(sky,angle,pitch,.004*t,10.,.365,.068,.539,.57,solar);
   sky=bank(sky,angle,pitch,-.0103*t,5.,.495,.109,.154,.662,solar);
 }
 sky+=.09*float3(1.,.812,.374)*(.65*pow(solar,213.)+2.62*pow(solar,684.)+5.*smoothstep(.99864,.99911,solar));return float4(sky,1.);
}
ENDCG
}}}
