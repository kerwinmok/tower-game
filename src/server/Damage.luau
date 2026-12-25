-- Works out how hard a player hits.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Catalog = require(ReplicatedStorage.Shared.Catalog)
local Levels = require(ReplicatedStorage.Shared.Levels)
local Progression = require(script.Parent.Progression)

local random = Random.new()

local Damage = {}

-- What every kind of damage starts from. skill is the shop item whose rank adds
-- to it, if there is one.
local function base(player, weapon, move, skill)
	local owned = Progression.owned(player)
	return Levels.power(Progression.level(player))
		* move
		* Catalog.weaponPower(Catalog.rank(owned, weapon))
		* (if skill then Catalog.skillPower(Catalog.rank(owned, skill)) else 1)
end

-- Against enemies. weapon is Fists, Katana or Rings. Returns the damage and whether it
-- was a critical hit.
function Damage.toMob(player, weapon, move, skill)
	local stats = Progression.stats(player)
	local isCrit = random:NextNumber() < stats.critChance
	return base(player, weapon, move, skill) * stats[weapon] * (if isCrit then stats.critDamage else 1), isCrit
end

-- Against walls, Seals and rubble.
function Damage.toBuilding(player, weapon, move, skill)
	return base(player, weapon, move, skill) * Progression.stats(player).building
end

return Damage
