local h = require("helpers")
local api = vim.api

local function link_of(group)
	return api.nvim_get_hl(0, { name = group, link = true }).link
end

describe("highlights", function()
	it("links the plugin's groups to standard groups by default", function()
		h.reset()
		h.eq("Comment", link_of("TodoSidebarDone"))
		h.eq("Special", link_of("TodoSidebarPinned"))
		h.eq("Comment", link_of("TodoSidebarHint"))
		h.eq("FloatTitle", link_of("TodoSidebarTitle"))
		h.eq({}, api.nvim_get_hl(0, { name = "TodoSidebarNormal" }))
	end)

	it("links to the groups given in the highlights option", function()
		h.reset({ highlights = { done = "NonText", normal = "Identifier" } })
		h.eq("NonText", link_of("TodoSidebarDone"))
		h.eq("Identifier", link_of("TodoSidebarNormal"))
	end)

	it("does not override a group a colorscheme or the user defined", function()
		h.reset()
		api.nvim_set_hl(0, "TodoSidebarDone", { fg = "#ff0000" })
		h.mod("highlights").apply()
		h.eq(0xff0000, api.nvim_get_hl(0, { name = "TodoSidebarDone" }).fg)
	end)

	it("restores its links after a colorscheme clears highlights", function()
		h.reset()
		vim.cmd("highlight clear")
		vim.cmd("doautocmd ColorScheme")
		h.eq("Comment", link_of("TodoSidebarDone"))
	end)

	it("re-links when setup is called again with different options", function()
		h.reset()
		h.eq("Comment", link_of("TodoSidebarDone"))
		require("todo-sidebar").setup({ persist_file = h.file, highlights = { done = "NonText" } })
		h.eq("NonText", link_of("TodoSidebarDone"))
	end)
end)
