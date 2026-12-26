--[[
	Makes a body go limp and stand up again. Those of players come with loose joints next to
	the stiff ones, so there it is enough to let go of the stiff ones. Enemies get theirs here.

	Bodies are reused after a knock-out. Giving a player a new one makes their
	game freeze for up to a third of a second, and new enemies have to be sent to
	every player piece by piece.
]]

local Ragdoll = {}

-- Moving parts of gear hang on joints of this name, and stay on when the body goes limp.
Ragdoll.GEAR_JOINT = "GearJoint"

-- Adds the loose joints, switched off. Do this once, when a body is built.
function Ragdoll.rig(model)
	for _, joint in model:GetDescendants() do
		if joint:IsA("Motor6D") and joint.Part0 and joint.Part1 and joint.Name ~= "RootJoint" then
			local from = Instance.new("Attachment")
			from.Name = "LimpFrom"
			from.CFrame = joint.C0
			from.Parent = joint.Part0
			local to = Instance.new("Attachment")
			to.Name = "LimpTo"
			to.CFrame = joint.C1
			to.Parent = joint.Part1
			local socket = Instance.new("BallSocketConstraint")
			socket.Name = "Limp"
			socket.Attachment0 = from
			socket.Attachment1 = to
			socket.LimitsEnabled = true
			socket.UpperAngle = 70
			socket.TwistLimitsEnabled = true
			socket.TwistLowerAngle = -40
			socket.TwistUpperAngle = 40
			socket.Enabled = false
			socket.Parent = joint.Part1
		end
	end
end

function Ragdoll.set(model, limp)
	for _, item in model:GetDescendants() do
		if item:IsA("AnimationConstraint") and item.Name ~= "Root" then
			item.Enabled = not limp
			local part = item.Attachment1 and item.Attachment1.Parent
			if part and part.Name ~= "Head" then
				part.CanCollide = limp
			end
		elseif item:IsA("Motor6D") and item.Name ~= "RootJoint" and item.Name ~= Ragdoll.GEAR_JOINT then
			item.Enabled = not limp
			if item.Part1 and item.Part1.Name ~= "Head" then
				item.Part1.CanCollide = limp
			end
		elseif item.Name == "Limp" and item:IsA("BallSocketConstraint") then
			item.Enabled = limp
		end
	end
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.PlatformStand = limp
	end
	model:SetAttribute("Down", if limp then true else nil)
end

return Ragdoll
