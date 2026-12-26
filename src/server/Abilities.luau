--[[
	The one way a player uses anything. Their screen plays the move at once and
	asks here; the request is checked, paid for and carried out, or refused, in
	which case their screen takes it back.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Catalog = require(ReplicatedStorage.Shared.Catalog)
local Skills = require(ReplicatedStorage.Shared.Skills)
local Broadcast = require(script.Parent.Broadcast)
local Characters = require(script.Parent.Characters)
local Guard = require(script.Parent.Guard)
local Hits = require(script.Parent.Hits)
local Loadouts = require(script.Parent.Loadouts)
local Profile = require(script.Parent.Profile)
local Progression = require(script.Parent.Progression)
local Safe = require(script.Parent.Safe)
local Vitals = require(script.Parent.Vitals)

local GRACE = 0.15 -- network jitter allowed on cooldowns
local LONGEST_WAIT = 90 -- seconds, in case the clocks of two servers differ

local Abilities = {}

local handlers = {}
local records = {} -- [player] = { readyAt = { [name] = time }, busyUntil, ... }

function Abilities.recordOf(player)
	local record = records[player]
	if not record then
		record = { readyAt = {}, busyUntil = 0 }
		records[player] = record
	end
	return record
end

--[[
	handler.run(use) does the work, after everything below has passed.
	handler.prepare(use) may set use.cost, use.cooldown and use.rank, and returns a
	reason to refuse. handler.aims means the request starts with an origin and direction.

	use holds player, root, record, origin, direction and args.
]]
function Abilities.define(name, handler)
	handler.info = Skills[name]
	assert(handler.info, name)
	handlers[name] = handler
end

local function check(player, name, handler, args)
	local info = handler.info
	local root = Characters.rootOf(player)
	if not root then
		return "down"
	elseif info.unlock and not Progression.has(player, info.unlock) then
		return "locked"
	elseif info.weapon and Loadouts.weapon(player) ~= info.weapon and not info.draws then
		return "weapon"
	elseif info.form ~= nil and (Loadouts.form(player) or false) ~= info.form then
		return "form"
	end
	local record = Abilities.recordOf(player)
	local now = os.clock()
	if now < record.busyUntil - GRACE then
		return "busy"
	end

	local use = {
		player = player, root = root, record = record, args = args,
		cost = info.energy, cooldown = info.cooldown,
		rank = if info.ranked then Progression.rank(player, info.ranked) else 1,
	}
	if handler.aims then
		use.origin = table.remove(args, 1)
		use.direction = Hits.aim(player, root, use.origin, table.remove(args, 1))
		if not use.direction then
			return "aim"
		end
	end
	local problem = handler.prepare and handler.prepare(use)
	if problem then
		return problem
	end
	local key = use.cooldownKey or name
	if now < (record.readyAt[key] or 0) - GRACE then
		return "cooldown"
	elseif not Vitals.canSpend(player, use.cost) then
		return "energy"
	end

	-- Whatever it came early is added on, so a stream of them is never too fast.
	record.readyAt[key] = math.max(now, record.readyAt[key] or 0) + Catalog.cooldown(use.cooldown, use.rank, Progression.stats(player), info.isUltimate)
	Vitals.spend(player, use.cost)
	if info.draws then
		Loadouts.borrow(player, info.weapon, info.draws)
	end
	task.spawn(Safe.call, name, handler.run, use)
	return nil
end

local function onRequest(player, id, name, ...)
	local handler = handlers[name]
	if type(id) ~= "number" or not handler then
		return
	end
	if not Guard.allow(player, name, handler.info.perSecond, handler.info.burst) then
		return
	end
	local problem = check(player, name, handler, { ... })
	if problem then
		ReplicatedStorage.Remotes.Act:FireClient(player, id, problem)
	end
end

--[[
	Forgets every cooldown, here and on their screen: for a new life, and the testing keys.
	Ultimates can be left alone, so that giving up is no way to get one back sooner.
]]
function Abilities.refresh(player, keepsUltimates)
	local before = records[player]
	records[player] = nil
	if before and keepsUltimates then
		local readyAt = Abilities.recordOf(player).readyAt
		for name, at in before.readyAt do
			if Skills[name] and Skills[name].isUltimate then
				readyAt[name] = at
			end
		end
	end
	Broadcast.to(player, "refreshed", keepsUltimates == true)
end

-- Ultimates go on recharging while someone changes servers: this writes down when each is
-- ready, and the next server reads it.
function Abilities.keepWaits(player)
	local data, now = Profile.get(player), os.clock()
	if not data then
		return
	end
	data.waits = {}
	for name, at in Abilities.recordOf(player).readyAt do
		if at > now and Skills[name] and Skills[name].isUltimate then
			data.waits[name] = os.time() + math.ceil(at - now)
		end
	end
end

function Abilities.takeUpWaits(player)
	local data = Profile.get(player)
	for name, at in if data then data.waits else {} do
		local left = math.min(at - os.time(), LONGEST_WAIT)
		if left > 0 and Skills[name] then
			Abilities.recordOf(player).readyAt[name] = os.clock() + left
			Broadcast.to(player, "waiting", name, left)
		end
	end
	if data then
		data.waits = {}
	end
end

function Abilities.start()
	Characters.onStood = Abilities.refresh
	ReplicatedStorage.Remotes.Act.OnServerEvent:Connect(onRequest)
	Players.PlayerRemoving:Connect(function(player)
		records[player] = nil
	end)
end

return Abilities
