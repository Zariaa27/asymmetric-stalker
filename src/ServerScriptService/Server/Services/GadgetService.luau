--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Knit = require(ReplicatedStorage.Packages.Knit)
local Trove = require(ReplicatedStorage.Packages.Trove)
local Signal = require(ReplicatedStorage.Packages.Signal)

local GadgetConfig = require(ReplicatedStorage.Shared.Config.GadgetConfig)
local NetServer = require(ReplicatedStorage.Shared.Net.NetServer)
local GadgetRules = require(script.Parent.Parent.Systems.GadgetRules)

local GadgetService = Knit.CreateService({
	Name = "GadgetService",
})

GadgetService.Placed = Signal.new()

function GadgetService:KnitInit()
	self._trove = Trove.new()
	self._charges = {} :: { [Player]: { [string]: number } }
	self._cooldowns = {} :: { [Player]: { [string]: number } }
end

function GadgetService:KnitStart()
	NetServer.On("Gadget/Use", function(player: Player, payload: any)
		self:Use(player, payload)
	end)
end

function GadgetService:KnitStop()
	self._trove:Clean()
end

function GadgetService:_Reset(player: Player)
	self._charges[player] = { Decoy = 1, Flashbang = 2, Smoke = 2, Snare = 1 }
	self._cooldowns[player] = { Decoy = 0, Flashbang = 0, Smoke = 0, Snare = 0 }
end

function GadgetService:Use(player: Player, payload: any): boolean
	if type(payload) ~= "table" then
		return false
	end
	local kind = payload.gadgetId
	if
		type(kind) ~= "string"
		or type(payload.x) ~= "number"
		or type(payload.y) ~= "number"
		or type(payload.z) ~= "number"
	then
		return false
	end
	if self._charges[player] == nil then
		self:_Reset(player)
	end

	local character = player.Character
	if character == nil then
		return false
	end
	local root = character:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then
		return false
	end

	local target = Vector3.new(payload.x, payload.y, payload.z)
	local distance = (target - root.Position).Magnitude
	local ray = workspace:Raycast(root.Position, target - root.Position)
	local allowed = GadgetRules.CanUse({
		Kind = kind,
		Owned = true,
		Charges = self._charges[player][kind] or 0,
		CooldownEndsAt = self._cooldowns[player][kind] or 0,
		Now = os.clock(),
		Distance = distance,
		LineOfSightClear = ray == nil,
	}, GadgetConfig)
	if not allowed then
		return false
	end

	self._charges[player][kind] -= 1
	local cooldown = 30
	if kind == "Decoy" then
		cooldown = GadgetConfig.Decoy.Cooldown
	elseif kind == "Flashbang" then
		cooldown = GadgetConfig.Flashbang.Cooldown
	elseif kind == "Smoke" then
		cooldown = GadgetConfig.Smoke.Cooldown
	elseif kind == "Snare" then
		cooldown = GadgetConfig.Snare.Cooldown
	end
	self._cooldowns[player][kind] = os.clock() + cooldown

	local owner = Instance.new("Model")
	owner.Name = `Gadget_{kind}_{player.UserId}`
	owner:SetAttribute("OwnerUserId", player.UserId)
	owner:SetAttribute("Kind", kind)
	owner.Parent = Workspace

	local effect = Instance.new("Part")
	effect.Name = "GadgetEffect"
	effect.Size = Vector3.new(3, 3, 3)
	effect.CFrame = CFrame.new(target)
	effect.Anchored = true
	effect.Color = if kind == "Smoke"
		then Color3.fromRGB(120, 120, 120)
		else Color3.fromRGB(170, 50, 50)
	effect.Material = if kind == "Smoke" then Enum.Material.SmoothPlastic else Enum.Material.Neon
	effect.Transparency = if kind == "Smoke" then 0.25 else 0
	effect.Parent = owner

	local life = if kind == "Decoy"
		then GadgetConfig.Decoy.Life
		elseif kind == "Smoke" then GadgetConfig.Smoke.Life
		else 8
	local ownerTrove = Trove.new()
	ownerTrove:Add(owner)
	ownerTrove:Add(task.delay(life, function()
		ownerTrove:Clean()
	end))

	NetServer.FireAll("Gadget/Placed", {
		kind = kind,
		pos = { x = target.X, y = target.Y, z = target.Z },
		ownerId = player.UserId,
		life = life,
	})
	self.Placed:Fire(player, kind, target)
	return true
end

return GadgetService
