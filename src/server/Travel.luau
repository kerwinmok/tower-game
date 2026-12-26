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

return Travel
