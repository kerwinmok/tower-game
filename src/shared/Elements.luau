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
	cracks    multiplies hits on shields and armor
	staggers  how much longer hits throw an enemy off, which then works on the ones too
	          steady for it as well
	plate     a layer of stone that every heavy hit and move leaves for a moment: the defense
	          it adds, and the seconds it lasts
	weight    how heavy a hit feels: freeze frames and shake
	finisher  the last punch of the combo
	weave     a quick blast from the free hand, made to go between basic hits
	evolved   what changes at the top rank

	Colours: color is the element's own, for the screen, with accent as the second one next
	to it. Its attacks are drawn in glow, with pale as their hottest part and dark as their
	shadow; neon is for glowing parts, which always look paler than the colour they are
	given. trim and second are the two colours of lit trim on armor and weapons, and edge
	that of a glowing blade, where neon would look like another element.
]]
Elements.none = {
	name = "",
	color = rgb(190, 204, 216), accent = rgb(140, 152, 166), glow = rgb(190, 204, 216), neon = rgb(150, 178, 200), pale = rgb(255, 255, 255), dark = rgb(40, 48, 58),
	trim = rgb(172, 192, 209), second = rgb(140, 152, 166),
	pace = 1, damage = 1, building = 1, knock = 1, reach = 1, burn = 0, cracks = 1, weight = 1,
	speed = 0, critChance = 0, critDamage = 0, defense = 0, finisher = "Uppercut",
}

-- In a move, frees is when its work is done, and anything else may cut the rest of it short.
-- anim is its animation, and animLeft the one for a full right hand.
Elements.ORDER = { "Light", "Fire", "Rock" }
Elements.list = {
	Light = {
		name = "Light",
		color = rgb(125, 211, 252), accent = rgb(253, 230, 138), glow = rgb(255, 208, 116), neon = rgb(255, 198, 138), pale = rgb(255, 250, 230), dark = rgb(18, 58, 84),
		trim = rgb(90, 193, 253), second = rgb(253, 230, 138),
		pace = 1.25, damage = 0.86, building = 0.85, knock = 0.75, reach = 1, burn = 0, cracks = 1, weight = 0.75,
		speed = 0.05, critChance = 0.06, critDamage = 0, defense = 0, finisher = "FlashKick",
		traits = { "25% faster attacks", "14% less damage", "+6% critical chance", "+5% run speed" },
		evolved = { critChance = 0.16, critDamage = 0.35 },
		weave = {
			name = "Light Blast", about = "stuns", anim = "LightPalm",
			energy = 8, cooldown = 1.8, hitAt = 0.07, duration = 0.24,
			reach = 22, angle = 24, most = 3, damage = 1.4, wallDamage = 1.5, stun = 1.1, push = 2, lift = 0,
		},
		move = {
			energy = 28, cooldown = 7, duration = 0.5, frees = 0.46, anim = "LightBarrage", animLeft = "LightFlurry", zoom = 4, swishes = true,
			strikes = 8, every = 0.055, reach = 14, damage = 0.62, wallDamage = 3,
			evolved = { strikes = 12, duration = 0.72, frees = 0.7, burst = 1.6, radius = 13 },
		},
	},
	Fire = {
		name = "Fire",
		color = rgb(251, 146, 60), accent = rgb(239, 68, 68), glow = rgb(251, 146, 60), neon = rgb(255, 84, 10), pale = rgb(255, 222, 130), dark = rgb(96, 30, 10),
		trim = rgb(253, 118, 38), second = rgb(239, 68, 68),
		pace = 1, damage = 0.94, building = 1, knock = 1, reach = 1.35, burn = 0.25, cracks = 1, weight = 1,
		speed = 0, critChance = 0, critDamage = 0, defense = 0, finisher = "Uppercut",
		traits = { "Hits set enemies on fire", "35% more reach", "Normal speed", "6% less damage up front" },
		evolved = { burn = 0.38 },
		weave = {
			name = "Flare", about = "sets off the burn", anim = "FlareSweep",
			energy = 9, cooldown = 2.2, hitAt = 0.08, duration = 0.28,
			reach = 14, angle = 48, most = 5, damage = 1.4, wallDamage = 2, stun = 0.6, push = 8, lift = 0,
			ignites = 1.25, -- all the fire left on an enemy hurts at once, this much harder
		},
		move = {
			energy = 30, cooldown = 6, duration = 0.36, frees = 0.22, anim = "FireThrow", animLeft = "FireThrowLeft", zoom = 4,
			throwAt = 0.15, speed = 125, range = 170, radius = 10, damage = 3.6, wallDamage = 5, shots = 1, spread = 0,
			evolved = { shots = 3, spread = 9, damage = 1.9, wallDamage = 3 },
		},
	},
	Rock = {
		name = "Rock",
		color = rgb(214, 178, 135), accent = rgb(168, 162, 158), glow = rgb(214, 178, 135), neon = rgb(204, 132, 62), pale = rgb(255, 236, 208), dark = rgb(68, 56, 46),
		-- Lit sandstone turns orange, like Fire, unless it starts out greyer.
		trim = rgb(156, 138, 116), second = rgb(121, 117, 114), edge = rgb(156, 138, 116),
		pace = 0.84, damage = 1.42, building = 1.7, knock = 1.6, reach = 1, burn = 0, cracks = 2, staggers = 1.4, weight = 1.65,
		speed = 0, critChance = 0, critDamage = 0, defense = 20, finisher = "HammerFist",
		plate = { defense = 45, lasts = 2.5 },
		traits = { "42% more damage, 16% slower", "Breaks shields and armor twice as fast", "Heavy hits coat you in stone", "70% more damage to walls" },
		evolved = { defense = 45 },
		-- A boulder that tears along the ground: width to each side of it, and how fast it is.
		weave = {
			name = "Fault Line", about = "launches a whole line", anim = "RockStomp",
			energy = 12, cooldown = 3.2, hitAt = 0.1, duration = 0.36,
			reach = 28, angle = 34, width = 4.5, speed = 115, most = 8, damage = 2.7, wallDamage = 7, stun = 0.9, push = 12, lift = 36, cracks = 2,
		},
		move = {
			energy = 32, cooldown = 14, duration = 0.55, frees = 0.32, anim = "RockBrace", zoom = 7,
			landAt = 0.22, lasts = 8, power = 1.35, defense = 40, radius = 16, damage = 3.4, how = { cracks = 2, stagger = 1.2 },
			evolved = { lasts = 10, heals = 0.2, radius = 20 },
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
