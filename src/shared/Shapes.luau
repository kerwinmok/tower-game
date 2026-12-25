--[[
	A few chamfered shapes, made once from plain blocks and then copied at any size. Armor,
	weapons, enemies and rooms are all put together from these and from normal parts.

		octo    a block with its four long edges cut off, standing along Y
		taper   the same, but narrower at the bottom
]]

local GeometryService = game:GetService("GeometryService")

local vec = Vector3.new
local OPTIONS = { CollisionFidelity = Enum.CollisionFidelity.Box, RenderFidelity = Enum.RenderFidelity.Precise, SplitApart = false }
local BASE = 4 -- they are cut at this size, since very small cuts are not exact
local EDGE = 1.17 -- how far the cut edges are from the middle, where 1.41 is a sharp corner
local NARROW = 0.72 -- the bottom of a taper, compared with its top
local AWAY = CFrame.new(0, -400, 0)

local Shapes = {}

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
	finish("octo", octo)
	finish("taper", taper)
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
