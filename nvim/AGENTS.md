# nvim config

Stow package: `.config/nvim/` here is linked to `~/.config/nvim`, so edits are live after
restarting nvim. Tested with nvim 0.12.6. Plugins are managed by lazy.nvim, and
`lazy-lock.json` is ignored by git, so plugin versions can differ between machines.

This file covers the "make the active window obvious" work. Its counterpart for kitty's own
splits is `kitty/AGENTS.md`, which also explains the `master` / `macos` branch workflow. The
nvim config is the same on both branches: commit on `master`, then merge into `macos`.

## Discussing features

When nvim features or feature requests come up, look up community plugins online if appropriate,
instead of relying on memory. Weigh them by whether they're maintained, their stars on the git
repo, how popular they are with the community in general, their feature set, and how they're
implemented.

## Current setup

Everything is in `init.lua`, except for the outline in `lua/active_border.lua`.

### Inactive windows are darker

- tokyonight's `dim_inactive = true` gives them the `bg_dark` background (`#16161e` instead of
  `#1a1b26`), close to what kitty's filter does to unfocused splits.
- `on_highlights` in the tokyonight options adjusts what that misses:
  - `SignColumn` and `NvimTreeSignColumn` have no background of their own, otherwise a lighter
    strip stays at the left edge.
  - nvim-tree is always dark by default. It now has the normal background when focused and the
    dark one when not.

### Cursor line only in the active window

`WinLeave` remembers `cursorline` in `vim.w.had_cursorline` and turns it off, `WinEnter`
restores it. Windows that were never left are handled separately: a new tab copies the
already disabled setting. Popups are skipped, since fzf-lua and others manage their own.

### One statusline, and lines between all windows

- lualine's `globalstatus = true` sets `laststatus = 3`. This is what makes nvim draw a line
  between stacked windows. With one statusline per window, the statusline takes up that row, and
  recolouring it was never clear enough.
- `WinSeparator` and `NvimTreeWinSeparator` use `fg_gutter`. The theme's default is nearly black.
- The lualine theme is `tokyonight-night` with `bg_highlight` backgrounds, so that the bars stand
  out. Plain `'tokyonight'` as the lualine theme resolves to the "moon" style and doesn't match.

### Filename header in each window

lualine's `winbar` (active, blue) and `inactive_winbar` (grey) show the relative path plus `[+]`
or `[-]`. They replace the filenames that the statuslines of inactive windows used to show.
`has_splits()` hides them unless there are at least two windows, not counting nvim-tree and
popups, so a single window doesn't lose a line.

### Coloured outline around the active window (`lua/active_border.lua`)

```lua
require('active_border').setup({ color = colors.blue, background = colors.bg })
```

- A window only owns the lines on its right and bottom, so no highlight group can colour all four
  sides. The module draws up to four popups, one cell thick, over nvim's own lines.
- nvim still draws the grey lines underneath, coloured by `WinSeparator`.
- Characters come from the global `fillchars` (`horiz` and `vert`), and the corners are picked to
  match. `fillchars` isn't set at the moment, so everything is thin. `:setlocal fillchars` is
  ignored.
- Drawing triggers the same autocommands again, so `draw()` stops if the layout hasn't changed.
  Keep that check, and add anything new that affects the drawing to the `layout` table.
- The popups can't be focused, have `zindex = 1` and use `noautocmd`. Code that loops over windows
  should skip popups (`nvim_win_get_config(win).relative ~= ''`).

### File tree (nvim-tree)

- `<leader>t` opens the tree, jumps to it if it's already open, or closes it when already in it.
- `modified` marks files with unsaved changes with a `●`. Folders only get it while closed.
- `highlight_git = "name"` colours names by git status. Edited is yellow and new is green, set in
  `on_highlights` through `NvimTreeGitDirty` and `NvimTreeGitNew`, which also colour the icons.
  Other statuses use the theme's colours.
- nvim-tree was compared with neo-tree, snacks, oil.nvim, mini.files and fyler in December 2026 and
  kept. oil.nvim was suggested as an addition for bulk renames, but not decided.

Ideas not done yet:

- netrw isn't really disabled: the `loaded_netrw` lines run after lazy.nvim's setup, when it's
  already loaded. They belong at the top of `init.lua`.
- `renderer.group_empty = true` to show chains of single folders on one line.
- `view.width = {}` to fit the width to the names.
- Swap `d` and `D` so that `d` moves files to the trash instead of deleting them.

## In progress: the filename header

This was being discussed when the file was written, and nothing has been changed or decided yet.

Known problem: long paths are cut off at the start in narrow windows (`<nfig/kitty/kitty.conf`).
lualine can shorten folder names, but with `globalstatus` it uses the width of the whole screen
instead of the window's (`lualine/components/filename.lua`).

Options, with 2 and 3 recommended:

1. Shorten by the width of each window.
2. Filename first, then the folder dimmed: `init.lua  nvim/.config/nvim`.
3. Show unsaved changes more clearly, e.g. an orange `●` instead of `[+]`.
4. Add a file type icon.
5. Bolder active header, e.g. dark text on solid blue.

Anything beyond the built-in options can be a Lua function used as a lualine component.

## Testing

Copy the config and point nvim at the copy, so that the real one isn't affected. Plugins are
shared, because they live in the data directory:

```sh
mkdir -p /tmp/nv && cp -R ~/dev/dots/nvim/.config/nvim /tmp/nv/nvim
XDG_CONFIG_HOME=/tmp/nv nvim --headless -i NONE -n -R FILE -c 'luafile test.lua' -c 'qa!'
```

To see the result, run the same nvim inside a hidden kitty and take screenshots, as described in
`kitty/AGENTS.md`. Add `--listen SOCKET` to nvim to query it with `--remote-expr`, and send keys
with `kitten @ send-text`.

Things that make tests misleading:

- `WinResized` only fires from nvim's main loop, so not while a script is running. Test resizing
  with real keypresses.
- `OptionSet` doesn't fire during startup, which includes `-c` commands.
- `FzfLua` hangs in headless mode. Test it inside kitty.

Worth checking after changes: splits in both directions, a new tab, nvim-tree opened, focused and
closed, the fzf popup, resizing, `:only`, and `:q` on the last window.

## Already tried, don't repeat

- **Muting text colours in inactive windows** with a separate highlight namespace: about 40 lines
  for a barely visible difference.
- **Lighter or underlined statuslines** between stacked windows: still hard to tell apart.
- **`colorful-winsep.nvim`** for the outline: with two windows it only colours half the line.
