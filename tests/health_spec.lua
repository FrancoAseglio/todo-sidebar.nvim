local h = require("helpers")

--- Runs the health check, capturing reports as "LEVEL message" lines.
--- (Calls the module directly: :checkhealth renders asynchronously in recent Neovim.)
local function checkhealth()
	local report = {}
	local original = vim.health
	vim.health = setmetatable({
		start = function() end,
	}, {
		__index = function(_, level)
			return function(msg)
				table.insert(report, level:upper() .. " " .. msg)
			end
		end,
	})
	local ok, err = pcall(require("todo-sidebar.health").check)
	vim.health = original
	assert(ok, err)
	return table.concat(report, "\n")
end

describe("checkhealth", function()
	it("is discoverable by :checkhealth", function()
		h.eq(1, #vim.api.nvim_get_runtime_file("lua/todo-sidebar/health.lua", false))
	end)

	it("reports a healthy setup", function()
		h.reset()
		local report = checkhealth()
		h.ok(report:find("OK Neovim", 1, true), report)
		h.ok(report:find("OK setup() has been called", 1, true), report)
		h.ok(report:find("INFO Storage file: " .. h.file, 1, true), report)
		h.ok(report:find("OK Storage directory is writable", 1, true), report)
		h.ok(report:find("INFO No storage file yet", 1, true), report)
	end)

	it("reports a valid storage file with its item count", function()
		h.reset()
		h.add("A", "B")
		local report = checkhealth()
		h.ok(report:find("OK Storage file is valid (2 items)", 1, true), report)
	end)

	it("reports an invalid storage file", function()
		h.reset()
		vim.fn.writefile({ "{ broken" }, h.file)
		local report = checkhealth()
		h.ok(report:find("ERROR Storage file could not be read", 1, true), report)
	end)

	it("shows the project root in project scope", function()
		h.reset({ scope = "project", project_dir = h.dir .. "/lists" })
		local report = checkhealth()
		h.ok(report:find("INFO Scope: project", 1, true), report)
		h.ok(report:find("INFO Project root: ", 1, true), report)
	end)

	it("warns when setup() was not called", function()
		h.reset()
		package.loaded["todo-sidebar"] = nil
		local report = checkhealth()
		h.ok(report:find("WARN setup() has not been called", 1, true), report)
	end)
end)
