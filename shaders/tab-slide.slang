#language slang 2026
// Copyright (C) 2026 kitty-shaders contributors
// Distributed under terms of the GPLv3 license.
//
// Name: tab-slide
// Look: The new tab slides over the old tab away from the tab bar with a straight seam.
// Option: EASE_POWER (float, default 2.0): ease-out strength, with 1.0 giving constant speed
// Source: Original design

import kitty_custom_shader_types;

static const float EASE_POWER = 2.0;
// Each group sets PASS, so the shader works at any position in a chained pipeline.
static const int PASS = 2;
static const int PASS_CAPTURE = 0;
static const int PASS_COPY = 2;

static float4
straight(float4 premultiplied) {
    return float4(premultiplied.rgb / max(premultiplied.a, 1e-4), premultiplied.a);
}

public float4
fragment_main(float4 color, KittyTextures t, KittyCustomShaderData d) {
    if (PASS == PASS_CAPTURE) return color;
    if (PASS == PASS_COPY) return straight(t.a.Sample(t.pos));

    float4 ca = d.central_area;
    if (ca.z <= 0.0 || ca.w <= 0.0 || d.frame_counter == 0) return color;
    if (any(t.pos < ca.xy) || any(t.pos >= ca.xy + ca.zw)) return color;

    float gap_left = ca.x;
    float gap_right = 1.0 - ca.x - ca.z;
    float gap_bottom = ca.y;
    float gap_top = 1.0 - ca.y - ca.w;
    float max_gap = max(max(gap_left, gap_right), max(gap_bottom, gap_top));

    float2 travel;
    float position;
    if (max_gap == gap_top) {
        travel = float2(0.0, -ca.w);
        position = (ca.y + ca.w - t.pos.y) / ca.w;
    } else if (max_gap == gap_bottom) {
        travel = float2(0.0, ca.w);
        position = (t.pos.y - ca.y) / ca.w;
    } else if (max_gap == gap_left) {
        travel = float2(ca.z, 0.0);
        position = (t.pos.x - ca.x) / ca.z;
    } else {
        travel = float2(-ca.z, 0.0);
        position = (ca.x + ca.z - t.pos.x) / ca.z;
    }

    float progress = 1.0 - pow(1.0 - saturate(t.animation_progress), max(EASE_POWER, 0.01));
    if (position < progress) {
        float2 source = t.pos + travel * (1.0 - progress);
        float2 half_texel = 0.5 / float2(d.viewport_size_pixels);
        source = clamp(source, ca.xy + half_texel, ca.xy + ca.zw - half_texel);
        return straight(t.backbuffer.Sample(source));
    }
    return straight(t.persist.Sample(t.pos));
}
