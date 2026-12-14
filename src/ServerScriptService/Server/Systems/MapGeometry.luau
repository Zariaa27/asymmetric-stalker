--!strict

export type Palette = { [string]: Color3 }

export type MapGeometry = {
	Build: (self: MapGeometry, definition: any) -> Model,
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
		`Floor`,
		Vector3.new(48, 1, 48),
		CFrame.new(cx, 0, cz),
		floorColor,
		Enum.Material.Slate
	)
	createPart(
		model,
		`Wall_N`,
		Vector3.new(48, 12, 1),
		CFrame.new(cx, 6, cz - 24),
		wallColor,
		Enum.Material.Brick
	)
	createPart(
		model,
		`Wall_S`,
		Vector3.new(48, 12, 1),
		CFrame.new(cx, 6, cz + 24),
		wallColor,
		Enum.Material.Brick
	)
	createPart(
		model,
		`Wall_W`,
		Vector3.new(1, 12, 48),
		CFrame.new(cx - 24, 6, cz),
		wallColor,
		Enum.Material.Brick
	)
	createPart(
		model,
		`Wall_E`,
		Vector3.new(1, 12, 48),
		CFrame.new(cx + 24, 6, cz),
		wallColor,
		Enum.Material.Brick
	)

	local accent = palette.Accent or Color3.fromRGB(130, 40, 40)
	for index = 1, 3 do
		local angle = ((index * 137 + themeSeed) % 360) * math.pi / 180
		local x = cx + math.cos(angle) * (12 + index * 3)
		local z = cz + math.sin(angle) * (12 + index * 3)
		createPart(
			model,
			`Cover_{index}`,
			Vector3.new(6, 5, 3),
			CFrame.new(x, 2.5, z),
			accent,
			Enum.Material.Concrete
		)
	end
end

function MapGeometry.Build(_self: MapGeometry, definition: any): Model
	local model = Instance.new("Model")
	model.Name = definition.Id
	model:SetAttribute("MaxPlayers", definition.MaxPlayers)
	model:SetAttribute("ZoneStages", definition.ZoneStages)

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

	local glow = palette.Accent or Color3.fromRGB(130, 40, 40)
	local skyAnchor = createPart(
		model,
		"AtmosphereAnchor",
		Vector3.new(1, 1, 1),
		CFrame.new(0, 12, 0),
		glow,
		Enum.Material.Neon
	)
	skyAnchor.Transparency = 1
	skyAnchor.CanCollide = false
	skyAnchor.CanTouch = false

	local primary = model:FindFirstChild("Floor") :: BasePart?
	if primary ~= nil then
		model.PrimaryPart = primary
	end
	return model
end

return MapGeometry
