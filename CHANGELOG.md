# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added
- New `c` command to remove all completed TODOs at once
- Press `u` to undo and `<C-r>` to redo any change: add, edit, delete, check, pin, move and clear (last 50 by default, configurable via `undo_levels`)
- All keyboard shortcuts are now customizable via `keymaps` config option
- Configure colors for done, pinned, and normal TODOs via `highlights` option
- Configurable Pin Icon
- Optional Y/N dialog before deleting items (configurable via `confirm_delete`)
- Help menu automatically appears when list is empty (configurable via `auto_show_help`)
- Sidebar automatically repositions when terminal is resized
- Long TODOs are automatically truncated with ellipsis (…) to fit sidebar width
- Border style option is now validated on setup
- Smart cursor adjustment after delete and clear operations

- Comprehensive docstrings for all functions using LuaDoc annotations
- Robust error handling for file I/O operations with user-friendly notifications
- Input validation for TODO text (max 500 characters, automatic trimming)
- Configuration validation with warnings for invalid values
- Automatic directory creation for persistence file if it doesn't exist
- Buffer modifiable state management during rendering
- Support for vim-plug package manager in README
- Test suite (`make test`) covering every module, run in CI on Neovim 0.10, stable and nightly
- Per-project lists with `scope = "project"` (project found via `root_markers`, name shown in the title)
- Several Neovim instances can share a list: changes made elsewhere are reloaded instead of overwritten
- Move items up/down with `K`/`J`
- `:TodoSidebar` command with `toggle`, `open`, `close`, `add [text]`, `clear`, `undo` and `redo` subcommands
- `wrap` option to show long items in full instead of truncating them
- Highlight groups `TodoSidebarDone`, `TodoSidebarPinned`, `TodoSidebarNormal`, `TodoSidebarTitle` and `TodoSidebarHint`
- `:checkhealth todo-sidebar`
- `:help todo-sidebar` documentation
- LuaLS type annotations for the configuration (`TodoSidebar.Config`)
- Keymaps can be disabled by setting them to `false`
- Detailed troubleshooting section in README
- Advanced configuration examples in README
- Tips section for better user experience
- Configuration options table in README
- JSON format example in README

### Changed
- **Requires Neovim 0.10 or newer**
- Items are numbered by their position in the list instead of their internal id
- The help hint is shown in the window's bottom border instead of the last buffer line, and the buffer no longer has padding lines
- The sidebar height accounts for the tabline, statusline and `cmdheight`
- `setup()` no longer reads the storage file or loads most modules; they load on first use
- The cursor stays on an item after pinning or moving it, and moves to new items after adding
- Undo messages now name the undone change (e.g. "Undid delete")
- Help menu text updated from "Show Help" to "Toggle Help" for better clarity
- Pin icon is now configurable
- Help menu now includes the new `c` (clear) command; moving, undo and redo are left out since they follow Vim conventions
- **Major codebase refactoring**: Modularized into focused, single-responsibility modules
  - Created `actions.lua` (119 lines) for all user action handlers
  - Created `ui.lua` (87 lines) for reusable UI helpers and common patterns
  - Created `validation.lua` (54 lines) for input validation and sanitization
  - Refactored `init.lua` from 280 lines to 97 lines (65% reduction)
  - Eliminated code duplication across add/edit/delete operations
  - Improved testability and maintainability
- README expanded with all new features, configuration options, and architecture documentation
- Updated from deprecated `nvim_buf_set_option` to `vim.bo[buffer]` API
- Updated from deprecated `nvim_win_set_option` to `vim.wo[window]` API
- Improved error messages throughout the plugin
- Enhanced README with more comprehensive documentation
- Better handling of empty or invalid JSON files

### Fixed
- Cursor position after deleting items (especially last item)
- Window positioning when terminal is resized
- Help menu logic issue (showing "Show Help" when help was already visible)
- Text overflow for very long TODO items
- Empty list UX (help now auto-shows to guide users)
- Potential crash when persistence file is corrupted
- `confirm_delete = false` and `auto_show_help = false` were ignored
- Undoing "clear completed" restored items in the wrong order
- Help menu ignored the configured `width` and custom keymaps
- Truncation could split multi-byte (UTF-8) characters
- Sidebar closed while a floating input prompt (snacks.input, dressing.nvim, noice) was open
- Sidebar buffers were never freed after closing
- Save file could be left empty if Neovim crashed mid-write (writes are now atomic)
- `~` and environment variables in `persist_file` were not expanded
- Items loaded without an id could get duplicate ids
- The help hint ignored a remapped or disabled help key
- Opening the sidebar with `border = "none"` failed because a title was set
- Missing error handling in persistence layer
- Buffer not being modifiable during rendering
- Edge cases with missing directories for storage file

## [1.0.0] - Initial Release

### Added
- Floating sidebar window for TODO management
- Persistent storage in JSON format
- Add, edit, delete, and toggle TODO items
- Pin important items to keep them at the top
- Auto-close behavior when navigating away
- Keyboard shortcuts for all operations
- Help menu with command reference
- Visual indicators for completed and pinned items
- Configurable window width, position, border, and title
- MIT License
