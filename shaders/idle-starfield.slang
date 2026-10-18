#language slang 2026
// Copyright (C) 2026 kitty-shaders contributors
// Distributed under terms of the GPLv3 license.
//
// Name: idle-starfield
// Look: Idle text fades into white stars racing outward across a dark field.
// Requires: cursor_stop_blinking_after 15
// Requires: cursor_blink_interval 0.5
// Option: FADE_MS (int, default 700): milliseconds for text to fade away
// Option: SPEED (float, default 0.3): star flight cycles per second, clamped to 0.01 through 2
// Option: STAR_SIZE (float, default 1.2): star radius in pixels, clamped to 0.5 through 4
// Option: STREAK_LENGTH (float, default 0.15): radial trail fraction, clamped to 0 through 0.4
// Source: Original design
import kitty_custom_shader_types;

static const int FADE_MS = 700;
static const float SPEED = 0.3;
static const float STAR_SIZE = 1.2;
static const float STREAK_LENGTH = 0.15;

static float3
star_random(uint seed) {
    seed ^= seed >> 16;
    seed *= 0x7feb352du;
    seed ^= seed >> 15;
    seed *= 0x846ca68bu;
    seed ^= seed >> 16;
    return float3(seed & 1023u, (seed >> 10) & 1023u, (seed >> 20) & 1023u) / 1024.0;
}

public float4
fragment_main(float4 color, KittyTextures t, KittyCustomShaderData d) {
    float fade = saturate(t.animation_progress * 3600000.0 / max(float(FADE_MS), 1.0));
    float elapsed = t.animation_progress * 3600.0;
    float2 pixel_size = float2(d.viewport_size_pixels);
    float2 position = (t.pos - 0.5) * pixel_size;
    float radius = length(position);
    float sector = (atan2(position.y, position.x) / 6.28318530718 + 0.5) * 96.0;
    int lane = int(floor(sector));
    float lane_fraction = frac(sector);
    float star_size = clamp(STAR_SIZE, 0.5, 4.0);
    float trail_fraction = clamp(STREAK_LENGTH, 0.0, 0.4);
    float near_radius = max(24.0, star_size * 24.0) / (1.0 - trail_fraction);
    float far_radius = max((length(pixel_size) * 0.5 + star_size + 1.0) / (1.0 - trail_fraction), near_radius * 2.0);
    float depth_range = log2(far_radius / near_radius);
    float flight = elapsed * clamp(SPEED, 0.01, 2.0);
    float stars = 0.0;

    for (int neighbor = -1; neighbor <= 1; neighbor++) {
        int wrapped_lane = (lane + neighbor + 96) % 96;
        for (int depth = 0; depth < 3; depth++) {
            float3 random = star_random(uint(wrapped_lane * 3 + depth + 1));
            float phase = frac(flight + random.y);
            float head = near_radius * exp2(phase * depth_range);
            float tail = head * (1.0 - trail_fraction);
            float angular_distance = (float(neighbor) + random.x - lane_fraction) * (6.28318530718 / 96.0);
            float across = radius * angular_distance;
            float beyond = max(max(tail - radius, radius - head), 0.0);
            float distance = length(float2(across, beyond));
            float width = star_size * lerp(0.45, 1.0, phase);
            float coverage = saturate(width + 0.5 - distance);
            float taper = lerp(0.15, 1.0, saturate((radius - tail + width) / max(head - tail, width)));
            float brightness = lerp(0.6, 1.0, random.z) * saturate(phase * 12.0);
            stars = max(stars, coverage * taper * brightness);
        }
    }

    return float4(lerp(color.rgb, float3(stars), fade), color.a);
}
