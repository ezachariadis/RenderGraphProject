Shader "Hidden/AlbertGhostMemoryComposite"
{
    Properties
    {
        _MainTex ("Texture", any) = "white" {}
        _EdgeTex ("Edge Texture", 2D) = "white" {}
    }
    SubShader
    {
        Cull Off ZWrite Off ZTest Always

        Pass
        {
            CGPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            
            #include "UnityCG.cginc"

            struct appdata
            {
                float4 vertex : POSITION;
                float2 uv : TEXCOORD0;
                UNITY_VERTEX_INPUT_INSTANCE_ID
            };

            struct v2f
            {
                float4 vertex : SV_POSITION;
                float2 uv0 : TEXCOORD0;
                float2 uv1 : TEXCOORD1;
                UNITY_VERTEX_INPUT_INSTANCE_ID 
                UNITY_VERTEX_OUTPUT_STEREO
            };

            float2 _MainTex_TexelSize;

            UNITY_DECLARE_SCREENSPACE_TEXTURE(_MainTex);
            UNITY_DECLARE_SCREENSPACE_TEXTURE(_AlbertGhostMemoryMaskTex);
            UNITY_DECLARE_SCREENSPACE_TEXTURE(_AlbertGhostMemoryTex);
            UNITY_DECLARE_SCREENSPACE_TEXTURE(_AlbertGhostMemoryBlurredTex);
            UNITY_DECLARE_SCREENSPACE_TEXTURE(_TempTexGhost);
            UNITY_DECLARE_SCREENSPACE_TEXTURE(_EdgeTex);

            uniform float EdgeValue;
            
            uniform float OffsetRedX;
            uniform float OffsetGreenX;
            uniform float OffsetBlueX;
            uniform float OffsetRedY;
            uniform float OffsetGreenY;
            uniform float OffsetBlueY;

            uniform float Brightness;
            uniform float Contrast;

            uniform float GlobalAlpha;

            half4 _MainTex_ST;
            half4 _EdgeTex_ST;

            v2f vert (appdata v)
            {
                v2f o;
                UNITY_SETUP_INSTANCE_ID(v);
                UNITY_INITIALIZE_OUTPUT(v2f, o);
                UNITY_INITIALIZE_VERTEX_OUTPUT_STEREO(o);
                
                o.vertex = UnityObjectToClipPos(v.vertex);
                o.uv0 = TRANSFORM_TEX(v.uv, _MainTex);
                o.uv1 = TRANSFORM_TEX(v.uv, _MainTex);

                #if UNITY_UV_STARTS_AT_TOP
                if (_MainTex_TexelSize.y < 0)
                    o.uv1.y = 1 - o.uv1.y;
                #endif

                return o;
            }
            
            fixed4 frag (v2f i) : SV_Target
            {
                UNITY_SETUP_STEREO_EYE_INDEX_POST_VERTEX(i);
                
                fixed4 colour = UNITY_SAMPLE_SCREENSPACE_TEXTURE(_MainTex, UnityStereoScreenSpaceUVAdjust(i.uv0, _MainTex_ST));
                fixed4 mask = UNITY_SAMPLE_SCREENSPACE_TEXTURE(_AlbertGhostMemoryBlurredTex, UnityStereoScreenSpaceUVAdjust(i.uv1, _MainTex_ST));

                // Step 0: Chromatic aberration
                float3 finalColour;
                float4 blue = UNITY_SAMPLE_SCREENSPACE_TEXTURE(_AlbertGhostMemoryTex, UnityStereoScreenSpaceUVAdjust(i.uv0 + float2(OffsetBlueX, OffsetBlueY), _MainTex_ST));
                float4 red = UNITY_SAMPLE_SCREENSPACE_TEXTURE(_AlbertGhostMemoryTex, UnityStereoScreenSpaceUVAdjust(i.uv0 + float2(OffsetRedX, OffsetRedY), _MainTex_ST));
                float4 green = UNITY_SAMPLE_SCREENSPACE_TEXTURE(_AlbertGhostMemoryTex, UnityStereoScreenSpaceUVAdjust(i.uv0 + float2(OffsetGreenX, OffsetGreenY), _MainTex_ST));
                finalColour.b = blue.b;
                finalColour.r = red.r;
                finalColour.g = green.g;

                // Step 3.5: Adjust brightness and contrast
                finalColour.xyz = finalColour.xyz * Brightness;
                finalColour.xyz = (finalColour.xyz - 0.5f) * Contrast + 0.5f;

                // Edge
                if (mask.a > 0.0 && mask.a < 1.0)
                {
                    finalColour.xyz = finalColour.xyz * (1.0 - EdgeValue) + EdgeValue * (finalColour.xyz * mask.a + (1.0 - mask.a) * UNITY_SAMPLE_SCREENSPACE_TEXTURE(_EdgeTex, UnityStereoScreenSpaceUVAdjust(float2(mask.a, mask.a), _EdgeTex_ST)));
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
            ENDCG
        }
    }
}
