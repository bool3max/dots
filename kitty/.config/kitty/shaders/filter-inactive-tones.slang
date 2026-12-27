#language slang 2026
// Colour filter over unfocused splits: drains some of their colour, then
// blends them toward the theme's background or a fixed colour. Dark pixels
// (mostly backgrounds) and bright pixels (mostly text) are blended by different
// amounts, so splits can be darkened a lot while their text stays readable.
// It goes by brightness alone: a bright status bar counts as text, and dark
// text on it as background. Applied to the finished frame, so it also covers
// apps that draw their own background and the padding around each split.

import kitty_custom_shader_types;

// How much colour unfocused splits keep (1 = unchanged, 0 = greyscale).
static const float SATURATION = 0.65;
// Blend toward the background colour of the current kitty theme, ignoring BLEND_COLOR.
static const bool USE_THEME_BACKGROUND = false;
// Colour blended into unfocused splits, as ordinary 0-255 RGB.
static const float3 BLEND_COLOR = float3(0, 0, 0);
// How much of that colour is blended into dark and into bright pixels
// (0 = none, 1 = nothing else is visible).
static const float DARK_STRENGTH = 0.6;
static const float BRIGHT_STRENGTH = 0.15;
// Perceived brightness (0 = black, 1 = white) up to which pixels count as dark,
// and from which they count as bright. In between, the strengths are mixed.
static const float DARK_BELOW = 0.2;
static const float BRIGHT_ABOVE = 0.3;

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
    // Approximate perceived brightness, which is what the two limits are in.
    float brightness = pow(max(luminance, 0.0), 1.0 / 2.2);
    float strength = lerp(DARK_STRENGTH, BRIGHT_STRENGTH, smoothstep(DARK_BELOW, BRIGHT_ABOVE, brightness));
    float3 target = USE_THEME_BACKGROUND ? d.background.rgb : to_linear(BLEND_COLOR);
    return float4(lerp(rgb, target, strength), color.a);
}
