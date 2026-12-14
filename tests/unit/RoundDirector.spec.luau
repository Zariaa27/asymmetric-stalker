--!strict

return function(h: any)
	local RoundConfig = require("../../src/ReplicatedStorage/Shared/Config/RoundConfig")
	local StateMachine = require("../../src/ReplicatedStorage/Shared/Util/StateMachine")
	local RoundDirector = require("../../src/ServerScriptService/Server/Systems/RoundDirector")

	local function newDirector(clock: { now: number }, changes: { any }?): any
		local onChanged: any = nil
		if changes ~= nil then
			onChanged = function(snapshot: any)
				table.insert(changes, snapshot)
			end
		end

		return RoundDirector.new({
			Config = {
				MinPlayers = 4,
				Durations = RoundConfig.Durations :: { [string]: number },
				NextState = RoundConfig.NextState :: { [string]: string },
				Transitions = RoundConfig.Transitions :: { [string]: { [string]: boolean } },
				HuntDuration = RoundConfig.HuntDuration,
			},
			StateMachine = StateMachine,
			Clock = function(): number
				return clock.now
			end,
			OnStateChanged = onChanged,
		})
	end

	h:Test("waits below the minimum and starts with four players", function()
		local clock = { now = 0 }
		local director = newDirector(clock)

		director:SetPlayerCount(3)
		assert(not director:Update(0), "three players should not start")
		assert(director:GetState() == "WaitingForPlayers", "three players should stay waiting")

		director:SetPlayerCount(4)
		assert(director:Update(0), "four players should start intermission")
		assert(director:GetState() == "Intermission", "four players should enter intermission")
		assert(director:GetSnapshot(0).RoundId == 0, "intermission is not a round yet")
	end)

	h:Test("solo player count starts intermission immediately", function()
		local clock = { now = 0 }
		local director = RoundDirector.new({
			Config = {
				MinPlayers = 4,
				Durations = RoundConfig.Durations :: { [string]: number },
				NextState = RoundConfig.NextState :: { [string]: string },
				Transitions = RoundConfig.Transitions :: { [string]: { [string]: boolean } },
				HuntDuration = RoundConfig.HuntDuration,
				CanStart = function(playerCount: number): boolean
					return playerCount == 1
				end,
			},
			StateMachine = StateMachine,
			Clock = function(): number
				return clock.now
			end,
		})
		director:SetPlayerCount(1)
		assert(director:Update(0), "a valid solo choice should enter intermission immediately")
		assert(director:GetState() == "Intermission", "solo request should leave the waiting state")
	end)

	h:Test("a full round follows the GDD phase order and timings", function()
		local clock = { now = 0 }
		local changes = {}
		local director = newDirector(clock, changes)
		director:SetPlayerCount(6)

		assert(director:Update(0), "intermission should start")
		assert(director:GetState() == "Intermission", "first phase should be intermission")

		clock.now = 25
		assert(director:Update(25), "intermission should end after 25s")
		assert(director:GetState() == "LoadingMap", "loading should follow intermission")
		assert(director:GetRoundId() == 1, "loading should start round 1")

		clock.now = 29
		assert(director:Update(29), "loading should end after 4s")
		assert(director:GetState() == "RoleReveal", "role reveal should follow loading")

		clock.now = 34
		assert(director:Update(34), "role reveal should end after 5s")
		assert(director:GetState() == "PrepPhase", "prep should follow role reveal")

		clock.now = 64
		assert(director:Update(64), "prep should end after 30s")
		assert(director:GetState() == "HuntPhase", "hunt should follow prep")
		local hunt = director:GetSnapshot(64)
		assert(hunt.Duration == 180, "six players should hunt for 180s")
		assert(hunt.EndsAt == 244, "hunt should end at 244")

		clock.now = 244
		assert(director:Update(244), "hunt should end after 180s")
		assert(director:GetState() == "RoundOver", "results should follow hunt")
		local results = director:GetSnapshot(244)
		assert(results.Duration == 9, "results should last 9s")
		assert(results.EndsAt == 253, "results should end at 253")

		clock.now = 253
		assert(director:Update(253), "results should end after 9s")
		assert(director:GetState() == "Intermission", "intermission should follow results")
		assert(director:GetRoundId() == 1, "the next round has not loaded yet")

		local log = director:GetLog()
		assert(#log == 8, "init plus seven transitions")
		assert(log[1].To == "WaitingForPlayers", "first log entry is the lobby")
		assert(log[2].To == "Intermission", "round 0 intermission")
		assert(log[3].To == "LoadingMap" and log[3].RoundId == 1, "round 1 loading")
		assert(log[4].To == "RoleReveal", "round 1 role reveal")
		assert(log[5].To == "PrepPhase", "round 1 prep")
		assert(log[6].To == "HuntPhase", "round 1 hunt")
		assert(log[7].To == "RoundOver", "round 1 results")
		assert(log[8].To == "Intermission" and log[8].RoundId == 1, "round 1 intermission")

		assert(#changes == 7, "every transition emits one snapshot")
		assert(changes[5].State == "HuntPhase", "hunt snapshot should be emitted")
		assert(changes[6].State == "RoundOver", "results snapshot should be emitted")
	end)

	h:Test("solo and multiplayer soak choices use valid round transitions", function()
		local clock = { now = 0 }
		local soloDirector = RoundDirector.new({
			Config = {
				MinPlayers = 4,
				Durations = RoundConfig.Durations :: { [string]: number },
				NextState = RoundConfig.NextState :: { [string]: string },
				Transitions = RoundConfig.Transitions :: { [string]: { [string]: boolean } },
				HuntDuration = RoundConfig.HuntDuration,
				CanStart = function(playerCount: number): boolean
					return playerCount == 1
				end,
			},
			StateMachine = StateMachine,
			Clock = function(): number
				return clock.now
			end,
		})
		soloDirector:SetPlayerCount(1)
		assert(soloDirector:Update(0), "solo should enter intermission")
		clock.now = 25
		assert(soloDirector:Update(25), "solo intermission should load the map")
		assert(soloDirector:GetState() == "LoadingMap", "solo should reach loading map")

		local multiplayerClock = { now = 0 }
		local multiplayerDirector = RoundDirector.new({
			Config = {
				MinPlayers = 4,
				Durations = RoundConfig.Durations :: { [string]: number },
				NextState = RoundConfig.NextState :: { [string]: string },
				Transitions = RoundConfig.Transitions :: { [string]: { [string]: boolean } },
				HuntDuration = RoundConfig.HuntDuration,
			},
			StateMachine = StateMachine,
			Clock = function(): number
				return multiplayerClock.now
			end,
		})
		multiplayerDirector:SetPlayerCount(4)
		assert(multiplayerDirector:Update(0), "multiplayer should enter intermission")
		assert(
			multiplayerDirector:GetState() == "Intermission",
			"multiplayer should wait in intermission"
		)
	end)

	h:Test("ten complete rounds run without an invalid transition", function()
		local clock = { now = 0 }
		local director = newDirector(clock)
		director:SetPlayerCount(6)

		local roundOvers = 0
		local previous = director:GetState()
		local guard = 0

		while roundOvers < 10 and guard < 20_000 do
			director:Update(clock.now)
			local state = director:GetState()
			if state == "RoundOver" and previous ~= "RoundOver" then
				roundOvers += 1
			end
			previous = state
			clock.now += 0.5
			guard += 1
		end

		assert(roundOvers == 10, "ten round-over states should be reached")
		assert(director:GetRoundId() == 10, "round ids should increment once per load")
		assert(director:GetState() == "RoundOver", "simulation should stop on the last result")

		local log = director:GetLog()
		assert(#log == 61, "init plus 10 rounds of six transitions")
		for _, transition in log do
			assert(transition.To ~= "Cleanup", "normal rounds should never enter cleanup")
			if transition.To == "WaitingForPlayers" then
				assert(
					transition.From == "" or transition.From == "Cleanup",
					"lobby should only follow init or cleanup"
				)
			end
		end
	end)

	h:Test("twelve players use the 200s hunt timer", function()
		local clock = { now = 0 }
		local director = newDirector(clock)
		director:SetPlayerCount(12)

		director:Update(0)
		clock.now = 25
		director:Update(25)
		clock.now = 29
		director:Update(29)
		clock.now = 34
		director:Update(34)
		clock.now = 64
		assert(director:Update(64), "twelve-player hunt should start")

		local hunt = director:GetSnapshot(64)
		assert(hunt.State == "HuntPhase", "state should be hunt")
		assert(hunt.Duration == 200, "twelve players should hunt for 200s")
		assert(hunt.EndsAt == 264, "twelve-player hunt should end at 264")
	end)

	h:Test("an empty server aborts through cleanup back to the lobby", function()
		local clock = { now = 0 }
		local director = newDirector(clock)
		director:SetPlayerCount(4)
		director:Update(0)
		assert(director:GetState() == "Intermission", "round should start")

		director:SetPlayerCount(0)
		assert(director:Update(0), "empty server should abort")
		assert(director:GetState() == "Cleanup", "abort should enter cleanup")

		assert(director:Update(1), "cleanup should return to waiting")
		assert(director:GetState() == "WaitingForPlayers", "cleanup should return to lobby")

		director:SetPlayerCount(4)
		assert(director:Update(2), "players returning should start a new intermission")
		assert(director:GetState() == "Intermission", "new lobby should start intermission")

		assert(director:Abort("fatal test error", 3), "abort should still work")
		assert(director:GetState() == "Cleanup", "abort should enter cleanup")
	end)

	h:Test("end hunt only works during the hunt and moves straight to results", function()
		local clock = { now = 0 }
		local director = newDirector(clock)
		director:SetPlayerCount(6)
		director:Update(0)
		assert(not director:EndHunt("not hunting"), "end hunt should fail outside hunt")

		clock.now = 25
		director:Update(25)
		clock.now = 29
		director:Update(29)
		clock.now = 34
		director:Update(34)
		clock.now = 64
		director:Update(64)
		assert(director:GetState() == "HuntPhase", "director should reach hunt")

		assert(director:EndHunt("all hiders gone", 70), "end hunt should succeed")
		assert(director:GetState() == "RoundOver", "end hunt should enter results")
		assert(director:GetSnapshot(70).EndsAt == 79, "results should still last 9s")
	end)
end
