--[[
	Floor 3: the Reactor Core. A climb up a round shaft with the core in its middle: from the
	coolant floor at the bottom to a ring of servers, on to six platforms that hang in the air,
	and up to the crown above it all.

	Lifts of light lead up, and are switched on as the sections open. Whoever falls lands on
	what is below, and can ride back up. See Hangar for what a plan has.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BuildingStyles = require(ReplicatedStorage.Shared.BuildingStyles)
local Floors = require(ReplicatedStorage.Shared.Floors)
local Devices = require(script.Parent.Parent.Devices)

local styles = BuildingStyles.styles
local at, vec, rgb = CFrame.new, Vector3.new, Color3.fromRGB
local METAL, NEON, GLASS, PLATE = Enum.Material.Metal, Enum.Material.Neon, Enum.Material.Glass, Enum.Material.DiamondPlate

local HALF, HIGH = Floors.SIZE / 2, 300
local RING = { y = 70, inner = 70, outer = 150 } -- the server ring
local DISC = { y = 140, away = 105, radius = 27 } -- the six platforms
local CROWN = { y = 215, radius = 84 }
local CORE = 16 -- radius
local SIDE = 2 * math.tan(math.pi / 8) -- of an eight-sided ring, for each stud of its radius

local function turn(x, y, z)
	return CFrame.Angles(math.rad(x), math.rad(y or 0), math.rad(z or 0))
end

local function facing(position, way)
	return CFrame.lookAlong(position, way)
end

-- A spot so many degrees around the core, away studs from it.
local function round(angle, away, y)
	return vec(math.cos(math.rad(angle)) * away, y or 0, math.sin(math.rad(angle)) * away)
end

local function spotsAround(away, y, angles)
	local spots = {}
	for _, angle in angles do
		table.insert(spots, round(angle, away, y))
	end
	return spots
end

local lower = spotsAround(74, 0, { 20, 66, 112, 158, 204, 250, 296, 342 })
table.move(spotsAround(132, 0, { 45, 135, 225, 315 }), 1, 4, #lower + 1, lower)

local Reactor = {
	starts = {
		facing(vec(0, 0, 186), vec(0, 0, -1)), facing(round(0, 128, RING.y), vec(-1, 0, 0.6)),
		facing(round(0, DISC.away, DISC.y), vec(-1, 0, 0)), facing(vec(-60, CROWN.y, 0), vec(1, 0, 0)),
	},
	back = at(0, 0, 200) * turn(0, 180),
	exit = at(62, CROWN.y, 0) * turn(0, -90),
	arena = vec(34, CROWN.y, 0),
	seal = { place = at(-135, DISC.y, 0) * turn(0, 90), wide = 20, high = 18 },
	spots = {
		lower,
		spotsAround(110, RING.y, { 22, 67, 112, 157, 202, 247, 292, 337 }),
		spotsAround(DISC.away, DISC.y, { 0, 60, 120, 180, 240, 300 }),
		spotsAround(62, CROWN.y, { 20, 70, 110, 160, 200, 250, 290, 340 }),
	},
	plots = {},
}

for index = 0, 7 do
	local angle = index * 45 + 22.5
	table.insert(Reactor.plots, { if index % 2 == 0 then styles.Rack else styles.Archive, 2 + index % 2, round(angle, 166, 0), 90 - angle }) -- coolant floor
	if index % 2 == 1 then
		table.insert(Reactor.plots, { styles.Rack, 2, round(angle, 134, RING.y), 90 - angle }) -- server ring
	else
		table.insert(Reactor.plots, { styles.Rack, 1, round(angle, 88, RING.y), 90 - angle })
	end
end

-- The shaft -----------------------------------------------------------------------------

local function buildShaft(kit)
	local info = kit.info
	kit.solid(vec(HALF * 2, 6, HALF * 2), at(0, -3, 0), info.ground, info.skin.ground)
	kit.wear(0, 0, 330, 330, 3, function(x, z)
		return math.abs(x) > 26 or math.abs(z) > 26
	end)
	for side = 0, 7 do
		kit.wall(turn(0, side * 45) * at(0, 0, -HALF + 3), HALF * SIDE + 4, HIGH)
	end
	kit.solid(vec(HALF * 2, 4, HALF * 2), at(0, HIGH + 2, 0), kit.darker, METAL).CastShadow = false
	for ring = 1, 3 do -- hoops all the way around the shaft
		local y = ({ 62, 132, 206 })[ring]
		for side = 0, 7 do
			local edge = turn(0, side * 45 + 22.5) * at(0, y, -HALF + 14)
			kit.trim("block", vec(5, 9, 24), edge, kit.darker, METAL)
			kit.trim("block", vec(1, 5, 0.5), edge * at(0, 0, 12.2), kit.glowColor, NEON)
		end
	end
end

-- The core itself: a pillar of light behind glass, from the ground to under the crown.
local function buildCore(floor, kit)
	local tall = CROWN.y - 6
	kit.drum(0, tall / 2, 0, CORE * 0.9, tall, kit.glowColor:Lerp(rgb(20, 60, 60), 0.25), NEON)
	local glass = kit.drum(0, tall / 2, 0, CORE * 2, tall, rgb(150, 214, 208), GLASS, true)
	glass.Transparency, glass.CastShadow = 0.62, false
	for index = 0, 7 do
		kit.trim("block", vec(2.4, tall, 2.8), turn(0, index * 45) * at(0, tall / 2, CORE + 0.6), kit.dark, METAL)
	end
	for index = 0, 8 do
		local y = 3 + index * (tall - 6) / 8
		kit.drum(0, y, 0, CORE * 2 + 7, 3.4, kit.darker, METAL)
	end
	kit.drum(0, 4, 0, 46, 8, kit.dark, METAL, true)
	kit.drum(0, 8.2, 0, 42, 0.6, kit.glowColor, NEON)
	for _, y in { 24, 96, 166 } do
		kit.light(vec(CORE + 6, y, 0), 50, 1)
		kit.light(vec(-CORE - 6, y, 0), 50, 1)
	end
	Devices.add(floor, kit, "Hoops", at(0, 14, 0), { Count = 6, Radius = 29, Gap = 34 })
end

-- The levels ----------------------------------------------------------------------------

-- One side of an eight-sided ring, between two distances from its middle.
local function ringSide(kit, side, inner, outer)
	local wide, deep = outer * SIDE, outer - inner
	-- Neighbours overlap at the inner edge, so every other one lies a hair lower.
	local frame = turn(0, side * 45) * at(0, -(side % 2) * 0.05, -(inner + outer) / 2)
	kit.solid(vec(wide, 5, deep), frame * at(0, -2.5, 0), kit.info.ground, kit.info.skin.ground)
	kit.trim("block", vec(wide + 0.6, 2, 1.8), frame * at(0, -1.02, -deep / 2), kit.darker, METAL)
	kit.glow(vec(wide, 0.4, 0.3), frame * at(0, -2.6, -deep / 2 - 0.1))
	kit.glow(vec(inner * SIDE, 0.4, 0.3), frame * at(0, -2.6, deep / 2 + 0.1))
	kit.trim("block", vec(8, 4, deep + 60), frame * at(0, -6.6, -28), kit.dark, METAL) -- what carries it
	kit.trim("block", vec(deep * 0.7, 0.1, 3), frame * at(0, 0.05, 0) * turn(0, 90), kit.darker, PLATE)
	for post = -2, 2 do
		kit.trim("block", vec(0.5, 3.4, 0.5), frame * at(post * wide / 4.4, 1.7, -deep / 2 + 1), kit.darker, METAL)
	end
	kit.trim("block", vec(wide, 0.35, 0.35), frame * at(0, 3.4, -deep / 2 + 1), kit.darker, METAL)
end

local function buildCoolantFloor(floor, kit, when)
	for index = 0, 3 do -- basins between the lanes to the core
		local spot = round(index * 90 + 45, 104)
		kit.drum(spot.X, 0.5, spot.Z, 42, 1, kit.dark, METAL, true)
		local water = kit.drum(spot.X, 0.62, spot.Z, 38, 1, rgb(70, 206, 196), GLASS)
		water.Transparency = 0.25
		kit.drum(spot.X, 6, spot.Z, 7, 12, kit.darker, METAL, true)
		kit.drum(spot.X, 12.2, spot.Z, 8, 0.8, kit.glowColor, NEON)
		kit.light(spot + vec(0, 5, 0), 30, 0.8)
		kit.lamp(spot + vec(0, 60, 0), 60, 2, rgb(236, 246, 246))
	end
	for index = 0, 7 do -- pipes from the walls
		local angle = index * 45
		if index % 2 == 0 then
			kit.conduit({ round(angle, 24, 0.1), round(angle, 150, 0.1) }, 0.7)
		end
	end
	for _, radius in { 56, 112, 168 } do
		kit.ring(0, 0, radius)
	end
	for index = 0, 2 do
		local spot = round(index * 120 + 90, 62)
		Devices.pylon(floor, kit, spot.X, spot.Z)
	end
	Devices.add(floor, kit, "Pulse", at(0, 0.1, 0), { Inner = 24, Outer = 176 })
	for _, angle in { 20, 160, 200, 340 } do -- posts for marksmen
		local spot = round(angle, 186)
		kit.drum(spot.X, 9, spot.Z, 11, 18, kit.dark, METAL, true)
		kit.drum(spot.X, 17.4, spot.Z, 12, 0.8, kit.glowColor, NEON)
		kit.perch(1, spot.X, 18, spot.Z)
	end
	for side = -1, 1, 2 do
		when(2, Devices.lift(floor, kit, vec(side * 165, 0, 0), RING.y, vec(side * 134, RING.y, 0)))
	end
end

return Reactor
