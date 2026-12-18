-- lua/todo-sidebar/window.lua
local config = require("todo-sidebar.config")
local display = require("todo-sidebar.display")
local highlights = require("todo-sidebar.highlights")
local persistence = require("todo-sidebar.persistence")
local validation = require("todo-sidebar.validation")
local api = vim.api
local M = {}

-- Window state
local buf, win
-- True while an input/confirm prompt is open, so floating input UIs
-- (snacks.input, dressing.nvim, noice) don't trigger auto-close
local prompt_active = false

--- Mark whether a prompt is currently open (suspends auto-close)
--- @param active boolean
function M.set_prompt_active(active)
	prompt_active = active
end

--- Returns true if the sidebar window is currently open and valid
--- @return boolean
function M.is_valid()
	return win ~= nil and api.nvim_win_is_valid(win)
end

--- Get current buffer and window handles
--- @return integer|nil, integer|nil Buffer handle and window handle
function M.get_handles()
	return buf, win
end

--- Number of screen rows used by the tabline at the top
local function tabline_rows()
	local stal = vim.o.showtabline
	return (stal == 2 or (stal == 1 and #api.nvim_list_tabpages() > 1)) and 1 or 0
end

--- Number of screen rows used by the statusline above the command line
local function statusline_rows()
	local ls = vim.o.laststatus
	if ls == 2 or ls == 3 then
		return 1
	end
	if ls == 1 then
		local normal_wins = vim.tbl_filter(function(w)
			return api.nvim_win_get_config(w).relative == ""
		end, api.nvim_tabpage_list_wins(0))
		return #normal_wins > 1 and 1 or 0
	end
	return 0
end

--- Title text, with the project name appended in project scope
local function get_title(width)
	local title = config.get_value("title")
	if config.get_value("scope") == "project" then
		title = title .. "· " .. vim.fs.basename(persistence.project_root()) .. " "
	end
	return validation.truncate_for_display(title, math.max(width - 2, 1))
end

--- Constructs the floating window configuration so the sidebar fills the space
--- between the tabline and the statusline/command line
--- @return table Window configuration for nvim_open_win
local function get_window_config()
	local cfg = config.get()
	local has_border = cfg.border ~= "none"
	local border_size = has_border and 2 or 0

	local top = tabline_rows()
	local height = vim.o.lines - top - statusline_rows() - vim.o.cmdheight - border_size
	local width = math.min(cfg.width, vim.o.columns - border_size)
	local col = cfg.position == "right" and vim.o.columns - width - border_size or 0

	local win_config = {
		relative = "editor",
		width = math.max(width, 1),
		height = math.max(height, 1),
		row = top,
		col = math.max(col, 0),
		style = "minimal",
		border = cfg.border,
	}

	-- Neovim only allows a title/footer when the window has a border
	if has_border then
		win_config.title = { { get_title(width), highlights.groups.title } }
		win_config.title_pos = "center"
		local hint = display.hint()
		if hint then
			win_config.footer = { { hint, highlights.groups.hint } }
			win_config.footer_pos = "center"
		end
	end

	return win_config
end

--- Creates the buffer with appropriate settings
--- @return integer Buffer handle
local function create_buffer()
	local buffer = api.nvim_create_buf(false, true)

	vim.bo[buffer].buftype = "nofile"
	vim.bo[buffer].bufhidden = "wipe" -- Free the buffer when the window closes
	vim.bo[buffer].swapfile = false
	vim.bo[buffer].filetype = "todo-sidebar"
	-- Lets 'breakindentopt' align wrapped lines with the text after " 1. ☐ "
	vim.bo[buffer].formatlistpat = [[^\s*\d\+\.\s\S\s]]

	return buffer
end

--- Applies window-local options
local function set_window_options()
	local wo = vim.wo[win]
	wo.cursorline = true
	wo.wrap = config.get_value("wrap")
	if wo.wrap then
		wo.linebreak = true
		wo.breakindent = true
		wo.breakindentopt = "list:-1"
	end
end

--- Sets up auto-close behavior when leaving the buffer
--- @param buffer integer Buffer handle
--- @param close_callback function Callback to execute when leaving buffer
local function setup_auto_close(buffer, close_callback)
	api.nvim_create_autocmd("BufLeave", {
		buffer = buffer,
		callback = function()
			vim.defer_fn(function()
				if not prompt_active and M.is_valid() and api.nvim_get_current_win() ~= win then
					close_callback()
				end
			end, 50)
		end,
	})
end

--- Sets up window resize handling to reposition the window
local function setup_resize_handler()
	api.nvim_create_autocmd("VimResized", {
		group = api.nvim_create_augroup("TodoSidebarResize", { clear = true }),
		callback = function()
			if M.is_valid() then
				api.nvim_win_set_config(win, get_window_config())
				display.render(buf)
			end
		end,
	})
end

--- Creates and opens the floating sidebar window
--- @param keymap_callback function|nil Callback to set up buffer keymaps
--- @param close_callback function|nil Callback to execute when closing
--- @return integer, integer Buffer and window handles
function M.create(keymap_callback, close_callback)
	buf = create_buffer()
	win = api.nvim_open_win(buf, true, get_window_config())
	set_window_options()

	if keymap_callback then
		keymap_callback(buf)
	end

	setup_auto_close(buf, close_callback or M.close)
	setup_resize_handler()
	display.render(buf)

	return buf, win
end

--- Closes the floating sidebar window and cleans up state
function M.close()
	if M.is_valid() then
		api.nvim_win_close(win, true)
	end
	win, buf = nil, nil
	pcall(api.nvim_del_augroup_by_name, "TodoSidebarResize")
end

--- Get current cursor position in the window
--- @return integer|nil Line number (1-indexed) or nil if window is invalid
function M.get_cursor_line()
	if not M.is_valid() then
		return nil
	end
	return api.nvim_win_get_cursor(win)[1]
end

--- Move the cursor to a line, clamped to the buffer
--- @param line integer
function M.set_cursor(line)
	if not M.is_valid() then
		return
	end
	local last = api.nvim_buf_line_count(buf)
	api.nvim_win_set_cursor(win, { math.min(math.max(line, 1), last), 0 })
end

--- Adjust cursor position to stay within valid lines
--- @param num_items integer Number of TODO items
function M.adjust_cursor(num_items)
	if not M.is_valid() then
		return
	end

	local current_line = api.nvim_win_get_cursor(win)[1]
	if num_items == 0 then
		M.set_cursor(1)
	elseif current_line > num_items then
		M.set_cursor(num_items)
	end
end

--- Force re-render of the window content
function M.render()
	display.render(buf)
end

return M
