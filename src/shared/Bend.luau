--[[
	Gives the poses in R6Poses elbows, knees, wrists, ankles and a waist.

	Players have an R15 body with square limbs. The poses only say where the chest and the
	ends of the limbs go, so this works out the rest: each hand and foot is put where its
	pose wants it, and the elbow or knee folds as much as that takes. A limb that is thrown
	further than it is long comes off the body, as it always did.

	Joints are found by their class and their parts, never by name. Roblox makes them
	AnimationConstraints; the bare body in server/SquareBody has the same.
]]

local vec = Vector3.new

local Bend = {}
Bend.__index = Bend

-- The six limbs the poses are drawn for: where each turns on the chest, and where its middle
-- is from there. In studs, on a body 5 studs tall.
local ARMS = {
	{ limb = "rightArm", side = 1, upper = "RightUpperArm", lower = "RightLowerArm", tip = "RightHand" },
	{ limb = "leftArm", side = -1, upper = "LeftUpperArm", lower = "LeftLowerArm", tip = "LeftHand" },
}
local LEGS = {
	{ limb = "rightLeg", side = 1, upper = "RightUpperLeg", lower = "RightLowerLeg", tip = "RightFoot" },
	{ limb = "leftLeg", side = -1, upper = "LeftUpperLeg", lower = "LeftLowerLeg", tip = "LeftFoot" },
}
local SOLE = -3 -- how far below the middle of the chest the poses have the ground
local HIPS = 0.62 -- how much of a lean or twist reaches the hips; the waist bends for the rest
local WRIST = 0.4 -- how much of the way a hand turns towards how its pose holds the arm
local FLAT_FOOT = 0.65 -- how much of a leg's slant its foot does not follow

local function between(from, to, share)
	return from:Lerp(to, share)
end

-- A bone from one point to another. right is which way its side should face.
local function bone(top, bottom, right)
	local up = (top - bottom).Unit
	local side = right - up * right:Dot(up)
	side = if side.Magnitude > 1e-3 then side.Unit else up:Cross(Vector3.zAxis).Unit
	return CFrame.fromMatrix(Vector3.zero, side, up)
end

-- Folds a limb of two bones so that it goes from one point to another, with the middle joint
-- pushed out towards pole. Returns where it starts, where it folds, and where it ends.
local function fold(from, to, upper, lower, pole)
	local along = to - from
	local far = along.Magnitude
	local way = if far > 1e-3 then along / far else -Vector3.yAxis
	local most, least = (upper + lower) * 0.9995, math.abs(upper - lower) + 0.12
	if far > most then
		from += way * (far - most)
		far = most
	elseif far < least then
		far = least
	end
	local share = (upper * upper + far * far - lower * lower) / (2 * upper * far)
	local out = pole - way * pole:Dot(way)
	out = if out.Magnitude > 1e-3 then out.Unit else way:Cross(Vector3.xAxis).Unit
	local middle = from + way * (share * upper) + out * (math.sqrt(math.max(1 - share * share, 0)) * upper)
	return from, middle, from + way * far
end

-- Measures a body. Returns nil if it has no elbows to bend.
function Bend.new(model)
	if not model:FindFirstChild("UpperTorso") then
		return nil
	end
	local self = setmetatable({ joints = {}, by = {}, frames = {} }, Bend)
	for _, item in model:GetDescendants() do
		local entry
		if item:IsA("AnimationConstraint") and item.Attachment0 and item.Attachment1 then
			entry = { from = item.Attachment0.Parent.Name, to = item.Attachment1.Parent.Name, c0 = item.Attachment0.CFrame, c1 = item.Attachment1.CFrame }
		elseif item:IsA("Motor6D") and item.Part0 and item.Part1 and item.Part1.Parent == model then
			entry = { from = item.Part0.Name, to = item.Part1.Name, c0 = item.C0, c1 = item.C1 }
		end
		if entry then
			entry.joint, entry.before = item, entry.c0:Inverse()
			self.by[entry.to] = entry
			table.insert(self.joints, entry)
		end
	end
	for _, name in { "LowerTorso", "UpperTorso", "Head", "RightHand", "LeftHand", "RightFoot", "LeftFoot" } do
		if not self.by[name] then
			return nil -- not all here yet
		end
	end

	local by = self.by
	local foot = model.RightFoot
	self.scale = model:GetScale()
	self.waist = by.UpperTorso.c1.Position -- from the middle of the chest's own part
	self.chest = by.LowerTorso.c0.Position - by.LowerTorso.c1.Position + by.UpperTorso.c0.Position - by.UpperTorso.c1.Position -- at rest, from the root
	self.ankle = foot.Size.Y / 2 + by.RightFoot.c1.Position.Y -- above the ground
	local hip = by.LowerTorso.c0.Position - by.LowerTorso.c1.Position + by.RightUpperLeg.c0.Position
	local thigh = by.RightUpperLeg.c1.Position.Y - by.RightLowerLeg.c0.Position.Y
	local shin = by.RightLowerLeg.c1.Position.Y - by.RightFoot.c0.Position.Y
	self.leg = { thigh, shin }
	self.lift = hip.Y - thigh - shin - self.ankle - SOLE * self.scale -- its own ground, from the poses'
	self.arm = { by.RightUpperArm.c1.Position.Y - by.RightLowerArm.c0.Position.Y, by.RightLowerArm.c1.Position.Y - by.RightHand.c0.Position.Y }
	self.shoulder = self.chest.Y + by.RightUpperArm.c0.Position.Y
	return self
end

-- Puts the parts of one limb between three points.
function Bend:lay(info, start, middle, finish, right, tipTurn)
	local by, frames = self.by, self.frames
	local upper, lower = bone(start, middle, right), bone(middle, finish, right)
	-- The upper bone's joint is at its inner edge; its middle line is what was worked out.
	frames[info.upper] = upper + start - upper:VectorToWorldSpace(vec(0, by[info.upper].c1.Position.Y, 0))
	frames[info.lower] = lower + middle - lower:VectorToWorldSpace(by[info.lower].c1.Position)
	local tip = tipTurn(lower)
	frames[info.tip] = tip + finish - tip:VectorToWorldSpace(by[info.tip].c1.Position)
end

--[[
	Where every part is, seen from the root. torso and limbs are as R6Animator works them out:
	how the chest and each limb are moved from where they rest. bends says how far each arm
	folds by itself, as a share of its length. Returns { [part name] = frame }.
]]
function Bend:solve(torso, limbs, bends)
	local by, frames, scale = self.by, self.frames, self.scale
	local waist = torso * (self.chest + self.waist)
	local hips = CFrame.identity:Lerp(torso.Rotation, HIPS)
	local lower = hips + waist - hips:VectorToWorldSpace(by.UpperTorso.c0.Position)
	frames.LowerTorso = lower
	frames.UpperTorso = torso * CFrame.new(self.chest)
	frames.Head = frames.UpperTorso * by.Head.c0 * limbs.head * by.Head.c1:Inverse()

	for _, info in ARMS do
		local frame = limbs[info.limb]
		local pivot, middle = CFrame.new(vec(info.side, 0.5, 0) * scale), CFrame.new(vec(info.side * 0.5, -0.5, 0) * scale)
		local limb = torso * pivot * frame * middle
		local start = (torso * pivot * frame.Rotation * middle) * vec(0, self.shoulder, 0)
		local hand = limb * vec(0, self.shoulder - self.arm[1] - self.arm[2], 0)
		hand = between(hand, start, bends[info.limb] or 0)
		local a, b, c = fold(start, hand, self.arm[1], self.arm[2], -limb.LookVector)
		self:lay(info, a, b, c, limb.RightVector, function(lowerArm)
			return lowerArm:Lerp(limb.Rotation, WRIST)
		end)
	end

	for _, info in LEGS do
		local limb = torso * CFrame.new(vec(info.side, -1, 0) * scale) * limbs[info.limb] * CFrame.new(vec(-info.side * 0.5, -1, 0) * scale)
		local look = limb.LookVector * vec(1, 0, 1)
		local level = if look.Magnitude > 0.2 then CFrame.lookAlong(Vector3.zero, look) else limb.Rotation
		local foot = limb.Rotation:Lerp(level, FLAT_FOOT)
		local sole = limb * vec(0, -scale, 0) + vec(0, self.lift, 0)
		local start = lower * vec(by[info.upper].c0.Position.X, by[info.upper].c0.Position.Y, 0)
		local a, b, c = fold(start, sole + foot.UpVector * self.ankle, self.leg[1], self.leg[2], limb.LookVector)
		self:lay(info, a, b, c, limb.RightVector, function()
			return foot
		end)
	end
	return frames
end

-- Moves the body itself.
function Bend:apply(torso, limbs, bends)
	local frames = self:solve(torso, limbs, bends)
	for _, entry in self.joints do
		local to = frames[entry.to]
		local from = if entry.from == "HumanoidRootPart" then CFrame.identity else frames[entry.from]
		if to and from then
			entry.joint.Transform = entry.before * from:ToObjectSpace(to) * entry.c1
		end
	end
end

return Bend
