--!strict

-- One Heartbeat connection drives every registered task. Systems register with the shared
-- scheduler instead of creating their own per-frame loops. Pure enough for Lune tests when
-- `Step(dt)` is called directly.

export type Task = {
	Name: string,
	Callback: (dt: number) -> (),
	Priority: number,
	Active: boolean,
}

export type Cancel = () -> ()

export type Scheduler = {
	_heartbeat: RBXScriptSignal<number>?,
	_connection: RBXScriptConnection?,
	_tasks: { Task },
	_dead: number,
	_stepping: boolean,
	_orderDirty: boolean,
	Add: (self: Scheduler, name: string, callback: (number) -> (), priority: number?) -> Cancel,
	Remove: (self: Scheduler, name: string) -> boolean,
	Step: (self: Scheduler, dt: number) -> (),
	Start: (self: Scheduler) -> (),
	Stop: (self: Scheduler) -> (),
	IsRunning: (self: Scheduler) -> boolean,
	Count: (self: Scheduler) -> number,
	_Compact: (self: Scheduler) -> (),
	_Sort: (self: Scheduler) -> (),
}

local Scheduler = {}
Scheduler.__index = Scheduler

local shared: Scheduler? = nil

function Scheduler.new(heartbeat: RBXScriptSignal<number>?): Scheduler
	return setmetatable({
		_heartbeat = heartbeat,
		_connection = nil,
		_tasks = {},
		_dead = 0,
		_stepping = false,
		_orderDirty = false,
	}, Scheduler) :: Scheduler
end

function Scheduler._Sort(self: Scheduler)
	table.sort(self._tasks, function(a: Task, b: Task): boolean
		if a.Priority == b.Priority then
			return a.Name < b.Name
		end
		return a.Priority < b.Priority
	end)
	self._orderDirty = false
end

function Scheduler._Compact(self: Scheduler)
	local write = 1
	for read = 1, #self._tasks do
		local task = self._tasks[read]
		if task.Active then
			self._tasks[write] = task
			write += 1
		end
	end
	for index = write, #self._tasks do
		self._tasks[index] = nil
	end
	self._dead = 0
end

function Scheduler.Add(
	self: Scheduler,
	name: string,
	callback: (number) -> (),
	priority: number?
): Cancel
	for _, task in self._tasks do
		if task.Active and task.Name == name then
			error(`Scheduler: duplicate task {name}`, 2)
		end
	end

	local task: Task = {
		Name = name,
		Callback = callback,
		Priority = priority or 0,
		Active = true,
	}
	table.insert(self._tasks, task)

	if self._stepping then
		self._orderDirty = true
	else
		self:_Sort()
	end

	local cancel: Cancel = function()
		if task.Active then
			task.Active = false
			self._dead += 1
		end
	end
	return cancel
end

function Scheduler.Remove(self: Scheduler, name: string): boolean
	for _, task in self._tasks do
		if task.Active and task.Name == name then
			task.Active = false
			self._dead += 1
			return true
		end
	end
	return false
end

function Scheduler.Step(self: Scheduler, dt: number)
	if dt < 0 then
		return
	end

	self._stepping = true
	local count = #self._tasks
	for index = 1, count do
		local task = self._tasks[index]
		if task.Active then
			local ok, err = pcall(task.Callback, dt)
			if not ok then
				warn(`[Scheduler] {task.Name} failed: {err}`)
			end
		end
	end
	self._stepping = false

	if self._dead > 0 then
		self:_Compact()
	end
	if self._orderDirty then
		self:_Sort()
	end
end

function Scheduler.Start(self: Scheduler)
	if self._connection ~= nil then
		return
	end

	local heartbeat = self._heartbeat
	assert(heartbeat ~= nil, "Scheduler.Start requires a Heartbeat signal")

	self._connection = heartbeat:Connect(function(dt: number)
		self:Step(dt)
	end)
end

function Scheduler.Stop(self: Scheduler)
	local connection = self._connection
	if connection ~= nil then
		connection:Disconnect()
		self._connection = nil
	end
end

function Scheduler.IsRunning(self: Scheduler): boolean
	return self._connection ~= nil
end

function Scheduler.Count(self: Scheduler): number
	return math.max(0, #self._tasks - self._dead)
end

-- Server-wide scheduler. Every system registers here so there is exactly one Heartbeat loop.
function Scheduler.GetShared(): Scheduler
	local existing = shared
	if existing == nil then
		existing = Scheduler.new(game:GetService("RunService").Heartbeat)
		shared = existing
	end
	return existing :: Scheduler
end

return Scheduler
