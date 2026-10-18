#language slang 2026
// Copyright (C) 2026 kitty-shaders contributors
// Distributed under terms of the GPLv3 license.
//
// Name: phosphor
// Look: Text that scrolls or changes leaves faint green ghost copies that fade out like an old phosphor screen, cursor included.
// Requires: cursor_blink_interval 0
// Option: FADE_MS (int, default 600): how long a ghost takes to fade out
// Option: GHOST_STRENGTH (float, default 0.5): how strongly the ghost tints the screen
// Source: Original design

import kitty_custom_shader_types;

static const int FADE_MS = 600;
static const float GHOST_STRENGTH = 0.5;

static const float3 PHOSPHOR_ON_DARK = float3(0.05, 0.9, 0.2);
static const float3 PHOSPHOR_ON_LIGHT = float3(0.0, 0.2, 0.04);
static const float INK_GAIN = 4.0;

float
ink_at(KittyTextures t, KittyCustomShaderData d, float2 pos) {
    float4 sample = t.backbuffer.Sample(pos);
    float3 straight = sample.rgb / max(sample.a, 0.0001);
    return saturate(distance(straight, d.background.rgb) * INK_GAIN);
}

// Each group sets PASS, so the shader works at any position in a chained pipeline.
static const int PASS = 2;
static const int PASS_ACCUMULATE = 0;
static const int PASS_COPY = 1;

float4
accumulate(KittyTextures t, KittyCustomShaderData d) {
    float dt = min(d.time_since_last_render, 0.25);
    float fade = dt * 1000.0 / max(float(FADE_MS), 1.0);
    float ghost = max(t.persist.Sample(t.pos).r - fade, 0.0);
    return float4(max(ghost, ink_at(t, d, t.pos)), 0, 0, 1);
}

float4
composite(float4 color, KittyTextures t, KittyCustomShaderData d) {
    float ghost = t.persist.Sample(t.pos).r;
    float behind_text = saturate(ghost - ink_at(t, d, t.pos));
    float background_luminance = dot(d.background.rgb, float3(0.2126, 0.7152, 0.0722));
    float3 tint = lerp(PHOSPHOR_ON_DARK, PHOSPHOR_ON_LIGHT, smoothstep(0.1, 0.3, background_luminance));
    return float4(lerp(color.rgb, tint, behind_text * saturate(GHOST_STRENGTH)), color.a);
}

public float4
fragment_main(float4 color, KittyTextures t, KittyCustomShaderData d) {
    if (PASS == PASS_ACCUMULATE) {
        return accumulate(t, d);
    }
    if (PASS == PASS_COPY) {
        return t.a.Sample(t.pos);
    }
    return composite(color, t, d);
}
