# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added
- New `c` command to remove all completed TODOs at once
- Press `u` to undo last delete, edit, or clear operation (stores last 10 operations)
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
- Detailed troubleshooting section in README
- Advanced configuration examples in README
- Tips section for better user experience
- Configuration options table in README
- JSON format example in README

### Changed
- Help menu text updated from "Show Help" to "Toggle Help" for better clarity
- Pin icon is now configurable
- Help menu now includes new `c` (clear) and `u` (undo) commands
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
