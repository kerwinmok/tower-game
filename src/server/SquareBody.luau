-- A bare body for a player, made from scratch for when Roblox cannot supply their avatar. It
-- has the same parts, sizes and joints as the ones that do come from Roblox.

local vec = Vector3.new

local PARTS = {
	LowerTorso = { vec(2, 0.38, 1), vec(0, -0.76, 0) }, UpperTorso = { vec(2, 1.52, 1), vec(0, 0.19, 0) }, Head = { vec(1.2, 1.2, 1.2), vec(0, 1.536, 0) },
	RightUpperArm = { vec(1, 1.11, 1), vec(1.5, 0.35, 0) }, RightLowerArm = { vec(1, 1, 1), vec(1.5, -0.213, 0) }, RightHand = { vec(1, 0.285, 1), vec(1.5, -0.808, 0) },
	RightUpperLeg = { vec(1, 1.156, 1), vec(0.5, -1.35, 0) }, RightLowerLeg = { vec(1, 1.133, 1), vec(0.5, -2.09, 0) }, RightFoot = { vec(1, 0.285, 1), vec(0.5, -2.708, 0) },
}
-- The part each hangs from, the name of the joint, and where that is.
local JOINTS = {
	LowerTorso = { "HumanoidRootPart", "Root", vec(0, -0.95, 0) }, UpperTorso = { "LowerTorso", "Waist", vec(0, -0.57, 0) }, Head = { "UpperTorso", "Neck", vec(0, 0.95, 0) },
	RightUpperArm = { "UpperTorso", "RightShoulder", vec(1, 0.725, 0) }, RightLowerArm = { "RightUpperArm", "RightElbow", vec(1.5, 0.033, 0) }, RightHand = { "RightLowerArm", "RightWrist", vec(1.5, -0.689, 0) },
	RightUpperLeg = { "LowerTorso", "RightHip", vec(0.5, -0.95, 0) }, RightLowerLeg = { "RightUpperLeg", "RightKnee", vec(0.5, -1.731, 0) }, RightFoot = { "RightLowerLeg", "RightAnkle", vec(0.5, -2.611, 0) },
}
local MIRROR = vec(-1, 1, 1)

local function mirrored(name)
	return (string.gsub(name, "Right", "Left"))
end

return function(color)
	local model = Instance.new("Model")
	local places = { HumanoidRootPart = Vector3.zero }
	local function part(name, size, position)
		local limb = Instance.new("Part")
		limb.Name = name
		limb.Size = size
		limb.Position = position + vec(0, 3, 0)
		limb.Color = color or Color3.fromRGB(163, 162, 165)
		limb.TopSurface = Enum.SurfaceType.Smooth
		limb.BottomSurface = Enum.SurfaceType.Smooth
		limb.Parent = model
		places[name] = position
		return limb
	end
	local function joint(name, info, side)
		local turn = if side == "Left" then mirrored else tostring
		local at = info[3] * (if side == "Left" then MIRROR else Vector3.one)
		local from, to = model[turn(info[1])], model[turn(name)]
		local function spot(limb)
			local attachment = Instance.new("Attachment")
			attachment.Name = turn(info[2]) .. "RigAttachment"
			attachment.Position = at - places[limb.Name]
			attachment.Parent = limb
			return attachment
		end
		local fromSpot, toSpot = spot(from), spot(to)
		for _, class in { "AnimationConstraint", "BallSocketConstraint" } do
			if class == "AnimationConstraint" or info[2] ~= "Root" then
				local constraint = Instance.new(class)
				constraint.Name = turn(info[2]) .. (if class == "AnimationConstraint" then "" else "BallSocket")
				constraint.Attachment0, constraint.Attachment1 = fromSpot, toSpot
				if class == "AnimationConstraint" then
					constraint.IsKinematic = true
				end
				constraint.Parent = to
			end
		end
	end

	local root = part("HumanoidRootPart", vec(2, 1.9, 1), Vector3.zero)
	root.Transparency = 1
	for name, info in PARTS do
		part(name, info[1], info[2])
		if string.sub(name, 1, 5) == "Right" then
			part(mirrored(name), info[1], info[2] * MIRROR)
		end
	end
	for name, info in JOINTS do
		joint(name, info)
		if string.sub(name, 1, 5) == "Right" then
			joint(name, info, "Left")
		end
	end
	local humanoid = Instance.new("Humanoid")
	humanoid.RigType = Enum.HumanoidRigType.R15
	humanoid.HipHeight = 1.9
	humanoid.Parent = model
	model.PrimaryPart = root
	return model
end
