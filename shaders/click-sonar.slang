#language slang 2026
// Copyright (C) 2026 kitty-shaders contributors
// Distributed under terms of the GPLv3 license.
//
// Name: click-sonar
// Look: A thin sonar ring ripples out from each mouse click and fades away.
// Option: RING_RADIUS (float, default 100.0): how far the ring expands, in pixels
// Option: RING_WIDTH (float, default 8.0): thickness of the ring, in pixels
// Option: AMPLITUDE (float, default 0.8): how strongly the ring tints the pixels it crosses
// Source: Original design
import kitty_custom_shader_types;

// A thin ring that expands from the last left-click, tinting the pixels it
// crosses toward the mid-point between the background and foreground colors.
// That mid-tone keeps the ring visible on both dark and light schemes, and
// fades to nothing before the group stops at 700 ms.

static const float RING_RADIUS = 100.0;
static const float RING_WIDTH = 8.0;
static const float AMPLITUDE = 0.8;

public float4
fragment_main(float4 color, KittyTextures t, KittyCustomShaderData d) {
    float2 pixelDims = float2(d.viewport_size_pixels) * t.viewport.zw;
    float aspect = pixelDims.x / max(pixelDims.y, 1.0);

    // d.mouse_pos.zw is the UV position of the last left-button press (y=0 at bottom).
    float2 delta = (t.pos - d.mouse_pos.zw) * float2(aspect, 1.0);
    float dist = length(delta);

    // Convert the pixel-sized options to aspect-corrected UV units.
    float radius = t.animation_progress * RING_RADIUS / pixelDims.y;
    float width = max(RING_WIDTH / pixelDims.y, 1e-4);

    float on_ring = 1.0 - saturate(abs(dist - radius) / width);
    float k = AMPLITUDE * on_ring * (1.0 - t.animation_progress);
    if (k <= 0.004) return color;

    // Mid-tone between the scheme's background and foreground (linear RGB).
    float3 ring = (d.background.rgb + d.foreground.rgb) * 0.5;
    float3 out = color.rgb + (ring - color.rgb) * k;
    return float4(out, color.a);
}
