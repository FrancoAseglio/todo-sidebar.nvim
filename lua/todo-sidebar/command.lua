-- lua/todo-sidebar/command.lua
-- Implementation of the :TodoSidebar user command (registered in plugin/todo-sidebar.lua).
local M = {}

local function plugin()
	return require("todo-sidebar")
end

--- Subcommands: name -> function(args_string)
M.subcommands = {
	toggle = function()
		plugin().toggle()
	end,
	open = function()
		plugin().open()
	end,
	close = function()
		plugin().close()
	end,
	add = function(text)
		if text == "" then
			plugin().add_item()
		elseif plugin().add_text(text) then
			vim.notify("TODO Sidebar: Added '" .. vim.trim(text) .. "'", vim.log.levels.INFO)
		end
	end,
	clear = function()
		plugin().clear_completed()
	end,
	undo = function()
		plugin().undo()
	end,
	redo = function()
		plugin().redo()
	end,
}

--- Runs the command
--- @param opts table Command options from nvim_create_user_command
function M.run(opts)
	local name, rest = opts.args:match("^%s*(%S*)%s*(.-)%s*$")
	if name == "" then
		name = "toggle"
	end

	local subcommand = M.subcommands[name]
	if not subcommand then
		vim.notify("TODO Sidebar: Unknown subcommand '" .. name .. "'", vim.log.levels.ERROR)
		return
	end
	subcommand(rest)
end

--- Completes subcommand names
--- @param arg_lead string
--- @param cmd_line string
--- @return string[]
function M.complete(arg_lead, cmd_line)
	-- Only complete the first argument
	if cmd_line:match("^%S+%s+%S+%s") then
		return {}
	end
	local names = vim.tbl_keys(M.subcommands)
	table.sort(names)
	return vim.tbl_filter(function(name)
		return vim.startswith(name, arg_lead)
	end, names)
end

return M
