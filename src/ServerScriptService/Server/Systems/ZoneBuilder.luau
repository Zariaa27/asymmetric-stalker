--!strict

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MapConfig = require(ReplicatedStorage.Shared.Config.MapConfig)
local ZoneBuilder = {}

local function createZone(parent: Instance, name: string, radius: number, accent: Color3): Model
	local zone = Instance.new("Model")
	zone.Name = name
	zone:SetAttribute("Radius", radius)
	zone:SetAttribute("ZoneStage", true)
	CollectionService:AddTag(zone, MapConfig.Tags.ZoneStage)
	zone.Parent = parent

	local segmentCount = 8
	local segmentLength = radius * 0.8
	for index = 1, segmentCount do
		local angle = (index - 1) / segmentCount * math.pi * 2
		local barricade = Instance.new("Part")
		barricade.Name = `Barrier_{index}`
		barricade.Size = Vector3.new(segmentLength, 5, 1)
		barricade.CFrame = CFrame.new(math.cos(angle) * radius, 2.5, math.sin(angle) * radius)
			* CFrame.Angles(0, angle + math.pi / 2, 0)
		barricade.Color = accent
		barricade.Material = Enum.Material.Concrete
		barricade.Anchored = true
		barricade.CollisionGroup = "Default"
		barricade:SetAttribute("CollisionRole", "Structural")
		barricade:SetAttribute("ZoneBoundary", true)
		barricade.CanCollide = true
		barricade.CanQuery = true
		barricade.CanTouch = true
		barricade.Transparency = 0.18
		barricade.Parent = zone
	end
	return zone
end

function ZoneBuilder.Build(parent: Instance, accent: Color3): Folder
	local folder = Instance.new("Folder")
	folder.Name = "ZoneStages"
	folder.Parent = parent

	createZone(folder, "Stage1", 38, accent)
	createZone(folder, "Stage2", 28, accent)
	createZone(folder, "Stage3", 18, accent)
	folder:GetAttribute("Radius")
	return folder
end

return ZoneBuilder
