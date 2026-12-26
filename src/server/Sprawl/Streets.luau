--[[
	The ground of the Sprawl: its streets, the wall around it, the roads overhead and
	whatever people left behind. Where the lots are comes from shared/Sprawl; what lies
	around on them is decided here.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Sprawl = require(ReplicatedStorage.Shared.Sprawl)
local Buildings = require(script.Parent.Parent.Buildings)
local Fixtures = require(script.Parent.Parent.Fixtures)
local FloorKit = require(script.Parent.Parent.FloorKit)

local vec, rgb, at = Vector3.new, Color3.fromRGB, CFrame.new
local METAL, CONCRETE, NEON, PLATE = Enum.Material.Metal, Enum.Material.Concrete, Enum.Material.Neon, Enum.Material.DiamondPlate
local UPRIGHT = CFrame.Angles(0, 0, math.pi / 2)
local THICK, TALL = 6, 34 -- the wall of the old city
local SKY = 280 -- how high the unseen walls are
local KERB = 0.4
local ROAD = 14 -- how wide a road overhead is
local RAMP = 76 -- how long the way up to it is
local COURT = 62 -- half the width of the court at the far end

local WALLS = { rgb(150, 140, 126), rgb(116, 104, 98), rgb(96, 86, 84), rgb(200, 202, 206) }
local PAVED = { rgb(150, 146, 140), rgb(116, 110, 106), rgb(92, 86, 84), rgb(186, 188, 190) }
local LAMPS = { rgb(222, 176, 112), rgb(214, 126, 70), rgb(150, 66, 42), rgb(190, 180, 152) }

local Streets = {}

local function spin(degrees)
	return CFrame.Angles(0, math.rad(degrees), 0)
end

-- What stands around ----------------------------------------------------------------------

local props = {}

function props.crates(kit, frame, random)
	for index = 1, random:NextInteger(2, 4) do
		local size = random:NextNumber(3, 5.4)
		local spot = frame * at((index - 2) * 5, size / 2, random:NextNumber(-2, 2)) * spin(random:NextInteger(-20, 20))
		kit.solid(vec(size, size, size), spot, kit.info.crate, METAL)
		kit.trim("block", vec(size + 0.3, 0.5, size + 0.3), spot * at(0, size * 0.36, 0), kit.darker, METAL)
		kit.trim("block", vec(size + 0.3, 0.5, size + 0.3), spot * at(0, -size * 0.36, 0), kit.darker, METAL)
	end
end

-- A transport that has not gone anywhere for years.
function props.car(kit, frame, random)
	local paint = kit.info.paints[random:NextInteger(1, #kit.info.paints)]
	local body = frame * at(0, 1.9, 0) * CFrame.Angles(0, 0, math.rad(random:NextInteger(-3, 3)))
	kit.solid(vec(6.4, 2.2, 13), body, paint, METAL)
	kit.trim("wedge", vec(6.2, 1.7, 4), body * at(0, 1.9, -3.4), rgb(46, 54, 62), Enum.Material.Glass)
	kit.solid(vec(6.2, 1.8, 5.6), body * at(0, 1.9, 1.3), paint:Lerp(Color3.new(), 0.2), METAL)
	kit.trim("block", vec(6.8, 0.8, 13.4), body * at(0, -0.9, 0), kit.darker, METAL)
	for side = -1, 1, 2 do
		for along = -1, 1, 2 do
			kit.trim("octo", vec(2.6, 0.9, 2.6), body * at(side * 3.2, -1, along * 4.4) * UPRIGHT, rgb(40, 42, 46), METAL)
		end
	end
	kit.trim("block", vec(5, 0.4, 0.3), body * at(0, 0.3, 6.5), rgb(150, 56, 44), NEON)
end

function props.barrier(kit, frame, random)
	for index = 0, random:NextInteger(1, 3) do
		local spot = frame * at(index * 7.6 - 7, 0, random:NextNumber(-0.7, 0.7)) * spin(random:NextInteger(-9, 9))
		kit.solid(vec(7, 3.4, 1.3), spot * at(0, 1.7, 0), kit.info.wall, CONCRETE)
		kit.solid(vec(7, 1.1, 2.6), spot * at(0, 0.55, 0), kit.info.wall, CONCRETE)
		kit.trim("block", vec(7.05, 0.7, 1.4), spot * at(0, 2.7, 0), kit.info.lamp:Lerp(kit.darker, 0.35), METAL)
	end
end

function props.stall(kit, frame, random)
	local cloth = ({ rgb(136, 66, 50), rgb(72, 98, 92), rgb(166, 126, 66) })[random:NextInteger(1, 3)]
	kit.solid(vec(9, 3.2, 3), frame * at(0, 1.6, 0), rgb(120, 92, 68), Enum.Material.WoodPlanks)
	for side = -1, 1, 2 do
		kit.trim("block", vec(0.4, 8, 0.4), frame * at(side * 4.6, 4, -2.4), kit.darker, METAL)
		kit.trim("block", vec(0.4, 6.6, 0.4), frame * at(side * 4.6, 3.3, 2.8), kit.darker, METAL)
	end
	kit.trim("block", vec(10.4, 0.3, 6.6), frame * at(0, 7.4, 0.2) * CFrame.Angles(math.rad(14), 0, 0), cloth, Enum.Material.Fabric)
	for index = -1, 1 do
		kit.trim("block", vec(2, 1.2, 1.8), frame * at(index * 2.8, 3.8, 0), cloth:Lerp(rgb(214, 190, 150), 0.3 + index * 0.2), Enum.Material.Fabric)
	end
end

function props.tank(kit, frame, random)
	local across = random:NextNumber(8, 11)
	local tank = kit.solid(vec(12, across, across), frame * at(0, 6, 0) * UPRIGHT, kit.info.paints[random:NextInteger(1, #kit.info.paints)], METAL)
	tank.Shape = Enum.PartType.Cylinder
	for _, y in { 1, 6, 11 } do
		kit.trim("rod", vec(0.8, across + 0.7, across + 0.7), frame * at(0, y, 0) * UPRIGHT, kit.darker, METAL)
	end
	kit.trim("block", vec(1.4, 13, 0.5), frame * at(0, 6.5, across / 2 + 0.3), kit.darker, PLATE)
	kit.trim("rod", vec(14, 1.8, 1.8), frame * at(across / 2 + 5, 2, 0), kit.dark, METAL)
end

function props.rubble(kit, frame, random)
	for _ = 1, random:NextInteger(4, 6) do
		local size = vec(random:NextNumber(3, 8), random:NextNumber(1.4, 4), random:NextNumber(3, 7))
		local spot = frame * at(random:NextNumber(-7, 7), size.Y * 0.3, random:NextNumber(-7, 7)) * CFrame.Angles(random:NextNumber(-0.5, 0.5), random:NextNumber(0, 6), random:NextNumber(-0.4, 0.4))
		kit.solid(size, spot, kit.info.wall:Lerp(kit.darker, random:NextNumber(0, 0.6)), CONCRETE)
	end
	for _ = 1, 3 do
		kit.trim("block", vec(0.35, random:NextNumber(5, 9), 0.35), frame * at(random:NextNumber(-5, 5), 2.6, random:NextNumber(-5, 5)) * CFrame.Angles(random:NextNumber(-0.7, 0.7), 0, random:NextNumber(-0.7, 0.7)), rgb(102, 66, 48), Enum.Material.CorrodedMetal)
	end
end

-- Where something from the ship went into the ground. It still glows.
function props.crater(kit, frame, random)
	for index = 1, 9 do
		local slab = frame * CFrame.Angles(0, index / 9 * math.pi * 2 + random:NextNumber(-0.2, 0.2), 0) * at(0, 0.7, -random:NextNumber(7, 9)) * CFrame.Angles(math.rad(random:NextInteger(24, 40)), 0, 0)
		kit.solid(vec(random:NextNumber(4, 6.4), 1.5, 5), slab, kit.info.ground:Lerp(kit.darker, 0.4), Enum.Material.Basalt)
	end
	kit.trim("octo", vec(13, 0.3, 13), frame * at(0, 0.12, 0), rgb(40, 34, 34), Enum.Material.Basalt)
	kit.trim("spike", vec(2.6, 9, 3.2), frame * at(0.6, 3, 0) * CFrame.Angles(0.3, 0, 0.35), rgb(88, 92, 100), METAL)
	kit.glow(vec(5, 0.2, 0.5), frame * at(1, 0.3, 1.6) * spin(30), kit.info.lamp)
	kit.glow(vec(4, 0.2, 0.4), frame * at(-2, 0.3, -1) * spin(110), kit.info.lamp)
end

function props.planter(kit, frame, random)
	kit.solid(vec(13, 2.4, 5), frame * at(0, 1.2, 0), kit.info.wall, Enum.Material.Marble)
	kit.trim("block", vec(12, 0.4, 4), frame * at(0, 2.4, 0), rgb(92, 82, 70), Enum.Material.Ground)
	for index = -1, 1 do
		local size = random:NextNumber(3, 4.6)
		kit.trim("stone", vec(size, size * 0.8, size), frame * at(index * 4, 3.4, 0) * spin(random:NextInteger(0, 90)), rgb(134, 140, 112), Enum.Material.LeafyGrass)
	end
end

function props.column(kit, frame, random)
	local high = random:NextNumber(9, 22)
	kit.solid(vec(6, 2, 6), frame * at(0, 1, 0), kit.info.wall, Enum.Material.Marble)
	kit.solid(vec(3.8, high, 3.8), frame * at(0, 2 + high / 2, 0), kit.info.wall, Enum.Material.Marble)
	kit.trim("block", vec(4.2, 0.4, 4.2), frame * at(0, high * 0.7, 0), kit.info.lamp:Lerp(kit.darker, 0.25), METAL)
	kit.trim("wedge", vec(3.8, 2.4, 3.8), frame * at(0, high + 3.2, 0), kit.info.wall, Enum.Material.Marble)
end

-- What each district has on its open lots, and along its streets.
local YARDS = {
	{ "stall", "stall", "crates", "barrier" },
	{ "tank", "crates", "car", "crates" },
	{ "crater", "rubble", "rubble", "barrier" },
	{ "planter", "column", "planter", "column" },
}
local ALONG = {
	{ "car", "crates", "stall", "barrier" },
	{ "car", "barrier", "crates" },
	{ "rubble", "car", "rubble", "barrier" },
	{ "planter", "barrier", "planter" },
}
local PAINTS = {
	{ rgb(146, 96, 66), rgb(94, 108, 112), rgb(172, 150, 112) },
	{ rgb(132, 82, 56), rgb(92, 92, 96), rgb(150, 122, 76) },
	{ rgb(66, 60, 60), rgb(92, 70, 60), rgb(80, 78, 82) },
	{ rgb(190, 192, 196), rgb(128, 134, 144), rgb(176, 160, 124) },
}

local function lamp(kit, frame)
	kit.solid(vec(1, 17, 1), frame * at(0, 8.5, 0), kit.darker, METAL)
	kit.trim("block", vec(2.4, 1.6, 2.4), frame * at(0, 0.8, 0), kit.dark, METAL)
	kit.trim("block", vec(0.7, 0.7, 7), frame * at(0, 16.6, -3), kit.darker, METAL)
	kit.glow(vec(1.1, 0.3, 3.6), frame * at(0, 16.1, -4.6), kit.info.lamp)
end

-- The parts everything else stands on -------------------------------------------------------

local function buildDistrict(folder, number, layout, pause)
	local zone = Sprawl.zones[number]
	local random = Random.new(layout.seed + number)
	local first = (number - 1) * Sprawl.DISTRICT
	local fromZ = if number == 1 then Sprawl.FROM else Sprawl.NEAR + first * Sprawl.CELL
	local toZ = Sprawl.NEAR + (first + Sprawl.DISTRICT) * Sprawl.CELL
	if number == #Sprawl.zones then
		toZ = Sprawl.TO + 30
	end
	local deep, middle = toZ - fromZ, (fromZ + toZ) / 2
	Buildings.newPart("Road", vec(Sprawl.HALF * 2 + 40, 4, deep), at(0, -2, middle), zone.road, zone.worn[1], folder)

	local kit = FloorKit.new(folder, Vector3.zero, {
		wall = WALLS[number], glow = LAMPS[number], lamp = LAMPS[number], ground = zone.road, crate = PAINTS[number][3], paints = PAINTS[number],
		skin = { paint = CONCRETE, wear = { tone = zone.road, slabs = 150, materials = zone.worn, cracks = 70, stains = 46, puddles = if number == 4 then 10 else 26, wet = rgb(40, 42, 52) } },
	}, 60)
	kit.wear(0, middle, Sprawl.HALF * 2 - 20, deep - 6, layout.seed + number, function(x, z) -- only the streets
		local offX = math.abs((x + Sprawl.CELL / 2) % Sprawl.CELL - Sprawl.CELL / 2) -- from the middle of a street
		local offZ = math.abs((z - Sprawl.NEAR + Sprawl.CELL / 2) % Sprawl.CELL - Sprawl.CELL / 2)
		return offX < 7 or offZ < 7
	end)
	pause()

	-- Lines along the streets.
	local paint = zone.road:Lerp(rgb(236, 220, 170), 0.6)
	for street = -3, 3 do
		for z = fromZ + 20, toZ - 20, 40 do
			kit.trim("block", vec(0.7, 0.05, 14), at(street * Sprawl.CELL, 0.05, z), paint, Enum.Material.SmoothPlastic)
		end
	end
	for row = first, first + Sprawl.DISTRICT - 1 do
		for x = -Sprawl.HALF + 30, Sprawl.HALF - 30, 60 do
			kit.trim("block", vec(14, 0.05, 0.7), at(x, 0.05, Sprawl.NEAR + row * Sprawl.CELL), paint, Enum.Material.SmoothPlastic)
		end
	end
	pause()

	for row = first + 1, first + Sprawl.DISTRICT do
		for column = 1, Sprawl.COLUMNS do
			local spot = Sprawl.spot(row, column)
			if not (row == Sprawl.ROWS and (column == 4 or column == 5)) then
				Buildings.newPart("Pavement", vec(Sprawl.LOT + 6, KERB, Sprawl.LOT + 6), at(spot + vec(0, KERB / 2, 0)), PAVED[number]:Lerp(zone.road, random:NextNumber(0, 0.35)), Enum.Material.Pavement, folder).CastShadow = false
				local side = if (row + column) % 2 == 0 then 1 else -1
				lamp(kit, at(spot + vec(side * 29.6, 0, 29.6)) * spin(side * -45))
			end
		end
		pause()
		-- Something in the way on a few of the streets, never on the avenue.
		for _ = 1, 4 do
			local street = random:NextInteger(1, 3) * (if random:NextNumber() < 0.5 then 1 else -1)
			local kinds = ALONG[number]
			local spot = at(street * Sprawl.CELL + random:NextInteger(-4, 4), 0, Sprawl.NEAR + (row - 0.5) * Sprawl.CELL + random:NextInteger(-20, 20))
			props[kinds[random:NextInteger(1, #kinds)]](kit, spot * spin(random:NextInteger(-25, 25)), random)
		end
		pause()
	end

	for _, lot in layout.lots do
		if lot.zone == number and lot.kind == "Yard" then
			local yard = Random.new(lot.seed)
			local kinds = YARDS[number]
			local turned = yard:NextInteger(0, 3) * 90
			for index = 1, 4 do -- one in each corner, with room to fight in the middle
				local frame = at(lot.at + vec(0, KERB, 0)) * spin(turned + index * 90) * at(17, 0, 17) * spin(yard:NextInteger(-30, 30))
				props[kinds[(index + yard:NextInteger(0, 3)) % #kinds + 1]](kit, frame, yard)
			end
			pause()
		elseif lot.zone == number and lot.kind == "Square" then
			for index = 1, 4 do
				local frame = at(lot.at + vec(0, KERB, 0)) * spin(index * 90) * at(0, 0, -23)
				kit.solid(vec(24, 2.2, 3), frame * at(0, 1.1, 0), kit.info.wall, CONCRETE)
				kit.glow(vec(20, 0.25, 0.3), frame * at(0, 1.7, 1.6), zone.color)
			end
			kit.ring(lot.at.X, lot.at.Z, 15, zone.color)
		end
	end
	return kit
end

--[[
	A road overhead, over the street between two rows. It starts with a slope up from the
	street at one side of the city, and ends at the wall on the other.
]]
local function buildOverpass(kits, bridge, side)
	local number = select(2, Sprawl.zoneAt(vec(0, 0, bridge.z)))
	local kit = kits[number]
	local start, stop = side * (Sprawl.HALF - 24), -side * (Sprawl.HALF - 2)
	local top = start - side * RAMP
	local slope = CFrame.lookAt(vec((start + top) / 2, bridge.high / 2, bridge.z), vec(top, bridge.high, bridge.z))
	kit.solid(vec(ROAD, 1.6, math.sqrt(RAMP ^ 2 + bridge.high ^ 2) + 2), slope * at(0, -0.8, 0), nil, PLATE)
	local long = math.abs(stop - top)
	local pieces = math.ceil(long / 120)
	for index = 1, pieces do
		local x = top + (stop - top) * (index - 0.5) / pieces
		kit.solid(vec(long / pieces, 2, ROAD), at(x, bridge.high - 1, bridge.z), kit.info.wall, CONCRETE)
		for edge = -1, 1, 2 do
			kit.solid(vec(long / pieces, 3, 0.8), at(x, bridge.high + 1, bridge.z + edge * (ROAD / 2 - 0.4)), kit.dark, CONCRETE)
			kit.trim("block", vec(long / pieces, 2.6, 1.2), at(x, bridge.high - 2.6, bridge.z + edge * (ROAD / 2 - 2)), kit.darker, METAL)
			kit.trim("block", vec(long / pieces, 0.5, 0.3), at(x, bridge.high + 1.6, bridge.z + edge * (ROAD / 2 + 0.1)), kit.info.lamp:Lerp(kit.dark, 0.4), METAL)
		end
	end
	for column = 1, Sprawl.COLUMNS do -- posts, halfway between the crossings
		local x = Sprawl.spot(1, column).X
		if (top - x) * side > 6 then
			kit.solid(vec(4, bridge.high - 3, 4), at(x, (bridge.high - 3) / 2, bridge.z), kit.info.wall, CONCRETE)
			kit.solid(vec(6, 3, 12), at(x, bridge.high - 3.4, bridge.z), kit.dark, CONCRETE)
			kit.trim("block", vec(5.4, 3, 5.4), at(x, 1.5, bridge.z), kit.darker, METAL)
		end
	end
end

-- The wall of the old city, with the gate that leads out.
local function buildWall(folder)
	local newPart = Buildings.newPart
	local wall, dark, light = rgb(112, 118, 128), rgb(58, 62, 72), rgb(150, 210, 255)
	local z = Sprawl.FROM + THICK / 2
	local reach = Sprawl.HALF + 10
	local half = Sprawl.GATE / 2
	for side = -1, 1, 2 do
		local wide = (reach - half) / 5
		for index = 1, 5 do
			local x = side * (half + (index - 0.5) * wide)
			newPart("Rampart", vec(wide, TALL, THICK), at(x, TALL / 2, z), wall:Lerp(dark, 0.12 * (index % 2)), CONCRETE, folder)
			newPart("Buttress", vec(5, TALL + 4, THICK + 5), at(side * (half + index * wide), TALL / 2 + 2, z), dark, METAL, folder)
			for face = -1, 1, 2 do
				newPart("Panel", vec(wide - 14, TALL * 0.5, 0.8), at(x, TALL * 0.55, z + face * THICK / 2), wall:Lerp(dark, 0.45), METAL, folder).CastShadow = false
			end
		end
		newPart("Walk", vec(reach - half, 1.6, THICK + 4), at(side * (half + (reach - half) / 2), TALL + 0.8, z), dark, METAL, folder).CastShadow = false
		Buildings.addBarrier(vec(reach - half, SKY, THICK), at(side * (half + (reach - half) / 2), SKY / 2, z))
		-- The two towers of the gate.
		newPart("Tower", vec(12, TALL + 14, THICK + 12), at(side * (half + 6), TALL / 2 + 7, z), wall, CONCRETE, folder)
		newPart("TowerFoot", vec(14, 7, THICK + 15), at(side * (half + 6), 3.5, z), dark, METAL, folder)
		newPart("TowerTop", vec(14.5, 3, THICK + 15), at(side * (half + 6), TALL + 14, z), dark, METAL, folder)
		for face = -1, 1, 2 do
			newPart("Line", vec(0.7, TALL - 8, 0.4), at(side * (half + 1.4), TALL / 2 + 4, z + face * (THICK / 2 + 6.1)), light:Lerp(Color3.new(), 0.25), NEON, folder).CastShadow = false
		end
	end
	local lintel = newPart("Lintel", vec(Sprawl.GATE + 4, 9, THICK + 4), at(0, TALL + 1, z), dark, METAL, folder)
	Buildings.addBarrier(vec(Sprawl.GATE, SKY - TALL, THICK), at(0, TALL + (SKY - TALL) / 2, z))
	newPart("Threshold", vec(Sprawl.GATE, 0.3, THICK + 10), at(0, 0.02, z), rgb(96, 100, 108), PLATE, folder)
	Fixtures.text(lintel, Enum.NormalId.Front, "THE SPRAWL", 4.4, rgb(214, 224, 232)) -- towards the city
	local back = newPart("BackSign", vec(Sprawl.GATE - 6, 6, 0.4), at(0, TALL + 1, z + THICK / 2 + 2.3) * CFrame.Angles(0, math.pi, 0), dark, METAL, folder)
	back.CastShadow = false
	Fixtures.text(back, Enum.NormalId.Front, "THE BASTION", 4.4, rgb(214, 224, 232))
end

-- One side of the wall around it all: solid below, and nothing gets over it.
local function buildEdge(folder, from, to, number)
	local along = to - from
	local frame = CFrame.lookAlong((from + to) / 2, along.Unit)
	local color = WALLS[number]
	local high = 26 + number * 3
	Buildings.newPart("Edge", vec(5, high, along.Magnitude), frame * at(0, high / 2, 0), color:Lerp(Color3.new(), 0.25), CONCRETE, folder).CastShadow = false
	Buildings.newPart("EdgeFoot", vec(8, 6, along.Magnitude), frame * at(0, 3, 0), color:Lerp(Color3.new(), 0.5), CONCRETE, folder).CastShadow = false
	Buildings.newPart("EdgeTop", vec(7, 2, along.Magnitude), frame * at(0, high, 0), color:Lerp(Color3.new(), 0.55), METAL, folder).CastShadow = false
	Buildings.addBarrier(vec(5, SKY, along.Magnitude), frame * at(0, SKY / 2, 0))
end

function Streets.build(folder, layout, pause)
	buildWall(folder)
	local kits = {}
	for number in Sprawl.zones do
		kits[number] = buildDistrict(folder, number, layout, pause)
	end
	for index, bridge in layout.bridges do
		buildOverpass(kits, bridge, if index % 2 == 0 then 1 else -1)
		pause()
	end
	local deep = Sprawl.CELL * Sprawl.DISTRICT
	local far = Sprawl.NEAR + deep * #Sprawl.zones
	for side = -1, 1, 2 do
		local x = side * Sprawl.HALF
		for number in Sprawl.zones do
			buildEdge(folder, vec(x, 0, if number == 1 then Sprawl.FROM else Sprawl.NEAR + (number - 1) * deep), vec(x, 0, Sprawl.NEAR + number * deep), number)
		end
		buildEdge(folder, vec(x, 0, far), vec(side * COURT, 0, far), 4)
		buildEdge(folder, vec(side * COURT, 0, far), vec(side * COURT, 0, Sprawl.TO), 4)
	end
	buildEdge(folder, vec(-COURT, 0, Sprawl.TO), vec(COURT, 0, Sprawl.TO), 4)
	return kits
end

return Streets
