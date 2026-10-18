#language slang 2026
// Copyright (C) 2026 kitty-shaders contributors
// Distributed under terms of the GPLv3 license.
//
// Name: vhs
// Look: Red and cyan fringes bleed beside glyphs beneath a rolling tracking band and occasional picture jumps.
// Option: CHROMA_PX (float, default 1.5): horizontal separation of red and cyan in pixels
// Option: CHROMA_STRENGTH (float, default 0.7): blend of separated channels with the original text
// Option: TRACKING_WIDTH (float, default 0.08): tracking band width as a fraction of screen height
// Option: TRACKING_SPEED (float, default 0.12): downward tracking band travel in screen heights per second
// Option: TRACKING_PX (float, default 3.0): horizontal tracking distortion in pixels
// Option: TRACKING_STRENGTH (float, default 0.08): tracking band contrast on light and dark backgrounds
// Option: JUMP_PX (float, default 5.0): vertical picture jump height in pixels
// Option: JUMP_INTERVAL (int, default 8): seconds between picture jumps
// Option: JUMP_DURATION (float, default 0.15): picture jump duration in seconds
// Source: Ideas from Microsoft Terminal Retro.hlsl (MIT)
import kitty_custom_shader_types;

static const float CHROMA_PX = 1.5;
static const float CHROMA_STRENGTH = 0.7;
static const float TRACKING_WIDTH = 0.08;
static const float TRACKING_SPEED = 0.12;
static const float TRACKING_PX = 3.0;
static const float TRACKING_STRENGTH = 0.08;
static const float JUMP_PX = 5.0;
static const int JUMP_INTERVAL = 8;
static const float JUMP_DURATION = 0.15;

static float
tracking_band(float y, KittyCustomShaderData d) {
    float distance = abs(frac(y + d.wrapped_time(3600u) * TRACKING_SPEED) - 0.5);
    float width = max(TRACKING_WIDTH, 0.0001);
    return 1.0 - smoothstep(width * 0.25, width * 0.5, distance);
}

static float2
distorted_pos(float2 pos, KittyCustomShaderData d) {
    float2 pixels = float2(d.viewport_size_pixels);
    float time = d.wrapped_time(3600u);
    float phase = d.wrapped_time(uint(max(JUMP_INTERVAL, 1)));
    float jump = saturate(1.0 - abs(2.0 * phase / max(JUMP_DURATION, 0.001) - 1.0));
    float tracking = tracking_band(pos.y, d);
    float horizontal = TRACKING_PX * tracking * sin(pos.y * pixels.y * 0.12 + time * 20.0);
    return pos + float2(horizontal, JUMP_PX * jump) / pixels;
}

public float4
fragment_main(float4 color, KittyTextures t, KittyCustomShaderData d) {
    float2 uv = distorted_pos(t.pos, d);
    float2 separation = float2(CHROMA_PX / float(d.viewport_size_pixels.x), 0.0);
    float4 center = t.backbuffer.Sample(uv);
    float4 red = t.backbuffer.Sample(uv + separation);
    float4 cyan = t.backbuffer.Sample(uv - separation);

    // Texture samples are premultiplied; kitty expects straight RGB from a fragment.
    float3 original = center.rgb / max(center.a, 0.0001);
    float3 split = float3(red.r / max(red.a, 0.0001), cyan.gb / max(cyan.a, 0.0001));
    float3 rgb = lerp(original, split, saturate(CHROMA_STRENGTH));
    float band = tracking_band(t.pos.y, d) * saturate(TRACKING_STRENGTH);
    rgb = lerp(rgb, 1.0 - rgb, band);
    return float4(saturate(rgb), center.a);
}
