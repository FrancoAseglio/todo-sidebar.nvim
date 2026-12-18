-- tests/helpers.lua
-- Shared test utilities: isolated plugin setup, stubs, and assertions.
local api = vim.api

local M = {}

--- Notifications captured from vim.notify: { msg = string, level = number }
M.notifications = {}
--- Options passed to every vim.ui.input call
M.prompts = {}

local input_queue = {}
local initial_cwd = vim.fn.getcwd()

-- Register :TodoSidebar like a plugin manager would (-u NONE skips plugin/)
vim.cmd.runtime("plugin/todo-sidebar.lua")

-- Capture notifications instead of printing them
vim.notify = function(msg, level)
	table.insert(M.notifications, { msg = msg, level = level })
end

-- Answer prompts synchronously from the queue (empty queue = user cancelled)
vim.ui.input = function(opts, on_confirm)
	table.insert(M.prompts, opts)
	on_confirm(table.remove(input_queue, 1))
end

--- Queue answers for the next vim.ui.input prompts
function M.answer(...)
	vim.list_extend(input_queue, { ... })
end

--- Reset all plugin state and run setup() with an isolated storage file
--- @param opts table|nil Extra setup options
--- @return table The plugin module
function M.reset(opts)
	-- Close any floating windows left by a previous test
	for _, win in ipairs(api.nvim_list_wins()) do
		if api.nvim_win_get_config(win).relative ~= "" then
			pcall(api.nvim_win_close, win, true)
		end
	end
	pcall(api.nvim_del_augroup_by_name, "TodoSidebarResize")
	vim.cmd("silent! tabonly! | silent! only!")
	vim.fn.chdir(initial_cwd)

	-- Highlight groups outlive module reloads; clear them like a fresh Neovim
	for _, group in ipairs({
		"TodoSidebarDone",
		"TodoSidebarPinned",
		"TodoSidebarNormal",
		"TodoSidebarHint",
		"TodoSidebarTitle",
	}) do
		api.nvim_set_hl(0, group, {})
	end

	-- Unload plugin modules so module-level state starts fresh
	for name in pairs(package.loaded) do
		if name == "todo-sidebar" or name:find("^todo%-sidebar%.") then
			package.loaded[name] = nil
		end
	end

	M.notifications, M.prompts, input_queue = {}, {}, {}
	vim.o.columns, vim.o.lines = 120, 40
	vim.o.showtabline, vim.o.laststatus, vim.o.cmdheight = 1, 2, 1

	M.dir = vim.fn.tempname()
	vim.fn.mkdir(M.dir, "p")
	M.file = M.dir .. "/todos.json"

	local plugin = require("todo-sidebar")
	plugin.setup(vim.tbl_deep_extend("force", { persist_file = M.file }, opts or {}))
	return plugin
end

--- Shorthand for require("todo-sidebar.<name>")
function M.mod(name)
	return require("todo-sidebar." .. name)
end

--- Add several TODOs by text
function M.add(...)
	for _, text in ipairs({ ... }) do
		M.mod("todo").add(text)
	end
end

--- Texts of all TODOs in storage order
function M.texts()
	return vim.tbl_map(function(item)
		return item.text
	end, M.mod("todo").get_all())
end

--- Decoded contents of the storage file
function M.saved(file)
	return vim.json.decode(table.concat(vim.fn.readfile(file or M.file), "\n"))
end

--- Simulates another Neovim instance writing the storage file
--- @param items table Items to write
--- @param file string|nil Defaults to the global storage file
function M.write_external(items, file)
	file = file or M.file
	-- Make sure the modification stamp differs even on coarse-mtime filesystems
	vim.wait(20)
	vim.fn.writefile({ vim.json.encode(items) }, file)
end

--- Display text of the visible TODO lines (sorted order)
function M.sorted_texts()
	return vim.tbl_map(function(item)
		return item.text
	end, M.mod("todo").get_sorted())
end

--- Lines currently shown in the sidebar buffer
function M.buf_lines()
	local buf = M.mod("window").get_handles()
	return api.nvim_buf_get_lines(buf, 0, -1, false)
end

--- Move the sidebar cursor to a line (1-indexed)
function M.cursor(line)
	local _, win = M.mod("window").get_handles()
	api.nvim_win_set_cursor(win, { line, 0 })
end

--- True if a notification containing `text` (and matching `level`, if given) was sent
function M.notified(text, level)
	for _, n in ipairs(M.notifications) do
		if n.msg:find(text, 1, true) and (level == nil or n.level == level) then
			return true
		end
	end
	return false
end

-- ==========================
-- Assertions
-- ==========================

function M.eq(expected, actual, msg)
	if not vim.deep_equal(expected, actual) then
		error(
			string.format("%sexpected %s, got %s", msg and (msg .. ": ") or "", vim.inspect(expected), vim.inspect(actual)),
			2
		)
	end
end

function M.ok(value, msg)
	if not value then
		error(msg or "expected a truthy value", 2)
	end
end

return M
