-- This player's own progress, as last sent by the server.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Catalog = require(ReplicatedStorage.Shared.Catalog)
local Dashes = require(ReplicatedStorage.Shared.Dashes)
local Elements = require(ReplicatedStorage.Shared.Elements)
local Gear = require(ReplicatedStorage.Shared.Gear)
local Levels = require(ReplicatedStorage.Shared.Levels)
local Mastery = require(ReplicatedStorage.Shared.Mastery)
local Stats = require(ReplicatedStorage.Shared.Stats)

local player = Players.LocalPlayer

local Data = {
	points = Stats.none(),
	dash = Dashes.START,
	element = "Light", -- until the real one arrives
	innate = "",
	owned = Catalog.FREE,
	bag = {},
	worn = {},
	rolls = 0, -- for another element
	beacons = {}, -- [district] = 1 for the ones that are lit
	saving = "on",
}

local listeners = {}
local stats

function Data.onChange(fn)
	table.insert(listeners, fn)
end

function Data.level()
	return player:GetAttribute("Level") or 1
end

-- The finished stats with this gear worn.
function Data.statsWith(worn)
	local element = Data.element
	local grasp = Elements.grasp(element, Data.innate, Data.rank(element), Catalog.isEvolved(Data.owned, element))
	return Stats.compute(Data.level(), Data.points, Gear.sum(Data.bag, worn), grasp)
end

function Data.stats()
	stats = stats or Data.statsWith(Data.worn)
	return stats
end

function Data.shards()
	return player:GetAttribute("Shards") or 0
end

-- The level reached in a track, and the work done towards the next one.
function Data.mastery(track)
	return Mastery.level(player:GetAttribute("Mastery" .. track) or 0)
end

function Data.rank(id)
	return Catalog.rank(Data.owned, id)
end

function Data.has(id)
	return Data.rank(id) > 0
end

-- What a move with a damage of 1 does to a wall. skill is the shop item whose rank adds
-- to it, if there is one.
function Data.wallPower(weapon, skill)
	return Levels.power(Data.level()) * Catalog.weaponPower(Data.rank(weapon or "Fists")) * (if skill then Catalog.skillPower(Data.rank(skill)) else 1) * Data.stats().building
end

local function changed()
	stats = nil
	for _, fn in listeners do
		task.spawn(fn)
	end
end

-- Changes something here right away, when the server is about to agree.
function Data.set(key, value)
	Data[key] = value
	changed()
end

function Data.start()
	ReplicatedStorage.Remotes.Data.OnClientEvent:Connect(function(values)
		for key, value in values do
			Data[key] = value
		end
		changed()
	end)
	player:GetAttributeChangedSignal("Level"):Connect(changed)
	-- Ask until it arrives: the server may still be loading the save.
	task.spawn(function()
		while not Data.settings do
			Data.ask("hello")
			task.wait(1.2)
		end
	end)
end

function Data.ask(kind, ...)
	ReplicatedStorage.Remotes.Ask:FireServer(kind, ...)
end

return Data
