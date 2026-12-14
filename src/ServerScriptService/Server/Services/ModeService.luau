--!strict

-- Server-owned game-mode gate. Players choose Solo or Multiplayer; the round
-- director only starts when ModeRules resolves a live mode. Clients never set
-- the mode directly, they only send an intent that is validated here.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Knit = require(ReplicatedStorage.Packages.Knit)
local Trove = require(ReplicatedStorage.Packages.Trove)
local Signal = require(ReplicatedStorage.Packages.Signal)

local ModeConfig = require(ReplicatedStorage.Shared.Config.ModeConfig)
local NetServer = require(ReplicatedStorage.Shared.Net.NetServer)
local ModeRules = require(script.Parent.Parent.Systems.ModeRules)

local ModeService = Knit.CreateService({
	Name = "ModeService",
})

ModeService.Changed = Signal.new()

function ModeService:KnitInit()
	self._trove = Trove.new() :: any
	self._choices = {} :: { [Player]: string }
end

function ModeService:KnitStart()
	print("[AsymmetricStalker] ModeService:KnitStart")
	local trove: any = self._trove
	trove:Add(NetServer.On("Round/ChooseMode", function(player: Player, payload: any)
		if type(payload) ~= "table" then
			return
		end
		self:Choose(player, payload.mode)
	end))

	trove:Add(Players.PlayerAdded:Connect(function(player: Player)
		self:_Normalize()
		self:Broadcast()
		-- The client UI may subscribe after the initial broadcast. Send the current
		-- state directly a couple of times so a full server never joins blind.
		trove:Add(task.delay(1, function()
			if player.Parent ~= nil then
				NetServer.Fire(player, "Round/ModeState", self:_Payload())
			end
		end))
		trove:Add(task.delay(3, function()
			if player.Parent ~= nil then
				NetServer.Fire(player, "Round/ModeState", self:_Payload())
			end
		end))
	end))
	trove:Add(Players.PlayerRemoving:Connect(function(player: Player)
		self._choices[player] = nil
		self:_Normalize()
		self:Broadcast()
	end))

	self:Broadcast()
end

function ModeService:KnitStop()
	self._trove:Clean()
end

function ModeService:GetChoice(player: Player): string?
	return self._choices[player]
end

function ModeService:_Choices(): { ModeRules.Choice }
	local choices: { ModeRules.Choice } = {}
	for _, player in Players:GetPlayers() do
		table.insert(choices, {
			Id = player.UserId,
			Choice = self._choices[player],
		})
	end
	return choices
end

-- Solo is only meaningful alone. When a second player joins, solo choosers are
-- moved to multiplayer so the lobby does not deadlock on an invalid choice.
function ModeService:_Normalize()
	if #Players:GetPlayers() <= 1 then
		return
	end
	for player, choice in self._choices do
		if choice == "Solo" then
			self._choices[player] = ModeConfig.Multiplayer
			NetServer.Fire(player, "Notify", {
				kind = "info",
				text = "Another player joined, so you were switched to Multiplayer",
			})
		end
	end
end

function ModeService:GetCounts(): ModeRules.Counts
	return ModeRules.Count(self:_Choices())
end

function ModeService:GetMode(): string
	return ModeRules.Resolve(
		self:_Choices(),
		#Players:GetPlayers(),
		ModeConfig.MinMultiplayerPlayers,
		ModeConfig.SoloEnabled
	)
end

-- The round director passes its own roster count; the live player list is the
-- authority here because it also carries the current choices.
function ModeService:CanStartRound(_playerCount: number): boolean
	return ModeRules.CanStart(
		self:_Choices(),
		#Players:GetPlayers(),
		ModeConfig.MinMultiplayerPlayers,
		ModeConfig.SoloEnabled
	)
end

function ModeService:GetStatus(): any
	local players = Players:GetPlayers()
	local choices = self:_Choices()
	local counts = ModeRules.Count(choices)
	local mode = ModeRules.Resolve(
		choices,
		#players,
		ModeConfig.MinMultiplayerPlayers,
		ModeConfig.SoloEnabled
	)
	return {
		mode = mode,
		counts = counts,
		playerCount = #players,
		required = ModeConfig.MinMultiplayerPlayers,
		soloEnabled = ModeConfig.SoloEnabled,
		soloAvailable = ModeConfig.SoloEnabled and #players <= 1,
		label = ModeRules.ReadyLabel(mode, counts, ModeConfig.MinMultiplayerPlayers),
	}
end

function ModeService:_Payload(): any
	local status = self:GetStatus()
	status.choices = {}
	for _, player in Players:GetPlayers() do
		status.choices[player.UserId] = self._choices[player]
	end
	return status
end

function ModeService:Broadcast()
	NetServer.FireAll("Round/ModeState", self:_Payload())
	self.Changed:Fire(self:GetStatus())
end

function ModeService:Choose(player: Player, requested: any): boolean
	print(
		`[AsymmetricStalker] mode request: player={player.UserId} requested={tostring(requested)} players={#Players:GetPlayers()}`
	)
	local mode = ModeRules.Sanitize(requested)
	if mode == nil then
		return false
	end

	local roundState = "WaitingForPlayers"
	pcall(function()
		roundState = Knit.GetService("RoundService"):GetState()
	end)
	if
		roundState ~= "WaitingForPlayers"
		and roundState ~= "Intermission"
		and roundState ~= "RoundOver"
	then
		NetServer.Fire(player, "Notify", {
			kind = "info",
			text = "Choose your mode between rounds",
		})
		self:Broadcast()
		return false
	end

	if not ModeRules.CanChoose(mode, #Players:GetPlayers(), ModeConfig.SoloEnabled) then
		local text = if mode == ModeConfig.Solo
			then "Solo needs an empty server. Choose Multiplayer to play with others."
			else "Choose a game mode to continue."
		NetServer.Fire(player, "Notify", { kind = "warn", text = text })
		self:Broadcast()
		return false
	end

	self._choices[player] = mode
	self:Broadcast()
	pcall(function()
		local roundService: any = Knit.GetService("RoundService")
		if roundService ~= nil then
			local started = roundService:RequestModeStart()
			print(
				`[AsymmetricStalker] mode reevaluate: mode={mode} state={roundService:GetState()} started={started}`
			)
		end
	end)
	NetServer.Fire(player, "Notify", {
		kind = "success",
		text = if mode == ModeConfig.Solo then "Solo mode selected" else "Multiplayer selected",
	})
	return true
end

return ModeService
