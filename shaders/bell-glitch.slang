#language slang 2026
// Copyright (C) 2026 kitty-shaders contributors
// Distributed under terms of the GPLv3 license.
//
// Name: bell-glitch
// Look: The bell pane briefly splits into red and cyan text layers that jitter and fade, on top of kitty's own visual bell flash.
// Requires: visual_bell_duration 0.5
// Option: OFFSET_PX (float, default 6.0): maximum horizontal offset of each color layer in pixels
// Option: BAND_HEIGHT_PX (float, default 24.0): height of the horizontal jitter bands in pixels
// Option: JITTER_STEPS (int, default 14): number of jitter changes during the animation
// Option: STRENGTH (float, default 0.9): blend strength of the split color layers from zero to one
// Source: Original design
import kitty_custom_shader_types;

static const float OFFSET_PX = 6.0;
static const float BAND_HEIGHT_PX = 24.0;
static const int JITTER_STEPS = 14;
static const float STRENGTH = 0.9;

static float4
straight(float4 premultiplied) {
    return float4(premultiplied.rgb / max(premultiplied.a, 1e-4), premultiplied.a);
}

public float4
fragment_main(float4 color, KittyTextures t, KittyCustomShaderData d) {
    float4 pane = d.bell_window_geometry;
    if (any(pane.zw <= 0.0) || any(t.pos < pane.xy) || any(t.pos >= pane.xy + pane.zw)) return color;

    float fade = 1.0 - smoothstep(0.15, 0.9, t.animation_progress);
    float strength = saturate(STRENGTH) * fade;
    if (strength <= 0.0) return color;

    float2 pixel_size = 1.0 / float2(d.viewport_size_pixels);
    float band = floor((t.pos.y - pane.y) / (pixel_size.y * max(BAND_HEIGHT_PX, 1.0)));
    float tick = floor(t.animation_progress * float(max(JITTER_STEPS, 1)));
    float direction = fmod(band + tick, 2.0) < 1.0 ? 1.0 : -1.0;
    float jitter = direction * (0.7 + 0.3 * sin(band * 2.3 + tick * 3.1));
    float2 offset = float2(OFFSET_PX * jitter * fade * pixel_size.x, 0.0);

    // Keep filtered samples half a pixel inside the pane so adjacent panes cannot bleed in.
    float2 lower = pane.xy + 0.5 * pixel_size;
    float2 upper = max(lower, pane.xy + pane.zw - 0.5 * pixel_size);
    float4 red = straight(t.backbuffer.Sample(clamp(t.pos + offset, lower, upper)));
    float4 cyan = straight(t.backbuffer.Sample(clamp(t.pos - offset, lower, upper)));
    float3 split = float3(red.r, cyan.g, cyan.b);
    return float4(lerp(color.rgb, split, strength), color.a);
}
