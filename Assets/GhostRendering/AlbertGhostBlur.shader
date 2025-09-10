Shader "AlbertGhost/Blur"
{
        SubShader
    {
        Tags { "RenderType"="Opaque" "RenderPipeline" = "UniversalPipeline"}
        LOD 100
        ZWrite Off Cull Off
        Pass
        {
            Name "ColorBlitPass"

            HLSLPROGRAM
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
            #include "Packages/com.unity.render-pipelines.core/Runtime/Utilities/Blit.hlsl"

            #pragma vertex Vert
            #pragma fragment frag

            uniform float _BlurResolution;
            uniform float _BlurRadius;
            uniform float _BlurDirectionX;
            uniform float _BlurDirectionY;

            half4 frag (Varyings input) : SV_Target
            {
                UNITY_SETUP_STEREO_EYE_INDEX_POST_VERTEX(input);

                float2 tc = input.texcoord;
                
                float blur = _BlurRadius/_BlurResolution; 
                
                //the _BlurDirectionection of our blur
                //(1.0, 0.0) -> x-axis blur
                //(0.0, 1.0) -> y-axis blur
                float hstep = _BlurDirectionX;
                float vstep = _BlurDirectionY;
                
                //apply blurring, using a 9-tap filter with predefined gaussian weights
                
                real4 sum = SAMPLE_TEXTURE2D_X(_BlitTexture, sampler_LinearClamp, real2(tc.x - 4.0*blur*hstep, tc.y - 4.0*blur*vstep)) * 0.0162162162;
                sum += SAMPLE_TEXTURE2D_X(_BlitTexture, sampler_LinearClamp, real2(tc.x - 3.0*blur*hstep, tc.y - 3.0*blur*vstep)) * 0.0540540541;
                sum += SAMPLE_TEXTURE2D_X(_BlitTexture, sampler_LinearClamp, real2(tc.x - 2.0*blur*hstep, tc.y - 2.0*blur*vstep)) * 0.1216216216;
                sum += SAMPLE_TEXTURE2D_X(_BlitTexture, sampler_LinearClamp, real2(tc.x - 1.0*blur*hstep, tc.y - 1.0*blur*vstep)) * 0.1945945946;
                
                sum += SAMPLE_TEXTURE2D_X(_BlitTexture, sampler_LinearClamp, real2(tc.x, tc.y)) * 0.2270270270;
                
                sum += SAMPLE_TEXTURE2D_X(_BlitTexture, sampler_LinearClamp, real2(tc.x + 1.0*blur*hstep, tc.y + 1.0*blur*vstep)) * 0.1945945946;
                sum += SAMPLE_TEXTURE2D_X(_BlitTexture, sampler_LinearClamp, real2(tc.x + 2.0*blur*hstep, tc.y + 2.0*blur*vstep)) * 0.1216216216;
                sum += SAMPLE_TEXTURE2D_X(_BlitTexture, sampler_LinearClamp, real2(tc.x + 3.0*blur*hstep, tc.y + 3.0*blur*vstep)) * 0.0540540541;
                sum += SAMPLE_TEXTURE2D_X(_BlitTexture, sampler_LinearClamp, real2(tc.x + 4.0*blur*hstep, tc.y + 4.0*blur*vstep)) * 0.0162162162;

                return sum;
            }
            ENDHLSL
        }
    }
}