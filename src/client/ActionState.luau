--[[
	What the player's body is busy with. Only one action runs at a time, and a
	stronger one interrupts a weaker one: attack < weave < dash < skill < ultimate.
	Once an action has done its work (see frees), anything can take over from it.

	Everything stops when they are knocked out, get a new body or leave, so no
	charge, freeze or camera can be left over for the next life.
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local RANKS = { attack = 1, weave = 2, dash = 3, skill = 4, ultimate = 5 }

local player = Players.LocalPlayer

local ActionState = {}

local current
local listeners = {}

local function finish(action)
	if not action.alive then
		return
	end
	action.alive = false
	if current == action then
		current = nil
	end
	if action.onStop then
		task.spawn(action.onStop)
	end
end

--[[
	Starts an action, or returns nil if something as strong is still going on.
	options: duration (leave out to end it yourself), frees (seconds until its work
	is done), strikes (an attack that has yet to land), holds (cannot walk), onStop (always runs once, however it ends).
	Check action.alive after every wait.
]]
function ActionState.begin(rank, options)
	if not ActionState.canBegin(rank) then
		return nil
	end
	if current then
		finish(current)
	end
	local action = {
		rank = RANKS[rank],
		alive = true,
		ends = options.duration and os.clock() + options.duration,
		frees = options.frees and os.clock() + options.frees,
		strikes = options.strikes,
		holds = options.holds,
		onStop = options.onStop,
	}
	current = action
	return action
end

function ActionState.canBegin(rank)
	return not ActionState.isDown() and (not current or RANKS[rank] > current.rank or (current.frees ~= nil and os.clock() >= current.frees))
end

-- Like canBegin, but lets an attack land first. Only a dash calls that off.
function ActionState.isFree(rank)
	return ActionState.canBegin(rank) and not (current and current.strikes and RANKS[rank] < RANKS.ultimate and rank ~= "dash")
end

function ActionState.finish(action)
	if action then
		finish(action)
	end
end

function ActionState.isDown()
	local character = player.Character
	return character == nil or character:GetAttribute("Down") == true
end

function ActionState.isHeld()
	return current ~= nil and current.holds == true
end

-- Calls fn whenever everything is wiped: a knock-out or a new body.
function ActionState.onReset(fn)
	table.insert(listeners, fn)
end

function ActionState.reset()
	if current then
		finish(current)
	end
	for _, fn in listeners do
		task.spawn(fn)
	end
end

local function watch(character)
	ActionState.reset()
	character:GetAttributeChangedSignal("Down"):Connect(ActionState.reset)
end

function ActionState.start()
	player.CharacterAdded:Connect(watch)
	player.CharacterRemoving:Connect(ActionState.reset)
	if player.Character then
		watch(player.Character)
	end
	RunService.PreSimulation:Connect(function()
		if current and current.ends and os.clock() >= current.ends then
			finish(current)
		end
	end)
end

return ActionState
