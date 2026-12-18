local h = require("helpers")

describe("init", function()
	it("setup() does not load the data, window or action modules", function()
		h.reset()
		for _, name in ipairs({ "todo", "persistence", "window", "display", "actions", "ui" }) do
			h.eq(nil, package.loaded["todo-sidebar." .. name], name .. " was loaded at startup")
		end
	end)

	it("setup() does not read the storage file", function()
		h.reset()
		-- An invalid file would trigger a warning if it were read
		vim.fn.writefile({ "{ not json" }, h.file)
		require("todo-sidebar").setup({ persist_file = h.file })
		h.eq({}, h.notifications)
	end)

	it("works without setup() via the public API, using defaults", function()
		h.reset()
		-- Simulate a fresh session where setup() was never called
		package.loaded["todo-sidebar"] = nil
		package.loaded["todo-sidebar.config"] = nil
		local plugin = require("todo-sidebar")
		h.eq(false, plugin.is_configured())
		h.mod("config").current.persist_file = h.file -- keep the test isolated
		plugin.ensure_setup()
		h.eq(true, plugin.is_configured())
	end)

	it("ensure_setup() does not override an existing setup()", function()
		local plugin = h.reset({ width = 50 })
		plugin.ensure_setup()
		h.eq(50, h.mod("config").get_value("width"))
	end)

	it("reports configuration errors", function()
		local plugin = h.reset()
		plugin.setup("not a table")
		h.ok(h.notified("Configuration error", vim.log.levels.ERROR))
	end)
end)
