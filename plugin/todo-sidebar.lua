-- plugin/todo-sidebar.lua
-- Registers the :TodoSidebar command. The plugin's modules load only when it's used.
if vim.g.loaded_todo_sidebar then
	return
end
vim.g.loaded_todo_sidebar = true

vim.api.nvim_create_user_command("TodoSidebar", function(opts)
	require("todo-sidebar.command").run(opts)
end, {
	nargs = "*",
	desc = "TODO Sidebar: toggle | open | close | add [text] | clear | undo | redo",
	complete = function(arg_lead, cmd_line)
		return require("todo-sidebar.command").complete(arg_lead, cmd_line)
	end,
})
