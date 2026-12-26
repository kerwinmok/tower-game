--[[
	Floor 2: the Foundry. Islands of slag and iron in a lake of molten metal, with a round
	trip between them: over the slag yard in the south, under the presses in the east, along
	the casting line in the north, and back to the middle, where the great crucible hangs.

	The bridges to the next islands come out once a section is done. Players who fall in are
	thrown back to the nearest island; enemies sink. See Hangar for what a plan has.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BuildingStyles = require(ReplicatedStorage.Shared.BuildingStyles)
local Floors = require(ReplicatedStorage.Shared.Floors)
local Devices = require(script.Parent.Parent.Devices)

local styles = BuildingStyles.styles
local at, vec, rgb = CFrame.new, Vector3.new, Color3.fromRGB
local METAL, NEON, CONCRETE = Enum.Material.Metal, Enum.Material.Neon, Enum.Material.Concrete
local BASALT = Enum.Material.Basalt

local HALF, HIGH = Floors.SIZE / 2, 130
local LAVA = -10 -- how high the metal stands
local THICK = 18 -- of an island
local WAY = 16 -- how wide a bridge is
local MOLTEN, HOT = rgb(206, 84, 24), rgb(236, 132, 48)
local HAZARD = rgb(214, 164, 70)

local function turn(x, y, z)
	return CFrame.Angles(math.rad(x), math.rad(y or 0), math.rad(z or 0))
end

local function facing(x, z, wayX, wayZ)
	return CFrame.lookAlong(vec(x, 0, z), vec(wayX, 0, wayZ))
end

local Foundry = {
	starts = { facing(-176, 146, 1, 0), facing(120, 142, 1, -0.4), facing(140, -100, -0.4, -1), facing(-40, 0, 1, 0) },
	back = at(-188, 0, 146) * turn(0, 90),
	exit = at(46, 0, 0) * turn(0, -90),
	arena = vec(14, 0, 0),
	seal = { place = at(-78, 0, 0) * turn(0, 90), wide = 26, high = 24 },
	spots = {
		{ vec(-124, 0, 158), vec(-92, 0, 146), vec(-84, 0, 176), vec(-128, 0, 116), vec(-16, 0, 150), vec(14, 0, 132), vec(34, 0, 156), vec(12, 0, 112) },
		{ vec(110, 0, 112), vec(140, 0, 116), vec(176, 0, 118), vec(136, 0, 150), vec(108, 0, 0), vec(146, 0, -4), vec(184, 0, 6), vec(146, 0, 36), vec(146, 0, -44) },
		{ vec(120, 0, -120), vec(164, 0, -128), vec(136, 0, -160), vec(34, 0, -122), vec(-36, 0, -122), vec(0, 0, -152), vec(-112, 0, -118), vec(-162, 0, -130), vec(-140, 0, -156), vec(-140, 0, 10) },
		{ vec(-40, 0, 40), vec(40, 0, 40), vec(40, 0, -40), vec(-40, 0, -40) },
	},
	landings = {
		{ section = 1, at = vec(-130, 0, 146) }, { section = 1, at = vec(10, 0, 146) },
		{ section = 2, at = vec(136, 0, 126) }, { section = 2, at = vec(186, 0, -4) }, { section = 2, at = vec(106, 0, -4) },
		{ section = 3, at = vec(140, 0, -130) }, { section = 3, at = vec(0, 0, -118) }, { section = 3, at = vec(-140, 0, -124) }, { section = 3, at = vec(-140, 0, 0) },
		{ section = 4, at = vec(0, 0, 34) }, { section = 4, at = vec(0, 0, -34) },
	},
	plots = {
		{ styles.Smelter, 2, vec(-152, 0, 184) }, { styles.Mill, 2, vec(-100, 0, 116) }, { styles.Mill, 3, vec(12, 0, 184) }, -- slag yard
		{ styles.Smelter, 3, vec(174, 0, 182) }, { styles.Mill, 2, vec(104, 0, 182) }, { styles.Mill, 1, vec(180, 0, 96) }, -- rolling mill
		{ styles.Smelter, 3, vec(176, 0, -186), 180 }, { styles.Mill, 2, vec(102, 0, -186), 180 }, -- casting line
		{ styles.Mill, 2, vec(0, 0, -186), 180 }, { styles.Smelter, 3, vec(-170, 0, -182), 180 }, { styles.Mill, 3, vec(-108, 0, -184), 180 },
	},
}

-- Where the islands are: x, z, wide, deep.
local ISLANDS = {
	{ -130, 150, 130, 100 }, { 10, 150, 90, 96 }, { 140, 140, 110, 120 }, { 146, -4, 100, 100 },
	{ 140, -144, 112, 120 }, { 0, -150, 110, 100 }, { -140, -140, 110, 120 }, { -140, 0, 90, 70 }, { 0, 0, 120, 120 },
}

-- The hall ------------------------------------------------------------------------------

-- Metal that runs down a wall into the lake, out of a spout. face is like that of a wall.
local function lavafall(kit, face, wide, from)
	local tall = from - LAVA
	kit.trim("block", vec(wide, tall, 1.6), face * at(0, LAVA + tall / 2, 6.6), MOLTEN, NEON)
	kit.trim("block", vec(wide * 0.5, tall, 1.6), face * at(0, LAVA + tall / 2, 7), HOT, NEON)
	kit.trim("block", vec(wide + 5, 5, 11), face * at(0, from + 1, 4), kit.darker, METAL)
	for side = -1, 1, 2 do
		kit.trim("block", vec(3, tall + 8, 9), face * at(side * (wide / 2 + 1.5), LAVA + tall / 2 + 4, 3.6), kit.darker, BASALT)
	end
	kit.light((face * at(0, LAVA + 22, 18)).Position, 60, 2.4, MOLTEN)
end

local function buildHall(kit)
	local info = kit.info
	-- Its surface is see-through, with the glow underneath, and crust drifts on top.
	local lake = kit.solid(vec(HALF * 2, 6, HALF * 2), at(0, LAVA - 3, 0), rgb(110, 84, 70), Enum.Material.CrackedLava)
	lake.Name, lake.CastShadow, lake.Transparency = "Lava", false, 0.34
	kit.trim("block", vec(HALF * 2, 5, HALF * 2), at(0, LAVA - 3.2, 0), rgb(214, 88, 20), NEON)
	local random = Random.new(7)
	for _ = 1, 90 do
		local size = random:NextNumber(5, 17)
		local spot = vec(random:NextNumber(-HALF, HALF), LAVA, random:NextNumber(-HALF, HALF))
		kit.trim("octo", vec(size, 0.9, size * random:NextNumber(0.6, 1.1)), at(spot) * turn(0, random:NextNumber(0, 180)), rgb(46, 36, 34), BASALT)
	end
	local pit = kit.raised(LAVA)
	local deep = HIGH - LAVA
	for side = 0, 3 do
		local face = turn(0, side * 90) * at(0, 0, -HALF)
		pit.wall(face, HALF * 2, deep)
	end
	kit.solid(vec(HALF * 2, 4, HALF * 2), at(0, HIGH + 2, 0), kit.darker, BASALT).CastShadow = false
	for line = -3, 3 do
		kit.trim("block", vec(5, 8, HALF * 2), at(line * 62, HIGH - 4, 0), kit.darker, METAL)
		kit.trim("block", vec(HALF * 2, 5, 4), at(0, HIGH - 10, line * 62), kit.dark, METAL)
	end
	for _, fall in { { 0, -96, 16, 74 }, { 0, 70, 12, 96 }, { 90, 70, 16, 84 }, { 180, -84, 14, 92 }, { 180, 78, 18, 70 }, { 270, -72, 16, 88 }, { 270, 96, 12, 66 } } do
		lavafall(kit, turn(0, fall[1]) * at(fall[2], 0, -HALF), fall[3], fall[4])
	end
	for _, spot in { { -65, 70 }, { 62, 84 }, { 72, -70 }, { -66, -76 }, { 72, 158 }, { 206, 62 }, { -72, -206 }, { -206, 74 }, { -206, -58 }, { -72, 48 } } do
		kit.light(vec(spot[1], LAVA + 6, spot[2]), 60, 1.7, MOLTEN)
	end
	-- Smoke stacks and rock that stand in the lake
	for index, spot in { { 202, 34 }, { -204, 60 }, { -62, 206 }, { 66, 206 }, { 70, -206 }, { -204, -62 }, { 74, 42 }, { -70, -62 }, { 70, -50 }, { -62, 66 } } do
		local tall = 16 + index * 7 % 18
		kit.trim("taper", vec(15, tall, 13), at(spot[1], LAVA + tall / 2 - 6, spot[2]) * turn(180, index * 47, index % 3 * 6), info.ground:Lerp(Color3.new(), 0.5), BASALT)
		kit.trim("octo", vec(9, tall * 0.6, 8), at(spot[1] + 6, LAVA + tall * 0.2, spot[2] + 5) * turn(8, index * 31, 10), info.ground:Lerp(Color3.new(), 0.6), BASALT)
	end
end

-- An iron post out in the metal, where marksmen stand.
local function watchpost(kit, section, x, z)
	kit.drum(x, 2, z, 6, 26, kit.darker, METAL, true)
	kit.solid(vec(13, 1.4, 13), at(x, 14.4, z), kit.dark, Enum.Material.DiamondPlate)
	for side = 0, 3 do
		local edge = at(x, 15, z) * turn(0, side * 90) * at(0, 0, 6.3)
		kit.trim("block", vec(13, 0.4, 0.4), edge * at(0, 3, 0), kit.darker, METAL)
		kit.trim("block", vec(0.5, 3, 0.5), edge * at(6, 1.5, 0), kit.darker, METAL)
		kit.trim("block", vec(1.4, 13, 1.4), at(x, 8, z) * turn(0, side * 90 + 45) * at(0, 0, 4.4) * turn(18), kit.darker, METAL)
	end
	kit.glow(vec(4, 0.3, 4), at(x, 13.5, z))
	kit.perch(section, x, 15.1, z)
end

local function pile(kit, x, z, size, seed) -- slag, still hot inside
	local stone = kit.info.ground:Lerp(Color3.new(), 0.45)
	kit.solid(vec(size, size * 0.42, size * 0.9), at(x, size * 0.16, z) * turn(6, seed * 40, 5), stone, BASALT)
	for index = 0, 2 do
		local angle = seed + index * 2.1
		kit.trim("octo", vec(size * 0.6, size * 0.4, size * 0.5), at(x + math.cos(angle) * size * 0.4, size * 0.1, z + math.sin(angle) * size * 0.4) * turn(14, index * 70, 12), stone, BASALT)
	end
	kit.trim("block", vec(size * 0.5, 0.4, size * 0.16), at(x, size * 0.37, z) * turn(6, seed * 40 + 25, 5), MOLTEN, NEON)
end

-- The sections --------------------------------------------------------------------------

local function buildSlagYard(floor, kit)
	pile(kit, -76, 190, 15, 1)
	pile(kit, -184, 112, 13, 2)
	pile(kit, 46, 110, 12, 3)
	pile(kit, -24, 190, 13, 4)
	for _, spot in { { -140, 128 }, { -136, 124 }, { -110, 168 }, { 30, 176 }, { -22, 114 } } do
		Devices.drum(floor, kit, spot[1], spot[2])
	end
	Devices.pad(floor, kit, vec(-74, 0, 118), vec(-22, 0.4, 126), 24)
	watchpost(kit, 1, -50, 112)
	watchpost(kit, 1, -50, 196)
	-- Ladles on a rail overhead
	kit.trim("block", vec(250, 3, 3), at(-64, 62, 150), kit.darker, METAL)
	for index = 0, 3 do
		local x = -170 + index * 66
		kit.trim("taper", vec(15, 15, 15), at(x, 42, 150), kit.dark, METAL)
		kit.trim("octo", vec(13, 0.6, 13), at(x, 49.6, 150), MOLTEN, NEON)
		for side = -1, 1, 2 do
			kit.trim("block", vec(0.8, 14, 0.8), at(x + side * 7, 55, 150), kit.darker, METAL)
		end
	end
end

-- Two belts that run under two presses each.
local function buildRollingMill(floor, kit)
	pile(kit, 98, 90, 11, 5)
	for index, x in { 124, 168 } do
		local way = if index == 1 then -1 else 1
		local belt = kit.solid(vec(20, 0.7, 92), at(x, 0.35, -4), rgb(44, 42, 42), Enum.Material.Rubber)
		belt.AssemblyLinearVelocity = vec(0, 0, way * 11)
		for side = -1, 1, 2 do
			kit.solid(vec(1.6, 1.1, 94), at(x + side * 10.6, 0.5, -4), HAZARD, METAL)
		end
		for line = -4, 4 do
			kit.trim("block", vec(18, 0.1, 0.5), at(x, 0.74, -4 + line * 10), rgb(88, 82, 78), METAL)
		end
		for row = 0, 1 do
			local z = if row == 0 then 20 else -28
			Devices.add(floor, kit, "Press", at(x, 0.7, z), { Offset = (index + row * 2) * 1.1, Size = vec(20, 1, 18) })
			for side = -1, 1, 2 do -- what it hangs in
				kit.solid(vec(3.4, 46, 8), at(x + side * 13.4, 23, z), kit.dark, METAL)
				kit.trim("block", vec(4.6, 3, 10), at(x + side * 13.4, 1.5, z), kit.darker, METAL)
				kit.trim("block", vec(0.5, 18, 1), at(x + side * 11.6, 22, z), kit.glowColor, NEON)
			end
			kit.solid(vec(32, 9, 12), at(x, 48, z), kit.darker, METAL)
			kit.trim("octo", vec(13, 10, 11), at(x, 57, z), kit.dark, METAL)
		end
		for _, z in { 8, -16, 34 } do -- slabs of hot iron on their way
			kit.trim("block", vec(9, 1.2, 5), at(x, 1.3, z), rgb(255, 104, 40), NEON)
		end
	end
	for _, spot in { { 146, 12 }, { 146, -20 }, { 186, 130 }, { 190, 134 }, { 100, 132 } } do
		Devices.drum(floor, kit, spot[1], spot[2])
	end
	Devices.pad(floor, kit, vec(104, 0, 90), vec(106, 0.4, 28), 24)
	watchpost(kit, 2, 74, 74)
	watchpost(kit, 2, 206, 66)
	watchpost(kit, 2, 78, -22)
end

return Foundry
