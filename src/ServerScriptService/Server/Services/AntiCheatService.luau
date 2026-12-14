--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Knit = require(ReplicatedStorage.Packages.Knit)
local NetServer = require(ReplicatedStorage.Shared.Net.NetServer)
local Scheduler = require(ReplicatedStorage.Shared.Util.Scheduler)
local MovementAudit = require(script.Parent.Parent.Systems.MovementAudit)

local AntiCheatService = Knit.CreateService({
	Name = "AntiCheatService",
})

function AntiCheatService:KnitInit()
	self._cancel = nil :: (() -> ())?
	self._positions = {} :: { [Player]: Vector3 }
	self._strikes = {} :: { [Player]: number }
	self._elapsed = 0
end

function AntiCheatService:KnitStart()
	local scheduler = Scheduler.GetShared()
	self._cancel = scheduler:Add("AntiCheatService.Movement", function(dt: number)
		self._elapsed += dt
		if self._elapsed < 3 then
			return
		end
		self._elapsed = 0
		self:_Audit()
	end, 40)
	scheduler:Start()

	Players.PlayerRemoving:Connect(function(player: Player)
		self._positions[player] = nil
		self._strikes[player] = nil
	end)
end

function AntiCheatService:KnitStop()
	local cancel: (() -> ())? = self._cancel
	if cancel ~= nil then
		(cancel :: () -> ())()
	end
	self._cancel = nil
end

function AntiCheatService:_Audit()
	for _, player in Players:GetPlayers() do
		local character = player.Character
		if character == nil then
			continue
		end
		local root = character:FindFirstChild("HumanoidRootPart")
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		if not root or not root:IsA("BasePart") or humanoid == nil then
			continue
		end

		local previous = self._positions[player]
		if previous ~= nil then
			local result = MovementAudit.IsImpossible({
				Player = player,
				Position = root.Position,
				Elapsed = 3,
				MaxSpeed = math.max(humanoid.WalkSpeed, 24),
			}, previous)
			if result then
				local strike = MovementAudit.Strike(self._strikes[player] or 0)
				self._strikes[player] = strike.StrikeCount
				character:PivotTo(CFrame.new(previous + Vector3.new(0, 3, 0)))
				NetServer.Fire(
					player,
					"AntiCheat/Correction",
					{ cframe = { x = previous.X, y = previous.Y, z = previous.Z } }
				)
				if strike.Kick then
					player:Kick("Movement validation failed.")
				end
			end
		end
		self._positions[player] = root.Position
	end
end

return AntiCheatService
