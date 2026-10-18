#language slang 2026
// Copyright (C) 2026 kitty-shaders contributors
// Distributed under terms of the GPLv3 license.
//
// Name: cursor-trail-sparks
// Look: Orange sparks spray from the moving cursor and fall with gravity, leaving brief afterglows.
// Requires: cursor_trail 1
// Option: SPARK_COUNT (int, default 24): maximum sparks per move, limited to 6 through 64
// Option: LIFETIME (float, default 0.65): spark lifetime in seconds, limited to 0.05 through 0.8
// Option: SPEED (float, default 8.0): launch speed in cursor heights per second
// Option: GRAVITY (float, default 28.0): downward acceleration in cursor heights per second squared
// Option: SPARK_SIZE (float, default 0.14): spark radius as a fraction of cursor height
// Option: AFTERGLOW_MS (float, default 65.0): afterglow decay time in milliseconds, limited to 1 through 80
// Option: OPACITY (float, default 0.9): spark opacity from zero to one
// Option: SPARK_COLOR (float3, default float3(1.0, 0.18, 0.015)): spark color in linear RGB
// Source: Original design
import kitty_custom_shader_types;

static const int SPARK_COUNT = 24;
static const float LIFETIME = 0.65;
static const float SPEED = 8.0;
static const float GRAVITY = 28.0;
static const float SPARK_SIZE = 0.14;
static const float AFTERGLOW_MS = 65.0;
static const float OPACITY = 0.9;
static const float3 SPARK_COLOR = float3(1.0, 0.18, 0.015);

// Each group sets PASS, so the shader works at any position in a chained pipeline.
static const int PASS = 2;
static const int PASS_SIMULATE = 0;
static const int PASS_COPY = 1;
static const float CLEAR_HISTORY_AT = 0.92;

static float2
cursor_center(float4 edges, float2 dimensions) {
    return float2(edges.x + edges.y, edges.z + edges.w) * 0.5 * dimensions;
}

static float
spark_coverage(float2 px, float2 dimensions, KittyCustomShaderData d) {
    float coverage = 0.0;
    float lifetime = clamp(LIFETIME, 0.05, 0.8);
    for (int move = 0; move < 8; move++) {
        float age = d.cursor_trail_history_age[move / 4][move % 4];
        if (age < 0.0 || age >= lifetime + 0.08) break;

        float4 edges = d.cursor_trail_history_to[move];
        float2 from = cursor_center(d.cursor_trail_history_from[move], dimensions);
        float2 to = cursor_center(edges, dimensions);
        float scale = max(max(abs(edges.y - edges.x) * dimensions.x,
                              abs(edges.z - edges.w) * dimensions.y), 1.0);
        float speed = max(SPEED, 0.0) * scale;
        float gravity = max(GRAVITY, 0.0) * scale;
        float radius = max(SPARK_SIZE * scale, 0.9);
        float2 reach = float2(speed * lifetime + radius + 1.0,
                             speed * lifetime + 0.5 * gravity * lifetime * lifetime + radius + 1.0);
        if (any(px < min(from, to) - reach) || any(px > max(from, to) + reach)) continue;

        int count = clamp(int(ceil(length(to - from) * 2.0 / scale)), 6, clamp(SPARK_COUNT, 6, 64));
        float seed = dot(from + to * 1.37, float2(0.013, 0.071));
        for (int spark = 0; spark < count; spark++) {
            float3 random = frac(sin(float(spark) * float3(17.13, 43.71, 91.17) + seed)
                                 * float3(43758.5453, 22578.1459, 19642.3491));
            float along = (float(spark) + 0.2 + 0.6 * random.x) / float(count);
            float elapsed = age - along * 0.08;
            float life = lifetime * lerp(0.7, 1.0, random.z);
            if (elapsed < 0.0 || elapsed >= life) continue;

            float lift = frac(random.x * 13.7 + random.y * 5.3 + random.z * 2.9);
            float2 velocity = float2(random.y * 2.0 - 1.0, 0.2 + 0.8 * lift) * speed * lerp(0.45, 1.0, random.z);
            float2 position = lerp(from, to, along) + velocity * elapsed;
            position.y -= 0.5 * gravity * elapsed * elapsed;
            float fade = 1.0 - smoothstep(life * 0.35, life, elapsed);
            float disc = saturate(radius + 0.5 - length(px - position));
            coverage = max(coverage, disc * fade);
        }
    }
    return coverage;
}

public float4
fragment_main(float4 color, KittyTextures t, KittyCustomShaderData d) {
    if (PASS == PASS_SIMULATE) {
        float age = d.cursor_trail_history_age[0].x;
        if (age < 0.0 || age >= CLEAR_HISTORY_AT || t.animation_progress >= CLEAR_HISTORY_AT) return float4(0.0);
        float2 dimensions = float2(d.viewport_size_pixels);
        float fresh = spark_coverage(t.pos * dimensions, dimensions, d);
        float decay = exp(-d.time_since_last_render * 1000.0 / clamp(AFTERGLOW_MS, 1.0, 80.0));
        float history = t.persist.Sample(t.pos).a * decay;
        float coverage = max(fresh, history);
        if (coverage < 1.0 / 255.0) coverage = 0.0;
        return float4(0.0, 0.0, 0.0, coverage);
    }
    if (PASS == PASS_COPY) return t.a.Sample(t.pos);
    float opacity = saturate(t.persist.Sample(t.pos).a * OPACITY);
    return float4(lerp(color.rgb, SPARK_COLOR, opacity), color.a);
}
