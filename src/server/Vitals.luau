-- Energy and the Ultimate charge. Health lives on the body, in Characters.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Catalog = require(ReplicatedStorage.Shared.Catalog)
local Energy = require(ReplicatedStorage.Shared.Energy)
local Progression = require(script.Parent.Progression)
local Safe = require(script.Parent.Safe)

local GRACE = 2 -- energy a player may be short, since their screen runs a little ahead

local Vitals = {}

local states = {} -- [player] = { value, rate, from, running }

local function publish(player, state)
	player:SetAttribute("Energy", state.value)
	player:SetAttribute("EnergyRate", state.rate)
	player:SetAttribute("EnergyFrom", state.from)
end

local function settle(player, state, value, delay)
	local stats = Progression.stats(player)
	local now = Workspace:GetServerTimeNow()
	state.value = math.clamp(value, 0, stats.maxEnergy)
	state.rate = if state.running then -Energy.RUN_DRAIN * Catalog.blitzDrain(Progression.owned(player)) else stats.energyRate
	state.from = now + (if state.running then 0 else delay)
	publish(player, state)
end

function Vitals.energy(player)
	local state = states[player]
	if not state then
		return 0
	end
	return Energy.at(state.value, state.rate, state.from, Progression.stats(player).maxEnergy, Workspace:GetServerTimeNow())
end

function Vitals.canSpend(player, cost)
	return cost <= 0 or Vitals.energy(player) >= cost - GRACE
end

function Vitals.spend(player, cost)
	local state = states[player]
	if state and cost > 0 then
		settle(player, state, Vitals.energy(player) - cost, Energy.DELAY)
	end
end

function Vitals.gain(player, amount)
	local state = states[player]
	if state then
		local wait = math.max(state.from - Workspace:GetServerTimeNow(), 0)
		settle(player, state, Vitals.energy(player) + amount, wait)
	end
end

-- Blitz Run burns energy for as long as it lasts.
function Vitals.setRunning(player, isRunning)
	local state = states[player]
	if not state or state.running == isRunning then
		return
	end
	local value = Vitals.energy(player)
	if isRunning and value < Energy.RUN_START - GRACE then
		return
	end
	state.running = isRunning
	settle(player, state, value, Energy.DELAY)
	if player.Character then
		player.Character:SetAttribute("Running", isRunning)
	end
	if not isRunning then
		state.ranAt = os.clock()
	end
end

-- True while running, and shortly after, while the speed is still dropping.
function Vitals.isFast(player)
	local state = states[player]
	return state ~= nil and (state.running or os.clock() - (state.ranAt or 0) < 1)
end

function Vitals.charge(player)
	return player:GetAttribute("Charge") or 0
end

function Vitals.addCharge(player, amount)
	if states[player] then
		local gained = amount * Progression.stats(player).chargeRate
		player:SetAttribute("Charge", math.min(Vitals.charge(player) + gained, 100))
	end
end

function Vitals.useCharge(player, amount)
	player:SetAttribute("Charge", math.max(Vitals.charge(player) - amount, 0))
end

-- Fills the bar, for a fresh start after a knock-out or a level up.
function Vitals.fill(player)
	local state = states[player]
	if state then
		state.running = false
		player:SetAttribute("MaxEnergy", Progression.stats(player).maxEnergy)
		settle(player, state, math.huge, 0)
	end
end

-- After a stat change: the bar may be longer, but it is not refilled.
function Vitals.refresh(player)
	local state = states[player]
	if state then
		local value = Vitals.energy(player)
		player:SetAttribute("MaxEnergy", Progression.stats(player).maxEnergy)
		settle(player, state, value, 0)
	end
end

function Vitals.setUp(player)
	states[player] = { value = 100, rate = 0, from = 0, running = false }
	player:SetAttribute("Charge", 0)
	Vitals.fill(player)
end

function Vitals.start()
	Players.PlayerRemoving:Connect(function(player)
		states[player] = nil
	end)
	Safe.loop("Vitals", 0.25, function()
		for player, state in table.clone(states) do
			if state.running and Vitals.energy(player) <= 0 then
				Vitals.setRunning(player, false)
			end
		end
	end)
end

return Vitals
