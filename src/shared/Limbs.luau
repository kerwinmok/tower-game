--[[
	Where things go on a body. Armor, weapons and effects are all made for six square limbs,
	and enemies have just those. Players have fifteen parts, with the same square shape.

	On their bodies a piece of armor goes on the one bone it covers (Limbs.find). Whatever is
	held, or follows a limb, goes on that limb's mount: an unseen part welded to it, exactly
	where the whole limb would be if it did not bend (Limbs.mount).
]]

local vec = Vector3.new

local Limbs = {}

local HALF = 1 -- from the middle of a whole limb to its end
local OVER = 0.12 -- how far a plate goes past the elbow or the knee

-- A shoulder plate hangs from the top of its bone, a gauntlet or boot from the bottom.
local TOP = { Torso = "UpperTorso", ["Left Arm"] = "LeftUpperArm", ["Right Arm"] = "RightUpperArm", ["Left Leg"] = "LeftUpperLeg", ["Right Leg"] = "RightUpperLeg" }
local BOTTOM = { ["Left Arm"] = "LeftLowerArm", ["Right Arm"] = "RightLowerArm", ["Left Leg"] = "LeftLowerLeg", ["Right Leg"] = "RightLowerLeg" }
local TIP = { ["Left Arm"] = "LeftHand", ["Right Arm"] = "RightHand", ["Left Leg"] = "LeftFoot", ["Right Leg"] = "RightFoot" }

-- How far below the lowest point of its bone a limb goes on: the hand or the foot.
local function past(body, name)
	local tip = body:FindFirstChild(TIP[name])
	return if tip then tip.Size.Y * 0.84 else 0.24
end

-- From the middle of a bone to the middle of the whole limb it is part of.
local function offsetOn(body, bone, name, isLow)
	local half = bone.Size.Y / 2
	if name == "Torso" then
		return CFrame.new(0, half - HALF, 0)
	end
	return CFrame.new(0, if isLow then HALF - past(body, name) - half else half - HALF, 0)
end

-- The part of the body for a limb's name, and where the middle of the whole limb is on it.
function Limbs.find(body, name, slot)
	local limb = body:FindFirstChild(name)
	if limb then
		return limb, CFrame.identity
	end
	local isLow = (slot == "Gloves" or slot == "Legs") and BOTTOM[name] ~= nil
	local bone = body:FindFirstChild((if isLow then BOTTOM else TOP)[name] or name)
	if not bone then
		return nil
	end
	return bone, offsetOn(body, bone, name, isLow), isLow
end

--[[
	Fits a piece of armor to a body: { limb, at } says which limb it is made for and where it
	goes on it. Returns the part to fix it to and where on that. A plate that is as long as
	the whole limb is shortened to the bone it is on, so that it stays clear of the elbow or
	the knee.
]]
function Limbs.fit(part, body, piece, slot)
	local bone, offset, isLow = Limbs.find(body, piece.limb, slot)
	local at = piece.at
	if isLow ~= nil and TIP[piece.limb] then
		local joint = body[if isLow then bone.Name else BOTTOM[piece.limb]]:FindFirstChildOfClass("AnimationConstraint")
		local fold = if joint then (if isLow then joint.Attachment1 else joint.Attachment0).Position.Y - offset.Y else 0 -- on the limb
		local top, bottom = at.Y + part.Size.Y / 2, at.Y - part.Size.Y / 2
		if isLow then
			top = math.min(top, fold + OVER)
		else
			bottom = math.max(bottom, fold - OVER)
		end
		if top - bottom < part.Size.Y - 0.01 and top > bottom then
			part.Size = vec(part.Size.X, top - bottom, part.Size.Z)
			at = vec(at.X, (top + bottom) / 2, at.Z)
		end
	end
	return bone, offset * CFrame.new(at)
end

-- What to hang something on that belongs to this limb.
function Limbs.mount(body, name)
	return body:FindFirstChild(name) or body:FindFirstChild(name .. " Mount")
end

-- Gives a body with fifteen parts its mounts. Done once, when it is built.
function Limbs.addMounts(body)
	for name, bone in { Torso = body.UpperTorso, ["Left Arm"] = body.LeftLowerArm, ["Right Arm"] = body.RightLowerArm, ["Left Leg"] = body.LeftLowerLeg, ["Right Leg"] = body.RightLowerLeg } do
		local mount = Instance.new("Part")
		mount.Name = name .. " Mount"
		mount.Size = if name == "Torso" then vec(2, 2, 1) else vec(1, 2, 1)
		mount.Transparency = 1
		mount.CanCollide, mount.CanQuery, mount.CanTouch, mount.CastShadow, mount.Massless = false, false, false, false, true
		local offset = offsetOn(body, bone, name, name ~= "Torso")
		mount.CFrame = bone.CFrame * offset
		local weld = Instance.new("Weld")
		weld.Part0, weld.Part1, weld.C0 = bone, mount, offset
		weld.Parent = mount
		mount.Parent = body
	end
end

return Limbs
