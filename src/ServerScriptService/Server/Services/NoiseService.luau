--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Knit = require(ReplicatedStorage.Packages.Knit)
local NetServer = require(ReplicatedStorage.Shared.Net.NetServer)
local Scheduler = require(ReplicatedStorage.Shared.Util.Scheduler)
local NoiseBus = require(script.Parent.Parent.Systems.NoiseBus)

local NoiseService = Knit.CreateService({
	Name = "NoiseService",
})

function NoiseService:KnitInit()
	self._cancel = nil :: (() -> ())?
	self._events = {} :: { NoiseBus.NoiseEvent }
	self._elapsed = 0
end

function NoiseService:KnitStart()
	local scheduler = Scheduler.GetShared()
	self._cancel = scheduler:Add("NoiseService.Proximity", function(dt: number)
		self._elapsed += dt
		if self._elapsed < 0.25 then
			return
		end
		self._elapsed = 0
		self:_BroadcastProximity()
	end, 30)
	scheduler:Start()
end

function NoiseService:KnitStop()
	local cancel: (() -> ())? = self._cancel
	if cancel ~= nil then
		(cancel :: () -> ())()
	end
	self._cancel = nil
	self._events = {}
end

function NoiseService:_BroadcastProximity()
	local hunters: { Player } = {}
	local soloHunterPosition: Vector3? = nil
	local soloOk, soloService = pcall(function()
		return Knit.GetService("SoloModeService")
	end)
	if soloOk and soloService ~= nil then
		soloHunterPosition = soloService:GetHunterPosition()
	end
	for _, player in Players:GetPlayers() do
		local roleService = nil
		pcall(function()
			roleService = Knit.GetService("RoleService")
		end)
		if roleService ~= nil and roleService:GetRole(player.UserId) == "Hunter" then
			table.insert(hunters, player)
		end
	end

	for _, hider in Players:GetPlayers() do
		local roleService = nil
		pcall(function()
			roleService = Knit.GetService("RoleService")
		end)
		if roleService ~= nil and roleService:GetRole(hider.UserId) == "Hunter" then
			continue
		end
		local hiderRoot = hider.Character and hider.Character:FindFirstChild("HumanoidRootPart")
		if not hiderRoot or not hiderRoot:IsA("BasePart") then
			continue
		end

		local nearest = math.huge
		if #hunters == 0 and soloHunterPosition ~= nil then
			nearest = (hiderRoot.Position - soloHunterPosition).Magnitude
		end
		for _, hunter in hunters do
			local hunterRoot = hunter.Character
				and hunter.Character:FindFirstChild("HumanoidRootPart")
			if hunterRoot ~= nil and hunterRoot:IsA("BasePart") then
				nearest = math.min(nearest, (hiderRoot.Position - hunterRoot.Position).Magnitude)
			end
		end
		if nearest == math.huge then
			continue
		end
		NetServer.Fire(hider, "Hunt/Proximity", { tier = NoiseBus.ProximityTier(nearest) })
	end
end

function NoiseService:Emit(owner: Player, position: Vector3, radius: number, kind: string)
	if
		not NoiseBus.Emit({
			Position = position,
			Radius = radius,
			Kind = kind,
			OwnerUserId = owner.UserId,
		})
	then
		return
	end
	for _, receiver in Players:GetPlayers() do
		local root = receiver.Character and receiver.Character:FindFirstChild("HumanoidRootPart")
		if
			root ~= nil
			and root:IsA("BasePart")
			and (root.Position - position).Magnitude <= radius
		then
			NetServer.Fire(receiver, "Hunt/Noise", {
				pos = { x = position.X, y = position.Y, z = position.Z },
				radius = radius,
				kind = kind,
			})
		end
	end
end

return NoiseService
