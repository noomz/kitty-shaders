#language slang 2026
// Copyright (C) 2026 kitty-shaders contributors
// Distributed under terms of the GPLv3 license.
//
// Name: bell-shake
// Look: The pane that rang the bell flashes an amber border and shakes sideways for half a second, on top of kitty's own visual bell flash.
// Requires: visual_bell_duration 0.5
// Option: SHAKE_PX (float, default 10.0): peak sideways shake of the pane content in pixels
// Option: SHAKE_CYCLES (float, default 4.0): number of back-and-forth swings during the effect
// Option: BORDER_PX (float, default 4.0): width of the amber border in pixels
// Option: BORDER_ALPHA (float, default 0.9): peak opacity of the amber border
// Source: Original design

import kitty_custom_shader_types;

static const float SHAKE_PX = 10.0;
static const float SHAKE_CYCLES = 4.0;
static const float BORDER_PX = 4.0;
static const float BORDER_ALPHA = 0.9;
static const float3 AMBER_LINEAR = float3(1.0, 0.52, 0.0);

public float4
fragment_main(float4 color, KittyTextures t, KittyCustomShaderData d) {
    float4 g = d.bell_window_geometry;
    if (g.z <= 0.0 || g.w <= 0.0) return color;
    float2 lo = g.xy;
    float2 hi = g.xy + g.zw;
    if (any(t.pos < lo) || any(t.pos > hi)) return color;

    float2 px = float2(d.viewport_size_pixels) * t.viewport.zw;
    float fade = 1.0 - t.animation_progress;

    float shake = sin(t.animation_progress * SHAKE_CYCLES * 6.28318530718) * fade * SHAKE_PX / px.x;
    float2 src = float2(clamp(t.pos.x - shake, lo.x, hi.x), t.pos.y);
    float4 sample = t.backbuffer.Sample(src);
    float4 result = float4(sample.rgb / max(sample.a, 1e-4), sample.a);

    float2 edge = min(t.pos - lo, hi - t.pos) * px;
    float nearest = min(edge.x, edge.y);
    float border = 1.0 - smoothstep(BORDER_PX - 1.0, BORDER_PX, nearest);
    result.rgb = lerp(result.rgb, AMBER_LINEAR, border * BORDER_ALPHA * fade);
    return result;
}
