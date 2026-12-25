--[[
	Turns a player's level, stat points and gear into the numbers the game uses.
	The server uses this for real hits and the menus use it for display, so the
	two can never disagree.
]]

local Elements = require(script.Parent.Elements)
local Levels = require(script.Parent.Levels)
local Loadout = require(script.Parent.Loadout)

local Stats = {}

Stats.PER_LEVEL = 3
Stats.MOST = 30 -- points in one stat
Stats.ORDER = { "Vitality", "Strength", "Agility", "Focus", "Spirit" }
Stats.ABOUT = {
	Vitality = "+10 max health",
	Strength = "+2% fist, +1.2% katana and ring, +1.5% building damage",
	Agility = "+0.4% speed, +1.2% katana, +0.8% bow damage",
	Focus = "+1.4% bow, +1.2% ring damage, +0.4% critical chance",
	Spirit = "+3 max energy, faster energy, -0.5% ultimate cooldowns",
}

function Stats.none()
	local points = {}
	for _, name in Stats.ORDER do
		points[name] = 0
	end
	return points
end

function Stats.left(level, points)
	local spent = 0
	for _, name in Stats.ORDER do
		spent += points[name] or 0
	end
	return (level - 1) * Stats.PER_LEVEL - spent
end

-- gear holds the summed bonuses of everything worn, and grasp comes from
-- Elements.grasp. Leave either out for none.
function Stats.compute(level, points, gear, grasp)
	gear = gear or {}
	local element = if grasp then grasp.element else Elements.none
	local power = element.damage * (if grasp then grasp.power else 1)
	local function bonus(name)
		return gear[name] or 0
	end
	local damage = bonus("damage")
	return {
		maxHealth = math.floor((Levels.health(level) + points.Vitality * 10) * (1 + bonus("healthPercent")) + bonus("health")),
		defense = bonus("defense") + element.defense,
		maxEnergy = 100 + points.Spirit * 3 + bonus("energy"),
		energyRate = 14 + points.Spirit * 0.15 + bonus("energyRate"),
		ultimate = 1 - math.min(points.Spirit * 0.005 + bonus("charge"), 0.35), -- times the wait for ultimates

		Fists = (1 + points.Strength * 0.02 + damage + bonus("fists")) * power,
		Katana = (1 + points.Strength * 0.012 + points.Agility * 0.012 + damage + bonus("katana")) * power,
		Rings = (1 + points.Strength * 0.012 + points.Focus * 0.012 + damage + bonus("rings")) * power,
		Bow = (1 + points.Agility * 0.008 + points.Focus * 0.014 + damage + bonus("bow")) * power,
		building = (1 + points.Strength * 0.015 + bonus("building")) * element.building,

		pace = element.pace,
		knock = element.knock,
		reach = element.reach,
		burn = element.burn,
		cracks = element.cracks * (1 + bonus("cracks")),
		staggers = element.staggers,

		critChance = math.min(0.05 + points.Focus * 0.004 + bonus("critChance") + element.critChance, 0.5),
		critDamage = 1.5 + bonus("critDamage") + element.critDamage,
		speed = 1 + math.min(points.Agility * 0.004 + bonus("speed"), 0.2) + element.speed,
		cooldown = 1 - math.min(bonus("cooldown"), 0.3),
		dashCost = 1 - math.min(bonus("dashCost"), 0.3),

		-- Only from the Enchanter; see Enchants.
		wisdom = bonus("wisdom"),
		fortune = bonus("fortune"),
		thorns = bonus("thorns"),
		mending = bonus("mending"),
		leech = bonus("leech"),
	}
end

-- One number for how strong someone is, to compare with a floor.
function Stats.rating(level, stats)
	local best = 0
	for _, weapon in Loadout.ORDER do
		best = math.max(best, stats[weapon])
	end
	local offense = best * stats.pace * (1 + stats.burn) * (1 + stats.critChance * (stats.critDamage - 1))
	local survival = stats.maxHealth / Levels.health(level) * (1 + stats.defense / 100)
	return math.floor(Levels.power(level) * 10 * offense * math.sqrt(survival) + 0.5)
end

return Stats
