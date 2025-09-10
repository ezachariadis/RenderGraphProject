Shader "Golems/RenderFeature/AlbertGhostMemoryBlur"
{
    Properties
    {
        _MainTex ("Texture", 2D) = "white" {}
    }
    SubShader
    {
        Cull Off ZWrite Off ZTest Always

        // Horizontal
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
                float2 uv : TEXCOORD0;
                UNITY_VERTEX_INPUT_INSTANCE_ID
                UNITY_VERTEX_OUTPUT_STEREO
            };

            UNITY_DECLARE_SCREENSPACE_TEXTURE(_MainTex);
            half4 _MainTex_ST;

            float2 _GhostBlurSize;
            
            v2f vert (appdata v)
            {
                v2f o;
                UNITY_SETUP_INSTANCE_ID(v);
                UNITY_INITIALIZE_OUTPUT(v2f, o);
                UNITY_INITIALIZE_VERTEX_OUTPUT_STEREO(o);
                
                o.vertex = UnityObjectToClipPos(v.vertex);
                o.uv = TRANSFORM_TEX(v.uv, _MainTex);
                return o;
            }

            fixed4 frag (v2f i) : SV_Target
            {
                UNITY_SETUP_STEREO_EYE_INDEX_POST_VERTEX(i);
                
                float2 uv = UnityStereoScreenSpaceUVAdjust(i.uv,  _MainTex_ST);
                fixed4 s = UNITY_SAMPLE_SCREENSPACE_TEXTURE(_MainTex, uv) * 0.38774;

                uv = UnityStereoScreenSpaceUVAdjust(i.uv + float2(_GhostBlurSize.x * 2, 0), _MainTex_ST);
                s += UNITY_SAMPLE_SCREENSPACE_TEXTURE(_MainTex, uv) * 0.06136;

                uv = UnityStereoScreenSpaceUVAdjust(i.uv + float2(_GhostBlurSize.x, 0),  _MainTex_ST);
                s += UNITY_SAMPLE_SCREENSPACE_TEXTURE(_MainTex, uv) * 0.24477;

                uv = UnityStereoScreenSpaceUVAdjust(i.uv + float2(_GhostBlurSize.x * -1, 0),  _MainTex_ST);
                s += UNITY_SAMPLE_SCREENSPACE_TEXTURE(_MainTex, uv) * 0.24477;

                uv = UnityStereoScreenSpaceUVAdjust(i.uv + float2(_GhostBlurSize.x * -2, 0),  _MainTex_ST);
                s += UNITY_SAMPLE_SCREENSPACE_TEXTURE(_MainTex, uv) * 0.06136;

                return s;
            }
            ENDCG
        }

        // Vertical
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
                float2 uv : TEXCOORD0;
                UNITY_VERTEX_INPUT_INSTANCE_ID 
                UNITY_VERTEX_OUTPUT_STEREO
            };

            UNITY_DECLARE_SCREENSPACE_TEXTURE(_MainTex);
            half4 _MainTex_ST;
         
            float2 _GhostBlurSize;

            v2f vert (appdata v)
            {
                v2f o;
                UNITY_SETUP_INSTANCE_ID(v);
                UNITY_INITIALIZE_OUTPUT(v2f, o);
                UNITY_INITIALIZE_VERTEX_OUTPUT_STEREO(o);
                
                o.vertex = UnityObjectToClipPos(v.vertex);
                o.uv = TRANSFORM_TEX(v.uv, _MainTex);
                return o;
            }
            
            fixed4 frag (v2f i) : SV_Target
            {
                UNITY_SETUP_STEREO_EYE_INDEX_POST_VERTEX(i);
                
                float2 uv = UnityStereoScreenSpaceUVAdjust(i.uv,  _MainTex_ST);
                fixed4 s = UNITY_SAMPLE_SCREENSPACE_TEXTURE(_MainTex, uv) * 0.38774;

                uv = UnityStereoScreenSpaceUVAdjust(i.uv + float2(_GhostBlurSize.y * 2, 0), _MainTex_ST);
                s += UNITY_SAMPLE_SCREENSPACE_TEXTURE(_MainTex, uv) * 0.06136;

                uv = UnityStereoScreenSpaceUVAdjust(i.uv + float2(_GhostBlurSize.y, 0),  _MainTex_ST);
                s += UNITY_SAMPLE_SCREENSPACE_TEXTURE(_MainTex, uv) * 0.24477;

                uv = UnityStereoScreenSpaceUVAdjust(i.uv + float2(_GhostBlurSize.y * -1, 0),  _MainTex_ST);
                s += UNITY_SAMPLE_SCREENSPACE_TEXTURE(_MainTex, uv) * 0.24477;

                uv = UnityStereoScreenSpaceUVAdjust(i.uv + float2(_GhostBlurSize.y * -2, 0),  _MainTex_ST);
                s += UNITY_SAMPLE_SCREENSPACE_TEXTURE(_MainTex, uv) * 0.06136;
                
                return s;
            }
            ENDCG
        }
    }
}
