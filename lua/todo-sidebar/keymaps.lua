-- lua/todo-sidebar/keymaps.lua
local config = require("todo-sidebar.config")
local M = {}

--- Set up buffer-local keymaps for the sidebar
--- @param buf number Buffer handle
--- @param actions table Table of action functions
function M.setup_buffer_keymaps(buf, actions)
	local opts = { buffer = buf, silent = true }
	local keymaps = config.get_value("keymaps") or config.defaults.keymaps

	vim.keymap.set("n", keymaps.quit, actions.close, opts)
	vim.keymap.set("n", keymaps.toggle_check, actions.toggle_check, opts)
	vim.keymap.set("n", keymaps.add, actions.add_item, opts)
	vim.keymap.set("n", keymaps.delete, actions.delete_item, opts)
	vim.keymap.set("n", keymaps.pin, actions.toggle_pin, opts)
	vim.keymap.set("n", keymaps.edit, actions.edit_item, opts)
	vim.keymap.set("n", keymaps.help, actions.show_help, opts)
	vim.keymap.set("n", keymaps.clear_completed, actions.clear_completed, opts)
	vim.keymap.set("n", keymaps.undo, actions.undo, opts)
end

--- Set up global keymaps for the plugin
--- @param toggle_callback function Callback to execute when toggling the sidebar
function M.setup_global_keymaps(toggle_callback)
	local keymaps = config.get_value("keymaps") or config.defaults.keymaps

	vim.keymap.set("n", keymaps.toggle, toggle_callback, {
		desc = "Toggle TODO Sidebar",
	})
end

return M

