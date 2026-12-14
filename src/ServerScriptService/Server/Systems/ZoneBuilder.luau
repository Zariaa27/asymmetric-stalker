--!strict

local ZoneBuilder = {}

local function createZone(parent: Instance, name: string, radius: number, accent: Color3): Model
	local zone = Instance.new("Model")
	zone.Name = name
	zone:SetAttribute("Radius", radius)
	zone.Parent = parent

	for index = 1, 8 do
		local angle = (index - 1) / 8 * math.pi * 2
		local barricade = Instance.new("Part")
		barricade.Name = `Barrier_{index}`
		barricade.Size = Vector3.new(14, 5, 1)
		barricade.CFrame = CFrame.new(math.cos(angle) * radius, 2.5, math.sin(angle) * radius)
			* CFrame.Angles(0, angle + math.pi / 2, 0)
		barricade.Color = accent
		barricade.Material = Enum.Material.Concrete
		barricade.Anchored = true
		barricade.CanCollide = true
		barricade.CanQuery = true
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
