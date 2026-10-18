#language slang 2026
// Copyright (C) 2026 kitty-shaders contributors
// Distributed under terms of the GPLv3 license.
//
// Name: dither-1bit
// Look: The whole screen reduced to the terminal's two colors, separated by an ordered Bayer dither pattern.
// Option: MATRIX_SIZE (int, default 8): edge length of the Bayer matrix, 4 or 8
// Option: GAMMA (float, default 1.0): tone curve applied before thresholding; below 1 favors the text color
// Source: Bayer matrix (public domain)

import kitty_custom_shader_types;

static const int MATRIX_SIZE = 8;
static const float GAMMA = 1.0;

static float
bayer2(int x, int y) {
    return float(2 * ((x ^ y) & 1) + (y & 1));
}

static float
bayer4(int x, int y) {
    return 4.0 * bayer2(x & 1, y & 1) + bayer2(x >> 1, y >> 1);
}

static float
bayer8(int x, int y) {
    return 4.0 * bayer4(x & 3, y & 3) + bayer2(x >> 2, y >> 2);
}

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
    float2 pixel_dims = float2(d.viewport_size_pixels) * t.viewport.zw;
    float2 px = (t.pos - t.viewport.xy) * pixel_dims;
    int x = int(floor(px.x));
    int y = int(floor(px.y));

    float threshold;
    if (MATRIX_SIZE >= 8) {
        threshold = (bayer8(x & 7, y & 7) + 0.5) / 64.0;
    } else {
        threshold = (bayer4(x & 3, y & 3) + 0.5) / 16.0;
    }

    float ink = ink_amount(color.rgb, d.background.rgb, d.foreground.rgb);
    if (GAMMA > 0.0) {
        ink = pow(saturate(ink), GAMMA);
    }

    return float4(ink > threshold ? d.foreground.rgb : d.background.rgb, color.a);
}
