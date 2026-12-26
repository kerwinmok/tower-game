-- Each player's saved progress: loaded when they join, saved every few minutes,
-- when they leave and when the server closes.

local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Catalog = require(ReplicatedStorage.Shared.Catalog)
local Dashes = require(ReplicatedStorage.Shared.Dashes)
local Loadout = require(ReplicatedStorage.Shared.Loadout)
local Mastery = require(ReplicatedStorage.Shared.Mastery)
local SettingsInfo = require(ReplicatedStorage.Shared.SettingsInfo)
local Stats = require(ReplicatedStorage.Shared.Stats)
local ProfileStore = require(script.Parent.ProfileStore)
local Safe = require(script.Parent.Safe)
local World = require(script.Parent.World)

local AUTOSAVE = 180
local STORE = "Players_1"

local TEMPLATE = {
	level = 1,
	xp = 0,
	highest = 1, -- the highest floor they may enter
	points = Stats.none(),
	shards = 0,
	owned = table.clone(Catalog.FREE), -- what they bought in the shop, and its rank
	mastery = {}, -- work done in each track, filled in below
	dash = Dashes.START,
	innate = "", -- the element they were born with, chosen when they first join
	element = "", -- the one in use
	rolls = 0, -- how many times they can still roll for another one
	beacons = {}, -- [id of a district] = 1, for the ones they have lit
	weapon = Loadout.START, -- the one in hand
	bag = {},
	worn = {}, -- [slot] = item id
	nextItem = 1,
	bossesSinceRare = 0,
	cacheAt = 0, -- when they last opened the supply cache
	waits = {}, -- [ultimate] = when it is ready again, for those who are changing servers
	settings = SettingsInfo.defaults(),
}

for _, track in Mastery.ORDER do
	TEMPLATE.mastery[track] = 0
end

local Profile = {}

local profiles = {} -- [player] = profile
local store

-- Stands in for the real thing while the game is unpublished. It lasts until
-- the server stops.
local function memoryStore()
	local records = {}
	return {
		UpdateAsync = function(_, key, change)
			local result = change(ProfileStore.copy(records[key]))
			if result ~= nil then
				records[key] = ProfileStore.copy(result)
			end
			return result
		end,
	}
end

local function openStore()
	if game.GameId == 0 then
		return memoryStore()
	end
	local ok, real = pcall(DataStoreService.GetDataStore, DataStoreService, STORE)
	return if ok then real else nil
end

-- The player's saved values. Nil until loaded, and after they leave.
function Profile.get(player)
	local profile = profiles[player]
	return profile and profile.data
end

function Profile.canSave(player)
	local profile = profiles[player]
	return profile ~= nil and profile.canSave
end

function Profile.isTemporary()
	return game.GameId == 0
end

function Profile.load(player)
	local profile
	if store then
		profile = store:load("User_" .. player.UserId, player.UserId)
	else
		profile = { data = ProfileStore.copy(TEMPLATE), canSave = false, problem = "saving is unavailable" }
	end
	if profile.problem then
		warn(string.format("[Profile] Playing without saving for %d: %s", player.UserId, profile.problem))
	end
	local brought = RunService:IsStudio() and not profile.canSave and World.sentWith(player).progress
	if brought then
		profile.data = ProfileStore.fillIn(ProfileStore.copy(brought), TEMPLATE)
	end
	if player.Parent ~= Players then -- left while it was loading
		if store and profile.canSave then
			store:save(profile, true)
		end
		return nil
	end
	profile.data.settings = SettingsInfo.clean(profile.data.settings)
	profile.nextSave = os.clock() + AUTOSAVE * (0.5 + math.random() * 0.5) -- spread out over time
	profiles[player] = profile
	return profile.data
end

function Profile.release(player)
	local profile = profiles[player]
	profiles[player] = nil
	if profile and store then
		store:save(profile, true)
	end
end

-- Saves, and lets another server have the record from here on. Returns false if that did
-- not work. Someone whose progress is not being saved anyway has nothing to lose.
function Profile.handOver(player)
	local profile = profiles[player]
	if not profile then
		return false
	end
	return not store or not profile.canSave or store:save(profile, true)
end

-- They did not leave after all.
function Profile.takeBack(player)
	local profile = profiles[player]
	if profile and store and not profile.canSave and not profile.problem then
		store:reclaim(profile)
	end
end

function Profile.start()
	local real = openStore()
	store = real and ProfileStore.new(real, if game.JobId ~= "" then game.JobId else HttpService:GenerateGUID(false), TEMPLATE)

	Safe.loop("Autosave", 5, function()
		for player, profile in table.clone(profiles) do
			if store and profile.canSave and os.clock() > profile.nextSave then
				profile.nextSave = os.clock() + AUTOSAVE
				task.spawn(Safe.call, "Autosave", store.save, store, profile, false)
			end
		end
	end)

	game:BindToClose(function()
		local waiting = 0
		for player in table.clone(profiles) do
			waiting += 1
			task.spawn(function()
				Safe.call("Closing save", Profile.release, player)
				waiting -= 1
			end)
		end
		local deadline = os.clock() + 25
		while waiting > 0 and os.clock() < deadline do
			task.wait()
		end
	end)
end

return Profile
