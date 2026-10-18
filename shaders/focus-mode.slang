#language slang 2026
// Copyright (C) 2026 kitty-shaders contributors
// Distributed under terms of the GPLv3 license.
//
// Name: focus-mode
// Look: The whole window desaturates to grayscale until toggled back.
// Requires: map ctrl+shift+f12 shader_event focus-mode
// Option: STRENGTH (float, default 1.0): desaturation strength, 1.0 is full grayscale
// Source: Ideas from Microsoft Terminal Grayscale.hlsl (MIT)

import kitty_custom_shader_types;

static const float STRENGTH = 1.0;

public float4
fragment_main(float4 color, KittyTextures t, KittyCustomShaderData d) {
    float lum = dot(color.rgb, float3(0.2126, 0.7152, 0.0722));
    float3 gray = lerp(color.rgb, float3(lum, lum, lum), saturate(STRENGTH));
    return float4(gray, color.a);
}
