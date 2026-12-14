--!strict

return function(h: any)
	local Scheduler = require("../../src/ReplicatedStorage/Shared/Util/Scheduler")

	h:Test("tasks run in priority order and receive dt", function()
		local scheduler = Scheduler.new()
		local order = {}
		local received = 0

		scheduler:Add("late", function(dt: number)
			table.insert(order, "late")
			received = dt
		end, 20)
		scheduler:Add("early", function()
			table.insert(order, "early")
		end, -10)

		scheduler:Step(0.25)

		assert(order[1] == "early", "lower priority number should run first")
		assert(order[2] == "late", "higher priority number should run second")
		assert(received == 0.25, "dt should be forwarded")
	end)

	h:Test("cancelling a task stops it without disturbing the rest", function()
		local scheduler = Scheduler.new()
		local ran = false
		local kept = false

		local cancel = scheduler:Add("cancelled", function()
			ran = true
		end)
		scheduler:Add("kept", function()
			kept = true
		end)
		cancel()

		scheduler:Step(1)

		assert(not ran, "cancelled task should not run")
		assert(kept, "other task should still run")
		assert(scheduler:Count() == 1, "count should drop to one")
	end)

	h:Test("remove returns false for an unknown task", function()
		local scheduler = Scheduler.new()
		assert(not scheduler:Remove("missing"), "unknown task should return false")
	end)

	h:Test("duplicate active task names are rejected", function()
		local scheduler = Scheduler.new()
		scheduler:Add("same", function() end)

		local ok = pcall(function()
			scheduler:Add("same", function() end)
		end)
		assert(not ok, "duplicate active name should raise")
	end)

	h:Test("a failing task does not stop later tasks", function()
		local scheduler = Scheduler.new()
		local ran = false

		scheduler:Add("fails", function()
			error("scheduler test failure")
		end, 0)
		scheduler:Add("runs", function()
			ran = true
		end, 1)

		scheduler:Step(1)
		assert(ran, "later task should still run")
	end)

	h:Test("tasks added during a step wait until the next step", function()
		local scheduler = Scheduler.new()
		local lateRan = false
		local added = false

		scheduler:Add("adder", function()
			if added then
				return
			end
			added = true
			scheduler:Add("late", function()
				lateRan = true
			end)
		end)

		scheduler:Step(1)
		assert(not lateRan, "new task should not run in the same step")

		scheduler:Step(1)
		assert(lateRan, "new task should run on the next step")
	end)

	h:Test("start connects exactly one heartbeat and stop disconnects", function()
		local connections = 0
		local heartbeatCallback: any = nil
		local fakeHeartbeat = {
			Connect = function(_self: any, callback: (number) -> ())
				connections += 1
				heartbeatCallback = callback
				return {
					Disconnect = function()
						connections -= 1
					end,
				}
			end,
		}

		local scheduler = Scheduler.new(fakeHeartbeat :: any)
		scheduler:Start()
		scheduler:Start()
		assert(connections == 1, "start should be idempotent")

		local ran = false
		scheduler:Add("heartbeat", function(dt: number)
			assert(dt == 0.5, "heartbeat dt should be forwarded")
			ran = true
		end)
		heartbeatCallback(0.5)
		assert(ran, "heartbeat should drive the step")

		scheduler:Stop()
		assert(connections == 0, "stop should disconnect")
		assert(not scheduler:IsRunning(), "scheduler should report stopped")
	end)
end
