local h = require("helpers")
local api = vim.api

--- Lines that belong to the help box
local function help_box(lines)
	return vim.tbl_filter(function(line)
		return line:find("┌", 1, true) or line:find("│", 1, true) or line:find("└", 1, true)
	end, lines)
end

describe("display", function()
	local display, todo

	before_each(function()
		h.reset()
		display = h.mod("display")
		todo = h.mod("todo")
	end)

	describe("get_display_lines", function()
		it("numbers items by position and shows checkbox and pin icon", function()
			h.add("A", "B")
			todo.toggle_done(1)
			todo.toggle_pin(2)
			local pin_icon = h.mod("config").get_value("pin_icon")
			local lines = display.get_display_lines()
			h.eq(" 1. ☐ " .. pin_icon .. "B", lines[1])
			h.eq(" 2. ☑ A", lines[2])
		end)

		it("numbers stay consecutive after deletes", function()
			h.add("A", "B", "C", "D")
			todo.delete(2)
			todo.delete(2)
			local lines = display.get_display_lines()
			h.eq(" 1. ☐ A", lines[1])
			h.eq(" 2. ☐ D", lines[2])
		end)

		it("returns items in display order", function()
			h.add("A", "B")
			todo.toggle_pin(2)
			local _, sorted = display.get_display_lines()
			h.eq({ "B", "A" }, { sorted[1].text, sorted[2].text })
		end)

		it("shows an empty-state message", function()
			local lines = display.get_display_lines()
			h.ok(lines[1]:find("All clear", 1, true))
		end)

		it("contains only items (no padding lines)", function()
			h.add("A", "B")
			h.eq(2, #display.get_display_lines())
		end)

		it("truncates long text to the sidebar width", function()
			h.reset({ width = 30 })
			h.add(string.rep("x", 100))
			local line = h.mod("display").get_display_lines()[1]
			h.ok(line:find("…$"), "expected an ellipsis: " .. line)
			h.eq(30, vim.fn.strdisplaywidth(line))
		end)

		it("keeps the full text when wrap is enabled", function()
			local long = string.rep("word ", 20)
			h.reset({ wrap = true, width = 30 })
			h.add(long)
			h.eq(" 1. ☐ " .. long, h.mod("display").get_display_lines()[1])
		end)
	end)

	describe("hint", function()
		it("uses the configured help key", function()
			h.eq(" ? for help ", display.hint())
			h.reset({ keymaps = { help = "g?" } })
			h.eq(" g? for help ", h.mod("display").hint())
		end)

		it("is absent when the help key is disabled", function()
			h.reset({ keymaps = { help = false } })
			h.eq(nil, h.mod("display").hint())
		end)
	end)

	describe("help", function()
		it("is shown automatically when the list is empty", function()
			h.ok(#help_box(display.get_display_lines()) > 0)
		end)

		it("hides the auto-shown help once an item is added", function()
			display.get_display_lines()
			h.add("A")
			h.eq({}, help_box(display.get_display_lines()))
		end)

		it("is not auto-shown when auto_show_help is false", function()
			h.reset({ auto_show_help = false })
			h.eq({}, help_box(h.mod("display").get_display_lines()))
		end)

		it("can be toggled manually and stays open with items", function()
			h.add("A")
			display.toggle_help()
			h.ok(#help_box(display.get_display_lines()) > 0)
			display.toggle_help()
			h.eq({}, help_box(display.get_display_lines()))
		end)

		it("lists the plugin's own keymaps", function()
			local text = table.concat(help_box(display.get_display_lines()), "\n")
			for _, key in ipairs({ "a", "d", "e", "x", "p", "c", "q", "?" }) do
				h.ok(text:find("│ " .. vim.pesc(key) .. "%s+→ "), "missing key " .. key)
			end
		end)

		it("leaves out keys that follow Vim conventions (move, undo, redo)", function()
			local text = table.concat(help_box(display.get_display_lines()), "\n")
			for _, word in ipairs({ "Move", "Undo", "Redo" }) do
				h.ok(not text:find(word, 1, true), word .. " should not be listed")
			end
		end)

		it("shows custom keymaps and omits disabled ones", function()
			h.reset({ keymaps = { add = "<leader>na", delete = false } })
			local text = table.concat(help_box(h.mod("display").get_display_lines()), "\n")
			h.ok(text:find("<leader>na → Add New ToDo", 1, true))
			h.ok(not text:find("Delete", 1, true))
		end)

		it("draws a box with equal-width lines", function()
			h.reset({ keymaps = { add = "<leader>na" } })
			local widths = {}
			for _, line in ipairs(help_box(h.mod("display").get_display_lines())) do
				widths[vim.fn.strdisplaywidth(line)] = true
			end
			h.eq(1, vim.tbl_count(widths))
		end)

		it("is centered for the configured width", function()
			for _, width in ipairs({ 30, 60 }) do
				h.reset({ width = width })
				local top = help_box(h.mod("display").get_display_lines())[1]
				local box_width = vim.fn.strdisplaywidth(vim.trim(top))
				local padding = #top:match("^ *")
				h.eq(math.floor((width - box_width) / 2), padding, "width " .. width)
			end
		end)
	end)

	describe("render", function()
		it("applies the plugin's highlight groups by item state", function()
			h.add("A", "B", "C")
			todo.toggle_done(1)
			todo.toggle_pin(2)
			local buf = api.nvim_create_buf(false, true)
			display.render(buf)

			local by_row = {}
			for _, mark in ipairs(api.nvim_buf_get_extmarks(buf, display.get_namespace_id(), 0, -1, { details = true })) do
				by_row[mark[2]] = mark[4].hl_group
			end
			h.eq("TodoSidebarPinned", by_row[0]) -- B (pinned, shown first)
			h.eq("TodoSidebarDone", by_row[1]) -- A (done)
			h.eq("TodoSidebarNormal", by_row[2]) -- C
		end)

		it("leaves the buffer non-modifiable", function()
			local buf = api.nvim_create_buf(false, true)
			display.render(buf)
			h.eq(false, vim.bo[buf].modifiable)
		end)

		it("ignores invalid buffers", function()
			display.render(nil)
			display.render(99999)
		end)
	end)
end)
