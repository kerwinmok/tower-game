--[[
	Floor 1: the Hangar Bay. One wide hall whose whole front is open, high above the Bastion
	and the city. The way leads around it: down the landing bay on the left, through the cargo
	hold at the back, up the engine shop on the right, and out onto the launch pad in front.

	Low walls divide it, so the sky and the launch pad are in sight from everywhere. Enemies
	can be knocked out of the open side; players cannot fall.

	A plan has, all measured from the middle of the floor:
		starts         where players stand in each section, and in front of the boss
		back, exit     the doorways to the lobby, and onwards
		arena, seal    where the boss appears, and the gate before it
		spots          where enemies appear, for each section and around the boss
		landings       where someone who fell ends up, if the floor has anything to fall into
		plots          its breakable buildings: { style, floors, position, turn }
		build(floor, kit, pause, when)   puts up everything else
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BuildingStyles = require(ReplicatedStorage.Shared.BuildingStyles)
local Floors = require(ReplicatedStorage.Shared.Floors)
local Buildings = require(script.Parent.Parent.Buildings)
local Devices = require(script.Parent.Parent.Devices)
local Fixtures = require(script.Parent.Parent.Fixtures)
local Skyline = require(script.Parent.Skyline)

local styles = BuildingStyles.styles
local at, vec, rgb = CFrame.new, Vector3.new, Color3.fromRGB
local METAL, NEON, CONCRETE = Enum.Material.Metal, Enum.Material.Neon, Enum.Material.Concrete
local PAINT = Enum.Material.SmoothPlastic
local LYING = CFrame.Angles(math.pi / 2, 0, 0) -- a shape's long side along Z

local HALF, HIGH = Floors.SIZE / 2, 120
local BACK, LIP = -100, 219 -- the wall at the back, and the edge at the front
local LEFT, RIGHT, MIDDLE = -76, 100, 40 -- where the low walls stand
local LOW = 16 -- and how high they are
local MOUTH = { wide = 392, high = 100 } -- the opening in front
local HAZARD, WHITE = rgb(214, 164, 70), rgb(214, 222, 230)

local function turn(x, y, z)
	return CFrame.Angles(math.rad(x), math.rad(y or 0), math.rad(z or 0))
end

local function facing(x, z, wayX, wayZ)
	return CFrame.lookAlong(vec(x, 0, z), vec(wayX, 0, wayZ))
end

local Hangar = {
	starts = { facing(-146, -74, 0, 1), facing(-60, -30, 1, 0), facing(114, -30, 1, 0.4), facing(82, 135, -1, 0) },
	back = at(-146, 0, -92),
	exit = at(12, 0, 52),
	arena = vec(4, 0, 140),
	seal = { place = at(RIGHT, 0, 135) * turn(0, 90), wide = 36, high = 22 },
	spots = {
		{ vec(-174, 0, 30), vec(-108, 0, 34), vec(-186, 0, 104), vec(-100, 0, 118), vec(-146, 0, 176), vec(-192, 0, 176), vec(-106, 0, 186), vec(-150, 0, 66) },
		{ vec(-36, 0, -30), vec(4, 0, -30), vec(40, 0, -30), vec(80, 0, -34), vec(22, 0, 2), vec(-22, 0, -56), vec(62, 0, -54), vec(84, 0, 8) },
		{ vec(128, 0, 44), vec(184, 0, -4), vec(186, 0, 62), vec(130, 0, 112), vec(168, 0, 112), vec(190, 0, 178), vec(128, 0, 194), vec(158, 0, 84) },
		{ vec(-52, 0, 64), vec(80, 0, 62), vec(-52, 0, 200), vec(78, 0, 200) },
	},
	plots = {},
}

-- Cargo in a few different orders of colour, and quarters along the walls.
local function stack(index, x, z, turned, floors)
	local style = table.clone(styles.Cargo)
	style.shift = index % 3
	table.insert(Hangar.plots, { style, floors, vec(x, 0, z), turned })
end
for index, info in {
	{ -98, 72, 90, 2 }, { -190, 138, 0, 1 }, { -188, -18, 90, 1 }, { -108, 156, 0, 1 }, -- landing bay
	{ -46, -78, 0, 3 }, { -10, -80, 0, 2 }, { 28, -78, 0, 3 }, { 66, -80, 0, 2 }, { -44, 22, 0, 2 }, { -8, 20, 0, 3 }, { 42, 22, 0, 2 }, { 0, -56, 90, 1 }, { 50, -6, 90, 1 }, -- cargo hold
	{ 126, 78, 0, 2 }, { 196, 24, 90, 2 }, { 126, 166, 90, 1 }, { 192, 206, 0, 2 }, -- engine shop
} do
	stack(index, info[1], info[2], info[3], info[4])
end
for _, info in { { -200, 66, 90 }, { -200, 196, 90 }, { 200, 112, -90 }, { 200, 146, -90 } } do
	table.insert(Hangar.plots, { styles.Barracks, 2, vec(info[1], 0, info[2]), info[3] })
end

-- The hall ------------------------------------------------------------------------------

local function buildShell(kit)
	local info, folder, base = kit.info, kit.folder, at(kit.origin)
	local deep = LIP + 7 - BACK
	local middle = BACK + deep / 2
	Buildings.newPart("Ground", vec(HALF * 2, 6, deep), base * at(0, -3, middle), info.ground, info.skin.ground, folder)
	kit.wear(0, middle, HALF * 2 - 10, deep - 12, 1)
	Buildings.newPart("Ceiling", vec(HALF * 2, 4, deep), base * at(0, HIGH + 2, middle), kit.darker, PAINT, folder)
	kit.wall(at(0, 0, BACK), HALF * 2, HIGH)
	-- The sun only comes in through the front, so what is on its side has to stop it.
	kit.wall(at(-HALF, 0, middle) * turn(0, 90), deep, HIGH).CastShadow = true
	kit.wall(at(HALF, 0, middle) * turn(0, -90), deep, HIGH)
	for line = -3, 3 do -- trusses under the roof
		kit.trim("block", vec(5, 3, deep), at(line * 62, HIGH - 12, middle), kit.dark)
		kit.trim("block", vec(3, 9, deep), at(line * 62, HIGH - 6, middle), kit.darker)
		kit.glow(vec(1.2, 0.4, deep - 60), at(line * 62, HIGH - 13.6, middle - 10), WHITE)
	end
	for index = 0, 3 do
		kit.trim("block", vec(HALF * 2, 5, 4), at(0, HIGH - 9, BACK + 50 + index * 78), kit.dark)
	end
end

-- The open side: a frame as deep as the walls of the Spire, and a rail along the edge.
local function buildMouth(kit)
	local wide, high = MOUTH.wide, MOUTH.high
	kit.solid(vec(HALF * 2, HIGH - high, 14), at(0, (HIGH + high) / 2, LIP + 5), kit.dark, METAL)
	kit.glow(vec(wide - 20, 0.8, 0.6), at(0, high + 3, LIP - 2.2))
	for side = -1, 1, 2 do
		local x = side * (wide / 2 + 10)
		kit.solid(vec(22, high, 14), at(x, high / 2, LIP + 5), kit.dark, METAL)
		kit.trim("block", vec(3, high, 18), at(side * (wide / 2 + 0.5), high / 2, LIP + 5), kit.darker)
		kit.glow(vec(0.6, high - 16, 0.6), at(side * (wide / 2 - 1.4), high / 2, LIP - 2))
		kit.trim("block", vec(34, 6, 12), at(side * (wide / 2 - 10), high - 10, LIP + 5) * turn(0, 0, side * -45), kit.darker) -- braces in the corners
	end
	kit.trim("block", vec(wide, 0.1, 7), at(0, 0.09, LIP - 4), kit.darker, CONCRETE)
	for index = -12, 12 do
		kit.trim("block", vec(8, 0.1, 2.4), at(index * 15.4, 0.14, LIP - 4) * turn(0, 38), HAZARD, CONCRETE)
	end
	for index = -8, 8 do
		kit.trim("block", vec(0.6, 3.6, 0.6), at(index * 24, 1.8, LIP + 5), kit.darker, METAL)
	end
	for _, y in { 1.8, 3.4 } do
		kit.trim("block", vec(wide, 0.3, 0.3), at(0, y, LIP + 5), kit.darker, METAL)
	end
	kit.barrier(vec(HALF * 2, HIGH + 4, 2), at(0, HIGH / 2, LIP), "Window")
end

-- A low wall from one point to another. The air above it is closed too.
local function lowWall(kit, from, to)
	local long = (to - from).Magnitude
	local frame = CFrame.lookAt((from + to) / 2, to)
	kit.solid(vec(5, LOW, long), frame * at(0, LOW / 2, 0), kit.info.wall, METAL)
	kit.solid(vec(8, 3, long), frame * at(0, 1.5, 0), kit.darker)
	kit.trim("block", vec(7, 1.6, long), frame * at(0, LOW, 0), kit.darker)
	for side = -1, 1, 2 do
		kit.glow(vec(0.3, 0.4, long - 2), frame * at(side * 2.7, LOW - 3, 0))
	end
	local ribs = math.max(math.round(long / 22), 1)
	for index = 0, ribs do
		kit.trim("block", vec(6.4, LOW, 2.6), frame * at(0, LOW / 2, (index / ribs - 0.5) * (long - 3)), kit.dark)
	end
	kit.barrier(vec(4, HIGH - LOW, long + 6), frame * at(0, (HIGH + LOW) / 2, 0))
end

local function sign(kit, place, text, size)
	local board = kit.trim("block", vec(#text * size * 1.05 + 4, size * 2.2, 0.5), place, kit.darker, METAL)
	for side = -1, 1, 2 do
		kit.trim("block", vec(1, size * 2.8, 1), place * at(side * (#text * size * 0.525 + 2), 0, 0), kit.dark, METAL)
	end
	Fixtures.text(board, Enum.NormalId.Back, text, size, WHITE)
end

local function buildDividers(kit, when)
	-- Between the landing bay and the cargo hold
	lowWall(kit, vec(LEFT, 0, BACK), vec(LEFT, 0, -55))
	lowWall(kit, vec(LEFT, 0, -5), vec(LEFT, 0, LIP + 6))
	when(2, kit.gate(at(LEFT, 0, -30) * turn(0, 90), 40, 20))
	kit.barrier(vec(4, HIGH - 24, 52), at(LEFT, (HIGH + 24) / 2, -30))
	sign(kit, at(LEFT - 5, 22.4, -30) * turn(0, -90), "CARGO HOLD", 2.4)
	-- Between that and the engine shop
	lowWall(kit, vec(RIGHT, 0, BACK), vec(RIGHT, 0, -55))
	lowWall(kit, vec(RIGHT, 0, -5), vec(RIGHT, 0, 112))
	when(3, kit.gate(at(RIGHT, 0, -30) * turn(0, 90), 40, 20))
	kit.barrier(vec(4, HIGH - 24, 52), at(RIGHT, (HIGH + 24) / 2, -30))
	sign(kit, at(RIGHT - 5, 22.4, -30) * turn(0, -90), "ENGINE SHOP", 2.4)
	-- Around the launch pad
	lowWall(kit, vec(LEFT, 0, MIDDLE), vec(RIGHT, 0, MIDDLE))
	lowWall(kit, vec(RIGHT, 0, 158), vec(RIGHT, 0, LIP + 6))
	for side = -1, 1, 2 do
		kit.solid(vec(11, 28, 6), at(RIGHT, 14, 135 + side * 20.5), kit.darker, METAL)
		for face = -1, 1, 2 do
			kit.glow(vec(0.4, 20, 1), at(RIGHT + face * 5.6, 13, 135 + side * 20.5))
		end
	end
	kit.solid(vec(9, 6, 40), at(RIGHT, 25, 135), kit.dark, METAL)
	kit.barrier(vec(4, HIGH - 28, 50), at(RIGHT, (HIGH + 28) / 2, 135))
	sign(kit, at(RIGHT + 5.2, 25, 135) * turn(0, 90), "LAUNCH PAD", 2.4)
end

-- The sections --------------------------------------------------------------------------

-- A ship on its legs over the landing pad, its nose to the open side.
local function dropship(kit)
	local hull, trim, dark = rgb(132, 142, 152), rgb(150, 92, 58), rgb(44, 50, 58)
	local ship = at(-146, 26, 122) * turn(0, 180)
	kit.solid(vec(18, 13, 60), ship, hull).Transparency = 1
	kit.trim("octo", vec(24, 62, 15), ship * LYING, hull)
	kit.trim("octo", vec(18, 70, 9), ship * at(0, 5.6, 4) * LYING, dark)
	kit.trim("taper", vec(22, 26, 13), ship * at(0, -0.4, -43) * LYING, hull)
	kit.pane(vec(13, 5, 11), ship * at(0, 6, -36) * turn(-18), rgb(120, 190, 235))
	kit.trim("block", vec(24.4, 2, 46), ship * at(0, -2, 2), trim)
	for side = -1, 1, 2 do
		kit.trim("wedge", vec(2.4, 26, 24), ship * at(side * 23, 1, 10) * CFrame.Angles(0, 0, side * math.pi / 2) * turn(0, 180), hull)
		kit.trim("rod", vec(34, 11, 11), ship * at(side * 32, 1.5, 12) * turn(0, 90), dark)
		kit.trim("rod", vec(30, 12, 12), ship * at(side * 32, 1.5, 10) * turn(0, 90), hull)
		kit.trim("rod", vec(1, 8.6, 8.6), ship * at(side * 32, 1.5, 29.2) * turn(0, 90), kit.glowColor, NEON)
		kit.trim("block", vec(1.6, 15, 12), ship * at(side * 9, 12, 30) * turn(-24, 0, side * -14), hull)
		kit.glow(vec(0.5, 0.5, 44), ship * at(side * 12.3, 1.6, 0))
		for _, z in { -20, 18 } do -- its legs
			kit.solid(vec(2.4, 19, 2.4), ship * at(side * 10, -16.4, z) * turn(0, 0, side * -7), dark, METAL)
			kit.trim("octo", vec(7, 1.2, 7), ship * at(side * 11.2, -25.5, z), kit.darker, METAL)
		end
	end
	kit.ramp(vec(-146, 0, 64), vec(-146, 20, 98), 13)
end

local function buildLandingBay(floor, kit)
	for _, radius in { 26, 44 } do
		kit.ring(-146, 128, radius, HAZARD)
	end
	for index = 0, 4 do -- chevrons that lead to the light
		for side = -1, 1, 2 do
			kit.trim("block", vec(9, 0.1, 1.4), at(-146 + side * 3.3, 0.12, -44 + index * 22) * turn(0, side * 40), WHITE, CONCRETE)
		end
	end
	dropship(kit)
	kit.catwalk(vec(-204, 18, -84), vec(-204, 18, 40), 11)
	Devices.pad(floor, kit, vec(-172, 0, 2), vec(-203, 18.4, 14), 27)
	kit.perch(1, -204, 18, -34)
	kit.perch(1, -204, 18, 24)
	for _, spot in { { -118, 88 }, { -113, 92 }, { -176, 96 }, { -170, 168 }, { -120, 184 }, { -152, 14 } } do
		Devices.drum(floor, kit, spot[1], spot[2])
	end
	local vent = Devices.add(floor, kit, "Vent", CFrame.lookAlong(vec(-146, 26, 60), vec(0, 0, 1)), { Size = vec(136, 60, 312) })
	Devices.console(floor, kit, { vent }, at(-86, 0, 40) * turn(0, -90), "Open the bay to the wind", "Bay controls")
end

local function buildCargoHold(floor, kit)
	-- The crane: two rails under the roof. Its trolley and load are drawn by every screen.
	for side = -1, 1, 2 do
		kit.trim("block", vec(172, 3, 2.4), at(12, 78, -30 + side * 8), HAZARD, METAL)
		for index = -2, 2 do
			kit.trim("block", vec(1.4, 40, 1.4), at(12 + index * 40, 98, -30 + side * 8), kit.darker, METAL)
		end
	end
	local crane = Devices.add(floor, kit, "Crane", at(-48, 52, -30), { Rail = vec(122, 0, 0), Every = 9, Shift = 0 })
	Devices.console(floor, kit, { crane }, at(18, 0, 33) * turn(0, 180), "Drop the container", "Crane")
	kit.trim("block", vec(166, 0.08, 1), at(12, 0.1, -30), HAZARD, CONCRETE)
	kit.catwalk(vec(-70, 18, -91), vec(94, 18, -91), 11)
	Devices.pad(floor, kit, vec(90, 0, -66), vec(84, 18.4, -90), 27)
	Devices.pad(floor, kit, vec(-62, 0, 14), vec(12, 0.4, -14), 30)
	for _, x in { -52, 14, 74 } do
		kit.perch(2, x, 18, -91)
	end
	for _, spot in { { -24, -8 }, { 26, -54 }, { 30, -50 }, { 70, -10 }, { -56, -58 }, { 20, 14 } } do
		Devices.drum(floor, kit, spot[1], spot[2])
	end
end

-- The engine on its stand, with a wall at the other end of the lane that turns its fire up.
local function engine(kit)
	local hull, dark = rgb(150, 158, 166), rgb(44, 50, 58)
	local stand = at(162, 11, -80) * turn(0, 180) -- it points along -Z
	kit.solid(vec(16, 16, 28), stand, hull).Transparency = 1
	kit.trim("rod", vec(26, 19, 19), stand * turn(0, 90), hull)
	kit.trim("rod", vec(9, 21, 21), stand * at(0, 0, 8) * turn(0, 90), dark)
	kit.trim("rod", vec(5, 20.4, 20.4), stand * at(0, 0, -8) * turn(0, 90), rgb(150, 92, 58))
	kit.trim("rod", vec(3, 16, 16), stand * at(0, 0, -13) * turn(0, 90), dark)
	for index = 0, 5 do
		kit.trim("rod", vec(24, 2, 2), stand * CFrame.Angles(0, 0, index * math.pi / 3) * at(0, 10.2, 2) * turn(0, 90), dark, METAL)
	end
	for side = -1, 1, 2 do
		for _, z in { -8, 8 } do
			kit.solid(vec(3, 12, 3), stand * at(side * 9, -6, z), dark, METAL)
		end
	end
	kit.trim("block", vec(17, 0.1, 116), at(162, 0.1, -8), rgb(40, 42, 46), CONCRETE) -- scorched ground
	for side = -1, 1, 2 do
		kit.trim("block", vec(1, 0.12, 116), at(162 + side * 9, 0.12, -8), HAZARD, CONCRETE)
	end
	kit.solid(vec(30, 22, 4), at(162, 8, 58) * turn(-28), kit.darker, METAL)
	for index = -2, 2 do
		kit.trim("block", vec(1.6, 22, 5.6), at(162 + index * 6.4, 8, 58) * turn(-28), kit.dark, METAL)
	end
end

local function buildEngineShop(floor, kit)
	engine(kit)
	local jet = Devices.add(floor, kit, "Jet", CFrame.lookAlong(vec(162, 10, -66), vec(0, 0, 1)))
	Devices.console(floor, kit, { jet }, at(122, 0, -84), "Fire the test engine", "Engine")
	kit.catwalk(vec(205, 18, -84), vec(205, 18, 90), 11)
	Devices.pad(floor, kit, vec(182, 0, 78), vec(204, 18.4, 66), 27)
	for _, z in { -40, 14, 72 } do
		kit.perch(3, 205, 18, z)
	end
	-- Engines that wait for their turn, hanging from the roof.
	for index, z in { 92, 128, 164 } do
		local hook = at(152, 34 + index * 2, z)
		kit.trim("rod", vec(20, 13, 13), hook, rgb(150, 158, 166))
		kit.trim("rod", vec(6, 14.4, 14.4), hook * at(-5, 0, 0), if index == 2 then rgb(150, 92, 58) else kit.dark)
		kit.trim("rod", vec(1, 10, 10), hook * at(10, 0, 0), rgb(30, 34, 40))
		for side = -1, 1, 2 do
			kit.trim("block", vec(0.5, HIGH - 40, 0.5), hook * at(side * 7, (HIGH - 28) / 2, 0), kit.darker, METAL)
		end
	end
	for _, spot in { { 118, 38 }, { 122, 42 }, { 184, 44 }, { 146, 142 }, { 116, 114 }, { 176, 194 } } do
		Devices.drum(floor, kit, spot[1], spot[2])
	end
	local vent = Devices.add(floor, kit, "Vent", CFrame.lookAlong(vec(158, 26, 90), vec(0, 0, 1)), { Size = vec(112, 60, 256) })
	Devices.console(floor, kit, { vent }, at(110, 0, 182) * turn(0, 90), "Open the bay to the wind", "Bay controls")
end

local function buildLaunchPad(floor, kit)
	for _, radius in { 22, 48, 66 } do
		kit.ring(12, 132, radius, if radius == 48 then HAZARD else nil)
	end
	kit.drum(12, 0.06, 132, 40, 0.1, rgb(46, 48, 52), CONCRETE)
	for side = -1, 1, 2 do
		for _, z in { 74, 192 } do -- the towers that hold a ship, with lamps on top
			local x = 12 + side * 66
			kit.pillar(x, z, 7, 34)
			kit.trim("block", vec(16, 3, 4), at(x - side * 9, 30, z), kit.darker, METAL)
			kit.light(vec(x - side * 14, 27, z), 60, 1.5, rgb(255, 236, 206))
			Devices.drum(floor, kit, x - side * 12, z)
		end
	end
	Devices.pad(floor, kit, vec(-54, 0, 132), vec(12, 0.4, 132), 42)
	Devices.pad(floor, kit, vec(12, 0, 204), vec(12, 0.4, 84), 42)
end

function Hangar.build(floor, kit, pause, when)
	buildShell(kit)
	pause()
	buildMouth(kit)
	Devices.add(floor, kit, "Edge", CFrame.lookAlong(vec(0, 0, LIP + 2), vec(0, 0, 1)))
	buildDividers(kit, when)
	pause()
	buildLandingBay(floor, kit)
	pause()
	buildCargoHold(floor, kit)
	pause()
	buildEngineShop(floor, kit)
	pause()
	buildLaunchPad(floor, kit)
	for _, spot in { { -146, -50 }, { -146, 40 }, { -30, -40 }, { 56, -40 }, { 158, -40 }, { 158, 60 } } do -- the sun does not get this far
		kit.lamp(vec(spot[1], 50, spot[2]), 60, 2.6, WHITE)
	end
	if not Hangar.shutter then -- the city is on another server
		Skyline.build(kit.folder)
		return
	end
	Hangar.shutter.Parent = nil -- the doors in the front of the Spire open
	floor.onGone = function()
		Hangar.shutter.Parent = Hangar.front
	end
end

-- Outside -------------------------------------------------------------------------------

--[[
	The front of the Spire, for this floor: a wall with a hole in it, and doors that close it
	while nobody is inside. front stands at the foot of the wall, facing out along +Z.
	Returns what tells whether something would be in front of the hole.
]]
function Hangar.outside(folder, front, color, dark)
	local width, spacing = Floors.WIDTH, Floors.SPACING
	local foot = 60 -- where the floor is, from the ground outside
	local function wall(size, offset)
		Buildings.newPart("Wall", size, front * offset, color, CONCRETE, folder).CastShadow = false
	end
	wall(vec(width, foot, 4), at(0, foot / 2, 0))
	wall(vec(width, spacing - foot - MOUTH.high, 4), at(0, (spacing + foot + MOUTH.high) / 2, 0))
	for side = -1, 1, 2 do
		wall(vec((width - MOUTH.wide) / 2, MOUTH.high, 4), at(side * (width + MOUTH.wide) / 4, foot + MOUTH.high / 2, 0))
	end
	-- A lintel and a sill, so it reads from the city.
	Buildings.newPart("Lintel", vec(MOUTH.wide + 20, 8, 10), front * at(0, foot + MOUTH.high + 4, 3), dark, CONCRETE, folder).CastShadow = false
	Buildings.newPart("Sill", vec(MOUTH.wide + 20, 6, 12), front * at(0, foot - 5, 4), dark, CONCRETE, folder).CastShadow = false

	local shutter = Instance.new("Folder")
	shutter.Name = "HangarDoors"
	local leaf = MOUTH.wide / 6
	for index = 0, 5 do
		local x = (index + 0.5) * leaf - MOUTH.wide / 2
		Buildings.newPart("Door", vec(leaf - 1, MOUTH.high, 3), front * at(x, foot + MOUTH.high / 2, -1), rgb(92, 104, 120), METAL, shutter).CastShadow = false
		for row = 0, 2 do
			Buildings.newPart("DoorRib", vec(leaf - 1, 4, 5), front * at(x, foot + 18 + row * 32, -0.6), rgb(58, 66, 78), METAL, shutter).CastShadow = false
		end
	end
	shutter.Parent = folder
	Hangar.shutter, Hangar.front = shutter, folder
	return function(x, y, halfWide, halfHigh)
		return math.abs(x) - halfWide < MOUTH.wide / 2 + 4 and y + halfHigh > foot - 8 and y - halfHigh < foot + MOUTH.high + 8
	end
end

return Hangar
