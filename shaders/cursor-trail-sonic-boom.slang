#language slang 2026
// Copyright (C) 2026 kitty-shaders contributors
// Distributed under terms of the GPLv3 license.
//
// Name: cursor-trail-sonic-boom
// Look: An expanding ring bursts around the cell where a long cursor jump lands.
// Requires: cursor_trail 1
// Option: MIN_CELLS (float, default 4): jumps shorter than this many cells draw no ring
// Option: RADIUS (float, default 12): how far the ring expands, in cell heights
// Option: THICKNESS (float, default 2.5): ring thickness in pixels
// Source: Inspired by sahaj-b sonic_boom (MIT)

import kitty_custom_shader_types;

static const float MIN_CELLS = 4.0;
static const float RADIUS = 12.0;
static const float THICKNESS = 2.5;

// Must equal animation_stop (600 ms) in cursor-trail-sonic-boom.pipeline.
static const float BURST_SECONDS = 0.6;
static const float HISTORY_SLACK_SECONDS = 0.05;

// edges are .x left, .y right, .z top, .w bottom.
static float2
rect_center(float4 edges, float2 pixelDims) {
    return float2((edges.x + edges.y) * 0.5, (edges.z + edges.w) * 0.5) * pixelDims;
}

static float2
rect_size(float4 edges, float2 pixelDims) {
    return max(float2(abs(edges.y - edges.x), abs(edges.z - edges.w)) * pixelDims, float2(1.0));
}

static float
cell_distance(float2 a, float2 b, float2 cell) {
    return length((a - b) / cell);
}

public float4
fragment_main(float4 color, KittyTextures t, KittyCustomShaderData d) {
    float progress = saturate(t.animation_progress);
    float fade = (1.0 - progress) * (1.0 - progress);
    if (fade <= 0.0) return color;

    float2 pixelDims = float2(d.viewport_size_pixels) * t.viewport.zw;
    float age = d.cursor_trail_history_age[0].x;
    float jump = 0.0;
    float2 landing = float2(0.0);
    float2 cell = float2(1.0);
    float recorded = 0.0;

    if (age >= 0.0 && age <= BURST_SECONDS + HISTORY_SLACK_SECONDS) {
        float4 to = d.cursor_trail_history_to[0];
        cell = rect_size(to, pixelDims);
        landing = rect_center(to, pixelDims);
        jump = cell_distance(landing, rect_center(d.cursor_trail_history_from[0], pixelDims), cell);
        recorded = 1.0;
    }

    if (d.cursor_trail_state > 0.0) {
        float2 edge_cell = rect_size(d.cursor_trail_edge, pixelDims);
        float2 cursor = rect_center(d.cursor_trail_edge, pixelDims);
        float2 c0 = float2(d.cursor_trail_corners_x.x, d.cursor_trail_corners_y.x) * pixelDims;
        float2 c1 = float2(d.cursor_trail_corners_x.y, d.cursor_trail_corners_y.y) * pixelDims;
        float2 c2 = float2(d.cursor_trail_corners_x.z, d.cursor_trail_corners_y.z) * pixelDims;
        float2 c3 = float2(d.cursor_trail_corners_x.w, d.cursor_trail_corners_y.w) * pixelDims;
        float span = cell_distance(c0, cursor, edge_cell);
        span = max(span, cell_distance(c1, cursor, edge_cell));
        span = max(span, cell_distance(c2, cursor, edge_cell));
        span = max(span, cell_distance(c3, cursor, edge_cell));
        if (span > jump) {
            jump = span;
            if (recorded < 0.5) {
                landing = cursor;
                cell = edge_cell;
            }
        }
    }

    if (jump < MIN_CELLS) return color;

    float grow = 1.0 - (1.0 - progress) * (1.0 - progress) * (1.0 - progress);
    float radius = grow * max(RADIUS, 0.0) * cell.y;
    float dist = length(t.pos * pixelDims - landing);
    float band = abs(dist - radius);
    float half = max(THICKNESS, 0.0) * 0.5;
    float core = 1.0 - smoothstep(half, half + 1.25, band);
    float halo = (1.0 - smoothstep(half, half + max(THICKNESS, 0.0) * 2.5 + 1.25, band)) * 0.4;
    float alpha = saturate(max(core, halo)) * fade * 0.92;
    if (alpha <= 0.0) return color;

    float3 cursor_rgb = d.cursor_color.rgb;
    float use_cursor = saturate(length(cursor_rgb - d.background.rgb) * 6.0);
    float3 ring = lerp(d.foreground.rgb, cursor_rgb, use_cursor);
    return float4(lerp(color.rgb, ring, alpha), color.a);
}
