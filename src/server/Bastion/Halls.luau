-- The shops: where weapons are sold, the forge, the Enchanter's sanctum and the shrine of
-- the elements. Each lights up in a colour of its own, so they are easy to find.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Elements = require(ReplicatedStorage.Shared.Elements)
local Layout = require(ReplicatedStorage.Shared.Bastion)
local Broadcast = require(script.Parent.Parent.Broadcast)
local Fixtures = require(script.Parent.Parent.Fixtures)
local FloorKit = require(script.Parent.Parent.FloorKit)

local at, vec, rgb = CFrame.new, Vector3.new, Color3.fromRGB
local METAL, PLATE, NEON, SLATE, BASALT = Enum.Material.Metal, Enum.Material.DiamondPlate, Enum.Material.Neon, Enum.Material.Slate, Enum.Material.Basalt
local WALL, PALE, STEEL, BLACK = rgb(126, 128, 132), rgb(236, 240, 244), rgb(92, 99, 109), rgb(18, 21, 25)
local BLUE, AMBER, GOLD = rgb(92, 134, 164), rgb(176, 84, 30), rgb(168, 142, 78) -- dim, so that they glow softly
local FACE = Enum.NormalId.Back -- of a sign, towards the city
local STATIONS = Layout.STATIONS

local Halls = {}

local folder

local function kitOf(glow)
	return FloorKit.new(folder, Vector3.zero, { wall = WALL, glow = glow }, 22)
end

-- Something that can be used: opens a page of the menu for whoever holds the key.
local function station(kit, position, action, object, page, detail)
	local spot = kit.trim("block", Vector3.one, at(position))
	spot.Transparency = 1
	return Fixtures.prompt(spot, action, object, function(player)
		Broadcast.to(player, "station", page, detail)
	end)
end

-- Four posts, a roof that leans forward like a visor, and the name over the front.
local function shelter(kit, x, z, wide, deep, high, name)
	local front, back = z + deep / 2, z - deep / 2
	kit.trim("block", vec(wide + 2, 0.24, deep + 2), at(x, 0.08, z), rgb(66, 71, 79), PLATE)
	for side = -1, 1, 2 do
		for _, end_ in { front, back } do
			local post = at(x + side * wide / 2, 0, end_)
			kit.solid(vec(3.2, high, 3.2), post * at(0, high / 2, 0), kit.dark)
			kit.trim("octo", vec(4.8, 2.4, 4.8), post * at(0, 1.2, 0), kit.darker)
			kit.trim("octo", vec(4.6, 1.2, 4.6), post * at(0, high - 3, 0), kit.darker)
		end
		kit.glow(vec(0.3, high - 7, 0.24), at(x + side * wide / 2, high / 2 - 0.6, front + 1.65))
		kit.trim("block", vec(1.2, 1.4, deep + 2), at(x + side * wide / 2, high - 0.8, z), kit.darker)
		kit.trim("block", vec(7, 1, 1.4), at(x + side * (wide / 2 - 3.2), high - 3.4, front) * CFrame.Angles(0, 0, -side * math.rad(40)), kit.darker)
	end
	local slope = at(x, high + 1.4, z) * CFrame.Angles(math.rad(5), 0, 0)
	kit.solid(vec(wide + 7, 1.2, deep + 6), slope, kit.dark)
	for beam = -2, 2 do
		kit.trim("block", vec(1.4, 0.8, deep + 7), slope * at(beam * wide / 4.4, 0.9, 0), kit.darker)
	end
	local fascia = at(x, high + 0.4, front + 3.2)
	kit.trim("block", vec(wide + 7.4, 4, 0.9), fascia, kit.darker)
	kit.glow(vec(wide + 7.4, 0.2, 1), fascia * at(0, -2.05, 0))
	local sign = kit.trim("block", vec(wide * 0.72, 3, 0.5), fascia * at(0, 0.1, 0.4), BLACK)
	Fixtures.text(sign, FACE, name, 1.7, PALE)
	kit.solid(vec(wide, high, 1.4), at(x, high / 2, back - 0.2), WALL, SLATE)
	kit.light(vec(x - wide / 4, high - 3, z), 30, 1.2, rgb(255, 236, 206))
	kit.light(vec(x + wide / 4, high - 3, z), 30, 1.2, rgb(255, 236, 206))
end

local function buildArms()
	local kit = kitOf(BLUE)
	local x, z = STATIONS.Weapons.X, -219
	shelter(kit, x, z, 56, 22, 16, "ARMORY")
	-- A rack of spare blades on the back wall.
	for index = -9, 9 do
		if math.abs(index) > 1 then
			local spot = at(x + index * 2.7, 10.6, z - 10.2) * CFrame.Angles(0, 0, math.rad(if index % 2 == 0 then 4 else -4))
			kit.trim("block", vec(0.34, 5.6, 0.12), spot, rgb(98, 104, 114), METAL)
			kit.trim("block", vec(1.2, 0.24, 0.3), spot * at(0, -2.9, 0), kit.darker, METAL)
			kit.trim("block", vec(0.26, 1.4, 0.26), spot * at(0, -3.7, 0), rgb(58, 44, 38))
		end
	end
	for _, y in { 6.8, 12.6 } do
		kit.trim("block", vec(53, 0.5, 0.8), at(x, y, z - 10.1), kit.darker)
	end
	-- The four stands. The weapons on them are put there by every screen (client/Lobby).
	for name, position in Layout.STANDS do
		local foot = at(position.X, 0, position.Z)
		kit.solid(vec(6.4, 1.2, 6.4), foot * at(0, 0.6, 0), kit.darker)
		kit.drum(position.X, 1.9, position.Z, 4.6, 1.4, kit.dark, nil, true)
		kit.glow(vec(4.4, 0.18, 0.2), foot * at(0, 1.24, 3.1))
		station(kit, vec(position.X, 3, position.Z + 2), "Look at this weapon", name, "Upgrades", name)
	end
	station(kit, STATIONS.Weapons + vec(0, 3, 0), "Weapons and moves", "Quartermaster", "Loadout")
end

return Halls
