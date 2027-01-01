#ifndef CINDER_ATMOSPHERE
#define CINDER_ATMOSPHERE
// Keep the air between the camera and the village consistent across open doorways.
float4 _CinderTime;
float4 _CinderAir;
float3 atmosphere(float3 c,float3 p,float3 V,float3 L){
    float d=distance(_WorldSpaceCameraPos,p);
    // When viewing the entire valley from above, keep the ground plan legible.
    d*=1.-.764*smoothstep(56.,83.,_WorldSpaceCameraPos.y);
    float glint=pow(saturate(dot(-V,L)),3.7);
    float layer=saturate(.83-.036*p.y);
    float3 haze=lerp(float3(.118,.236,.277),float3(.41,.425,.301),glint);
    float mist=1.-exp2(-.000215*d*d-.004*d*layer);
    // Lift the value of the distant cliff tier, while keeping the street clear.
    float high=smoothstep(6.5,15.,p.y)*smoothstep(15.,24.,length(p.xz));
    float farBank=high*smoothstep(13.,42.,d);
    mist=lerp(mist,1.,farBank*.157);
    float gray=dot(c,float3(.28,.59,.13));
    c=lerp(c,gray.xxx,.18*farBank);
    haze=lerp(haze,float3(.167,.231,.274),.34*farBank);
    haze=lerp(haze,float3(.52,.212,.135),_CinderTime.y*.64);
    haze=lerp(haze,float3(.033,.054,.118),_CinderTime.x);
    float veil=(1.-exp2(-max(0.,d-6.)*.032))*_CinderAir.z;
    mist=lerp(mist,1.,veil);
    haze=lerp(haze,lerp(float3(.354,.472,.533),float3(.04,.066,.123),_CinderTime.x),saturate(.54*_CinderAir.x+.55*veil));
    return lerp(c,haze,(.85-.145*farBank)*mist*(1.-.29*_CinderTime.y))+float3(.165,.109,.043)*glint*(1.-exp(-.04*d))*(1.-_CinderTime.x);
}
#endif
