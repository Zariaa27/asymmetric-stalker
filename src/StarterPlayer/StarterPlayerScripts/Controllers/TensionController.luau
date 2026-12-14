--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local NetClient = require(ReplicatedStorage.Shared.Net.NetClient)

local TensionController = {}

local tier = 0

function TensionController.Start()
	NetClient.On("Hunt/Proximity", function(payload: any)
		if type(payload) ~= "table" or type(payload.tier) ~= "number" then
			return
		end
		tier = math.clamp(math.floor(payload.tier), 0, 3)
	end)
	NetClient.On("Hunt/Noise", function(_payload: any)
		-- Audio/haptic hooks land here without receiving hunter coordinates.
	end)
end

function TensionController.GetTier(): number
	return tier
end

return TensionController
