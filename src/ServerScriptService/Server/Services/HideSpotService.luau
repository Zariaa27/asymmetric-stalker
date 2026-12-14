--!strict

-- Physical hiding spots. MapDecor builds hollow containers with a hinged door;
-- this service wires ProximityPrompts, tweens the door, and moves hidden players
-- server-side. Clients only trigger prompts, so position and state stay owned by
-- the server.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Knit = require(ReplicatedStorage.Packages.Knit)
local Trove = require(ReplicatedStorage.Packages.Trove)

local HideSpotConfig = require(ReplicatedStorage.Shared.Config.HideSpotConfig)
local NetServer = require(ReplicatedStorage.Shared.Net.NetServer)
local HideSpotRules = require(script.Parent.Parent.Systems.HideSpotRules)

type Spot = {
	Id: string,
	Model: Model,
	Kind: string,
	Door: BasePart,
	Back: BasePart,
	HidePoint: BasePart,
	ExitPoint: BasePart,
	ClosedCFrame: CFrame,
	OpenCFrame: CFrame,
	Open: boolean,
	Tween: Tween?,
	DoorPrompt: ProximityPrompt?,
	HidePrompt: ProximityPrompt?,
	Occupant: Player?,
}

type HiddenRecord = {
	Spot: Spot,
	Character: Model,
	WalkSpeed: number,
	JumpPower: number,
	JumpHeight: number,
	RootAnchored: boolean,
	DeathConnection: RBXScriptConnection?,
}

local HideSpotService = Knit.CreateService({
	Name = "HideSpotService",
})

local function findPart(parent: Instance, name: string): BasePart?
	local instance = parent:FindFirstChild(name, true)
	if instance ~= nil and instance:IsA("BasePart") then
		return instance
	end
	return nil
end

local function makePrompt(
	parent: BasePart,
	name: string,
	action: string,
	object: string
): ProximityPrompt
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = name
	prompt.ActionText = action
	prompt.ObjectText = object
	prompt.HoldDuration = HideSpotConfig.HoldDuration
	prompt.MaxActivationDistance = HideSpotConfig.MaxActivationDistance
	prompt.RequiresLineOfSight = false
	prompt.Exclusivity = Enum.ProximityPromptExclusivity.OnePerButton
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.GamepadKeyCode = Enum.KeyCode.ButtonX
	prompt.Parent = parent
	return prompt
end

function HideSpotService:KnitInit()
	self._trove = Trove.new() :: any
	self._spotTrove = Trove.new() :: any
	self._spots = {} :: { [string]: Spot }
	self._hidden = {} :: { [Player]: HiddenRecord }
	self._cooldowns = {} :: { [Player]: number }
	self._playerTroves = {} :: { [Player]: any }
end

function HideSpotService:_BindPlayer(player: Player)
	local playerTrove = Trove.new() :: any
	local serviceTrove: any = self._trove
	self._playerTroves[player] = playerTrove
	serviceTrove:Add(playerTrove)
	playerTrove:Add(player.CharacterRemoving:Connect(function(character: Model)
		local record = self._hidden[player]
		if record ~= nil and record.Character == character then
			HideSpotService._Release(self, player, true)
		end
	end))
end

function HideSpotService:KnitStart()
	local lifecycleTrove: any = self._trove
	local mapService = Knit.GetService("MapService")
	lifecycleTrove:Add(NetServer.On("Hide/Leave", function(player: Player)
		self:Release(player)
	end))
	lifecycleTrove:Add(mapService.MapChanged:Connect(function()
		self:_Scan()
	end))
	lifecycleTrove:Add(mapService.MapUnloading:Connect(function()
		self:ReleaseAll()
		self._spotTrove:Clean()
		table.clear(self._spots)
	end))
	lifecycleTrove:Add(Players.PlayerRemoving:Connect(function(player: Player)
		HideSpotService._Release(self, player, true)
		self._cooldowns[player] = nil
		local playerTrove = self._playerTroves[player]
		if playerTrove ~= nil then
			playerTrove:Clean()
			self._playerTroves[player] = nil
		end
	end))
	lifecycleTrove:Add(Players.PlayerAdded:Connect(function(player: Player)
		self:_BindPlayer(player)
	end))
	for _, player in Players:GetPlayers() do
		self:_BindPlayer(player)
	end

	if mapService:GetActiveMap() ~= nil then
		self:_Scan()
	end
end

function HideSpotService:KnitStop()
	self:ReleaseAll()
	self._spotTrove:Clean()
	self._trove:Clean()
end

function HideSpotService:_Scan()
	local mapSpotTrove: any = self._spotTrove
	self:ReleaseAll()
	self._spotTrove:Clean()
	table.clear(self._spots)

	local mapService = Knit.GetService("MapService")
	local map = mapService:GetActiveMap()
	if map == nil then
		return
	end

	for _, descendant in map:GetDescendants() do
		if descendant:IsA("Model") and descendant:GetAttribute("HideSpot") == true then
			local door = findPart(descendant, "Door")
			local back = findPart(descendant, "Back")
			local hidePoint = findPart(descendant, "HidePoint")
			local exitPoint = findPart(descendant, "ExitPoint")
			local closed = door ~= nil and door:GetAttribute("ClosedCFrame") or nil
			local open = door ~= nil and door:GetAttribute("OpenCFrame") or nil

			if
				door == nil
				or back == nil
				or hidePoint == nil
				or exitPoint == nil
				or typeof(closed) ~= "CFrame"
				or typeof(open) ~= "CFrame"
			then
				continue
			end

			local idValue = descendant:GetAttribute("SpotId")
			local kindValue = descendant:GetAttribute("Kind")
			local id = if type(idValue) == "string" then idValue else descendant.Name
			local kind = if type(kindValue) == "string" then kindValue else "Hiding spot"

			door.CFrame = closed
			door.CanCollide = true
			door.CanQuery = true
			back.CanCollide = true
			back.CanQuery = true

			local spot: Spot = {
				Id = id,
				Model = descendant,
				Kind = kind,
				Door = door,
				Back = back,
				HidePoint = hidePoint,
				ExitPoint = exitPoint,
				ClosedCFrame = closed,
				OpenCFrame = open,
				Open = false,
				Tween = nil,
				DoorPrompt = nil,
				HidePrompt = nil,
				Occupant = nil,
			}

			local doorPrompt =
				makePrompt(door, `{id}_Door`, HideSpotRules.RestingPromptText(false), kind)
			local hidePrompt =
				makePrompt(back, `{id}_Hide`, HideSpotRules.PromptText(false, kind), kind)
			spot.DoorPrompt = doorPrompt
			spot.HidePrompt = hidePrompt
			self._spots[id] = spot

			mapSpotTrove:Add(doorPrompt)
			mapSpotTrove:Add(hidePrompt)
			mapSpotTrove:Add(doorPrompt.Triggered:Connect(function(player: Player)
				self:_ToggleDoor(player, spot)
			end))
			mapSpotTrove:Add(hidePrompt.Triggered:Connect(function(player: Player)
				self:_ToggleHide(player, spot)
			end))
		end
	end
end

function HideSpotService:_SetDoor(spot: Spot, open: boolean)
	spot.Open = open
	local prompt = spot.DoorPrompt
	if prompt ~= nil and prompt.Parent ~= nil then
		prompt.ActionText = HideSpotRules.RestingPromptText(open)
	end

	local existing = spot.Tween
	if existing ~= nil then
		existing:Cancel()
	end
	local target = if open then spot.OpenCFrame else spot.ClosedCFrame
	local tween = TweenService:Create(
		spot.Door,
		TweenInfo.new(
			HideSpotConfig.DoorTweenSeconds,
			Enum.EasingStyle.Quad,
			Enum.EasingDirection.Out
		),
		{ CFrame = target }
	)
	tween:Play()
	spot.Tween = tween
end

function HideSpotService:_ToggleDoor(player: Player, spot: Spot): boolean
	if self._hidden[player] ~= nil or spot.Model.Parent == nil then
		return false
	end
	local character = player.Character
	local root = if character ~= nil then character:FindFirstChild("HumanoidRootPart") else nil
	if root == nil or not root:IsA("BasePart") then
		return false
	end
	if
		(root.Position - spot.Door.Position).Magnitude
		> HideSpotConfig.MaxActivationDistance + 1
	then
		return false
	end
	if self:_OnCooldown(player) then
		return false
	end
	self:_SetDoor(spot, not spot.Open)
	return true
end

function HideSpotService:_OnCooldown(player: Player): boolean
	local now = os.clock()
	local untilAt = self._cooldowns[player]
	if untilAt ~= nil and now < untilAt then
		return true
	end
	self._cooldowns[player] = now + 0.5
	return false
end

function HideSpotService:IsHidden(player: Player): boolean
	return self._hidden[player] ~= nil
end

function HideSpotService:GetHiddenKind(player: Player): string?
	local record = self._hidden[player]
	return if record ~= nil then record.Spot.Kind else nil
end

function HideSpotService:_ToggleHide(player: Player, spot: Spot)
	if self._hidden[player] ~= nil then
		self:Release(player)
		return
	end

	if spot.Occupant ~= nil and spot.Occupant ~= player then
		NetServer.Fire(player, "Notify", { kind = "warn", text = "That hiding spot is occupied" })
		return
	end

	local character = player.Character
	local rootInstance: Instance? = if character ~= nil
		then character:FindFirstChild("HumanoidRootPart")
		else nil
	local root: BasePart? = if rootInstance ~= nil and rootInstance:IsA("BasePart")
		then rootInstance
		else nil
	local humanoid: Humanoid? = if character ~= nil
		then character:FindFirstChildOfClass("Humanoid")
		else nil
	if character == nil or root == nil or humanoid == nil then
		return
	end

	local roundState = "WaitingForPlayers"
	pcall(function()
		roundState = Knit.GetService("RoundService"):GetState()
	end)
	if roundState ~= "PrepPhase" and roundState ~= "HuntPhase" then
		NetServer.Fire(player, "Notify", {
			kind = "info",
			text = "Hiding spots are available during the round",
		})
		return
	end

	local role: string? = nil
	pcall(function()
		role = Knit.GetService("RoleService"):GetRole(player.UserId)
	end)

	local result = HideSpotRules.CanEnter({
		HasCharacter = true,
		Alive = humanoid.Health > 0,
		Hidden = false,
		Role = role,
		Distance = (root.Position - spot.HidePoint.Position).Magnitude,
	}, HideSpotConfig.MaxActivationDistance + 1)
	if not result.Allowed then
		local reason = result.Reason
		if reason ~= nil then
			NetServer.Fire(player, "Notify", { kind = "warn", text = reason })
		end
		return
	end
	if self:_OnCooldown(player) then
		return
	end

	local record: HiddenRecord = {
		Spot = spot,
		Character = character,
		WalkSpeed = humanoid.WalkSpeed,
		JumpPower = humanoid.JumpPower,
		JumpHeight = humanoid.JumpHeight,
		RootAnchored = root.Anchored,
		DeathConnection = nil,
	}
	self._hidden[player] = record
	spot.Occupant = player

	pcall(function()
		root:SetNetworkOwner(nil)
	end)
	root.Anchored = true
	root.CFrame = spot.HidePoint.CFrame
	humanoid.WalkSpeed = 0
	humanoid.JumpPower = 0
	humanoid.JumpHeight = 0
	player:SetAttribute("Hidden", true)
	self:_SetDoor(spot, false)

	local hidePrompt = spot.HidePrompt
	if hidePrompt ~= nil and hidePrompt.Parent ~= nil then
		hidePrompt.ActionText = HideSpotRules.PromptText(true, spot.Kind)
	end

	local deathConnection: RBXScriptConnection? = nil
	deathConnection = humanoid.Died:Connect(function()
		if deathConnection ~= nil then
			deathConnection:Disconnect()
		end
		HideSpotService._Release(self, player, true)
	end)
	record.DeathConnection = deathConnection

	NetServer.Fire(player, "Hide/State", { hidden = true, kind = spot.Kind })
	NetServer.Fire(player, "Notify", {
		kind = "info",
		text = `Hidden in the {spot.Kind}. Use the prompt to leave.`,
	})
end

function HideSpotService:Release(player: Player)
	HideSpotService._Release(self, player, false)
end

function HideSpotService._Release(self: any, player: Player, skipMove: boolean)
	local record = self._hidden[player]
	if record == nil then
		return
	end
	self._hidden[player] = nil

	local spot = record.Spot
	if spot.Occupant == player then
		spot.Occupant = nil
	end
	local deathConnection = record.DeathConnection
	if deathConnection ~= nil then
		deathConnection:Disconnect()
	end

	player:SetAttribute("Hidden", nil)
	local character = player.Character
	if character ~= nil and character == record.Character then
		local rootInstance = character:FindFirstChild("HumanoidRootPart")
		local root: BasePart? = if rootInstance ~= nil and rootInstance:IsA("BasePart")
			then rootInstance
			else nil
		local humanoid: Humanoid? = character:FindFirstChildOfClass("Humanoid")
		if root ~= nil then
			if not skipMove then
				root.CFrame = spot.ExitPoint.CFrame
			end
			root.Anchored = record.RootAnchored
			if not record.RootAnchored then
				pcall(function()
					root:SetNetworkOwnershipAuto()
				end)
			end
		end
		if humanoid ~= nil then
			humanoid.WalkSpeed = record.WalkSpeed
			humanoid.JumpPower = record.JumpPower
			humanoid.JumpHeight = record.JumpHeight
		end
	end

	local hidePrompt = spot.HidePrompt
	if hidePrompt ~= nil and hidePrompt.Parent ~= nil then
		hidePrompt.ActionText = HideSpotRules.PromptText(false, spot.Kind)
	end
	if not skipMove then
		self:_SetDoor(spot, true)
	end
	NetServer.Fire(player, "Hide/State", { hidden = false, kind = spot.Kind })
end

function HideSpotService:ResetAll()
	self:ReleaseAll()
end

function HideSpotService:ReleaseAll()
	local players: { Player } = {}
	for player in self._hidden do
		table.insert(players, player)
	end
	for _, player in players do
		HideSpotService._Release(self, player, true)
	end
end

return HideSpotService
