--!strict

-- Cozy pre-round lodge. Rebuilt idempotently at server start so the lobby is a
-- deliberate space instead of a bare spawn plate.

local Workspace = game:GetService("Workspace")
local ServerStorage = game:GetService("ServerStorage")

local LobbyBuilder = {}

-- The lobby and the arena both sit at the world origin, so lobby-only instances are
-- parked in ServerStorage while a map is loaded to avoid overlapping geometry and
-- coplanar z-fighting with the map floor.
local GAMEPLAY_HIDDEN = { "Lounge", "Spawn" }

local function parkingLot(): Instance
	local existing = ServerStorage:FindFirstChild("AsymmetricStalkerLobbyPark")
	if existing ~= nil then
		return existing
	end
	local folder = Instance.new("Folder")
	folder.Name = "AsymmetricStalkerLobbyPark"
	folder.Parent = ServerStorage
	return folder
end

local function park(instance: Instance, visible: boolean)
	local lobby = Workspace:FindFirstChild("Lobby")
	if lobby == nil then
		return
	end
	if visible then
		if instance.Parent ~= lobby then
			instance.Parent = lobby
		end
	elseif instance.Parent ~= parkingLot() then
		instance.Parent = parkingLot()
	end
end

function LobbyBuilder.SetGameplayVisible(visible: boolean)
	local lobby = Workspace:FindFirstChild("Lobby")
	if lobby == nil then
		return
	end
	local lot = parkingLot()
	for _, name in GAMEPLAY_HIDDEN do
		local instance = lobby:FindFirstChild(name) or lot:FindFirstChild(name)
		if instance ~= nil then
			park(instance, visible)
		end
	end
end

local WOOD = Color3.fromRGB(84, 56, 40)
local WOOD_LIGHT = Color3.fromRGB(112, 76, 52)
local STONE = Color3.fromRGB(92, 86, 82)
local FABRIC = Color3.fromRGB(92, 38, 44)
local FABRIC_GREEN = Color3.fromRGB(46, 66, 54)
local WARM = Color3.fromRGB(255, 190, 110)
local PLANT = Color3.fromRGB(62, 104, 62)

local function part(
	parent: Instance,
	name: string,
	size: Vector3,
	cframe: CFrame,
	color: Color3,
	material: Enum.Material,
	collide: boolean?,
	exemptionReason: string?
): Part
	local instance = Instance.new("Part")
	instance.Name = name
	instance.Size = size
	instance.CFrame = cframe
	instance.Color = color
	instance.Material = material
	instance.Anchored = true
	instance.CanCollide = collide ~= false
	instance.CanQuery = collide ~= false
	instance.CanTouch = collide ~= false
	instance.CastShadow = true
	instance.CollisionGroup = "Default"
	instance:SetAttribute("CollisionRole", if collide == false then "Decorative" else "Solid")
	if collide == false and exemptionReason ~= nil then
		instance:SetAttribute("CollisionExemptReason", exemptionReason)
	end
	instance.TopSurface = Enum.SurfaceType.Smooth
	instance.BottomSurface = Enum.SurfaceType.Smooth
	instance.Parent = parent
	return instance
end

local function pointLight(
	parent: Instance,
	color: Color3,
	brightness: number,
	range: number,
	shadows: boolean
)
	local instance = Instance.new("PointLight")
	instance.Color = color
	instance.Brightness = brightness
	instance.Range = range
	instance.Shadows = shadows
	instance.Parent = parent
end

local function fire(parent: Instance, cframe: CFrame, scale: number, withLight: boolean)
	local host = part(
		parent,
		"LobbyFire",
		Vector3.new(3, 0.4, 3),
		cframe,
		Color3.fromRGB(52, 30, 18),
		Enum.Material.CorrodedMetal,
		false,
		"Particle"
	)
	host.Transparency = 1

	local emitter = Instance.new("ParticleEmitter")
	emitter.Name = "LobbyFlames"
	emitter.Texture = "rbxasset://textures/particles/fire_main.dds"
	emitter.Color = ColorSequence.new(Color3.fromRGB(255, 196, 108), Color3.fromRGB(255, 86, 36))
	emitter.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1.8 * scale),
		NumberSequenceKeypoint.new(1, 0),
	})
	emitter.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.15),
		NumberSequenceKeypoint.new(1, 1),
	})
	emitter.Lifetime = NumberRange.new(0.6, 1.2)
	emitter.Speed = NumberRange.new(1.4 * scale, 3 * scale)
	emitter.SpreadAngle = Vector2.new(30, 30)
	emitter.Acceleration = Vector3.new(0, 5, 0)
	emitter.Rate = 24
	emitter.LightEmission = 0.9
	emitter.LightInfluence = 0
	emitter.Parent = host

	local glow = part(
		parent,
		"LobbyEmbers",
		Vector3.new(1.6, 1.2, 1.6),
		cframe * CFrame.new(0, 0.4, 0),
		Color3.fromRGB(255, 148, 68),
		Enum.Material.Neon,
		false,
		"Particle"
	)
	glow.Transparency = 0.4
	glow.Shape = Enum.PartType.Ball

	if withLight then
		pointLight(glow, Color3.fromRGB(255, 164, 90), 3.6, 44, true)
	end
end

local function wire(parent: Instance, from: Vector3, to: Vector3, thickness: number, color: Color3)
	local delta = to - from
	if delta.Magnitude < 0.01 then
		return
	end
	part(
		parent,
		"StringWire",
		Vector3.new(thickness, thickness, delta.Magnitude),
		CFrame.lookAt(from + delta * 0.5, to),
		color,
		Enum.Material.Metal,
		false,
		"Particle"
	)
end

local function bulbString(parent: Instance, from: Vector3, to: Vector3, count: number)
	wire(parent, from, to, 0.12, Color3.fromRGB(54, 42, 34))
	for index = 1, count do
		local alpha = index / (count + 1)
		local bulb = part(
			parent,
			"StringBulb",
			Vector3.new(0.55, 0.55, 0.55),
			CFrame.new(from:Lerp(to, alpha)),
			WARM,
			Enum.Material.Neon,
			false,
			"Particle"
		)
		bulb.Shape = Enum.PartType.Ball
	end
end

local function textSign(
	parent: Instance,
	text: string,
	cframe: CFrame,
	size: Vector3,
	face: Enum.NormalId
)
	local board = part(
		parent,
		"LobbySign",
		size,
		cframe,
		Color3.fromRGB(34, 24, 22),
		Enum.Material.WoodPlanks
	)
	local surface = Instance.new("SurfaceGui")
	surface.Name = "SignSurface"
	surface.Face = face
	surface.PixelsPerStud = 48
	surface.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	surface.Parent = board

	local caption = Instance.new("TextLabel")
	caption.Size = UDim2.fromScale(1, 1)
	caption.BackgroundTransparency = 1
	caption.Text = text
	caption.TextColor3 = Color3.fromRGB(255, 214, 154)
	caption.TextScaled = true
	caption.Font = Enum.Font.GothamBold
	caption.Parent = surface
end

local function displayBoard(
	parent: Instance,
	name: string,
	title: string,
	body: string,
	cframe: CFrame,
	size: Vector3,
	face: Enum.NormalId,
	accent: Color3
)
	local board = part(parent, name, size, cframe, Color3.fromRGB(28, 38, 42), Enum.Material.Metal)
	local surface = Instance.new("SurfaceGui")
	surface.Name = `{name}Surface`
	surface.Face = face
	surface.PixelsPerStud = 48
	surface.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	surface.LightInfluence = 0
	surface.Parent = board

	local heading = Instance.new("TextLabel")
	heading.Name = "Title"
	heading.Position = UDim2.fromScale(0.06, 0.06)
	heading.Size = UDim2.fromScale(0.88, 0.28)
	heading.BackgroundTransparency = 1
	heading.Text = title
	heading.TextColor3 = accent
	heading.TextScaled = true
	heading.Font = Enum.Font.GothamBlack
	heading.Parent = surface

	local detail = Instance.new("TextLabel")
	detail.Name = "Detail"
	detail.Position = UDim2.fromScale(0.08, 0.38)
	detail.Size = UDim2.fromScale(0.84, 0.54)
	detail.BackgroundTransparency = 1
	detail.Text = body
	detail.TextColor3 = Color3.fromRGB(196, 208, 210)
	detail.TextWrapped = true
	detail.TextScaled = true
	detail.Font = Enum.Font.GothamMedium
	detail.Parent = surface
	return board
end

local function couch(parent: Instance, name: string, cframe: CFrame, color: Color3)
	part(parent, `{name}_Seat`, Vector3.new(13, 1.3, 4.2), cframe, color, Enum.Material.Fabric)
	part(
		parent,
		`{name}_Back`,
		Vector3.new(13, 3.2, 1),
		cframe * CFrame.new(0, 1.4, 1.8),
		color,
		Enum.Material.Fabric
	)
	part(
		parent,
		`{name}_ArmL`,
		Vector3.new(1, 2.4, 4.2),
		cframe * CFrame.new(-6.5, 0.6, 0),
		color,
		Enum.Material.Fabric
	)
	part(
		parent,
		`{name}_ArmR`,
		Vector3.new(1, 2.4, 4.2),
		cframe * CFrame.new(6.5, 0.6, 0),
		color,
		Enum.Material.Fabric
	)
	part(
		parent,
		`{name}_LegL`,
		Vector3.new(0.7, 1, 0.7),
		cframe * CFrame.new(-5.4, -1, 1.4),
		WOOD,
		Enum.Material.Wood
	)
	part(
		parent,
		`{name}_LegR`,
		Vector3.new(0.7, 1, 0.7),
		cframe * CFrame.new(5.4, -1, 1.4),
		WOOD,
		Enum.Material.Wood
	)
end

local function shelf(parent: Instance, x: number)
	part(
		parent,
		"Bookshelf",
		Vector3.new(2, 11, 16),
		CFrame.new(x, 6, -4),
		WOOD_LIGHT,
		Enum.Material.WoodPlanks
	)
	for row = 1, 4 do
		part(
			parent,
			`ShelfBoard{row}`,
			Vector3.new(2.4, 0.35, 14),
			CFrame.new(x - math.sign(x) * 0.2, 1.6 + row * 2.2, -4),
			WOOD,
			Enum.Material.Wood
		)
		for book = 1, 6 do
			part(
				parent,
				`Book{row}_{book}`,
				Vector3.new(1.1, 1.4, 1.6),
				CFrame.new(x - math.sign(x) * 1, 2.4 + row * 2.2, -10.5 + book * 2),
				Color3.fromHSV(((row * 5 + book * 3) % 12) / 12, 0.4, 0.55),
				Enum.Material.Fabric
			)
		end
	end
end

local function plant(parent: Instance, x: number, z: number)
	part(
		parent,
		"PlantPot",
		Vector3.new(3, 2.4, 3),
		CFrame.new(x, 1.7, z),
		Color3.fromRGB(92, 58, 44),
		Enum.Material.Sandstone
	)
	for index = 1, 4 do
		local angle = index / 4 * math.pi * 2
		local leaf = part(
			parent,
			`PlantLeaf{index}`,
			Vector3.new(1.4, 5, 3.6),
			CFrame.new(x + math.cos(angle) * 1.4, 4.8, z + math.sin(angle) * 1.4)
				* CFrame.Angles(0, angle, math.rad(22)),
			PLANT,
			Enum.Material.Grass,
			false,
			"Foliage"
		)
		leaf.Shape = Enum.PartType.Ball
	end
end

function LobbyBuilder.Build(): Folder?
	local lobby = Workspace:FindFirstChild("Lobby")
	if lobby == nil or not lobby:IsA("Model") then
		return nil
	end

	LobbyBuilder.SetGameplayVisible(true)

	local existing = lobby:FindFirstChild("Lounge")
	if existing ~= nil then
		existing:Destroy()
	end

	local lounge = Instance.new("Folder")
	lounge.Name = "Lounge"
	lounge.Parent = lobby

	local spawn = lobby:FindFirstChild("Spawn")
	if spawn ~= nil and spawn:IsA("SpawnLocation") then
		spawn.CFrame = CFrame.new(0, 0.5, 25)
	end

	-- Warm timber floor laid over the base plate, framing an open-fronted lodge.
	part(
		lounge,
		"LoungeFloor",
		Vector3.new(84, 0.5, 68),
		CFrame.new(0, 0.25, -2),
		WOOD,
		Enum.Material.WoodPlanks,
		true
	)
	part(
		lounge,
		"LoungeWallBack",
		Vector3.new(84, 16, 1),
		CFrame.new(0, 8, -36),
		WOOD_LIGHT,
		Enum.Material.WoodPlanks
	)
	for side = -1, 1, 2 do
		part(
			lounge,
			"LoungeWallSideBack",
			Vector3.new(1, 16, 37),
			CFrame.new(side * 42, 8, -17.5),
			WOOD_LIGHT,
			Enum.Material.Metal
		)
		part(
			lounge,
			"LoungeWallSideFront",
			Vector3.new(1, 16, 21),
			CFrame.new(side * 42, 8, 21.5),
			WOOD_LIGHT,
			Enum.Material.Metal
		)
		part(
			lounge,
			"LoungeWindowHeader",
			Vector3.new(1, 4, 10),
			CFrame.new(side * 42, 14, 6),
			WOOD_LIGHT,
			Enum.Material.Metal
		)
		part(
			lounge,
			"LoungeWindowSill",
			Vector3.new(1, 4, 10),
			CFrame.new(side * 42, 2, 6),
			WOOD_LIGHT,
			Enum.Material.Metal
		)
		part(
			lounge,
			"LoungeWindowGlass",
			Vector3.new(0.35, 8, 10),
			CFrame.new(side * 42, 8, 6),
			Color3.fromRGB(92, 132, 168),
			Enum.Material.Glass
		).Transparency =
			0.42
		for _, z in { 0.8, 11.2 } do
			part(
				lounge,
				"LoungeWindowJamb",
				Vector3.new(0.5, 8.2, 0.4),
				CFrame.new(side * 41.35, 8, z),
				WOOD,
				Enum.Material.Metal
			)
		end
	end
	for beam = 1, 4 do
		part(
			lounge,
			`RoofBeam{beam}`,
			Vector3.new(1, 1.2, 68),
			CFrame.new(-42 + beam * 16.8, 15.4, -2),
			WOOD,
			Enum.Material.Metal
		)
	end
	-- The entrance stays open in the middle; paired wall returns and a lintel
	-- block the outside light without placing a wall across the spawn approach.
	for side = -1, 1, 2 do
		part(
			lounge,
			"LoungeEntryReturn",
			Vector3.new(31, 16, 1),
			CFrame.new(side * 26.5, 8, 32),
			WOOD_LIGHT,
			Enum.Material.Metal
		)
	end
	part(
		lounge,
		"LoungeEntryLintel",
		Vector3.new(22, 3, 1),
		CFrame.new(0, 14.5, 32),
		WOOD,
		Enum.Material.Metal
	)
	-- Roof panels meet on a narrow sealed center seam; trim sits 0.02 studs
	-- proud of the steel skin to avoid coplanar flicker.
	for index = 1, 2 do
		local z = if index == 1 then -19 else 15
		part(
			lounge,
			`LoungeRoofPanel{index}`,
			Vector3.new(84, 0.8, 34),
			CFrame.new(0, 16.1, z),
			Color3.fromRGB(54, 64, 68),
			Enum.Material.Metal
		)
	end
	part(
		lounge,
		"LoungeRoofSeam",
		Vector3.new(84, 0.84, 0.08),
		CFrame.new(0, 16.1, -2),
		WOOD_LIGHT,
		Enum.Material.Metal
	)

	-- Fireplace and mantel.
	part(
		lounge,
		"FireplaceHearth",
		Vector3.new(24, 1, 8),
		CFrame.new(0, 0.9, -31),
		STONE,
		Enum.Material.Cobblestone
	)
	part(
		lounge,
		"FireplaceBody",
		Vector3.new(22, 10, 2.6),
		CFrame.new(0, 5.6, -34.2),
		STONE,
		Enum.Material.Cobblestone
	)
	part(
		lounge,
		"FireplaceChimney",
		Vector3.new(14, 9, 5),
		CFrame.new(0, 14.4, -33.8),
		STONE,
		Enum.Material.Cobblestone
	)
	part(
		lounge,
		"Firebox",
		Vector3.new(14, 6, 1),
		CFrame.new(0, 3.6, -32.6),
		Color3.fromRGB(18, 14, 12),
		Enum.Material.Slate
	)
	part(
		lounge,
		"Mantel",
		Vector3.new(25, 0.9, 4),
		CFrame.new(0, 8.5, -31.6),
		WOOD,
		Enum.Material.WoodPlanks
	)
	fire(lounge, CFrame.new(0, 1.2, -31.2), 1.4, true)
	textSign(
		lounge,
		"ASYMMETRIC STALKER",
		CFrame.new(0, 12.1, -30.45),
		Vector3.new(34, 3.8, 0.4),
		Enum.NormalId.Back
	)

	-- Information wall: the physical boards orient new players while the actual
	-- vote and profile data remain in the existing responsive UI/controllers.
	displayBoard(
		lounge,
		"MapVoteBoard",
		"NEXT OPERATION",
		"Vote from the map panel during intermission",
		CFrame.new(-26, 6, -35.35),
		Vector3.new(18, 5.4, 0.5),
		Enum.NormalId.Back,
		Color3.fromRGB(255, 190, 110)
	)
	displayBoard(
		lounge,
		"PityBoard",
		"STALKER CHANCE",
		"Your multiplayer chance is tracked between rounds",
		CFrame.new(25, 6, -35.35),
		Vector3.new(17, 5.4, 0.5),
		Enum.NormalId.Back,
		Color3.fromRGB(255, 112, 112)
	)
	displayBoard(
		lounge,
		"LeaderboardBoard",
		"WEEKLY SURVIVORS",
		"Open the Board panel to see this week's standings",
		CFrame.new(25, 1.9, -35.35),
		Vector3.new(17, 2.4, 0.5),
		Enum.NormalId.Back,
		Color3.fromRGB(112, 178, 255)
	)

	-- Steel baseboards, corner guards, and overhead ribs add scale and keep the
	-- enclosure legible without using tiny decorative parts that can snag players.
	for side = -1, 1, 2 do
		part(
			lounge,
			"WallBaseboard",
			Vector3.new(0.35, 0.9, 64),
			CFrame.new(side * 41.3, 1.15, -2),
			Color3.fromRGB(68, 82, 86),
			Enum.Material.DiamondPlate
		)
		part(
			lounge,
			"WallCap",
			Vector3.new(0.55, 0.55, 64),
			CFrame.new(side * 41.2, 15.4, -2),
			WOOD,
			Enum.Material.Metal
		)
	end
	for _, x in { -40, 40 } do
		part(
			lounge,
			"BackWallBaseboard",
			Vector3.new(4, 0.9, 0.35),
			CFrame.new(x, 1.15, -35.25),
			Color3.fromRGB(68, 82, 86),
			Enum.Material.DiamondPlate
		)
	end

	-- Warm hospitality focal points contrast with the cold steel information zone.
	local controlConsole = Instance.new("Folder")
	controlConsole.Name = "PrivateLobbyTerminal"
	controlConsole.Parent = lounge
	part(
		controlConsole,
		"TerminalBase",
		Vector3.new(8, 2.2, 4),
		CFrame.new(34, 1.6, -10),
		Color3.fromRGB(46, 60, 66),
		Enum.Material.DiamondPlate
	)
	displayBoard(
		controlConsole,
		"TerminalInstructions",
		"PRIVATE LOBBY",
		"Create a custom round from the lobby menu",
		CFrame.new(34, 4.1, -11.4),
		Vector3.new(6.6, 2.8, 0.2),
		Enum.NormalId.Back,
		Color3.fromRGB(106, 220, 210)
	)
	local terminalGlow = part(
		controlConsole,
		"TerminalGlow",
		Vector3.new(0.6, 0.6, 0.6),
		CFrame.new(34, 2.95, -11.4),
		Color3.fromRGB(92, 224, 214),
		Enum.Material.Neon,
		false,
		"Particle"
	)
	pointLight(terminalGlow, Color3.fromRGB(92, 224, 214), 1.6, 18, false)

	local parkour = Instance.new("Folder")
	parkour.Name = "ParkourCorner"
	parkour.Parent = lounge
	for index = 1, 5 do
		local x = 25 + index * 2.6
		local z = 23 - index * 3.8
		local height = 0.7 + index * 0.65
		part(
			parkour,
			`Step{index}`,
			Vector3.new(3.4, 0.6, 3.4),
			CFrame.new(x, height, z),
			if index % 2 == 0 then Color3.fromRGB(72, 94, 98) else WOOD_LIGHT,
			Enum.Material.DiamondPlate
		)
	end
	textSign(
		parkour,
		"ROOFTOP ROUTE",
		CFrame.new(35, 5, 28),
		Vector3.new(8, 1.8, 0.35),
		Enum.NormalId.Front
	)

	-- Seating circle.
	part(
		lounge,
		"Rug",
		Vector3.new(30, 0.16, 20),
		CFrame.new(0, 0.58, -13),
		FABRIC,
		Enum.Material.Fabric
	)
	for _, offset in { -9.8, 9.8 } do
		part(
			lounge,
			"RugBorder",
			Vector3.new(30, 0.18, 0.7),
			CFrame.new(0, 0.6, -13 + offset),
			Color3.fromRGB(186, 146, 92),
			Enum.Material.Fabric
		)
	end
	couch(lounge, "Couch", CFrame.new(0, 2.1, -6), FABRIC)
	couch(
		lounge,
		"Loveseat",
		CFrame.new(-16, 2.1, -18) * CFrame.Angles(0, math.rad(-90), 0),
		FABRIC_GREEN
	)
	part(
		lounge,
		"CoffeeTable",
		Vector3.new(11, 0.5, 5.5),
		CFrame.new(0, 2.1, -14),
		WOOD_LIGHT,
		Enum.Material.WoodPlanks
	)
	for _, dx in { -4.6, 4.6 } do
		for _, dz in { -2.1, 2.1 } do
			part(
				lounge,
				"TableLeg",
				Vector3.new(0.5, 1.6, 0.5),
				CFrame.new(dx, 1.3, -14 + dz),
				WOOD,
				Enum.Material.Wood
			)
		end
	end
	for index = 1, 3 do
		fire(lounge, CFrame.new(-3 + index * 1.5, 2.5, -14), 0.2, false)
	end
	part(
		lounge,
		"Mug",
		Vector3.new(0.8, 1, 0.8),
		CFrame.new(2.4, 2.7, -14.6),
		Color3.fromRGB(214, 204, 188),
		Enum.Material.SmoothPlastic
	)

	shelf(lounge, -40.5)
	shelf(lounge, 40.5)
	plant(lounge, -36, 28)
	plant(lounge, 36, 28)

	-- Sconces and string lights add warm, readable pools without flattening the room.
	for side = -1, 1, 2 do
		local sconce = part(
			lounge,
			"WallSconce",
			Vector3.new(1.2, 2.4, 1.2),
			CFrame.new(side * 40.8, 8.4, -26),
			WARM,
			Enum.Material.Neon
		)
		sconce.Transparency = 0.2
		pointLight(sconce, WARM, 2.4, 22, false)
	end
	bulbString(lounge, Vector3.new(-40, 13.4, 22), Vector3.new(40, 13.4, 22), 12)
	pointLight(
		part(
			lounge,
			"StringLightGlow",
			Vector3.new(0.8, 0.8, 0.8),
			CFrame.new(-14, 13.4, 22),
			WARM,
			Enum.Material.Neon
		),
		WARM,
		1.8,
		26,
		false
	)
	pointLight(
		part(
			lounge,
			"StringLightGlow2",
			Vector3.new(0.8, 0.8, 0.8),
			CFrame.new(14, 13.4, 22),
			WARM,
			Enum.Material.Neon
		),
		WARM,
		1.8,
		26,
		false
	)

	-- The side windows are set into split structural walls above, with collidable
	-- glass panes rather than decals floating over a solid wall.

	lounge:SetAttribute("CozyProps", #lounge:GetDescendants())
	return lounge
end

return LobbyBuilder
