-- Gear: finding it, wearing it, and turning it into Shards.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Gear = require(ReplicatedStorage.Shared.Gear)
local Broadcast = require(script.Parent.Broadcast)
local Outfit = require(script.Parent.Outfit)
local Profile = require(script.Parent.Profile)
local Progression = require(script.Parent.Progression)
local Wallet = require(script.Parent.Wallet)

local random = Random.new()

local Inventory = {}

-- Adds an item to the bag. A full bag turns it into Shards instead.
function Inventory.give(player, item, position)
	local data = Profile.get(player)
	if not data then
		return
	end
	if #data.bag >= Gear.BAG then
		Broadcast.to(player, "gearSold", item, Wallet.earn(player, Gear.salvage(item)))
		return
	end
	item.id = data.nextItem
	data.nextItem += 1
	table.insert(data.bag, item)
	Progression.share(player, "bag")
	Broadcast.to(player, "gear", item, position)
end

-- Rolls for something from a beaten enemy.
function Inventory.drop(player, floor, isBoss, position)
	local data = Profile.get(player)
	if not data or not Gear.SETS[floor] or (not isBoss and random:NextNumber() >= Gear.MOB_CHANCE) then
		return
	end
	local isLucky = isBoss and data.bossesSinceRare + 1 >= Gear.PITY
	local item = Gear.roll(floor, isBoss, isLucky, random)
	if isBoss then
		data.bossesSinceRare = if item.rarity >= 3 then 0 else data.bossesSinceRare + 1
	end
	Inventory.give(player, item, position)
end

local function wearing(player, data)
	Outfit.dress(player, player.Character)
	Progression.refresh(player)
	Progression.share(player, "worn")
end

function Inventory.wear(player, id)
	local data = Profile.get(player)
	local item = data and Gear.find(data.bag, id)
	if item and data.worn[item.slot] ~= id then
		data.worn[item.slot] = id
		wearing(player, data)
	end
end

function Inventory.takeOff(player, slot)
	local data = Profile.get(player)
	if data and table.find(Gear.SLOTS, slot) and data.worn[slot] then
		data.worn[slot] = nil
		wearing(player, data)
	end
end

-- ids is a list, so that a whole bag of junk goes in one request.
function Inventory.salvage(player, ids)
	local data = Profile.get(player)
	if not data or type(ids) ~= "table" then
		return
	end
	local total = 0
	for count, id in ipairs(ids) do
		local item, index = Gear.find(data.bag, id)
		if count > Gear.BAG then
			break
		elseif item and data.worn[item.slot] ~= item.id then
			table.remove(data.bag, index)
			total += Gear.salvage(item)
		end
	end
	if total > 0 then
		Progression.share(player, "bag")
		Broadcast.to(player, "salvaged", Wallet.earn(player, total))
	end
end

function Inventory.reroll(player, id, index)
	local data = Profile.get(player)
	local item = data and Gear.find(data.bag, id)
	if not item or type(index) ~= "number" or not item.subs[index] or not Wallet.spend(player, Gear.rerollPrice(item)) then
		return
	end
	Gear.reroll(item, index, random)
	if data.worn[item.slot] == id then
		Progression.refresh(player)
	end
	Progression.share(player, "bag")
end

return Inventory
