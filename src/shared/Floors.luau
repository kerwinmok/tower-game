--[[
	The Spire's floors. Anything past the end of this list is not built yet.

	level is what the enemies fight at, scale how tough the walls are, and
	sealLevel the player level whose plain punch can just dent the Seal. reward (XP)
	and shards are paid for the first clear, and a share of them after that.
]]

local rgb = Color3.fromRGB

local Floors = {}

Floors.SIZE = 432 -- inside walls, in studs
Floors.HEIGHT = 120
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
		return Vector3.new(-168, -4, -234), Vector3.new(168, 150, 133)
	end
	local origin, half = Floors.origin(area), Floors.SIZE / 2 - 1
	return origin - Vector3.new(half, 4, half), origin + Vector3.new(half, Floors.HEIGHT, half)
end

-- The level of the enemies in an area.
function Floors.levelOf(area)
	local info = Floors.list[area]
	return if info then info.level else 2
end

-- How the light looks in the city, and inside each floor.
Floors.cityMood = {
	clock = 14.6, brightness = 3, ambient = rgb(70, 64, 66), outdoor = rgb(128, 118, 118),
	density = 0.28, haze = 1.4, air = rgb(214, 202, 190), tint = rgb(255, 249, 240), contrast = 0.05, saturation = 0.08,
}

Floors.list = {
	{
		name = "Back Alleys", level = 3, scale = 1.4, kills = 10, alive = 9, sealLevel = 4,
		mobs = { Thug = 5, Dasher = 2 }, boss = "Bruiser", bossLevel = 6, bossTitle = "Knuckles, Alley Boss", bossSize = 1.5, reward = 400, shards = 250,
		ground = rgb(118, 112, 134), wall = rgb(96, 84, 122), glow = rgb(190, 120, 255),
		mood = {
			clock = 16.4, brightness = 1.9, ambient = rgb(100, 84, 126), outdoor = rgb(128, 108, 160),
			density = 0.3, haze = 1.6, air = rgb(150, 122, 196), tint = rgb(240, 230, 255), contrast = 0.06, saturation = 0.1,
		},
	},
	{
		name = "Lantern Market", level = 7, scale = 2.6, kills = 14, alive = 11, sealLevel = 8,
		mobs = { Thug = 4, Dasher = 3, Bruiser = 1 }, boss = "Bruiser", bossLevel = 10, bossTitle = "Butcher of the Market", bossSize = 1.7, reward = 1200, shards = 650,
		ground = rgb(168, 142, 112), wall = rgb(142, 84, 66), glow = rgb(255, 180, 80),
		mood = {
			clock = 16.6, brightness = 2.1, ambient = rgb(118, 92, 74), outdoor = rgb(150, 118, 94),
			density = 0.28, haze = 1.5, air = rgb(226, 160, 104), tint = rgb(255, 242, 224), contrast = 0.06, saturation = 0.1,
		},
	},
	{
		name = "Subway Depot", level = 11, scale = 4.2, kills = 18, alive = 12, sealLevel = 12,
		mobs = { Thug = 3, Dasher = 3, Bruiser = 2 }, boss = "GangLord", bossLevel = 14, reward = 3000, shards = 1400,
		ground = rgb(124, 134, 140), wall = rgb(78, 104, 112), glow = rgb(90, 230, 210),
		mood = {
			clock = 13.4, brightness = 1.9, ambient = rgb(84, 102, 106), outdoor = rgb(108, 130, 134),
			density = 0.3, haze = 1.5, air = rgb(112, 164, 166), tint = rgb(228, 250, 250), contrast = 0.06, saturation = 0.05,
		},
	},
}

return Floors
