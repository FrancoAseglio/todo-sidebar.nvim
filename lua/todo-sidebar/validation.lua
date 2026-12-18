-- lua/todo-sidebar/validation.lua
local M = {}

-- Maximum allowed length for TODO text
M.MAX_TODO_LENGTH = 500

--- Validates and trims TODO text input
--- @param text string The text to validate
--- @return boolean, string|nil Success status and cleaned text or error message
function M.validate_todo_text(text)
	if not text or text == "" then
		return false, "TODO text cannot be empty"
	end

	-- Check length before trimming
	if #text > M.MAX_TODO_LENGTH then
		return false, string.format("TODO text is too long (max %d characters)", M.MAX_TODO_LENGTH)
	end

	-- Trim whitespace
	local trimmed = text:match("^%s*(.-)%s*$")

	if trimmed == "" then
		return false, "TODO text cannot be empty"
	end

	return true, trimmed
end

--- Validates yes/no confirmation input
--- @param input string|nil The user input
--- @return boolean True if confirmed (y/yes), false otherwise
function M.is_confirmed(input)
	if not input then
		return false
	end

	local lower = input:lower()
	return lower == "y" or lower == "yes"
end

--- Truncates text to a maximum display width, appending "…" if it was cut.
--- UTF-8 aware: never splits a multi-byte character, and accounts for wide chars.
--- @param text string Text to truncate
--- @param max_width number Maximum display width (including the ellipsis)
--- @return string Truncated text with ellipsis if needed
function M.truncate_for_display(text, max_width)
	if vim.fn.strdisplaywidth(text) <= max_width then
		return text
	end
	if max_width <= 1 then
		return "…"
	end

	local parts = {}
	local width = 0
	for i = 0, vim.fn.strchars(text) - 1 do
		local char = vim.fn.strcharpart(text, i, 1)
		local char_width = vim.fn.strdisplaywidth(char)
		if width + char_width > max_width - 1 then
			break
		end
		table.insert(parts, char)
		width = width + char_width
	end
	return table.concat(parts) .. "…"
end

return M
