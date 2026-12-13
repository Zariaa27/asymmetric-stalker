--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Knit = require(ReplicatedStorage:WaitForChild("Packages"):WaitForChild("Knit"))
local NetClient = require(ReplicatedStorage.Shared.Net.NetClient)

NetClient.Start()

Knit.Start()
	:andThen(function()
		print("[AsymmetricStalker] client bootstrap OK")
	end)
	:catch(function(err: any)
		warn(`[AsymmetricStalker] client bootstrap failed: {err}`)
	end)
