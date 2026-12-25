-- The Smith and the Enchanter: raising gear, melting it together and enchanting it.
-- What it costs is in shared/Forging and shared/Enchants.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Enchants = require(ReplicatedStorage.Shared.Enchants)
local Forging = require(ReplicatedStorage.Shared.Forging)
local Gear = require(ReplicatedStorage.Shared.Gear)
local Layout = require(ReplicatedStorage.Shared.Bastion)
local Broadcast = require(script.Parent.Broadcast)
local Characters = require(script.Parent.Characters)
local Inventory = require(script.Parent.Inventory)
local Profile = require(script.Parent.Profile)
local Progression = require(script.Parent.Progression)
local Wallet = require(script.Parent.Wallet)

local random = Random.new()

local Smithy = {}

-- The player's save, if they are standing at this station.
local function workAt(player, station)
	local root = Characters.rootOf(player)
	return if root and Layout.isAt(root.Position, station) then Profile.get(player) else nil
end

local function changed(player, data, item)
	if data.worn[item.slot] == item.id then
		Progression.refresh(player)
	end
	Progression.share(player, "bag")
end

-- level is the one the player means to reach, so that two quick clicks never pay twice.
function Smithy.temper(player, id, level)
	local data = workAt(player, "Forge")
	local item = data and Gear.find(data.bag, id)
	if not item or level ~= (item.level or 0) + 1 then
		return
	end
	local price = Forging.temperPrice(item)
	if price and Wallet.spend(player, price) then
		item.level = level
		changed(player, data, item)
		Broadcast.to(player, "tempered", item)
	end
end

function Smithy.fuse(player, ids)
	local data = workAt(player, "Forge")
	if not data or type(ids) ~= "table" then
		return
	end
	local items = {}
	for index = 1, Forging.FUSES do
		local item = Gear.find(data.bag, ids[index])
		if not item then
			return
		end
		items[index] = item
	end
	if Forging.fuseProblem(items, data.worn) or not Wallet.spend(player, Forging.fusePrice(items)) then
		return
	end
	for _, item in items do
		local _, place = Gear.find(data.bag, item.id)
		table.remove(data.bag, place)
	end
	local made = Forging.fuse(items, random)
	Inventory.give(player, made)
	Broadcast.to(player, "fused", made)
end

-- rank is the one the player saw, for the same reason as level above.
function Smithy.enchant(player, id, name, rank)
	local data = workAt(player, "Enchant")
	local item = data and Gear.find(data.bag, id)
	local enchant = item and type(name) == "string" and Enchants.find(item.slot, name)
	if not enchant or Enchants.nextRank(item, name) ~= rank then
		return
	end
	if Wallet.spend(player, Enchants.price(rank, Gear.SETS[item.set].tier)) then
		item.enchant = { name, rank }
		changed(player, data, item)
		Broadcast.to(player, "enchanted", item)
	end
end

return Smithy
