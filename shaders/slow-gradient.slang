#language slang 2026
// Copyright (C) 2026 kitty-shaders contributors
// Distributed under terms of the GPLv3 license.
//
// Name: slow-gradient
// Look: A faint tint on the empty background, dark on dark schemes and light on light ones, whose hue drifts slowly through the color wheel over minutes.
// Option: STRENGTH (float, default 0.35): how strongly the tint colors the empty background
// Option: HUE_SECONDS (int, default 240): seconds for one full trip through the hues
// Option: LIGHTNESS (float, default 0.1): how far the tint departs from black on dark schemes or white on light ones, scaled up 4.5 times on light schemes, where values above 0.13 add nothing
// Option: SPAN (float, default 0.12): fraction of the hue wheel spanned from top of screen to bottom
// Source: Original design

import kitty_custom_shader_types;

static const float STRENGTH = 0.35;

static const int HUE_SECONDS = 240;

static const float LIGHTNESS = 0.1;

static const float SPAN = 0.12;

static const float3 PALETTE_D = float3(0.0, 1.0 / 3.0, 2.0 / 3.0);
static const float TAU = 6.28318530718;
// Linear steps near white look about 5 times smaller than near black, so the light tint's departure from white is scaled up and built in sRGB.
static const float LIGHT_SCALE = 4.5;

float3
palette(float phase) {
    return float3(0.5) + float3(0.5) * cos(TAU * (phase + PALETTE_D));
}

public float4
fragment_main(float4 color, KittyTextures t, KittyCustomShaderData d) {
    int period = max(HUE_SECONDS, 1);
    float phase = d.wrapped_time(uint(period)) / float(period);
    float3 hue = palette(phase + (1.0 - t.pos.y) * SPAN);
    float bg_luma = dot(d.background.rgb, float3(0.2126, 0.7152, 0.0722));
    float3 tint = lerp(hue * LIGHTNESS, pow(1.0 - (1.0 - hue) * min(LIGHTNESS * LIGHT_SCALE, 0.6), float3(2.2)), smoothstep(0.1, 0.3, bg_luma));
    float3 diff = abs(color.rgb - d.background.rgb);
    float bgness = 1.0 - smoothstep(0.0, 0.12, max(diff.r, max(diff.g, diff.b)));
    return float4(lerp(color.rgb, tint, saturate(STRENGTH) * bgness), color.a);
}
