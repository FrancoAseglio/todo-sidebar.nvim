-- lua/todo-sidebar/keymaps.lua
local config = require("todo-sidebar.config")
local M = {}

--- Set up buffer-local keymaps for the sidebar
--- @param buf number Buffer handle
--- @param actions table Table of action functions
function M.setup_buffer_keymaps(buf, actions)
	local keymaps = config.get_value("keymaps")

	-- A keymap set to false (or nil) is skipped, so users can disable it
	local function map(lhs, fn, desc)
		if lhs then
			vim.keymap.set("n", lhs, fn, { buffer = buf, silent = true, desc = "TODO Sidebar: " .. desc })
		end
	end

	map(keymaps.quit, actions.close, "Close")
	map(keymaps.toggle_check, actions.toggle_check, "Mark done")
	map(keymaps.add, actions.add_item, "Add")
	map(keymaps.delete, actions.delete_item, "Delete")
	map(keymaps.pin, actions.toggle_pin, "Pin/unpin")
	map(keymaps.move_up, actions.move_up, "Move up")
	map(keymaps.move_down, actions.move_down, "Move down")
	map(keymaps.edit, actions.edit_item, "Edit")
	map(keymaps.help, actions.show_help, "Toggle help")
	map(keymaps.clear_completed, actions.clear_completed, "Clear done")
	map(keymaps.undo, actions.undo, "Undo")
	map(keymaps.redo, actions.redo, "Redo")
end

--- Set up global keymaps for the plugin
--- @param toggle_callback function Callback to execute when toggling the sidebar
function M.setup_global_keymaps(toggle_callback)
	local keymaps = config.get_value("keymaps")

	if keymaps.toggle then
		vim.keymap.set("n", keymaps.toggle, toggle_callback, {
			desc = "Toggle TODO Sidebar",
		})
	end
end

return M
