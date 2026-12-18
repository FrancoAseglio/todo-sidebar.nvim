-- lua/todo-sidebar/ui.lua
local todo = require("todo-sidebar.todo")
local window = require("todo-sidebar.window")
local validation = require("todo-sidebar.validation")

local M = {}

--- Gets the current TODO item under the cursor
--- @return number|nil, table|nil Index in original array and the TODO item, or nil if invalid
function M.get_current_todo()
	if not window.is_valid() then
		return nil, nil
	end

	local line = window.get_cursor_line()
	if not line then
		return nil, nil
	end

	local real_index = todo.get_index_from_sorted_position(line)
	if not real_index then
		return nil, nil
	end

	local todos = todo.get_all()
	return real_index, todos[real_index]
end

--- Shows an input prompt and validates the result
--- @param prompt_config table Configuration for vim.ui.input
--- @param callback function Callback that receives (success, value_or_error)
function M.prompt_with_validation(prompt_config, callback)
	window.set_prompt_active(true)
	vim.ui.input(prompt_config, function(input)
		window.set_prompt_active(false)
		if not input or input == "" then
			return
		end

		local valid, result = validation.validate_todo_text(input)
		if valid then
			callback(true, result)
		else
			vim.notify("TODO Sidebar: " .. result, vim.log.levels.WARN)
			callback(false, result)
		end
	end)
end

--- Shows a confirmation prompt with yes/no
--- @param message string The question to ask
--- @param on_confirm function Callback to execute if confirmed
function M.confirm(message, on_confirm)
	window.set_prompt_active(true)
	vim.ui.input({
		prompt = message .. " (y/N): ",
	}, function(input)
		window.set_prompt_active(false)
		if validation.is_confirmed(input) then
			on_confirm()
		end
	end)
end

--- Shows a notification if condition is met, otherwise executes action
--- @param condition boolean Condition to check
--- @param message string Message to show if condition is true
--- @param action function Action to execute if condition is false
function M.notify_or_execute(condition, message, action)
	if condition then
		vim.notify(message, vim.log.levels.INFO)
	else
		action()
	end
end

--- Generic error handler for TODO operations
--- @param ok boolean Success status
--- @param err string|nil Error message
--- @param success_callback function|nil Callback to execute on success
function M.handle_todo_result(ok, err, success_callback)
	if ok then
		if success_callback then
			success_callback()
		end
	else
		vim.notify("TODO Sidebar: " .. tostring(err), vim.log.levels.ERROR)
	end
end

return M
