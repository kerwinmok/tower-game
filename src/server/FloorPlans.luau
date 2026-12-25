--[[
	What each floor looks like inside: where its breakable buildings stand, its landmark, its
	walkways, and the lanes enemies appear in. A plan is { lanes, plots, dress }, where a plot
	is { style, floors, x, z, turn } and dress(kit, pause) puts up the parts that never break.
	Call pause() now and then so nobody else on the server notices.

	Players start at z = 186 and leave through the Seal at z = -96. The boss is behind it.
]]

local BuildingStyles = require(game:GetService("ReplicatedStorage").Shared.BuildingStyles)

local styles = BuildingStyles.styles
local at, vec, rgb = CFrame.new, Vector3.new, Color3.fromRGB
local METAL, NEON, CONCRETE = Enum.Material.Metal, Enum.Material.Neon, Enum.Material.Concrete

local function turn(x, y, z)
	return CFrame.Angles(math.rad(x), math.rad(y or 0), math.rad(z or 0))
end

-- Cargo in a few different orders of colour.
local cargo = {}
for shift = 0, 2 do
	local style = table.clone(styles.Cargo)
	style.shift = shift
	cargo[shift + 1] = style
end

local function stacks(list)
	local plots = {}
	for index, stack in list do
		table.insert(plots, { cargo[index % 3 + 1], stack[4], stack[1], stack[2], stack[3] })
	end
	return plots
end

-- Floor 1: the hangar -----------------------------------------------------------
-- One long runway straight to the Seal, with a dropship hanging over it, cargo on both
-- sides, and a bridge across the middle.

local function dropship(kit)
	local hull, trim, dark = rgb(132, 142, 152), rgb(150, 92, 58), rgb(44, 50, 58)
	local ship = at(0, 58, 6)
	local lying = CFrame.Angles(math.pi / 2, 0, 0) -- a shape's long side along the ship
	kit.trim("octo", vec(24, 62, 15), ship * lying, hull)
	kit.trim("octo", vec(18, 70, 9), ship * at(0, 5.6, 4) * lying, dark)
	kit.trim("taper", vec(22, 26, 13), ship * at(0, -0.4, -43) * CFrame.Angles(math.pi / 2, 0, 0), hull)
	kit.pane(vec(13, 5, 11), ship * at(0, 6, -36) * turn(-18), rgb(120, 190, 235))
	kit.trim("block", vec(24.4, 2, 46), ship * at(0, -2, 2), trim)
	for side = -1, 1, 2 do
		kit.trim("wedge", vec(2.4, 26, 24), ship * at(side * 23, 1, 10) * CFrame.Angles(0, 0, side * math.pi / 2) * turn(0, 180), hull)
		kit.trim("rod", vec(34, 11, 11), ship * at(side * 32, 1.5, 12) * turn(0, 90), dark)
		kit.trim("rod", vec(30, 12, 12), ship * at(side * 32, 1.5, 10) * turn(0, 90), hull)
		kit.trim("rod", vec(1, 8.6, 8.6), ship * at(side * 32, 1.5, 29.2) * turn(0, 90), kit.glowColor, NEON)
		kit.trim("block", vec(1.6, 15, 12), ship * at(side * 9, 12, 30) * turn(-24, 0, side * -14), hull)
		kit.glow(vec(0.5, 0.5, 44), ship * at(side * 12.3, 1.6, 0))
		for _, z in { -20, 24 } do -- held up by four cables
			kit.trim("block", vec(0.9, 52, 0.9), ship * at(side * 9, 34, z), dark)
		end
	end
	kit.trim("block", vec(13, 1.2, 20), ship * at(0, -11, 22) * turn(18), dark) -- its loading ramp
	kit.light(vec(0, 44, 6), 58, 1.3)
end

local hangar = {
	lanes = { 152, 112, 44, 0, -80 },
	plots = stacks({
		{ 62, 148, 0, 2 }, { 116, 132, 90, 3 }, { 70, 104, 90, 1 }, { 120, 86, 0, 2 }, { 60, 26, 0, 3 },
		{ 112, 20, 90, 2 }, { 86, -18, 0, 1 }, { 126, -44, 90, 3 }, { 54, -58, 90, 2 },
		{ -58, 128, 90, 3 }, { -104, 150, 0, 1 }, { -112, 104, 0, 2 }, { -64, 88, 0, 1 }, { -118, 30, 90, 3 },
		{ -66, 22, 0, 2 }, { -60, -26, 90, 1 }, { -108, -40, 0, 2 }, { -58, -66, 0, 3 },
	}),
	dress = function(kit, pause)
		for _, z in { 164, 104, 8, -52 } do
			kit.pillar(-34, z, 7)
			kit.pillar(34, z, 7)
		end
		pause()
		-- The runway, with chevrons that point the way.
		kit.trim("block", vec(44, 0.1, 268), at(0, 0.05, 42), kit.darker, CONCRETE)
		for side = -1, 1, 2 do
			kit.glow(vec(0.6, 0.16, 268), at(side * 21, 0.08, 42))
			for index = 0, 5 do
				kit.glow(vec(10, 0.16, 1.4), at(side * 3.6, 0.09, 150 - index * 42) * turn(0, side * -40), rgb(235, 190, 110))
			end
		end
		dropship(kit)
		pause()
		for side = -1, 1, 2 do -- along both walls, and one bridge between them
			kit.catwalk(vec(side * 154, 16, 128), vec(side * 154, 16, -74), 10)
			kit.ramp(vec(side * 154, 0, 160), vec(side * 154, 16, 128), 10)
			kit.grate(side * 88, 60, 74, 14, true)
			kit.perch(side * 151, 16, 96)
			kit.perch(side * 151, 16, -20)
			kit.perch(side * 74, 16, 57)
		end
		kit.catwalk(vec(-149, 16, 60), vec(149, 16, 60), 10)
		pause()
		for _, z in { 130, 44, -42 } do
			kit.skylight(0, z, 46, 54)
		end
	end,
}
for side = -1, 1, 2 do
	for _, z in { 116, 16, -54 } do
		table.insert(hangar.plots, { styles.Barracks, 2, side * 188, z + side * 4, side * -90 })
	end
end

-- Floor 2: the foundry ------------------------------------------------------------
-- The way winds between two rows of smelters, around a vat with a crucible pouring into it.

local HEAT, CORE = rgb(255, 118, 32), rgb(255, 196, 96)

local function crucible(kit)
	local iron, dark = rgb(84, 74, 70), rgb(44, 40, 40)
	-- The vat on the ground
	kit.drum(0, 3, 20, 42, 6, iron, METAL, true)
	kit.drum(0, 6.1, 20, 36, 0.5, HEAT, NEON)
	kit.drum(0, 6.3, 20, 20, 0.5, CORE, NEON)
	for index = 0, 7 do
		local frame = at(0, 0, 20) * CFrame.Angles(0, index * math.pi / 4, 0)
		kit.trim("block", vec(3, 7.4, 3), frame * at(0, 3.7, 21), dark)
		kit.glow(vec(5, 0.5, 0.4), frame * CFrame.Angles(0, math.pi / 8, 0) * at(0, 3, 21), HEAT)
	end
	kit.block(0, 20, 27)
	-- The crucible above it, in its yoke
	kit.trim("taper", vec(30, 30, 30), at(0, 64, 20), iron)
	kit.trim("octo", vec(33, 4, 33), at(0, 78, 20), dark)
	kit.trim("octo", vec(28.6, 2.4, 28.6), at(0, 62, 20), dark)
	kit.drum(0, 79.6, 20, 26, 0.6, CORE, NEON)
	kit.drum(0, 27.6, 20, 4, 44, HEAT, NEON)
	kit.drum(0, 27.6, 20, 2.4, 44.2, CORE, NEON)
	for side = -1, 1, 2 do
		kit.trim("block", vec(4, 52, 7), at(side * 19, 88, 20), dark)
		kit.trim("rod", vec(8, 9, 9), at(side * 18, 68, 20), iron)
	end
	kit.trim("block", vec(48, 6, 9), at(0, 112, 20), dark)
	kit.trim("block", vec(8, 5, 420), at(0, 116, 0), dark) -- the rail it rides on
	kit.light(vec(0, 14, 20), 60, 2.2, HEAT)
	kit.light(vec(0, 52, 20), 50, 1.4, HEAT)
end

-- Molten metal running under a grated floor.
local function channel(kit, from, to)
	local frame = CFrame.lookAt((from + to) / 2, to)
	local long = (to - from).Magnitude
	kit.glow(vec(6, 0.1, long), frame * at(0, 0.05, 0), HEAT)
	kit.glow(vec(2, 0.14, long), frame * at(0, 0.05, 0), CORE)
	for side = -1, 1, 2 do
		kit.trim("block", vec(1.4, 0.5, long), frame * at(side * 3.4, 0.2, 0), kit.darker)
	end
	for along = 8 - long / 2, long / 2 - 4, 13 do
		kit.trim("block", vec(7, 0.3, 4), frame * at(0, 0.18, along), kit.darker, Enum.Material.DiamondPlate)
	end
end

local foundry = {
	lanes = { 156, 90, 64, -26, -82 },
	plots = {
		{ styles.Smelter, 2, 0, 0, 0 }, -- filled in below
	},
	dress = function(kit, pause)
		crucible(kit)
		pause()
		channel(kit, vec(-22, 0, 20), vec(-92, 0, 20))
		channel(kit, vec(22, 0, 20), vec(92, 0, 20))
		channel(kit, vec(0, 0, 42), vec(0, 0, 100))
		channel(kit, vec(-14, 0, -2), vec(-14, 0, -88))
		pause()
		-- A square walkway around the vat, with two ways up.
		local high, reach = 18, 40
		for side = -1, 1, 2 do
			kit.catwalk(vec(side * reach, high, 20 + reach + 4), vec(side * reach, high, 20 - reach - 4), 8)
			kit.catwalk(vec(-reach + 4, high, 20 + side * reach), vec(reach - 4, high, 20 + side * reach), 8)
			kit.perch(side * reach, high, 20 + reach)
			kit.perch(side * reach, high, 20 - reach)
		end
		kit.ramp(vec(-40, 0, 98), vec(-40, high, 63), 8)
		kit.ramp(vec(80, 0, -20), vec(44, high, -20), 8)
		pause()
		for _, spot in { { 84, 86 }, { -84, 80 }, { 90, -33 }, { -84, -34 }, { 60, 158 }, { 150, 150 } } do
			kit.pillar(spot[1], spot[2], 9)
		end
		for side = -1, 1, 2 do -- fat pipes under the roof
			for _, x in { 96, 128 } do
				kit.trim("rod", vec(424, 9, 9), at(side * x, 104, 0) * turn(0, 90), if x == 96 then rgb(110, 78, 60) else kit.dark)
			end
			kit.grate(side * 150, 20, 24, 60, true)
		end
		kit.skylight(96, 60, 30, 60, rgb(255, 204, 150))
		kit.skylight(-96, -20, 30, 60, rgb(255, 204, 150))
	end,
}
foundry.plots = {
	{ styles.Smelter, 2, 112, 20, -90 }, { styles.Smelter, 2, -112, 20, 90 },
	{ styles.Mill, 2, 180, 60, -90 }, { styles.Mill, 3, 180, -12, -90 },
	{ styles.Mill, 3, -180, 64, 90 }, { styles.Mill, 2, -180, -16, 90 }, { styles.Mill, 2, -178, -64, 90 },
	{ styles.Mill, 2, 112, 128, 180 },
}
for index = 0, 4 do -- one row from the left wall, the other from the right
	local isEven = index % 2 == 0
	table.insert(foundry.plots, { if isEven then styles.Smelter else styles.Mill, 2 + index % 2, -152 + index * 34, 124, 180 })
	table.insert(foundry.plots, { if isEven then styles.Mill else styles.Smelter, 3 - index % 2, 152 - index * 33, -58, 0 })
end

-- Floor 3: the reactor --------------------------------------------------------------
-- Everything stands in circles around the core, which shines through the whole floor.

local CORE_Z = 30

local function reactor(kit)
	local shell, dark = rgb(204, 214, 218), rgb(44, 56, 62)
	local glow = kit.glowColor
	kit.drum(0, 3, CORE_Z, 44, 6, dark, METAL, true)
	kit.drum(0, 6.6, CORE_Z, 36, 1.2, shell, METAL, true)
	kit.drum(0, 60, CORE_Z, 15, 120, glow, NEON, true)
	local glass = kit.drum(0, 60, CORE_Z, 25, 106, glow, Enum.Material.Glass, true)
	glass.Transparency, glass.CastShadow = 0.62, false
	for _, y in { 14, 34, 54, 74, 94, 112 } do
		kit.drum(0, y, CORE_Z, if y == 14 or y == 112 then 34 else 29, if y == 14 or y == 112 then 7 else 3.4, if y == 14 or y == 112 then dark else shell, METAL)
	end
	for index = 0, 7 do
		local frame = at(0, 0, CORE_Z) * CFrame.Angles(0, index * math.pi / 4, 0)
		kit.trim("block", vec(1.8, 112, 3), frame * at(0, 60, 14.4), if index % 2 == 0 then shell else dark)
		kit.glow(vec(6, 0.6, 0.4), frame * CFrame.Angles(0, math.pi / 8, 0) * at(0, 3.4, 22.2))
	end
	kit.block(0, CORE_Z, 28)
	kit.light(vec(0, 20, CORE_Z + 26), 60, 1.5)
	kit.light(vec(0, 20, CORE_Z - 26), 60, 1.5)
end

local hall = {
	lanes = { 160, 128, 64, -4, -76 },
	plots = {},
	dress = function(kit, pause)
		reactor(kit)
		pause()
		-- A walkway in eight pieces around the core, and two ramps up to it.
		local high, reach = 18, 46
		local half = reach * math.tan(math.pi / 8)
		for index = 0, 7 do
			local frame = at(0, high, CORE_Z) * CFrame.Angles(0, index * math.pi / 4, 0)
			kit.catwalk((frame * at(-half - 1.6, 0, reach)).Position, (frame * at(half + 1.6, 0, reach)).Position, 9, true)
			if index % 2 == 1 then
				local spot = (frame * at(0, 0, reach)).Position
				kit.perch(spot.X, high, spot.Z)
			end
			-- Power runs out from the core to everything around it.
			local out = CFrame.new(0, 0, CORE_Z) * CFrame.Angles(0, (index + 0.5) * math.pi / 4, 0)
			kit.conduit({ (out * at(0, 0.06, 24)).Position, (out * at(0, 0.06, 58)).Position }, 0.7)
		end
		for side = -1, 1, 2 do
			kit.ramp(vec(side * 86, 0, CORE_Z), vec(side * 50, high, CORE_Z), 9)
		end
		pause()
		for _, radius in { 26, 58, 112 } do
			kit.ring(0, CORE_Z, radius)
		end
		for side = -1, 1, 2 do
			kit.pillar(side * 116, 162, 9)
			kit.pillar(side * 128, -78, 9)
			kit.pillar(side * 52, 158, 7)
			kit.grate(side * 178, 80, 30, 24, true)
			kit.grate(side * 178, -20, 30, 24, true)
		end
		kit.conduit({ vec(0, 0.06, 176), vec(0, 0.06, 88) }, 1)
		kit.conduit({ vec(0, 0.06, -28), vec(0, 0.06, -92) }, 1)
		pause()
		for index = 0, 3 do
			local spot = at(0, 0, CORE_Z) * CFrame.Angles(0, (index + 0.5) * math.pi / 2, 0) * vec(0, 0, 92)
			kit.skylight(spot.X, spot.Z, 40, 40, rgb(220, 250, 255))
		end
	end,
}
-- Racks point at the core in the inner circle and stand across it in the outer one.
local function around(style, floors, angle, radius, isAcross)
	local turned = math.rad(angle)
	table.insert(hall.plots, { style, floors, math.cos(turned) * radius, CORE_Z + math.sin(turned) * radius, -angle - (if isAcross then 90 else 0) })
end
for index = 0, 7 do
	around(styles.Rack, 1 + index % 2, index * 45 + 22.5, 82, false)
end
for index, angle in { 0, 180, 42, 138, -42, -138 } do
	around(styles.Rack, if index <= 2 then 2 else 1, angle, 134, true)
end
for side = -1, 1, 2 do
	table.insert(hall.plots, { styles.Archive, 2, side * 184, 134, side * -90 })
	table.insert(hall.plots, { styles.Archive, 3, side * 184, 30, side * -90 })
	table.insert(hall.plots, { styles.Archive, 2, side * 184, -62, side * -90 })
end

return { hangar, foundry, hall }
