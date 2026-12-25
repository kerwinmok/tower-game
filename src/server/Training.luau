-- Mastery: getting better at whatever a player actually uses.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Mastery = require(ReplicatedStorage.Shared.Mastery)
local Broadcast = require(script.Parent.Broadcast)
local Profile = require(script.Parent.Profile)
local Vitals = require(script.Parent.Vitals)

local DASH_TIME = 2.5 -- seconds after a dash in which hits also teach Movement
local MOVING_SHARE = 0.8
local DODGE_WORTH = 6
local IMBUED_SHARE = 0.5 -- of every other hit also teaches the element

local Training = {}

local dashedAt = {}

function Training.level(player, track)
	local data = Profile.get(player)
	return if data then (Mastery.level(data.mastery[track])) else 1
end

function Training.add(player, track, work)
	local data = Profile.get(player)
	if not data or work <= 0 then
		return
	end
	local before = Mastery.level(data.mastery[track])
	data.mastery[track] = math.min(data.mastery[track] + work, Mastery.total(Mastery.MAX))
	player:SetAttribute("Mastery" .. track, data.mastery[track])
	local now = Mastery.level(data.mastery[track])
	if now > before then
		Broadcast.to(player, "mastery", track, now)
	end
end

-- A hit on an enemy. work is what the damage was worth in plain punches.
function Training.hit(player, track, work, mobLevel)
	work *= Mastery.worth(player:GetAttribute("Level") or 1, mobLevel)
	Training.add(player, track, work)
	if track ~= "Element" then
		Training.add(player, "Element", work * IMBUED_SHARE)
	end
	if os.clock() - (dashedAt[player] or 0) < DASH_TIME or Vitals.isFast(player) then
		Training.add(player, "Movement", work * MOVING_SHARE)
	end
end

function Training.dashed(player)
	dashedAt[player] = os.clock()
end

function Training.dodged(player)
	Training.add(player, "Movement", DODGE_WORTH)
end

function Training.setUp(player)
	local data = Profile.get(player)
	if data then
		for _, track in Mastery.ORDER do
			player:SetAttribute("Mastery" .. track, data.mastery[track])
		end
	end
end

function Training.start()
	Players.PlayerRemoving:Connect(function(player)
		dashedAt[player] = nil
	end)
end

return Training
