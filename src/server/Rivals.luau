--[[
	Players against players, in the open world. It takes two: both have to have it switched
	on, and nobody is ever hurt inside the Bastion or on a floor of the Spire. Whoever loses
	only has to walk back; they keep everything.

	Attacks look for enemies through Mobs. For an attacker who has rivals, Mobs adds a
	stand-in for each of them, which has just enough of what an enemy has to be hit.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Bastion = require(ReplicatedStorage.Shared.Bastion)
local Levels = require(ReplicatedStorage.Shared.Levels)
local Broadcast = require(script.Parent.Broadcast)
local Characters = require(script.Parent.Characters)
local Goals = require(script.Parent.Goals)
local Progression = require(script.Parent.Progression)
local Style = require(script.Parent.Style)

local TOUGH = 18 -- plain punches from a player of the same level until someone is down
local PUSH, MOST_PUSH = 0.6, 48 -- of the push enemies get, and the hardest there is
local BURNS = 0.5 -- of what fire would go on to burn from an enemy, all at once
local STAYS_ON = 10 -- seconds after a fight before it can be switched off
local BODY = 1.6 -- how close to the middle of someone a shot has to pass

local Rivals = {}

local standIns = {} -- [player] = what attacks see
local foughtAt = {}

local function isOut(player)
	local root = Characters.rootOf(player)
	return if root and player:GetAttribute("PvP") and player:GetAttribute("Area") == 0 and not Bastion.contains(root.Position) then root else nil
end

function Rivals.canFight(one, other)
	return one ~= other and isOut(one) ~= nil and isOut(other) ~= nil
end

local LOOKS_UP = {
	__index = function(standIn, key)
		if key == "gone" then
			return isOut(standIn.rival) == nil
		elseif key == "model" then
			return standIn.rival.Character
		elseif key == "root" then
			return standIn.rival.Character and standIn.rival.Character:FindFirstChild("HumanoidRootPart")
		elseif key == "level" then
			return Progression.level(standIn.rival)
		end
		return nil
	end,
}

local function standInOf(player)
	if not standIns[player] then
		standIns[player] = setmetatable({ rival = player, scale = 1, grow = 1, boss = false, kind = {}, area = 0 }, LOOKS_UP)
	end
	return standIns[player]
end

-- Everyone this player can fight, with their bodies.
local function each(player)
	local found = {}
	if player and isOut(player) then
		for _, other in Players:GetPlayers() do
			local root = other ~= player and isOut(other)
			if root then
				table.insert(found, { mob = standInOf(other), root = root })
			end
		end
	end
	return found
end

return Rivals
