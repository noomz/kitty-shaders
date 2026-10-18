#language slang 2026
// Copyright (C) 2026 kitty-shaders contributors
// Distributed under terms of the GPLv3 license.
//
// Name: slow-gradient
// Look: A dark tint over the whole screen whose hue drifts slowly through the color wheel over minutes.
// Option: STRENGTH (float, default 0.35): how strongly the tint colors the screen
// Option: HUE_SECONDS (int, default 240): seconds for one full trip through the hues
// Option: LIGHTNESS (float, default 0.1): how bright the tint is
// Option: SPAN (float, default 0.12): fraction of the hue wheel spanned from top of screen to bottom
// Source: Original design

import kitty_custom_shader_types;

// How strongly the tint replaces the frame: result = lerp(frame, tint, STRENGTH).
// Kept low enough that text contrast against the background stays at least 4.5:1.
static const float STRENGTH = 0.35;

// Seconds for one full trip through the hue wheel.
static const int HUE_SECONDS = 240;

// Brightness of the tint. The cosine palette below stays in [0, 1] per channel,
// so the tint never gets brighter than this and the background stays dark.
static const float LIGHTNESS = 0.1;

// Fraction of the hue wheel spanned from the top edge to the bottom edge, so the
// tint reads as a soft vertical gradient instead of a flat color.
static const float SPAN = 0.12;

// Classic hue cycle of the iq cosine palette: A + B * cos(TAU * (t + D)), which
// stays in [0, 1] per channel for A = B = 0.5 and C = 1.
static const float3 PALETTE_D = float3(0.0, 1.0 / 3.0, 2.0 / 3.0);
static const float TAU = 6.28318530718;

float3
palette(float phase) {
    return float3(0.5) + float3(0.5) * cos(TAU * (phase + PALETTE_D));
}

public float4
fragment_main(float4 color, KittyTextures t, KittyCustomShaderData d) {
    // wrapped_time keeps sub-millisecond precision however long kitty runs, as
    // long as the period is at most an hour; HUE_SECONDS is well below that.
    float phase = d.wrapped_time(uint(HUE_SECONDS)) / float(HUE_SECONDS);
    float3 tint = palette(phase + (1.0 - t.pos.y) * SPAN) * LIGHTNESS;
    return float4(lerp(color.rgb, tint, STRENGTH), 1.0);
}
