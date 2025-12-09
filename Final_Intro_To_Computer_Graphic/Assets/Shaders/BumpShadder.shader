Shader "URP/URP_BumpShader"
{
    Properties
    {
        // Base diffuse (color) texture applied to the surface
        _myDiffuse ("Diffuse Texture", 2D) = "white" {}

        // Normal map (bump texture) that defines surface detail
        _myBump ("Bump Texture", 2D) = "bump" {}

        // Slider to control bump strength
        _mySlider ("Bump Amount", Range(0,10)) = 1
    }

    SubShader
    {
        // Tags tell Unity how and when to render this shader
        Tags { 
            "RenderPipeline" = "UniversalPipeline"   
            "RenderType" = "Opaque"                         
        }

        Pass
        {
            HLSLPROGRAM
            #pragma vertex vert
            #pragma fragment frag

            // Include URP libraries for math, transforms, and lighting
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"

            struct Attributes
            {
                float4 positionOS : POSITION;  
                float3 normalOS   : NORMAL;    
                float2 uv         : TEXCOORD0; 
                float4 tangentOS  : TANGENT;   
            };


            struct Varyings
            {
                float4 positionHCS : SV_POSITION; 
                float3 normalWS    : TEXCOORD1;   
                float3 tangentWS   : TEXCOORD2;   
                float2 uv          : TEXCOORD0;   
                float3 bitangentWS : TEXCOORD3;   
                float3 viewDirWS   : TEXCOORD4;   
            };

 
            //  Texture and Sampler Declarations
            TEXTURE2D(_myDiffuse);
            SAMPLER(sampler_myDiffuse);

            TEXTURE2D(_myBump);
            SAMPLER(sampler_myBump);

            CBUFFER_START(UnityPerMaterial)
                float _mySlider; // Controls bump strength
            CBUFFER_END


            Varyings vert (Attributes IN)
            {
                Varyings OUT;

                // Convert object-space position to clip-space for rendering
                OUT.positionHCS = TransformObjectToHClip(IN.positionOS.xyz);

                // Convert object-space normal to world-space
                OUT.normalWS = normalize(TransformObjectToWorldNormal(IN.normalOS));

                // Convert tangent to world-space (for bump mapping)
                OUT.tangentWS = normalize(TransformObjectToWorldNormal(IN.tangentOS.xyz));

                // Compute bitangent using cross product of normal and tangent
                OUT.bitangentWS = cross(OUT.normalWS, OUT.tangentWS) * IN.tangentOS.w;

                // Compute view direction (camera position - world position)
                float3 worldPosWS = TransformObjectToWorld(IN.positionOS.xyz);
                OUT.viewDirWS = normalize(GetCameraPositionWS() - worldPosWS);

                // Pass UV to fragment shader
                OUT.uv = IN.uv;

                return OUT;
            }


            half4 frag (Varyings IN) : SV_Target
            {
                // Sample the base diffuse texture 
                half4 albedo = SAMPLE_TEXTURE2D(_myDiffuse, sampler_myDiffuse, IN.uv);
                // This gives the base color of the surface (the "paint" on the object)

                // Sample and unpack the normal map (bump texture) 
                half3 normalTS = UnpackNormal(SAMPLE_TEXTURE2D(_myBump, sampler_myBump, IN.uv));
                // UnpackNormal converts RGB values into a normal direction in tangent space

                // Adjust bump intensity using slider
                normalTS.xy *= _mySlider;
                // Increasing this slider exaggerates the bump depth

                // Create a TBN matrix (Tangent, Bitangent, Normal)
                half3x3 TBN = half3x3(IN.tangentWS, IN.bitangentWS, IN.normalWS);
                // This matrix transforms normals from tangent space → world space

                // Convert tangent-space normal to world-space normal 
                half3 normalWS = normalize(mul(normalTS, TBN));

                // Get main directional light from URP 
                Light mainLight = GetMainLight();
                half3 lightDirWS = normalize(mainLight.direction);

                // Compute Lambert diffuse (NdotL)
                half NdotL = saturate(dot(normalWS, lightDirWS));
                // Measures how much the surface faces the light (0 = dark, 1 = fully lit)

                // Multiply values to compute diffuse color 
                half3 diffuse = albedo.rgb * NdotL;

                // Output final color 
                return half4(diffuse, albedo.a);
            }

            ENDHLSL
        }
    }
}
