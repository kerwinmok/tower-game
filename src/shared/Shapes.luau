--[[
	A few chamfered shapes, made once from plain blocks and then copied at any size. Armor,
	weapons, enemies and rooms are all put together from these and from normal parts.

		octo    a block with its four long edges cut off, standing along Y
		taper   the same, but narrower at the bottom
		spike   a splinter of rock standing along Y, that comes to a point away from the middle
		stone   a rough boulder with flat faces all around
		cone    a pyramid along Y with its edges cut off, as for a fir tree
		slant   the lower half of an octo that was cut through at an angle
]]

local GeometryService = game:GetService("GeometryService")

local vec = Vector3.new
local OPTIONS = { CollisionFidelity = Enum.CollisionFidelity.Box, RenderFidelity = Enum.RenderFidelity.Precise, SplitApart = false }
local BASE = 4 -- they are cut at this size, since very small cuts are not exact
local EDGE = 1.17 -- how far the cut edges are from the middle, where 1.41 is a sharp corner
local NARROW = 0.72 -- the bottom of a taper, compared with its top
-- How high up each side of a spike breaks off, how much it narrows, and where its point is.
local SPIKE = { breaks = { 0.3, 0.12, 0.44, 0.2 }, narrows = 0.12, point = vec(0.1, 0, -0.07) }
-- The blocks that a boulder is what is left of: how they are turned, and their size.
local STONE = {
	{ turn = vec(38, 24, 12), size = vec(0.98, 0.9, 1.02) },
	{ turn = vec(-29, 52, 40), size = vec(1.04, 0.96, 0.9) },
	{ turn = vec(14, -33, 61), size = vec(0.94, 1.03, 0.98) },
	{ turn = vec(63, 71, -18), size = vec(1.02, 0.95, 1) },
}
local CONE = math.atan2(0.47, 1) -- how far the sides of a cone lean in
local CUT = math.rad(26) -- the angle a slant is cut at
local AWAY = CFrame.new(0, -400, 0)

local Shapes = {
	CUT = CUT,
	SLANT = 0.5 + math.tan(CUT) / 2, -- how high a slant is, for one that is 1 stud wide
}

local made = {}
local isMaking = false

local function block(size, turn)
	local part = Instance.new("Part")
	part.Size, part.CFrame, part.Anchored = size, AWAY * (turn or CFrame.identity), true
	return part
end

local function finish(name, part)
	part.Name, part.UsePartColor, part.Anchored = name, true, true
	part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = false, false, false, false
	made[name] = part
end

local function make()
	local around = block(vec(BASE * EDGE, BASE, BASE * EDGE), CFrame.Angles(0, math.pi / 4, 0))
	local octo = GeometryService:IntersectAsync(block(Vector3.one * BASE), { around }, OPTIONS)[1]
	-- Each side of a taper leans in by the same angle, around its top edge.
	local lean = math.atan2(BASE * (1 - NARROW) / 2, BASE)
	local cuts = {}
	for side = 0, 3 do
		local out = CFrame.Angles(0, side * math.pi / 2, 0)
		cuts[side + 1] = block(vec(BASE * 3, BASE * 3, BASE), out * CFrame.new(0, BASE / 2, BASE / 2) * CFrame.Angles(lean, 0, 0) * CFrame.new(0, -BASE / 2, BASE / 2))
	end
	local taper = GeometryService:SubtractAsync(octo, cuts, OPTIONS)[1]
	-- A spike leans in a little up to where it breaks off, at another height on each side,
	-- and from there steeply to its point.
	local shards = {}
	local slant = math.atan2(BASE * SPIKE.narrows, BASE)
	for side, breaks in SPIKE.breaks do
		local turn = CFrame.Angles(0, (side - 1) * math.pi / 2, 0)
		local height = BASE * (breaks - 0.5)
		local reach = BASE / 2 - BASE * SPIKE.narrows * breaks
		local point = turn:VectorToObjectSpace(SPIKE.point * BASE).Z
		local steep = math.atan2(reach - point, BASE / 2 - height)
		for _, plane in { { -BASE / 2, BASE / 2, slant }, { height, reach, steep } } do
			table.insert(shards, block(vec(BASE * 3, BASE * 5, BASE), turn * CFrame.new(0, plane[1], plane[2]) * CFrame.Angles(-plane[3], 0, 0) * CFrame.new(0, 0, BASE / 2)))
		end
	end
	local spike = GeometryService:SubtractAsync(octo, shards, OPTIONS)[1]
	local stone = block(Vector3.one * BASE)
	for _, info in STONE do -- one after the other, since what is left has to be inside them all
		local turn = CFrame.Angles(math.rad(info.turn.X), math.rad(info.turn.Y), math.rad(info.turn.Z))
		stone = GeometryService:IntersectAsync(stone, { block(info.size * BASE, turn) }, OPTIONS)[1]
	end
	local sides = {}
	for side = 0, 3 do
		sides[side + 1] = block(vec(BASE * 3, BASE * 5, BASE), CFrame.Angles(0, side * math.pi / 2, 0) * CFrame.new(0, -BASE / 2, BASE / 2) * CFrame.Angles(-CONE, 0, 0) * CFrame.new(0, 0, BASE / 2))
	end
	local cone = GeometryService:SubtractAsync(octo, sides, OPTIONS)[1]
	-- Slopes down along its LookVector.
	local slant = GeometryService:SubtractAsync(octo, { block(Vector3.one * BASE * 4, CFrame.Angles(-CUT, 0, 0) * CFrame.new(0, BASE * 2, 0)) }, OPTIONS)[1]
	finish("cone", cone)
	finish("slant", slant)
	finish("stone", stone)
	finish("octo", octo)
	finish("taper", taper)
	finish("spike", spike)
end

-- Makes the shapes, if that has not happened yet. Waits until they are there.
function Shapes.load()
	if not isMaking then
		isMaking = true
		local ok, problem = pcall(make)
		if not ok then
			warn("[Shapes] " .. tostring(problem))
		end
		made.isDone = true
	end
	while not made.isDone do
		task.wait()
	end
end

--[[
	A new part. shape is one of the above, or "block", "ball", "rod" (a cylinder along X) or
	"wedge". Plain blocks stand in for a shape that could not be made.
]]
function Shapes.part(shape, size, properties)
	local part
	if made[shape] then
		part = made[shape]:Clone()
	elseif shape == "wedge" then
		part = Instance.new("WedgePart")
	else
		part = Instance.new("Part")
		if shape == "ball" then
			part.Shape = Enum.PartType.Ball
		elseif shape == "rod" then
			part.Shape = Enum.PartType.Cylinder
		end
	end
	part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow, part.Anchored = false, false, false, false, true
	part.Size = size
	for name, value in properties or {} do
		part[name] = value
	end
	return part
end

return Shapes
