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
	return FloorKit.new(folder, Vector3.zero, { wall = WALL, glow = glow, skin = { paint = METAL } }, 22)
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

local function buildForge()
	local fire = rgb(255, 146, 70)
	local kit = kitOf(AMBER)
	local x, z = STATIONS.Forge.X, -219
	shelter(kit, x, z, 56, 22, 16, "FORGE")
	-- The furnace: a squat tower of black stone with a mouth full of fire, and its chimney.
	kit.solid(vec(16, 13, 8), at(x, 6.5, -227.4), rgb(52, 48, 48), BASALT)
	kit.trim("octo", vec(19, 3, 10), at(x, 1.5, -227.4), kit.darker, BASALT)
	kit.trim("octo", vec(18, 1.6, 9.6), at(x, 12.6, -227.4), kit.darker)
	kit.solid(vec(9, 30, 5), at(x, 28, -229), rgb(58, 54, 54), BASALT)
	for _, y in { 20, 30, 42 } do
		kit.trim("octo", vec(10.6, 1.6, 6.6), at(x, y, -229), kit.darker)
	end
	kit.trim("block", vec(9, 6.4, 0.5), at(x, 5.6, -223.3), rgb(150, 44, 10), NEON)
	kit.trim("block", vec(6, 3.6, 0.6), at(x, 4.8, -223.25), rgb(214, 96, 26), NEON)
	for bar = -2, 2 do
		kit.trim("block", vec(0.5, 6.8, 0.6), at(x + bar * 2, 5.6, -222.9), kit.darker, METAL)
	end
	kit.trim("octo", vec(11.6, 1.4, 1.4), at(x, 9.4, -223), kit.darker)
	local mouth = kit.trim("block", vec(8, 1, 1), at(x, 3.4, -222.6))
	mouth.Name, mouth.Transparency = "ForgeMouth", 1 -- client/Lobby lights the fire here
	kit.light(vec(x, 6, -219), 34, 2.2, fire)
	-- The anvil, on a block.
	kit.solid(vec(3.4, 2.4, 2.8), at(x, 1.2, STATIONS.Forge.Z), rgb(64, 52, 44), Enum.Material.WoodPlanks)
	kit.trim("taper", vec(2, 0.9, 1.7), at(x, 2.8, STATIONS.Forge.Z) * CFrame.Angles(math.pi, 0, 0), rgb(70, 73, 80), METAL)
	kit.trim("block", vec(4.2, 0.8, 1.7), at(x, 3.6, STATIONS.Forge.Z), rgb(84, 88, 96), METAL)
	kit.trim("wedge", vec(1.2, 0.7, 1.9), at(x + 2.9, 3.62, STATIONS.Forge.Z) * CFrame.Angles(0, -math.pi / 2, math.pi), rgb(84, 88, 96), METAL)
	local ingot = kit.trim("block", vec(1.8, 0.2, 0.4), at(x - 0.5, 4.1, STATIONS.Forge.Z), rgb(214, 92, 28), NEON)
	ingot.Name = "Ingot"
	-- Water to cool things in, bars of metal, and tools on the wall.
	kit.solid(vec(9, 3, 4), at(x - 19, 1.5, -214), kit.dark, METAL)
	kit.trim("block", vec(8.2, 0.2, 3.2), at(x - 19, 2.95, -214), rgb(38, 58, 66))
	for row = 0, 2 do
		for bar = 0, 3 - row do
			kit.trim("taper", vec(3.4, 0.9, 1.3), at(x + 19, 0.6 + row * 0.95, -219 + (bar - (3 - row) / 2) * 1.5), if (bar + row) % 3 == 0 then rgb(176, 132, 74) else rgb(126, 132, 142), METAL)
		end
	end
	for index = 0, 6 do
		local hook = at(x - 24.6 + index * 2.2, 9, -229)
		kit.trim("block", vec(0.24, 4.4, 0.24), hook, rgb(70, 56, 46))
		kit.trim("block", vec(1.5, 0.9, 0.8), hook * at(0, 2, 0), if index % 2 == 0 then STEEL else kit.darker, METAL)
	end
	for side = -1, 1, 2 do -- chains with hooks
		for link = 0, 6 do
			kit.trim("block", vec(0.16, 0.7, 0.4), at(x + side * 11, 14.4 - link * 0.66, -216) * CFrame.Angles(0, link * math.pi / 2, 0), rgb(60, 62, 68), METAL)
		end
	end
	station(kit, STATIONS.Forge + vec(0, 3, 1), "Forge your gear", "Smith", "Forge")
end

local function buildSanctum()
	local pale = rgb(253, 226, 150)
	local kit = kitOf(GOLD)
	local spot = STATIONS.Enchant
	local x, z = spot.X, spot.Z
	for step, across in { 34, 29, 24 } do
		kit.drum(x, step * 0.35 - 0.17, z, across, step * 0.7 - 0.36, if step % 2 == 1 then rgb(70, 75, 84) else rgb(96, 102, 112), SLATE, true)
	end
	kit.ring(x, z, 16.2, GOLD)
	-- Standing stones around it, each with one line of script.
	for index = 0, 7 do
		if index ~= 6 and index ~= 5 then -- open towards the middle of the lobby
			local angle = index / 8 * math.pi * 2 + math.rad(22.5)
			local stone = at(x, 0, z) * CFrame.Angles(0, -angle, 0) * at(0, 0, -13.4)
			local high = if index % 2 == 0 then 15 else 11.5
			kit.solid(vec(3.4, high, 2), stone * at(0, high / 2, 0) * CFrame.Angles(math.rad(-4), 0, 0), rgb(58, 62, 71), SLATE)
			kit.trim("spike", vec(3.4, 4, 2), stone * at(0, high + 1.6, -0.5) * CFrame.Angles(math.rad(-4), 0, 0), rgb(58, 62, 71), SLATE)
			for mark = 0, 3 do
				kit.glow(vec(if mark % 2 == 0 then 1.2 else 0.24, 0.24, 0.2), stone * at((mark % 3 - 1) * 0.4, high * (0.3 + mark * 0.14), 1.2))
			end
		end
	end
	kit.solid(vec(4.4, 3, 4.4), at(x, 2.4, z), rgb(52, 56, 64), SLATE)
	kit.trim("octo", vec(5.4, 0.7, 5.4), at(x, 4, z), kit.darker)
	kit.glow(vec(3.4, 0.16, 3.4), at(x, 4.36, z))
	local crystal = kit.trim("block", Vector3.one, at(x, 8.4, z))
	crystal.Name, crystal.Transparency = "Crystal", 1 -- client/Lobby makes it float
	kit.light(vec(x, 9, z), 36, 1.6, pale)
	local sign = kit.trim("block", vec(17, 3, 0.6), at(x, 22, z - 13.4), BLACK)
	Fixtures.text(sign, FACE, "ENCHANT", 1.7, PALE)
	for side = -1, 1, 2 do
		kit.trim("block", vec(0.7, 23.6, 0.7), at(x + side * 8.9, 11.8, z - 13.6), kit.darker, METAL)
	end
	kit.glow(vec(17, 0.18, 0.7), at(x, 20.4, z - 13.4))
	station(kit, vec(x - 3.4, 4, z), "Enchant your gear", "Archivist", "Enchant")
end

local function buildShrine()
	local spot = STATIONS.Elements
	local kit = kitOf(rgb(214, 220, 228))
	kit.trim("octo", vec(34, 0.5, 13), at(spot.X, 0.25, spot.Z - 1), rgb(74, 79, 88), SLATE)
	for index, name in Elements.ORDER do
		local element = Elements.list[name]
		local place = at(spot.X + (index - 2) * 10.5, 0, spot.Z + (if index == 2 then 1.8 else 0))
		kit.solid(vec(5.4, 1.6, 5.4), place * at(0, 0.8, 0), kit.darker)
		kit.solid(vec(3.2, 11, 3.2), place * at(0, 7, 0), rgb(56, 60, 68), if name == "Rock" then BASALT else SLATE)
		for side = -1, 1, 2 do
			kit.trim("block", vec(0.8, 9.6, 3.8), place * at(side * 1.7, 6.6, 0), kit.dark)
			kit.trim("block", vec(0.24, 8, 0.2), place * at(side * 0.7, 6.6, -1.7), element.color, NEON)
		end
		kit.trim("octo", vec(4.6, 1, 4.6), place * at(0, 12.8, 0), kit.darker)
		local orb = kit.trim("block", Vector3.one, place * at(0, 15.6, 0))
		orb.Name, orb.Transparency = "Orb", 1
		orb:SetAttribute("Element", name)
		station(kit, (place * at(0, 4, -4)).Position, name, "Element", "Elements", name)
	end
end

-- Lines in the ground that lead from the middle to each shop, in its colour.
local function buildPaths()
	for page, info in {
		Weapons = { BLUE, { vec(-13.6, 0.06, -190), vec(-79, 0.06, -190), vec(-79, 0.06, -207) } },
		Forge = { AMBER, { vec(13.6, 0.06, -191), vec(79, 0.06, -191), vec(79, 0.06, -207) } },
		Enchant = { GOLD, { vec(13.6, 0.06, -188.6), vec(126, 0.06, -188.6) } },
	} do
		kitOf(info[1]).conduit(info[2], if page == "Enchant" then 0.24 else 0.3)
	end
end

function Halls.build(parent)
	folder = parent
	buildArms()
	buildForge()
	buildSanctum()
	buildShrine()
	buildPaths()
end

return Halls
