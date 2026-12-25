--[[
	Skill with each weapon, with the elements and with moving. It grows from hits
	that land and from dodging, and opens the better things in the shop.
]]

local Mastery = {}

Mastery.MAX = 10
Mastery.ORDER = { "Movement", "Fist", "Katana", "Rings", "Bow", "Element" }

-- Work to go from this level to the next. One point is about one plain punch.
function Mastery.needed(level)
	return 50 + 20 * level + 18 * level * level
end

-- The level that this much work has reached, and the work left over.
function Mastery.level(work)
	local level = 1
	while level < Mastery.MAX and work >= Mastery.needed(level) do
		work -= Mastery.needed(level)
		level += 1
	end
	return level, if level == Mastery.MAX then 0 else work
end

-- All the work it takes to reach a level.
function Mastery.total(level)
	local sum = 0
	for step = 1, level - 1 do
		sum += Mastery.needed(step)
	end
	return sum
end

-- Enemies far below the player teach very little.
function Mastery.worth(playerLevel, mobLevel)
	return math.clamp(1 - (playerLevel - mobLevel - 4) * 0.12, 0.15, 1)
end

return Mastery
