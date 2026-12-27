# dots

Dotfiles, managed with GNU Stow. Each top-level folder is a stow package that mirrors the home
directory, and its files are symlinked there, so edits take effect on the real config.

## Read these first

They hold the current setup, the reasons behind it, what was already tried, how to test changes,
and open ideas. They only load on their own once a file in that folder is opened, so read them
before answering questions about these configs or about where previous work left off:

- `kitty/AGENTS.md`: shaders that make the focused split stand out
- `nvim/AGENTS.md`: dimming, borders, outline and headers of windows. Has work in progress.

Keep them up to date when changing what they describe.

## Branches

- `master` is the Linux base.
- `macos` is `master` plus macOS-specific changes, mainly `ctrl+cmd` instead of `ctrl+alt` in kitty.
- Commit shared changes on `master`, then merge `master` into `macos`. Never merge `macos` into
  `master`. Commit macOS-only changes directly on `macos`.

## Stow

- Files in a package that don't belong in the home directory, like `AGENTS.md`, have to be listed
  in that package's `.stow-local-ignore`. Otherwise stow links them into `~`, and stops if two
  packages have a file with the same name.
- After adding new files on a machine where a config folder isn't itself a symlink, restow with
  `stow -R -t ~ PACKAGE` from the repo root.
