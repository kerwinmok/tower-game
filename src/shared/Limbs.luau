--[[
	Finds what carries a piece of armor. The models are made for the six limbs of an R6
	body. The game only uses those today, but the same pieces also fit an R15 body: there
	each one goes on the single bone it covers, lined up with the shoulder or with the
	sole, so it never stretches or tears when an elbow or a knee bends.
]]

local Limbs = {}

local HALF = 1 -- from the middle of an R6 limb to its end
local FOOT = 0.3 -- an R15 hand or foot below the bone above it

-- A shoulder plate hangs from the top of its bone, a gauntlet or boot from the bottom.
local TOP = { Torso = "UpperTorso", ["Left Arm"] = "LeftUpperArm", ["Right Arm"] = "RightUpperArm", ["Left Leg"] = "LeftUpperLeg", ["Right Leg"] = "RightUpperLeg" }
local BOTTOM = { ["Left Arm"] = "LeftLowerArm", ["Right Arm"] = "RightLowerArm", ["Left Leg"] = "LeftLowerLeg", ["Right Leg"] = "RightLowerLeg" }

-- The part of the body for a limb's name, and where the middle of the R6 limb is on it.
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
	local half = bone.Size.Y / 2
	return bone, CFrame.new(0, if isLow then HALF - FOOT - half else half - HALF, 0)
end

return Limbs
