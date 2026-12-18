local h = require("helpers")

describe("todo", function()
	local todo

	before_each(function()
		h.reset()
		todo = h.mod("todo")
	end)

	describe("add", function()
		it("creates items with incrementing ids and default state", function()
			h.add("A", "B")
			local items = todo.get_all()
			h.eq({ 1, 2 }, { items[1].id, items[2].id })
			h.eq(false, items[1].done)
			h.eq(false, items[1].pinned)
			h.eq("number", type(items[1].created))
		end)

		it("returns the new item", function()
			local item = todo.add("A")
			h.eq("A", item.text)
			h.eq(1, item.id)
		end)

		it("persists to disk", function()
			h.add("A")
			h.eq("A", h.saved()[1].text)
		end)

		it("rejects empty text", function()
			h.ok(not pcall(todo.add, ""))
			h.ok(not pcall(todo.add, nil))
			h.eq({}, todo.get_all())
		end)

		it("uses max id + 1 after deleting from the middle", function()
			h.add("A", "B", "C")
			todo.delete(2)
			h.add("D")
			h.eq(4, todo.get_all()[3].id)
		end)
	end)

	describe("toggles", function()
		it("toggles done and persists", function()
			h.add("A")
			todo.toggle_done(1)
			h.eq(true, todo.get_all()[1].done)
			h.eq(true, h.saved()[1].done)
			todo.toggle_done(1)
			h.eq(false, todo.get_all()[1].done)
		end)

		it("toggles pinned and persists", function()
			h.add("A")
			todo.toggle_pin(1)
			h.eq(true, todo.get_all()[1].pinned)
			h.eq(true, h.saved()[1].pinned)
		end)

		it("ignores out-of-range indexes", function()
			h.add("A")
			todo.toggle_done(0)
			todo.toggle_done(5)
			todo.toggle_pin(nil)
			todo.delete(9)
			todo.update_text(9, "x")
			h.eq(nil, todo.move(9, 1))
			h.eq({ "A" }, h.texts())
			h.eq(false, todo.get_all()[1].done)
		end)
	end)

	describe("lookup", function()
		it("puts pinned items first, preserving order within groups", function()
			h.add("A", "B", "C", "D")
			todo.toggle_pin(4)
			todo.toggle_pin(2)
			h.eq({ "B", "D", "A", "C" }, h.sorted_texts())
		end)

		it("maps a sorted position back to the storage index", function()
			h.add("A", "B", "C")
			todo.toggle_pin(3)
			h.eq(3, todo.get_index_from_sorted_position(1))
			h.eq(1, todo.get_index_from_sorted_position(2))
			h.eq(nil, todo.get_index_from_sorted_position(4))
		end)

		it("finds items by id", function()
			h.add("A", "B", "C")
			todo.toggle_pin(3)
			h.eq(3, todo.index_of(3))
			h.eq(1, todo.position_of(3))
			h.eq(2, todo.position_of(1))
			h.eq(nil, todo.index_of(99))
			h.eq(nil, todo.position_of(99))
		end)
	end)

	describe("move", function()
		it("moves an item down and up", function()
			h.add("A", "B", "C")
			h.eq(2, todo.move(1, 1))
			h.eq({ "B", "A", "C" }, h.sorted_texts())
			h.eq(2, todo.move(todo.index_of(3), -1)) -- C: position 3 -> 2
			h.eq({ "B", "C", "A" }, h.sorted_texts())
		end)

		it("persists the new order", function()
			h.add("A", "B")
			todo.move(2, -1)
			h.eq(
				{ "B", "A" },
				vim.tbl_map(function(i)
					return i.text
				end, h.saved())
			)
		end)

		it("does not move past either end", function()
			h.add("A", "B")
			h.eq(nil, todo.move(1, -1))
			h.eq(nil, todo.move(2, 1))
			h.eq({ "A", "B" }, h.sorted_texts())
		end)

		it("keeps pinned and unpinned items in their own groups", function()
			h.add("A", "B", "C")
			todo.toggle_pin(1) -- display: A*, B, C
			h.eq(nil, todo.move(1, 1)) -- A can't drop below the pinned group
			h.eq(nil, todo.move(2, -1)) -- B can't rise into it
			h.eq({ "A", "B", "C" }, h.sorted_texts())
		end)

		it("moves within the pinned group", function()
			h.add("A", "B", "C")
			todo.toggle_pin(1)
			todo.toggle_pin(3) -- display: A*, C*, B
			h.eq(1, todo.move(todo.index_of(3), -1))
			h.eq({ "C", "A", "B" }, h.sorted_texts())
		end)
	end)

	describe("clear_completed", function()
		it("removes done items and returns the count", function()
			h.add("A", "B", "C")
			todo.toggle_done(1)
			todo.toggle_done(3)
			h.eq(2, todo.clear_completed())
			h.eq({ "B" }, h.texts())
		end)

		it("returns 0 and records nothing when no item is done", function()
			h.add("A")
			todo.undo() -- drop the "add" step
			h.eq(0, todo.clear_completed())
			h.eq(false, (todo.undo()))
		end)
	end)

	describe("undo / redo", function()
		it("reports when there is nothing to undo or redo", function()
			h.eq({ false, "Nothing to undo" }, { todo.undo() })
			h.eq({ false, "Nothing to redo" }, { todo.redo() })
		end)

		it("undoes every kind of change", function()
			local cases = {
				{
					"add",
					function()
						h.add("X")
					end,
				},
				{
					"delete",
					function()
						todo.delete(1)
					end,
				},
				{
					"edit",
					function()
						todo.update_text(1, "changed")
					end,
				},
				{
					"check",
					function()
						todo.toggle_done(1)
					end,
				},
				{
					"pin",
					function()
						todo.toggle_pin(2)
					end,
				},
				{
					"move",
					function()
						todo.move(1, 1)
					end,
				},
			}
			for _, case in ipairs(cases) do
				h.reset()
				todo = h.mod("todo")
				h.add("A", "B")
				local before = vim.deepcopy(todo.get_all())
				case[2]()
				local ok, msg = todo.undo()
				h.eq(true, ok, case[1])
				h.eq("Undid " .. case[1], msg)
				h.eq(before, todo.get_all(), case[1])
			end
		end)

		it("restores cleared items in their original order", function()
			h.add("A", "B", "C", "D")
			todo.toggle_done(1)
			todo.toggle_done(2)
			todo.toggle_done(4)
			todo.clear_completed()
			h.eq({ "C" }, h.texts())
			h.eq({ true, "Undid clear (3 items)" }, { todo.undo() })
			h.eq({ "A", "B", "C", "D" }, h.texts())
		end)

		it("persists undone state", function()
			h.add("A", "B")
			todo.delete(1)
			todo.undo()
			h.eq(
				{ "A", "B" },
				vim.tbl_map(function(i)
					return i.text
				end, h.saved())
			)
		end)

		it("redoes what was undone", function()
			h.add("A", "B")
			todo.delete(1)
			todo.undo()
			h.eq({ true, "Redid delete" }, { todo.redo() })
			h.eq({ "B" }, h.texts())
			todo.undo()
			h.eq({ "A", "B" }, h.texts())
		end)

		it("clears the redo history after a new change", function()
			h.add("A")
			todo.undo()
			h.add("B")
			h.eq(false, (todo.redo()))
		end)

		it("restores the edited item even after its index shifted", function()
			h.add("A", "B", "C")
			todo.update_text(3, "C2")
			todo.delete(1)
			todo.undo()
			todo.undo()
			h.eq({ "A", "B", "C" }, h.texts())
		end)

		it("keeps at most undo_levels steps", function()
			h.reset({ undo_levels = 3 })
			todo = h.mod("todo")
			h.add("A", "B", "C", "D", "E")
			for i = 1, 3 do
				h.eq(true, (todo.undo()), "undo " .. i)
			end
			h.eq(false, (todo.undo()))
			h.eq({ "A", "B" }, h.texts())
		end)
	end)

	describe("sync with other instances", function()
		it("picks up items another instance saved", function()
			h.add("A")
			h.write_external({ { id = 1, text = "A" }, { id = 2, text = "from elsewhere" } })
			h.eq({ "A", "from elsewhere" }, h.texts())
		end)

		it("does not overwrite another instance's changes", function()
			h.add("A")
			h.write_external({ { id = 1, text = "A" }, { id = 2, text = "B" } })
			h.add("C")
			h.eq(
				{ "A", "B", "C" },
				vim.tbl_map(function(i)
					return i.text
				end, h.saved())
			)
			h.eq(3, todo.get_all()[3].id)
		end)

		it("drops undo history that no longer applies", function()
			h.add("A")
			h.write_external({ { id = 1, text = "A" }, { id = 2, text = "B" } })
			h.eq(false, (todo.undo()))
			h.eq({ "A", "B" }, h.texts())
		end)

		it("does not treat its own saves as external changes", function()
			h.add("A")
			h.add("B")
			h.eq(true, (todo.undo()))
			h.eq(true, (todo.undo()))
		end)

		it("keeps the in-memory list if the file becomes corrupt", function()
			h.add("A")
			vim.wait(20)
			vim.fn.writefile({ "{ not json" }, h.file)
			h.eq({ "A" }, h.texts())
			h.ok(h.notified("Invalid JSON"))
		end)
	end)

	describe("init", function()
		it("assigns unique ids to loaded items that lack one or share one", function()
			vim.fn.writefile({
				vim.json.encode({
					{ id = 1, text = "x" },
					{ text = "y" },
					{ id = 5, text = "z" },
					{ text = "w" },
					{ id = 1, text = "dup" },
				}),
			}, h.file)
			todo.init()
			local ids = vim.tbl_map(function(i)
				return i.id
			end, todo.get_all())
			h.eq({ 1, 6, 5, 7, 8 }, ids)
		end)

		it("drops malformed entries", function()
			vim.fn.writefile({
				vim.json.encode({ { id = 1, text = "ok" }, { id = 2 }, "junk", { id = 3, text = "" } }),
			}, h.file)
			todo.init()
			h.eq({ "ok" }, h.texts())
		end)
	end)
end)
