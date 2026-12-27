#language slang 2026
// Brief flash on the split that just gained focus. Its pixels are blended
// toward the theme's foreground colour, strongest at the moment of focus and
// fading to nothing as the group's animation runs out.

import kitty_custom_shader_types;

// Fraction of the foreground colour blended in at the peak of the flash.
static const float PULSE_STRENGTH = 0.06;

public float4
fragment_main(float4 color, KittyTextures t, KittyCustomShaderData d) {
    float4 g = d.active_window_geometry;
    // Pass through unchanged if no active window geometry is known.
    if (g.z <= 0.0 || g.w <= 0.0) return color;
    // Cover the split's padding and border too, not just its cells.
    g.xy -= d.active_window_padding.xy;
    g.zw += d.active_window_padding.xy + d.active_window_padding.zw;
    if (any(t.pos < g.xy) || any(t.pos > g.xy + g.zw)) return color;

    float strength = PULSE_STRENGTH * (1.0 - t.animation_progress);
    return float4(lerp(color.rgb, d.foreground.rgb, strength), color.a);
}
