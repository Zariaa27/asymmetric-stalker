--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Definitions = require(script.Parent.Definitions)

type Handler = (payload: any) -> ()

local NetClient = {}

local remotes: { [string]: RemoteEvent } = {}
local handlers: { [string]: { Handler } } = {}
local connections: { RBXScriptConnection } = {}
local folder: Folder? = nil
local nextNonce = 0

local function getRemote(name: string): RemoteEvent
	local remote = remotes[name]
	if remote ~= nil then
		return remote
	end

	local netFolder = folder or (ReplicatedStorage:WaitForChild("Net") :: Folder)
	folder = netFolder

	remote = netFolder:WaitForChild(name) :: RemoteEvent
	remotes[name] = remote
	return remote
end

function NetClient.Start()
	for name, definition in Definitions do
		if definition.Direction == "ServerToClient" then
			local remote = getRemote(name)
			local connection = remote.OnClientEvent:Connect(function(payload)
				local list = handlers[name]
				if list == nil then
					return
				end

				for _, handler in list do
					local ok, err = pcall(handler, payload)
					if not ok then
						warn(`[Net] handler error on {name}: {err}`)
					end
				end
			end)
			table.insert(connections, connection)
		end
	end
end

function NetClient.On(name: string, handler: Handler): () -> ()
	local definition = Definitions[name]
	assert(definition ~= nil, `Unknown remote: {name}`)
	assert(definition.Direction == "ServerToClient", `Cannot listen to client remote: {name}`)

	local list = handlers[name]
	if list == nil then
		list = {}
		handlers[name] = list
	end
	table.insert(list, handler)

	return function()
		local index = table.find(list, handler)
		if index ~= nil then
			table.remove(list, index)
		end
	end
end

function NetClient.Fire(name: string, payload: any?)
	local definition = Definitions[name]
	assert(definition ~= nil, `Unknown remote: {name}`)
	assert(definition.Direction == "ClientToServer", `Cannot fire server remote: {name}`)

	local remote = getRemote(name)
	if definition.RequiresNonce then
		local request = if type(payload) == "table" then table.clone(payload) else {}
		if request.nonce == nil then
			nextNonce += 1
			request.nonce = nextNonce
		end
		remote:FireServer(request)
	elseif payload == nil then
		remote:FireServer()
	else
		remote:FireServer(payload)
	end
end

function NetClient.Stop()
	for _, connection in connections do
		connection:Disconnect()
	end
	table.clear(connections)
	table.clear(handlers)
	table.clear(remotes)
	folder = nil
end

return NetClient
