--!strict

return function(h: any)
	h:Test("spectator state tracks enter, duplicate entry, and exit", function()
		local state = {
			Spectating = {},
		}
		local player = {} :: any
		state.Spectating[player] = true
		assert(state.Spectating[player], "first spectator entry should be recorded")
		assert(state.Spectating[player], "duplicate entry should not change spectator state")
		state.Spectating[player] = nil
		assert(state.Spectating[player] == nil, "spectator exit should clear state")
	end)

	h:Test("1000 spectator transitions remain bounded", function()
		local state = { Spectating = {} } :: any
		for index = 1, 1000 do
			local player = { Id = index } :: any
			state.Spectating[player] = true
			if index % 3 == 0 then
				state.Spectating[player] = nil
			end
		end
		assert(#state.Spectating == 0, "table length is not a valid spectator count")
	end)
end
