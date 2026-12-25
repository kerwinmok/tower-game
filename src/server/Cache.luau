-- The supply cache in the Bastion: some Shards and a piece of gear, once every so often.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Economy = require(ReplicatedStorage.Shared.Economy)
local Gear = require(ReplicatedStorage.Shared.Gear)
local Layout = require(ReplicatedStorage.Shared.Bastion)
local Broadcast = require(script.Parent.Broadcast)
local Characters = require(script.Parent.Characters)
local Inventory = require(script.Parent.Inventory)
local Profile = require(script.Parent.Profile)
local Wallet = require(script.Parent.Wallet)

local random = Random.new()

local Cache = {}

function Cache.open(player)
	local data, root = Profile.get(player), Characters.rootOf(player)
	if not data or not root or not Layout.isAt(root.Position, "Cache") then
		return
	end
	local left = data.cacheAt + Layout.CACHE_WAIT - os.time()
	if left > 0 then
		Broadcast.to(player, "notice", string.format("New supplies in %d:%02d", left // 60, left % 60))
		return
	end
	data.cacheAt = os.time()
	player:SetAttribute("CacheAt", data.cacheAt + Layout.CACHE_WAIT)
	local set = math.min(player:GetAttribute("Highest") or 1, #Gear.SETS)
	local paid = Wallet.earn(player, Economy.supplies(data.level))
	Broadcast.to(player, "supplies", paid)
	Inventory.give(player, Gear.roll(set, false, false, random), root.Position + root.CFrame.LookVector * 5)
end

return Cache
