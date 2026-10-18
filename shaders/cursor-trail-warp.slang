#language slang 2026
// Copyright (C) 2026 kitty-shaders contributors
// Distributed under terms of the GPLv3 license.
//
// Name: cursor-trail-warp
// Look: The cursor stretches and skews along each jump, then snaps back to its normal shape.
// Requires: cursor_trail 1
// Option: STRETCH (float, default 0.35): extra cursor length as a fraction of the remaining jump
// Option: MAX_STRETCH (float, default 6.0): maximum extra length in cursor widths along the motion
// Option: SKEW (float, default 0.65): shear along the motion, from -1 to 1
// Option: OPACITY (float, default 0.85): opacity of the stretched part, from 0 to 1
// Source: Inspired by sahaj-b cursor_warp (MIT)

import kitty_custom_shader_types;

static const float STRETCH = 0.35;
static const float MAX_STRETCH = 6.0;
static const float SKEW = 0.65;
static const float OPACITY = 0.85;

public float2
pointer_map(float2 pos, KittyCustomShaderData d) {
    // Only the cursor silhouette changes, so text hit testing stays in place.
    return pos;
}

public float4
fragment_main(float4 color, KittyTextures t, KittyCustomShaderData d) {
    float opacity = d.cursor_trail_color.a * saturate(OPACITY);
    if (d.cursor_trail_state <= 0.0 || opacity <= 0.0) return color;

    float2 windowMin = d.active_window_geometry.xy;
    float2 windowMax = windowMin + d.active_window_geometry.zw;
    if (any(t.pos < windowMin) || any(t.pos > windowMax)) return color;

    float2 pixels = float2(d.viewport_size_pixels);
    float2 cursorMin = float2(d.cursor_trail_edge.x, d.cursor_trail_edge.w) * pixels;
    float2 cursorMax = float2(d.cursor_trail_edge.y, d.cursor_trail_edge.z) * pixels;
    float2 halfSize = (cursorMax - cursorMin) * 0.5;
    if (any(halfSize <= 0.0)) return color;
    float2 center = (cursorMin + cursorMax) * 0.5;
    float2 trailCenter = float2(
        dot(d.cursor_trail_corners_x, float4(0.25)),
        dot(d.cursor_trail_corners_y, float4(0.25))) * pixels;
    float2 lag = center - trailCenter;
    float lagLength = length(lag);
    if (lagLength <= 0.01) return color;

    float2 direction = lag / lagLength;
    float2 perpendicular = float2(-direction.y, direction.x);
    float width = 2.0 * dot(abs(direction), halfSize);
    float extension = min(lagLength * max(STRETCH, 0.0), width * max(MAX_STRETCH, 0.0));
    if (extension <= 0.0) return color;
    float stretch = 1.0 + extension / width;
    float shear = clamp(SKEW, -1.0, 1.0) * saturate(extension / width);
    float2 warpCenter = center - direction * (extension * 0.5);

    // Invert the stretch and shear in the motion basis to recover a rectangle.
    float2 along = (direction - shear * perpendicular) / stretch;
    float2 rowX = direction.x * along + perpendicular.x * perpendicular;
    float2 rowY = direction.y * along + perpendicular.y * perpendicular;
    float2 px = t.pos * pixels;
    float2 offset = px - warpCenter;
    float2 local = float2(dot(rowX, offset), dot(rowY, offset));
    float2 distanceToEdge = (abs(local) - halfSize) / float2(length(rowX), length(rowY));
    float coverage = saturate(0.5 - max(distanceToEdge.x, distanceToEdge.y));

    // Preserve the native cursor and its glyph instead of painting over them.
    if (all(px >= cursorMin) && all(px <= cursorMax)) return color;
    return float4(lerp(color.rgb, d.cursor_trail_color.rgb, coverage * opacity), color.a);
}
