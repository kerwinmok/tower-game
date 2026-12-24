-- One small extra goal on every floor, different each time it is built.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Floors = require(ReplicatedStorage.Shared.Floors)
local Broadcast = require(script.Parent.Broadcast)
local Wallet = require(script.Parent.Wallet)

local SHARE = 0.15 -- of the floor's first-clear Shards

local LIST = {
	{ id = "walls", needed = 20, text = "Break 20 wall blocks" },
	{ id = "heavy", needed = 5, text = "Finish 5 enemies with heavy hits" },
	{ id = "dodge", needed = 4, text = "Dodge 4 attacks" },
	{ id = "combo", needed = 25, text = "Reach a 25-hit combo" },
	{ id = "streak", needed = 6, text = "Knock out 6 in a row without being hurt" },
}

local Goals = {}

local current = {} -- [floor number] = goal
local random = Random.new()

function Goals.choose(number, folder)
	local goal = LIST[random:NextInteger(1, #LIST)]
	current[number] = goal
	folder:SetAttribute("Goal", goal.text)
	folder:SetAttribute("GoalNeeded", goal.needed)
end

-- Starts a player off fresh, whenever they arrive somewhere.
function Goals.reset(player)
	player:SetAttribute("Goal", 0)
end

local function set(player, goal, number, value)
	local before = player:GetAttribute("Goal") or 0
	value = math.min(value, goal.needed)
	if before >= goal.needed or value <= before then
		return
	end
	player:SetAttribute("Goal", value)
	if value == goal.needed then
		local paid = Wallet.earn(player, Floors.list[number].shards * SHARE)
		Broadcast.to(player, "goal", goal.text, paid)
	end
end

local function goalOf(player, id)
	local number = player:GetAttribute("Area") or 0
	local goal = current[number]
	return if player.Parent == Players and number > 0 and goal and goal.id == id then goal else nil, number
end

function Goals.add(player, id, amount)
	local goal, number = goalOf(player, id)
	if goal then
		set(player, goal, number, (player:GetAttribute("Goal") or 0) + amount)
	end
end

-- For goals about reaching a number rather than adding up to it.
function Goals.reach(player, id, value)
	local goal, number = goalOf(player, id)
	if goal then
		set(player, goal, number, value)
	end
end

return Goals
