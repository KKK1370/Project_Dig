#ifndef TIMBER_SKIN_INCLUDED
#define TIMBER_SKIN_INCLUDED
TEXTURE2D(_AxleOcclusion);
SAMPLER(sampler_AxleOcclusion);
float4 _Ties;
float trackShade(float2 shaft){
 float x=abs(dot(shaft,float2(-.515038,.857167))-5.25);
 float z=dot(shaft,float2(-.857167,-.515038));
 float seg=clamp(round((z-_Ties.x)/max(.1,_Ties.z)),0.,23.);
 float off=abs(z-(_Ties.x+seg*_Ties.z));
 float d=length(max(0.,float2(x-1.00,off-.089)));
 float sleeper=1.-smoothstep(.006,.16,d);
 float rail=(1.-smoothstep(.062,.33,abs(x-.67)))*(1.-smoothstep(.38,.82,off));
 float tub=1.-smoothstep(.44,1.29,length(float2(x,(z-9.16)*.61)));
 return (1.-.69*sleeper)*(1.-.46*rail)*(1.-.51*tub);
}
float3 cutFace(float3 baseCol,float3 q,float3 n,float3 world,float dist){
 float2 courtyard=world.xz-float2(728.12,644.27);
 float x=dot(courtyard,float2(-.515038,.857167));
 float z=dot(courtyard,float2(-.857167,-.515038));
 float mask=(1.-smoothstep(10.4,16.7,abs(x-4.2)))*smoothstep(4.4,10.6,z)*(1.-smoothstep(21.,26.,z))*(1.-smoothstep(8.,14.,world.y));
 float terrace=(1.-smoothstep(5.,13.,abs(x+7.4)))*smoothstep(9.,14.4,z)*(1.-smoothstep(17.7,24.,z))*(1.-smoothstep(9.,15.,world.y));
 mask=max(mask,terrace*.91)*(1.-smoothstep(26.,48.,dist));
 float3 w=pow(abs(n),3.); w/=max(.0001,w.x+w.y+w.z);
 float2 a=q.zy*float2(.34,.35);
 float2 b=q.xz*.344;
 float2 c=q.xy*float2(.34,.35);
 float3 tx=SAMPLE_TEXTURE2D(_Stone,sampler_Soil,a).rgb*w.x+SAMPLE_TEXTURE2D(_Stone,sampler_Soil,b).rgb*w.y+SAMPLE_TEXTURE2D(_Stone,sampler_Soil,c).rgb*w.z;
 float3 tn=UnpackNormal(SAMPLE_TEXTURE2D(_RockN,sampler_Soil,a))*w.x+UnpackNormal(SAMPLE_TEXTURE2D(_RockN,sampler_Soil,b))*w.y+UnpackNormal(SAMPLE_TEXTURE2D(_RockN,sampler_Soil,c))*w.z;
 float rockInk=saturate(dot(tx,float3(.66,1.47,.47)));
 float2 u=float2(.71*x+.82*z,q.y-.13*x+.084*z);
 float body=silt(u*.54+.14);
 float wet=silt(float2(1.34*u.x,u.y*.36)+body*.55);
 float flake=silt(5.4*u+.59*body);
 float2 wavy=u+float2(.38*body+.18*wet+.027*flake,.28*wet+.47*body+.048*flake);
 float scarp=silt(wavy*float2(.63,.33));
 float fold=silt(wavy*float2(.49,1.26)+.52);
 float bed=silt(wavy*float2(.916,3.73)+body);
 float joint=scarp+.21*bed+.081*flake-.677;
 float crackLine=fold+.18*scarp+.043*flake-.548;
 float aa=min(.048,.53*fwidth(crackLine));
 float weather=smoothstep(.32,.65,body+.24*flake);
 float fade=1.-smoothstep(12.,34.,dist);
 float fracture=(1.-smoothstep(.002,.009+aa,abs(crackLine)))*weather;
 float shoulder=(1.-smoothstep(.004,.026+aa,abs(crackLine-.032)))*weather;
 float split=(1.-smoothstep(.003,.023+.49*aa,abs(joint)))*smoothstep(.22,.68,wet+.27*bed);
 float wear=smoothstep(.29,.82,bed+.23*(flake-.57))*.65+.35*wet;
 float facet=floor(5.*(.46*fold+.37*bed+.17*body))*.20;
 float3 light=normalize(float3(-.51,.86,-.28));
 float relief=dot(tn.xy,float2(-.36,.68));
 float waterMark=smoothstep(.53,.79,wet+.12*(bed-.5));
 float foot=1.-smoothstep(2.35,3.61,world.y+.21*body+.24*wet);
 float bevel=.5+.5*dot(n,light);
 float3 col=baseCol*lerp(float3(.75,.758,.79),float3(1.064,.998,.91),wear);
 col+=float3(.021,.017,.011)*smoothstep(.24,.67,facet)*bevel;
 col*=.77+.23*facet+.21*rockInk+.12*bevel;
 col*=1.+fade*(.37*relief+.18*(flake-.46)+.28*(rockInk-.46));
 col*=1.-.42*fracture-.34*split+.26*shoulder;
 col*=1.-.17*waterMark-.29*foot;
 col=lerp(col,col*float3(.64,.826,.743),foot*waterMark);
 float beam=abs(abs(x-5.25)-3.);
 float edgeDist=length(float2(max(0.,beam-.075),max(0.,abs(z-15.26)-.23)));
 float seat=(1.-smoothstep(.06,.59,edgeDist))*(1.-smoothstep(6.73,7.19,world.y));
 float lintel=abs(world.y-6.92)+1.32*max(0.,abs(z-15.24)-.17);
 seat=max(seat,(1.-smoothstep(.23,.68,lintel))*(1.-smoothstep(3.6,4.2,abs(x-5.25))));
 col*=1.-.54*seat;
 return lerp(baseCol,col,mask);
}
#endif
