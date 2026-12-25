--[[
	What the Smith does to gear.

	Tempering raises an item's level, and every level adds to its main stats. Fusing melts
	three items of one rarity down into a single item of the next, for a slot and a set that
	one of the three had.
]]

local Gear = require(script.Parent.Gear)

local Forging = {}

Forging.FUSES = 3 -- items melted down at once

local BASE, GROWTH = 26, 0.55 -- Shards for the first level of a Common item, and how much dearer each next one is
local RARITY = { 1, 1.7, 3, 5, 8 }
local FUSE = 1.5 -- times what the new item could be salvaged for

-- Shards for the next level, or nil at the last one.
function Forging.temperPrice(item)
	local level = item.level or 0
	if level >= Gear.MOST_LEVEL then
		return nil
	end
	return math.round(BASE * Gear.SETS[item.set].tier * RARITY[item.rarity] * (1 + level * GROWTH))
end

-- Why these items cannot be melted together, or nil if they can. items has no gaps.
function Forging.fuseProblem(items, worn)
	if #items < Forging.FUSES then
		return "count"
	end
	for index, item in items do
		if item.rarity ~= items[1].rarity then
			return "rarity"
		elseif item.rarity >= #Gear.RARITIES then
			return "most"
		elseif worn[item.slot] == item.id or table.find(items, item) ~= index then
			return "worn"
		end
	end
	return nil
end

function Forging.fusePrice(items)
	local tier = 0
	for _, item in items do
		tier += Gear.SETS[item.set].tier / #items
	end
	return math.round(Gear.RARITIES[items[1].rarity + 1].salvage * tier * FUSE)
end

-- The new item. It still needs an id.
function Forging.fuse(items, random)
	local made = {
		set = items[random:NextInteger(1, #items)].set,
		slot = items[random:NextInteger(1, #items)].slot,
		rarity = items[1].rarity + 1,
		subs = {},
	}
	for _ = 1, Gear.rarityOf(made).subs do
		Gear.addSub(made, random)
	end
	return made
end

return Forging
