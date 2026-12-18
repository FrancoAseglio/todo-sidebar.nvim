-- lua/todo-sidebar/init.lua
-- Entry point. Kept light on purpose: setup() only stores the config and sets the
-- global keymap; everything else is loaded the first time the sidebar is used.
local config = require("todo-sidebar.config")

local M = {}

local configured = false

-- ==========================
-- Public Module Functions
-- ==========================

--- Setup the plugin with custom configuration
--- @param opts TodoSidebar.Config|nil Optional configuration table
function M.setup(opts)
	local ok, err = pcall(config.setup, opts)
	if not ok then
		vim.notify("TODO Sidebar: Configuration error: " .. tostring(err), vim.log.levels.ERROR)
		return
	end
	configured = true

	require("todo-sidebar.highlights").setup()
	require("todo-sidebar.keymaps").setup_global_keymaps(M.toggle)
end

--- Makes the plugin usable without an explicit setup() call (e.g. from :TodoSidebar).
--- Uses default options but does not create the global keymap.
function M.ensure_setup()
	if not configured then
		config.setup()
		configured = true
		require("todo-sidebar.highlights").setup()
	end
end

--- Whether setup() (or ensure_setup()) has run
--- @return boolean
function M.is_configured()
	return configured
end

--- Opens or closes the TODO sidebar window
function M.toggle()
	if require("todo-sidebar.window").is_valid() then
		M.close()
	else
		M.open()
	end
end

--- Opens the TODO sidebar (focuses it if already open)
function M.open()
	M.ensure_setup()
	local window = require("todo-sidebar.window")
	if window.is_valid() then
		local _, win = window.get_handles()
		vim.api.nvim_set_current_win(win)
		return
	end

	local actions = require("todo-sidebar.actions")
	local keymap_actions = vim.tbl_extend("force", actions, { close = M.close })

	local ok, err = pcall(window.create, function(buf)
		require("todo-sidebar.keymaps").setup_buffer_keymaps(buf, keymap_actions)
	end, M.close)

	if not ok then
		vim.notify("TODO Sidebar: Failed to open window: " .. tostring(err), vim.log.levels.ERROR)
	end
end

--- Closes the floating sidebar window
function M.close()
	if package.loaded["todo-sidebar.window"] then
		require("todo-sidebar.window").close()
	end
end

--- Force re-rendering of the sidebar
function M.render()
	require("todo-sidebar.window").render()
end

--- Public API exposed for direct usage (optional). Each loads the actions module on first call.
for _, name in ipairs({
	"toggle_check",
	"add_item",
	"add_text",
	"delete_item",
	"toggle_pin",
	"move_up",
	"move_down",
	"edit_item",
	"clear_completed",
	"undo",
	"redo",
	"show_help",
}) do
	M[name] = function(...)
		M.ensure_setup()
		return require("todo-sidebar.actions")[name](...)
	end
end

return M
