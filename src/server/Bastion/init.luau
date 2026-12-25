--[[
	The Bastion: the walled lobby at the foot of the Spire. This file builds the ground, the
	walls and the gatehouse; Halls has the shops, Yard the things to play with, Keepers the
	people and Statues the two giants at the gate. shared/Bastion says where it all is.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Layout = require(ReplicatedStorage.Shared.Bastion)
local Shapes = require(ReplicatedStorage.Shared.Shapes)
local Buildings = require(script.Parent.Buildings)
local Fixtures = require(script.Parent.Fixtures)
local FloorKit = require(script.Parent.FloorKit)
local Safe = require(script.Parent.Safe)
local Halls = require(script.Halls)
local Keepers = require(script.Keepers)
local Statues = require(script.Statues)
local Yard = require(script.Yard)

local at, vec, rgb = CFrame.new, Vector3.new, Color3.fromRGB
local METAL, PLATE, CONCRETE, CLOTH, SLATE = Enum.Material.Metal, Enum.Material.DiamondPlate, Enum.Material.Concrete, Enum.Material.Fabric, Enum.Material.Slate
local INFO = { wall = rgb(126, 128, 132), glow = rgb(92, 134, 164) }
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

return Bastion
