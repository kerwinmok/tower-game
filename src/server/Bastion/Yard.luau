-- What there is to play with in the Bastion: the training yard, the pads that throw you
-- over the wall, the supply cache, and a table with the Spire on it.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Floors = require(ReplicatedStorage.Shared.Floors)
local Layout = require(ReplicatedStorage.Shared.Bastion)
local Broadcast = require(script.Parent.Parent.Broadcast)
local Cache = require(script.Parent.Parent.Cache)
local Fixtures = require(script.Parent.Parent.Fixtures)
local FloorKit = require(script.Parent.Parent.FloorKit)
local Mobs = require(script.Parent.Parent.Mobs)

local at, vec, rgb = CFrame.new, Vector3.new, Color3.fromRGB
local METAL, PLATE, NEON = Enum.Material.Metal, Enum.Material.DiamondPlate, Enum.Material.Neon
local WALL, PALE, STEEL, BLACK = rgb(122, 128, 138), rgb(236, 240, 244), rgb(92, 99, 109), rgb(18, 21, 25)
local AMBER = rgb(176, 128, 58)

local Yard = {}

local folder

local function buildTraining()
	local kit = FloorKit.new(folder, Vector3.zero, { wall = WALL, glow = AMBER }, 22)
	local x, z = -152, -188
	kit.trim("block", vec(30, 0.2, 48), at(x, 0.08, z), rgb(70, 66, 60), Enum.Material.Fabric)
	for side = -1, 1, 2 do
		kit.trim("block", vec(0.8, 0.5, 48), at(x + side * 15, 0.2, z), kit.darker)
		kit.trim("block", vec(30, 0.5, 0.8), at(x, 0.2, z + side * 24), kit.darker)
		kit.solid(vec(1.6, 9, 1.6), at(x + 15, 4.5, z + side * 24), STEEL, METAL)
		kit.trim("octo", vec(2.6, 1, 2.6), at(x + 15, 9, z + side * 24), kit.darker)
		kit.glow(vec(0.9, 0.5, 0.9), at(x + 15, 9.8, z + side * 24))
	end
	for _, dummy in Layout.DUMMIES do
		kit.drum(dummy.at.X, 0.2, dummy.at.Z, 7, 0.4, kit.darker, METAL)
		kit.ring(dummy.at.X, dummy.at.Z, 5, AMBER)
	end
	-- A screen that counts how hard you hit. Every player sees their own (client/Lobby).
	local screen = kit.trim("block", vec(0.7, 8, 20), at(-164.6, 12.6, z), BLACK)
	screen.Name = "DamageBoard"
	kit.trim("block", vec(1.4, 1, 21.4), at(-164.8, 17, z), kit.darker)
	kit.trim("block", vec(1.4, 1, 21.4), at(-164.8, 8.2, z), kit.darker)
	Fixtures.text(screen, Enum.NormalId.Right, "TRAINING YARD", 1.7, PALE)
	kit.light(vec(x, 14, z), 40, 1, rgb(255, 226, 180))
	-- Practice swords in a rack.
	kit.solid(vec(1.6, 4.4, 9), at(-139, 2.2, -207), kit.dark)
	for index = -3, 3 do
		kit.trim("block", vec(0.2, 4.6, 0.3), at(-138, 3.4, -207 + index * 1.2) * CFrame.Angles(0, 0, math.rad(-9)), rgb(120, 96, 70), Enum.Material.Wood)
	end
end

local function buildPads()
	local kit = FloorKit.new(folder, Vector3.zero, { wall = WALL, glow = rgb(92, 150, 182) }, 22)
	for _, pad in Layout.PADS do
		local place = at(pad.at)
		local turn = CFrame.lookAt(Vector3.zero, (pad.to - pad.at) * vec(1, 0, 1)).Rotation
		kit.drum(pad.at.X, pad.at.Y + 0.15, pad.at.Z, Layout.PAD * 2, 0.4, kit.darker, METAL)
		kit.drum(pad.at.X, pad.at.Y + 0.24, pad.at.Z, Layout.PAD * 1.6, 0.4, STEEL, PLATE)
		for index = 0, 2 do -- arrows that point the way
			for side = -1, 1, 2 do
				kit.trim("block", vec(2.6, 0.1, 0.5), place * turn * at(side * 0.95, 0.48, 1.6 - index * 1.5) * CFrame.Angles(0, side * math.rad(-32), 0), kit.glowColor, NEON)
			end
		end
	end
end

local function buildCache()
	local kit = FloorKit.new(folder, Vector3.zero, { wall = WALL, glow = rgb(134, 214, 150) }, 22)
	local place = at(Layout.STATIONS.Cache) * CFrame.Angles(0, math.rad(24), 0)
	kit.solid(vec(9, 0.8, 7), place * at(0, 0.4, 0), kit.darker)
	kit.solid(vec(6.4, 3, 4.2), place * at(0, 2.2, 0), rgb(72, 80, 74))
	kit.trim("octo", vec(4.6, 6.8, 2), place * at(0, 4, 0) * CFrame.Angles(0, 0, math.pi / 2), rgb(84, 94, 86))
	for side = -1, 1, 2 do
		kit.trim("block", vec(0.7, 4.4, 4.8), place * at(side * 2.4, 2.6, 0), kit.darker, METAL)
		kit.trim("block", vec(1.4, 0.4, 0.5), place * at(side * 3.7, 2.8, 0), STEEL, METAL)
	end
	local lamp = kit.trim("block", vec(2.4, 0.5, 0.2), place * at(0, 2.9, 2.2), rgb(134, 214, 150), NEON)
	lamp.Name = "CacheLamp"
	local sign = kit.trim("block", vec(8, 1.8, 0.3), place * at(0, 7.4, -1), BLACK)
	sign.Name = "CacheSign"
	Fixtures.text(sign, Enum.NormalId.Back, "SUPPLIES", 0.8, PALE)
	kit.trim("block", vec(0.4, 3, 0.4), place * at(0, 5.6, -1.1), kit.darker, METAL)
	local spot = kit.trim("block", Vector3.one, place * at(0, 4, 3))
	spot.Transparency = 1
	Fixtures.prompt(spot, "Open the supply cache", "Supplies", Cache.open)
end

-- A table with the Spire on it, made of light. Floors can be chosen here too.
local function buildTable()
	local kit = FloorKit.new(folder, Vector3.zero, { wall = WALL, glow = rgb(92, 134, 164) }, 22)
	local spot = Layout.STATIONS.Floors
	local place = at(spot)
	kit.solid(vec(5, 2.4, 5), place * at(0, 1.2, 0), kit.darker)
	kit.drum(spot.X, 2.8, spot.Z, 10, 0.8, kit.dark, METAL, true)
	kit.ring(spot.X, spot.Z, 6.4, kit.glowColor)
	for number, info in Floors.list do
		local wide, y = 5.6 - number * 0.9, 3.4 + (number - 1) * 2.3
		local color = info.glow:Lerp(rgb(20, 24, 30), 0.3)
		for _, layer in { { "octo", vec(wide, 1.7, wide), 0.95, 0.72 }, { "octo", vec(wide + 0.3, 0.12, wide + 0.3), 0.1, 0.1 }, { "block", vec(wide * 0.34, 0.7, wide * 0.34), 0.55, 0.3 } } do
			kit.trim(layer[1], layer[2], place * at(0, y + layer[3], 0), color, NEON).Transparency = layer[4]
		end
	end
	kit.trim("spike", vec(1.4, 2.4, 1.4), place * at(0, 3.4 + #Floors.list * 2.3 + 1.2, 0), kit.glowColor, NEON).Transparency = 0.4
	local middle = kit.trim("block", Vector3.one, place * at(0, 3, 0))
	middle.Transparency = 1
	Fixtures.prompt(middle, "Choose a floor", "The Spire", function(player)
		Broadcast.to(player, "station", "Floors")
	end)
end

function Yard.build(parent)
	folder = parent
	buildTable()
	buildTraining()
	buildPads()
	buildCache()
end

function Yard.start()
	for _, dummy in Layout.DUMMIES do
		Mobs.spawn(dummy.kind, 1, dummy.at, { stays = true, facing = Vector3.xAxis })
	end
end

return Yard
