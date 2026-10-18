#language slang 2026
// Copyright (C) 2026 kitty-shaders contributors
// Distributed under terms of the GPLv3 license.
//
// Name: snow
// Look: Soft flakes, white on a dark scheme and gray on a light one, drift down behind the text, always on.
// Option: FLAKE_COUNT (int, default 40): about this many flakes on screen at once, from 1 to 96 (values outside are clamped)
// Option: SPEED (float, default 0.10): fall speed of the nearer flakes in window heights per second; the farther layer falls at 0.6 of it
// Option: SIZE (float, default 1.6): flake radius in pixels, scaled up in windows taller than 1080 pixels
// Option: DRIFT (float, default 0.015): horizontal sway in window widths, capped so a flake stays inside its cell (about 0.057 at the default count in a 1920 pixel wide window)
// Option: OPACITY (float, default 0.6): flake opacity
// Source: Original design

import kitty_custom_shader_types;

static const int FLAKE_COUNT = 40;
static const float SPEED = 0.10;
static const float SIZE = 1.6;
static const float DRIFT = 0.015;
static const float OPACITY = 0.6;

static const float TAU = 6.28318530718;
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
    float3 diff = abs(color.rgb - d.background.rgb);
    float bgness = 1.0 - smoothstep(0.0, 0.12, max(diff.r, max(diff.g, diff.b)));
    if (bgness <= 0.0) return color;
    float bg_luma = dot(d.background.rgb, float3(0.2126, 0.7152, 0.0722));
    float3 flake_col = lerp(float3(1.0), d.background.rgb * 0.35, smoothstep(0.1, 0.3, bg_luma));
    float time = d.wrapped_time(3600);
    float layer_flakes = float(clamp(FLAKE_COUNT, 1, 96)) * 0.5;
    float cell = sqrt(dims.x * dims.y / max(layer_flakes, 1.0));
    float2 pp = t.pos * dims;
    float size = SIZE * max(dims.y / 1080.0, 1.0);
    float max_rad = size * 1.4 + 1.0;
    float drift_px = min(max(DRIFT, 0.0) * dims.x, max(0.5 * cell - max_rad, 0.0));
    float2 margin = clamp((max_rad + float2(drift_px, 0.0)) / cell, 0.0, 0.5);
    float coverage = 0.0;
    for (int layer = 0; layer < 2; layer++) {
        float fall = time * SPEED * dims.y * (layer == 0 ? 1.0 : 0.6);
        float2 uv = float2(pp.x, pp.y + fall) / cell;
        float2 id = floor(uv);
        float4 r1 = hash43(float3(id, float(layer) + 1.23));
        float4 r2 = hash43(float3(id, float(layer) + 7.89));
        float sway = drift_px * sin(time * (0.3 + 0.7 * r2.z) + r2.w * TAU) / cell;
        float2 center = lerp(margin, 1.0 - margin, r1.xy) + float2(sway, 0.0);
        float dist = length((frac(uv) - center) * cell);
        float rad = size * (0.5 + 0.9 * r2.x);
        float a = (1.0 - smoothstep(rad - 1.0, rad + 1.0, dist)) * saturate(OPACITY) * (0.4 + 0.6 * r1.z);
        coverage = max(coverage, a);
    }
    if (coverage <= 0.0) return color;
    return float4(lerp(color.rgb, flake_col, saturate(coverage * bgness)), color.a);
}
