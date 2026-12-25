--[[
	What the Enchanter can put on gear. An item holds one enchant, kept on it as
	{ id, rank }, and each slot has three of its own to choose from.

		stat    the bonus it adds, for Stats.compute
		values  how much of it, at ranks 1 to 3
		about   that bonus in words; percent shows it times 100
]]

local Enchants = {}

Enchants.MOST = 3
Enchants.NUMERALS = { "I", "II", "III" }

local PRICES = { 250, 750, 2000 }

Enchants.slots = {
	Hat = {
		{ id = "Reservoir", stat = "energy", values = { 10, 18, 28 }, about = "+%d max energy" },
		{ id = "Quickening", stat = "cooldown", values = { 0.03, 0.05, 0.08 }, about = "-%d%% cooldowns", percent = true },
		{ id = "Insight", stat = "wisdom", values = { 0.08, 0.14, 0.2 }, about = "+%d%% XP from enemies", percent = true },
	},
	Body = {
		{ id = "Aegis", stat = "defense", values = { 6, 11, 18 }, about = "+%d defense" },
		{ id = "Briar", stat = "thorns", values = { 0.6, 1, 1.6 }, about = "Whoever hits you up close takes %d%% of a punch", percent = true },
		{ id = "Renewal", stat = "mending", values = { 0.5, 1, 1.75 }, about = "Heal %d%% faster out of a fight", percent = true },
	},
	Gloves = {
		{ id = "Keen Edge", stat = "critChance", values = { 0.03, 0.05, 0.08 }, about = "+%d%% critical chance", percent = true },
		{ id = "Sunder", stat = "cracks", values = { 0.2, 0.35, 0.55 }, about = "+%d%% damage to shields and armor", percent = true },
		{ id = "Siphon", stat = "leech", values = { 0.02, 0.035, 0.05 }, about = "Knocking out an enemy heals %s%% of your health", percent = true, isFine = true },
	},
	Legs = {
		{ id = "Swiftness", stat = "speed", values = { 0.02, 0.035, 0.05 }, about = "+%s%% move speed", percent = true, isFine = true },
		{ id = "Lightfoot", stat = "dashCost", values = { 0.05, 0.08, 0.12 }, about = "-%d%% dash cost", percent = true },
		{ id = "Fortune", stat = "fortune", values = { 0.06, 0.1, 0.15 }, about = "+%d%% Shards from enemies", percent = true },
	},
}

function Enchants.find(slot, id)
	for _, enchant in Enchants.slots[slot] do
		if enchant.id == id then
			return enchant
		end
	end
	return nil
end

function Enchants.describe(enchant, rank)
	local value = enchant.values[rank] * (if enchant.percent then 100 else 1)
	return string.format(enchant.about, if enchant.isFine then string.format("%g", math.round(value * 10) / 10) else math.round(value))
end

-- The bonus an item's enchant adds, as { stat, value }, or nil without one.
function Enchants.line(item)
	local enchant = item.enchant and Enchants.find(item.slot, item.enchant[1])
	return if enchant then { enchant.stat, enchant.values[item.enchant[2]] } else nil
end

-- "Siphon II", or nil without one.
function Enchants.nameOf(item)
	return if item.enchant then item.enchant[1] .. " " .. Enchants.NUMERALS[item.enchant[2]] else nil
end

-- The rank this enchant would get on an item, or nil if it is already as good as it gets.
-- A different one always starts from the first rank.
function Enchants.nextRank(item, id)
	local rank = if item.enchant and item.enchant[1] == id then item.enchant[2] + 1 else 1
	return if rank <= Enchants.MOST then rank else nil
end

-- tier is that of the item's set.
function Enchants.price(rank, tier)
	return math.round(PRICES[rank] * math.sqrt(tier) / 10) * 10
end

return Enchants
