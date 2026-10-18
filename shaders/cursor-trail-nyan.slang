#language slang 2026
// Copyright (C) 2026 kitty-shaders contributors
// Distributed under terms of the GPLv3 license.
//
// Name: cursor-trail-nyan
// Look: Six rainbow bands stream behind the cursor along its jump, wiggle in two-frame steps and pull into the cursor.
// Requires: cursor_trail 1
// Option: LIFETIME_MS (int, default 500): how long a ribbon takes to pull into the cursor and vanish
// Option: BAND_WIDTH (float, default 1.0): total ribbon width in cursor heights
// Option: STEP_WIGGLE (float, default 0.1): size of the two-frame step wiggle in cursor heights, 0 for none
// Option: SINE_WIGGLE (float, default 0.0): size of a smooth sine wiggle in cursor heights, 0 for none
// Option: TAPER (float, default 0.0): how much the ribbon thins toward its tail, 0 to 1
// Option: HUE_CYCLE (float, default 0.0): hue rotations per second, 0 keeps the six fixed colors
// Option: STARS (int, default 0): sparkling stars thrown off each jump, 0 to 16
// Option: OPACITY (float, default 1.0): how opaque the ribbon is, 0 to 1
// Source: Original design

import kitty_custom_shader_types;

// Every option below is replaced by a var line of the same name in the pipeline.
// The pipeline's animation_stop must be a little over LIFETIME_MS.
static const int LIFETIME_MS = 500;
static const float BAND_WIDTH = 1.0;
static const float STEP_WIGGLE = 0.1;
static const float SINE_WIGGLE = 0.0;
static const float TAPER = 0.0;
static const float HUE_CYCLE = 0.0;
static const int STARS = 0;
static const float OPACITY = 1.0;

static const float TAU = 6.28318530718;
// Two-frame wiggle runs at this many steps per second, and its zigzag is this long in cursor heights.
static const float STEP_HZ = 8.0;
static const float WAVE_LEN = 0.7;
// The sine wiggle's wavelength in cursor heights and its speed in cycles per second.
static const float SINE_LEN = 3.0;
static const float SINE_HZ = 2.0;
static const float STAR_SIZE = 0.45;
static const float STAR_SPREAD = 1.2;
static const float4 MOD4 = float4(0.1031, 0.1030, 0.0973, 0.1099);

// Nyan cat rainbow, top band first, in sRGB.
static const float3 BANDS[6] = {
    float3(1.0, 0.0, 0.0), float3(1.0, 0.6, 0.0), float3(1.0, 1.0, 0.0),
    float3(0.2, 1.0, 0.0), float3(0.0, 0.6, 1.0), float3(0.4, 0.2, 1.0),
};

static float4
hash43(float3 p) {
    float4 p4 = frac(float4(p.xyzx) * MOD4);
    p4 += dot(p4, p4.wzxy + 33.33);
    return frac((p4.xxyz + p4.yzzw) * p4.zywx);
}

static float3
srgb_to_linear(float3 c) {
    return pow(c, float3(2.2));
}

static float3
hue_to_srgb(float h) {
    return saturate(abs(frac(h + float3(0.0, 2.0 / 3.0, 1.0 / 3.0)) * 6.0 - 3.0) - 1.0);
}

static float
move_age(KittyCustomShaderData d, int i) {
    return d.cursor_trail_history_age[i / 4][i % 4];
}

// Center and size of a cursor rectangle given in UV edges, in pixels.
static float4
rect_center_and_size(float4 edges, float2 pixelDims) {
    float2 lb = float2(edges.x, edges.w) * pixelDims;
    float2 rt = float2(edges.y, edges.z) * pixelDims;
    return float4((lb + rt) * 0.5, abs(rt - lb));
}

// Colored ribbon of one move at px: rgb in linear space, alpha in .a.
static float4
ribbon(float2 px, float2 from, float2 to, float scale, float age, float prog) {
    float2 path = to - from;
    float len = length(path);
    float2 dir = path / len;
    float2 perp = float2(-dir.y, dir.x);
    float2 rel = px - from;
    float s = dot(rel, dir);
    float w = dot(rel, perp);

    // The tail runs from the old cursor position into the cursor, the head stays at the cursor.
    float tail = len * smoothstep(0.0, 1.0, prog);
    float edge = saturate(s - tail + 0.5) * saturate(len - s + 0.5);
    if (edge <= 0.0) return float4(0.0);
    float along = saturate((s - tail) / max(len - tail, 1.0));

    float wave = 0.0;
    if (STEP_WIGGLE > 0.0) {
        int zig = (int(floor(s / (WAVE_LEN * scale))) + int(floor(age * STEP_HZ))) % 2;
        wave += (zig == 0 ? -1.0 : 1.0) * STEP_WIGGLE * scale;
    }
    if (SINE_WIGGLE > 0.0) {
        wave += sin(s / (SINE_LEN * scale) * TAU - age * SINE_HZ * TAU) * SINE_WIGGLE * scale;
    }

    float half_w = max(0.5 * BAND_WIDTH * scale * lerp(1.0 - TAPER, 1.0, along), 1.5);
    float u = (w - wave) / (2.0 * half_w) + 0.5;
    float cover = saturate(half_w * (1.0 - abs(u * 2.0 - 1.0)) + 0.5);
    if (u < 0.0 || u >= 1.0 || cover <= 0.0) return float4(0.0);

    int band = min(int(u * 6.0), 5);
    float3 srgb = HUE_CYCLE > 0.0 ? hue_to_srgb(float(band) / 7.0 + HUE_CYCLE * age) : BANDS[band];
    float fade = saturate((1.0 - prog) / 0.2);
    return float4(srgb_to_linear(srgb), cover * edge * fade);
}

// Four-point stars thrown off one move, as coverage.
static float
stars(float2 px, float2 from, float2 to, float scale, float age, float seed) {
    float2 path = to - from;
    float len = length(path);
    float2 dir = path / len;
    float2 perp = float2(-dir.y, dir.x);
    float life = float(LIFETIME_MS) * 0.001 * 0.7;
    float cov = 0.0;
    for (int j = 0; j < min(STARS, 16); j++) {
        float4 r = hash43(float3(float(j), seed, 3.0));
        float t = age - r.y * 0.3 * life;
        if (t < 0.0 || t >= life) continue;
        float2 pos = lerp(from, to, r.x) + perp * (r.z - 0.5) * 2.0 * STAR_SPREAD * scale - dir * 0.6 * scale * t;
        float fade = 1.0 - t / life;
        float rad = STAR_SIZE * scale * fade * (0.5 + 0.5 * r.w);
        float2 q = abs(px - pos);
        float body = saturate(1.0 - length(q) / rad);
        float cross = saturate(1.0 - min(q.x, q.y) / max(rad * 0.15, 0.75)) * saturate(1.0 - max(q.x, q.y) / rad);
        float twinkle = 0.6 + 0.4 * sin(t * 30.0 + r.w * TAU);
        cov = max(cov, max(body * body, cross) * fade * twinkle);
    }
    return cov;
}

public float4
fragment_main(float4 color, KittyTextures t, KittyCustomShaderData d) {
    float2 pixelDims = float2(d.viewport_size_pixels) * t.viewport.zw;
    float2 px = t.pos * pixelDims;
    float life = float(LIFETIME_MS) * 0.001;

    float3 acc = float3(0.0);
    float accA = 0.0;
    float starA = 0.0;
    for (int i = 0; i < 8; i++) {
        float age = move_age(d, i);
        // Moves are most recent first, so all remaining ones are unused or older still
        if (age < 0.0 || age >= life) break;
        float4 from = rect_center_and_size(d.cursor_trail_history_from[i], pixelDims);
        float4 to = rect_center_and_size(d.cursor_trail_history_to[i], pixelDims);
        float scale = max(max(to.z, to.w), 1.0);
        if (length(to.xy - from.xy) < 0.5 * scale) continue;
        float reach = scale * (0.5 * BAND_WIDTH + STEP_WIGGLE + SINE_WIGGLE + STAR_SPREAD + STAR_SIZE + 0.5) + 2.0;
        if (any(px < min(from.xy, to.xy) - reach) || any(px > max(from.xy, to.xy) + reach)) continue;
        float4 band = ribbon(px, from.xy, to.xy, scale, age, age / life);
        float a = band.a * (1.0 - accA);
        acc += band.rgb * a;
        accA += a;
        float seed = frac(dot(to.xy - from.xy, float2(0.1371, 0.2113)) + dot(to.xy, float2(0.0173, 0.0291))) * 1000.0;
        starA = max(starA, stars(px, from.xy, to.xy, scale, age, seed));
    }

    // Keep the live cursor clear, as kitty's own trail does.
    float4 cur = rect_center_and_size(d.cursor_trail_history_to[0], pixelDims);
    if (all(abs(px - cur.xy) <= cur.zw * 0.5)) {
        accA = 0.0;
        acc = float3(0.0);
    }
    float3 rgb = lerp(color.rgb, d.foreground.rgb, saturate(starA));
    rgb = lerp(rgb, acc / max(accA, 1e-4), saturate(accA * OPACITY));
    return float4(rgb, color.a);
}
