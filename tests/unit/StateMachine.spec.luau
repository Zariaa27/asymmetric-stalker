--!strict

return function(h: any)
	local StateMachine = require("../../src/ReplicatedStorage/Shared/Util/StateMachine")

	local guards = {
		A = { B = true },
		B = { C = true },
		C = { A = true },
	}

	h:Test("initial state is logged and elapsed uses the clock", function()
		local now = 10
		local machine = StateMachine.new("A", guards, function()
			return now
		end)

		assert(machine:GetState() == "A", "machine should start at A")
		assert(machine:GetEnteredAt() == 10, "enteredAt should use the clock")
		assert(machine:Elapsed(15) == 5, "elapsed should be now - enteredAt")

		local log = machine:GetLog()
		assert(#log == 1, "init should be the only entry")
		assert(log[1].From == "", "init should have no source")
		assert(log[1].To == "A", "init should target the initial state")
		assert(log[1].At == 10, "init should record the start time")
	end)

	h:Test("allowed transitions update state and append to the log", function()
		local now = 10
		local machine = StateMachine.new("A", guards, function()
			return now
		end)

		assert(machine:CanTransition("B"), "A -> B should be guarded open")
		assert(not machine:CanTransition("C"), "A -> C should be guarded closed")
		assert(machine:Transition("B", "test", 12), "A -> B should succeed")

		now = 12
		assert(machine:GetState() == "B", "state should update to B")
		assert(machine:GetEnteredAt() == 12, "enteredAt should update")
		assert(machine:Elapsed(20) == 8, "elapsed should restart on transition")

		local log = machine:GetLog()
		assert(#log == 2, "successful transition should append one entry")
		assert(log[2].From == "A", "log should record the source")
		assert(log[2].To == "B", "log should record the target")
		assert(log[2].At == 12, "log should record the transition time")
		assert(log[2].Reason == "test", "log should record the reason")
	end)

	h:Test("illegal transitions are rejected and not logged", function()
		local machine = StateMachine.new("A", guards, function()
			return 0
		end)

		assert(not machine:Transition("C", "illegal"), "A -> C should fail")
		assert(machine:GetState() == "A", "state should not change")
		assert(#machine:GetLog() == 1, "failed transition should not be logged")
	end)

	h:Test("unknown initial state is rejected", function()
		local ok = pcall(function()
			StateMachine.new("Missing", guards)
		end)
		assert(not ok, "unknown state should raise")
	end)
end
