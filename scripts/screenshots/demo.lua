-- scripts/screenshots/demo.lua
-- Neovim config for the README screenshots. Run by scripts/screenshots/render.py,
-- which sets SCENARIO, TODO_SIDEBAR_ROOT and TODO_SIDEBAR_DATA.
local root = vim.env.TODO_SIDEBAR_ROOT
local scenario = vim.env.SCENARIO

vim.opt.rtp:prepend(root)

-- A plain, recognisable editor: default colorscheme, line numbers, a code file open
vim.o.termguicolors = true
vim.o.background = "dark"
vim.cmd.colorscheme("default")
vim.o.number = true
vim.o.signcolumn = "yes"
vim.o.tabstop = 4
vim.o.showmode = false
vim.o.ruler = false
vim.o.swapfile = false
vim.opt.shortmess:append("I")

require("todo-sidebar").setup({
	scope = "project", -- shows the project name in the title
	project_dir = vim.env.TODO_SIDEBAR_DATA, -- a fresh, empty directory
})

-- Filetype detection is only enabled after this file runs, so open things on VimEnter
vim.api.nvim_create_autocmd("VimEnter", {
	once = true,
	callback = function()
		vim.cmd.edit("lua/todo-sidebar/todo.lua") -- relative, as the cwd is the repo
		pcall(vim.treesitter.start)
		vim.cmd("normal! 49Gzt")

		if scenario ~= "help" then
			local todo = require("todo-sidebar.todo")
			for _, text in ipairs({
				"Tag v0.2.0 after merging the PR",
				"Write release notes for project lists",
				"Add screenshots to the README",
				"Answer the issue about per-project lists and syncing between machines",
				"Fix flaky resize test on CI",
				"Update CHANGELOG",
			}) do
				todo.add(text)
			end
			todo.toggle_pin(1)
			todo.toggle_done(5)
			todo.toggle_done(6)
		end

		require("todo-sidebar").open()
		if scenario ~= "help" then
			require("todo-sidebar.window").set_cursor(3)
		end
	end,
})
