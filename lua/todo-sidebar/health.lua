-- lua/todo-sidebar/health.lua
-- :checkhealth todo-sidebar
local M = {}

function M.check()
	local health = vim.health
	health.start("todo-sidebar.nvim")

	if vim.fn.has("nvim-0.10") == 1 then
		health.ok("Neovim " .. tostring(vim.version()))
	else
		health.error("Neovim 0.10 or newer is required")
		return
	end

	local plugin = require("todo-sidebar")
	if plugin.is_configured() then
		health.ok("setup() has been called")
	else
		health.warn("setup() has not been called: using defaults, and the toggle keymap is not set", {
			'Call require("todo-sidebar").setup() in your config, or use :TodoSidebar',
		})
	end

	local config = require("todo-sidebar.config")
	local persistence = require("todo-sidebar.persistence")

	local scope = config.get_value("scope")
	health.info("Scope: " .. scope)
	if scope == "project" then
		health.info("Project root: " .. persistence.project_root())
	end

	local file = persistence.get_file()
	health.info("Storage file: " .. file)

	local dir = vim.fn.fnamemodify(file, ":h")
	if vim.fn.isdirectory(dir) == 0 then
		health.ok("Storage directory will be created on first save: " .. dir)
	elseif vim.fn.filewritable(dir) == 2 then
		health.ok("Storage directory is writable")
	else
		health.error("Storage directory is not writable: " .. dir)
	end

	if vim.fn.filereadable(file) == 1 then
		local items, ok = persistence.load_todos(file)
		if ok then
			health.ok(string.format("Storage file is valid (%d item%s)", #items, #items == 1 and "" or "s"))
		else
			health.error("Storage file could not be read or is not valid JSON", {
				"Fix or remove the file; the plugin will overwrite it on the next change",
			})
		end
	else
		health.info("No storage file yet (it is created when you add the first item)")
	end
end

return M
