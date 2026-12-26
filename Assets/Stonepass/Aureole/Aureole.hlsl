#ifndef AUREOLE_LIGHT_INCLUDED
#define AUREOLE_LIGHT_INCLUDED
// Broad value groups with a penumbra between each. The incoming light field
// remains continuous so that cast shadows and slow shifts in the sun survive.
float aureoleBand(float x) {
 x=saturate(x);
 float skirt=.24*smoothstep(.045,.26,x);
 float body=.48*smoothstep(.353,.535,x);
 float top=.28*smoothstep(.68,.868,x);
 return lerp(x,skirt+body+top,.76);
}
float3 aureoleShade(float3 base,float3 normalWS,float3 viewWS,float3 sunDir,
                    float key,float rimScale,float amount) {
 float3 n=normalize(normalWS);
 float3 v=normalize(viewWS);
 float nl=dot(n,sunDir);
 float warm=aureoleBand(key);
 float face=aureoleBand(nl*.51+.47);
 float3 cool=float3(.961,.927,1.123);
 float3 amber=float3(1.092,1.038,.926);
 float3 tint=lerp(cool,amber,warm);
 float lum=dot(base,float3(.25,.66,.09));
 float3 shade=base*tint*(.864+.216*face+.052*warm);
 shade+=float3(.017,.012,.036)*(1.-warm)*smoothstep(.001,.095,lum);
 // Use a lit grazing edge instead of an outline. Reduce the rim on recessed surfaces.
 float edge=1.-smoothstep(.02,.405,abs(dot(n,v)));
 float scatter=smoothstep(-.17,.58,nl)*(.33+.67*warm);
 float3 rim=lerp(float3(.125,.15,.27),float3(.92,.614,.25),scatter);
 shade+=rim*edge*rimScale*(.21+.79*scatter)*smoothstep(.006,.096,lum);
 return lerp(base,shade,amount);
}
#endif
