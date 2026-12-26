Shader "DigTPS/HighPass/ValleyMist"
{
    Properties
    {
        _Mist("Low mist", Range(0,.045)) = .014
        _Beam("Sun shafts", Range(0,.05)) = .015
        _Air("Air",Color)=(.67,.77,.86,1)
        _Noise("Drift",2D)="white"{}
        _Origin("Trail origin",Vector)=(669.47,0,649.89,0)
        _Along("Trail direction",Vector)=(.857,0,.515,0)
    }
    SubShader
    {
        Tags { "RenderPipeline"="UniversalPipeline" }
        Cull Off ZWrite Off ZTest Always
        HLSLINCLUDE
        #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
        #include "Packages/com.unity.render-pipelines.core/Runtime/Utilities/Blit.hlsl"
        #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/DeclareDepthTexture.hlsl"
        ENDHLSL
        Pass
        {
            Name "Integrate"
            HLSLPROGRAM
            #pragma target 4.5
            #pragma vertex Vert
            #pragma fragment Integrate
            #pragma multi_compile _ _MAIN_LIGHT_SHADOWS _MAIN_LIGHT_SHADOWS_CASCADE
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"
            TEXTURE2D(_Noise); SAMPLER(sampler_Noise);
            float _Mist, _Beam;
            float4 _Origin, _Along;
            float SunAt(float3 p)
            {
                #if defined(MAIN_LIGHT_CALCULATE_SHADOWS)
                float3 uv=TransformWorldToShadowCoord(p).xyz;
                return SAMPLE_TEXTURE2D_SHADOW(_MainLightShadowmapTexture,sampler_LinearClampCompare,uv);
                #else
                return 0;
                #endif
            }
            float4 Integrate(Varyings input):SV_Target
            {
                UNITY_SETUP_STEREO_EYE_INDEX_POST_VERTEX(input);
                float2 uv=input.texcoord;
                float raw=SampleSceneDepth(uv);
                float eye=LinearEyeDepth(raw,_ZBufferParams);
                #if !UNITY_REVERSED_Z
                raw=lerp(UNITY_NEAR_CLIP_VALUE,1.,raw);
                #endif
                float3 ray=ComputeWorldSpacePosition(uv,raw,UNITY_MATRIX_I_VP)-_WorldSpaceCameraPos;
                float distanceToWall=length(ray);
                float3 dir=ray/max(.001,distanceToWall);
                float horizon=min(distanceToWall,72.);
                if(horizon<4.2) return float4(0,0,0,eye);
                float facing=saturate(dot(dir,_MainLightPosition.xyz));
                float scatter=.36+1.35*facing*facing;
                float jitter=frac(52.982*frac(dot(input.positionCS.xy,float2(.06711,.005838))));
                const int count=36;
                float stepLength=(horizon-3.9)/count;
                float3 accumulated=0;
                [loop]for(int j=0;j<count;j++)
                {
                    float t=3.9+(j+jitter)*stepLength;
                    float3 p=_WorldSpaceCameraPos+dir*t;
                    float2 offset=p.xz-_Origin.xz;
                    float along=dot(offset,_Along.xz);
                    float side=dot(offset,float2(_Along.z,-_Along.x));
                    float height=p.y-_Origin.y;
                    float outdoors=smoothstep(-5.,6.,along)*(1.-smoothstep(56.,72.,t));
                    float2 st=(p.xz+float2(.096,.042)*_Time.y)/58.;
                    float drift=SAMPLE_TEXTURE2D_LOD(_Noise,sampler_Noise,st,0).r;
                    float low=saturate((3.95+1.18*smoothstep(21.,49.,along)-height)*.39+1.6*(drift-.5));
                    float pool=outdoors*low*low*smoothstep(6.,37.,along)*(.19+1.1*drift);
                    float grove=exp2(-.0062*(side-8.)*(side-8.)-.0014*(along-20.)*(along-20.));
                    float haze=outdoors*grove*(1.-smoothstep(3.,9.,height))*(.48+drift);
                    float sun=SunAt(p);
                    float2 gap=p.xz+_MainLightPosition.xz/max(.1,_MainLightPosition.y)*(11.-p.y);
                    float canopy=SAMPLE_TEXTURE2D_LOD(_Noise,sampler_Noise,gap*.1,0).r;
                    haze*=.24+1.45*smoothstep(.41,.64,canopy);
                    accumulated+=float3(pool, haze*sun, pool*sun);
                }
                accumulated*=stepLength;
                return float4(min(.36,accumulated.x*_Mist),accumulated.y*_Beam*scatter,accumulated.z*_Mist, min(eye,3000.));
            }
            ENDHLSL
        }
        Pass
        {
            Name "Resolve"
            Blend One OneMinusSrcAlpha
            ColorMask RGB
            HLSLPROGRAM
            #pragma target 4.5
            #pragma vertex Vert
            #pragma fragment Resolve
            half4 _Air;
            half4 Resolve(Varyings input):SV_Target
            {
                UNITY_SETUP_STEREO_EYE_INDEX_POST_VERTEX(input);
                float2 uv=input.texcoord;
                float eye=LinearEyeDepth(SampleSceneDepth(uv),_ZBufferParams);
                if(eye<3.65) return 0;
                float2 size=ceil(_ScaledScreenParams.xy*.5);
                float2 coord=uv*size-.5;
                float2 corner=floor(coord+.5),f=coord-corner;
                float3 sum=0;float weights=0;
                [unroll]for(int i=0;i<9;i++)
                {
                    float2 d=float2(i%3,i/3)-1.;
                    float2 xy=(corner+d+.5)/size;
                    float4 s=SAMPLE_TEXTURE2D_X_LOD(_BlitTexture,sampler_PointClamp,xy,0);
                    float2 part=exp2(-1.85*(f-d)*(f-d));
                    float diff=(s.w-eye)/max(1.,eye*.125);
                    float w=part.x*part.y/(1.+diff*diff*8.);
                    sum+=w*s.xyz;weights+=w;
                }
                float3 air=sum/max(weights,.0001);
                half3 color=_Air.rgb*air.x+half3(.92,.726,.424)*air.y+half3(.12,.075,.021)*air.z;
                return half4(color,air.x)*smoothstep(3.7,6.,eye);
            }
            ENDHLSL
        }
    }
}
