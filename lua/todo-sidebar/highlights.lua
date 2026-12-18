-- lua/todo-sidebar/highlights.lua
-- Defines the plugin's own highlight groups. Each one links to a standard group
-- by default, so colorschemes and users can restyle them with :highlight.
local config = require("todo-sidebar.config")
local api = vim.api
local M = {}

--- Highlight group names, keyed by role
M.groups = {
	done = "TodoSidebarDone",
	pinned = "TodoSidebarPinned",
	normal = "TodoSidebarNormal",
	hint = "TodoSidebarHint",
	title = "TodoSidebarTitle",
}

-- Links for roles that aren't configurable through `highlights`
local fixed_links = {
	hint = "Comment",
	title = "FloatTitle",
}

-- The link we last applied to each group, to tell our definitions from a colorscheme's
local applied = {}

--- (Re)links the groups. Groups that a colorscheme or the user defined are left alone.
function M.apply()
	local configured = config.get_value("highlights") or {}

	for role, group in pairs(M.groups) do
		local target = configured[role] or fixed_links[role]
		local current = api.nvim_get_hl(0, { name = group, link = true })
		local ours = vim.tbl_isempty(current)
			or (vim.tbl_count(current) == 1 and current.link ~= nil and current.link == applied[group])

		if ours then
			api.nvim_set_hl(0, group, target and { link = target } or {})
			applied[group] = target
		end
	end
end

--- Applies the groups now and again after every colorscheme change
function M.setup()
	M.apply()
	api.nvim_create_autocmd("ColorScheme", {
		group = api.nvim_create_augroup("TodoSidebarHighlights", { clear = true }),
		callback = M.apply,
	})
end

return M
