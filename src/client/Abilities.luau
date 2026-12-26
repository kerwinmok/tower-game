--[[
	The client half of the one path every ability takes. A move that looks allowed
	plays at once; if the server refuses it, whatever it cost is given back and
	its undo runs.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Catalog = require(ReplicatedStorage.Shared.Catalog)
local Energy = require(ReplicatedStorage.Shared.Energy)
local Skills = require(ReplicatedStorage.Shared.Skills)
local Data = require(script.Parent.Data)

local FORGET_AFTER = 10

local player = Players.LocalPlayer

local Abilities = {
	-- Set by the HUD: told why something could not be used.
	onBlocked = function(_reason, _name) end,
}

local readyAt, lengthOf = {}, {}
local pending = {}
local nextId = 0
local guess, guessUntil = 0, 0 -- energy after our own spending, until the server confirms it

function Abilities.maxEnergy()
	return player:GetAttribute("MaxEnergy") or 100
end

function Abilities.energy()
	local value = Energy.at(
		player:GetAttribute("Energy") or 0,
		player:GetAttribute("EnergyRate") or 0,
		player:GetAttribute("EnergyFrom") or 0,
		Abilities.maxEnergy(),
		Workspace:GetServerTimeNow()
	)
	return if os.clock() < guessUntil then math.min(value, guess) else value
end

function Abilities.has(name)
	local info = Skills[name]
	return not info.unlock or Data.has(info.unlock)
end

-- 0 when just used, 1 when ready, and the seconds left.
function Abilities.readiness(key)
	local left = (readyAt[key] or 0) - os.clock()
	if left <= 0 then
		return 1, 0
	end
	return 1 - left / lengthOf[key], left
end

local function settle(id)
	local request = pending[id]
	pending[id] = nil
	return request
end

-- Sends a request with no checks of its own. undo(reason) runs if it is refused.
function Abilities.send(name, undo, ...)
	nextId += 1
	local id = nextId
	pending[id] = { undo = undo }
	task.delay(FORGET_AFTER, settle, id)
	ReplicatedStorage.Remotes.Act:FireServer(id, name, ...)
	return pending[id]
end

--[[
	Uses an ability. Returns false, and says why on screen, if it can't be used.
	options may replace cost, cooldown, rank and key (what shares the cooldown).
]]
function Abilities.use(name, options, ...)
	local info = Skills[name]
	options = options or {}
	local cost = options.cost or info.energy
	local rank = options.rank or (if info.ranked then Data.rank(info.ranked) else 1)
	local cooldown = Catalog.cooldown(options.cooldown or info.cooldown, rank, Data.stats(), info.isUltimate)
	local key = options.key or name
	local problem
	if not Abilities.has(name) then
		problem = "locked"
	elseif os.clock() < (readyAt[key] or 0) then
		problem = "cooldown"
	elseif Abilities.energy() < cost then
		problem = "energy"
	end
	if problem then
		Abilities.onBlocked(problem, name)
		return false
	end

	readyAt[key], lengthOf[key] = os.clock() + cooldown, math.max(cooldown, 0.01)
	if cost > 0 then
		guess = Abilities.energy() - cost
		guessUntil = os.clock() + 0.25 + player:GetNetworkPing() * 2
	end
	Abilities.send(name, function(reason)
		readyAt[key] = 0
		guessUntil = 0
		if options.undo then
			options.undo(reason)
		end
	end, ...)
	return true
end

-- Makes something ready this soon, if it would have taken longer.
function Abilities.hasten(key, seconds)
	if readyAt[key] then
		readyAt[key] = math.min(readyAt[key], os.clock() + seconds)
	end
end

-- Something that was used before coming here still has this long to go.
function Abilities.waitFor(key, seconds)
	readyAt[key], lengthOf[key] = os.clock() + seconds, seconds
end

-- For a new life, or the testing keys. Ultimates may have to go on waiting.
function Abilities.clearCooldowns(keepsUltimates)
	for key in table.clone(readyAt) do
		if not (keepsUltimates and Skills[key] and Skills[key].isUltimate) then
			readyAt[key] = nil
		end
	end
end

function Abilities.start()
	ReplicatedStorage.Remotes.Act.OnClientEvent:Connect(function(id, reason)
		local request = settle(id)
		if request and request.undo then
			request.undo(reason)
		end
	end)
end

return Abilities
