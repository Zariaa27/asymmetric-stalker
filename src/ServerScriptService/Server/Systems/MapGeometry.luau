--!strict

export type Palette = { [string]: Color3 }

export type MapGeometry = {
	Build: (self: MapGeometry, definition: any, hideSpotConfig: any) -> Model,
	CreatePart: (
		self: MapGeometry,
		parent: Instance,
		name: string,
		size: Vector3,
		cframe: CFrame,
		color: Color3,
		material: Enum.Material
	) -> Part,
}

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MapConfig = require(ReplicatedStorage.Shared.Config.MapConfig)
local MapDecor = require(script.Parent.MapDecor)
local ZoneBuilder = require(script.Parent.ZoneBuilder)

local MapGeometry = {}
MapGeometry.__index = MapGeometry

local function createPart(
	parent: Instance,
	name: string,
	size: Vector3,
	cframe: CFrame,
	color: Color3,
	material: Enum.Material
): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	part.Material = material
	part.Anchored = true
	part.CanCollide = true
	part.CanQuery = true
	part.CanTouch = true
	part.CollisionGroup = "Default"
	part:SetAttribute("CollisionRole", "Structural")
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.CastShadow = true
	part.Parent = parent
	return part
end

function MapGeometry.new(): MapGeometry
	return setmetatable({}, MapGeometry) :: MapGeometry
end

function MapGeometry.CreatePart(
	_self: MapGeometry,
	parent: Instance,
	name: string,
	size: Vector3,
	cframe: CFrame,
	color: Color3,
	material: Enum.Material
): Part
	return createPart(parent, name, size, cframe, color, material)
end

local function addRoom(model: Model, palette: Palette, cx: number, cz: number, themeSeed: number)
	local floorColor = palette.Floor or Color3.fromRGB(42, 40, 46)
	local wallColor = palette.Wall or Color3.fromRGB(62, 58, 66)
	createPart(
		model,
		"Floor",
		Vector3.new(96, 1, 96),
		CFrame.new(cx, 0, cz),
		floorColor,
		Enum.Material.Slate
	)

	-- Four walls with wide gateway openings. The central floor remains connected for mobile camera and movement.
	createPart(
		model,
		"Wall_N",
		Vector3.new(96, 18, 1),
		CFrame.new(cx, 9, cz - 48),
		wallColor,
		Enum.Material.Brick
	)
	createPart(
		model,
		"Wall_S",
		Vector3.new(96, 18, 1),
		CFrame.new(cx, 9, cz + 48),
		wallColor,
		Enum.Material.Brick
	)
	createPart(
		model,
		"Wall_W",
		Vector3.new(1, 18, 96),
		CFrame.new(cx - 48, 9, cz),
		wallColor,
		Enum.Material.Brick
	)
	createPart(
		model,
		"Wall_E",
		Vector3.new(1, 18, 96),
		CFrame.new(cx + 48, 9, cz),
		wallColor,
		Enum.Material.Brick
	)

	-- Corner alcoves give each map readable side rooms and a place for themed props.
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			createPart(
				model,
				"AlcoveWallX",
				Vector3.new(1, 18, 14),
				CFrame.new(cx + sx * 24, 9, cz + sz * 37),
				wallColor,
				Enum.Material.Brick
			)
			createPart(
				model,
				"AlcoveWallZ",
				Vector3.new(14, 18, 1),
				CFrame.new(cx + sx * 37, 9, cz + sz * 24),
				wallColor,
				Enum.Material.Brick
			)
		end
	end

	-- A ceiling with a central skylight keeps the interiors dark enough for lamps and
	-- flashlights while preserving a moonlit landmark at the centre of the arena.
	local ceilingColor = wallColor:Lerp(Color3.fromRGB(12, 11, 13), 0.45)
	createPart(
		model,
		"Ceiling_N",
		Vector3.new(96, 1, 38),
		CFrame.new(cx, 18.5, cz - 29),
		ceilingColor,
		Enum.Material.Slate
	)
	createPart(
		model,
		"Ceiling_S",
		Vector3.new(96, 1, 38),
		CFrame.new(cx, 18.5, cz + 29),
		ceilingColor,
		Enum.Material.Slate
	)
	createPart(
		model,
		"Ceiling_W",
		Vector3.new(38, 1, 20),
		CFrame.new(cx - 29, 18.5, cz),
		ceilingColor,
		Enum.Material.Slate
	)
	createPart(
		model,
		"Ceiling_E",
		Vector3.new(38, 1, 20),
		CFrame.new(cx + 29, 18.5, cz),
		ceilingColor,
		Enum.Material.Slate
	)
	for _, offset in { -10, 10 } do
		createPart(
			model,
			"SkylightTrimX",
			Vector3.new(24, 0.2, 0.5),
			CFrame.new(cx, 17.75, cz + offset),
			palette.Accent or Color3.fromRGB(130, 40, 40),
			Enum.Material.Neon
		)
		createPart(
			model,
			"SkylightTrimZ",
			Vector3.new(0.5, 0.2, 24),
			CFrame.new(cx + offset, 17.75, cz),
			palette.Accent or Color3.fromRGB(130, 40, 40),
			Enum.Material.Neon
		)
	end
	local skylight = createPart(
		model,
		"SkylightGlass",
		Vector3.new(20, 0.12, 20),
		CFrame.new(cx, 18.06, cz),
		Color3.fromRGB(112, 142, 160),
		Enum.Material.Glass
	)
	skylight.Transparency = 0.38
	skylight:SetAttribute("CollisionRole", "Structural")

	local accent = palette.Accent or Color3.fromRGB(130, 40, 40)
	local layoutVariant = themeSeed % 4
	for index = 1, 8 do
		local angle = ((index * 45 + layoutVariant * 19) % 360) * math.pi / 180
		local radius = 18 + (index % 3) * 7
		local x = cx + math.cos(angle) * radius
		local z = cz + math.sin(angle) * radius
		local cover = createPart(
			model,
			`Cover_{index}`,
			Vector3.new(7, 4, 3),
			CFrame.new(x, 2.5, z) * CFrame.Angles(0, angle, 0),
			accent,
			Enum.Material.Concrete
		)
		cover:SetAttribute("Hideable", true)
		cover:SetAttribute("HideableProp", true)
		cover:SetAttribute("CoverSpot", true)
		cover:SetAttribute("MobileSafe", true)
		CollectionService:AddTag(cover, MapConfig.Tags.HideableProp)
		CollectionService:AddTag(cover, MapConfig.Tags.MorphProp)
		CollectionService:AddTag(cover, MapConfig.Tags.CoverSpot)
		cover.CanQuery = true
	end

	-- A tall shared landmark gives mobile players a readable navigation target.
	createPart(
		model,
		"Landmark",
		Vector3.new(5, 16, 5),
		CFrame.new(cx, 8, cz),
		accent,
		Enum.Material.Concrete
	)
end

function MapGeometry.Build(_self: MapGeometry, definition: any, hideSpotConfig: any): Model
	local model = Instance.new("Model")
	model.Name = definition.Id
	model:SetAttribute("MaxPlayers", definition.MaxPlayers)
	model:SetAttribute("ZoneStages", definition.ZoneStages)
	local bounds = definition.Bounds
	model:SetAttribute("OobMin", Vector3.new(bounds.Min.X, bounds.Min.Y, bounds.Min.Z))
	model:SetAttribute("OobMax", Vector3.new(bounds.Max.X, bounds.Max.Y, bounds.Max.Z))

	local palette: Palette = {
		Floor = Color3.fromRGB(
			definition.Palette.Floor.R,
			definition.Palette.Floor.G,
			definition.Palette.Floor.B
		),
		Wall = Color3.fromRGB(
			definition.Palette.Wall.R,
			definition.Palette.Wall.G,
			definition.Palette.Wall.B
		),
		Accent = Color3.fromRGB(
			definition.Palette.Accent.R,
			definition.Palette.Accent.G,
			definition.Palette.Accent.B
		),
	}

	addRoom(model, palette, 0, 0, string.len(definition.Id))
	local floor = model:FindFirstChild("Floor")
	assert(floor ~= nil and floor:IsA("BasePart"), `map {definition.Id} has no Floor part`)
	for index, point in definition.SpawnPoints do
		local spawnMarker = Instance.new("Attachment")
		spawnMarker.Name = `SpawnMarker_{index}`
		spawnMarker.CFrame = CFrame.new(point.X, point.Y, point.Z)
		spawnMarker:SetAttribute("SpawnIndex", index)
		spawnMarker.Parent = floor
		CollectionService:AddTag(spawnMarker, MapConfig.Tags.MapSpawn)
	end
	ZoneBuilder.Build(model, palette.Accent or Color3.fromRGB(130, 40, 40))
	MapDecor.Build(model, definition, palette, hideSpotConfig)

	local landmark = model:FindFirstChild("Landmark", true)
	if landmark ~= nil and landmark:IsA("BasePart") then
		landmark.Name = `Landmark_{definition.Theme}`
		landmark.Material = Enum.Material.Neon
		landmark.Transparency = 0.62
		landmark:SetAttribute("CentralLandmark", true)
		CollectionService:AddTag(landmark, MapConfig.Tags.CentralLandmark)
	end

	local primary = model:FindFirstChild("Floor") :: BasePart?
	if primary ~= nil then
		model.PrimaryPart = primary
	end
	return model
end

return MapGeometry
