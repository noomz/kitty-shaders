#language slang 2026
// Copyright (C) 2026 kitty-shaders contributors
// Distributed under terms of the GPLv3 license.
//
// Name: cursor-trail-sweep
// Look: A flat block spans the jump and shrinks into the cursor until it vanishes, in the cursor color or the text color where the cursor color would be hard to see.
// Requires: cursor_trail 1
// Option: DURATION (float, default 0.3): seconds for the block to shrink into the cursor; clamped to 0.05 through 0.4
// Option: OPACITY (float, default 0.8): maximum opacity of the block
// Option: COVERAGE (float, default 1.0): fraction of the jump the block spans at the start, 1.0 for the whole jump
// Source: Inspired by sahaj-b cursor_sweep (MIT)

import kitty_custom_shader_types;

static const float DURATION = 0.3;
static const float OPACITY = 0.8;
static const float COVERAGE = 1.0;

static float
luminance(float3 c) {
    return dot(c, float3(0.2126, 0.7152, 0.0722));
}

static float4
rect_pixels(float4 edges, float2 dims) {
    return float4(edges.x * dims.x, edges.y * dims.x, edges.w * dims.y, edges.z * dims.y);
}

static float
box_sdf(float2 offset, float2 half_size) {
    float2 excess = abs(offset) - half_size;
    return length(max(excess, float2(0.0))) + min(max(excess.x, excess.y), 0.0);
}

static float
swept_sdf(float2 px, float2 from, float2 to, float2 half_size) {
    float lo = 0.0;
    float hi = 1.0;
    for (int i = 0; i < 10; i++) {
        float m1 = lo + (hi - lo) / 3.0;
        float m2 = hi - (hi - lo) / 3.0;
        if (box_sdf(px - lerp(from, to, m1), half_size) < box_sdf(px - lerp(from, to, m2), half_size)) hi = m2;
        else lo = m1;
    }
    return box_sdf(px - lerp(from, to, (lo + hi) * 0.5), half_size);
}

public float4
fragment_main(float4 color, KittyTextures t, KittyCustomShaderData d) {
    float age = d.cursor_trail_history_age[0].x;
    if (d.cursor_color.a <= 0.0 || age < 0.0) return color;
    float p = saturate(age / clamp(DURATION, 0.05, 0.4));
    if (p >= 1.0) return color;
    float front = 1.0 - (1.0 - p) * (1.0 - p);
    float u = clamp(1.0 - COVERAGE, 0.0, 1.0) + saturate(COVERAGE) * front;

    float2 dims = float2(d.viewport_size_pixels) * t.viewport.zw;
    float2 px = t.pos * dims;

    float4 from = rect_pixels(d.cursor_trail_history_from[0], dims);
    float4 to = rect_pixels(d.cursor_trail_history_to[0], dims);
    float4 fr = lerp(from, to, u);

    float2 front_center = float2(fr.x + fr.y, fr.z + fr.w) * 0.5;
    float2 cursor_center = float2(to.x + to.y, to.z + to.w) * 0.5;
    float2 half_size = float2(to.y - to.x, to.w - to.z) * 0.5;
    if (box_sdf(px - (front_center + cursor_center) * 0.5, half_size + abs(cursor_center - front_center) * 0.5) > 1.5) return color;

    float inside = 1.0 - smoothstep(-1.5, 1.5, swept_sdf(px, front_center, cursor_center, half_size));
    float outside_cursor = smoothstep(-1.5, 1.5, box_sdf(px - cursor_center, half_size));
    float alpha = saturate(OPACITY) * d.cursor_color.a * (1.0 - front) * inside * outside_cursor;
    if (alpha <= 0.0) return color;
    float lo = min(luminance(d.cursor_color.rgb), luminance(d.background.rgb));
    float hi = max(luminance(d.cursor_color.rgb), luminance(d.background.rgb));
    float3 block = lerp(d.foreground.rgb, d.cursor_color.rgb, smoothstep(2.0, 3.0, (hi + 0.05) / (lo + 0.05)));
    return float4(lerp(color.rgb, block, alpha), color.a);
}
