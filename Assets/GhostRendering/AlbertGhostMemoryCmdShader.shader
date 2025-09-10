Shader "Golems/RenderFeature/AlbertGhostMemoryCmdShader"
{
	Properties
	{
		// This alpha is per model
		// NOTE: accessed via MaterialPropertyBlock
		[PerRendererData]
		_PerGhostAlpha("Per Ghost Alpha", Float) = 1.0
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

			v2f vert (const appdata v)
			{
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

			float _PerGhostAlpha;

			//sampler2D_float _CameraDepthTexture;
			UNITY_DECLARE_DEPTH_TEXTURE(_CameraDepthTexture);

			float4 _CameraDepthTexture_TexelSize;

			fixed4 frag (v2f i) : SV_Target
			{
				float sceneZ = LinearEyeDepth(SAMPLE_DEPTH_TEXTURE_PROJ(_CameraDepthTexture, UNITY_PROJ_COORD(i.projPos)));
				float vertZ = i.projPos.z;

				float alpha = _PerGhostAlpha;

				if (vertZ > sceneZ)
					discard; // Fragments that fail the depth test shouldn't write to the render target

				return fixed4(1.0, 1.0, 1.0, alpha);

			}
			ENDCG
		}
	}
}
