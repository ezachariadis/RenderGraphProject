Shader "Hidden/AlbertGhostMemoryComposite"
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

            TEXTURE2D_X(_AlbertGhostMemoryTex);
            TEXTURE2D_X(_AlbertGhostMemoryBlurredTex);

            float EdgeValue;
            
            float OffsetRedX;
            float OffsetGreenX;
            float OffsetBlueX;
            float OffsetRedY;
            float OffsetGreenY;
            float OffsetBlueY;

            float Brightness;
            float Contrast;

            float GlobalAlpha;


            half4 frag (Varyings input) : SV_Target
            {
                UNITY_SETUP_STEREO_EYE_INDEX_POST_VERTEX(input);
                real4 colour = SAMPLE_TEXTURE2D_X(_BlitTexture, sampler_LinearClamp, input.texcoord);
                real4 mask = SAMPLE_TEXTURE2D_X(_AlbertGhostMemoryBlurredTex, sampler_LinearClamp, input.texcoord);

                // Step 0: Chromatic aberration
                float3 finalColour;
                float4 blue = SAMPLE_TEXTURE2D_X(_AlbertGhostMemoryTex, sampler_LinearClamp, input.texcoord + float2(OffsetBlueX, OffsetBlueY));
                float4 red = SAMPLE_TEXTURE2D_X(_AlbertGhostMemoryTex, sampler_LinearClamp, input.texcoord + float2(OffsetRedX, OffsetRedY));
                float4 green = SAMPLE_TEXTURE2D_X(_AlbertGhostMemoryTex, sampler_LinearClamp, input.texcoord + float2(OffsetGreenX, OffsetGreenY));
                finalColour.b = blue.b;
                finalColour.r = red.r;
                finalColour.g = green.g;

                // Step 3.5: Adjust brightness and contrast
                finalColour.xyz = finalColour.xyz * Brightness;
                finalColour.xyz = (finalColour.xyz - 0.5f) * Contrast + 0.5f;

                // Edge
                if (mask.a > 0.0 && mask.a < 1.0)
                {
                    finalColour.xyz = finalColour.xyz * (1.0 - EdgeValue) + EdgeValue * (finalColour.xyz * mask.a + (1.0 - mask.a));
                }

                // Final Step: Mask
                float finalAlpha = mask.a ;//* GlobalAlpha;

                colour.xyz = finalAlpha * finalColour.xyz + (1.0 - finalAlpha) * colour.xyz;
                //colour.xyz = mask.a * finalColour.xyz + (1.0 - mask.a) * colour.xyz + edgenoise;
                //colour.xyz = mask.x > 0.0 ? finalColour.xyz : colour.xyz;

                // TEST MASK 
                //colour.xyz = mask.a * mask.xyz;

                return colour;
            }
            ENDHLSL
        }
    }
}