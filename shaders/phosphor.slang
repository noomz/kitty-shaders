#language slang 2026
// Copyright (C) 2026 kitty-shaders contributors
// Distributed under terms of the GPLv3 license.
//
// Name: phosphor
// Look: Scrolling text leaves faint green ghost copies that fade out like an old phosphor screen.
// Option: FADE_MS (int, default 600): how long a ghost takes to fade out
// Option: GHOST_STRENGTH (float, default 0.4): how strongly the ghost tints the screen
// Source: Original design

import kitty_custom_shader_types;

static const int FADE_MS = 600;
static const float GHOST_STRENGTH = 0.4;

static const float3 PHOSPHOR = float3(0.05, 0.9, 0.2);
static const float INK_GAIN = 4.0;

float
ink_at(KittyTextures t, KittyCustomShaderData d, float2 pos) {
    return saturate(distance(t.backbuffer.Sample(pos).rgb, d.background.rgb) * INK_GAIN);
}

static const int PASS_ACCUMULATE = 0;
static const int PASS_COPY = 1;

float4
accumulate(KittyTextures t, KittyCustomShaderData d) {
    float dt = min(d.time_since_last_render, 0.25);
    float fade = dt * 1000.0 / float(FADE_MS);
    float ghost = max(t.persist.Sample(t.pos).r - fade, 0.0);
    return float4(max(ghost, ink_at(t, d, t.pos)), 0, 0, 1);
}

float4
composite(float4 color, KittyTextures t, KittyCustomShaderData d) {
    float ghost = t.persist.Sample(t.pos).r;
    float behind_text = saturate(ghost - ink_at(t, d, t.pos));
    return float4(lerp(color.rgb, PHOSPHOR, behind_text * GHOST_STRENGTH), color.a);
}

public float4
fragment_main(float4 color, KittyTextures t, KittyCustomShaderData d) {
    if (t.group == PASS_ACCUMULATE) {
        return accumulate(t, d);
    }
    if (t.group == PASS_COPY) {
        return t.a.Sample(t.pos);
    }
    return composite(color, t, d);
}
