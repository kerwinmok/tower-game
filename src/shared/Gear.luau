--[[
	Things to wear, one for each slot. Every item has a fixed main stat, so it is
	never useless, and rarer ones add random extra stats.

	An item is { id, set, slot, rarity, subs = { { stat, quality }, ... } }, where
	quality runs from 0 to 1. Only the server makes them.

	The Smith and the Enchanter add to it: level from 1 to MOST_LEVEL (see Forging), and
	enchant = { id, rank } (see Enchants). An item without them never went there.
]]

local Enchants = require(script.Parent.Enchants)

local rgb = Color3.fromRGB

local Gear = {}

Gear.BAG = 60
Gear.SLOTS = { "Hat", "Body", "Gloves", "Legs" }
Gear.PITY = 5 -- bosses in a row without a Rare before one is certain
Gear.MOB_CHANCE = 0.07
Gear.MOST_LEVEL = 10
Gear.PER_LEVEL = 0.05 -- of its main stats, added by every level

Gear.RARITIES = {
	{ name = "Common", color = rgb(190, 196, 208), subs = 0, main = 1, salvage = 8 },
	{ name = "Uncommon", color = rgb(110, 225, 130), subs = 1, main = 1.1, salvage = 20 },
	{ name = "Rare", color = rgb(90, 170, 255), subs = 2, main = 1.25, salvage = 55 },
	{ name = "Epic", color = rgb(244, 118, 106), subs = 3, main = 1.4, salvage = 150 },
	{ name = "Legendary", color = rgb(255, 190, 70), subs = 3, main = 1.6, salvage = 500 },
}
local MOB_ODDS = { 0.6, 0.25, 0.115, 0.035, 0 }
local BOSS_ODDS = { 0.35, 0.36, 0.2, 0.08, 0.01 }

-- One set for each floor. tier multiplies its stats and prices, title is what players
-- call it, and name is what its models and colours are filed under (see ArmorStyles).
Gear.SETS = {
	{
		name = "Alley", title = "Ghost", tier = 1,
		Hat = "Ghost Hood", Body = "Ghost Vest", Gloves = "Ghost Gauntlets", Legs = "Ghost Boots",
	},
	{
		name = "Lantern", title = "Crimson Vanguard", tier = 1.9,
		Hat = "Vanguard Helm", Body = "Vanguard Plate", Gloves = "Vanguard Gauntlets", Legs = "Vanguard Greaves",
	},
	{
		name = "Railbreaker", title = "Iron Warden", tier = 3,
		Hat = "Warden Helm", Body = "Warden Plate", Gloves = "Warden Gauntlets", Legs = "Warden Greaves",
	},
}

-- What each slot always gives, at tier 1.
local MAIN = {
	Hat = { energy = 9 },
	Body = { health = 45, defense = 6 },
	Gloves = { damage = 0.06 },
	Legs = { speed = 0.016, dashCost = 0.035 },
}

-- Extra stats, from the worst roll to the best at tier 1.
local SUBS = {
	critChance = { 0.01, 0.025 },
	critDamage = { 0.05, 0.11 },
	cooldown = { 0.012, 0.028 },
	energyRate = { 0.5, 1.2 },
	charge = { 0.015, 0.035 }, -- off the wait for ultimates
	building = { 0.04, 0.09 },
	healthPercent = { 0.02, 0.05 },
	fists = { 0.03, 0.06 },
	katana = { 0.03, 0.06 },
	rings = { 0.03, 0.06 },
	bow = { 0.03, 0.06 },
}
Gear.SUB_ORDER = { "critChance", "critDamage", "cooldown", "energyRate", "charge", "building", "healthPercent", "fists", "katana", "rings", "bow" }

-- Legendary items only.
Gear.SPECIALS = {
	Hat = { name = "Soul Harvest", about = "Knocking out an enemy gives 10 energy" },
	Body = { name = "Second Wind", about = "Survive a deadly hit, once every 2 minutes" },
	Gloves = { name = "Executioner", about = "+40% damage to enemies below 30% health" },
	Legs = { name = "Slipstream", about = "Dodging an attack gives the dash's energy back" },
}

local LABELS = {
	energy = "energy", health = "health", defense = "defense", damage = "damage", speed = "move speed", dashCost = "dash cost",
	critChance = "critical chance", critDamage = "critical damage", cooldown = "cooldowns", energyRate = "energy per second",
	charge = "ultimate cooldowns", building = "building damage", healthPercent = "health", fists = "fist damage", katana = "katana damage", rings = "ring damage", bow = "bow damage",
}
local WHOLE = { energy = true, health = true, defense = true }
local LESS = { dashCost = true, cooldown = true, charge = true } -- these take away
local LEVEL_WORTH = 0.5 -- how much more a level makes an item worth as salvage, of what it was

function Gear.nameOf(item)
	local name = Gear.SETS[item.set][item.slot]
	return if item.level then string.format("%s +%d", name, item.level) else name
end

function Gear.rarityOf(item)
	return Gear.RARITIES[item.rarity]
end

function Gear.specialOf(item)
	return if item.rarity == #Gear.RARITIES then Gear.SPECIALS[item.slot] else nil
end

local function strength(item)
	return Gear.SETS[item.set].tier
end

-- Extra stats grow more slowly than main ones, or old items would be worthless.
local function subValue(item, sub)
	local range = SUBS[sub[1]]
	return (range[1] + (range[2] - range[1]) * sub[2]) * math.sqrt(strength(item))
end

-- Lists what an item gives: main stats first, as { stat, value }.
function Gear.lines(item)
	local lines = {}
	for stat, value in MAIN[item.slot] do
		local amount = value * strength(item) * Gear.rarityOf(item).main * (1 + (item.level or 0) * Gear.PER_LEVEL)
		table.insert(lines, { stat, if WHOLE[stat] then math.round(amount) else amount })
	end
	table.sort(lines, function(a, b)
		return a[1] > b[1]
	end)
	local mains = #lines
	for _, sub in item.subs do
		table.insert(lines, { sub[1], subValue(item, sub) })
	end
	return lines, mains
end

function Gear.describe(stat, value)
	local sign = if LESS[stat] then "-" else "+"
	local amount = if WHOLE[stat] then tostring(value)
		elseif stat == "energyRate" then string.format("%.1f", value)
		else string.format("%.1f%%", value * 100)
	return string.format("%s%s %s", sign, amount, LABELS[stat])
end

local function find(bag, id)
	for index, item in bag do
		if item.id == id then
			return item, index
		end
	end
	return nil
end
Gear.find = find

-- The bonuses of everything worn, added up for Stats.compute.
function Gear.sum(bag, worn)
	local total = {}
	for _, slot in Gear.SLOTS do
		local item = worn[slot] and find(bag, worn[slot])
		if item then
			local lines = Gear.lines(item)
			table.insert(lines, Enchants.line(item)) -- adds nothing if it has none
			for _, line in lines do
				total[line[1]] = (total[line[1]] or 0) + line[2]
			end
		end
	end
	return total
end

function Gear.salvage(item)
	return math.round(Gear.rarityOf(item).salvage * strength(item) * (1 + (item.level or 0) * LEVEL_WORTH))
end

function Gear.rerollPrice(item)
	return math.round(Gear.rarityOf(item).salvage * strength(item)) * 2
end

-- Making items --------------------------------------------------------------------

-- An extra stat the item does not have yet, as { stat, quality }.
local function pickSub(item, random)
	local choices = {}
	for _, stat in Gear.SUB_ORDER do
		local isTaken = false
		for _, sub in item.subs do
			isTaken = isTaken or sub[1] == stat
		end
		if not isTaken then
			table.insert(choices, stat)
		end
	end
	return { choices[random:NextInteger(1, #choices)], math.round(random:NextNumber() * 100) / 100 }
end

function Gear.addSub(item, random)
	table.insert(item.subs, pickSub(item, random))
end

local function rollRarity(odds, least, random)
	local roll = random:NextNumber()
	for rarity, chance in odds do
		roll -= chance
		if roll < 0 then
			return math.max(rarity, least)
		end
	end
	return least
end

-- isLucky makes it Rare or better.
function Gear.roll(set, isBoss, isLucky, random)
	local item = {
		set = set,
		slot = Gear.SLOTS[random:NextInteger(1, #Gear.SLOTS)],
		rarity = rollRarity(if isBoss then BOSS_ODDS else MOB_ODDS, if isLucky then 3 else 1, random),
		subs = {},
	}
	for _ = 1, Gear.rarityOf(item).subs do
		Gear.addSub(item, random)
	end
	return item
end

-- Swaps one extra stat for a different one.
function Gear.reroll(item, index, random)
	item.subs[index] = pickSub(item, random) -- the old one is still there, so it is not picked again
end

return Gear
