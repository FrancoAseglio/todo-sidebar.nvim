# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [0.2.0] - 2026-12-18

### Added
- Per-project lists with `scope = "project"`: each project (found via `root_markers`) gets its own list, and its name is shown in the title
- Several Neovim instances can share a list: changes saved elsewhere are reloaded instead of overwritten
- Move items up/down with `K` / `J`
- Undo (`u`) and redo (`<C-r>`) for every change: add, edit, delete, check, pin, move and clear (last 50 by default, see `undo_levels`)
- `:TodoSidebar` command with `toggle`, `open`, `close`, `add [text]`, `clear`, `undo` and `redo`
- `wrap` option to show long items in full instead of truncating them
- Highlight groups `TodoSidebarDone`, `TodoSidebarPinned`, `TodoSidebarNormal`, `TodoSidebarTitle` and `TodoSidebarHint`
- Keymaps can be disabled by setting them to `false`
- `:checkhealth todo-sidebar` and `:help todo-sidebar`
- LuaLS type annotations for the configuration (`TodoSidebar.Config`)

### Changed
- **Requires Neovim 0.10 or newer**
- Items are numbered by their position in the list instead of their internal id
- The help hint is shown in the window's bottom border, and the buffer no longer has padding lines
- The sidebar height accounts for the tabline, statusline and `cmdheight`
- The help menu lists the plugin's own keys; moving, undo and redo are left out since they follow Vim conventions
- The cursor stays on an item after pinning or moving it, and moves to new items after adding
- `setup()` no longer reads the storage file or loads most modules; they load on first use

### Fixed
- `confirm_delete = false` and `auto_show_help = false` were ignored
- Undoing "clear completed" restored items in the wrong order
- The help menu ignored the configured `width`, custom keymaps and a remapped help key
- Truncation could split multi-byte (UTF-8) characters
- The sidebar closed while a floating input prompt (snacks.input, dressing.nvim, noice) was open
- Sidebar buffers were never freed after closing
- The save file could be left empty if Neovim crashed mid-write (saves are now atomic)
- `~` and environment variables in `persist_file` were not expanded
- Items loaded without an id could get duplicate ids
- Opening the sidebar with `border = "none"` failed

## [0.1.0] - 2026-02-18

First release.

### Added
- Floating sidebar window for TODO management, with persistent JSON storage
- Add, edit, delete and check off items
- Pin items to keep them at the top
- Clear all completed items with `c`
- Undo the last delete, edit or clear with `u`
- Optional confirmation before deleting (`confirm_delete`)
- Help menu, shown automatically while the list is empty (`auto_show_help`)
- Long items are truncated with an ellipsis (…) to fit the sidebar
- Auto-close when navigating away, and repositioning when the terminal is resized
- Configurable width, position, border, title, pin icon, highlights and keymaps

[Unreleased]: https://github.com/FrancoAseglio/todo-sidebar.nvim/compare/v0.2.0...HEAD
[0.2.0]: https://github.com/FrancoAseglio/todo-sidebar.nvim/compare/v0.1.0...v0.2.0
[0.1.0]: https://github.com/FrancoAseglio/todo-sidebar.nvim/releases/tag/v0.1.0
