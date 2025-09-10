Shader "Hidden/AlbertMemoryComposite"
{
	Properties
	{
		_MainTex ("Texture", 2D) = "white" {}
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
			};

			struct v2f
			{
				float4 vertex : SV_POSITION;
				float2 uv0 : TEXCOORD0;
				float2 uv1 : TEXCOORD1;
			};

			/// <summary>
			/// Computes the overlay between the source and destination colours.
			/// <summary>
			float3 Overlay(float3 src, float3 dst)
			{
				// if (dst <= O) then: 2 * src * dst
				// if (dst > O) then: 1 - 2 * (1 - dst) * (1 - src)
				return float3((dst.x <= 0.5) ? (2.0 * src.x * dst.x) : (1.0 - 2.0 * (1.0 - dst.x) * (1.0 - src.x)),
					(dst.y <= 0.5) ? (2.0 * src.y * dst.y) : (1.0 - 2.0 * (1.0 - dst.y) * (1.0 - src.y)),
					(dst.z <= 0.5) ? (2.0 * src.z * dst.z) : (1.0 - 2.0 * (1.0 - dst.z) * (1.0 - src.z)));
			}

			float3 mod289(float3 x) { return x - floor(x * (1.0 / 289.0)) * 289.0; }
			float2 mod289(float2 x) { return x - floor(x * (1.0 / 289.0)) * 289.0; }
			float3 permute(float3 x) { return mod289(((x*34.0) + 1.0)*x); }

			float snoise(float2 v)
			{
				const float4 C = float4(0.211324865405187,  // (3.0-sqrt(3.0))/6.0
					0.366025403784439,  // 0.5*(sqrt(3.0)-1.0)
					-0.577350269189626, // -1.0 + 2.0 * C.x
					0.024390243902439); // 1.0 / 41.0

										// First corner
				float2 i = floor(v + dot(v, C.yy));
				float2 x0 = v - i + dot(i, C.xx);

				// Other corners
				float2 i1;
				i1 = (x0.x > x0.y) ? float2(1.0, 0.0) : float2(0.0, 1.0);
				float4 x12 = x0.xyxy + C.xxzz;
				x12.xy -= i1;

				// Permutations
				i = mod289(i); // Avoid truncation effects in permutation
				float3 p = permute(permute(i.y + float3(0.0, i1.y, 1.0))
					+ i.x + float3(0.0, i1.x, 1.0));

				float3 m = max(0.5 - float3(dot(x0, x0), dot(x12.xy, x12.xy), dot(x12.zw, x12.zw)), 0.0);
				m = m*m;
				m = m*m;

				// Gradients: 41 points uniformly over a line, mapped onto a diamond.
				// The ring size 17*17 = 289 is close to a multiple of 41 (41*7 = 287)

				float3 x = 2.0 * frac(p * C.www) - 1.0;
				float3 h = abs(x) - 0.5;
				float3 ox = floor(x + 0.5);
				float3 a0 = x - ox;

				// Normalise gradients implicitly by scaling m
				// Approximation of: m *= inversesqrt( a0*a0 + h*h );
				m *= 1.79284291400159 - 0.85373472095314 * (a0*a0 + h*h);

				// Compute final noise value at P
				float3 g;
				g.x = a0.x  * x0.x + h.x  * x0.y;
				g.yz = a0.yz * x12.xz + h.yz * x12.yw;
				return 130.0 * dot(m, g);
			}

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
			sampler2D _EdgeTex;

			uniform float SepiaValue;
			uniform float NoiseValue;
			uniform float ScratchValue;
			uniform float RandomValue;
			uniform float TimeLapse;
			uniform float EdgeValue;
			uniform float ColourBleed;

			uniform float OffsetX;
			uniform float OffsetY;

			uniform float OffsetRedX;
			uniform float OffsetGreenX;
			uniform float OffsetBlueX;
			uniform float OffsetRedY;
			uniform float OffsetGreenY;
			uniform float OffsetBlueY;

			uniform float Brightness;
			uniform float Contrast;

			half4 _MainTex_ST;
			half4 _EdgeTex_ST;

			fixed4 frag (v2f i) : SV_Target
			{
				float2 offset = float2(OffsetX, OffsetY);
				
				fixed4 colour = tex2D(_MainTex, UnityStereoScreenSpaceUVAdjust(i.uv0 + offset, _MainTex_ST));
				fixed4 mask = tex2D(_AlbertMemoryBlurredTex, UnityStereoScreenSpaceUVAdjust(i.uv1, _MainTex_ST));
	
				// Sepia RGB value
				float3 sepia = float3(112.0 / 255.0, 66.0 / 255.0, 20.0 / 255.0);
				
				
				// Step 0: Chromatic aberration
				float3 finalColour;
				float4 blue = tex2D(_MainTex, UnityStereoScreenSpaceUVAdjust(i.uv0 + float2(OffsetBlueX, OffsetBlueY) + offset, _MainTex_ST));
				float4 red = tex2D(_MainTex, UnityStereoScreenSpaceUVAdjust(i.uv0 + float2(OffsetRedX, OffsetRedY) + offset, _MainTex_ST));
				float4 green = tex2D(_MainTex, UnityStereoScreenSpaceUVAdjust(i.uv0 + float2(OffsetGreenX, OffsetGreenY) + offset, _MainTex_ST));
				finalColour.b = blue.b;
				finalColour.r = red.r;
				finalColour.g = green.g;

				// Step 1: Convert to grayscale
				float gray = (finalColour.x + finalColour.y + finalColour.z) / 3.0;
				float3 grayscale = float3(gray, gray, gray);

				// Step 2: Appy sepia overlay
				//finalColour = Overlay(sepia, grayscale);

				// Step 3: Lerp final sepia colour
				finalColour = finalColour * ColourBleed + (1.0 - ColourBleed) * (grayscale + SepiaValue * (Overlay(sepia, grayscale) - grayscale));

				// Step 3.5: Adjust brightness and contrast
				finalColour.xyz = finalColour.xyz * Brightness;
				finalColour.xyz = (finalColour.xyz - 0.5f) * Contrast + 0.5f;

				// Step 4: Add noise
				float noise = snoise(i.uv1.xy * float2(1024.0 + RandomValue * 512.0, 1024.0 + RandomValue * 512.0)) * 0.5;
				finalColour += noise * NoiseValue;

				// Step 5: Apply scratches
				if (RandomValue < ScratchValue)
				{
					// Pick a random spot to show scratches
					float dist = 1.0 / ScratchValue;
					//RandomValue *= _Time.y*10;
					float d = distance(i.uv1.xy, float2(RandomValue * dist, RandomValue * dist));
					if (d < 0.4)
					{
						// Generate the scratch
						float xPeriod = 8.0;
						float yPeriod = 1.0;
						float pi = 3.141592;
						float phase = TimeLapse;
						//                    float phase = _Time.x*TimeLapse;
						//                    float phase = _Time.x;
						float turbulence = snoise(i.uv1.xy * 2.5);
						float vScratch = 0.5 + (sin(((i.uv1.x * xPeriod + i.uv1.y * yPeriod + turbulence)) * pi + phase) * 0.5);
						vScratch = clamp((vScratch * 10000.0) + 0.35, 0.0, 1.0);

						finalColour.xyz *= vScratch;
					}
				}

				// Step 6: Apply vignetting
				// Max distance from centre to corner is ~0.7. Scale that to 1.0.
				//			float d = distance(float2(0.5, 0.5), IN.uv_MainTex) * 1.414213;
				//			float vignetting = clamp((OuterVignetting - d) / (OuterVignetting - InnerVignetting), 0.0, 1.0);
				//			finalColour.xyz *= vignetting;
				
				// Step 7: Edge effect
				//float3 edgenoise = mask.a > 0.0 ? float3(1.0, 1.0, 1.0) * noise * EdgeValue * (1.0 - 2.0 * abs(0.5 - mask.a)) : float3(0.0, 0.0, 0.0);
				
				if (mask.a > 0.0 && mask.a < 1.0)
				{
					finalColour.xyz = finalColour.xyz * (1.0 - EdgeValue) + EdgeValue * (finalColour.xyz * mask.a + (1.0 - mask.a) * tex2D(_EdgeTex, UnityStereoScreenSpaceUVAdjust(float2(mask.a, mask.a), _EdgeTex_ST)));
				}

				// Final Step: Mask
				colour.xyz = mask.a * finalColour.xyz + (1.0 - mask.a) * colour.xyz;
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
