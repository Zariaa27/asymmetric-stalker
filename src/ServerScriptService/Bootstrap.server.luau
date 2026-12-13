--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Knit = require(ReplicatedStorage.Packages.Knit)
local NetServer = require(ReplicatedStorage.Shared.Net.NetServer)

NetServer.Start()

Knit.AddServices(ServerScriptService.Server.Services)

Knit.Start()
	:andThen(function()
		print("[AsymmetricStalker] server bootstrap OK")
	end)
	:catch(function(err: any)
		warn(`[AsymmetricStalker] server bootstrap failed: {err}`)
	end)
