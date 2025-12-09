Shader "URP/URP_RimLighting"
{
    Properties
    {
        // Base color of the surface
        _BaseColor ("Base Color", Color) = (1, 1, 1, 1)

        // Color of the rim (edge highlight)
        _RimColor ("Rim Color", Color) = (0, 0.5, 0.5, 1)

        // Controls the sharpness/intensity of the rim glow
        _RimPower ("Rim Power", Range(0.5, 8.0)) = 3.0
    }

    SubShader
    {
        // Tags tell Unity how and when to render this shader
        Tags { 
            "RenderPipeline" = "UniversalPipeline"    // Works with URP
            "RenderType" = "Opaque"                         // Opaque surface
        }

        Pass
        {
            HLSLPROGRAM
            #pragma vertex vert
            #pragma fragment frag

            // Include URP libraries for transforms and math
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"

            //  Vertex Input (from the mesh)
            struct Attributes
            {
                float4 positionOS : POSITION;  // Object-space vertex position
                float3 normalOS   : NORMAL;    // Object-space surface normal
                float4 tangentOS  : TANGENT;   // Tangent 
            };

            //  Data passed to the Fragment Shader
            struct Varyings
            {
                float4 positionHCS : SV_POSITION; // Clip-space position (for rendering)
                float3 viewDirWS   : TEXCOORD0;   // World-space view direction
                float3 normalWS    : TEXCOORD1;   // World-space normal
            };

            //  Per-material properties
            CBUFFER_START(UnityPerMaterial)
                float4 _BaseColor;   // Base surface color
                float4 _RimColor;    // Color of rim glow
                float  _RimPower;    // Controls rim falloff
            CBUFFER_END

            //  Vertex Shader
            Varyings vert (Attributes IN)
            {
                Varyings OUT;

                // Convert object-space position to clip-space for rendering
                OUT.positionHCS = TransformObjectToHClip(IN.positionOS.xyz);

                // Convert normal to world-space
                OUT.normalWS = normalize(TransformObjectToWorldNormal(IN.normalOS));

                // Compute view direction in world space (camera - vertex position)
                float3 worldPosWS = TransformObjectToWorld(IN.positionOS.xyz);
                OUT.viewDirWS = normalize(GetCameraPositionWS() - worldPosWS);

                return OUT;
            }

            //  Fragment Shader

            half4 frag (Varyings IN) : SV_Target
            {
                // Normalize normal and view direction 
                half3 normalWS = normalize(IN.normalWS);
                half3 viewDirWS = normalize(IN.viewDirWS);

                // Compute rim factor 
                // dot(viewDir, normal) measures how much the surface faces the camera.
                // We invert it: (1 - dot) so edges become bright.
                half rimFactor = 1.0 - saturate(dot(viewDirWS, normalWS));

                // Adjust rim width/intensity 
                // Raising to a power (_RimPower) makes the rim sharper or softer.
                half rimLighting = pow(rimFactor, _RimPower);

                // Combine base color with rim lighting 
                half3 finalColor = _BaseColor.rgb + (_RimColor.rgb * rimLighting);


                //  Return the final color
                return half4(finalColor, _BaseColor.a);
            }

            ENDHLSL
        }
    }
}
