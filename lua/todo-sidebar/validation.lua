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

--- Truncates text for display purposes
--- @param text string Text to truncate
--- @param max_length number Maximum length
--- @return string Truncated text with ellipsis if needed
function M.truncate_for_display(text, max_length)
	if #text <= max_length then
		return text
	end

	return text:sub(1, max_length) .. "..."
end

return M