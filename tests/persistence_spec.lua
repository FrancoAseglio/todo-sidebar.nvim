local h = require("helpers")

describe("persistence", function()
	local persistence, config

	before_each(function()
		h.reset()
		persistence = h.mod("persistence")
		config = h.mod("config")
	end)

	it("round-trips todos through disk", function()
		local items = { { id = 1, text = "A", done = true, pinned = false } }
		h.eq(true, persistence.save_todos(items))
		h.eq(items, persistence.load_todos())
	end)

	it("returns an empty list without warnings when the file is missing", function()
		h.eq({}, persistence.load_todos())
		h.eq({}, h.notifications)
	end)

	it("returns an empty list for an empty file", function()
		vim.fn.writefile({}, h.file)
		h.eq({}, persistence.load_todos())
		h.eq({}, h.notifications)
	end)

	it("warns and starts fresh on invalid JSON", function()
		vim.fn.writefile({ "not json {" }, h.file)
		h.eq({}, persistence.load_todos())
		h.ok(h.notified("Invalid JSON", vim.log.levels.WARN))
	end)

	it("creates missing parent directories", function()
		config.get().persist_file = h.dir .. "/nested/deep/todos.json"
		h.eq(true, persistence.save_todos({ { id = 1, text = "A" } }))
		h.eq(1, vim.fn.filereadable(h.dir .. "/nested/deep/todos.json"))
	end)

	it("leaves no temp file behind after saving", function()
		persistence.save_todos({ { id = 1, text = "A" } })
		h.eq(0, vim.fn.filereadable(h.file .. ".tmp"))
	end)

	it("rejects non-table data", function()
		h.eq(false, persistence.save_todos("nope"))
		h.ok(h.notified("Invalid data type", vim.log.levels.ERROR))
	end)

	it("reports failure and cleans up when the file cannot be replaced", function()
		-- A non-empty directory at the target path makes the final rename fail
		local target = h.dir .. "/blocked"
		vim.fn.mkdir(target .. "/child", "p")
		config.get().persist_file = target

		h.eq(false, persistence.save_todos({ { id = 1, text = "A" } }))
		h.ok(h.notified("Failed to save file", vim.log.levels.ERROR))
		h.eq(0, vim.fn.filereadable(target .. ".tmp"))
	end)

	it("reports whether loading succeeded", function()
		h.eq({ {}, true }, { persistence.load_todos() }) -- missing file is fine
		vim.fn.writefile({ "[1" }, h.file)
		h.eq({ {}, false }, { persistence.load_todos() })
		vim.fn.writefile({ '{"not":"a list"}' }, h.file)
		h.eq({ {}, false }, { persistence.load_todos() })
	end)

	it("stamp changes when the file changes and is nil when missing", function()
		h.eq(nil, persistence.stamp(h.file))
		persistence.save_todos({ { id = 1, text = "A" } })
		local first = persistence.stamp(h.file)
		h.ok(first)
		vim.wait(20)
		persistence.save_todos({ { id = 1, text = "A" }, { id = 2, text = "B" } })
		h.ok(persistence.stamp(h.file) ~= first)
	end)
end)

describe("project scope", function()
	local projects

	--- Creates a fake project with a .git directory and a subdirectory
	local function make_project(name)
		local root = projects .. "/" .. name
		vim.fn.mkdir(root .. "/.git", "p")
		vim.fn.mkdir(root .. "/src/deep", "p")
		return vim.fs.normalize(vim.fn.resolve(root))
	end

	local lists

	before_each(function()
		h.reset()
		projects = h.dir .. "/projects"
		lists = h.dir .. "/lists"
		h.reset({ scope = "project", project_dir = lists })
	end)

	it("finds the project root from a subdirectory", function()
		local root = make_project("alpha")
		vim.fn.chdir(root .. "/src/deep")
		h.eq(root, vim.fn.resolve(h.mod("persistence").project_root()))
	end)

	it("falls back to the cwd when there is no root marker", function()
		local dir = h.dir .. "/plain"
		vim.fn.mkdir(dir, "p")
		vim.fn.chdir(dir)
		h.eq(vim.fn.resolve(dir), vim.fn.resolve(h.mod("persistence").project_root()))
	end)

	it("respects custom root markers", function()
		local root = make_project("beta")
		vim.fn.writefile({}, root .. "/src/package.json")
		h.reset({ scope = "project", project_dir = lists, root_markers = { "package.json" } })
		vim.fn.chdir(root .. "/src/deep")
		h.eq(root .. "/src", vim.fn.resolve(h.mod("persistence").project_root()))
	end)

	it("stores each project's list in its own file under project_dir", function()
		local file = h.mod("persistence").get_file()
		h.eq(lists, vim.fs.dirname(file))
		h.ok(file:find("%.json$"), file)
	end)

	it("keeps separate lists per project and switches when the cwd changes", function()
		local alpha, beta = make_project("alpha"), make_project("beta")
		local todo = h.mod("todo")

		vim.fn.chdir(alpha)
		h.add("alpha task")
		vim.fn.chdir(beta)
		h.eq({}, h.texts())
		h.add("beta task")
		vim.fn.chdir(alpha .. "/src")
		h.eq({ "alpha task" }, h.texts())
		-- Undo history belongs to the list it was made in
		h.eq(false, (todo.undo()))
		vim.fn.chdir(beta)
		h.eq({ "beta task" }, h.texts())
	end)

	it("shows the project name in the window title", function()
		local root = make_project("gamma")
		vim.fn.chdir(root)
		local plugin = require("todo-sidebar")
		plugin.open()
		local _, win = h.mod("window").get_handles()
		h.eq(" CHECK LIST · gamma ", vim.api.nvim_win_get_config(win).title[1][1])
	end)
end)
