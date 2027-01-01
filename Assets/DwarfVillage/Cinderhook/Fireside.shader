Shader "DwarfVillage/Cinderhook/Fireside"
{
 Properties { _BaseMap("White",2D)="white"{} _BaseColor("Tint",Color)=(1,1,1,1) _Cull("Faces",Float)=2 _Cutoff("Clip",Float)=0 }
 SubShader {
   Tags {"RenderType"="Opaque" "RenderPipeline"="UniversalPipeline"}
   Pass {
     Tags {"LightMode"="UniversalForwardOnly"}
     HLSLPROGRAM
     #pragma vertex vert
     #pragma fragment frag
     #pragma multi_compile _ _MAIN_LIGHT_SHADOWS _MAIN_LIGHT_SHADOWS_CASCADE _MAIN_LIGHT_SHADOWS_SCREEN
     #pragma multi_compile_fragment _ _SHADOWS_SOFT _SHADOWS_SOFT_LOW _SHADOWS_SOFT_MEDIUM _SHADOWS_SOFT_HIGH
     #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
     #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"
     struct A {float4 vertex:POSITION;float3 normal:NORMAL;half4 color:COLOR;};
     struct B {float4 pos:SV_POSITION;float3 w:TEXCOORD0;half3 n:TEXCOORD1;half4 c:COLOR;};
     B vert(A a) {
        B b;
        b.w=TransformObjectToWorld(a.vertex.xyz);
        b.pos=TransformWorldToHClip(b.w);
        b.c=a.color; b.n=TransformObjectToWorldNormal(a.normal);
        return b;
     }
     float4 _CinderTime;
     half4 frag(B b):SV_Target {
        Light l=GetMainLight(TransformWorldToShadowCoord(b.w));
        half3 N=normalize(b.n),V=GetWorldSpaceNormalizeViewDir(b.w);
        half3 c=SRGBToLinear(b.c.rgb);
        half sky=saturate(.5+.5*N.y);
        half3 ambient=lerp(half3(.31,.20,.17),half3(.52,.64,.72),sky);
        half direct=saturate(.19+.81*dot(l.direction,N))*l.shadowAttenuation;
        half3 light=ambient+direct*l.color*.86;
        half rim=pow(1-saturate(dot(N,V)),3);
        half3 col=c*(light+rim*.175);
        int tag=int(255.*b.c.a+.5);
        if(tag==2) col+=c*.23;
        if(tag==4) col+=half3(1.,.82,.56)*(.48*pow(saturate(dot(N,normalize(l.direction+V))),25.)+.15*rim);
        if(tag==5) col=c*1.72;
        col*=lerp(1.,float3(.627,.652,.799),_CinderTime.x);
        return half4(lerp(col,lerp(half3(.24,.30,.33),half3(.036,.054,.119),_CinderTime.x),.37*smoothstep(19,51,length(_WorldSpaceCameraPos-b.w))),1);
     }
     ENDHLSL
   }
   UsePass "Universal Render Pipeline/Lit/ShadowCaster"
   UsePass "Universal Render Pipeline/Lit/DepthOnly"
   UsePass "Universal Render Pipeline/Lit/DepthNormals"
 }
}
