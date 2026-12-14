--!strict

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Knit = require(ReplicatedStorage.Packages.Knit)
local Signal = require(ReplicatedStorage.Packages.Signal)

local NetServer = require(ReplicatedStorage.Shared.Net.NetServer)
local MorphRules = require(script.Parent.Parent.Systems.MorphRules)

local MorphService = Knit.CreateService({
	Name = "MorphService",
})

MorphService.Morphed = Signal.new()

function MorphService:KnitInit()
	self._morphs = {} :: { [Player]: Model }
end

function MorphService:KnitStart()
	NetServer.On("Morph/Request", function(player: Player, payload: any)
		self:Request(player, payload)
	end)
	NetServer.On("Morph/Exit", function(player: Player, _payload: any)
		self:Exit(player)
	end)
end

function MorphService:Request(player: Player, payload: any): boolean
	if type(payload) ~= "table" or type(payload.propId) ~= "string" then
		NetServer.Fire(player, "Morph/Result", { ok = false, reason = "Invalid prop" })
		return false
	end

	local prop = workspace:FindFirstChild(payload.propId, true)
	if prop == nil or not prop:IsA("BasePart") then
		NetServer.Fire(player, "Morph/Result", { ok = false, reason = "Prop not found" })
		return false
	end
	if not CollectionService:HasTag(prop, "MorphProp") then
		NetServer.Fire(player, "Morph/Result", { ok = false, reason = "Prop not whitelisted" })
		return false
	end

	local character = player.Character
	if character == nil then
		return false
	end
	local root = character:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then
		return false
	end
	local bounds = prop.Size
	local ray = workspace:Raycast(root.Position, prop.Position - root.Position)
	local allowed = MorphRules.CanMorph({
		InWorkspace = prop:IsDescendantOf(workspace),
		Tagged = CollectionService:HasTag(prop, "MorphProp"),
		Claimed = prop:GetAttribute("ClaimedBy") ~= nil,
		Distance = (prop.Position - root.Position).Magnitude,
		LineOfSightClear = ray == nil,
		Width = bounds.X,
		Height = bounds.Y,
		Depth = bounds.Z,
	})
	if not allowed then
		NetServer.Fire(player, "Morph/Result", { ok = false, reason = "Morph unavailable" })
		return false
	end

	prop:SetAttribute("ClaimedBy", player.UserId)
	local clone = prop:Clone()
	clone.Name = `Morph_{player.UserId}`
	clone.Anchored = false
	clone.CanCollide = false
	clone.CanTouch = false
	clone.CanQuery = false
	clone.Parent = character
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = root
	weld.Part1 = clone
	weld.Parent = clone
	clone.CFrame = root.CFrame
	self._morphs[player] = clone

	NetServer.Fire(player, "Morph/Result", { ok = true, propId = prop.Name })
	self.Morphed:Fire(player, prop.Name)
	return true
end

function MorphService:Exit(player: Player)
	local clone = self._morphs[player]
	if clone ~= nil then
		clone:Destroy()
		self._morphs[player] = nil
	end
	NetServer.Fire(player, "Morph/Result", { ok = true, propId = "" })
end

return MorphService
