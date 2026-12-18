-- lua/todo-sidebar/display.lua
local config = require("todo-sidebar.config")
local todo = require("todo-sidebar.todo")
local validation = require("todo-sidebar.validation")
local highlights = require("todo-sidebar.highlights")
local api = vim.api
local M = {}

-- State for help display
local showing_help = false
local auto_shown_help = false -- Track if help was auto-shown
local ns_id = api.nvim_create_namespace("todo_sidebar")

-- Centers text within the sidebar window
--- @param text string Text to center
--- @return string Centered text with padding
local function center(text)
	local win_width = config.get_value("width")
	local display_width = vim.fn.strdisplaywidth(text)
	local padding = math.max(math.floor((win_width - display_width) / 2), 0)
	return string.rep(" ", padding) .. text
end

-- Help menu entries: { keymap config key, description }
local HELP_ENTRIES = {
	{ "add", "Add New ToDo" },
	{ "delete", "Delete ToDo" },
	{ "edit", "Edit Text" },
	{ "toggle_check", "Mark Done" },
	{ "pin", "Pin/UnPin" },
	{ "move_up", "Move Up" },
	{ "move_down", "Move Down" },
	{ "clear_completed", "Clear Done" },
	{ "undo", "Undo Action" },
	{ "redo", "Redo Action" },
	{ "quit", "Quit" },
	{ "help", "Toggle Help" },
}

--- Pads text on the right to the given display width
local function pad_right(text, width)
	return text .. string.rep(" ", width - vim.fn.strdisplaywidth(text))
end

--- Builds the help box from the current keymaps and window width
--- @return string[] Help menu lines
local function build_help_lines()
	local keymaps = config.get_value("keymaps")
	local rows = {}
	local key_width, desc_width = 0, 0

	for _, entry in ipairs(HELP_ENTRIES) do
		local key = keymaps[entry[1]]
		if key then
			table.insert(rows, { key, entry[2] })
			key_width = math.max(key_width, vim.fn.strdisplaywidth(key))
			desc_width = math.max(desc_width, vim.fn.strdisplaywidth(entry[2]))
		end
	end

	-- Inner content: " <key> → <desc> "
	local inner_width = key_width + desc_width + 5
	local title = " HELP "
	local left = math.floor((inner_width - #title) / 2)
	local lines = {
		"┌" .. string.rep("─", left) .. title .. string.rep("─", inner_width - left - #title) .. "┐",
	}
	for _, row in ipairs(rows) do
		table.insert(lines, "│ " .. pad_right(row[1], key_width) .. " → " .. pad_right(row[2], desc_width) .. " │")
	end
	table.insert(lines, "└" .. string.rep("─", inner_width) .. "┘")

	return vim.tbl_map(center, lines)
end

--- Text for the footer hint, based on the configured help key
--- @return string|nil Hint text, or nil if the help key is disabled
function M.hint()
	local key = config.get_value("keymaps").help
	return key and (" " .. key .. " for help ") or nil
end

--- Builds the list of lines to display in the sidebar: one per item, then the help box
--- @return string[], TodoSidebar.Item[] Display lines and sorted TODO items
function M.get_display_lines()
	local lines = {}
	local sorted = todo.get_sorted()
	local win_width = config.get_value("width")
	local wrap = config.get_value("wrap")
	local pin_icon = config.get_value("pin_icon")

	for position, item in ipairs(sorted) do
		local prefix = string.format("%2d. %s %s", position, item.done and "☑" or "☐", item.pinned and pin_icon or "")
		local text = item.text
		if not wrap then
			local available = math.max(win_width - vim.fn.strdisplaywidth(prefix), 1)
			text = validation.truncate_for_display(text, available)
		end
		table.insert(lines, prefix .. text)
	end

	if #sorted == 0 then
		table.insert(lines, center(" All clear — enjoy the calm!"))
	end

	-- Auto-show help when empty
	if #sorted == 0 and config.get_value("auto_show_help") and not showing_help then
		showing_help = true
		auto_shown_help = true
	end

	-- Auto-hide help when items are added (only if it was auto-shown)
	if #sorted > 0 and auto_shown_help and showing_help then
		showing_help = false
		auto_shown_help = false
	end

	if showing_help then
		table.insert(lines, "")
		vim.list_extend(lines, build_help_lines())
	end

	return lines, sorted
end

--- Determines the highlight group to use for a given TODO item based on state
--- @param item TodoSidebar.Item
--- @return string Highlight group name
local function get_highlight_group(item)
	if item.done then
		return highlights.groups.done
	end
	if item.pinned then
		return highlights.groups.pinned
	end
	return highlights.groups.normal
end

--- Renders the current state of the TODO list into a buffer
--- @param buf integer|nil Buffer handle to render to
function M.render(buf)
	if not buf or not api.nvim_buf_is_valid(buf) then
		return
	end

	local lines, sorted_todos = M.get_display_lines()

	vim.bo[buf].modifiable = true
	api.nvim_buf_set_lines(buf, 0, -1, false, lines)
	vim.bo[buf].modifiable = false
	api.nvim_buf_clear_namespace(buf, ns_id, 0, -1)

	for i, item in ipairs(sorted_todos) do
		api.nvim_buf_set_extmark(buf, ns_id, i - 1, 0, {
			end_row = i - 1,
			end_col = #lines[i],
			hl_group = get_highlight_group(item),
		})
	end
end

--- Toggle help display
function M.toggle_help()
	showing_help = not showing_help
	-- Clear auto-shown flag when manually toggled
	if showing_help then
		auto_shown_help = false
	end
end

--- Get namespace ID for highlights
--- @return integer Namespace ID
function M.get_namespace_id()
	return ns_id
end

return M
