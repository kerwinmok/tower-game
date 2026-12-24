-- How well a player is fighting: their combo, knock-outs without being hurt and
-- last-moment dodges. It adds a bonus to the Shards enemies give.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Economy = require(ReplicatedStorage.Shared.Economy)
local Safe = require(script.Parent.Safe)

local DODGE_TIME = 8

local Style = {}

local states = {} -- [player] = { combo, streak, hitAt, dodgedAt }

local function stateOf(player)
	local state = states[player]
	if not state then
		state = { combo = 0, streak = 0, hitAt = 0, dodgedAt = 0 }
		states[player] = state
	end
	return state
end

function Style.bonus(player)
	local state = states[player]
	if not state then
		return 0
	end
	return Economy.style(state.combo, state.streak, os.clock() - state.dodgedAt < DODGE_TIME)
end

local function publish(player, state)
	player:SetAttribute("Combo", state.combo)
	player:SetAttribute("Bonus", math.round(Style.bonus(player) * 100))
end

-- Each of these returns the new count.
function Style.hit(player)
	local state = stateOf(player)
	state.combo += 1
	state.hitAt = os.clock()
	publish(player, state)
	return state.combo
end

function Style.knockOut(player)
	local state = stateOf(player)
	state.streak += 1
	publish(player, state)
	return state.streak
end

function Style.dodge(player)
	local state = stateOf(player)
	state.dodgedAt = os.clock()
	publish(player, state)
end

function Style.hurt(player)
	local state = stateOf(player)
	state.combo, state.streak = 0, 0
	publish(player, state)
end

function Style.start()
	Players.PlayerRemoving:Connect(function(player)
		states[player] = nil
	end)
	Safe.loop("Style", 0.5, function()
		for player, state in states do
			if state.combo > 0 and os.clock() - state.hitAt > Economy.COMBO_TIME then
				state.combo = 0
				publish(player, state)
			end
		end
	end)
end

return Style
