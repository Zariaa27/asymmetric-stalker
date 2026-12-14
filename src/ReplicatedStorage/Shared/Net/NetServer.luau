--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Definitions = require(script.Parent.Definitions)
local Validators = require(script.Parent.Validators)
local NetConfig = require(script.Parent.Parent.Config.NetConfig)
local NonceCache = require(script.Parent.Parent.Util.NonceCache)
local RateLimiter = require(script.Parent.Parent.Util.RateLimiter)

type Handler = (player: Player, payload: any) -> ()

local NetServer = {}

local remotes: { [string]: RemoteEvent } = {}
local handlers: { [string]: Handler } = {}
local limiters: { [string]: any } = {}
local connections: { RBXScriptConnection } = {}
local folder: Folder? = nil
local nonces = NonceCache.new(NetConfig.NonceCapacity, NetConfig.NonceTtlSeconds)

local function stripNonce(payload: any): any
	local copy = {}
	for key, value in payload do
		if key ~= "nonce" then
			copy[key] = value
		end
	end
	return copy
end

local function handle(name: string, definition: any, player: Player, payload: any)
	local handler = handlers[name]
	if handler == nil then
		return
	end

	local limiter = limiters[name]
	if limiter ~= nil and not limiter:Allow(tostring(player.UserId)) then
		return
	end

	if definition.RequiresNonce then
		if type(payload) ~= "table" or not Validators.IsNonce(payload.nonce) then
			return
		end
		if not nonces:Accept(player.UserId, payload.nonce) then
			return
		end
		payload = stripNonce(payload)
	end

	local validate: ((payload: any) -> boolean)? = definition.Validate
	if validate ~= nil and not validate(payload) then
		return
	end

	local ok, err = pcall(handler, player, payload)
	if not ok then
		warn(`[Net] handler error on {name} for {player.Name}: {err}`)
	end
end

function NetServer.Start()
	if folder ~= nil then
		return
	end

	local netFolder = Instance.new("Folder")
	netFolder.Name = "Net"
	netFolder.Parent = ReplicatedStorage
	folder = netFolder

	for name, definition in Definitions do
		local remote = Instance.new("RemoteEvent")
		remote.Name = name
		remote.Parent = netFolder
		remotes[name] = remote

		if definition.Direction == "ClientToServer" and definition.RateLimit ~= nil then
			limiters[name] = RateLimiter.new(definition.RateLimit)
		end
	end

	for name, remote in remotes do
		local definition = Definitions[name]
		if definition.Direction == "ClientToServer" then
			local connection = remote.OnServerEvent:Connect(function(player, payload)
				handle(name, definition, player, payload)
			end)
			table.insert(connections, connection)
		end
	end
end

function NetServer.On(name: string, handler: Handler): () -> ()
	local definition = Definitions[name]
	assert(definition ~= nil, `Unknown remote: {name}`)
	assert(definition.Direction == "ClientToServer", `Cannot listen to server remote: {name}`)
	assert(handlers[name] == nil, `Handler already registered: {name}`)

	handlers[name] = handler

	return function()
		if handlers[name] == handler then
			handlers[name] = nil
		end
	end
end

function NetServer.Fire(player: Player, name: string, payload: any?)
	local definition = Definitions[name]
	assert(definition ~= nil, `Unknown remote: {name}`)
	assert(definition.Direction == "ServerToClient", `Cannot fire client remote: {name}`)

	local remote = remotes[name]
	if remote == nil then
		NetServer.Start()
		remote = remotes[name]
	end

	remote:FireClient(player, payload)
end

function NetServer.FireAll(name: string, payload: any?)
	local definition = Definitions[name]
	assert(definition ~= nil, `Unknown remote: {name}`)
	assert(definition.Direction == "ServerToClient", `Cannot fire client remote: {name}`)

	local remote = remotes[name]
	if remote == nil then
		NetServer.Start()
		remote = remotes[name]
	end

	remote:FireAllClients(payload)
end

function NetServer.Stop()
	for _, connection in connections do
		connection:Disconnect()
	end
	table.clear(connections)
	table.clear(handlers)
	table.clear(limiters)
	table.clear(remotes)
	nonces:Clear()

	if folder ~= nil then
		folder:Destroy()
		folder = nil
	end
end

return NetServer
