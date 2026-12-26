--[[
	The Spire's floors. Anything past the end of this list is not built yet.

	level is what the enemies fight at, scale how tough the walls are, and
	sealLevel the player level whose plain punch can just dent the Seal. reward (XP)
	and shards are paid for the first clear, and a share of them after that.

	Every floor is three sections and a boss, opened one after another by beating enemies:
	sections has their names. loot is the floor whose gear is found there, if not its own. height is how much room there is above the ground, and depth how
	far below it a floor may go.
]]

local rgb = Color3.fromRGB
local Material = Enum.Material

local Floors = {}

Floors.SIZE = 432 -- inside walls, in studs
Floors.DEPTH = 34 -- how far a floor may go below its ground
Floors.SPACING = 395
Floors.TOTAL = 10
Floors.TOWER = Vector3.new(0, 0, -465) -- centre of the tower's base
Floors.WIDTH = 460

function Floors.origin(number)
	return Floors.TOWER + Vector3.new(0, 60 + (number - 1) * Floors.SPACING, 0)
end

-- Which part of the world a position is in: 0 for the city, or a floor's number.
function Floors.areaAt(position)
	local offset = position - Floors.TOWER
	if math.abs(offset.X) > Floors.WIDTH / 2 or math.abs(offset.Z) > Floors.WIDTH / 2 or offset.Y < 20 then
		return 0
	end
	return math.clamp((offset.Y - 20) // Floors.SPACING + 1, 1, Floors.TOTAL)
end

-- The space players may be in, as two opposite corners.
function Floors.bounds(area)
	if area == 0 then
		return Vector3.new(-370, -40, -234), Vector3.new(370, 240, 1238) -- the city and the Sprawl
	end
	local info = Floors.list[area]
	local origin, half = Floors.origin(area), Floors.SIZE / 2 - 1
	return origin - Vector3.new(half, Floors.DEPTH, half), origin + Vector3.new(half, if info then info.height else 120, half)
end

-- The level of the enemies in an area.
function Floors.levelOf(area)
	local info = Floors.list[area]
	return if info then info.level else 2
end

--[[
	How the light and the air look in the city, and inside each floor:
		latitude           which way the sun passes, if not the usual one
		density, air       how soon far things fade, and the colour they fade into
		haze, glare, decay the glow around the sun, and the sky on the other side of it
		bounce, shine      how much of the sky's light is on everything, and mirrored in it
		motes, mist        what drifts through the air: specks, and thin fog over the ground
		rises              specks that fly up like embers, instead of floating
]]
Floors.cityMood = { -- the last hour of sun
	clock = 16.85, brightness = 3.1, warmth = rgb(255, 178, 108), ambient = rgb(60, 58, 74), outdoor = rgb(108, 104, 126),
	density = 0.33, offset = 0.2, haze = 2.2, glare = 0.36, air = rgb(232, 194, 160), decay = rgb(112, 100, 128),
	tint = rgb(255, 248, 238), contrast = 0.1, saturation = 0.1, bloom = 0.75, rays = 0.15,
	bounce = 0.6, shine = 1, motes = rgb(255, 222, 170), mist = rgb(236, 204, 176),
}

Floors.list = {
	{ -- steel in the low sun that falls in through the front
		name = "Hangar Bay", height = 120, sections = { "Landing Bay", "Cargo Hold", "Engine Shop", "Launch Pad" },
		about = "Open to the sky. Cranes, a test engine, and a long way down.", level = 3, scale = 1.4, kills = 12, alive = 8, sealLevel = 4,
		mobs = { Squire = 5, Reaver = 2, Sentinel = 2 }, boss = "Bulwark", bossLevel = 6, bossTitle = "Orn, the Dock Warden", bossSize = 1.75, reward = 400, shards = 250,
		ground = rgb(148, 152, 157), wall = rgb(140, 152, 167), glow = rgb(150, 210, 255),
		skin = {
			ground = Material.Concrete, wall = Material.Metal, paint = Material.Concrete,
			wear = { tone = rgb(148, 152, 157), slabs = 90, materials = { Material.DiamondPlate, Material.Metal, Material.Concrete, Material.Rubber }, cracks = 16, stains = 22, puddles = 9 },
		},
		mood = {
			clock = 15, latitude = 78, brightness = 3.5, warmth = rgb(255, 196, 132), ambient = rgb(172, 182, 200), outdoor = rgb(172, 182, 200),
			density = 0.24, haze = 1.1, glare = 0.3, air = rgb(190, 196, 206), decay = rgb(120, 134, 156), tint = rgb(250, 249, 250), contrast = 0.13, saturation = 0.06, bloom = 0.7, rays = 0.13,
			bounce = 0.45, shine = 0.8, motes = rgb(255, 232, 200), mist = rgb(190, 200, 212),
		},
	},
	{ -- black iron lit by molten metal
		name = "The Foundry", height = 130, sections = { "The Slag Yard", "The Rolling Mill", "The Casting Line", "The Crucible" },
		about = "Islands in a lake of molten metal. Watch the presses.", level = 7, scale = 2.6, kills = 18, alive = 10, sealLevel = 8,
		mobs = { Squire = 4, Reaver = 2.5, Sentinel = 2, Bulwark = 1.2 }, boss = "Vanguard", bossLevel = 10, bossTitle = "Varric, the Forgemaster", bossSize = 1.75, reward = 1200, shards = 650,
		ground = rgb(108, 98, 92), wall = rgb(124, 100, 88), glow = rgb(246, 126, 58),
		skin = {
			ground = Material.Slate, wall = Material.Brick, paint = Material.Basalt,
			wear = { tone = rgb(108, 98, 92), slabs = 100, materials = { Material.Cobblestone, Material.Metal, Material.DiamondPlate, Material.Basalt }, cracks = 22, stains = 30 },
		},
		mood = {
			clock = 15.8, brightness = 2.4, ambient = rgb(146, 116, 100), outdoor = rgb(158, 126, 106),
			density = 0.27, haze = 1, air = rgb(150, 78, 44), tint = rgb(255, 240, 224), contrast = 0.14, saturation = 0.06, bloom = 1,
			bounce = 0.14, shine = 0.45, motes = rgb(255, 158, 66), mist = rgb(120, 74, 52), rises = true,
		},
	},
	{ -- white panels around a teal core
		name = "Reactor Core", height = 300, sections = { "Coolant Floor", "The Server Ring", "The High Platforms", "The Crown" },
		about = "A climb up the core, on lifts of light. Jump over its pulse.", level = 11, scale = 4.2, kills = 24, alive = 12, sealLevel = 12,
		mobs = { Squire = 3, Reaver = 2.5, Sentinel = 2, Bulwark = 1.5, Vanguard = 1.8 }, boss = "Regent", bossLevel = 14, reward = 3000, shards = 1400,
		ground = rgb(148, 158, 162), wall = rgb(156, 170, 176), glow = rgb(104, 236, 214),
		skin = {
			ground = Material.Marble, wall = Material.CeramicTiles, paint = Material.Metal,
			wear = { tone = rgb(148, 158, 162), slabs = 90, materials = { Material.CeramicTiles, Material.Granite, Material.Metal, Material.DiamondPlate }, cracks = 8, stains = 6, puddles = 8 },
		},
		mood = {
			clock = 13.2, brightness = 1.8, ambient = rgb(142, 149, 155), outdoor = rgb(150, 157, 163),
			density = 0.22, haze = 0.6, air = rgb(138, 164, 169), tint = rgb(240, 253, 250), contrast = 0.15, saturation = 0.02, bloom = 0.9,
			bounce = 0.2, shine = 0.7, motes = rgb(150, 246, 230), mist = rgb(132, 186, 188),
		},
	},
	{ -- a garden gone wild, green and misty
		name = "The Overgrowth", height = 120, sections = { "The Nursery", "The Deep Wood", "The Hollow", "The Clearing" },
		about = "A garden gone wild. It grows differently every time.", level = 14, scale = 5.4, kills = 27, alive = 12, sealLevel = 15, loot = 3,
		mobs = { Squire = 3, Reaver = 3.5, Sentinel = 1.8, Drone = 2, Bulwark = 1.3, Vanguard = 1.3 }, boss = "Bulwark", bossLevel = 17, bossTitle = "Harrow, the Treebreaker", bossSize = 1.95, reward = 5200, shards = 2400,
		ground = rgb(84, 92, 74), wall = rgb(116, 126, 116), glow = rgb(126, 176, 92),
		skin = { ground = Material.Ground, wall = Material.Metal, paint = Material.Concrete },
		mood = {
			clock = 15.6, brightness = 2.7, warmth = rgb(236, 196, 140), ambient = rgb(72, 86, 82), outdoor = rgb(108, 128, 122),
			density = 0.36, haze = 2, glare = 0.24, air = rgb(158, 182, 168), decay = rgb(74, 96, 92), tint = rgb(243, 252, 244), contrast = 0.12, saturation = 0.06, bloom = 0.8, rays = 0.2,
			bounce = 0.5, shine = 0.6, motes = rgb(206, 232, 150), mist = rgb(170, 194, 182),
		},
	},
}

return Floors
