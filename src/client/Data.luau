-- This player's own progress, as last sent by the server.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Catalog = require(ReplicatedStorage.Shared.Catalog)
local Gear = require(ReplicatedStorage.Shared.Gear)
local Levels = require(ReplicatedStorage.Shared.Levels)
local Mastery = require(ReplicatedStorage.Shared.Mastery)
local Stats = require(ReplicatedStorage.Shared.Stats)

local player = Players.LocalPlayer

local Data = {
	points = Stats.none(),
	dash = "Normal",
	owned = Catalog.FREE,
	bag = {},
	worn = {},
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

function Data.stats()
	stats = stats or Stats.compute(Data.level(), Data.points, Gear.sum(Data.bag, Data.worn))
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

-- Damage of a plain punch against a wall.
function Data.wallPower()
	return Levels.power(Data.level()) * Catalog.weaponPower(Data.rank("Fists")) * Data.stats().building
end

local function changed()
	stats = nil
	for _, fn in listeners do
		task.spawn(fn)
	end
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
