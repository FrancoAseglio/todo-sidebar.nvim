-- lua/todo-sidebar/persistence.lua
local config = require("todo-sidebar.config")
local uv = vim.uv or vim.loop
local M = {}

--- Finds the root of the project containing the current working directory
--- @return string Project root (falls back to the cwd when no marker is found)
function M.project_root()
	local cwd = vim.fs.normalize(uv.cwd())
	local marker = vim.fs.find(config.get_value("root_markers"), { upward = true, path = cwd, limit = 1 })[1]
	return marker and vim.fs.dirname(marker) or cwd
end

--- Returns the storage file for the current scope
--- @return string Absolute path of the JSON file holding the active list
function M.get_file()
	if config.get_value("scope") == "project" then
		-- Encode the root path into a flat file name, like Vim's undodir does
		local name = (M.project_root():gsub("[\\/:]", "%%"))
		return config.get_value("project_dir") .. "/" .. name .. ".json"
	end
	return config.get_value("persist_file")
end

--- Returns a value that changes whenever the file is modified (nil if it doesn't exist)
--- @param file string
--- @return string|nil
function M.stamp(file)
	local stat = uv.fs_stat(file)
	if not stat then
		return nil
	end
	return string.format("%d.%d:%d", stat.mtime.sec, stat.mtime.nsec, stat.size)
end

--- Loads TODO items from disk
--- @param file string|nil File to read (defaults to the current scope's file)
--- @return table items List of TODO items (empty if missing or invalid)
--- @return boolean ok False if the file exists but could not be read or parsed
function M.load_todos(file)
	file = file or M.get_file()

	local handle, err = io.open(file, "r")
	if not handle then
		-- A missing file is expected on first run
		if err and not err:match("No such file") then
			vim.notify("TODO Sidebar: Could not open file: " .. err, vim.log.levels.WARN)
			return {}, false
		end
		return {}, true
	end

	local content = handle:read("*a")
	handle:close()

	if not content then
		vim.notify("TODO Sidebar: Failed to read file: " .. file, vim.log.levels.ERROR)
		return {}, false
	end

	if content == "" then
		return {}, true
	end

	local decode_ok, data = pcall(vim.json.decode, content)
	if not decode_ok or type(data) ~= "table" or (next(data) ~= nil and not vim.islist(data)) then
		vim.notify("TODO Sidebar: Invalid JSON in save file, starting fresh", vim.log.levels.WARN)
		return {}, false
	end

	return data, true
end

--- Persists a list of TODOs to disk in JSON format
--- @param todos table List of TODO items to save
--- @param file string|nil File to write (defaults to the current scope's file)
--- @return boolean True if save was successful, false otherwise
function M.save_todos(todos, file)
	if type(todos) ~= "table" then
		vim.notify("TODO Sidebar: Invalid data type for save", vim.log.levels.ERROR)
		return false
	end

	file = file or M.get_file()

	-- Ensure directory exists
	local dir = vim.fn.fnamemodify(file, ":h")
	if vim.fn.isdirectory(dir) == 0 and vim.fn.mkdir(dir, "p") == 0 then
		vim.notify("TODO Sidebar: Could not create directory: " .. dir, vim.log.levels.ERROR)
		return false
	end

	local encode_ok, json_str = pcall(vim.json.encode, todos)
	if not encode_ok then
		vim.notify("TODO Sidebar: Failed to encode data: " .. tostring(json_str), vim.log.levels.ERROR)
		return false
	end

	-- Write to a temp file first, then rename over the real file. The rename is
	-- atomic, so a crash mid-write can never leave a truncated/empty save file.
	local tmp_file = file .. ".tmp"
	local handle, err = io.open(tmp_file, "w")
	if not handle then
		vim.notify("TODO Sidebar: Could not open file for writing: " .. tostring(err), vim.log.levels.ERROR)
		return false
	end

	local write_ok, write_err = handle:write(json_str)
	local close_ok, close_err = handle:close()

	if not write_ok or not close_ok then
		os.remove(tmp_file)
		vim.notify("TODO Sidebar: Failed to write file: " .. tostring(write_err or close_err), vim.log.levels.ERROR)
		return false
	end

	local rename_ok, rename_err = uv.fs_rename(tmp_file, file)
	if not rename_ok then
		os.remove(tmp_file)
		vim.notify("TODO Sidebar: Failed to save file: " .. tostring(rename_err), vim.log.levels.ERROR)
		return false
	end

	return true
end

return M
