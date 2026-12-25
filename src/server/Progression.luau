--[[
	Levels, XP, stat points and what a player owns. Level, XP, Highest and Area
	are attributes, which every screen can read; the rest goes only to the player
	it belongs to.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Catalog = require(ReplicatedStorage.Shared.Catalog)
local Dashes = require(ReplicatedStorage.Shared.Dashes)
local Gear = require(ReplicatedStorage.Shared.Gear)
local Levels = require(ReplicatedStorage.Shared.Levels)
local Stats = require(ReplicatedStorage.Shared.Stats)
local Broadcast = require(script.Parent.Broadcast)
local Profile = require(script.Parent.Profile)

local SHARED = { "points", "dash", "settings", "owned", "bag", "worn" }

local Progression = {}

-- Called with a player whose stats changed, and whether to heal them.
Progression.onStats = nil

local computed = {} -- [player] = finished stats
local starter = Stats.compute(1, Stats.none())
local nothing = {}

function Progression.level(player)
	return player:GetAttribute("Level") or 1
end

function Progression.stats(player)
	return computed[player] or starter
end

-- What the player has bought, as { [id] = rank }.
function Progression.owned(player)
	local data = Profile.get(player)
	return if data then data.owned else nothing
end

function Progression.rank(player, id)
	return Catalog.rank(Progression.owned(player), id)
end

function Progression.has(player, id)
	return Progression.rank(player, id) > 0
end

function Progression.isEvolved(player, id)
	return Catalog.isEvolved(Progression.owned(player), id)
end

-- Is the player wearing a legendary item in this slot?
function Progression.special(player, slot)
	local data = Profile.get(player)
	local item = data and data.worn[slot] and Gear.find(data.bag, data.worn[slot])
	return item ~= nil and Gear.specialOf(item) ~= nil
end

-- Sends the private part of someone's progress to their own screen. With a key,
-- only that part.
function Progression.share(player, key)
	local data = Profile.get(player)
	if not data then
		return
	end
	local values = {}
	for _, name in if type(key) == "string" then { key } else SHARED do
		values[name] = data[name]
	end
	player:SetAttribute("KatanaRank", Catalog.rank(data.owned, "Katana")) -- everyone can see how good the blade is
	if not key then
		values.saving = if Profile.isTemporary() then "temporary" elseif Profile.canSave(player) then "on" else "off"
	end
	ReplicatedStorage.Remotes.Data:FireClient(player, values)
end

-- Works out someone's stats again after anything they depend on has changed.
function Progression.refresh(player, heal)
	local data = Profile.get(player)
	if not data then
		return
	end
	computed[player] = Stats.compute(data.level, data.points, Gear.sum(data.bag, data.worn))
	if Progression.onStats then
		Progression.onStats(player, heal)
	end
end
local refresh = Progression.refresh

-- Loads the player's progress. Returns false if they left meanwhile.
function Progression.setUp(player)
	local data = Profile.load(player)
	if not data then
		return false
	end
	player:SetAttribute("Level", data.level)
	player:SetAttribute("XP", data.xp)
	player:SetAttribute("Highest", data.highest)
	player:SetAttribute("Area", 0) -- 0 is the city, otherwise the floor they are on
	refresh(player, true)
	return true
end

function Progression.forget(player)
	computed[player] = nil
end

local function setLevel(player, data, level, xp)
	data.level, data.xp = level, xp
	player:SetAttribute("Level", level)
	player:SetAttribute("XP", xp)
	refresh(player, true)
end

-- For testing in Studio: swaps the player's progress for a ready-made one.
function Progression.become(player, stage, mastery)
	local data = Profile.get(player)
	if not data then
		return
	end
	data.points = Stats.none()
	data.shards = stage.shards
	data.owned = table.clone(Catalog.FREE)
	for id in Catalog.list do
		if stage.everything then
			data.owned[id] = Catalog.most(id)
		elseif stage.owned[id] then
			data.owned[id] = stage.owned[id]
		end
	end
	for track in data.mastery do
		data.mastery[track] = mastery
	end
	data.dash = if data.owned[data.dash] then data.dash else "Normal"
	data.bag, data.worn = {}, {}
	if stage.set then
		local random = Random.new()
		for index, slot in Gear.SLOTS do
			local item = Gear.roll(stage.set, true, false, random)
			item.id, item.slot, item.rarity, item.subs = index, slot, stage.rarity, {}
			for _ = 1, Gear.RARITIES[stage.rarity].subs do
				Gear.addSub(item, random)
			end
			table.insert(data.bag, item)
			data.worn[slot] = index
		end
	end
	data.nextItem = #data.bag + 1
	setLevel(player, data, stage.level, 0)
	Progression.share(player)
end

function Progression.addXp(player, amount)
	local data = Profile.get(player)
	if not data or player.Parent ~= Players then
		return
	end
	local before, level = data.level, data.level
	local xp = data.xp + amount
	while level < Levels.MAX and xp >= Levels.xpNeeded(level) do
		xp -= Levels.xpNeeded(level)
		level += 1
	end
	if level == Levels.MAX then
		xp = 0
	end
	if level > before then
		setLevel(player, data, level, xp)
		Broadcast.area(player:GetAttribute("Area"), "levelUp", player, before, level)
	else
		data.xp = xp
		player:SetAttribute("XP", xp)
	end
end

function Progression.openFloor(player, number)
	local data = Profile.get(player)
	if data and data.highest < number then
		data.highest = number
		player:SetAttribute("Highest", number)
		return true
	end
	return false
end

-- Puts points into a stat. Asking for more than there are uses what is left.
function Progression.spendPoints(player, stat, amount)
	local data = Profile.get(player)
	if not data or not table.find(Stats.ORDER, stat) or type(amount) ~= "number" or amount ~= amount then
		return
	end
	local room = Stats.MOST - data.points[stat]
	amount = math.clamp(math.floor(amount), 0, math.min(Stats.left(data.level, data.points), room))
	if amount > 0 then
		data.points[stat] += amount
		refresh(player, false)
		Progression.share(player, "points")
	end
end

function Progression.resetPoints(player)
	local data = Profile.get(player)
	if not data then
		return
	elseif player:GetAttribute("Area") ~= 0 then
		Broadcast.to(player, "notice", "Go back to the city to reset your stats")
		return
	end
	data.points = Stats.none()
	refresh(player, false)
	Progression.share(player, "points")
end

function Progression.chooseDash(player, name)
	local data = Profile.get(player)
	local dash = Dashes.list[name]
	if data and dash and Progression.has(player, name) then
		data.dash = name
		Progression.share(player, "dash")
	end
end

return Progression
