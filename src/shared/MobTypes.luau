--[[
	Every enemy. health multiplies the power of a player at the enemy's level, so a Squire
	takes about eleven plain punches at any level. damage is the share of that player's
	health one hit takes away. worth scales its Shards and XP.

	How each one is protected, and how to beat that:
		plates  armor that takes cut off every hit, until it has soaked up health (a share
		        of the enemy's own) and falls off. Fire goes straight through it.
		shield  blocks what comes from the front, within arc degrees, until it has taken
		        health and shatters. Rock cracks it, stuns lower it, and backs are bare.
		weak    a lit spot that takes extra damage: on limb, at, facing out. size is how close
		        a shot has to pass. One on the back can be hit with anything from behind.

	An attack winds up for delay seconds, which is the time to dodge, then hits everyone
	inside its shape (see AttackShape): a fan in front, a circle around the enemy when it has
	a radius, or a straight box when it has a width. One with a shot fires a bolt instead,
	along the line that is shown while it aims.

	look is what it wears, for server/MobArmor, and stance how it holds that. One with hover
	floats that many studs above the ground.

	A dummy stands where it is put, never fights back, is whole again a few seconds after the
	last hit and teaches nobody anything.
]]

local rgb, vec = Color3.fromRGB, Vector3.new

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

local BACK = { limb = "Torso", at = vec(0, 0.25, 0.72), out = vec(0, 0, 1), size = 1.5, fromBehind = true }

return {
	Squire = {
		name = "Rogue Squire", role = "Infantry",
		health = 11, worth = 1, walk = 13, scale = 1,
		weak = { limb = "Head", at = vec(0, 0.1, -0.6), out = vec(0, 0, -1), size = 1 },
		look = { helm = "Fin", arms = "Baton", plate = rgb(92, 98, 108), dark = rgb(34, 37, 44), accent = rgb(130, 76, 62) },
		attacks = { PUNCH },
	},
	Reaver = {
		name = "Blade Reaver", role = "Assassin",
		health = 8, worth = 1.2, walk = 17, scale = 0.96,
		weak = { limb = "Head", at = vec(0, 0.1, -0.6), out = vec(0, 0, -1), size = 1 },
		look = { helm = "Swept", arms = "Blades", isLight = true, scarf = true, plate = rgb(70, 74, 84), dark = rgb(28, 30, 36), accent = rgb(146, 122, 84) },
		attacks = {
			with(PUNCH, { delay = 0.5, damage = 0.07, cooldown = 1.2 }),
			{
				windup = "Rush", strike = "MobStrike", delay = 0.65, range = 26, minRange = 12, lunge = 70, lungeTime = 0.34,
				reach = 7, width = 7, damage = 0.12, knock = 36, recover = 1, cooldown = 5,
			},
		},
	},
	Sentinel = {
		name = "Watch Sentinel", role = "Marksman", keeps = 30, -- studs it likes to stay away
		health = 7, worth = 1.4, walk = 12, scale = 1.02, stance = "Rifle",
		weak = { limb = "Head", at = vec(0, 0.12, -0.6), out = vec(0, 0, -1), size = 1.3 },
		look = { helm = "Scope", arms = "Rifle", isLight = true, plate = rgb(116, 122, 130), dark = rgb(36, 40, 48), accent = rgb(88, 104, 122) },
		attacks = {
			{
				windup = "MobAim", strike = "MobShoot", delay = 1.05, range = 110, damage = 0.11, knock = 22, recover = 0.7, cooldown = 2.4,
				shot = { speed = 170, width = 1, reach = 150, count = 1 },
			},
			with(PUNCH, { delay = 0.55, damage = 0.05, knock = 46, cooldown = 3 }), -- shoves you off
		},
	},
	Bulwark = {
		name = "Bulwark", role = "Shield",
		health = 20, worth = 2.6, walk = 9.5, scale = 1.35, stance = "Shield", steady = true, -- light hits do not interrupt it
		shield = { health = 0.55, arc = 150 },
		weak = BACK,
		look = { helm = "Bucket", arms = "Shield", isHeavy = true, pack = true, plate = rgb(98, 102, 108), dark = rgb(38, 40, 46), accent = rgb(146, 100, 62) },
		attacks = {
			with(PUNCH, { delay = 0.75, range = 8, reach = 10, damage = 0.14, knock = 48 }),
			{
				windup = "SmashWindup", strike = "Smash", delay = 0.95, range = 10,
				radius = 12, damage = 0.2, knock = 52, recover = 1.2, cooldown = 6, breaks = 1.6,
			},
		},
	},
	Vanguard = {
		name = "Iron Vanguard", role = "Armored",
		health = 19, worth = 2.6, walk = 12.5, scale = 1.2, stance = "Katana", steady = true,
		plates = { health = 0.6, cut = 0.55 },
		weak = { limb = "Torso", at = vec(0, 0.35, -0.72), out = vec(0, 0, -1), size = 1.1 },
		look = { helm = "Crest", arms = "Hammer", isHeavy = true, cape = true, plate = rgb(148, 154, 162), dark = rgb(42, 45, 52), accent = rgb(118, 46, 44) },
		attacks = {
			with(PUNCH, { delay = 0.65, range = 8, reach = 10, arc = 120, damage = 0.13, knock = 40 }),
			{
				windup = "Rush", strike = "MobStrike", delay = 0.75, range = 32, minRange = 14, lunge = 78, lungeTime = 0.4,
				reach = 9, width = 9, damage = 0.18, knock = 54, recover = 1.1, cooldown = 6, breaks = 1.2,
			},
		},
	},
	Drone = {
		name = "Stray Drone", role = "Drone", keeps = 20, hover = 2,
		health = 6, worth = 0.9, walk = 15, scale = 1,
		weak = { limb = "Torso", at = vec(0, 0.1, -1.1), out = vec(0, 0, -1), size = 1.2 },
		look = { shell = "Drone", plate = rgb(112, 118, 126), dark = rgb(34, 38, 44), accent = rgb(150, 92, 58) },
		attacks = {
			{
				windup = "MobAim", strike = "MobShoot", delay = 0.75, range = 70, damage = 0.06, knock = 14, recover = 0.5, cooldown = 2,
				shot = { speed = 130, width = 0.9, reach = 100, count = 1 },
			},
		},
	},
	Overseer = {
		name = "Overseer Unit", role = "Boss", keeps = 22, hover = 0.3, -- low enough for fists
		health = 120, worth = 14, walk = 13, scale = 2.7, steady = true, boss = true,
		plates = { health = 0.3, cut = 0.4 },
		weak = { limb = "Torso", at = vec(0, 0.1, -1.1), out = vec(0, 0, -1), size = 1.2 },
		look = { shell = "Drone", isHeavy = true, plate = rgb(96, 90, 88), dark = rgb(30, 28, 32), accent = rgb(196, 104, 54) },
		summons = "Drone",
		attacks = {
			{
				windup = "MobAim", strike = "MobShoot", delay = 0.8, range = 110, damage = 0.09, knock = 22, recover = 0.6, cooldown = 1.9,
				shot = { speed = 150, width = 1.4, reach = 150, count = 3, fan = 11 },
			},
			{
				windup = "MobAim", strike = "MobShoot", delay = 1.15, range = 90, damage = 0.12, knock = 28, recover = 0.9, cooldown = 7,
				shot = { speed = 85, width = 1.6, reach = 120, count = 12, fan = 30 }, -- all around it: jump, or stand in a gap
			},
			{
				windup = "SmashWindup", strike = "Smash", delay = 0.9, range = 20,
				radius = 24, damage = 0.2, knock = 66, recover = 1, cooldown = 8, breaks = 2,
			},
		},
	},
	Ringwarden = {
		name = "The Ringwarden", role = "Boss",
		health = 135, worth = 18, walk = 15, scale = 1.75, stance = "Katana", steady = true, boss = true,
		plates = { health = 0.3, cut = 0.45 },
		weak = BACK,
		look = { helm = "Halo", arms = "Rings", isHeavy = true, cape = true, pack = true, plate = rgb(196, 194, 186), dark = rgb(40, 42, 50), accent = rgb(176, 146, 84) },
		attacks = {
			with(PUNCH, { delay = 0.55, range = 11, reach = 13, damage = 0.14, knock = 48, cooldown = 1.5 }),
			{
				windup = "MobAim", strike = "MobShoot", delay = 0.85, range = 110, minRange = 16, damage = 0.12, knock = 40, recover = 0.7, cooldown = 3.6,
				shot = { speed = 165, width = 1.7, reach = 150, count = 3, fan = 12 },
			},
			{
				windup = "Rush", strike = "MobStrike", delay = 0.7, range = 56, minRange = 18, lunge = 100, lungeTime = 0.45,
				reach = 13, width = 12, damage = 0.19, knock = 62, recover = 1, cooldown = 6.5, breaks = 2,
			},
			{
				windup = "SmashWindup", strike = "Smash", delay = 1, range = 18,
				radius = 23, damage = 0.24, knock = 70, recover = 1.1, cooldown = 8, breaks = 3,
			},
			{
				windup = "MobAim", strike = "MobShoot", delay = 1.2, range = 100, damage = 0.15, knock = 46, recover = 1.2, cooldown = 11,
				shot = { speed = 120, width = 1.8, reach = 130, count = 6, fan = 16 }, -- all six
			},
		},
	},
	Dummy = {
		name = "Training Dummy", role = "Dummy", dummy = true,
		health = 60, worth = 0, walk = 0, scale = 1.1, stance = "Dummy",
		weak = { limb = "Head", at = vec(0, 0.1, -0.6), out = vec(0, 0, -1), size = 1 },
		look = { helm = "Bucket", plate = rgb(150, 122, 88), dark = rgb(78, 64, 50), accent = rgb(96, 72, 50) },
		attacks = {},
	},
	PlatedDummy = {
		name = "Plated Dummy", role = "Plated Dummy", dummy = true,
		health = 60, worth = 0, walk = 0, scale = 1.2, stance = "Dummy",
		plates = { health = 0.25, cut = 0.55 },
		weak = { limb = "Torso", at = vec(0, 0.35, -0.72), out = vec(0, 0, -1), size = 1.1 },
		look = { helm = "Bucket", isHeavy = true, plate = rgb(132, 136, 142), dark = rgb(78, 64, 50), accent = rgb(96, 72, 50) },
		attacks = {},
	},
	Regent = {
		name = "The Iron Regent", role = "Boss",
		health = 130, worth = 16, walk = 13, scale = 1.9, stance = "Katana", steady = true, boss = true,
		plates = { health = 0.3, cut = 0.4 },
		weak = BACK,
		look = { helm = "Crown", arms = "Hammer", isHeavy = true, cape = true, pack = true, plate = rgb(120, 124, 132), dark = rgb(26, 28, 34), accent = rgb(178, 132, 60) },
		summons = "Squire",
		attacks = {
			with(PUNCH, { delay = 0.6, range = 11, reach = 13, damage = 0.14, knock = 44, cooldown = 1.6 }),
			{
				windup = "SmashWindup", strike = "Smash", delay = 1, range = 16,
				radius = 20, damage = 0.24, knock = 64, recover = 1.1, cooldown = 6, breaks = 3,
			},
			{
				windup = "MobAim", strike = "MobShoot", delay = 1.1, range = 120, minRange = 26, damage = 0.12, knock = 30, recover = 0.8, cooldown = 6.5,
				shot = { speed = 150, width = 1.6, reach = 170, count = 3, fan = 13 },
			},
			{
				windup = "Rush", strike = "MobStrike", delay = 0.8, range = 60, minRange = 18, lunge = 95, lungeTime = 0.5,
				reach = 13, width = 12, damage = 0.2, knock = 60, recover = 1.1, cooldown = 7, breaks = 2,
			},
		},
	},
}
