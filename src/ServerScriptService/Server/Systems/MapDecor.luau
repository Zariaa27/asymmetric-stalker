--!strict

-- Theme set-dressing for the launch map roster. Everything is built from parts and
-- built-in particle textures, so the maps stay free, deterministic, and under the
-- 700-part budget without relying on catalog assets that could break.

export type Palette = {
	Floor: Color3,
	Wall: Color3,
	Accent: Color3,
}

type Builder = (Folder, Palette) -> ()

local MapDecor = {}

local builders: { [string]: Builder } = {}

local function part(
	parent: Instance,
	name: string,
	size: Vector3,
	cframe: CFrame,
	color: Color3,
	material: Enum.Material
): Part
	local instance = Instance.new("Part")
	instance.Name = name
	instance.Size = size
	instance.CFrame = cframe
	instance.Color = color
	instance.Material = material
	instance.Anchored = true
	instance.CanCollide = false
	instance.CanQuery = false
	instance.CanTouch = false
	instance.CastShadow = false
	instance.TopSurface = Enum.SurfaceType.Smooth
	instance.BottomSurface = Enum.SurfaceType.Smooth
	instance.Parent = parent
	return instance
end

local function light(
	parent: Instance,
	color: Color3,
	brightness: number,
	range: number,
	shadows: boolean
): PointLight
	local instance = Instance.new("PointLight")
	instance.Color = color
	instance.Brightness = brightness
	instance.Range = range
	instance.Shadows = shadows
	instance.Parent = parent
	return instance
end

local function fire(parent: Instance, cframe: CFrame, scale: number, heroLight: boolean?)
	local host = part(
		parent,
		"Fire",
		Vector3.new(2, 0.4, 2),
		cframe,
		Color3.fromRGB(60, 34, 20),
		Enum.Material.CorrodedMetal
	)
	host.Transparency = 1

	local emitter = Instance.new("ParticleEmitter")
	emitter.Name = "Flames"
	emitter.Texture = "rbxasset://textures/particles/fire_main.dds"
	emitter.Color = ColorSequence.new(Color3.fromRGB(255, 190, 96), Color3.fromRGB(255, 80, 34))
	emitter.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1.5 * scale),
		NumberSequenceKeypoint.new(1, 0),
	})
	emitter.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.15),
		NumberSequenceKeypoint.new(1, 1),
	})
	emitter.Lifetime = NumberRange.new(0.55, 1.05)
	emitter.Speed = NumberRange.new(1.6 * scale, 3.2 * scale)
	emitter.SpreadAngle = Vector2.new(28, 28)
	emitter.Acceleration = Vector3.new(0, 5, 0)
	emitter.Rate = 26
	emitter.LightEmission = 0.85
	emitter.LightInfluence = 0
	emitter.Parent = host

	local glow = part(
		parent,
		"Embers",
		Vector3.new(1, 1, 1),
		cframe * CFrame.new(0, 0.6, 0),
		Color3.fromRGB(255, 150, 70),
		Enum.Material.Neon
	)
	glow.Transparency = 0.55
	glow.Shape = Enum.PartType.Ball

	light(glow, Color3.fromRGB(255, 152, 72), 3.2, 34, heroLight == true)
end

local function lantern(parent: Instance, position: Vector3, color: Color3)
	local post = part(
		parent,
		"LanternPost",
		Vector3.new(0.45, 4.2, 0.45),
		CFrame.new(position + Vector3.new(0, 2.1, 0)),
		Color3.fromRGB(38, 32, 30),
		Enum.Material.Metal
	)
	post.CanCollide = false
	local cage = part(
		parent,
		"Lantern",
		Vector3.new(1.5, 1.7, 1.5),
		CFrame.new(position + Vector3.new(0, 4.6, 0)),
		color,
		Enum.Material.Neon
	)
	cage.Transparency = 0.18
	light(cage, color, 3.4, 36, false)
end

local function glowBulb(parent: Instance, position: Vector3, color: Color3, size: number?)
	local bulbSize = size or 0.55
	part(
		parent,
		"Bulb",
		Vector3.new(bulbSize, bulbSize, bulbSize),
		CFrame.new(position),
		color,
		Enum.Material.Neon
	)
end

local function wire(
	parent: Instance,
	name: string,
	from: Vector3,
	to: Vector3,
	thickness: number,
	color: Color3,
	material: Enum.Material
)
	local delta = to - from
	local length = delta.Magnitude
	if length < 0.01 then
		return
	end
	part(
		parent,
		name,
		Vector3.new(thickness, thickness, length),
		CFrame.lookAt(from + delta * 0.5, to),
		color,
		material
	)
end

local function bulbString(
	parent: Instance,
	name: string,
	from: Vector3,
	to: Vector3,
	count: number,
	color: Color3
)
	wire(parent, `{name}_Wire`, from, to, 0.12, Color3.fromRGB(46, 42, 40), Enum.Material.Metal)
	for index = 1, count do
		local alpha = index / (count + 1)
		glowBulb(parent, from:Lerp(to, alpha), color, 0.5)
	end
end

local function sign(
	parent: Instance,
	text: string,
	cframe: CFrame,
	size: Vector3,
	face: Enum.NormalId,
	background: Color3,
	textColor: Color3
): Part
	local board = part(parent, "Sign", size, cframe, background, Enum.Material.SmoothPlastic)
	local surface = Instance.new("SurfaceGui")
	surface.Name = "SignSurface"
	surface.Face = face
	surface.PixelsPerStud = 48
	surface.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	surface.Parent = board

	local caption = Instance.new("TextLabel")
	caption.Name = "Caption"
	caption.Size = UDim2.fromScale(1, 1)
	caption.BackgroundTransparency = 1
	caption.Text = text
	caption.TextColor3 = textColor
	caption.TextScaled = true
	caption.Font = Enum.Font.GothamBold
	caption.Parent = surface
	return board
end

local function tree(
	parent: Instance,
	name: string,
	position: Vector3,
	height: number,
	trunkColor: Color3,
	leafColor: Color3
)
	part(
		parent,
		`{name}_Trunk`,
		Vector3.new(1.8, height, 1.8),
		CFrame.new(position + Vector3.new(0, height * 0.5, 0)),
		trunkColor,
		Enum.Material.Wood
	)
	for index = 1, 3 do
		local crown = part(
			parent,
			`{name}_Crown{index}`,
			Vector3.new(7 - index, 7 - index, 7 - index),
			CFrame.new(
				position
					+ Vector3.new((index - 2) * 1.4, height - 1 + index * 1.6, (index % 2) * 1.2)
			),
			leafColor,
			Enum.Material.Grass
		)
		crown.Shape = Enum.PartType.Ball
	end
end

local function bench(parent: Instance, name: string, cframe: CFrame, wood: Color3)
	part(parent, `{name}_Seat`, Vector3.new(8, 0.5, 2.4), cframe, wood, Enum.Material.WoodPlanks)
	part(
		parent,
		`{name}_Back`,
		Vector3.new(8, 2.4, 0.4),
		cframe * CFrame.new(0, 1.2, 1.1),
		wood,
		Enum.Material.WoodPlanks
	)
	part(
		parent,
		`{name}_LegL`,
		Vector3.new(0.6, 2, 0.6),
		cframe * CFrame.new(-3.2, -1.1, 0),
		wood,
		Enum.Material.Wood
	)
	part(
		parent,
		`{name}_LegR`,
		Vector3.new(0.6, 2, 0.6),
		cframe * CFrame.new(3.2, -1.1, 0),
		wood,
		Enum.Material.Wood
	)
end

local function decorativeReason(instance: BasePart): string?
	local name = string.lower(instance.Name)
	if instance.Transparency >= 0.98 then
		if string.find(name, "hidepoint", 1, true) or string.find(name, "exitpoint", 1, true) then
			return "MorphTrigger"
		end
		return "Particle"
	end
	for _, token in { "crown", "leaf", "foliage", "vine", "ivy", "moss", "canopy" } do
		if string.find(name, token, 1, true) ~= nil then
			return "Foliage"
		end
	end
	for _, token in { "embers", "bulb", "stringwire", "flames", "spark", "smoke", "haze", "fog" } do
		if string.find(name, token, 1, true) ~= nil then
			return "Particle"
		end
	end
	return nil
end

function MapDecor.MakePhysical(folder: Instance)
	for _, descendant in folder:GetDescendants() do
		if descendant:IsA("BasePart") then
			local reason = decorativeReason(descendant)
			if reason == nil or descendant:GetAttribute("Physical") == true then
				descendant.CanCollide = true
				descendant.CanQuery = true
				descendant.CanTouch = true
				descendant.CastShadow = true
				descendant.CollisionGroup = "Default"
				descendant:SetAttribute("CollisionRole", "SolidProp")
			else
				descendant.CanCollide = false
				descendant.CanQuery = false
				descendant.CanTouch = false
				descendant.CastShadow = false
				descendant.CollisionGroup = "Default"
				descendant:SetAttribute("CollisionRole", "Decorative")
				descendant:SetAttribute("CollisionExemptReason", reason)
			end
		end
	end
end

type HideTheme = {
	Kind: string,
	Body: Color3,
	Door: Color3,
	Accent: Color3,
}

local hideThemes: { [string]: HideTheme }? = nil

local function getHideThemes(): { [string]: HideTheme }
	local cached = hideThemes
	if cached ~= nil then
		return cached
	end

	local themes: { [string]: HideTheme } = {
		BlackwoodManor = {
			Kind = "Wardrobe",
			Body = Color3.fromRGB(74, 50, 38),
			Door = Color3.fromRGB(96, 66, 48),
			Accent = Color3.fromRGB(214, 146, 92),
		},
		AbandonedAsylum = {
			Kind = "Locker",
			Body = Color3.fromRGB(108, 126, 120),
			Door = Color3.fromRGB(136, 152, 144),
			Accent = Color3.fromRGB(158, 214, 190),
		},
		FloodedCatacombs = {
			Kind = "Reliquary",
			Body = Color3.fromRGB(54, 70, 72),
			Door = Color3.fromRGB(72, 92, 94),
			Accent = Color3.fromRGB(96, 208, 210),
		},
		FogwoodCamp = {
			Kind = "Supply Crate",
			Body = Color3.fromRGB(84, 60, 38),
			Door = Color3.fromRGB(108, 78, 46),
			Accent = Color3.fromRGB(255, 190, 108),
		},
		SilentObservatory = {
			Kind = "Equipment Case",
			Body = Color3.fromRGB(68, 74, 104),
			Door = Color3.fromRGB(92, 96, 128),
			Accent = Color3.fromRGB(164, 146, 255),
		},
		DrownedCarnival = {
			Kind = "Prop Trunk",
			Body = Color3.fromRGB(96, 46, 70),
			Door = Color3.fromRGB(128, 58, 92),
			Accent = Color3.fromRGB(255, 112, 168),
		},
		AshenChapel = {
			Kind = "Confessional",
			Body = Color3.fromRGB(72, 52, 34),
			Door = Color3.fromRGB(96, 70, 44),
			Accent = Color3.fromRGB(255, 196, 112),
		},
		UndergroundStation = {
			Kind = "Ticket Booth",
			Body = Color3.fromRGB(76, 70, 38),
			Door = Color3.fromRGB(104, 94, 48),
			Accent = Color3.fromRGB(255, 214, 112),
		},
		RedForest = {
			Kind = "Hunter Blind",
			Body = Color3.fromRGB(72, 40, 36),
			Door = Color3.fromRGB(96, 54, 46),
			Accent = Color3.fromRGB(255, 112, 112),
		},
		DeadMotel = {
			Kind = "Motel Closet",
			Body = Color3.fromRGB(94, 70, 64),
			Door = Color3.fromRGB(120, 88, 82),
			Accent = Color3.fromRGB(255, 128, 170),
		},
		SnowboundLaboratory = {
			Kind = "Freezer",
			Body = Color3.fromRGB(188, 212, 220),
			Door = Color3.fromRGB(216, 238, 244),
			Accent = Color3.fromRGB(94, 206, 232),
		},
		HollowMines = {
			Kind = "Ore Bin",
			Body = Color3.fromRGB(78, 54, 34),
			Door = Color3.fromRGB(102, 72, 42),
			Accent = Color3.fromRGB(255, 176, 96),
		},
	}
	hideThemes = themes
	return themes
end

local function hideSpot(
	parent: Instance,
	cframe: CFrame,
	index: number,
	themeId: string,
	palette: Palette,
	config: any
): Model
	local theme = getHideThemes()[themeId]
	local body = if theme ~= nil then theme.Body else palette.Wall
	local doorColor = if theme ~= nil then theme.Door else body:Lerp(Color3.new(1, 1, 1), 0.12)
	local accent = if theme ~= nil then theme.Accent else palette.Accent
	local kind = if theme ~= nil then theme.Kind else "Hiding spot"

	local model = Instance.new("Model")
	model.Name = `HideSpot_{index}`
	model:SetAttribute("HideSpot", true)
	model:SetAttribute("SpotId", `{themeId}_{index}`)
	model:SetAttribute("Kind", kind)
	model.Parent = parent

	local width = config.Width
	local height = config.Height
	local depth = config.Depth
	local thickness = config.WallThickness
	local material = if themeId == "SnowboundLaboratory"
		then Enum.Material.Metal
		else Enum.Material.WoodPlanks

	local function physical(instance: BasePart): BasePart
		instance:SetAttribute("Physical", true)
		instance.CanCollide = true
		instance.CanQuery = true
		instance.CanTouch = true
		return instance
	end

	physical(
		part(
			model,
			"Back",
			Vector3.new(width, height, thickness),
			cframe * CFrame.new(0, height * 0.5, depth * 0.5 - thickness * 0.5),
			body,
			material
		)
	)
	physical(
		part(
			model,
			"SideL",
			Vector3.new(thickness, height, depth),
			cframe * CFrame.new(-width * 0.5 + thickness * 0.5, height * 0.5, 0),
			body,
			material
		)
	)
	physical(
		part(
			model,
			"SideR",
			Vector3.new(thickness, height, depth),
			cframe * CFrame.new(width * 0.5 - thickness * 0.5, height * 0.5, 0),
			body,
			material
		)
	)
	physical(
		part(
			model,
			"Top",
			Vector3.new(width, thickness, depth),
			cframe * CFrame.new(0, height - thickness * 0.5, 0),
			body,
			material
		)
	)
	physical(
		part(
			model,
			"Floor",
			Vector3.new(width, thickness, depth),
			cframe * CFrame.new(0, thickness * 0.5, 0),
			body,
			Enum.Material.Slate
		)
	)

	local doorWidth = width - 0.4
	local doorHeight = height - thickness - 0.5
	local hinge = cframe * CFrame.new(-width * 0.5 + 0.2, thickness, -depth * 0.5)
	local closed = hinge * CFrame.new(doorWidth * 0.5, doorHeight * 0.5, 0)
	local open = hinge
		* CFrame.Angles(0, math.rad(config.DoorOpenDegrees), 0)
		* CFrame.new(doorWidth * 0.5, doorHeight * 0.5, 0)
	local door =
		part(model, "Door", Vector3.new(doorWidth, doorHeight, 0.22), closed, doorColor, material)
	door:SetAttribute("ClosedCFrame", closed)
	door:SetAttribute("OpenCFrame", open)
	door:SetAttribute("Physical", true)

	local surface = Instance.new("SurfaceGui")
	surface.Name = "DoorSurface"
	surface.Face = Enum.NormalId.Front
	surface.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	surface.PixelsPerStud = 40
	surface.Parent = door
	local caption = Instance.new("TextLabel")
	caption.Name = "Label"
	caption.Size = UDim2.fromScale(0.84, 0.24)
	caption.Position = UDim2.fromScale(0.08, 0.14)
	caption.BackgroundTransparency = 1
	caption.Text = string.upper(kind)
	caption.TextColor3 = accent
	caption.TextScaled = true
	caption.Font = Enum.Font.GothamBold
	caption.Parent = surface

	part(
		model,
		"Trim",
		Vector3.new(width + 0.2, 0.28, depth + 0.2),
		cframe * CFrame.new(0, height, 0),
		accent,
		Enum.Material.Neon
	)

	local hidePoint = part(
		model,
		"HidePoint",
		Vector3.new(2, 2, 2),
		cframe * CFrame.new(config.HideOffset),
		accent,
		Enum.Material.SmoothPlastic
	)
	hidePoint.Transparency = 1

	local exitPoint = part(
		model,
		"ExitPoint",
		Vector3.new(2, 2, 2),
		cframe * CFrame.new(config.ExitOffset),
		accent,
		Enum.Material.SmoothPlastic
	)
	exitPoint.Transparency = 1

	return model
end

local function wallPanelFrame(
	parent: Instance,
	name: string,
	center: CFrame,
	width: number,
	height: number,
	thickness: number,
	color: Color3,
	material: Enum.Material
)
	local rail = 0.32
	for _, direction in { -1, 1 } do
		part(
			parent,
			`{name}_Stile`,
			Vector3.new(rail, height, thickness),
			center * CFrame.new(direction * (width * 0.5 - rail * 0.5), 0, 0),
			color,
			material
		)
		part(
			parent,
			`{name}_Rail`,
			Vector3.new(width, rail, thickness),
			center * CFrame.new(0, direction * (height * 0.5 - rail * 0.5), 0),
			color,
			material
		)
	end
end

local function roomTrim(folder: Folder, palette: Palette, material: Enum.Material)
	local trim = palette.Accent:Lerp(palette.Wall, 0.38)
	local base = palette.Floor:Lerp(Color3.fromRGB(18, 18, 20), 0.35)
	for _, side in { -1, 1 } do
		local z = side * 47.38
		part(
			folder,
			`Baseboard_N{side}`,
			Vector3.new(92, 0.65, 0.3),
			CFrame.new(0, 0.85, z),
			base,
			material
		)
		part(
			folder,
			`ChairRail_N{side}`,
			Vector3.new(92, 0.32, 0.3),
			CFrame.new(0, 3.8, z),
			trim,
			material
		)
		part(
			folder,
			`Cornice_N{side}`,
			Vector3.new(92, 0.45, 0.45),
			CFrame.new(0, 16.7, z),
			base,
			material
		)
		local x = side * 47.38
		part(
			folder,
			`Baseboard_E{side}`,
			Vector3.new(0.3, 0.65, 92),
			CFrame.new(x, 0.85, 0),
			base,
			material
		)
		part(
			folder,
			`ChairRail_E{side}`,
			Vector3.new(0.3, 0.32, 92),
			CFrame.new(x, 3.8, 0),
			trim,
			material
		)
		part(
			folder,
			`Cornice_E{side}`,
			Vector3.new(0.45, 0.45, 92),
			CFrame.new(x, 16.7, 0),
			base,
			material
		)
	end
	for _, x in { -26, 0, 26 } do
		for _, side in { -1, 1 } do
			wallPanelFrame(
				folder,
				`WallPanel_{x}_{side}`,
				CFrame.new(x, 7.8, side * 47.38),
				14,
				7.2,
				0.3,
				trim,
				material
			)
		end
	end
end

builders.BlackwoodManor = function(folder: Folder, palette: Palette)
	local wood = Color3.fromRGB(86, 58, 44)
	local stone = palette.Wall
	roomTrim(folder, palette, Enum.Material.WoodPlanks)
	part(
		folder,
		"ManorHearth",
		Vector3.new(24, 1.2, 7),
		CFrame.new(0, 0.6, -43),
		stone,
		Enum.Material.Cobblestone
	)
	part(
		folder,
		"ManorFireplace",
		Vector3.new(22, 10, 2.4),
		CFrame.new(0, 5.4, -46),
		stone,
		Enum.Material.Cobblestone
	)
	part(
		folder,
		"ManorFirebox",
		Vector3.new(15, 6.5, 1.2),
		CFrame.new(0, 3.6, -44.6),
		Color3.fromRGB(18, 14, 14),
		Enum.Material.Slate
	)
	part(
		folder,
		"ManorMantel",
		Vector3.new(25, 0.8, 4),
		CFrame.new(0, 8.2, -43.6),
		wood,
		Enum.Material.WoodPlanks
	)
	fire(folder, CFrame.new(0, 1.2, -43.2), 1.2, true)

	for side = -1, 1, 2 do
		local shelf = part(
			folder,
			"ManorBookshelf",
			Vector3.new(1.6, 11, 14),
			CFrame.new(side * 45, 5.5, 6),
			wood,
			Enum.Material.WoodPlanks
		)
		shelf.CanCollide = false
		for row = 1, 4 do
			part(
				folder,
				`ManorShelf_{row}`,
				Vector3.new(2.2, 0.35, 12),
				CFrame.new(side * 44.8, 1.6 + row * 2.2, 6),
				Color3.fromRGB(52, 34, 26),
				Enum.Material.Wood
			)
			for book = 1, 5 do
				part(
					folder,
					`ManorBook_{row}_{book}`,
					Vector3.new(1.1, 1.3, 1.5),
					CFrame.new(side * 44.1, 2.4 + row * 2.2, 1.5 + book * 2),
					Color3.fromHSV((book + row) % 12 / 12, 0.45, 0.55),
					Enum.Material.Fabric
				)
			end
		end
	end

	sign(
		folder,
		"BLACKWOOD MANOR",
		CFrame.new(0, 11.2, -45.2),
		Vector3.new(18, 2.2, 0.4),
		Enum.NormalId.Back,
		Color3.fromRGB(30, 22, 22),
		Color3.fromRGB(238, 206, 156)
	)
	for side = -1, 1, 2 do
		local portrait = sign(
			folder,
			"MANOR FAMILY",
			CFrame.new(side * 47.36, 9.5, -12)
				* CFrame.Angles(0, math.rad(if side < 0 then 90 else -90), 0),
			Vector3.new(0.35, 5.2, 8),
			Enum.NormalId.Back,
			Color3.fromRGB(34, 24, 22),
			Color3.fromRGB(220, 192, 150)
		)
		portrait.Name = `ManorPortraitFrame{side}`
	end

	part(
		folder,
		"ManorDiningTable",
		Vector3.new(12, 0.8, 5.5),
		CFrame.new(30, 1.2, -4),
		wood,
		Enum.Material.WoodPlanks
	)
	for _, x in { 26, 34 } do
		for _, z in { -5.8, -2.2 } do
			part(
				folder,
				"ManorDiningLeg",
				Vector3.new(0.65, 1.2, 0.65),
				CFrame.new(x, 0.95, z),
				wood,
				Enum.Material.Wood
			)
		end
	end
	part(
		folder,
		"ManorLedger",
		Vector3.new(2.4, 0.25, 1.5),
		CFrame.new(29, 1.75, -4),
		Color3.fromRGB(72, 44, 32),
		Enum.Material.Fabric
	)
	local diningCandle = part(
		folder,
		"ManorDiningCandle",
		Vector3.new(0.45, 1.2, 0.45),
		CFrame.new(32, 2.2, -4),
		Color3.fromRGB(255, 202, 132),
		Enum.Material.Neon
	)
	light(diningCandle, Color3.fromRGB(255, 176, 100), 0.9, 14, false)
end

builders.AbandonedAsylum = function(folder: Folder, palette: Palette)
	local metal = Color3.fromRGB(128, 138, 134)
	local cloth = Color3.fromRGB(198, 204, 196)
	roomTrim(folder, palette, Enum.Material.Metal)
	for index = 1, 3 do
		local x = (index - 2) * 18
		local z = if index == 2 then 30 else -26
		part(
			folder,
			`AsylumGurneyFrame{index}`,
			Vector3.new(7, 0.5, 3.2),
			CFrame.new(x, 2.1, z),
			metal,
			Enum.Material.Metal
		)
		part(
			folder,
			`AsylumGurneyMattress{index}`,
			Vector3.new(6.4, 0.6, 2.8),
			CFrame.new(x, 2.5, z),
			cloth,
			Enum.Material.Fabric
		)
		for _, dx in { -2.6, 2.6 } do
			for _, dz in { -1.1, 1.1 } do
				part(
					folder,
					`AsylumGurneyLeg{index}`,
					Vector3.new(0.3, 2, 0.3),
					CFrame.new(x + dx, 1, z + dz),
					metal,
					Enum.Material.Metal
				)
			end
		end
	end

	for index = 1, 2 do
		local x = (index - 1.5) * 34
		local fixture = part(
			folder,
			`AsylumFluorescent{index}`,
			Vector3.new(9, 0.4, 1.2),
			CFrame.new(x, 15.5, 0),
			Color3.fromRGB(206, 236, 220),
			Enum.Material.Neon
		)
		fixture.Transparency = 0.12
	end
	light(
		folder:FindFirstChild("AsylumFluorescent1") :: BasePart,
		Color3.fromRGB(196, 236, 214),
		2.2,
		38,
		false
	)

	-- Heavy medication lockers and their steel doors line the side walls; each
	-- stays collidable, while the central aisle remains clear for the chase.
	for side = -1, 1, 2 do
		for index = 1, 2 do
			local z = -4 + index * 16
			part(
				folder,
				`AsylumLocker{side}_{index}`,
				Vector3.new(4.6, 7, 3.2),
				CFrame.new(side * 43.1, 3.9, z),
				Color3.fromRGB(88, 104, 100),
				Enum.Material.Metal
			)
			part(
				folder,
				`AsylumLockerDoor{side}_{index}`,
				Vector3.new(0.24, 6.4, 2.8),
				CFrame.new(side * 40.72, 3.9, z),
				Color3.fromRGB(116, 132, 124),
				Enum.Material.DiamondPlate
			)
			part(
				folder,
				`AsylumLockerHandle{side}_{index}`,
				Vector3.new(0.22, 0.9, 0.22),
				CFrame.new(side * 40.55, 3.8, z + 0.82),
				Color3.fromRGB(188, 198, 180),
				Enum.Material.Metal
			)
		end
	end

	local chair = part(
		folder,
		"Wheelchair",
		Vector3.new(3, 3.2, 3),
		CFrame.new(28, 1.9, 31),
		Color3.fromRGB(88, 96, 92),
		Enum.Material.Metal
	)
	chair.Shape = Enum.PartType.Cylinder
	chair.CFrame = CFrame.new(28, 1.9, 31) * CFrame.Angles(0, 0, math.rad(90))

	for index = 1, 6 do
		part(
			folder,
			`AsylumTile{index}`,
			Vector3.new(9, 0.1, 9),
			CFrame.new(-38 + (index % 3) * 10, 0.55, 34 + math.floor(index / 3) * 10),
			Color3.fromRGB(168, 176, 166),
			Enum.Material.SmoothPlastic
		)
	end

	sign(
		folder,
		"WARD 7",
		CFrame.new(0, 11.5, 45.4),
		Vector3.new(10, 2.4, 0.3),
		Enum.NormalId.Front,
		Color3.fromRGB(28, 34, 30),
		Color3.fromRGB(196, 236, 214)
	)
end

builders.FloodedCatacombs = function(folder: Folder, palette: Palette)
	roomTrim(folder, palette, Enum.Material.Cobblestone)
	local water = part(
		folder,
		"CatacombWater",
		Vector3.new(88, 0.3, 88),
		CFrame.new(0, 0.65, 0),
		Color3.fromRGB(30, 92, 96),
		Enum.Material.Glass
	)
	water.Transparency = 0.62

	for _, x in { -28, 28 } do
		for _, z in { -28, 28 } do
			part(
				folder,
				"CatacombPillar",
				Vector3.new(4, 13, 4),
				CFrame.new(x, 6.5, z),
				palette.Wall,
				Enum.Material.Cobblestone
			)
			local torch = part(
				folder,
				"CatacombTorch",
				Vector3.new(1.2, 2.2, 1.2),
				CFrame.new(x, 7.2, z),
				Color3.fromRGB(255, 170, 70),
				Enum.Material.Neon
			)
			torch.Transparency = 0.25
		end
	end

	-- Stone lintels tie the four supports into unmistakable vaulted bays.
	for _, z in { -28, 28 } do
		part(
			folder,
			`CatacombArchNS{z}`,
			Vector3.new(60, 1.4, 1.6),
			CFrame.new(0, 13.4, z),
			Color3.fromRGB(86, 94, 88),
			Enum.Material.Cobblestone
		)
	end
	for _, x in { -28, 28 } do
		part(
			folder,
			`CatacombArchEW{x}`,
			Vector3.new(1.6, 1.4, 60),
			CFrame.new(x, 13.4, 0),
			Color3.fromRGB(86, 94, 88),
			Enum.Material.Cobblestone
		)
	end

	for index = 1, 4 do
		local x = if index % 2 == 0 then 40 else -40
		local z = if index <= 2 then 12 else -12
		part(
			folder,
			`CatacombRubble{index}`,
			Vector3.new(4 + index % 2, 2.2 + index % 2, 3.2),
			CFrame.new(x, 1.6, z) * CFrame.Angles(0, math.rad(index * 17), math.rad(6)),
			Color3.fromRGB(76, 86, 80),
			Enum.Material.Rock
		)
	end
	for index = 1, 3 do
		part(
			folder,
			`CatacombCoffin{index}`,
			Vector3.new(4, 1.4, 9),
			CFrame.new(-40 + index * 20, 1.3, 42),
			Color3.fromRGB(78, 86, 82),
			Enum.Material.Cobblestone
		)
	end

	local brazier = part(
		folder,
		"CatacombBrazier",
		Vector3.new(4, 1, 4),
		CFrame.new(0, 1.2, -30),
		Color3.fromRGB(52, 44, 36),
		Enum.Material.CorrodedMetal
	)
	light(brazier, Color3.fromRGB(92, 214, 210), 2.8, 40, true)
	fire(folder, CFrame.new(0, 2.1, -30), 1.4)

	for index = 1, 8 do
		local angle = index / 8 * math.pi * 2
		part(
			folder,
			`CatacombBones{index}`,
			Vector3.new(0.6, 0.6, 2.4),
			CFrame.new(math.cos(angle) * 20, 0.9, math.sin(angle) * 20) * CFrame.Angles(0, angle, 0),
			Color3.fromRGB(198, 192, 174),
			Enum.Material.Limestone
		)
	end
end

builders.FogwoodCamp = function(folder: Folder, palette: Palette)
	local wood = Color3.fromRGB(82, 58, 40)
	roomTrim(folder, palette, Enum.Material.WoodPlanks)
	local firePosition = Vector3.new(0, 0.8, -24)
	for index = 1, 7 do
		local angle = index / 7 * math.pi * 2
		part(
			folder,
			`CampStone{index}`,
			Vector3.new(1.8, 0.8, 1.8),
			CFrame.new(firePosition + Vector3.new(math.cos(angle) * 4, 0, math.sin(angle) * 4)),
			Color3.fromRGB(96, 92, 84),
			Enum.Material.Cobblestone
		)
	end
	fire(folder, CFrame.new(firePosition), 1.5, true)

	for index = 1, 3 do
		local angle = index / 3 * math.pi * 2
		part(
			folder,
			`CampLog{index}`,
			Vector3.new(2.4, 2.4, 7),
			CFrame.new(firePosition + Vector3.new(math.cos(angle) * 9, 1.1, math.sin(angle) * 9))
				* CFrame.Angles(0, -angle, math.rad(90)),
			wood,
			Enum.Material.Wood
		)
	end

	for side = -1, 1, 2 do
		local leftX = if side < 0 then -32 else 32
		for offset = 0, 1 do
			part(
				folder,
				`CampTent{side}_{offset}`,
				Vector3.new(0.4, 9, 12),
				CFrame.new(leftX + offset * 5.5, 4.6, 26) * CFrame.Angles(0, 0, math.rad(side * 32)),
				if offset == 0 then Color3.fromRGB(88, 76, 52) else Color3.fromRGB(62, 54, 38),
				Enum.Material.Fabric
			)
		end
		local rightX = leftX + 5.5
		for _, x in { leftX, rightX } do
			for _, z in { 20, 32 } do
				part(
					folder,
					`CampTentPost{side}_{x}_{z}`,
					Vector3.new(0.7, 8, 0.7),
					CFrame.new(x, 4.5, z),
					wood,
					Enum.Material.Wood
				)
			end
		end
		part(
			folder,
			`CampTentRidge{side}`,
			Vector3.new(0.65, 0.65, 12),
			CFrame.new((leftX + rightX) * 0.5, 8.5, 26),
			wood,
			Enum.Material.WoodPlanks
		)
	end

	for index = 1, 3 do
		local x = if index == 2 then 0 else (if index == 1 then -22 else 22)
		local z = if index == 2 then 12 else 18
		part(
			folder,
			`CampSupplyCrate{index}`,
			Vector3.new(4.2, 2.8, 3.2),
			CFrame.new(x, 1.9, z),
			wood,
			Enum.Material.WoodPlanks
		)
		part(
			folder,
			`CampSupplyLid{index}`,
			Vector3.new(4.4, 0.3, 3.4),
			CFrame.new(x, 3.45, z),
			Color3.fromRGB(102, 74, 46),
			Enum.Material.Wood
		)
	end

	tree(folder, "CampTreeA", Vector3.new(-38, 0, -38), 18, wood, Color3.fromRGB(48, 74, 40))
	tree(folder, "CampTreeB", Vector3.new(38, 0, -36), 16, wood, Color3.fromRGB(54, 82, 44))
	tree(folder, "CampTreeC", Vector3.new(-40, 0, 8), 20, wood, Color3.fromRGB(44, 68, 38))
	bulbString(
		folder,
		"CampString",
		Vector3.new(-36, 10, -34),
		Vector3.new(36, 10, -32),
		9,
		Color3.fromRGB(255, 198, 112)
	)
	sign(
		folder,
		"FOGWOOD CAMP",
		CFrame.new(0, 12, 45.4),
		Vector3.new(15, 2.4, 0.3),
		Enum.NormalId.Front,
		Color3.fromRGB(34, 30, 24),
		Color3.fromRGB(255, 210, 140)
	)
end

builders.SilentObservatory = function(folder: Folder, palette: Palette)
	local metal = Color3.fromRGB(104, 112, 136)
	local scope = part(
		folder,
		"Telescope",
		Vector3.new(2.4, 2.4, 16),
		CFrame.new(0, 7.5, -26) * CFrame.Angles(math.rad(-28), 0, 0),
		metal,
		Enum.Material.Metal
	)
	scope.Shape = Enum.PartType.Cylinder
	for index = 1, 3 do
		local angle = index / 3 * math.pi * 2
		wire(
			folder,
			`TelescopeLeg{index}`,
			Vector3.new(0, 0, -26),
			Vector3.new(math.cos(angle) * 5, 7, -26 + math.sin(angle) * 5),
			0.6,
			metal,
			Enum.Material.Metal
		)
	end
	local lens = part(
		folder,
		"TelescopeLens",
		Vector3.new(2.8, 2.8, 0.6),
		CFrame.new(0, 10.2, -31) * CFrame.Angles(math.rad(-28), 0, 0),
		Color3.fromRGB(140, 200, 255),
		Enum.Material.Neon
	)
	lens.Transparency = 0.2

	local projector = part(
		folder,
		"StarProjector",
		Vector3.new(3.4, 3.4, 3.4),
		CFrame.new(0, 4.2, 28),
		Color3.fromRGB(150, 110, 255),
		Enum.Material.Neon
	)
	projector.Shape = Enum.PartType.Ball
	light(projector, Color3.fromRGB(142, 116, 255), 3, 42, true)
	part(
		folder,
		"ProjectorBase",
		Vector3.new(6, 1.2, 6),
		CFrame.new(0, 1.2, 28),
		metal,
		Enum.Material.Metal
	)

	-- Paired survey consoles make the room read as a working observatory while
	-- keeping the main telescope lane open from the spawn side to the projector.
	for side = -1, 1, 2 do
		part(
			folder,
			`SurveyConsole{side}`,
			Vector3.new(8, 2.4, 3.2),
			CFrame.new(side * 34, 2.3, 10),
			Color3.fromRGB(54, 60, 76),
			Enum.Material.Metal
		)
		part(
			folder,
			`SurveyConsoleTop{side}`,
			Vector3.new(8.4, 0.35, 3.5),
			CFrame.new(side * 34, 3.65, 10),
			Color3.fromRGB(118, 102, 74),
			Enum.Material.Metal
		)
		local display = part(
			folder,
			`SurveyConsoleDisplay{side}`,
			Vector3.new(5.2, 2.2, 0.25),
			CFrame.new(side * 34, 4.7, 8.55) * CFrame.Angles(math.rad(-8), 0, 0),
			Color3.fromRGB(72, 112, 148),
			Enum.Material.Neon
		)
		display.Transparency = 0.22
		for button = 1, 3 do
			glowBulb(
				folder,
				Vector3.new(side * 34 - 2 + button * 1.5, 3.9, 11.35),
				if button == 2 then palette.Accent else Color3.fromRGB(112, 194, 224),
				0.38
			)
		end
	end

	for index = 1, 4 do
		local z = -30 + index * 16
		local panel = part(
			folder,
			`Constellation{index}`,
			Vector3.new(12, 8, 0.4),
			CFrame.new(45.4, 8, z),
			Color3.fromRGB(20, 24, 46),
			Enum.Material.SmoothPlastic
		)
		for star = 1, 4 do
			glowBulb(
				folder,
				Vector3.new(44.9, 6 + (star % 3) * 2, z - 4 + star * 2),
				Color3.fromRGB(170, 210, 255),
				0.45
			)
		end
		panel.CanCollide = false
	end

	sign(
		folder,
		"SILENT OBSERVATORY",
		CFrame.new(0, 12, 45.4),
		Vector3.new(17, 2.4, 0.3),
		Enum.NormalId.Front,
		Color3.fromRGB(22, 24, 42),
		Color3.fromRGB(186, 166, 255)
	)
end

builders.DrownedCarnival = function(folder: Folder, _palette: Palette)
	local pink = Color3.fromRGB(232, 96, 126)
	local cream = Color3.fromRGB(244, 226, 200)
	part(
		folder,
		"CarnivalBooth",
		Vector3.new(12, 8, 7),
		CFrame.new(-30, 4.4, -30),
		Color3.fromRGB(86, 52, 58),
		Enum.Material.WoodPlanks
	)
	for stripe = 1, 4 do
		part(
			folder,
			`CarnivalBoothStripe{stripe}`,
			Vector3.new(12.2, 0.7, 7.4),
			CFrame.new(-30, 1.2 + stripe * 1.8, -30),
			if stripe % 2 == 0 then pink else cream,
			Enum.Material.SmoothPlastic
		)
	end
	sign(
		folder,
		"TICKETS",
		CFrame.new(-30, 7, -26.2),
		Vector3.new(8, 2.2, 0.3),
		Enum.NormalId.Back,
		Color3.fromRGB(38, 24, 28),
		pink
	)
	light(folder:FindFirstChild("Sign") :: BasePart, pink, 2.4, 32, false)

	for index = 1, 2 do
		local x = 30
		local z = -26 + index * 30
		local roof = part(
			folder,
			`CarnivalTent{index}`,
			Vector3.new(18, 8, 18),
			CFrame.new(x, 8, z) * CFrame.Angles(0, 0, math.rad(45)),
			if index == 1 then pink else Color3.fromRGB(94, 122, 148),
			Enum.Material.Fabric
		)
		roof.Transparency = 0.08
		part(
			folder,
			`CarnivalTentBase{index}`,
			Vector3.new(18, 0.4, 18),
			CFrame.new(x, 0.7, z),
			Color3.fromRGB(70, 54, 50),
			Enum.Material.WoodPlanks
		)
	end

	-- A stranded Ferris wheel anchors the flooded midway at the perimeter;
	-- its raised frame leaves the middle cross-map chase route unobstructed.
	local wheelCenter = Vector3.new(-34, 10, 22)
	local wheelRadius = 8
	local wheelColor = Color3.fromRGB(112, 82, 82)
	for segment = 1, 12 do
		local angleA = (segment - 1) / 12 * math.pi * 2
		local angleB = segment / 12 * math.pi * 2
		local pointA = wheelCenter
			+ Vector3.new(math.cos(angleA) * wheelRadius, math.sin(angleA) * wheelRadius, 0)
		local pointB = wheelCenter
			+ Vector3.new(math.cos(angleB) * wheelRadius, math.sin(angleB) * wheelRadius, 0)
		wire(folder, `FerrisRim{segment}`, pointA, pointB, 0.55, wheelColor, Enum.Material.Metal)
	end
	for spoke = 1, 6 do
		local angle = spoke / 6 * math.pi * 2
		local rimPoint = wheelCenter
			+ Vector3.new(math.cos(angle) * wheelRadius, math.sin(angle) * wheelRadius, 0)
		wire(
			folder,
			`FerrisSpoke{spoke}`,
			wheelCenter,
			rimPoint,
			0.42,
			Color3.fromRGB(146, 106, 98),
			Enum.Material.Metal
		)
	end
	for side = -1, 1, 2 do
		wire(
			folder,
			`FerrisSupport{side}`,
			Vector3.new(-34 + side * 9, 0.8, 22),
			wheelCenter + Vector3.new(side * 2.4, -1.5, 0),
			0.9,
			Color3.fromRGB(68, 54, 54),
			Enum.Material.Wood
		)
	end
	local wheelHub = part(
		folder,
		"FerrisHub",
		Vector3.new(3, 3, 1.4),
		CFrame.new(wheelCenter),
		Color3.fromRGB(186, 128, 112),
		Enum.Material.Metal
	)
	wheelHub.Shape = Enum.PartType.Cylinder
	wheelHub.CFrame *= CFrame.Angles(0, math.rad(90), 0)
	for gondola = 1, 4 do
		local angle = gondola / 4 * math.pi * 2
		local x = wheelCenter.X + math.cos(angle) * wheelRadius
		local y = wheelCenter.Y + math.sin(angle) * wheelRadius - 1.8
		part(
			folder,
			`FerrisGondola{gondola}`,
			Vector3.new(2.6, 1.8, 2.4),
			CFrame.new(x, y, 22),
			if gondola % 2 == 0 then pink else Color3.fromRGB(82, 104, 116),
			Enum.Material.Metal
		)
	end

	bulbString(
		folder,
		"CarnivalString",
		Vector3.new(-40, 11, -18),
		Vector3.new(40, 11, -10),
		12,
		Color3.fromRGB(255, 198, 128)
	)

	for index = 1, 6 do
		local angle = index / 6 * math.pi * 2
		local balloon = part(
			folder,
			`Balloon{index}`,
			Vector3.new(2, 2.4, 2),
			CFrame.new(-30 + math.cos(angle) * 3, 10 + (index % 2) * 1.5, -30 + math.sin(angle) * 3),
			Color3.fromHSV(index / 7, 0.6, 0.9),
			Enum.Material.SmoothPlastic
		)
		balloon.Shape = Enum.PartType.Ball
		wire(
			folder,
			`BalloonString{index}`,
			balloon.Position,
			balloon.Position - Vector3.new(0, 4, 0),
			0.05,
			cream,
			Enum.Material.SmoothPlastic
		)
	end
end

builders.AshenChapel = function(folder: Folder, palette: Palette)
	local wood = Color3.fromRGB(72, 54, 42)
	for index = 1, 4 do
		local z = -18 + index * 10
		for side = -1, 1, 2 do
			bench(
				folder,
				`ChapelPew{index}`,
				CFrame.new(side * 17, 2.1, z)
					* CFrame.Angles(0, if side < 0 then math.rad(90) else math.rad(-90), 0),
				wood
			)
		end
	end

	part(
		folder,
		"ChapelAltar",
		Vector3.new(12, 3, 4),
		CFrame.new(0, 1.9, -40),
		Color3.fromRGB(106, 100, 92),
		Enum.Material.Limestone
	)
	part(
		folder,
		"ChapelCloth",
		Vector3.new(10, 0.2, 3),
		CFrame.new(0, 3.5, -40),
		Color3.fromRGB(122, 44, 52),
		Enum.Material.Fabric
	)
	for index = 1, 6 do
		local x = -5 + index * 1.4
		local candle = part(
			folder,
			`ChapelCandle{index}`,
			Vector3.new(0.45, 1.8, 0.45),
			CFrame.new(x, 4.5, -40),
			Color3.fromRGB(236, 226, 196),
			Enum.Material.SmoothPlastic
		)
		candle.CanCollide = false
		fire(folder, CFrame.new(x, 5.5, -40), 0.22)
	end
	light(
		folder:FindFirstChild("ChapelAltar") :: BasePart,
		Color3.fromRGB(255, 184, 92),
		3,
		36,
		true
	)

	for side = -1, 1, 2 do
		for window = 1, 3 do
			local z = -18 + window * 14
			local glass = part(
				folder,
				`ChapelWindow_{side}_{window}`,
				Vector3.new(0.3, 9, 6),
				CFrame.new(side * 47.4, 9, z),
				Color3.fromHSV((window + side) % 6 / 6, 0.55, 0.85),
				Enum.Material.Glass
			)
			glass.Transparency = 0.35
			part(
				folder,
				`ChapelWindowMullionV_{side}_{window}`,
				Vector3.new(0.42, 8.6, 0.28),
				CFrame.new(side * 47.08, 9, z),
				Color3.fromRGB(66, 54, 46),
				Enum.Material.Wood
			)
			part(
				folder,
				`ChapelWindowMullionH_{side}_{window}`,
				Vector3.new(0.42, 0.28, 5.7),
				CFrame.new(side * 47.08, 9, z),
				Color3.fromRGB(66, 54, 46),
				Enum.Material.Wood
			)
		end
		for buttress = 1, 3 do
			local z = -26 + buttress * 20
			part(
				folder,
				`ChapelButtress_{side}_{buttress}`,
				Vector3.new(1.4, 13, 2.2),
				CFrame.new(side * 45.6, 7.3, z),
				palette.Wall:Lerp(Color3.fromRGB(38, 34, 32), 0.35),
				Enum.Material.Cobblestone
			)
		end
	end

	part(
		folder,
		"ChapelReredos",
		Vector3.new(18, 8, 0.65),
		CFrame.new(0, 9.2, -46.2),
		Color3.fromRGB(62, 48, 42),
		Enum.Material.WoodPlanks
	)
	for side = -1, 1, 2 do
		part(
			folder,
			`ChapelReredosPilaster{side}`,
			Vector3.new(0.7, 9.2, 0.9),
			CFrame.new(side * 8.1, 9.5, -45.7),
			Color3.fromRGB(148, 112, 76),
			Enum.Material.Wood
		)
	end

	part(
		folder,
		"ChapelConfessional",
		Vector3.new(7, 7.4, 5),
		CFrame.new(-36, 3.9, 7),
		Color3.fromRGB(62, 46, 38),
		Enum.Material.WoodPlanks
	)
	part(
		folder,
		"ChapelConfessionalLattice",
		Vector3.new(0.25, 2.1, 2.4),
		CFrame.new(-32.35, 5.3, 7),
		Color3.fromRGB(148, 112, 76),
		Enum.Material.Wood
	)
	part(
		folder,
		"ChapelCrossVertical",
		Vector3.new(0.8, 7, 0.8),
		CFrame.new(0, 12, -44),
		Color3.fromRGB(212, 180, 108),
		Enum.Material.Neon
	)
	part(
		folder,
		"ChapelCrossHorizontal",
		Vector3.new(5, 0.8, 0.8),
		CFrame.new(0, 13.2, -44),
		Color3.fromRGB(212, 180, 108),
		Enum.Material.Neon
	)
end

builders.UndergroundStation = function(folder: Folder, palette: Palette)
	local yellow = Color3.fromRGB(238, 194, 66)
	local metal = Color3.fromRGB(92, 100, 98)
	for side = -1, 1, 2 do
		part(
			folder,
			"StationSafetyLine",
			Vector3.new(88, 0.1, 1.1),
			CFrame.new(0, 0.56, side * 34),
			yellow,
			Enum.Material.Neon
		)
		for index = 1, 3 do
			part(
				folder,
				"StationPillar",
				Vector3.new(2.4, 15, 2.4),
				CFrame.new((index - 2) * 26, 7.5, side * 30),
				palette.Wall,
				Enum.Material.Concrete
			)
		end
	end

	for index = 1, 2 do
		local x = (index - 1.5) * 34
		bench(
			folder,
			`StationBench{index}`,
			CFrame.new(x, 2.1, 24) * CFrame.Angles(0, math.rad(180), 0),
			Color3.fromRGB(90, 64, 44)
		)
	end

	local fixture = part(
		folder,
		"StationLight",
		Vector3.new(0.4, 16, 0.4),
		CFrame.new(0, 8, 0),
		Color3.fromRGB(206, 236, 220),
		Enum.Material.Neon
	)
	fixture.Transparency = 0.4
	light(fixture, Color3.fromRGB(206, 236, 220), 2.4, 40, false)

	for index = 1, 3 do
		part(
			folder,
			`StationTurnstile{index}`,
			Vector3.new(1, 3.6, 1),
			CFrame.new(-18 + index * 18, 2.4, 40),
			metal,
			Enum.Material.Metal
		)
		part(
			folder,
			`StationTurnstileArm{index}`,
			Vector3.new(5, 0.3, 0.3),
			CFrame.new(-18 + index * 18, 3.1, 40),
			yellow,
			Enum.Material.Metal
		)
	end

	-- Two exposed station girts and service cabinets frame the platform edges;
	-- the north/south center aisle remains clear between the opposing platforms.
	for _, z in { -30, 30 } do
		part(
			folder,
			`StationOverheadGirt{z}`,
			Vector3.new(88, 0.8, 1.3),
			CFrame.new(0, 15.4, z),
			Color3.fromRGB(66, 72, 70),
			Enum.Material.Metal
		)
	end
	for side = -1, 1, 2 do
		part(
			folder,
			`StationTicketCabinet{side}`,
			Vector3.new(4.4, 6, 3.2),
			CFrame.new(side * 40, 3.7, 10),
			Color3.fromRGB(74, 84, 80),
			Enum.Material.Metal
		)
		part(
			folder,
			`StationTicketScreen{side}`,
			Vector3.new(3.1, 2.3, 0.18),
			CFrame.new(side * 40, 4.7, 8.34),
			Color3.fromRGB(98, 188, 156),
			Enum.Material.Neon
		)
		for indicator = 1, 2 do
			glowBulb(
				folder,
				Vector3.new(side * 40 - 0.55 + indicator * 1.1, 2.4, 8.28),
				if indicator == 1 then yellow else Color3.fromRGB(112, 208, 164),
				0.32
			)
		end
	end
	local routeBoard = sign(
		folder,
		"LAST SERVICE: 01:13",
		CFrame.new(47.2, 10, -12) * CFrame.Angles(0, math.rad(-90), 0),
		Vector3.new(14, 3.2, 0.3),
		Enum.NormalId.Front,
		Color3.fromRGB(28, 38, 36),
		Color3.fromRGB(176, 220, 184)
	)
	routeBoard.Name = "StationRouteBoard"
	light(routeBoard, Color3.fromRGB(142, 204, 168), 0.8, 16, false)

	sign(
		folder,
		"PLATFORM 13",
		CFrame.new(0, 12, 44.4),
		Vector3.new(16, 3, 0.3),
		Enum.NormalId.Front,
		Color3.fromRGB(24, 28, 28),
		yellow
	)
end

builders.RedForest = function(folder: Folder, palette: Palette)
	local trunk = Color3.fromRGB(66, 34, 34)
	local leaf = Color3.fromRGB(126, 40, 44)
	tree(folder, "RedTreeA", Vector3.new(-38, 0, -36), 19, trunk, leaf)
	tree(folder, "RedTreeB", Vector3.new(36, 0, -38), 17, trunk, leaf)
	tree(folder, "RedTreeC", Vector3.new(-40, 0, 18), 21, trunk, leaf)
	tree(folder, "RedTreeD", Vector3.new(40, 0, 16), 18, trunk, leaf)
	tree(folder, "RedTreeE", Vector3.new(-24, 0, 42), 15, trunk, leaf)
	tree(folder, "RedTreeF", Vector3.new(26, 0, 42), 16, trunk, leaf)

	local shrine = part(
		folder,
		"RedShrine",
		Vector3.new(10, 2.4, 6),
		CFrame.new(0, 1.6, -31),
		Color3.fromRGB(70, 58, 54),
		Enum.Material.Cobblestone
	)
	light(shrine, Color3.fromRGB(255, 84, 72), 3.2, 40, true)
	for index = 1, 4 do
		fire(folder, CFrame.new(-3 + index * 1.5, 3.1, -31), 0.25)
	end
	for index = 1, 7 do
		local angle = index / 7 * math.pi * 2
		local crystal = part(
			folder,
			`RedCrystal{index}`,
			Vector3.new(1.2, 4.4, 1.2),
			CFrame.new(math.cos(angle) * 16, 2.6, math.sin(angle) * 16)
				* CFrame.Angles(0, angle, math.rad(12)),
			Color3.fromRGB(226, 62, 72),
			Enum.Material.Neon
		)
		crystal.Transparency = 0.2
	end
	bulbString(
		folder,
		"RedString",
		Vector3.new(-34, 12, -30),
		Vector3.new(34, 12, -28),
		8,
		Color3.fromRGB(255, 120, 110)
	)

	-- A fallen crimson canopy beam creates a recognizable east/west crossing,
	-- while the two clear sides keep the landmark readable from the spawn ring.
	for side = -1, 1, 2 do
		part(
			folder,
			`RedForestGatePost{side}`,
			Vector3.new(1.8, 11, 1.8),
			CFrame.new(side * 34, 5.5, 8),
			trunk,
			Enum.Material.Wood
		)
	end
	part(
		folder,
		"RedForestGateLintel",
		Vector3.new(69, 1.6, 1.8),
		CFrame.new(0, 11.2, 8),
		trunk,
		Enum.Material.WoodPlanks
	)
	for index = 1, 5 do
		local x = -30 + index * 15
		part(
			folder,
			`RedRuneMarker{index}`,
			Vector3.new(2.2, 0.25, 2.2),
			CFrame.new(x, 0.55, 36),
			palette.Accent,
			Enum.Material.Neon
		)
	end
end

builders.DeadMotel = function(folder: Folder, palette: Palette)
	local wall = Color3.fromRGB(122, 98, 80)
	local pink = Color3.fromRGB(255, 92, 156)
	part(
		folder,
		"MotelWall",
		Vector3.new(30, 12, 1),
		CFrame.new(0, 6, 44),
		wall,
		Enum.Material.Brick
	)
	for index = 1, 4 do
		local x = -12 + index * 6
		part(
			folder,
			`MotelDoor{index}`,
			Vector3.new(3.4, 6, 0.5),
			CFrame.new(x, 3.4, 43.4),
			Color3.fromRGB(78, 52, 46),
			Enum.Material.WoodPlanks
		)
		part(
			folder,
			`MotelDoorNumber{index}`,
			Vector3.new(1.1, 1.1, 0.2),
			CFrame.new(x, 5.9, 43.1),
			Color3.fromRGB(238, 226, 196),
			Enum.Material.Neon
		)
	end

	sign(
		folder,
		"MOTEL",
		CFrame.new(0, 10, 43.2),
		Vector3.new(18, 3.4, 0.4),
		Enum.NormalId.Back,
		Color3.fromRGB(32, 20, 26),
		pink
	)
	light(folder:FindFirstChild("Sign") :: BasePart, pink, 2.8, 38, false)

	local pool = part(
		folder,
		"MotelPool",
		Vector3.new(22, 0.3, 14),
		CFrame.new(-24, 0.7, 24),
		Color3.fromRGB(42, 128, 144),
		Enum.Material.Glass
	)
	pool.Transparency = 0.45
	for index = 1, 4 do
		part(
			folder,
			`MotelPoolEdge{index}`,
			Vector3.new(24, 0.6, 1),
			CFrame.new(-24, 0.8, 17 + index * 3.5),
			Color3.fromRGB(108, 96, 84),
			Enum.Material.Concrete
		)
	end

	part(
		folder,
		"MotelIceMachine",
		Vector3.new(4, 6, 3),
		CFrame.new(34, 3.4, 36),
		Color3.fromRGB(160, 168, 164),
		Enum.Material.Metal
	)
	light(
		folder:FindFirstChild("MotelIceMachine") :: BasePart,
		Color3.fromRGB(176, 220, 255),
		1.6,
		22,
		false
	)

	for _, x in { 32, 38 } do
		local cactus = part(
			folder,
			"MotelCactus",
			Vector3.new(1.4, 5, 1.4),
			CFrame.new(x, 3, 20),
			Color3.fromRGB(72, 108, 62),
			Enum.Material.Grass
		)
		cactus.CanCollide = false
	end

	-- A short office awning makes the motel reception legible without sealing
	-- off the central pool court or spawn corridor.
	part(
		folder,
		"MotelOfficeAwning",
		Vector3.new(18, 0.6, 5),
		CFrame.new(0, 8.8, 38),
		palette.Accent:Lerp(Color3.fromRGB(44, 28, 30), 0.45),
		Enum.Material.Metal
	)
	for side = -1, 1, 2 do
		part(
			folder,
			`MotelAwningPost{side}`,
			Vector3.new(0.7, 8, 0.7),
			CFrame.new(side * 8, 4.2, 38),
			wall,
			Enum.Material.Wood
		)
	end
	for index = 1, 4 do
		part(
			folder,
			`MotelVacancyBulb{index}`,
			Vector3.new(1.1, 1.1, 0.18),
			CFrame.new(-5 + index * 3.2, 10.6, 43),
			if index % 2 == 0 then pink else Color3.fromRGB(255, 220, 150),
			Enum.Material.Neon
		)
	end
end

builders.SnowboundLaboratory = function(folder: Folder, palette: Palette)
	local metal = Color3.fromRGB(154, 166, 172)
	local cyan = Color3.fromRGB(96, 206, 244)
	for index = 1, 3 do
		local x = (index - 2) * 20
		local z = if index == 2 then -26 else 26
		part(
			folder,
			`LabCryoBase{index}`,
			Vector3.new(5, 1.2, 5),
			CFrame.new(x, 0.9, z),
			metal,
			Enum.Material.Metal
		)
		local pod = part(
			folder,
			`LabCryoPod{index}`,
			Vector3.new(4, 8, 4),
			CFrame.new(x, 5.5, z),
			cyan,
			Enum.Material.Glass
		)
		pod.Transparency = 0.35
		part(
			folder,
			`LabCryoCore{index}`,
			Vector3.new(2, 5.4, 2),
			CFrame.new(x, 5.4, z),
			cyan,
			Enum.Material.Neon
		)
	end
	light(folder:FindFirstChild("LabCryoPod2") :: BasePart, cyan, 2.6, 38, true)

	for index = 1, 3 do
		local console = part(
			folder,
			`LabConsole{index}`,
			Vector3.new(5, 4, 2),
			CFrame.new(28, 2.4, -6 + index * 7) * CFrame.Angles(0, math.rad(-18), 0),
			Color3.fromRGB(58, 66, 70),
			Enum.Material.Metal
		)
		console.CanCollide = false
		part(
			folder,
			`LabScreen{index}`,
			Vector3.new(4, 2, 0.3),
			CFrame.new(27.1, 3.1, -6 + index * 7) * CFrame.Angles(0, math.rad(-18), 0),
			Color3.fromRGB(64, 232, 210),
			Enum.Material.Neon
		)
	end

	for index = 1, 4 do
		local z = -24 + index * 16
		local frost = part(
			folder,
			`LabFrost{index}`,
			Vector3.new(16, 0.08, 6),
			CFrame.new(0, 0.58, z),
			Color3.fromRGB(216, 240, 246),
			Enum.Material.Ice
		)
		frost.Transparency = 0.3
	end

	-- A raised research rail and sample shelves add a consistent laboratory
	-- landmark, leaving the central lane and cryo pods unobstructed.
	part(
		folder,
		"LabServiceRail",
		Vector3.new(0.8, 6.5, 42),
		CFrame.new(-38, 3.6, 0),
		palette.Wall,
		Enum.Material.Metal
	)
	for index = 1, 4 do
		part(
			folder,
			`LabSampleShelf{index}`,
			Vector3.new(6.5, 0.32, 3.4),
			CFrame.new(-34, 1.2 + index * 1.2, 18),
			Color3.fromRGB(100, 144, 150),
			Enum.Material.Metal
		)
	end
	for side = -1, 1, 2 do
		part(
			folder,
			`LabWarningStripe{side}`,
			Vector3.new(18, 0.14, 0.8),
			CFrame.new(side * 30, 0.62, -42),
			cyan,
			Enum.Material.Neon
		)
	end

	sign(
		folder,
		"CRYO BAY",
		CFrame.new(0, 11, 44.4),
		Vector3.new(12, 2.6, 0.3),
		Enum.NormalId.Front,
		Color3.fromRGB(28, 36, 42),
		cyan
	)
end

builders.HollowMines = function(folder: Folder, palette: Palette)
	local wood = Color3.fromRGB(92, 64, 40)
	for index = 1, 3 do
		local z = -30 + index * 24
		part(
			folder,
			`MinePostL{index}`,
			Vector3.new(1, 12, 1),
			CFrame.new(-18, 6, z),
			wood,
			Enum.Material.Wood
		)
		part(
			folder,
			`MinePostR{index}`,
			Vector3.new(1, 12, 1),
			CFrame.new(18, 6, z),
			wood,
			Enum.Material.Wood
		)
		part(
			folder,
			`MineBeam{index}`,
			Vector3.new(40, 1.2, 1.2),
			CFrame.new(0, 11.4, z),
			wood,
			Enum.Material.Wood
		)
	end

	for _, x in { -3.2, 3.2 } do
		part(
			folder,
			"MineRail",
			Vector3.new(0.4, 0.4, 84),
			CFrame.new(x, 0.7, 0),
			Color3.fromRGB(96, 86, 78),
			Enum.Material.Metal
		)
	end
	part(
		folder,
		"MineCart",
		Vector3.new(6, 3, 4),
		CFrame.new(0, 2.2, 18),
		Color3.fromRGB(74, 58, 44),
		Enum.Material.CorrodedMetal
	)
	for _, x in { -2, 2 } do
		local wheel = part(
			folder,
			"MineCartWheel",
			Vector3.new(1.6, 1.6, 0.6),
			CFrame.new(x, 1.2, 18),
			Color3.fromRGB(54, 46, 40),
			Enum.Material.Metal
		)
		wheel.Shape = Enum.PartType.Cylinder
		wheel.CFrame = CFrame.new(x, 1.2, 18) * CFrame.Angles(0, 0, math.rad(90))
	end

	for index = 1, 9 do
		local angle = index / 9 * math.pi * 2
		local rock = part(
			folder,
			`MineRock{index}`,
			Vector3.new(3 + index % 3, 2 + index % 2, 3),
			CFrame.new(math.cos(angle) * 42, 1.4, math.sin(angle) * 42)
				* CFrame.Angles(0, angle, math.rad(index * 6)),
			Color3.fromRGB(78, 70, 62),
			Enum.Material.Rock
		)
		rock.Shape = Enum.PartType.Ball
	end

	local lanternA = part(
		folder,
		"MineLantern",
		Vector3.new(1.6, 2, 1.6),
		CFrame.new(0, 8.6, -24),
		Color3.fromRGB(255, 178, 84),
		Enum.Material.Neon
	)
	lanternA.Transparency = 0.15
	light(lanternA, Color3.fromRGB(255, 168, 72), 3.4, 38, true)
	fire(folder, CFrame.new(0, 8.7, -24), 0.35)

	-- A timber mine portal marks the main deep-shaft landmark; the door height
	-- leaves the 96-stud arena route passable and the lantern remains visible.
	for side = -1, 1, 2 do
		part(
			folder,
			`MinePortalPost{side}`,
			Vector3.new(2.2, 13, 2.2),
			CFrame.new(side * 38, 6.5, -36),
			wood,
			Enum.Material.Wood
		)
	end
	part(
		folder,
		"MinePortalLintel",
		Vector3.new(78, 1.8, 2.2),
		CFrame.new(0, 12.7, -36),
		palette.Accent:Lerp(wood, 0.35),
		Enum.Material.WoodPlanks
	)
	for index = 1, 6 do
		part(
			folder,
			`MineOrePallet{index}`,
			Vector3.new(2.4, 1.4, 2.4),
			CFrame.new(-18 + index * 7.2, 0.9, 36),
			palette.Wall,
			Enum.Material.Rock
		)
	end

	sign(
		folder,
		"HOLLOW MINES",
		CFrame.new(0, 12, 44.4),
		Vector3.new(15, 2.4, 0.3),
		Enum.NormalId.Front,
		Color3.fromRGB(34, 26, 20),
		Color3.fromRGB(255, 196, 108)
	)
end

function MapDecor.HasBuilder(id: string): boolean
	return builders[id] ~= nil
end

function MapDecor.Build(model: Model, definition: any, palette: Palette, config: any)
	local decorations = Instance.new("Folder")
	decorations.Name = "Decor"
	decorations.Parent = model

	lantern(decorations, Vector3.new(-20, 0, -20), palette.Accent)
	lantern(decorations, Vector3.new(20, 0, -20), palette.Accent)
	lantern(decorations, Vector3.new(-20, 0, 20), palette.Accent)
	lantern(decorations, Vector3.new(20, 0, 20), palette.Accent)

	local builder = builders[definition.Id]
	if builder ~= nil then
		builder(decorations, palette)
	end

	-- Four corner hiding containers give every map real, openable cover instead of
	-- walk-through set dressing. They sit inside the alcove pockets, clear of the
	-- 14-stud spawn ring and the zone barricades.
	local corner = config.CornerOffset
	local spotIndex = 0
	for _, x in { -corner, corner } do
		for _, z in { -corner, corner } do
			spotIndex += 1
			local spotCFrame = CFrame.lookAt(Vector3.new(x, 0, z), Vector3.new(0, 0, 0))
			hideSpot(decorations, spotCFrame, spotIndex, definition.Id, palette, config)
		end
	end

	MapDecor.MakePhysical(decorations)

	decorations:SetAttribute("Theme", definition.Id)
	decorations:SetAttribute("LightCount", #decorations:GetDescendants())
	decorations:SetAttribute("HideSpotCount", 4)
end

return MapDecor
