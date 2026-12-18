local h = require("helpers")
local api = vim.api

--- Concatenated text of a title/footer chunk list
local function chunk_text(chunks)
	if type(chunks) ~= "table" then
		return chunks
	end
	return table.concat(vim.tbl_map(function(chunk)
		return chunk[1]
	end, chunks))
end

describe("window", function()
	local plugin, window

	before_each(function()
		plugin = h.reset()
		window = h.mod("window")
	end)

	local function win_config()
		local _, win = h.mod("window").get_handles()
		return api.nvim_win_get_config(win)
	end

	it("toggle opens and closes the sidebar", function()
		plugin.toggle()
		h.ok(window.is_valid())
		plugin.toggle()
		h.ok(not window.is_valid())
	end)

	it("open focuses the sidebar if it is already open", function()
		plugin.open()
		local _, win = window.get_handles()
		vim.cmd("noautocmd wincmd p")
		plugin.open()
		h.eq(win, api.nvim_get_current_win())
		h.eq(1, #vim.tbl_filter(function(w)
			return api.nvim_win_get_config(w).relative ~= ""
		end, api.nvim_list_wins()))
	end)

	it("opens a focused floating window on the right by default", function()
		plugin.open()
		local _, win = window.get_handles()
		local cfg = win_config()
		h.eq(win, api.nvim_get_current_win())
		h.eq("editor", cfg.relative)
		h.eq(40, cfg.width)
		h.eq(vim.o.columns - 40 - 2, cfg.col)
	end)

	it("opens on the left when configured", function()
		plugin = h.reset({ position = "left" })
		plugin.open()
		h.eq(0, win_config().col)
	end)

	describe("layout", function()
		it("fills the height between the top and the statusline/cmdline", function()
			plugin.open()
			-- 40 lines - statusline 1 - cmdheight 1 - border 2
			h.eq(36, win_config().height)
			h.eq(0, win_config().row)
		end)

		it("leaves room for a visible tabline", function()
			vim.o.showtabline = 2
			plugin.open()
			h.eq(1, win_config().row)
			h.eq(35, win_config().height)
		end)

		it("accounts for cmdheight and a hidden statusline", function()
			vim.o.cmdheight = 2
			vim.o.laststatus = 0
			plugin.open()
			h.eq(36, win_config().height)
		end)

		it("fits within a narrow editor", function()
			vim.o.columns = 30
			plugin.open()
			h.eq(28, win_config().width)
			h.eq(0, win_config().col)
		end)

		it("repositions on VimResized", function()
			plugin.open()
			vim.o.columns = 100
			vim.o.lines = 30
			api.nvim_exec_autocmds("VimResized", {})
			h.eq(100 - 40 - 2, win_config().col)
			h.eq(26, win_config().height)
		end)
	end)

	describe("border, title and footer", function()
		it("shows the title and the help hint in the border", function()
			plugin.open()
			local cfg = win_config()
			h.eq(" CHECK LIST ", chunk_text(cfg.title))
			h.eq(" ? for help ", chunk_text(cfg.footer))
		end)

		it("uses the configured help key in the footer", function()
			plugin = h.reset({ keymaps = { help = "g?" } })
			plugin.open()
			h.eq(" g? for help ", chunk_text(win_config().footer))
		end)

		it("omits the footer when the help key is disabled", function()
			plugin = h.reset({ keymaps = { help = false } })
			plugin.open()
			h.eq(nil, win_config().footer)
		end)

		it("opens without a border, title or footer when border is none", function()
			plugin = h.reset({ border = "none" })
			plugin.open()
			h.ok(h.mod("window").is_valid())
			h.eq(38, win_config().height) -- 40 - statusline 1 - cmdheight 1, no border rows
			h.eq(vim.o.columns - 40, win_config().col)
			h.ok(chunk_text(win_config().title) == nil or chunk_text(win_config().title) == "")
		end)
	end)

	it("frees its buffer when closed", function()
		plugin.open()
		local buf = window.get_handles()
		h.eq("wipe", vim.bo[buf].bufhidden)
		plugin.close()
		h.ok(not api.nvim_buf_is_valid(buf))
	end)

	it("auto-closes when focus leaves the sidebar", function()
		plugin.open()
		vim.cmd("wincmd p")
		h.ok(vim.wait(500, function()
			return not window.is_valid()
		end))
	end)

	it("stays open while a prompt is active", function()
		plugin.open()
		window.set_prompt_active(true)
		vim.cmd("wincmd p")
		vim.wait(150)
		h.ok(window.is_valid())
		window.set_prompt_active(false)
	end)

	it("enables wrapping options only in wrap mode", function()
		plugin.open()
		local _, win = window.get_handles()
		h.eq(false, vim.wo[win].wrap)

		plugin = h.reset({ wrap = true })
		plugin.open()
		_, win = h.mod("window").get_handles()
		h.eq(true, vim.wo[win].wrap)
		h.eq(true, vim.wo[win].breakindent)
		h.eq("list:-1", vim.wo[win].breakindentopt)
	end)

	it("set_cursor and adjust_cursor keep the cursor on valid lines", function()
		h.add("A", "B", "C")
		plugin.open()
		window.set_cursor(99)
		h.eq(3, window.get_cursor_line())
		window.adjust_cursor(2)
		h.eq(2, window.get_cursor_line())
		window.adjust_cursor(0)
		h.eq(1, window.get_cursor_line())
	end)
end)
