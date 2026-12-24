-- How strong each level is. Skills come from the shop (see Catalog), not levels.

local Levels = {}

Levels.MAX = 20

-- XP to go from this level to the next one.
function Levels.xpNeeded(level)
	return math.floor(100 * level ^ 1.5 + 150)
end

-- Damage of a plain punch.
function Levels.power(level)
	local past = level - 1
	return 10 + 2.4 * past + 0.11 * past * past
end

function Levels.health(level)
	return 100 + 14 * (level - 1)
end

return Levels
