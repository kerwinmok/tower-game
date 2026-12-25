--[[
	The elements a player's attacks can be imbued with.

	Everyone is born with one, which stays a little stronger for them, and can
	awaken the others later. An element changes how every attack behaves, and
	comes with a move and a dash of its own. Their prices and ranks are in Catalog
	under Light, LightMove and LightDash, and the dashes themselves in Dashes.
]]

local rgb = Color3.fromRGB

local Elements = {}

Elements.INNATE = 0.08 -- extra damage with the element you were born with
Elements.PER_RANK = 0.04 -- extra damage for each rank of an element

--[[
	pace      how fast attacks are; above 1 is faster
	damage    multiplies every hit, and building every hit on a wall
	knock     how far hits push
	reach     how far they go
	burn      share of a hit that is dealt again as fire
	weight    how heavy a hit feels: freeze frames and shake
	finisher  the last punch of the combo
	evolved   what changes at the top rank

	Colours: color is the element's own, pale its hottest part and dark its shadow.
	neon is for glowing parts, which always look paler than the colour they are given.
]]
Elements.none = {
	name = "",
	color = rgb(130, 230, 255), neon = rgb(60, 190, 255), pale = rgb(255, 255, 255), dark = rgb(24, 60, 80),
	pace = 1, damage = 1, building = 1, knock = 1, reach = 1, burn = 0, weight = 1,
	speed = 0, critChance = 0, critDamage = 0, defense = 0, finisher = "Uppercut",
}

Elements.ORDER = { "Light", "Fire", "Rock" }
Elements.list = {
	Light = {
		name = "Light",
		color = rgb(255, 222, 96), neon = rgb(255, 190, 40), pale = rgb(255, 251, 226), dark = rgb(92, 72, 18),
		pace = 1.25, damage = 0.82, building = 0.85, knock = 0.75, reach = 1, burn = 0, weight = 0.75,
		speed = 0.05, critChance = 0.06, critDamage = 0, defense = 0, finisher = "FlashKick",
		traits = { "25% faster attacks", "18% less damage", "+6% critical chance", "+5% run speed" },
		evolved = { critChance = 0.16, critDamage = 0.35 },
		move = {
			energy = 28, cooldown = 7, duration = 0.5,
			strikes = 8, every = 0.055, reach = 14, damage = 0.55, wallDamage = 3,
			evolved = { strikes = 12, duration = 0.72, burst = 1.6, radius = 13 },
		},
	},
	Fire = {
		name = "Fire",
		color = rgb(255, 116, 38), neon = rgb(255, 64, 8), pale = rgb(255, 222, 130), dark = rgb(96, 30, 10),
		pace = 1, damage = 0.92, building = 1, knock = 1, reach = 1.35, burn = 0.22, weight = 1,
		speed = 0, critChance = 0, critDamage = 0, defense = 0, finisher = "Uppercut",
		traits = { "Hits set enemies on fire", "35% more reach", "Normal speed", "8% less damage up front" },
		evolved = { burn = 0.33 },
		move = {
			energy = 30, cooldown = 6, duration = 0.36,
			throwAt = 0.15, speed = 125, range = 170, radius = 9, damage = 3.2, wallDamage = 5, shots = 1, spread = 0,
			evolved = { shots = 3, spread = 9, damage = 1.7, wallDamage = 3 },
		},
	},
	Rock = {
		name = "Rock",
		color = rgb(214, 160, 96), neon = rgb(196, 112, 44), pale = rgb(255, 232, 196), dark = rgb(70, 50, 34),
		pace = 0.82, damage = 1.26, building = 1.4, knock = 1.35, reach = 1, burn = 0, weight = 1.45,
		speed = 0, critChance = 0, critDamage = 0, defense = 15, finisher = "HammerFist",
		traits = { "26% more damage", "18% slower attacks", "+15 defense", "40% more damage to walls" },
		evolved = { defense = 40 },
		move = {
			energy = 32, cooldown = 16, duration = 0.55,
			landAt = 0.22, lasts = 8, power = 1.35, defense = 40, radius = 11, damage = 1.4,
			evolved = { lasts = 10, heals = 0.2 },
		},
	},
}

for _, element in Elements.list do
	element.evolved = setmetatable(element.evolved, { __index = element })
	element.move.evolved = setmetatable(element.move.evolved, { __index = element.move })
end

function Elements.of(name)
	return Elements.list[name] or Elements.none
end

function Elements.moveOf(name, isEvolved)
	local move = Elements.list[name].move
	return if isEvolved then move.evolved else move
end

-- What an element does for one player, for Stats.compute.
function Elements.grasp(name, innate, rank, isEvolved)
	local element = Elements.of(name)
	return {
		element = if isEvolved then element.evolved else element,
		power = (if name == innate then 1 + Elements.INNATE else 1) * (1 + Elements.PER_RANK * math.clamp(rank - 1, 0, 4)),
	}
end

-- Everything that comes with an element, as shop items.
function Elements.items(name)
	return { name, name .. "Move", name .. "Dash" }
end

return Elements
