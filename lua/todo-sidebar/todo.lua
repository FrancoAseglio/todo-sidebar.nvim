-- lua/todo-sidebar/todo.lua
local config = require("todo-sidebar.config")
local persistence = require("todo-sidebar.persistence")
local M = {}

---@class TodoSidebar.Item
---@field id integer Stable identifier
---@field text string
---@field done boolean
---@field pinned boolean
---@field created integer Unix timestamp

-- Internal state
---@type TodoSidebar.Item[]
local todos = {}
local loaded_file = nil -- File the in-memory list came from
local loaded_stamp = nil -- Modification stamp of that file when last loaded/saved
local undo_stack = {} -- { label = string, snapshot = TodoSidebar.Item[] }
local redo_stack = {}

--- Cleans up loaded data: drops malformed entries and ensures unique numeric ids
--- @param items table Raw items from disk
--- @return TodoSidebar.Item[]
local function normalize(items)
	local result = {}
	local max_id = 0
	for _, item in ipairs(items) do
		if type(item) == "table" and type(item.text) == "string" and item.text ~= "" then
			table.insert(result, item)
			if type(item.id) == "number" and item.id > max_id then
				max_id = item.id
			end
		end
	end

	local seen = {}
	for _, item in ipairs(result) do
		if type(item.id) ~= "number" or seen[item.id] then
			max_id = max_id + 1
			item.id = max_id
		end
		seen[item.id] = true
		item.done = item.done == true
		item.pinned = item.pinned == true
	end
	return result
end

--- Reloads the list from disk if the storage file changed since we last read or wrote it:
--- another Neovim instance saved, or the active file changed (project scope + new cwd).
--- Undo history is dropped on reload, since it no longer describes the list.
--- @return boolean True if the list was reloaded
function M.sync()
	local file = persistence.get_file()
	local stamp = persistence.stamp(file)
	if file == loaded_file and stamp == loaded_stamp then
		return false
	end

	local items, ok = persistence.load_todos(file)
	if not ok and file == loaded_file then
		-- Unreadable or corrupt: keep the in-memory list rather than wiping it
		loaded_stamp = stamp
		return false
	end

	todos = normalize(items)
	loaded_file, loaded_stamp = file, stamp
	undo_stack, redo_stack = {}, {}
	return true
end

--- Force a reload from disk
function M.init()
	loaded_file, loaded_stamp = nil, nil
	M.sync()
end

--- Saves the list and remembers the file's new stamp so our own write isn't seen as external
local function save()
	if persistence.save_todos(todos, loaded_file) then
		loaded_stamp = persistence.stamp(loaded_file)
	end
end

--- Records the current list so the next change can be undone
--- @param label string Description shown when undoing ("delete", "edit", ...)
local function record(label)
	table.insert(undo_stack, { label = label, snapshot = vim.deepcopy(todos) })
	while #undo_stack > config.get_value("undo_levels") do
		table.remove(undo_stack, 1)
	end
	redo_stack = {}
end

--- Returns true if index points at an existing item (after syncing)
local function valid_index(index)
	M.sync()
	return type(index) == "number" and todos[index] ~= nil
end

--- Pinned items first, otherwise in storage order (no sync)
local function sorted_list()
	local sorted = {}
	for _, item in ipairs(todos) do
		if item.pinned then
			table.insert(sorted, item)
		end
	end
	for _, item in ipairs(todos) do
		if not item.pinned then
			table.insert(sorted, item)
		end
	end
	return sorted
end

--- Get all todos in storage order
--- @return TodoSidebar.Item[]
function M.get_all()
	M.sync()
	return todos
end

--- Returns TODOs with pinned items first, preserving internal order
--- @return TodoSidebar.Item[]
function M.get_sorted()
	M.sync()
	return sorted_list()
end

--- Storage index of the item with the given id
--- @param id integer
--- @return integer|nil
function M.index_of(id)
	M.sync()
	for i, item in ipairs(todos) do
		if item.id == id then
			return i
		end
	end
	return nil
end

--- Display position (1-based, pinned first) of the item with the given id
--- @param id integer
--- @return integer|nil
function M.position_of(id)
	for pos, item in ipairs(M.get_sorted()) do
		if item.id == id then
			return pos
		end
	end
	return nil
end

--- Maps a display position (cursor line) to the storage index
--- @param line integer The line number in the sorted display
--- @return integer|nil
function M.get_index_from_sorted_position(line)
	local selected = M.get_sorted()[line]
	return selected and M.index_of(selected.id) or nil
end

--- Adds a new TODO item with the given text
--- @param text string
--- @return TodoSidebar.Item The new item
function M.add(text)
	if not text or text == "" then
		error("TODO text cannot be empty")
	end
	M.sync()

	local max_id = 0
	for _, item in ipairs(todos) do
		max_id = math.max(max_id, item.id)
	end

	record("add")
	local item = { id = max_id + 1, text = text, done = false, pinned = false, created = os.time() }
	table.insert(todos, item)
	save()
	return item
end

--- Deletes the TODO item at a given index
--- @param index integer
function M.delete(index)
	if not valid_index(index) then
		return
	end
	record("delete")
	table.remove(todos, index)
	save()
end

--- Toggles the 'done' state of a TODO item
--- @param index integer
function M.toggle_done(index)
	if not valid_index(index) then
		return
	end
	record(todos[index].done and "uncheck" or "check")
	todos[index].done = not todos[index].done
	save()
end

--- Toggles the 'pinned' state of a TODO item
--- @param index integer
function M.toggle_pin(index)
	if not valid_index(index) then
		return
	end
	record(todos[index].pinned and "unpin" or "pin")
	todos[index].pinned = not todos[index].pinned
	save()
end

--- Updates the text of a TODO item
--- @param index integer
--- @param text string
function M.update_text(index, text)
	if not valid_index(index) then
		return
	end
	if not text or text == "" then
		error("TODO text cannot be empty")
	end
	record("edit")
	todos[index].text = text
	save()
end

--- Moves an item up or down in the displayed list. Items only move within
--- their group: pinned items stay above unpinned ones.
--- @param index integer Storage index of the item
--- @param delta integer -1 to move up, 1 to move down
--- @return integer|nil New display position, or nil if it can't move
function M.move(index, delta)
	if not valid_index(index) then
		return nil
	end

	local sorted = sorted_list()
	local item = todos[index]
	local pos
	for i, entry in ipairs(sorted) do
		if entry == item then
			pos = i
			break
		end
	end

	local target = pos + delta
	local other = sorted[target]
	if not other or other.pinned ~= item.pinned then
		return nil
	end

	record("move")
	sorted[pos], sorted[target] = other, item
	todos = sorted -- Storage order now matches display order
	save()
	return target
end

--- Clears all completed TODO items
--- @return integer Number of items cleared
function M.clear_completed()
	M.sync()
	local remaining = {}
	for _, item in ipairs(todos) do
		if not item.done then
			table.insert(remaining, item)
		end
	end

	local cleared = #todos - #remaining
	if cleared > 0 then
		record(string.format("clear (%d item%s)", cleared, cleared > 1 and "s" or ""))
		todos = remaining
		save()
	end
	return cleared
end

--- Moves a snapshot from one history stack to the other, applying it
--- @param verb "undo"|"redo"
local function travel(verb)
	-- Sync first: a reload replaces the history tables
	M.sync()
	local from, to = undo_stack, redo_stack
	if verb == "redo" then
		from, to = redo_stack, undo_stack
	end

	local entry = table.remove(from)
	if not entry then
		return false, "Nothing to " .. verb
	end
	table.insert(to, { label = entry.label, snapshot = vim.deepcopy(todos) })
	todos = entry.snapshot
	save()
	return true, (verb == "undo" and "Undid " or "Redid ") .. entry.label
end

--- Undo the last change
--- @return boolean, string Success status and message
function M.undo()
	return travel("undo")
end

--- Redo the last undone change
--- @return boolean, string Success status and message
function M.redo()
	return travel("redo")
end

return M
