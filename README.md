# Lusp

`lusp` is an editor attempting to emulate many core features of VS Code, without
the bloat that `electron.js` entails. It is written in Zig using `SDL2`.

## Setup

The `lusp` executable expects a resource directory with `SDL2` and `SDL2_ttf`
dlls, as well as a `debug.ttf` font.

## TODO

- [ ] Core
  - [ ] Saving/loading files
  - [ ] Settings
  - [ ] Themes
- [ ] UI Elements
  - [ ] File Explorer
  - [ ] Settings menu
  - [ ] Preview Markdown
- [ ] Editor
  - [ ] Scrolling
  - [ ] Syntax highlighting
  - [ ] Selecting text
  - [ ] Multiple cursors
  - [ ] Mouse support
