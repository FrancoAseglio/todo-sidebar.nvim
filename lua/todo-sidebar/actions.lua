-- lua/todo-sidebar/actions.lua
local config = require("todo-sidebar.config")
local todo = require("todo-sidebar.todo")
local window = require("todo-sidebar.window")
local display = require("todo-sidebar.display")
local ui = require("todo-sidebar.ui")
local validation = require("todo-sidebar.validation")

local M = {}

--- Toggle current line's TODO checkbox
function M.toggle_check()
	local index, item = ui.get_current_todo()
	if index then
		todo.toggle_done(index)
		window.render()
	end
end

--- Add a new TODO via input prompt
function M.add_item()
	ui.prompt_with_validation({ prompt = "New TODO: " }, function(success, result)
		if success then
			local ok, err = pcall(todo.add, result)
			ui.handle_todo_result(ok, err, function()
				window.render()
			end)
		end
	end)
end

--- Delete the selected TODO
function M.delete_item()
	local index, item = ui.get_current_todo()
	if not index or not item then
		return
	end

	local delete_fn = function()
		todo.delete(index)
		local remaining = #todo.get_all()
		window.render()
		window.adjust_cursor(remaining)
	end

	if config.get_value("confirm_delete") then
		local truncated = validation.truncate_for_display(item.text, 40)
		ui.confirm("Delete '" .. truncated .. "'?", delete_fn)
	else
		delete_fn()
	end
end

--- Toggle the pinned state of the TODO item under the cursor
function M.toggle_pin()
	local index = ui.get_current_todo()
	if index then
		todo.toggle_pin(index)
		window.render()
	end
end

--- Edit selected TODO item
function M.edit_item()
	local index, item = ui.get_current_todo()
	if not index or not item then
		return
	end

	ui.prompt_with_validation({
		prompt = "Edit TODO: ",
		default = item.text,
	}, function(success, result)
		if success then
			local ok, err = pcall(todo.update_text, index, result)
			ui.handle_todo_result(ok, err, function()
				window.render()
			end)
		end
	end)
end

--- Show or hide the help popup
function M.show_help()
	display.toggle_help()
	window.render()
end

--- Clear all completed TODOs
function M.clear_completed()
	local cleared = todo.clear_completed()

	ui.notify_or_execute(
		cleared == 0,
		"TODO Sidebar: No completed items to clear",
		function()
			vim.notify(
				string.format("TODO Sidebar: Cleared %d completed item%s", cleared, cleared > 1 and "s" or ""),
				vim.log.levels.INFO
			)
			local remaining = #todo.get_all()
			window.render()
			window.adjust_cursor(remaining)
		end
	)
end

--- Undo last delete, edit, or clear operation
function M.undo()
	local success, message = todo.undo()
	local level = success and vim.log.levels.INFO or vim.log.levels.WARN
	vim.notify("TODO Sidebar: " .. message, level)

	if success then
		window.render()
	end
end

return M
