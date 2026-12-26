#ifndef RAVEN_BANK_INCLUDED
#define RAVEN_BANK_INCLUDED
TEXTURE2D(_RavenBank);
float4 _RavenLeftSole, _RavenRightSole;

// RG holds the terrain height in metres, B and A store the rock and foliage footprints.
float4 bankData(float2 xz) {
    return SAMPLE_TEXTURE2D_LOD(_RavenBank, sampler_LinearClamp, xz/192.+.5, 0);
}
float bootShadow(float3 world, float3 normal) {
    float3 a=world-_RavenLeftSole.xyz, b=world-_RavenRightSole.xyz;
    float shade=1.;
    if (dot(a,a)<4. && _RavenLeftSole.w>.5) {
        a.y*=1.45; b.y*=1.45;
        float l=dot(a,a), r=dot(b,b);
        float core=max(exp2(-l*27.),exp2(-r*27.));
        float soft=.5*(exp2(-l*4.6)+exp2(-r*4.6));
        shade-=saturate(normal.y*1.45)*(.53*core+.34*soft);
    }
    return shade;
}
float3 bankStone(float3 col,float3 p,float3 n,float3 viewer,float m,float fine) {
    float4 info=bankData(p.xz);
    float foot=p.y-(dot(info.rg,float2(255.,1.))*.25-12.);
    float mossLine=foot+.51*(fine-.5)+.56*(m-.5);
    float green=(1.-smoothstep(.04,1.47,mossLine))*smoothstep(-.52,.52,n.y+.33*(m-.5));
    float l=dot(col,float3(.27,.64,.09));
    float3 moss=(l+.012)*float3(.71,1.08,.43)*(.83+.34*fine);
    col=lerp(col,moss,.78*green*smoothstep(.18,.62,m+.52*fine-.13));
    col*=.64+.36*smoothstep(.01,.62,foot+.13*(fine-.5));
    float west=min(length(float2((p.x+77.+.102*p.y)*.79,p.z-15.94)),length(float2((p.x+74.01+.145*p.y)*.84,p.z-27.23)));
    float spring=length(float2(p.x-.86*p.y-10.34,p.z+56.93));
    float soaked=max((1.-smoothstep(.98,3.04,spring+.53*(m-.48)))*(1.-smoothstep(4.,6.,p.y)),
                     (1.-smoothstep(1.4,4.85,west+1.14*(m-.48)))*(1.-smoothstep(9.,17.,p.y)));
    float glint=pow(1.-saturate(abs(dot(n,viewer))),3.);
    float wet=soaked*smoothstep(.2,.77,.47*fine+.31*m+.31+.14*n.y);
    col*=lerp(float3(1,1,1),float3(.49,.69,.79),wet);
    col+=float3(.094,.164,.17)*wet*(.064+.61*glint+.16*saturate(n.y))*(.48+.86*fine);
    return col*bootShadow(p+float3(727.12,0,709.27),n);
}
#endif
