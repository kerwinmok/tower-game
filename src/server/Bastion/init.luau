--[[
	The Bastion: the walled lobby at the foot of the Spire. This file builds the ground, the
	walls and the gatehouse; Halls has the shops, Yard the things to play with, Keepers the
	people and Statues the two giants at the gate. shared/Bastion says where it all is.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Floors = require(ReplicatedStorage.Shared.Floors)
local Layout = require(ReplicatedStorage.Shared.Bastion)
local Shapes = require(ReplicatedStorage.Shared.Shapes)
local Buildings = require(script.Parent.Buildings)
local Fixtures = require(script.Parent.Fixtures)
local FloorKit = require(script.Parent.FloorKit)
local Safe = require(script.Parent.Safe)
local Weathering = require(script.Parent.Weathering)
local Halls = require(script.Halls)
local Keepers = require(script.Keepers)
local Statues = require(script.Statues)
local Yard = require(script.Yard)

local at, vec, rgb = CFrame.new, Vector3.new, Color3.fromRGB
local METAL, PLATE, CONCRETE, CLOTH, SLATE = Enum.Material.Metal, Enum.Material.DiamondPlate, Enum.Material.Concrete, Enum.Material.Fabric, Enum.Material.Slate
local INFO = { wall = rgb(126, 128, 132), glow = rgb(92, 134, 164), skin = { paint = Enum.Material.Metal } }
local WEAR = {
	cell = 18, slabs = 62, tone = rgb(108, 110, 116), materials = { Enum.Material.Granite, Enum.Material.Pavement, SLATE, Enum.Material.Limestone },
	cracks = 20, stains = 16, puddles = 8, wet = rgb(42, 46, 56),
}
local PALE, STEEL, BANNER, BRASS = rgb(236, 240, 244), rgb(92, 99, 109), rgb(34, 52, 78), rgb(168, 138, 84)
local FRONT, BACK, HALF = Layout.FRONT, Layout.BACK, Layout.HALF
local WALL, THICK = 22, 8 -- how high the front wall is, and how thick
local GATE = 12 -- half of the way through it
local DEPTH = FRONT - BACK
local MIDDLE = (FRONT + BACK) / 2

local random = Random.new()

local Bastion = {}

local folder, kit, board

local function buildGround()
	kit.solid(vec(HALF * 2, 4, DEPTH + 2), at(0, -2, MIDDLE - 1), rgb(112, 116, 123), CONCRETE)
	Weathering.ground(kit, 0, MIDDLE, HALF * 2 - 4, DEPTH - 4, WEAR, 3, function(x)
		return math.abs(x) > 15 -- not on the way to the Spire
	end)
	-- Big slabs with dark seams between them, some of them replaced by steel.
	for column = -8, 8 do
		kit.trim("block", vec(0.35, 0.08, DEPTH), at(column * 20 + 10, 0.03, MIDDLE), kit.darker)
	end
	for row = 0, 5 do
		kit.trim("block", vec(HALF * 2, 0.08, 0.35), at(0, 0.03, FRONT - 9 - row * 18), kit.darker)
	end
	for _, slab in { { -40, -162 }, { 40, -180 }, { -100, -180 }, { 80, -180 }, { -140, -144 }, { 140, -216 }, { -60, -198 }, { 60, -198 }, { 120, -162 }, { -120, -216 } } do
		kit.trim("block", vec(19.4, 0.1, 17.4), at(slab[1], 0.04, slab[2]), rgb(86, 91, 99), PLATE)
	end

	-- The way to the Spire, and one across it from the yard to the sanctum.
	for index = 0, 9 do
		kit.trim("block", vec(24, 0.16, 9.4), at(0, 0.06, FRONT - 5 - index * 10), if index % 2 == 0 then STEEL else STEEL:Lerp(kit.darker, 0.3), PLATE)
	end
	for side = -1, 1, 2 do
		kit.trim("block", vec(1.2, 0.3, DEPTH), at(side * 12.8, 0.12, MIDDLE), kit.darker, METAL)
		kit.glow(vec(0.22, 0.34, DEPTH), at(side * 12.8, 0.14, MIDDLE))
		kit.trim("block", vec(118, 0.14, 9), at(side * 72.4, 0.05, -190), STEEL:Lerp(kit.darker, 0.35), PLATE)
		for _, z in { -185, -195 } do
			kit.trim("block", vec(118, 0.24, 0.7), at(side * 72.4, 0.1, z), kit.darker, METAL)
		end
	end
end

-- One half of the front wall, with a walk on top.
local function buildFront(side)
	local from, to = GATE + 10, HALF
	local long, x = to - from, side * (from + to) / 2
	local z = FRONT - THICK / 2
	kit.solid(vec(long, WALL, THICK), at(x, WALL / 2, z), INFO.wall, CONCRETE)
	kit.solid(vec(long, 0.8, THICK + 2), at(x, WALL - 0.4, z), kit.dark, PLATE)
	kit.solid(vec(long, 3.4, 1.6), at(x, WALL + 1.7, FRONT + 0.2), kit.dark)
	for face = -1, 1, 2 do -- towards the lobby, then towards the city
		local out = z + face * THICK / 2
		kit.trim("block", vec(long, 4.4, 1.4), at(x, 2.2, out + face * 0.5), kit.dark)
		kit.trim("block", vec(long, 1, 1.8), at(x, 4.6, out + face * 0.5), kit.darker)
		kit.trim("block", vec(long, 0.8, 0.8), at(x, 17.4, out + face * 0.3), kit.darker)
		kit.glow(vec(long, 0.22, 0.3), at(x, 18.4, out + face * 0.1))
	end
	local bays = 8
	for bay = 0, bays do
		local ribX = side * (from + 2 + bay * (long - 4) / bays)
		for face = -1, 1, 2 do
			local out = z + face * THICK / 2
			kit.trim("block", vec(3.4, WALL, 2.2), at(ribX, WALL / 2, out + face * 0.8), kit.dark)
			kit.trim("wedge", vec(3.4, 4, 2), at(ribX, 2, out + face * 2.8) * CFrame.Angles(0, if face == 1 then math.pi else 0, 0), kit.darker)
		end
		if bay < bays then
			local middle = ribX + side * (long - 4) / bays / 2
			kit.trim("block", vec(12, 10.4, 0.6), at(middle, 11, z - THICK / 2 - 0.1), INFO.wall:Lerp(kit.dark, 0.45)) -- a panel set into each bay
			kit.trim("taper", vec(5.4, 3, 1.9), at(middle, WALL + 4.4, FRONT + 0.2) * CFrame.Angles(math.pi, 0, 0), kit.darker) -- battlements
		end
	end
	-- A rail on the inside, so nobody walks off by accident.
	kit.trim("block", vec(long, 0.25, 0.25), at(x, WALL + 3.4, z - THICK / 2 - 0.6), kit.darker)
	for post = 0, 12 do
		kit.trim("block", vec(0.3, 3.4, 0.3), at(side * (from + post * long / 12), WALL + 1.7, z - THICK / 2 - 0.6), kit.darker)
	end
end

-- A long banner with a chevron and a star of steel on it.
local function banner(place, high)
	kit.trim("rod", vec(7, 0.4, 0.4), place * at(0, 0.3, 0.3), BRASS, METAL)
	kit.trim("block", vec(5.8, high, 0.14), place * at(0, -high / 2, 0.3), BANNER, CLOTH)
	for side = -1, 1, 2 do
		kit.trim("block", vec(0.35, high, 0.16), place * at(side * 2.55, -high / 2, 0.32), BRASS, CLOTH)
		kit.trim("block", vec(2.4, 0.5, 0.1), place * at(side * 0.8, -high * 0.52, 0.42) * CFrame.Angles(0, 0, side * math.rad(38)), PALE, CLOTH)
		kit.trim("wedge", vec(0.14, 2, 2.9), place * at(side * 1.45, -high - 1, 0.3) * CFrame.Angles(0, side * math.pi / 2, 0) * CFrame.Angles(0, 0, math.pi), BANNER, CLOTH)
	end
	kit.trim("octo", vec(1.5, 0.12, 1.5), place * at(0, -high * 0.34, 0.42) * CFrame.Angles(math.pi / 2, math.pi / 4, 0), PALE, METAL)
end

local function buildGatehouse()
	local z = FRONT - 6
	for side = -1, 1, 2 do
		local x = side * (GATE + 5)
		kit.solid(vec(10, 38, 15), at(x, 19, z), INFO.wall, CONCRETE)
		kit.solid(vec(12, 6, 17), at(x, 3, z), kit.dark)
		kit.solid(vec(12.4, 5, 17.4), at(x, 37.5, z), kit.dark)
		kit.trim("taper", vec(11, 5, 16), at(x, 42.4, z) * CFrame.Angles(math.pi, 0, 0), kit.darker)
		for corner = -1, 1, 2 do
			kit.trim("block", vec(1.6, 34, 1.6), at(x + corner * 5, 20, z - 7.5), kit.darker)
			kit.trim("block", vec(1.6, 34, 1.6), at(x + corner * 5, 20, z + 7.5), kit.darker)
		end
		for face = -1, 1, 2 do
			kit.glow(vec(0.4, 16, 0.3), at(x, 25, z + face * 7.6))
			kit.trim("block", vec(4, 20, 0.5), at(x, 25, z + face * 7.45), kit.darker)
		end
		kit.trim("block", vec(0.6, 22, 11), at(side * (GATE - 0.2), 11, z), kit.dark)
	end
	-- What spans the way: a beam, the portcullis pulled up into it, and the names.
	kit.solid(vec(GATE * 2, 10, 11), at(0, 29, z), INFO.wall, CONCRETE)
	kit.trim("block", vec(GATE * 2, 1.6, 13), at(0, 23.6, z), kit.darker)
	for bar = -5, 5 do
		kit.trim("block", vec(0.5, 3.4, 0.5), at(bar * 2.1, 21.4, z), kit.darker, METAL)
		kit.trim("spike", vec(0.7, 1.3, 0.7), at(bar * 2.1, 19.2, z) * CFrame.Angles(math.pi, 0, 0), kit.darker, METAL)
	end
	for name, face in { ["THE CITY"] = -1, ["THE BASTION"] = 1 } do
		local sign = kit.trim("block", vec(20, 4.4, 0.6), at(0, 29.4, z + face * 5.7), rgb(18, 21, 25))
		Fixtures.text(sign, if face == 1 then Enum.NormalId.Back else Enum.NormalId.Front, name, 1.9, PALE)
	end
	kit.light(vec(0, 17, z), 30, 1.2)
end

local function buildSides()
	for side = -1, 1, 2 do
		local x = side * (HALF - 1)
		kit.solid(vec(3, 30, DEPTH), at(x, 15, MIDDLE), INFO.wall, CONCRETE)
		kit.trim("block", vec(4.6, 1.6, DEPTH), at(x, 30.4, MIDDLE), kit.darker)
		kit.trim("block", vec(1.6, 4.4, DEPTH), at(x - side * 2, 2.2, MIDDLE), kit.dark)
		kit.glow(vec(0.3, 0.22, DEPTH), at(x - side * 1.6, 24.4, MIDDLE))
		for rib = 0, 5 do
			local z = FRONT - 10 - rib * 16.6
			kit.trim("block", vec(2.6, 30, 3.4), at(x - side * 2, 15, z), kit.dark)
			if rib < 5 and rib ~= 2 then
				banner(at(x - side * 1.9, 22.6, z - 8.3) * CFrame.Angles(0, -side * math.pi / 2, 0), 11)
			end
		end
	end
	for _, x in { -40, 40, -98, 98 } do -- and on the inside of the front wall
		banner(at(x, 16.6, FRONT - THICK - 1.1) * CFrame.Angles(0, math.pi, 0), 9)
	end
end

-- The best climbers, on a frame over the way to the Spire.
local function buildBoard()
	local z = -209
	for side = -1, 1, 2 do
		local x = side * 17.4
		kit.solid(vec(4.6, 2, 4.6), at(x, 1, z), kit.darker)
		kit.solid(vec(2.4, 31, 2.8), at(x, 15.5, z), STEEL, METAL)
		for _, y in { 5, 12, 19 } do
			kit.trim("octo", vec(3.4, 0.8, 3.8), at(x, y, z), kit.darker)
		end
		kit.trim("block", vec(8, 0.9, 1.4), at(side * 14, 18.8, z) * CFrame.Angles(0, 0, side * math.rad(42)), kit.dark)
		kit.light(vec(side * 15, 15, z), 34, 1)
		kit.glow(vec(1.6, 0.2, 1.2), at(side * 15, 16.2, z))
	end
	kit.solid(vec(38, 2, 3.2), at(0, 32, z), kit.dark)
	kit.solid(vec(38, 1, 2.6), at(0, 20.6, z), kit.dark)
	local screen = kit.trim("block", vec(31, 10.4, 0.7), at(0, 26.1, z), rgb(14, 17, 21))
	board = Fixtures.text(screen, Enum.NormalId.Back, "TOP CLIMBERS", 1.35, PALE)
	kit.glow(vec(31, 0.16, 0.8), at(0, 31, z))
end

local function buildDressing()
	-- Lamps along the way, benches between them, and stone beds with dark grass.
	for side = -1, 1, 2 do
		for _, z in { -160, -206 } do
			local post = at(side * 20, 0, z)
			kit.solid(vec(3.4, 1.4, 3.4), post * at(0, 0.7, 0), kit.darker)
			kit.solid(vec(1.2, 13, 1.2), post * at(0, 7.4, 0), STEEL, METAL)
			kit.trim("block", vec(5, 0.6, 1.5), post * at(-side * 1.6, 13.8, 0), kit.darker)
			kit.glow(vec(3, 0.2, 0.9), post * at(-side * 2.2, 13.4, 0))
			kit.light(vec(side * 17.8, 12, z), 28, 1.1)
		end
		for _, z in { -170, -178 } do
			local seat = at(side * 21, 0, z)
			kit.solid(vec(2.4, 0.6, 6), seat * at(0, 1.7, 0), rgb(74, 62, 52), Enum.Material.WoodPlanks)
			kit.trim("block", vec(1.8, 1.4, 0.8), seat * at(0, 0.7, -2.2), kit.darker)
			kit.trim("block", vec(1.8, 1.4, 0.8), seat * at(0, 0.7, 2.2), kit.darker)
		end
		local bed = at(side * 31, 0, -174)
		kit.solid(vec(11, 1.8, 16), bed * at(0, 0.9, 0), kit.dark, SLATE)
		kit.trim("block", vec(9.6, 0.3, 14.6), bed * at(0, 1.8, 0), rgb(58, 74, 52), Enum.Material.Grass)
		for _, rock in { { -2, -4, 2, 2.8 }, { 1.6, 1, 2.6, 4 }, { -1.4, 4.6, 1.8, 2.2 } } do
			kit.trim("spike", vec(rock[3], rock[4], rock[3]), bed * at(rock[1], 1.6 + rock[4] / 2, rock[2]) * CFrame.Angles(random:NextNumber(-0.14, 0.14), random:NextNumber(0, 3), random:NextNumber(-0.14, 0.14)), rgb(62, 66, 74), Enum.Material.Basalt)
		end
	end
	-- Crates and drums where they would be left standing.
	for _, stack in { { -118, -228, 8 }, { 42, -226, -12 }, { -34, -147, 20 }, { 30, -146, -8 }, { 160, -148, 14 }, { -160, -222, 0 } } do
		local place = at(stack[1], 0, stack[2]) * CFrame.Angles(0, math.rad(stack[3]), 0)
		kit.solid(vec(5, 4, 4), place * at(0, 2, 0), rgb(84, 90, 82))
		kit.trim("block", vec(5.3, 0.5, 4.3), place * at(0, 1.1, 0), kit.darker)
		kit.trim("block", vec(5.3, 0.5, 4.3), place * at(0, 3.1, 0), kit.darker)
		kit.solid(vec(3.6, 2.8, 3), place * at(-0.4, 5.4, 0.2) * CFrame.Angles(0, 0.3, 0), rgb(96, 86, 72))
		local drum = place * at(4.6, 0, 0.6)
		kit.drum(drum.X, 1.9, drum.Z, 2.8, 3.8, rgb(112, 66, 48), METAL, true)
	end
end

local function updateBoard()
	local players = Players:GetPlayers()
	table.sort(players, function(a, b)
		local floorA, floorB = a:GetAttribute("Highest") or 1, b:GetAttribute("Highest") or 1
		if floorA ~= floorB then
			return floorA > floorB
		end
		return (a:GetAttribute("Level") or 1) > (b:GetAttribute("Level") or 1)
	end)
	local lines = { "TOP CLIMBERS" }
	for place = 1, math.min(#players, 5) do
		local player = players[place]
		table.insert(lines, string.format("%d. %s   Floor %d   Lv %d", place, player.DisplayName, math.min(player:GetAttribute("Highest") or 1, #Floors.list), player:GetAttribute("Level") or 1))
	end
	board.Text = table.concat(lines, "\n")
end

-- Just inside the gate, facing the Spire.
function Bastion.spawnPoint()
	return CFrame.new(Layout.SPAWN + vec(random:NextNumber(-8, 8), 0, 0))
end

function Bastion.start()
	Shapes.load()
	folder = Instance.new("Folder")
	folder.Name = "Bastion"
	kit = FloorKit.new(folder, Vector3.zero, INFO, WALL)
	buildGround()
	buildFront(-1)
	buildFront(1)
	buildGatehouse()
	buildSides()
	buildBoard()
	buildDressing()
	Halls.build(folder)
	Yard.build(folder)
	folder.Parent = Buildings.map
	-- These wait for the armor's models to load.
	task.spawn(Safe.call, "Statues", Statues.build, folder)
	task.spawn(Safe.call, "Keepers", Keepers.build, folder)
	Yard.start()
	Safe.loop("Bastion", 2, updateBoard)
end

return Bastion
