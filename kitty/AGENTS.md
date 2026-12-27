# kitty config

Stow package: `.config/kitty/` here is linked into `~/.config/kitty/`, so edits are live.
Tested with kitty 0.51.1. Custom shaders need 0.49 or newer.

This file covers the "make the focused split obvious" work. Its counterpart for splits
inside nvim is `nvim/AGENTS.md`.

## Branches

- `master` is the Linux base and uses `ctrl+alt` in keybindings.
- `macos` is `master` plus macOS changes: `ctrl+cmd` keybindings, `hide_window_decorations`, `repaint_delay 10`.
- Shared changes are committed on `master`, then `master` is merged into `macos`.
- macOS-only changes are committed on `macos`. Example: `map ctrl+cmd+f12 load_config_file`.
  It's not on `master` because `ctrl+alt+f12` normally switches virtual consoles on Linux.

## Current setup

In `kitty.conf`:

```
custom_shaders filter-inactive-tones focus-pulse
```

Each name is a pipeline in `shaders/`. They run in order on the finished frame, which is why
they also affect apps that paint their own background (nvim, pagers) and the split's padding.

`inactive_text_alpha` is commented out on purpose. The filter replaces it, and faded text was
the main thing hurting readability.

### `filter-inactive-tones`: filter over unfocused splits

Drains some colour, then blends pixels toward a target colour. Dark pixels (mostly
backgrounds) and bright pixels (mostly text) get different strengths, so splits can be
darkened while their text stays readable. The focused split (with padding and border) and the
tab bar are left alone.

| Variable | Value | Meaning |
|---|---|---|
| `SATURATION` | `0.65` | colour kept: 1 = unchanged, 0 = greyscale |
| `USE_THEME_BACKGROUND` | `false` | `true` blends toward the theme's background and ignores `BLEND_COLOR` |
| `BLEND_COLOR` | `float3(0, 0, 0)` | target colour, as ordinary 0-255 RGB |
| `DARK_STRENGTH` | `0.3` | amount blended into dark pixels: 0 = none, 1 = only the target colour |
| `BRIGHT_STRENGTH` | `0.15` | the same for bright pixels |
| `DARK_BELOW` / `BRIGHT_ABOVE` | `0.2` / `0.3` | perceived brightness limits, mixed smoothly in between |

- Lower `SATURATION` means more effect. Higher strengths mean more effect.
- Equal strengths turn off the dark/bright distinction.
- Never make `DARK_BELOW` and `BRIGHT_ABOVE` equal: the shader divides by the gap between them.
- `BRIGHT_ABOVE = 0.3` was measured against tokyonight-night: it's low enough that comments and
  line numbers still count as text.
- It goes by brightness only, so bright blocks (nvim's mode label) count as text, and a light
  theme would swap the two roles.

### `focus-pulse`: flash on the split that gained focus

Blends the split toward the theme's foreground colour and fades out. `PULSE_STRENGTH` (`0.06`)
is the peak and `animation_stop` (`200`) the length in ms. It also fires for new splits, since
those take focus. kitty's bundled `focus-highlight` wasn't used because it multiplies
brightness, which is barely visible on a dark background.

## Editing shaders

- `.pipeline` files hold the settings, `.slang` files hold the code. A `var` in the pipeline
  overrides the `static const` with the same name, so tune the pipeline.
- The values in `.slang` are only defaults, and may differ from the pipeline.
- Shader colours are linear RGB.
- `d.background` and `d.foreground` are the theme's colours. Backgrounds of individual unfocused
  splits aren't available, and neither is the previously focused split. That rules out a clean
  fade when a split loses focus.
- Input fields are documented in `kitty/shaders/custom/types.slang` in the kitty source, and the
  pipeline format at https://sw.kovidgoyal.net/kitty/custom-shaders/

### Reloading

- Saving `kitty.conf` reloads the config. Saving a file in `shaders/` does not.
- After a pipeline edit, use `ctrl+cmd+f12` (macOS), save `kitty.conf` again, or run
  `kill -USR1 $KITTY_PID`.
- The **first** reload after kitty starts ignores edits to pipeline files, so reload twice.
  Seen in 0.51.1: shaders are only recompiled if the `custom_shaders` line changed or an earlier
  reload has already happened.
- `clear_all_shortcuts yes` removes kitty's default reload shortcuts.

## Testing without touching the user's windows

Start a hidden instance, control it through a socket, take screenshots, and stop it by its pid:

```sh
sock="unix:/tmp/kitty-test.sock"
kitty --start-as=hidden -o allow_remote_control=yes -o enabled_layouts=vertical \
    -o remember_window_size=no -o initial_window_width=500 -o initial_window_height=400 \
    --listen-on "$sock" & pid=$!
# wait until `kitten @ --to "$sock" ls` succeeds
kitten @ --to "$sock" launch --type=window
kitten @ --to "$sock" screenshot /tmp/a.png    # may show the peak of the focus pulse
sleep 1
kitten @ --to "$sock" screenshot /tmp/b.png    # settled
kill $pid
```

- A hidden window only draws on demand, so take two screenshots and use the second one.
- To test other values, copy this directory and set `KITTY_CONFIG_DIRECTORY` to the copy.
- Shader compile errors open an error window, so also check the window titles from `ls`.

## Already tried, don't repeat

- **Watcher script setting each split's background** (`focus_dim.py`): no effect on apps that
  paint their own background, and the padding kept its old colour.
- **`darken-inactive`, `desaturate-inactive`, `fade-inactive`, `filter-inactive`**: merged step by
  step into `filter-inactive-tones`, which can reproduce all of them.

## Ideas not done yet

- Glow on a split whose long command finished (`notify_on_cmd_finish` ringing the bell, plus a
  shader using the `bell-in-window` event). Only the latest bell's split can glow.
- Pulse when returning to kitty from another app (`os-window-focus-in`).
- Filter the active split too while kitty itself is unfocused.
- A key to turn the filter off, or a focus mode that fades other splits almost completely.
- Quieter `active_border_color`, since the filter already shows the focus.
