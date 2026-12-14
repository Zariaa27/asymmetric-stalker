--!strict

local Players = game:GetService("Players")
local player = Players.LocalPlayer
local character = player.Character or player.CharacterAdded:Wait()
local humanoid = character:WaitForChild("Humanoid") :: Humanoid
local lastEmission = os.clock()
humanoid.Running:Connect(function(speed: number)
	if speed < 1 then
		return
	end
	local now = os.clock()
	if now - lastEmission < 0.45 then
		return
	end
	lastEmission = now
	-- Cosmetic intent only; server NoiseService re-emits authoritative noise to nearby players.
	print("FOOTSTEP_INTENT", if speed >= 20 then "Sprint" else "Walk")
end)
