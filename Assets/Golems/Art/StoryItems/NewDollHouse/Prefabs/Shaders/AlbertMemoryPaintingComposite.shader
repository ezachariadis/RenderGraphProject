Shader "Hidden/AlbertMemoryPaintingComposite"
{
	Properties
	{
		_MainTex ("Texture", 2D) = "white" {}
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
			};

			struct v2f
			{
				float4 vertex : SV_POSITION;
				float2 uv0 : TEXCOORD0;
				float2 uv1 : TEXCOORD1;
			};

			float2 _MainTex_TexelSize;

			v2f vert (appdata v)
			{
				v2f o;
				o.vertex = UnityObjectToClipPos(v.vertex);
				o.uv0 = v.uv;
				o.uv1 = v.uv;

				#if UNITY_UV_STARTS_AT_TOP
				if (_MainTex_TexelSize.y < 0)
					o.uv1.y = 1 - o.uv1.y;
				#endif

				return o;
			}
			
			sampler2D _MainTex;
			sampler2D _AlbertMemoryMaskTex;
			sampler2D _AlbertMemoryBlurredTex;
			sampler2D _TempTex0;

			uniform float SepiaValue;
			uniform float NoiseValue;
			uniform float ScratchValue;
			uniform float RandomValue;
			uniform float TimeLapse;
			uniform float EdgeValue;

			half4 _MainTex_ST;

			fixed4 frag (v2f i) : SV_Target
			{
				fixed4 colour = tex2D(_MainTex, UnityStereoScreenSpaceUVAdjust(i.uv0, _MainTex_ST));
				fixed4 mask = tex2D(_AlbertMemoryBlurredTex, UnityStereoScreenSpaceUVAdjust(i.uv1, _MainTex_ST));

				// Oil painting effect
				int radius = 7;
				float3 finalColour = float3(0.0, 0.0, 0.0);
				float2 iResolution = float2(_MainTex_TexelSize.x, _MainTex_TexelSize.y); // 1/x?

				float2 src_size = float2(_MainTex_TexelSize.x, _MainTex_TexelSize.y);
				float2 uv = i.uv0.xy / iResolution.xy;
				float n = float((radius + 1) * (radius + 1));
				int k;
				int j;
				float3 m0 = float3(0.0, 0.0, 0.0); float3 m1 = float3(0.0, 0.0, 0.0); float3 m2 = float3(0.0, 0.0, 0.0); float3 m3 = float3(0.0, 0.0, 0.0);
				float3 s0 = float3(0.0, 0.0, 0.0); float3 s1 = float3(0.0, 0.0, 0.0); float3 s2 = float3(0.0, 0.0, 0.0); float3 s3 = float3(0.0, 0.0, 0.0);
				float3 c;

				for (int j = -radius; j <= 0; ++j)
				{
					for (int k = -radius; k <= 0; ++k)
					{
						c = tex2D(_MainTex, UnityStereoScreenSpaceUVAdjust(i.uv0, _MainTex_ST) + float2(k, j) * src_size).rgb;
						m0 += c;
						s0 += c * c;
					}
				}

				for (int j = -radius; j <= 0; ++j)
				{
					for (int k = 0; k <= radius; ++k)
					{
						c = tex2D(_MainTex, UnityStereoScreenSpaceUVAdjust(i.uv0, _MainTex_ST) + float2(k, j) * src_size).rgb;
						m1 += c;
						s1 += c * c;
					}
				}

				for (int j = 0; j <= radius; ++j)
				{
					for (int k = 0; k <= radius; ++k)
					{
						c = tex2D(_MainTex, UnityStereoScreenSpaceUVAdjust(i.uv0, _MainTex_ST) + float2(k, j) * src_size).rgb;
						m2 += c;
						s2 += c * c;
					}
				}

				for (int j = 0; j <= radius; ++j)
				{
					for (int k = -radius; k <= 0; ++k)
					{
						c = tex2D(_MainTex, UnityStereoScreenSpaceUVAdjust(i.uv0, _MainTex_ST) + float2(k, j) * src_size).rgb;
						m3 += c;
						s3 += c * c;
					}
				}


				float min_sigma2 = 1e+2;
				m0 /= n;
				s0 = abs(s0 / n - m0 * m0);

				float sigma2 = s0.r + s0.g + s0.b;
				if (sigma2 < min_sigma2)
				{
					min_sigma2 = sigma2;
					finalColour = m0;
				}

				m1 /= n;
				s1 = abs(s1 / n - m1 * m1);

				sigma2 = s1.r + s1.g + s1.b;
				if (sigma2 < min_sigma2)
				{
					min_sigma2 = sigma2;
					finalColour = m1;
				}

				m2 /= n;
				s2 = abs(s2 / n - m2 * m2);

				sigma2 = s2.r + s2.g + s2.b;
				if (sigma2 < min_sigma2)
				{
					min_sigma2 = sigma2;
					finalColour = m2;
				}

				m3 /= n;
				s3 = abs(s3 / n - m3 * m3);

				sigma2 = s3.r + s3.g + s3.b;
				if (sigma2 < min_sigma2)
				{
					min_sigma2 = sigma2;
					finalColour = m3;
				}

				// Final Step: Mask
				colour.xyz = mask.x * finalColour.xyz + (1.0 - mask.a) * colour.xyz;
				//colour.xyz = mask.x > 0.0 ? finalColour.xyz : colour.xyz;

				return colour;
			}
			ENDCG
		}
	}
}
