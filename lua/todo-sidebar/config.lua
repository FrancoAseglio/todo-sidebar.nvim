-- lua/todo-sidebar/config.lua
local M = {}

---@class TodoSidebar.Keymaps
---@field toggle? string|false Global toggle keymap
---@field add? string|false
---@field delete? string|false
---@field edit? string|false
---@field toggle_check? string|false
---@field pin? string|false
---@field move_up? string|false
---@field move_down? string|false
---@field clear_completed? string|false
---@field undo? string|false
---@field redo? string|false
---@field quit? string|false
---@field help? string|false

---@class TodoSidebar.Highlights
---@field done? string Highlight group TodoSidebarDone links to
---@field pinned? string Highlight group TodoSidebarPinned links to
---@field normal? string Highlight group TodoSidebarNormal links to (nil = no highlight)

---@class TodoSidebar.Config
---@field width? integer Width of the sidebar (20-200)
---@field position? "left"|"right" Which side of the editor the sidebar opens on
---@field border? string|string[] Border style ("none", "single", "double", "rounded", "solid", "shadow" or a custom table)
---@field title? string Title shown in the top border
---@field scope? "global"|"project" One list for everything, or one list per project
---@field persist_file? string Storage file for the global list
---@field project_dir? string Directory holding per-project lists (scope = "project")
---@field root_markers? string[] Files/directories that mark a project root (scope = "project")
---@field pin_icon? string Icon shown before pinned items
---@field wrap? boolean Wrap long items instead of truncating them
---@field confirm_delete? boolean Ask for confirmation before deleting
---@field auto_show_help? boolean Show the help menu automatically when the list is empty
---@field undo_levels? integer How many changes can be undone
---@field highlights? TodoSidebar.Highlights
---@field keymaps? TodoSidebar.Keymaps

---@type TodoSidebar.Config
M.defaults = {
	width = 40,
	position = "right",
	border = "rounded",
	title = " CHECK LIST ",
	scope = "global",
	persist_file = vim.fn.stdpath("data") .. "/todo_sidebar.json",
	project_dir = vim.fn.stdpath("data") .. "/todo-sidebar",
	root_markers = { ".git" },
	pin_icon = " ",
	wrap = false,
	confirm_delete = true,
	auto_show_help = true,
	undo_levels = 50,
	highlights = {
		done = "Comment",
		pinned = "Special",
		normal = nil,
	},
	keymaps = {
		toggle = "<leader>td",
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
}

-- Merged with user options
M.current = vim.deepcopy(M.defaults)

--- Replace an invalid option with its default and warn
local function reset_option(key, label)
	vim.notify("TODO Sidebar: Invalid " .. label .. ", using default", vim.log.levels.WARN)
	M.current[key] = vim.deepcopy(M.defaults[key])
end

--- Setup configuration with user options
--- @param opts TodoSidebar.Config|nil User configuration options
--- @return TodoSidebar.Config The merged configuration
function M.setup(opts)
	if opts and type(opts) ~= "table" then
		error("Configuration must be a table")
	end

	M.current = vim.tbl_deep_extend("force", vim.deepcopy(M.defaults), opts or {})
	local cfg = M.current

	if type(cfg.width) ~= "number" or cfg.width < 20 or cfg.width > 200 then
		reset_option("width", "width")
	end

	if cfg.position ~= "left" and cfg.position ~= "right" then
		reset_option("position", "position")
	end

	local valid_borders = { none = true, single = true, double = true, rounded = true, solid = true, shadow = true }
	if type(cfg.border) == "string" and not valid_borders[cfg.border] then
		reset_option("border", "border style")
	end

	if cfg.scope ~= "global" and cfg.scope ~= "project" then
		reset_option("scope", "scope")
	end

	if type(cfg.undo_levels) ~= "number" or cfg.undo_levels < 0 then
		reset_option("undo_levels", "undo_levels")
	end

	if type(cfg.root_markers) ~= "table" or #cfg.root_markers == 0 then
		reset_option("root_markers", "root_markers")
	end

	-- Expand ~ and environment variables in paths
	for _, key in ipairs({ "persist_file", "project_dir" }) do
		if type(cfg[key]) == "string" then
			cfg[key] = vim.fn.expand(cfg[key])
		end
	end

	return cfg
end

--- Get current configuration
--- @return TodoSidebar.Config The current configuration
function M.get()
	return M.current
end

--- Get specific config value
--- @param key string The configuration key to retrieve
--- @return any The configuration value
function M.get_value(key)
	-- Explicit nil check so user-set `false` values are respected
	local value = M.current[key]
	if value == nil then
		return M.defaults[key]
	end
	return value
end

return M
