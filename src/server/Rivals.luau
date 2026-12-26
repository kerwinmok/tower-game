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

-- Adds the ones within reach to what Mobs.near found.
function Rivals.near(position, reach, player, found)
	for _, rival in each(player) do
		local distance = (rival.root.Position - position).Magnitude - 1.2
		if distance <= reach then
			table.insert(found, { mob = rival.mob, distance = distance })
		end
	end
end

-- The first one that something flying this step runs into, and how far along it.
function Rivals.onWay(player, from, step, width)
	local best, bestAlong
	local long = step.Magnitude
	local direction = if long > 0 then step / long else Vector3.zAxis
	for _, rival in each(player) do
		local offset = rival.root.Position - from
		local along = math.clamp(offset:Dot(direction), 0, long)
		if (offset - direction * along).Magnitude < width + BODY and (not best or along < bestAlong) then
			best, bestAlong = rival.mob, along
		end
	end
	return best, bestAlong
end

--[[
	damage is counted the way it is against enemies, so it is turned into a share of what a
	player of that level can take. Against someone much weaker, one hit can be all of it.
]]
function Rivals.hurt(standIn, damage, knock, player, how)
	local rival = standIn.rival
	if not player or not Rivals.canFight(player, rival) then
		return
	end
	how = how or {}
	if how.isBurn then
		knock = nil
	else
		damage *= 1 + Progression.stats(player).burn * BURNS
		knock = (knock or Vector3.zero) * Progression.stats(player).knock * PUSH
		knock = if knock.Magnitude > MOST_PUSH then knock.Unit * MOST_PUSH else knock
	end
	local level = Progression.level(rival)
	local share = damage / (TOUGH * Levels.power(level))
	foughtAt[player], foughtAt[rival] = os.clock(), os.clock()
	if not Characters.hurt(rival, share * Levels.health(level), knock or Vector3.zero, player, how.crit) then
		return
	end
	if not how.isBurn then
		Goals.reach(player, "combo", Style.hit(player))
	end
	if not Characters.rootOf(rival) then
		Style.knockOut(player)
		Characters.heal(player, Progression.stats(player).leech)
		Broadcast.to(player, "duel", rival.DisplayName, true)
		Broadcast.to(rival, "duel", player.DisplayName, false)
	end
end

-- Seconds since someone last fought another player.
function Rivals.sinceFight(player)
	return os.clock() - (foughtAt[player] or -math.huge)
end

function Rivals.set(player, isOn)
	if isOn == (player:GetAttribute("PvP") == true) then
		return
	elseif not isOn and Rivals.sinceFight(player) < STAYS_ON then
		Broadcast.to(player, "notice", string.format("You are in a fight. Try again in %d s", math.ceil(STAYS_ON - Rivals.sinceFight(player))))
		return
	end
	player:SetAttribute("PvP", isOn == true)
end

Players.PlayerRemoving:Connect(function(player)
	standIns[player], foughtAt[player] = nil, nil
end)

return Rivals
