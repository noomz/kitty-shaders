#language slang 2026
// Copyright (C) 2026 kitty-shaders contributors
// Distributed under terms of the GPLv3 license.
//
// Name: focus-vignette
// Look: Unfocused panes dim and the focused pane gets a soft vignette, eased as focus moves.
// Option: INACTIVE_DIM (float, default 0.45): brightness kept on unfocused panes
// Option: VIGNETTE_STRENGTH (float, default 0.4): how far the focused pane's edges darken
// Option: VIGNETTE_INNER (float, default 0.35): fraction of the pane that stays clear of the vignette
// Source: Original design

import kitty_custom_shader_types;

// One shader, five passes, selected with PASS. Only the last pass multiplies
// the kitty frame, so the dim cannot stack during the ease.
//
//   0 clears texture a.
//   1 runs only after window-focus-in and writes the ease weight into a.
//   2 copies persist (the previous focused rect) into b.
//   3 writes persist: the current rect when idle, the previous rect while the
//     ease is running, so the crossfade has a stable "from".
//   4 draws. Idle, it applies the current rect. During the ease, it blends
//     the factor for the rect in persist into the factor for the current rect.
//
// The pipeline premultiplies every pass's output. A rect is stored as
// (min x, min y, max x, max y) and comes back as rgb * max y, so a reader
// divides rgb by alpha. Alpha 1 on the flag passes keeps those values intact.

static const int PASS = 0;
static const float INACTIVE_DIM = 0.45;
static const float VIGNETTE_STRENGTH = 0.4;
static const float VIGNETTE_INNER = 0.35;

float4
current_rect(KittyCustomShaderData d) {
    float4 g = d.active_window_geometry;
    if (g.z <= 0.0 || g.w <= 0.0) return float4(0.0);
    float2 minCorner = g.xy - d.active_window_padding.xy;
    float2 maxCorner = float2(g.x + g.z, g.y + g.w) + d.active_window_padding.zw;
    return saturate(float4(minCorner, maxCorner));
}

float4
straight_rect(float4 stored) {
    if (stored.a <= 0.0001) return float4(0.0);
    return float4(stored.rgb / stored.a, stored.a);
}

bool
rect_ok(float4 rect) {
    // persist is uninitialized until the first idle frame writes it.
    return rect.x >= 0.0 && rect.y >= 0.0 && rect.z <= 1.0 && rect.w <= 1.0
        && rect.z > rect.x && rect.w > rect.y;
}

float
factor_for_rect(float2 uv, float4 rect, KittyCustomShaderData d) {
    float4 area = d.central_area;
    if (any(uv < area.xy) || any(uv > area.xy + area.zw)) return 1.0;
    if (rect.z <= rect.x || rect.w <= rect.y) return 1.0;

    float dim = clamp(INACTIVE_DIM, 0.05, 1.0);
    if (!(all(uv >= rect.xy) && all(uv <= rect.zw))) return dim;

    float2 halfExtent = max((rect.zw - rect.xy) * 0.5, float2(0.0001));
    float radius = length((uv - (rect.xy + rect.zw) * 0.5) / halfExtent);
    float inner = clamp(VIGNETTE_INNER, 0.0, 0.9);
    float edge = clamp(1.0 - VIGNETTE_STRENGTH, 0.05, 1.0);
    return lerp(1.0, edge, smoothstep(inner, 1.15, radius));
}

public float4
fragment_main(float4 color, KittyTextures t, KittyCustomShaderData d) {
    if (PASS == 0) return float4(0.0, 0.0, 0.0, 1.0);
    if (PASS == 1) return float4(saturate(t.animation_progress), 1.0, 0.0, 1.0);
    if (PASS == 2) return straight_rect(t.persist.Sample(t.pos));

    float4 flag = t.a.Sample(t.pos);
    float4 now = current_rect(d);
    if (PASS == 3) {
        // Keep the previous rect until the ease has arrived, then record this one.
        float4 held = straight_rect(t.b.Sample(t.pos));
        if (flag.g >= 0.5 && flag.r < 0.999 && rect_ok(held)) return held;
        return now;
    }

    float next = factor_for_rect(t.pos, now, d);
    if (flag.g < 0.5) return float4(color.rgb * next, color.a);
    float4 held = straight_rect(t.persist.Sample(t.pos));
    float prev = rect_ok(held) ? factor_for_rect(t.pos, held, d) : next;
    return float4(color.rgb * lerp(prev, next, saturate(flag.r)), color.a);
}
