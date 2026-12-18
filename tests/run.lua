-- tests/run.lua
-- Minimal, dependency-free test runner.
--
-- Usage:
--   nvim --headless -u NONE -l tests/run.lua            -- run all specs
--   nvim --headless -u NONE -l tests/run.lua todo       -- only specs whose filename contains "todo"

local root = vim.fn.fnamemodify(debug.getinfo(1, "S").source:sub(2), ":p:h:h")
vim.opt.rtp:prepend(root)
package.path = root .. "/tests/?.lua;" .. package.path

local tests = {}
local name_stack = {}
local hook_stack = {}

--- Group tests under a name. Can be nested.
function _G.describe(name, fn)
	table.insert(name_stack, name)
	table.insert(hook_stack, {})
	fn()
	table.remove(hook_stack)
	table.remove(name_stack)
end

--- Register a function to run before every test in the current describe block (and nested ones).
function _G.before_each(fn)
	table.insert(hook_stack[#hook_stack], fn)
end

--- Define a test case.
function _G.it(name, fn)
	local hooks = {}
	for _, level in ipairs(hook_stack) do
		vim.list_extend(hooks, level)
	end
	local full_name = table.concat(vim.list_extend(vim.deepcopy(name_stack), { name }), " › ")
	table.insert(tests, { name = full_name, fn = fn, hooks = hooks })
end

-- Load spec files
local filter = arg[1]
local spec_files = vim.fn.glob(root .. "/tests/*_spec.lua", false, true)
table.sort(spec_files)
for _, file in ipairs(spec_files) do
	if not filter or vim.fn.fnamemodify(file, ":t"):find(filter, 1, true) then
		dofile(file)
	end
end

-- Run
local passed, failed = 0, {}
for _, test in ipairs(tests) do
	local ok, err = xpcall(function()
		for _, hook in ipairs(test.hooks) do
			hook()
		end
		test.fn()
	end, debug.traceback)

	if ok then
		passed = passed + 1
		io.stdout:write("  \27[32m✓\27[0m " .. test.name .. "\n")
	else
		table.insert(failed, { name = test.name, err = err })
		io.stdout:write("  \27[31m✗\27[0m " .. test.name .. "\n")
	end
end

for _, failure in ipairs(failed) do
	io.stdout:write("\n\27[31mFAIL\27[0m " .. failure.name .. "\n" .. failure.err .. "\n")
end

io.stdout:write(string.format("\n%d passed, %d failed\n", passed, #failed))
os.exit(#failed > 0 and 1 or 0)
