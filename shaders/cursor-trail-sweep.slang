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

    float x0 = min(fr.x, to.x), x1 = max(fr.y, to.y);
    float y0 = min(fr.z, to.z), y1 = max(fr.w, to.w);
    float2 db = abs(px - float2((x0 + x1) * 0.5, (y0 + y1) * 0.5)) - float2(x1 - x0, y1 - y0) * 0.5;
    float sdf = length(max(db, float2(0.0))) + min(max(db.x, db.y), 0.0);
    float inside = 1.0 - smoothstep(-1.5, 1.5, sdf);
    if (inside <= 0.0) return color;

    float2 dc = abs(px - float2((to.x + to.y) * 0.5, (to.z + to.w) * 0.5)) - float2(to.y - to.x, to.w - to.z) * 0.5;
    float sdfc = length(max(dc, float2(0.0))) + min(max(dc.x, dc.y), 0.0);
    float alpha = saturate(OPACITY) * d.cursor_color.a * (1.0 - front) * inside * (1.0 - (1.0 - smoothstep(-1.5, 1.5, sdfc)));
    if (alpha <= 0.0) return color;
    float lo = min(luminance(d.cursor_color.rgb), luminance(d.background.rgb));
    float hi = max(luminance(d.cursor_color.rgb), luminance(d.background.rgb));
    float3 block = lerp(d.foreground.rgb, d.cursor_color.rgb, smoothstep(2.0, 3.0, (hi + 0.05) / (lo + 0.05)));
    return float4(lerp(color.rgb, block, alpha), color.a);
}
