--[[
	Levels, XP, stat points and what a player owns. Level, XP, Highest and Area
	are attributes, which every screen can read, and so is the Element in use; the
	rest goes only to the player it belongs to.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Bastion = require(ReplicatedStorage.Shared.Bastion)
local Catalog = require(ReplicatedStorage.Shared.Catalog)
local Dashes = require(ReplicatedStorage.Shared.Dashes)
local Elements = require(ReplicatedStorage.Shared.Elements)
local Enchants = require(ReplicatedStorage.Shared.Enchants)
local Gear = require(ReplicatedStorage.Shared.Gear)
local Levels = require(ReplicatedStorage.Shared.Levels)
local Loadout = require(ReplicatedStorage.Shared.Loadout)
local Sprawl = require(ReplicatedStorage.Shared.Sprawl)
local Stats = require(ReplicatedStorage.Shared.Stats)
local Broadcast = require(script.Parent.Broadcast)
local Profile = require(script.Parent.Profile)
local World = require(script.Parent.World)

local SHARED = { "points", "dash", "settings", "owned", "bag", "worn", "element", "innate", "rolls", "beacons" }

local Progression = {}

-- Called with a player whose stats changed, and whether to heal them.
Progression.onStats = nil

local computed = {} -- [player] = finished stats
local stone = {} -- [player] = { power, defense, till } while their weapon is coated in stone
local wards = {} -- [player] = { defense } while the rings circle them
local plates = {} -- [player] = { defense, till, shownAt }: the stone that heavy hits leave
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

-- The element their attacks are imbued with. Nil until their save has loaded.
function Progression.element(player)
	local data = Profile.get(player)
	return data and data.element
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
	for _, weapon in Loadout.ORDER do
		player:SetAttribute(weapon .. "Rank", Catalog.rank(data.owned, weapon)) -- everyone can see how good it is
	end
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
	local element = data.element
	local stats = Stats.compute(
		data.level, data.points, Gear.sum(data.bag, data.worn),
		Elements.grasp(element, data.innate, Catalog.rank(data.owned, element), Catalog.isEvolved(data.owned, element))
	)
	local coat = stone[player]
	if coat then
		for _, weapon in Loadout.ORDER do
			stats[weapon] *= coat.power
		end
		stats.building *= coat.power
		stats.defense += coat.defense
	end
	stats.defense += if wards[player] then wards[player].defense else 0
	stats.defense += if plates[player] then plates[player].defense else 0
	computed[player] = stats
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
	if not Elements.list[data.innate] then
		data.innate = Elements.ORDER[math.random(#Elements.ORDER)]
		data.element = data.innate
		Catalog.awaken(data.owned, data.innate)
		player:SetAttribute("JustBorn", true) -- their screen makes something of it
	end
	data.innate = data.element -- nobody has more than one any more
	player:SetAttribute("Element", data.element)
	player:SetAttribute("Level", data.level)
	player:SetAttribute("XP", data.xp)
	player:SetAttribute("Highest", data.highest)
	player:SetAttribute("Area", World.floor) -- 0 is the city, otherwise the floor they are on
	player:SetAttribute("CacheAt", data.cacheAt + Bastion.CACHE_WAIT) -- when the supply cache opens for them
	refresh(player, true)
	return true
end

function Progression.forget(player)
	computed[player], stone[player], wards[player], plates[player] = nil, nil, nil, nil
end

-- Coats their weapon in stone for a while: harder hits, and more defense. Ends
-- early when seconds is 0.
function Progression.reinforce(player, power, defense, seconds)
	local coat = if seconds > 0 then { power = power, defense = defense } else nil
	stone[player] = coat
	player:SetAttribute("Stone", if coat then Workspace:GetServerTimeNow() + seconds else nil) -- until when, for every screen
	refresh(player, false)
	if coat then
		task.delay(seconds, function()
			if stone[player] == coat then
				Progression.reinforce(player, 1, 0, 0)
			end
		end)
	end
end

--[[
	A layer of stone plates, for an element that has them. Heavy hits renew it all the time, so
	that alone does not work out the stats again or tell anyone more than twice a second.
]]
function Progression.plate(player)
	local data = Profile.get(player)
	local info = data and Elements.of(data.element).plate
	if not info then
		return
	end
	local now, plate = os.clock(), plates[player]
	if not plate then
		plate = { defense = info.defense, shownAt = 0 }
		plates[player] = plate
		refresh(player, false)
		task.delay(info.lasts, function()
			while plates[player] == plate and plate.till > os.clock() do
				task.wait(plate.till - os.clock())
			end
			if plates[player] == plate then
				plates[player] = nil
				refresh(player, false)
			end
		end)
	end
	plate.till = now + info.lasts
	if now - plate.shownAt > 0.5 then
		plate.shownAt = now
		player:SetAttribute("Plated", Workspace:GetServerTimeNow() + info.lasts) -- until when, for every screen
	end
end

-- Adds defense while the rings circle them, or ends that when seconds is 0. Returns
-- something to ask isWarded about.
function Progression.ward(player, defense, seconds)
	local ward = if seconds > 0 then { defense = defense } else nil
	wards[player] = ward
	player:SetAttribute("Orbit", if ward then Workspace:GetServerTimeNow() + seconds else nil) -- until when, for every screen
	refresh(player, false)
	return ward
end

function Progression.isWarded(player, ward)
	return ward ~= nil and wards[player] == ward
end

-- The weapon to take in hand again when they get a new body.
function Progression.weapon(player)
	local data = Profile.get(player)
	return if data and Loadout.weapons[data.weapon] and Progression.has(player, data.weapon) then data.weapon else Loadout.START
end

function Progression.setWeapon(player, name)
	local data = Profile.get(player)
	if data then
		data.weapon = name
	end
end

-- Changes their element, and gives them what comes with it. What they had improved about
-- the one before is kept, in case they ever get it back. Only Loadouts calls this. Returns
-- whether it did.
function Progression.imbue(player, name)
	local data = Profile.get(player)
	if not data or not Elements.list[name] or data.element == name then
		return false
	end
	data.element, data.innate = name, name
	Catalog.awaken(data.owned, name)
	player:SetAttribute("Element", name)
	plates[player] = nil
	player:SetAttribute("Plated", nil)
	Progression.reinforce(player, 1, 0, 0) -- the stone falls off, and the stats are worked out again
	for _, key in { "owned", "innate", "element" } do
		Progression.share(player, key)
	end
	return true
end

-- Uses up one roll. Returns the element it came to, which is never the one they have.
function Progression.roll(player)
	local data = Profile.get(player)
	if not data or data.rolls < 1 then
		return nil
	end
	data.rolls -= 1
	Progression.share(player, "rolls")
	local others = {}
	for _, name in Elements.ORDER do
		if name ~= data.element then
			table.insert(others, name)
		end
	end
	return others[math.random(#others)]
end

function Progression.giveRolls(player, count)
	local data = Profile.get(player)
	if data then
		data.rolls += count
		Progression.share(player, "rolls")
		Broadcast.to(player, "rolls", count)
	end
end

-- Something that cannot be bought, like the rings. Returns false if they have it already.
function Progression.find(player, id)
	local data = Profile.get(player)
	if not data or Progression.has(player, id) then
		return false
	end
	data.owned[id] = 1
	Progression.share(player, "owned")
	Broadcast.to(player, "found", id)
	return true
end

-- Remembers a beacon. Returns whether it is a new one.
function Progression.light(player, district)
	local data = Profile.get(player)
	if not data or data.beacons[district] then
		return false
	end
	data.beacons[district] = 1
	Progression.share(player, "beacons")
	return true
end

function Progression.hasLit(player, district)
	local data = Profile.get(player)
	return data ~= nil and data.beacons[district] ~= nil
end

local function setLevel(player, data, level, xp)
	data.level, data.xp = level, xp
	player:SetAttribute("Level", level)
	player:SetAttribute("XP", xp)
	refresh(player, true)
end

-- The best that an item can get. Each set has other enchants, so all of them are in the bag.
local function finest(set, slot, id)
	local enchant = Enchants.slots[slot][set % #Enchants.slots[slot] + 1]
	return {
		id = id, set = set, slot = slot, rarity = #Gear.RARITIES, level = Gear.MOST_LEVEL,
		subs = { { "critChance", 1 }, { "critDamage", 1 }, { "cooldown", 1 } },
		enchant = { enchant.id, Enchants.MOST },
	}
end

-- For testing in Studio: swaps the player's progress for a ready-made one.
function Progression.become(player, stage, mastery)
	local data = Profile.get(player)
	if not data then
		return
	end
	data.points = Stats.none()
	if stage.everything then
		for name in data.points do
			data.points[name] = Stats.MOST
		end
		for _, zone in Sprawl.zones do
			data.beacons[zone.id] = 1
		end
	end
	data.shards = stage.shards
	data.owned = table.clone(Catalog.FREE)
	for id in Catalog.list do
		if stage.everything then
			data.owned[id] = Catalog.most(id)
		elseif stage.owned[id] then
			data.owned[id] = stage.owned[id]
		end
	end
	Catalog.awaken(data.owned, data.innate, stage.element)
	if not data.owned[data.element] then
		data.element = data.innate
		player:SetAttribute("Element", data.element)
	end
	data.rolls = stage.rolls or 0
	for track in data.mastery do
		data.mastery[track] = mastery
	end
	data.dash = if stage.element or stage.everything then "Element" else Dashes.START
	data.bag, data.worn = {}, {}
	if stage.everything then
		for set in Gear.SETS do
			for _, slot in Gear.SLOTS do
				table.insert(data.bag, finest(set, slot, #data.bag + 1))
				if set == stage.set then
					data.worn[slot] = #data.bag
				end
			end
		end
	elseif stage.set then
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
	if data and table.find(Dashes.ORDER, name) and Progression.has(player, if name == "Element" then data.element .. "Dash" else name) then
		data.dash = name
		Progression.share(player, "dash")
	end
end

return Progression
