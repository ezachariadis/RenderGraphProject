// Albert Ghost Memory

Shader "Golems/Albert Ghost Memory"
{
	Properties
	{
		_MainTex ("Base (RGB)", 2D) = "white" {}
	}
	
	SubShader
	{
		Tags { "RenderType"="Opaque" "IgnoreProjector" = "True" }
		LOD 200

		CGPROGRAM
		#pragma target 3.0
		#pragma surface surf Lambert alpha

		sampler2D _MainTex;

		struct Input
		{
			float2 uv_MainTex;
			float3 worldPos;
			float3 worldNormal;
		};
 
		void surf (Input IN, inout SurfaceOutput o)
		{
			float3 finalColour = tex2D(_MainTex, IN.uv_MainTex.xy);
			o.Albedo = finalColour;
		}

		ENDCG
	}

	FallBack "Diffuse"
}