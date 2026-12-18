# TODO Sidebar

A lightweight, persistent TODO sidebar for Neovim that helps you manage tasks without leaving your editor.

![TODO Sidebar next to a Lua file: a pinned item at the top, two completed items dimmed at the bottom, long items cut off with an ellipsis](assets/screenshots/overview.png)

## ✨ Features

- **Floating Sidebar**: Clean, minimal floating window that fits between your tabline and statusline
- **Persistent Storage**: TODOs are saved to disk automatically and restored between sessions
- **Safe Across Instances**: Several Neovim instances can share a list without overwriting each other's changes
- **Global or Per-Project Lists**: One list for everything, or a separate list for each project (git root)
- **Task Management**: Check off, pin, reorder and edit items
- **Undo / Redo**: Every change can be undone and redone (last 50 by default)
- **Command Line**: `:TodoSidebar add buy milk` adds an item without opening the sidebar
- **Smart Help**: Help menu auto-shows when the list is empty and always lists your actual keymaps
- **Long Items**: Truncated with `…` to fit, or wrapped in full with `wrap = true`
- **Themeable**: Own highlight groups (`TodoSidebarDone`, …) that colorschemes and `:highlight` can style
- **Fully Configurable**: Keymaps (each can be disabled), position, width, border, icons and more
- **Lazy by Design**: `setup()` does no disk I/O; everything loads the first time you use the sidebar
- **Health Check**: `:checkhealth todo-sidebar` diagnoses storage and setup problems
- **Docs**: Full reference in `:help todo-sidebar`

## 📋 Requirements

- Neovim **0.10** or newer
- A [Nerd Font](https://www.nerdfonts.com/) for the default pin icon (or set `pin_icon` to any character)

## 🚀 Quick Start

1. Install the plugin using your preferred package manager

### Using [lazy.nvim](https://github.com/folke/lazy.nvim)

```lua
{
  "FrancoAseglio/todo-sidebar.nvim",
  cmd = "TodoSidebar",
  keys = { { "<leader>td", desc = "Toggle TODO Sidebar" } },
  opts = {},
}
```

### Using [packer.nvim](https://github.com/wbthomason/packer.nvim)

```lua
use {
  "FrancoAseglio/todo-sidebar.nvim",
  config = function()
    require("todo-sidebar").setup()
  end
}
```

### Using [vim-plug](https://github.com/junegunn/vim-plug)

```vim
Plug 'FrancoAseglio/todo-sidebar.nvim'

lua << EOF
  require("todo-sidebar").setup()
EOF
```

2. Press `<leader>td` (or run `:TodoSidebar`) to toggle the TODO sidebar
3. Press `?` in the sidebar to see all available keys

## ⚙️ Configuration

The plugin comes with sensible defaults, but you can customize it to fit your preferences:

```lua
require("todo-sidebar").setup({
  width = 40,                -- Width of the floating sidebar (min: 20, max: 200)
  position = "right",        -- Sidebar position: "left" or "right"
  border = "rounded",        -- Border style: "rounded", "single", "double", "solid", "shadow", "none"
  title = " CHECK LIST ",    -- Title displayed at the top of the window
  scope = "global",          -- "global" (one list) or "project" (one list per project)
  persist_file = vim.fn.stdpath("data") .. "/todo_sidebar.json", -- Storage file (global scope)
  project_dir = vim.fn.stdpath("data") .. "/todo-sidebar",       -- Storage directory (project scope)
  root_markers = { ".git" }, -- What marks a project root (project scope)
  pin_icon = " ",          -- Icon for pinned items
  wrap = false,              -- Wrap long items instead of truncating them
  confirm_delete = true,     -- Ask for confirmation before deleting items
  auto_show_help = true,     -- Automatically show help when list is empty
  undo_levels = 50,          -- How many changes can be undone

  -- Highlight groups that the plugin's own groups link to
  highlights = {
    done = "Comment",        -- TodoSidebarDone
    pinned = "Special",      -- TodoSidebarPinned
    normal = nil,            -- TodoSidebarNormal (nil = no highlight)
  },

  -- Keymaps (set any of them to false to disable it)
  keymaps = {
    toggle = "<leader>td",   -- Global toggle keymap
    add = "a",
    delete = "d",
    edit = "e",
    toggle_check = "x",
    pin = "p",
    move_up = "K",
    move_down = "J",
    clear_completed = "c",
    undo = "u",
    redo = "<C-r>",
    quit = "q",
    help = "?",
  },
})
```

The options are annotated with LuaLS types (`TodoSidebar.Config`), so your editor can complete and check them.

### Configuration Options

| Option | Type | Default | Description |
|--------|------|---------|-------------|
| `width` | `number` | `40` | Width of the sidebar window (20-200) |
| `position` | `string` | `"right"` | Sidebar position: `"left"` or `"right"` |
| `border` | `string\|table` | `"rounded"` | Border style (any valid Neovim border). With `"none"` there is no title or help hint |
| `title` | `string` | `" CHECK LIST "` | Window title text |
| `scope` | `string` | `"global"` | `"global"` for one list, `"project"` for one list per project |
| `persist_file` | `string` | `stdpath("data")/todo_sidebar.json` | Storage file in global scope |
| `project_dir` | `string` | `stdpath("data")/todo-sidebar` | Directory for per-project storage files |
| `root_markers` | `string[]` | `{ ".git" }` | Files or directories that mark a project root |
| `pin_icon` | `string` | `" "` | Icon for pinned items |
| `wrap` | `boolean` | `false` | Wrap long items instead of truncating them |
| `confirm_delete` | `boolean` | `true` | Ask for confirmation before deleting |
| `auto_show_help` | `boolean` | `true` | Auto-show help when list is empty |
| `undo_levels` | `number` | `50` | How many changes can be undone |
| `highlights.done` | `string` | `"Comment"` | Group `TodoSidebarDone` links to |
| `highlights.pinned` | `string` | `"Special"` | Group `TodoSidebarPinned` links to |
| `highlights.normal` | `string\|nil` | `nil` | Group `TodoSidebarNormal` links to |
| `keymaps.*` | `string\|false` | Various | Keybindings (see below); `false` disables one |

### Per-Project Lists

With `scope = "project"`, the sidebar shows the list for the project containing the current working directory. The project root is the nearest parent directory containing one of the `root_markers` (`.git` by default), falling back to the working directory itself. The project name is shown in the window title, and the list switches automatically when you `:cd` into another project.

## 🎮 Usage

### Global Keybinding

| Key | Action | Description |
|-----|--------|-------------|
| `<leader>td` | Toggle Sidebar | Opens/closes the TODO sidebar |

### Sidebar Keybindings

Once the sidebar is open, use these keys to manage your TODOs:

| Key | Action | Description |
|-----|--------|-------------|
| `a` | Add TODO | Create a new TODO item |
| `x` | Toggle Check | Mark TODO as done/undone |
| `d` | Delete TODO | Remove the selected TODO item (with confirmation) |
| `e` | Edit TODO | Edit the text of the selected TODO |
| `p` | Toggle Pin | Pin/unpin TODO (pinned items appear at the top) |
| `K` / `J` | Move Up / Down | Reorder items (pinned and unpinned items stay in their own groups) |
| `c` | Clear Done | Remove all completed TODOs |
| `u` | Undo | Undo the last change |
| `<C-r>` | Redo | Redo the last undone change |
| `q` | Quit | Close the sidebar |
| `?` | Help Menu | Toggle the help menu display |

**Note:** All keybindings are customizable via the `keymaps` configuration option.

| Adding an item | Help menu on an empty list |
|:---:|:---:|
| ![The "New TODO:" prompt in the command line while the sidebar is open](assets/screenshots/add.png) | ![An empty sidebar showing "All clear — enjoy the calm!" and the help menu with the sidebar keys](assets/screenshots/help.png) |

### Commands

| Command | Description |
|---------|-------------|
| `:TodoSidebar` | Toggle the sidebar (same as `:TodoSidebar toggle`) |
| `:TodoSidebar open` / `close` | Open (or focus) / close the sidebar |
| `:TodoSidebar add [text]` | Add an item; prompts for the text if none is given |
| `:TodoSidebar clear` | Remove all completed items |
| `:TodoSidebar undo` / `redo` | Undo / redo the last change |

The command works even if `setup()` was never called (defaults are used).

### Highlight Groups

| Group | Default link | Used for |
|-------|--------------|----------|
| `TodoSidebarDone` | `Comment` | Completed items |
| `TodoSidebarPinned` | `Special` | Pinned items |
| `TodoSidebarNormal` | (none) | Other items |
| `TodoSidebarTitle` | `FloatTitle` | Window title |
| `TodoSidebarHint` | `Comment` | Help hint in the bottom border |

Groups defined by your colorscheme or with `:highlight` take precedence over these links.

### TODO Item Features

- **Checkboxes**: Visual indicators (☐/☑) for completed/pending tasks
- **Pinning**: Pin important tasks with  indicator to keep them at the top of your list
- **Reordering**: Move items up and down within their group
- **Numbering**: Items are numbered by their position in the list
- **Persistence**: All TODOs are automatically saved and restored between sessions
- **Highlighting**: Completed items are dimmed, pinned items are highlighted

## 📁 File Storage

TODOs are stored as JSON in your Neovim data directory. `:checkhealth todo-sidebar` shows the exact file in use. In global scope it is:

```lua
:lua print(vim.fn.stdpath("data") .. "/todo_sidebar.json")
```

In project scope, each project gets its own file in `project_dir`, named after the project's path.

Saves are atomic (written to a temporary file, then renamed), so a crash can't leave a half-written file. When another Neovim instance changes the file, the sidebar picks up the change before your next action instead of overwriting it.

The JSON format is simple and human-readable:
```json
[
  {
    "id": 1,
    "text": "Review pull request",
    "done": false,
    "pinned": true,
    "created": 1234567890
  },
  {
    "id": 2,
    "text": "Update documentation",
    "done": true,
    "pinned": false,
    "created": 1234567891
  }
]
```

## 🔧 Troubleshooting

Start with `:checkhealth todo-sidebar`: it checks your Neovim version, whether `setup()` ran, which storage file is in use and whether it can be read and written.

### Plugin doesn't load
- Ensure the plugin is properly installed via your package manager
- Check that you're on Neovim 0.10 or newer: `:version`
- Verify the plugin is in your runtime path: `:lua print(vim.inspect(vim.api.nvim_list_runtime_paths()))`

### TODOs not persisting
- Run `:checkhealth todo-sidebar` to see the storage file and whether its directory is writable
- Check for error messages when the plugin saves (`:messages`)
- With `scope = "project"`, remember each project has its own list: check the title for the project name

### Window doesn't appear
- Try `:TodoSidebar open` to see error messages
- Check your `<leader>` key is set correctly: `:echo mapleader`
- Verify there are no conflicting keybindings: `:verbose nmap <leader>td`

### Invalid JSON error
If you see an "Invalid JSON in save file" warning:
1. The plugin starts with an empty list (or keeps the list it already has in memory)
2. Your old file is not deleted until the next change is saved, so copy it somewhere first if you want to recover it
3. Check the file manually: `:checkhealth todo-sidebar` shows its path

### Character encoding issues
- Ensure your Neovim is compiled with UTF-8 support
- Check encoding: `:set encoding?` (should be `utf-8`)

## 🤝 Contributing

Contributions are welcome! Please feel free to submit issues, feature requests, or pull requests.

### Development Setup

1. Fork and clone the repository
2. Make your changes in a feature branch
3. Run the test suite (`make test`) and add tests for new behavior
4. Ensure code follows the existing style (use LuaLS annotations)
5. Submit a pull request with a clear description

### Running Tests

The test suite has no dependencies beyond Neovim itself:

```sh
make test                  # run all specs
make test FILTER=todo      # only specs whose filename contains "todo"
```

Specs live in `tests/*_spec.lua` and use a small built-in runner (`describe`, `it`, `before_each`). `tests/helpers.lua` gives each test an isolated storage file and stubs `vim.ui.input` and `vim.notify`, so prompts can be answered with `h.answer("y")` and notifications checked with `h.notified("...")`. Tests also run in CI on Neovim 0.10, stable and nightly.

### Updating the Screenshots

The README screenshots are generated, so they can be refreshed whenever the UI changes. `scripts/screenshots/render.py` starts Neovim with a demo setup (`scripts/screenshots/demo.lua`), captures its screen through the UI protocol, and draws PNGs into `assets/screenshots/`. It needs Python with `msgpack` and `pillow`, and Hack Nerd Font (set `SCREENSHOT_FONT_DIR` if it isn't in `~/Library/Fonts`):

```sh
python3 -m venv .venv && .venv/bin/pip install msgpack pillow
.venv/bin/python scripts/screenshots/render.py
```

### Code Style Guidelines
- Use LuaDoc annotations (`---@param`, `---@return`) for all public functions
- Keep functions small and focused
- Add error handling for user-facing operations
- Maintain the minimal, clean aesthetic

## 📜 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## 🙏 Acknowledgments

- Inspired by the need for simple task management within Neovim
- Built using Neovim's floating window API
- Thanks to the Neovim community for excellent documentation and examples
