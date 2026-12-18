local h = require("helpers")
local api = vim.api

local DEFAULT_KEYS = { "a", "d", "e", "x", "p", "K", "J", "c", "u", "<C-R>", "q", "?" }

--- True if a normal-mode mapping exists for lhs in the current buffer (or globally)
local function mapped(lhs)
	return next(vim.fn.maparg(lhs, "n", false, true)) ~= nil
end

describe("keymaps", function()
	it("sets the global toggle mapping", function()
		h.reset()
		h.ok(mapped("<leader>td"))
	end)

	it("sets buffer-local mappings in the sidebar only", function()
		local plugin = h.reset()
		plugin.open()
		for _, key in ipairs(DEFAULT_KEYS) do
			h.ok(mapped(key), "missing mapping for " .. key)
		end
		local buf = h.mod("window").get_handles()
		h.eq(#DEFAULT_KEYS, #api.nvim_buf_get_keymap(buf, "n"))
	end)

	it("gives every sidebar mapping a description", function()
		local plugin = h.reset()
		plugin.open()
		local buf = h.mod("window").get_handles()
		for _, map in ipairs(api.nvim_buf_get_keymap(buf, "n")) do
			h.ok(map.desc and map.desc:find("^TODO Sidebar: "), "no desc for " .. map.lhs)
		end
	end)

	it("uses custom keys and skips disabled ones", function()
		local plugin = h.reset({ keymaps = { add = "<leader>na", undo = false } })
		plugin.open()
		h.ok(mapped("<leader>na"))
		h.ok(not mapped("a"))
		h.ok(not mapped("u"))
	end)

	it("does not error when the global toggle is disabled", function()
		h.reset({ keymaps = { toggle = false } })
		h.eq({}, h.notifications)
	end)

	it("pressing the mapped keys runs the actions", function()
		local plugin = h.reset()
		h.add("A", "B")
		plugin.open()
		api.nvim_feedkeys("x", "x", false)
		h.eq(true, h.mod("todo").get_all()[1].done)
		api.nvim_feedkeys("J", "x", false)
		h.eq({ "B", "A" }, h.sorted_texts())
		api.nvim_feedkeys("u", "x", false)
		h.eq({ "A", "B" }, h.sorted_texts())
		api.nvim_feedkeys(api.nvim_replace_termcodes("<C-r>", true, false, true), "x", false)
		h.eq({ "B", "A" }, h.sorted_texts())
	end)
end)
