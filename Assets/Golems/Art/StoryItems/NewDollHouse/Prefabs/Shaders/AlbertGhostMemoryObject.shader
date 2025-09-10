// Albert Ghost Memory Object
// Eg use as shader for the actual objects in place of Standard

Shader "Golems/Albert Ghost Memory Object"
{
	Properties
	{
		_MainTex("Texture", 2D) = "white" {}
		_BumpMap("Normal Map", 2D) = "bump" {}
	//	_LightColour("Light Colour", Color) = (1.0, 1.0, 1.0, 1.0)
	//	_LightDirection("Light Direction", Vector) = (0.5, 0.5, 0.5, 0.0)
		_Shininess("Shininess", float) = 10
	//	_RimColor("Rim Color", Color) = (1.0, 1.0, 1.0, 1.0)
	//	_RimPower("Rim Power", Range(0.1, 10.0)) = 3.0
		_Emission("Emission", float) = 0.8
	}
		
	SubShader
	{
		Tags { "RenderType" = "Opaque" }

		Pass
		{
			CGPROGRAM
			
			#pragma vertex vert
			#pragma fragment frag

			#include "UnityCG.cginc"

			sampler2D _MainTex;
			float4 _MainTex_ST;

			sampler2D _BumpMap;
			float4 _BumpMap_ST;

			float4 _LightColour;
			float4 _LightDirection;

			float _Shininess;
	//		float4 _RimColor;
	//		float _RimPower;

			float _Emission;

			struct vertexInput
			{
				float4 vertex: POSITION;
				float3 normal: NORMAL;
				float4 texcoord: TEXCOORD0;
				float4 tangent: TANGENT;
			};

			struct vertexOutput
			{
				float4 pos: SV_POSITION;
				float4 uv: TEXCOORD0;
				float4 posWorld: TEXCOORD1;
				float3 normalWorld: TEXCOORD2;
				float3 tangentWorld: TEXCOORD3;
				float3 binormalWorld: TEXCOORD4;
			};

			vertexOutput vert(vertexInput v)
			{
				vertexOutput o;

				o.normalWorld = normalize(mul(float4(v.normal, 0.0), unity_WorldToObject).xyz);
				o.tangentWorld = normalize(mul(unity_ObjectToWorld, v.tangent).xyz);
				o.binormalWorld = normalize(cross(o.normalWorld, o.tangentWorld));

				o.posWorld = mul(unity_ObjectToWorld, v.vertex);
				o.pos = UnityObjectToClipPos(v.vertex);
				o.uv = v.texcoord;

				return o;
			}

			float4 frag(vertexOutput i) : COLOR
			{
				float3 viewDirection = normalize(_WorldSpaceCameraPos.xyz - i.posWorld.xyz);
	
				// Texture Maps
				float4 tex = tex2D(_MainTex, UnityStereoScreenSpaceUVAdjust(i.uv, _MainTex_ST));
				float4 texN = tex2D(_BumpMap, UnityStereoScreenSpaceUVAdjust(i.uv, _BumpMap_ST));

				// unpackNormal Function
				float3 localCoords = float3(2.0 * texN.ag - float2(1.0,1.0), 0.0);
				//localCoords.z = 1.0 - 0.5 * dot( localCoords, localCoords );
				localCoords.z = 1.0;

				// Normal Transpose Matrix
				float3x3 local2WorldTranspose = float3x3(i.tangentWorld, i.binormalWorld, i.normalWorld);

				// Calculate Normal Direction
				float3 normalDirection = normalize(mul(localCoords, local2WorldTranspose));

				// Lighting
				float3 diffuseReflection = _LightColour * saturate(dot(normalDirection, _LightDirection.xyz));
				float3 specularReflection = diffuseReflection * pow(saturate(dot(reflect(-_LightDirection.xyz, normalDirection), viewDirection)), _Shininess);

				// Rim Lighting
		//		float rim = 1.0 - saturate(dot(viewDirection, normalDirection));
		//		float3 rimLighting = saturate(pow(rim, _RimPower) * _RimColor.rgb * diffuseReflection);

				float3 lightFinal = diffuseReflection + specularReflection;// +rimLighting + UNITY_LIGHTMODEL_AMBIENT.rgb;

				return float4(tex.xyz * _Emission + tex.xyz * lightFinal, 1.0);
			}

			ENDCG
		}
	}
	
	Fallback "Diffuse"
}