-- lua/todo-sidebar/actions.lua
local config = require("todo-sidebar.config")
local todo = require("todo-sidebar.todo")
local window = require("todo-sidebar.window")
local display = require("todo-sidebar.display")
local ui = require("todo-sidebar.ui")
local validation = require("todo-sidebar.validation")

local M = {}

--- Re-renders the sidebar and places the cursor sensibly
--- @param follow_id integer|nil Keep the cursor on this item, wherever it moved to
local function refresh(follow_id)
	window.render()
	local pos = follow_id and todo.position_of(follow_id)
	if pos then
		window.set_cursor(pos)
	else
		window.adjust_cursor(#todo.get_all())
	end
end

--- Runs fn with the storage index of the item with this id, or warns if it's gone.
--- Used after prompts: another Neovim instance may have changed the list meanwhile.
local function with_item(id, fn)
	local index = todo.index_of(id)
	if not index then
		vim.notify("TODO Sidebar: Item no longer exists", vim.log.levels.WARN)
		return
	end
	fn(index)
end

--- Toggle current line's TODO checkbox
function M.toggle_check()
	local index, item = ui.get_current_todo()
	if index then
		todo.toggle_done(index)
		refresh(item.id)
	end
end

--- Add a TODO from text, without prompting
--- @param text string
--- @return boolean ok
function M.add_text(text)
	local valid, result = validation.validate_todo_text(text)
	if not valid then
		vim.notify("TODO Sidebar: " .. result, vim.log.levels.WARN)
		return false
	end
	local item = todo.add(result)
	refresh(item.id)
	return true
end

--- Add a new TODO via input prompt
function M.add_item()
	ui.prompt_with_validation({ prompt = "New TODO: " }, function(success, result)
		if success then
			local ok, item = pcall(todo.add, result)
			ui.handle_todo_result(ok, item, function()
				refresh(item.id)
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
		with_item(item.id, function(current)
			todo.delete(current)
			refresh()
		end)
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
	local index, item = ui.get_current_todo()
	if index then
		todo.toggle_pin(index)
		refresh(item.id)
	end
end

--- Move the item under the cursor up or down
--- @param delta integer -1 for up, 1 for down
local function move(delta)
	local index = ui.get_current_todo()
	if not index then
		return
	end
	local new_pos = todo.move(index, delta)
	if new_pos then
		window.render()
		window.set_cursor(new_pos)
	end
end

function M.move_up()
	move(-1)
end

function M.move_down()
	move(1)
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
			with_item(item.id, function(current)
				local ok, err = pcall(todo.update_text, current, result)
				ui.handle_todo_result(ok, err, function()
					refresh(item.id)
				end)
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

	ui.notify_or_execute(cleared == 0, "TODO Sidebar: No completed items to clear", function()
		vim.notify(
			string.format("TODO Sidebar: Cleared %d completed item%s", cleared, cleared > 1 and "s" or ""),
			vim.log.levels.INFO
		)
		refresh()
	end)
end

--- Runs an undo/redo step and reports the result
local function history(step)
	local success, message = step()
	vim.notify("TODO Sidebar: " .. message, success and vim.log.levels.INFO or vim.log.levels.WARN)
	if success then
		refresh()
	end
end

--- Undo the last change
function M.undo()
	history(todo.undo)
end

--- Redo the last undone change
function M.redo()
	history(todo.redo)
end

return M
