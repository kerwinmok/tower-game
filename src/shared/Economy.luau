-- Where Shards come from, and how much of them.

local Economy = {
	COMBO_TIME = 4, -- seconds without a hit that end a combo
	MOST_STYLE = 0.3, -- the biggest bonus for fighting well
	REPEAT_CLEAR = 0.4, -- of the first-time reward
}

-- Each of these returns Shards, then XP. level is that of the enemies around.

-- For an enemy. worth comes from MobTypes: 1 for a Squire, 16 for the Iron Regent.
function Economy.kill(worth, level)
	return worth * (5 + 1.3 * level), worth * (20 + 6 * level)
end

-- For breaking walls. punches is how many plain punches it was worth, so this
-- stays a small, steady income however strong the player is.
function Economy.walls(punches, level)
	return punches * (0.4 + 0.04 * level), punches * (0.7 + 0.2 * level)
end

-- For bringing down part of a building.
function Economy.collapse(storeys, level)
	return storeys * (2 + 0.2 * level), storeys * (8 + 2 * level)
end

-- For opening the supply cache in the Bastion.
function Economy.supplies(level)
	return 60 + 25 * level
end

-- How likely a boss is to drop an element roll: one of the Sprawl, or that of a floor.
function Economy.rollChance(floor)
	return if floor == 0 then 0.08 else 0.05 + 0.05 * floor
end

--[[
	The bonus for fighting well: long combos, knocking enemies out without being
	hurt, and dodging at the last moment.
]]
function Economy.style(combo, streak, hasDodged)
	local bonus = math.min(combo, 40) / 40 * 0.15 + math.min(streak, 10) * 0.01 + (if hasDodged then 0.05 else 0)
	return math.min(bonus, Economy.MOST_STYLE)
end

return Economy
