#language slang 2026
// Copyright (C) 2026 kitty-shaders contributors
// Distributed under terms of the GPLv3 license.
//
// Name: dither-1bit
// Look: The whole screen reduced to the terminal's two colors, separated by an ordered Bayer dither pattern.
// Option: MATRIX_SIZE (int, default 8): edge length of the Bayer matrix, 4 or 8
// Option: GAMMA (float, default 1.0): tone curve applied before thresholding; below 1 brightens the result
// Source: Bayer matrix (public domain)

import kitty_custom_shader_types;

// Edge length of the Bayer matrix: 4 or 8.
static const int MATRIX_SIZE = 8;
// Exponent of the tone curve applied to the ink amount before thresholding.
// 1.0 is neutral; values below 1 brighten the result.
static const float GAMMA = 1.0;

// Ordered-dithering threshold in [0, 1) for pixel (x, y), built recursively:
// B2(x, y) = 2x + y and B2n(x, y) = 4 * Bn(x/2, y/2) + B2(x mod 2, y mod 2).
// Values are the standard Bayer values for the matrix edge.
static float
bayer2(int x, int y) {
    return float(2 * (x & 1) + (y & 1));
}

static float
bayer4(int x, int y) {
    return 4.0 * bayer2(x >> 1, y >> 1) + bayer2(x & 1, y & 1);
}

static float
bayer8(int x, int y) {
    return 4.0 * bayer4(x >> 1, y >> 1) + bayer2(x & 1, y & 1);
}

// How much of this pixel is ink: 0 is the background color, 1 the foreground.
static float
ink_amount(float3 c, float3 bg, float3 fg) {
    const float3 w = float3(0.2126, 0.7152, 0.0722);
    float bg_lum = dot(bg, w);
    float fg_lum = dot(fg, w);
    float diff = fg_lum - bg_lum;
    float lum = dot(c, w);
    if (abs(diff) < 0.0001) return lum;
    return (lum - bg_lum) / diff;
}

public float4
fragment_main(float4 color, KittyTextures t, KittyCustomShaderData d) {
    float4 c = t.backbuffer.Sample(t.pos);

    // Pixel index of this fragment within the group's viewport.
    float2 pixel_dims = float2(d.viewport_size_pixels) * t.viewport.zw;
    float2 px = (t.pos - t.viewport.xy) * pixel_dims;
    int x = int(floor(px.x));
    int y = int(floor(px.y));

    float threshold;
    if (MATRIX_SIZE >= 8) {
        threshold = bayer8(x & 7, y & 7) / 63.0;
    } else {
        threshold = bayer4(x & 3, y & 3) / 15.0;
    }

    float ink = ink_amount(c.rgb, d.background.rgb, d.foreground.rgb);
    if (GAMMA > 0.0) {
        ink = pow(saturate(ink), GAMMA);
    }

    // Exactly two colors: the kitty foreground or the kitty background.
    return float4(ink > threshold ? d.foreground.rgb : d.background.rgb, color.a);
}
