--!strict

local NpcRigBuilder = {}

local function part(
	model: Model,
	name: string,
	size: Vector3,
	offset: CFrame,
	color: Color3,
	transparency: number?
): Part
	local instance = Instance.new("Part")
	instance.Name = name
	instance.Size = size
	instance.CFrame = offset
	instance.Color = color
	instance.Transparency = transparency or 0
	instance.Anchored = false
	instance.CanCollide = true
	instance.CanTouch = true
	instance.CanQuery = true
	instance.Material = Enum.Material.SmoothPlastic
	instance.Parent = model
	return instance
end

local function motor(name: string, a: BasePart, b: BasePart, c0: CFrame, c1: CFrame)
	local joint = Instance.new("Motor6D")
	joint.Name = name
	joint.Part0 = a
	joint.Part1 = b
	joint.C0 = c0
	joint.C1 = c1
	joint.Parent = a
end

function NpcRigBuilder.Build(parent: Instance, spawn: CFrame): Model
	local model = Instance.new("Model")
	model.Name = "SoloStalker"
	model:SetAttribute("IsSoloNpc", true)

	local root =
		part(model, "HumanoidRootPart", Vector3.new(2, 2, 1), spawn, Color3.new(1, 1, 1), 1)
	root.CanCollide = false
	local torso = part(model, "Torso", Vector3.new(2, 2, 1), spawn, Color3.fromRGB(28, 27, 32))
	local head = part(
		model,
		"Head",
		Vector3.new(2, 1, 1),
		spawn * CFrame.new(0, 1.5, 0),
		Color3.fromRGB(175, 166, 152)
	)
	local leftArm = part(
		model,
		"Left Arm",
		Vector3.new(1, 2, 1),
		spawn * CFrame.new(-1.5, 0, 0),
		Color3.fromRGB(28, 27, 32)
	)
	local rightArm = part(
		model,
		"Right Arm",
		Vector3.new(1, 2, 1),
		spawn * CFrame.new(1.5, 0, 0),
		Color3.fromRGB(28, 27, 32)
	)
	local leftLeg = part(
		model,
		"Left Leg",
		Vector3.new(1, 2, 1),
		spawn * CFrame.new(-0.5, -2, 0),
		Color3.fromRGB(17, 16, 20)
	)
	local rightLeg = part(
		model,
		"Right Leg",
		Vector3.new(1, 2, 1),
		spawn * CFrame.new(0.5, -2, 0),
		Color3.fromRGB(17, 16, 20)
	)

	local humanoid = Instance.new("Humanoid")
	humanoid.DisplayName = "The Stalker"
	humanoid.MaxHealth = 500
	humanoid.Health = 500
	humanoid.WalkSpeed = 17
	humanoid.Parent = model

	motor("RootJoint", root, torso, CFrame.identity, CFrame.identity)
	motor("Neck", torso, head, CFrame.new(0, 1, 0), CFrame.new(0, -0.5, 0))
	motor("Left Shoulder", torso, leftArm, CFrame.new(-1, 0.5, 0), CFrame.new(0.5, 0.5, 0))
	motor("Right Shoulder", torso, rightArm, CFrame.new(1, 0.5, 0), CFrame.new(-0.5, 0.5, 0))
	motor("Left Hip", torso, leftLeg, CFrame.new(-0.5, -1, 0), CFrame.new(0, 1, 0))
	motor("Right Hip", torso, rightLeg, CFrame.new(0.5, -1, 0), CFrame.new(0, 1, 0))

	model.PrimaryPart = root
	model.Parent = parent
	model:PivotTo(spawn)
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("BasePart") then
			descendant:SetAttribute("IsSoloNpc", true)
		end
	end
	root:SetNetworkOwner(nil)
	return model
end

return NpcRigBuilder
