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

static const float STRENGTH = 0.35;

static const int HUE_SECONDS = 240;

static const float LIGHTNESS = 0.1;

static const float SPAN = 0.12;

static const float3 PALETTE_D = float3(0.0, 1.0 / 3.0, 2.0 / 3.0);
static const float TAU = 6.28318530718;

float3
palette(float phase) {
    return float3(0.5) + float3(0.5) * cos(TAU * (phase + PALETTE_D));
}

public float4
fragment_main(float4 color, KittyTextures t, KittyCustomShaderData d) {
    int period = max(HUE_SECONDS, 1);
    float phase = d.wrapped_time(uint(period)) / float(period);
    float3 tint = palette(phase + (1.0 - t.pos.y) * SPAN) * LIGHTNESS;
    return float4(lerp(color.rgb, tint, saturate(STRENGTH)), color.a);
}
