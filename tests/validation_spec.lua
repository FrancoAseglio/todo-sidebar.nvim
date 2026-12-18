local h = require("helpers")
local validation = require("todo-sidebar.validation")

describe("validation", function()
	describe("validate_todo_text", function()
		it("trims surrounding whitespace", function()
			h.eq({ true, "buy milk" }, { validation.validate_todo_text("  buy milk \t") })
		end)

		it("rejects empty and whitespace-only text", function()
			h.eq(false, (validation.validate_todo_text("")))
			h.eq(false, (validation.validate_todo_text(nil)))
			h.eq(false, (validation.validate_todo_text("   ")))
		end)

		it("rejects text over the maximum length", function()
			local ok, err = validation.validate_todo_text(string.rep("a", validation.MAX_TODO_LENGTH + 1))
			h.eq(false, ok)
			h.ok(err:find("too long"))
			h.eq(true, (validation.validate_todo_text(string.rep("a", validation.MAX_TODO_LENGTH))))
		end)
	end)

	describe("is_confirmed", function()
		it("accepts y/yes in any case", function()
			for _, input in ipairs({ "y", "Y", "yes", "YES", "Yes" }) do
				h.eq(true, validation.is_confirmed(input), input)
			end
		end)

		it("rejects anything else", function()
			for _, input in ipairs({ "", "n", "no", "yep", " y" }) do
				h.eq(false, validation.is_confirmed(input), input)
			end
			h.eq(false, validation.is_confirmed(nil))
		end)
	end)

	describe("truncate_for_display", function()
		--- True if `prefix` ends on a whole character of `text` (no split multi-byte char)
		local function is_whole_char_prefix(text, prefix)
			return vim.fn.strcharpart(text, 0, vim.fn.strchars(prefix)) == prefix
		end

		it("leaves short text untouched", function()
			h.eq("abc", validation.truncate_for_display("abc", 10))
			h.eq("abcde", validation.truncate_for_display("abcde", 5))
		end)

		it("cuts ASCII text to the width, including the ellipsis", function()
			h.eq("abcd…", validation.truncate_for_display("abcdefghij", 5))
		end)

		it("never splits multi-byte characters", function()
			local text = "héllo wörld çà"
			for width = 2, 13 do
				local result = validation.truncate_for_display(text, width)
				local body = result:gsub("…$", "")
				h.ok(is_whole_char_prefix(text, body), "split char at width " .. width .. ": " .. result)
				h.ok(vim.fn.strdisplaywidth(result) <= width, "too wide at width " .. width)
			end
		end)

		it("accounts for double-width characters", function()
			-- Each CJK character is 2 columns wide
			h.eq("日本語…", validation.truncate_for_display("日本語テキスト", 7))
			h.eq("日本語…", validation.truncate_for_display("日本語テキスト", 8))
		end)

		it("returns just an ellipsis for tiny widths", function()
			h.eq("…", validation.truncate_for_display("abc", 1))
		end)
	end)
end)
