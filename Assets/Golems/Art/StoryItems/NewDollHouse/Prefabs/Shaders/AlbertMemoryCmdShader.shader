Shader "Hidden/AlbertMemoryCmdShader"
{
	Properties
	{
		_NoiseTex("Noise Texture", 2D) = "white" {}
	}
	SubShader
	{
		Tags { "RenderType"="Opaque" }
		LOD 100
		ZWrite Off
		Lighting Off

		Pass
		{
			CGPROGRAM
			#pragma vertex vert
			#pragma fragment frag
			
			#include "UnityCG.cginc"

			struct appdata
			{
				float4 vertex : POSITION;
				float3 normal : NORMAL;
			};

			struct v2f
			{
				float4 vertex : SV_POSITION;
				float4 projPos : TEXCOORD0;
				//float3 viewNormal : TEXCOORD1;
				float2 convertedNormal : TEXCOORD1;
			};

			float rand(float2 co)
			{
				return frac(sin(dot(co.xy, float2(12.9898, 78.233))) * 43758.5453);
			}

			float rand1(float n)
			{
				return frac(sin(n) * 43758.5453123);
			}

			float noise(float p)
			{
				float fl = floor(p);
				float fc = frac(p);
				return lerp(rand1(fl), rand1(fl + 1.0), fc);
			}

			uniform float VerticalAmplitude;
			uniform float VerticalSpeed;
			uniform float HorizontalAmplitude;
			uniform float HorizontalSpeed;

			v2f vert (appdata v)
			{
				float rand_y = rand(v.vertex.xz);
				float rand_x = rand(v.vertex.y);
				float rand_z = rand(rand_x);

				v.vertex.y = v.vertex.y + (rand_y - 0.5) * VerticalAmplitude * sin(_Time.y * VerticalSpeed);
				v.vertex.xz = v.vertex.xz + float2(rand_x - 0.5, rand_z - 0.5) * HorizontalAmplitude * sin(_Time.y * HorizontalSpeed);

				v2f o;
				o.vertex = UnityObjectToClipPos(v.vertex);

				o.projPos = ComputeScreenPos(o.vertex);
				COMPUTE_EYEDEPTH(o.projPos.z);

				//o.viewNormal = COMPUTE_VIEW_NORMAL;

				// work out camera position to vert position
				float3 normalDir = UnityObjectToWorldNormal(v.normal);
				float3 viewDir = normalize(WorldSpaceViewDir(v.vertex));

				float3 upDir = float3(0.0, 1.0, 0.0);
				float3 rightDir = normalize(cross(viewDir, upDir));
				upDir = cross(rightDir, viewDir);

				o.convertedNormal.x = dot(rightDir, normalDir);
				o.convertedNormal.y = dot(upDir, normalDir);

				return o;
			}

			sampler2D _NoiseTex;
			half4 _NoiseTex_ST;

			sampler2D_float _CameraDepthTexture;

			float4 _CameraDepthTexture_TexelSize;

			fixed4 frag (v2f i) : SV_Target
			{
				float sceneZ = LinearEyeDepth(SAMPLE_DEPTH_TEXTURE_PROJ(_CameraDepthTexture, UNITY_PROJ_COORD(i.projPos)));
				float vertZ = i.projPos.z;

				float size = sqrt(i.convertedNormal.x * i.convertedNormal.x + i.convertedNormal.y * i.convertedNormal.y);
				float2 normalDir = normalize(i.convertedNormal);

				// Noise
				//float noisefactor = 0;// noise(1000.0 * (atan2(normalDir.x, normalDir.y) + _Time));
				float2 noise_uv = 4.0 * normalDir + _Time * 0.5;
				float noisefactor = tex2D(_NoiseTex, UnityStereoScreenSpaceUVAdjust(noise_uv, _NoiseTex_ST)).y;

				// Scale alpha based on size of noise * viewNormal
				//float alpha = 1.0 - saturate(scale * (i.convertedNormal.x * i.convertedNormal.x + i.convertedNormal.y * i.convertedNormal.y));
				float alpha = size > 0.5 ? lerp(1.0, 0.0, (size * noisefactor - 0.5) * 2.0) : 1.0;

				//return (vertZ < sceneZ) ? fixed4(0.5 * (1.0 + i.convertedNormal.x), 0.5 * (1.0 + i.convertedNormal.y), 0.0, alpha) : fixed4(0.0, 0.0, 0.0, 0.0); // Encode the view normal in the colour, we use alpha for mask0
				return (vertZ < sceneZ) ? fixed4(1.0, 1.0, 1.0, alpha) : fixed4(0.0, 0.0, 0.0, 0.0); // Encode the view normal in the colour, we use alpha for mask0
			}
			ENDCG
		}
	}
}
