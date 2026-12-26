// Blend worn clay, mineral washes and the dark capillary line along both pools.
float3 earthSkin(float3 col,float3 p,float3 N,float d,float meadow,float wet,float micro,float puddle){
 float2 q=p.xz;
 float bend=silt(.25*q);
 float wash=silt(q*float2(.55,.22)+bend*1.64);
 float grain=silt(q*float2(1.46,1.08)+wash*2.31);
 float fade=smoothstep(.55,.92,N.y)*(1.-smoothstep(29.,61.,d));
 float clay=fade*(1.-smoothstep(.07,.8,meadow))*(1.-.93*puddle);
 float oxide=smoothstep(.24,.79,.57*wash+.24*bend+.19*grain);
 float ash=smoothstep(.19,.74,.71*bend+.29*grain+.25*wet)*(1.-oxide*.51);
 float3 base=col*lerp(float3(.76,.936,1.14),float3(1.06,1.015,.93),oxide);
 base=lerp(base,base.ggg*float3(1.27,1.04,.84),.65*ash);
 base=lerp(base,float3(.124,.081,.047)*(.64+.49*wash+.26*grain),.18*(1.-wet));
 base*=1.+.24*(wash-.5)+.06*(grain-.5)-.36*clamp(micro,-.39,.39);
 col=lerp(col,base,clay);
 float head=1.-smoothstep(.84,1.09,length((q-float2(10.9,-59.))*float2(.113,.073)));
 float shore=max(head,smoothstep(45.,54.,-q.x));
 float h=p.y-lerp(-2.26,2.287,step(.001,head));
 float fringe=(1.-smoothstep(.015,.19+.22*grain+.08*wash,h))*smoothstep(-.59,-.06,h)*shore;
 float3 mud=col*float3(.56,.68,.73)+float3(.005,.012,.011);
 col=lerp(col,mud,fringe);
 col+=float3(.016,.032,.026)*shore*exp(-23.*abs(h-.015))*(.26+.74*grain);
 return col;
}
