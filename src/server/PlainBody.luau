-- A bare body with six parts for an enemy, for when Roblox cannot supply one.

local new, angles = CFrame.new, CFrame.Angles
local vec = Vector3.new

local UP = angles(-math.pi / 2, 0, math.pi) -- the way R6 aims its spine joints
local RIGHT, LEFT = angles(0, math.pi / 2, 0), angles(0, -math.pi / 2, 0)

local JOINTS = {
	{ "RootJoint", "HumanoidRootPart", "Torso", new() * UP, new() * UP },
	{ "Neck", "Torso", "Head", new(0, 1, 0) * UP, new(0, -0.5, 0) * UP },
	{ "Right Shoulder", "Torso", "Right Arm", new(1, 0.5, 0) * RIGHT, new(-0.5, 0.5, 0) * RIGHT },
	{ "Left Shoulder", "Torso", "Left Arm", new(-1, 0.5, 0) * LEFT, new(0.5, 0.5, 0) * LEFT },
	{ "Right Hip", "Torso", "Right Leg", new(1, -1, 0) * RIGHT, new(0.5, 1, 0) * RIGHT },
	{ "Left Hip", "Torso", "Left Leg", new(-1, -1, 0) * LEFT, new(-0.5, 1, 0) * LEFT },
}

return function(color)
	local model = Instance.new("Model")
	local function part(name, size, position)
		local limb = Instance.new("Part")
		limb.Name = name
		limb.Size = size
		limb.Position = position
		limb.Color = color or Color3.fromRGB(163, 162, 165)
		limb.TopSurface = Enum.SurfaceType.Smooth
		limb.BottomSurface = Enum.SurfaceType.Smooth
		limb.Parent = model
		return limb
	end
	local root = part("HumanoidRootPart", vec(2, 2, 1), vec(0, 3, 0))
	root.Transparency = 1
	part("Torso", vec(2, 2, 1), vec(0, 3, 0))
	local head = part("Head", vec(2, 1, 1), vec(0, 4.5, 0))
	local mesh = Instance.new("SpecialMesh")
	mesh.Scale = Vector3.one * 1.25
	mesh.Parent = head
	part("Right Arm", vec(1, 2, 1), vec(1.5, 3, 0))
	part("Left Arm", vec(1, 2, 1), vec(-1.5, 3, 0))
	part("Right Leg", vec(1, 2, 1), vec(0.5, 1, 0))
	part("Left Leg", vec(1, 2, 1), vec(-0.5, 1, 0))
	for _, info in JOINTS do
		local joint = Instance.new("Motor6D")
		joint.Name = info[1]
		joint.Part0, joint.Part1 = model[info[2]], model[info[3]]
		joint.C0, joint.C1 = info[4], info[5]
		joint.Parent = joint.Part0
	end
	Instance.new("Humanoid").Parent = model
	model.PrimaryPart = root
	return model
end
