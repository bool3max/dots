#language slang 2026
// Colour filter over unfocused splits: drains some of their colour, then
// blends them toward the theme's
// background or a fixed colour. Applied to the finished frame, so it also
// covers apps that draw their own background and the padding around each split.

import kitty_custom_shader_types;

// How much colour unfocused splits keep (1 = unchanged, 0 = greyscale).
static const float SATURATION = 1;
// Blend toward the background colour of the current kitty theme, ignoring BLEND_COLOR.
static const bool USE_THEME_BACKGROUND = true;
// Colour blended into unfocused splits, as ordinary 0-255 RGB.
static const float3 BLEND_COLOR = float3(0, 0, 0);
// How much of that colour is blended in (0 = none, 1 = nothing else is visible).
static const float BLEND_STRENGTH = 0.5;

// Convert 0-255 sRGB to the linear RGB that shaders work in.
float3
to_linear(float3 rgb) {
    float3 c = rgb / 255.0;
    return lerp(c / 12.92, pow((c + 0.055) / 1.055, float3(2.4)), step(float3(0.04045), c));
}

public float4
fragment_main(float4 color, KittyTextures t, KittyCustomShaderData d) {
    // Leave the tab bar alone.
    float4 area = d.central_area;
    if (any(t.pos < area.xy) || any(t.pos > area.xy + area.zw)) return color;
    // Leave the focused split alone, including its padding and border.
    float4 g = d.active_window_geometry;
    if (g.z <= 0.0 || g.w <= 0.0) return color;
    g.xy -= d.active_window_padding.xy;
    g.zw += d.active_window_padding.xy + d.active_window_padding.zw;
    if (all(t.pos >= g.xy) && all(t.pos <= g.xy + g.zw)) return color;

    // Colours are linear RGB, so these are the Rec. 709 luminance weights.
    float luminance = dot(color.rgb, float3(0.2126, 0.7152, 0.0722));
    float3 rgb = lerp(float3(luminance), color.rgb, SATURATION);
    float3 target = USE_THEME_BACKGROUND ? d.background.rgb : to_linear(BLEND_COLOR);
    return float4(lerp(rgb, target, BLEND_STRENGTH), color.a);
}
