--[[
	What each kind of tree is made of. The server plants them with this, and every screen
	makes its own copy of what falls when one is cut.

	A tree is a trunk and a few pieces on it, measured from its foot at its usual size. All
	pieces are copies of a few shapes, so a whole forest is cheap to draw.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shapes = require(ReplicatedStorage.Shared.Shapes)

local vec, at = Vector3.new, CFrame.new
local LEAVES, BARK = Enum.Material.LeafyGrass, Enum.Material.Wood
local BLACK = Color3.new()

local TreeKit = {}

local function turn(x, y, z)
	return CFrame.Angles(math.rad(x), math.rad(y), math.rad(z))
end

--[[
	trunk     how thick and how high it is
	pieces    { shape, size, where, how much darker than its leaves, or "bark" }
	tough     how many plain punches of someone at the floor's level it takes
]]
TreeKit.kinds = {
	Broad = {
		trunk = vec(2.2, 13, 2.2), bark = Color3.fromRGB(96, 78, 62), tough = 3, tall = 24,
		pieces = {
			{ "stone", vec(15, 11, 14), at(0.6, 17, 0) * turn(8, 20, 6), 0.1 },
			{ "stone", vec(11, 9, 11), at(-5, 13.6, 2.6) * turn(-12, 80, 10), 0.26 },
			{ "stone", vec(9.5, 8, 10), at(4.6, 13.2, -4) * turn(14, 140, -8), 0.2 },
			{ "octo", vec(0.9, 6, 0.9), at(-2.2, 10.6, 1.1) * turn(12, 0, 38), "bark" },
		},
	},
	Pine = {
		trunk = vec(1.8, 12, 1.8), bark = Color3.fromRGB(82, 68, 58), tough = 2.5, tall = 33,
		pieces = {
			{ "cone", vec(14, 11, 14), at(0, 12.5, 0) * turn(0, 10, 0), 0.28 },
			{ "cone", vec(11.4, 10.5, 11.4), at(0, 18.5, 0) * turn(0, 52, 0), 0.16 },
			{ "cone", vec(8.4, 9.5, 8.4), at(0, 24, 0) * turn(0, 84, 0), 0.06 },
			{ "cone", vec(5, 7.5, 5), at(0, 29, 0) * turn(0, 30, 0), 0 },
		},
	},
	Giant = {
		trunk = vec(6.4, 34, 6.4), bark = Color3.fromRGB(88, 76, 66), tough = 9, tall = 62,
		pieces = {
			{ "stone", vec(36, 22, 34), at(0, 48, 0) * turn(6, 0, 4), 0.12 },
			{ "stone", vec(24, 16, 26), at(-14, 38, 6) * turn(-10, 60, 8), 0.28 },
			{ "stone", vec(24, 15, 22), at(13, 37, -7) * turn(9, 120, -12), 0.22 },
			{ "octo", vec(2.4, 18, 2.4), at(-6, 29, 2.4) * turn(9, 0, 40), "bark" },
			{ "octo", vec(2.2, 17, 2.2), at(6, 28, -3) * turn(-14, 0, -42), "bark" },
		},
	},
	Dead = {
		trunk = vec(1.7, 15, 1.7), bark = Color3.fromRGB(66, 60, 58), tough = 1.6, tall = 21,
		pieces = {
			{ "spike", vec(1.4, 9, 1.4), at(0.3, 18, 0) * turn(4, 0, -7), "bark" },
			{ "spike", vec(0.9, 7.5, 0.9), at(-2.4, 12.4, 0.6) * turn(10, 0, 46), "bark" },
			{ "spike", vec(0.8, 6.4, 0.8), at(2, 10, -1) * turn(-24, 0, -50), "bark" },
		},
	},
}
TreeKit.ORDER = { "Broad", "Pine", "Giant", "Dead" }

-- The slanted end of a cut trunk: its angle, how high that shape is for a trunk 1 stud
-- thick, and how much of it is under the middle of the cut.
TreeKit.CUT, TreeKit.SLANT, TreeKit.UNDER = Shapes.CUT, Shapes.SLANT, 0.5

local function paint(kind, leaves, shade)
	return if shade == "bark" then kind.bark else leaves:Lerp(BLACK, shade)
end

-- A tree standing at frame. Returns the trunk and the list of the other pieces.
function TreeKit.make(name, frame, scale, leaves, parent)
	local kind = TreeKit.kinds[name]
	local size = kind.trunk * scale
	local trunk = Shapes.part("octo", size, { Name = "Trunk", CFrame = frame * at(0, size.Y / 2, 0), Color = kind.bark, Material = BARK, Parent = parent })
	local pieces = {}
	for index, piece in kind.pieces do
		local isBark = piece[4] == "bark"
		pieces[index] = Shapes.part(piece[1], piece[2] * scale, {
			Name = if isBark then "Branch" else "Leaves", CFrame = frame * (piece[3].Rotation + piece[3].Position * scale),
			Color = paint(kind, leaves, piece[4]), Material = if isBark then BARK else LEAVES, Parent = parent,
		})
	end
	return trunk, pieces
end

--[[
	The end of a trunk that was cut at a slant. middle is the middle of the cut, with the way
	it slopes down along its LookVector; isUpper is for the part that falls.
]]
function TreeKit.cutEnd(name, middle, scale, isUpper, parent)
	local kind = TreeKit.kinds[name]
	local thick = kind.trunk.X * scale
	local tall = thick * TreeKit.SLANT
	local offset = at(0, tall / 2 - thick * TreeKit.UNDER, 0)
	return Shapes.part("slant", vec(thick, tall, thick), {
		Name = "Cut", CFrame = middle * (if isUpper then CFrame.Angles(math.pi, 0, 0) else CFrame.identity) * offset,
		Color = kind.bark, Material = BARK, Parent = parent,
	})
end

return TreeKit
