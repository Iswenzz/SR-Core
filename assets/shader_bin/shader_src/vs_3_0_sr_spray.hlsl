#define PC
#define IS_VERTEX_SHADER 1
#define IS_PIXEL_SHADER 0
#include <common.hlsl>

struct VertexShaderInput
{
	float4 position : POSITION;
	float4 uv : TEXCOORD0;
};

struct PixelShaderInput
{
	float4 position : POSITION;
	float2 uv : TEXCOORD0;
};

float4 atlasSize;

PixelShaderInput vs_main(VertexShaderInput input)
{
	PixelShaderInput output;
	output.position = mul(float4(input.position.xyz, 1.0f), worldViewProjectionMatrix);

	output.uv = computeAtlasUV(computeTextureUV(input.uv), atlasSize, gameTime.w);

	return output;
}
