#define PC
#define IS_VERTEX_SHADER 0
#define IS_PIXEL_SHADER 1
#include <common.hlsl>

// The pictures of the inventory and the shop. A grey or white forecolor draws the picture: an
// alpha under 1 darkens it, for the items not owned. Squared, so their names stay readable.
// The others are the layers of the wheel in sr_shop.menu, which cannot clip or blur by itself:
//   red      a tile seen through the lens, sharp
//   green    a tile outside the lens, dark and blurred, fading out to the sides
//   yellow   the lens
//   blue     the case behind the wheel, dark and blurred
//   cyan     a glow over the case as it opens
struct PixelShaderInput
{
	float4 position : POSITION;
	float4 color : COLOR;
	float2 uv : TEXCOORD0;
	float2 screen : TEXCOORD1;
};

// In units of the 640x480 screen
static const float LENS_RADIUS = 162.0;

// The alpha counts as a weight: the color of an empty texel means nothing.
float4 blur(float2 uv, float2 step)
{
	float4 sum = 0.0;
	float total = 0.0;

	for (int y = -3; y <= 3; y++)
	{
		for (int x = -3; x <= 3; x++)
		{
			float2 at = uv + float2(x, y) * step;
			float4 texel = tex2Dlod(colorMapSampler, float4(at, 0.0, 0.0));
			float weight = exp(-0.22 * (x * x + y * y));

			// Nothing past the edges of the picture
			texel.a *= all(at == saturate(at)) ? 1.0 : 0.0;
			sum += float4(texel.rgb * texel.a, texel.a) * weight;
			total += weight;
		}
	}
	return float4(sum.rgb / max(sum.a, 0.0001), sum.a / total);
}

float4 ps_main(PixelShaderInput input) : COLOR
{
	float4 color = input.color;
	float4 texel = tex2D(colorMapSampler, input.uv);

	// Pixels from the center of the screen, then units of the 640x480 screen
	float2 pixel = float2(abs(ddx(input.screen.x)), abs(ddy(input.screen.y)));
	float2 size = 2.0 / pixel;
	float2 scale = float2(min(size.x, size.y * 4.0 / 3.0) / 640.0, size.y / 480.0);
	float2 position = input.screen / pixel / scale;
	float2 uvPixel = float2(abs(ddx(input.uv.x)), abs(ddy(input.uv.y))) * size.y / 1080.0;

	float lens = saturate((LENS_RADIUS - length(position)) * scale.y + 0.5);
	float3 flag = step(0.5, color.rgb);

	if (abs(color.r - color.g) + abs(color.g - color.b) < 0.1)
		return float4(texel.rgb * color.rgb * color.a * color.a, texel.a);

	if (flag.r > 0.0)
	{
		if (flag.g > 0.0)
			return float4(0.0, 0.0, 0.0, 0.5 * lens * color.a);
		return float4(texel.rgb, texel.a * lens * color.a);
	}
	if (flag.g > 0.0)
	{
		if (flag.b > 0.0)
		{
			float glow = saturate(1.0 - 2.0 * length(input.uv - 0.5));
			return float4(1.0, 0.93, 0.8, glow * glow * color.a);
		}

		float side = saturate((318.0 - abs(position.x)) / 163.0);
		texel = blur(input.uv, uvPixel * 2.0);
		return float4(texel.rgb * 0.5, texel.a * side * (1.0 - lens) * color.a);
	}

	texel = blur(input.uv, uvPixel * 5.0);
	return float4(texel.rgb * 0.4, texel.a * color.a);
}
