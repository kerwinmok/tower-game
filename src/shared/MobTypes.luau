--[[
	Every enemy. health multiplies the power of a player at the enemy's level, so
	a Thug takes about eleven plain punches at any level. damage is the share of
	that player's health one hit takes away. worth scales its Shards and XP.

	An attack winds up for delay seconds, which is the time to dodge, then hits
	everyone inside its shape (see AttackShape): a fan in front, a circle around
	the enemy when it has a radius, or a straight box when it has a width.
]]

local rgb = Color3.fromRGB

local PUNCH = {
	windup = "MobWindup", strike = "MobStrike", delay = 0.6, range = 6,
	reach = 7.5, arc = 100, damage = 0.09, knock = 24, recover = 0.8, cooldown = 1.4,
}

local function with(base, changes)
	local copy = table.clone(base)
	for key, value in changes do
		copy[key] = value
	end
	return copy
end

return {
	Thug = {
		name = "Street Thug",
		health = 11, worth = 1, walk = 13, scale = 1,
		skin = rgb(214, 170, 130), shirt = rgb(60, 62, 74), pants = rgb(44, 52, 78), accent = rgb(200, 50, 50),
		gear = { "Bandana", "Vest" },
		attacks = { PUNCH },
	},
	Dasher = {
		name = "Alley Dasher",
		health = 8, worth = 1.2, walk = 17, scale = 0.94,
		skin = rgb(180, 128, 96), shirt = rgb(150, 50, 110), pants = rgb(32, 32, 40), accent = rgb(255, 210, 70),
		gear = { "Hood", "Mask" },
		attacks = {
			with(PUNCH, { delay = 0.5, damage = 0.07, cooldown = 1.2 }),
			{
				windup = "Rush", strike = "MobStrike", delay = 0.65, range = 26, minRange = 12, lunge = 70, lungeTime = 0.34,
				reach = 7, width = 7, damage = 0.12, knock = 36, recover = 1, cooldown = 5,
			},
		},
	},
	Bruiser = {
		name = "Gang Bruiser",
		health = 24, worth = 2.4, walk = 10, scale = 1.35, steady = true, -- light hits do not interrupt it
		skin = rgb(204, 156, 120), shirt = rgb(112, 70, 44), pants = rgb(50, 46, 42), accent = rgb(230, 140, 40),
		gear = { "Vest", "Mohawk", "Knuckles" },
		attacks = {
			with(PUNCH, { delay = 0.75, range = 8, reach = 10, damage = 0.14, knock = 40 }),
			{
				windup = "SmashWindup", strike = "Smash", delay = 0.95, range = 10,
				radius = 12, damage = 0.2, knock = 52, recover = 1.2, cooldown = 6, breaks = 1.6,
			},
		},
	},
	GangLord = {
		name = "The Gang Lord",
		health = 130, worth = 16, walk = 13, scale = 1.9, steady = true, boss = true,
		skin = rgb(196, 146, 112), shirt = rgb(34, 30, 40), pants = rgb(70, 24, 34), accent = rgb(255, 180, 50),
		gear = { "Coat", "Crown", "Knuckles", "Mask" },
		summons = "Thug",
		attacks = {
			with(PUNCH, { delay = 0.6, range = 11, reach = 13, damage = 0.14, knock = 44, cooldown = 1.6 }),
			{
				windup = "SmashWindup", strike = "Smash", delay = 1, range = 16,
				radius = 20, damage = 0.24, knock = 64, recover = 1.1, cooldown = 6, breaks = 3,
			},
			{
				windup = "Rush", strike = "MobStrike", delay = 0.8, range = 60, minRange = 18, lunge = 95, lungeTime = 0.5,
				reach = 13, width = 12, damage = 0.2, knock = 60, recover = 1.1, cooldown = 7, breaks = 2,
			},
		},
	},
}
