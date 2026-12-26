--[[
	Takes players to another server: from the Bastion to a floor, on to the next floor, or
	back again. Those who leave for the same floor shortly after each other end up together.

	Progress is saved and let go of before anyone leaves, so the next server can have it at
	once. If that fails they stay, because they would arrive without it.
]]

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")

local Abilities = require(script.Parent.Abilities)
local Broadcast = require(script.Parent.Broadcast)
local Characters = require(script.Parent.Characters)
local Profile = require(script.Parent.Profile)
local Vitals = require(script.Parent.Vitals)
local World = require(script.Parent.World)

local TOGETHER, MOST = 150, 6 -- seconds in which players join the same run of a floor, and how many
local TRIES = 3
local GIVE_UP = 25 -- seconds
local COVERED = 0.4 -- until the loading screen is up

local Travel = {
	works = game.PlaceId ~= 0, -- a place that was never saved to Roblox has nowhere to go
}

local runs = {} -- [floor] = the run that is still open to join
local trips = {} -- [player] = where they are going, while they are still here

local function runOf(floor)
	local run = runs[floor]
	if not run or run.count >= MOST or os.clock() > run.closes then
		run = { id = HttpService:GenerateGUID(false), count = 0, closes = os.clock() + TOGETHER }
		runs[floor] = run
	end
	run.count += 1
	return run.id
end

-- The server to come back to: this one, or for those already on a floor, where they set out.
local function homeOf(player)
	if World.floor ~= 0 then
		local home = World.sentWith(player).home
		return if type(home) == "table" then home else {}
	elseif game.PrivateServerId ~= "" then
		return { vip = game.PrivateServerId }
	end
	return { server = if game.JobId ~= "" then game.JobId else nil }
end

local function optionsFor(player, trip)
	local options, home = Instance.new("TeleportOptions"), homeOf(player)
	if trip.floor ~= 0 then
		options.ReservedServerId = runOf(trip.floor)
	elseif trip.tries == 1 and type(home.vip) == "string" then
		options.VipServerId = home.vip
	elseif trip.tries == 1 and type(home.server) == "string" then
		options.ServerInstanceId = home.server
	end
	options:SetTeleportData({
		floor = trip.floor,
		home = home,
		-- Studio does not save, so there it goes along instead.
		progress = if RunService:IsStudio() then Profile.get(player) else nil,
		stage = player:GetAttribute("TestStage"),
	})
	return options
end

local function stay(player, trip, message)
	if trips[player] ~= trip then
		return
	end
	trips[player] = nil
	Profile.takeBack(player)
	Broadcast.to(player, "stayed")
	if message then
		Broadcast.to(player, "notice", message)
	end
end

local go

local function failed(player, trip, result)
	if trips[player] ~= trip then
		return
	elseif trip.tries >= TRIES or RunService:IsStudio() then
		Travel.works = not RunService:IsStudio() -- there, floors are built in this server instead
		stay(player, trip, if Travel.works then "The way there is blocked right now. Please try again." else nil)
		return
	end
	if result == Enum.TeleportResult.GameFull then
		runs[trip.floor] = nil
	end
	task.wait(if result == Enum.TeleportResult.Flooded then 4 else 1)
	if trips[player] == trip then
		go(player, trip)
	end
end

function go(player, trip)
	trip.tries += 1
	local ok, problem = pcall(function()
		TeleportService:TeleportAsync(game.PlaceId, { player }, optionsFor(player, trip))
	end)
	if not ok then
		warn("[Travel] " .. tostring(problem))
		failed(player, trip)
	end
end

-- Sends a player to a floor, or to the city for floor 0. Returns once they are gone, or
-- once it is clear that they are staying.
function Travel.send(player, floor)
	if trips[player] then
		return
	end
	local trip = { floor = floor, tries = 0 }
	trips[player] = trip
	Vitals.setRunning(player, false)
	Characters.makeImmune(player, GIVE_UP)
	Broadcast.to(player, "travel", floor)
	Abilities.keepWaits(player)
	local covered = os.clock() + COVERED
	if not Profile.handOver(player) then
		stay(player, trip, "Your progress could not be saved, so you are staying here. Please try again.")
		return
	end
	task.wait(covered - os.clock())
	if trips[player] == trip then
		go(player, trip)
	end
	local deadline = os.clock() + GIVE_UP
	while trips[player] == trip and os.clock() < deadline do
		task.wait(0.1)
	end
	stay(player, trip, "The way there is blocked right now. Please try again.")
end

function Travel.start()
	TeleportService.TeleportInitFailed:Connect(function(player, result, message)
		warn(string.format("[Travel] %s: %s", result.Name, message))
		if trips[player] then
			failed(player, trips[player], result)
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		trips[player] = nil
	end)
	Characters.onJoined = function(player)
		Abilities.takeUpWaits(player)
		player:SetAttribute("TestStage", World.sentWith(player).stage)
		-- Nothing to stand on, or they should not have got here.
		if World.failed or World.floor > player:GetAttribute("Highest") then
			Travel.send(player, 0)
		end
	end
end

return Travel
