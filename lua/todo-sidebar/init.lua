-- lua/todo-sidebar/init.lua
local config = require("todo-sidebar.config")
local todo = require("todo-sidebar.todo")
local window = require("todo-sidebar.window")
local keymaps = require("todo-sidebar.keymaps")
local actions = require("todo-sidebar.actions")

local M = {}

-- ==========================
-- Public Module Functions
-- ==========================

--- Setup the plugin with custom configuration
--- @param opts table|nil Optional configuration table
function M.setup(opts)
	-- Validate and setup configuration
	local setup_ok, err = pcall(config.setup, opts)
	if not setup_ok then
		vim.notify("TODO Sidebar: Configuration error: " .. tostring(err), vim.log.levels.ERROR)
		return
	end

	-- Initialize TODO storage
	local init_ok, init_err = pcall(todo.init)
	if not init_ok then
		vim.notify("TODO Sidebar: Initialization error: " .. tostring(init_err), vim.log.levels.ERROR)
		return
	end

	-- Set up global keymaps
	keymaps.setup_global_keymaps(function()
		M.toggle()
	end)
end

--- Opens or closes the TODO sidebar window
function M.toggle()
	if window.is_valid() then
		M.close()
	else
		M.open()
	end
end

--- Opens the TODO sidebar
function M.open()
	local keymap_actions = {
		close = function()
			M.close()
		end,
		toggle_check = actions.toggle_check,
		add_item = actions.add_item,
		delete_item = actions.delete_item,
		toggle_pin = actions.toggle_pin,
		edit_item = actions.edit_item,
		show_help = actions.show_help,
		clear_completed = actions.clear_completed,
		undo = actions.undo,
	}

	-- Create window with error handling
	local ok, err = pcall(window.create, function(buf)
		keymaps.setup_buffer_keymaps(buf, keymap_actions)
	end, function()
		M.close()
	end)

	if not ok then
		vim.notify("TODO Sidebar: Failed to open window: " .. tostring(err), vim.log.levels.ERROR)
	end
end

--- Closes the floating sidebar window and cleans up state
function M.close()
	window.close()
end

--- Public API exposed for direct usage (optional)
M.toggle_check = actions.toggle_check
M.add_item = actions.add_item
M.delete_item = actions.delete_item
M.toggle_pin = actions.toggle_pin
M.edit_item = actions.edit_item
M.clear_completed = actions.clear_completed
M.undo = actions.undo
M.show_help = actions.show_help

--- Force re-rendering of the sidebar
function M.render()
	window.render()
end

return M