#language slang 2026
// Copyright (C) 2026 kitty-shaders contributors
// Distributed under terms of the GPLv3 license.
//
// Name: snow
// Look: Soft white flakes drift down behind the text, always on.
// Option: FLAKE_COUNT (int, default 40): number of flakes on screen at once
// Option: SPEED (float, default 0.10): fall speed, window heights per second
// Option: SIZE (float, default 1.6): flake radius in pixels
// Option: DRIFT (float, default 0.015): horizontal sway, window widths
// Option: OPACITY (float, default 0.6): flake opacity
// Source: Original design

import kitty_custom_shader_types;

// Number of flakes on screen at once, clamped to 1..96.
static const int FLAKE_COUNT = 40;
// Fall speed in window heights per second, individual flakes vary around it.
static const float SPEED = 0.10;
// Flake radius in pixels, individual flakes vary around it.
static const float SIZE = 1.6;
// Horizontal sway in window widths, individual flakes sway at random phases.
static const float DRIFT = 0.015;
// Flake opacity, from 0 to 1.
static const float OPACITY = 0.6;

static const float TAU = 6.28318530718;
// Noise constant from Dave Hoskins
static const float4 MOD4 = float4(0.1031, 0.1030, 0.0973, 0.1099);

static float4
hash43(float3 p) {
    float4 p4 = frac(float4(p.xyzx) * MOD4);
    p4 += dot(p4, p4.wzxy + 33.33);
    return frac((p4.xxyz + p4.yzzw) * p4.zywx);
}

public float4
fragment_main(float4 color, KittyTextures t, KittyCustomShaderData d) {
    float2 dims = float2(d.viewport_size_pixels) * t.viewport.zw;
    // How close this pixel is to the plain background, so flakes are drawn
    // behind the text, not over it.
    float3 diff = abs(color.rgb - d.background.rgb);
    float bgness = 1.0 - smoothstep(0.0, 0.12, max(diff.r, max(diff.g, diff.b)));
    if (bgness <= 0.0) return color;
    // Flakes read as white on a dark background, gray on a light one.
    float bg_luma = dot(d.background.rgb, float3(0.2126, 0.7152, 0.0722));
    float3 flake_col = bg_luma > 0.5 ? d.background.rgb * 0.35 : float3(1.0);
    float time = d.wrapped_time(3600);
    int count = clamp(FLAKE_COUNT, 1, 96);
    float coverage = 0.0;
    for (int i = 0; i < count; i++) {
        float4 r1 = hash43(float3(float(i), 1.23, 4.56));
        float4 r2 = hash43(float3(float(i), 7.89, 10.11));
        float y = frac(r1.y + time * SPEED * (0.4 + 0.6 * r2.y));
        float x = frac(r1.x + DRIFT * sin(time * (0.3 + 0.7 * r2.z) + r2.w * TAU));
        // Toroidal distance to the flake, in pixels, so flakes wrap the edges.
        float2 duv = float2(frac(t.pos.x - x + 0.5) - 0.5, frac(t.pos.y - y + 0.5) - 0.5);
        float dist = length(duv * dims);
        float rad = SIZE * (0.5 + 0.9 * r2.x);
        // Antialiased disc with a soft edge
        float a = (1.0 - smoothstep(rad - 1.0, rad + 1.0, dist)) * OPACITY * (0.4 + 0.6 * r1.z);
        coverage = max(coverage, a);
    }
    if (coverage <= 0.0) return color;
    return float4(lerp(color.rgb, flake_col, saturate(coverage * bgness)), color.a);
}
