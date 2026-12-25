-- What the six rings do: their combo, the volley, the orbit and the kick in mid-air.
-- Their ultimate is with the others, in Ultimates.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Loadout = require(ReplicatedStorage.Shared.Loadout)
local RingPool = require(ReplicatedStorage.Shared.RingPool)
local Weapons = require(ReplicatedStorage.Shared.Weapons)
local Abilities = require(script.Parent.Abilities)
local Blast = require(script.Parent.Blast)
local Broadcast = require(script.Parent.Broadcast)
local Chain = require(script.Parent.Chain)
local Damage = require(script.Parent.Damage)
local Guard = require(script.Parent.Guard)
local Line = require(script.Parent.Line)
local Loadouts = require(script.Parent.Loadouts)
local Mobs = require(script.Parent.Mobs)
local Progression = require(script.Parent.Progression)
local Steps = require(script.Parent.Steps)
local Vitals = require(script.Parent.Vitals)

local HIT_ENERGY = 2 -- returned by each basic hit that lands
local LATE = 0.3 -- seconds a ring may still be on its way back, for network jitter
local BESIDE = 7 -- studs from their owner where a dragged enemy is let go
local FLAT = Vector3.new(1, 0, 1)

local moves = Weapons.Rings

-- The numbers of a move, for this player and their element.
local function shotOf(player, move, share)
	local isEvolved, pair = Progression.isEvolved(player, "Rings"), Loadouts.pair(player)
	return {
		reach = (move.reach or moves.range) * Progression.stats(player).reach, width = move.width, speed = moves.speed, damage = move.damage * share,
		walls = move.walls + (pair.walls or 0), tires = pair.tires, weapon = "Rings",
		splash = if isEvolved then move.evolvedSplash or move.splash else move.splash, topples = if isEvolved then move.evolvedTopples or move.topples else move.topples,
	}
end

-- Where everybody's rings are. A new body, or another weapon, starts with all six.
local pools = {}

local function poolOf(player)
	pools[player] = pools[player] or RingPool.new()
	return pools[player]
end

Loadouts.onChange(function(player)
	pools[player] = nil
end)
Players.PlayerRemoving:Connect(function(player)
	pools[player] = nil
end)

--[[
	Which rings a strike uses, or nil if they are not there. A shot sends the one that was
	asked for, if it is home. Anything else uses whatever is on the hands, and is weaker for
	every ring that is missing. share is what is left of it.
]]
local function gather(use, move)
	local pool, at = poolOf(use.player), os.clock() + LATE
	if move.path == "shot" then
		local ring = use.args[3]
		if type(ring) ~= "number" or ring % 1 ~= 0 or ring < 1 or ring > RingPool.COUNT or not pool:isHome(ring, at) then
			return nil
		end
		return { ring }, 1
	end
	local home = pool:home(at)
	if #home < (move.needs or 1) then
		return nil
	end
	return home, 0.4 + 0.6 * #home / RingPool.COUNT
end

-- 1 to 5 for the combo, 0 for all six rings from one arm.
Abilities.define("RingStrike", {
	aims = true,
	prepare = function(use)
		local problem = Steps.take(use, moves)
		if not problem then
			use.rings, use.share = gather(use, use.move)
			problem = if use.rings then nil else "rings"
		end
		return problem
	end,
	run = function(use)
		local player, move, direction = use.player, use.move, use.direction
		local stats, pair = Progression.stats(player), Loadouts.pair(player)
		local isHeavy = use.step == 0 or use.step == #moves.combo
		Broadcast.at(use.root.Position, "ringStrike", player, use.number, stats.pace, direction, use.rings)
		local hits = 0
		local function feel(mob, strength, way)
			local amount, isCrit = Damage.toMob(player, "Rings", move.damage * use.share * strength)
			Mobs.hurt(mob, amount, way * move.knock * (pair.knock or 1) + Vector3.yAxis * move.lift, player, Loadout.how(pair, {
				heavy = isHeavy, crit = isCrit, track = "Rings", burns = pair.burns, origin = use.origin, direction = direction,
			}))
			hits += 1
			if hits == 1 then
				Chain.add(player)
			end
			if hits <= 3 then
				Vitals.gain(player, HIT_ENERGY)
			end
		end
		if move.walls then
			local pool, home = poolOf(player), moves.home * (pair.recall or 1)
			for _, ring in use.rings do
				pool:send(ring, os.clock(), RingPool.LONGEST) -- at the very latest
			end
			local reached = Line.shoot(use, use.origin, direction, shotOf(player, move, use.share), function(mob, strength)
				feel(mob, strength, (direction * FLAT).Unit)
			end)
			for _, ring in use.rings do
				pool:send(ring, os.clock(), RingPool.HANG + reached / home)
			end
			return
		end

		local reach = move.reach * stats.reach + 1
		local targets = Mobs.inFront(use.origin, direction, reach, move.angle)
		for index = 1, math.min(#targets, move.most) do
			local way = (targets[index].root.Position - use.root.Position) * FLAT
			feel(targets[index], 1, if way.Magnitude > 0.5 then way.Unit else (direction * FLAT).Unit)
		end
		for _, angle in move.sweeps do
			local way = CFrame.fromAxisAngle(Vector3.yAxis, math.rad(angle)) * (if move.angle >= 180 then (direction * FLAT).Unit else direction)
			local hit = Line.castAtWalls(use.origin, way * reach)
			if hit then
				Line.strike(player, hit, way, move.damage * use.share, move.splash, "Rings")
			end
		end
	end,
})

-- Volley ------------------------------------------------------------------------------

-- Where each ring is headed: enemies ahead take turns, or else whatever is there.
local function goalsOf(use, tuning)
	local targets = Mobs.inFront(use.origin, use.direction, tuning.range, tuning.angle)
	local goals = {}
	for shot = 1, tuning.shots do
		if #targets > 0 then
			goals[shot] = { mob = targets[(shot - 1) % math.min(#targets, tuning.most) + 1] }
		else
			local turn = CFrame.fromAxisAngle(use.direction, shot * math.pi / 3) * CFrame.Angles(math.rad(3.5), 0, 0) * CFrame.fromAxisAngle(use.direction, -shot * math.pi / 3)
			local direction = turn * use.direction
			goals[shot] = { direction = direction, position = use.origin + direction * tuning.range }
		end
	end
	return goals
end

-- One ring, from the hand to whatever it was sent at. shaken counts how many have hit
-- each building.
local function throw(use, tuning, goal, shaken)
	if not Line.isUp(use) then
		return
	end
	local player, mob = use.player, goal.mob
	if not mob then
		local line = setmetatable({ reach = tuning.range, damage = tuning.damage * use.power, wallDamage = tuning.wallDamage * use.power, skill = "RingVolley", weapon = "Rings" }, { __index = tuning })
		Line.shoot(use, use.origin, goal.direction, line, function(met, strength)
			local amount, isCrit = Damage.toMob(player, "Rings", line.damage * strength, "RingVolley")
			Mobs.hurt(met, amount, (goal.direction * FLAT).Unit * 30 + Vector3.yAxis * 8, player, { crit = isCrit, track = "Rings" })
		end, function(building)
			shaken[building] = (shaken[building] or 0) + 1
			return shaken[building] == tuning.needs
		end)
		return
	end
	task.wait((mob.root.Position - use.root.Position).Magnitude / tuning.speed)
	if Line.isUp(use) and not mob.gone then
		local back = (use.root.Position - mob.root.Position) * FLAT
		local pull = math.clamp((back.Magnitude - BESIDE) * 3, 0, tuning.pull)
		local amount, isCrit = Damage.toMob(player, "Rings", tuning.damage * use.power, "RingVolley")
		Mobs.hurt(mob, amount, if pull > 0 then back.Unit * pull + Vector3.yAxis * 6 else Vector3.zero, player, { crit = isCrit, track = "Rings" })
	end
end

Abilities.define("RingVolley", {
	aims = true,
	run = function(use)
		local player = use.player
		local isEvolved = Progression.isEvolved(player, "RingVolley")
		local tuning = if isEvolved then moves.volley.evolved else moves.volley
		Chain.spend(use)
		Chain.flow(use, tuning.frees)
		poolOf(player):recall() -- every ring comes back for it
		local goals, shaken = goalsOf(use, tuning), {}
		local seen = {}
		for shot, goal in goals do
			seen[shot] = if goal.mob then goal.mob.model else goal.position
		end
		Broadcast.at(use.root.Position, "ringVolley", player, use.direction, seen, isEvolved)
		for shot, goal in goals do
			task.delay(tuning.firstAt + (shot - 1) * tuning.every, throw, use, tuning, goal, shaken)
		end
	end,
})

-- Orbit -------------------------------------------------------------------------------

Abilities.define("RingOrbit", {
	run = function(use)
		local player, root = use.player, use.root
		local tuning = if Progression.isEvolved(player, "RingOrbit") then moves.orbit.evolved else moves.orbit
		poolOf(player):recall()
		Chain.spend(use)
		Chain.flow(use, tuning.frees)
		local ward = Progression.ward(player, tuning.defense, tuning.lasts)
		Broadcast.at(root.Position, "ringOrbit", player)
		local function isGoing()
			return Line.isUp(use) and player.Character:GetAttribute("Weapon") == "Rings" and Progression.isWarded(player, ward)
		end
		local ends = os.clock() + tuning.lasts
		while os.clock() < ends - 0.05 do
			task.wait(tuning.every)
			if not isGoing() then
				break
			end
			for _, near in Mobs.near(root.Position, tuning.radius) do
				local away = (near.mob.root.Position - root.Position) * FLAT
				local amount, isCrit = Damage.toMob(player, "Rings", tuning.damage * use.power, "RingOrbit")
				Mobs.hurt(near.mob, amount, if away.Magnitude > 0.5 then away.Unit * tuning.push else Vector3.zero, player, { crit = isCrit, track = "Rings", noCharge = true })
			end
		end
		if tuning.burst and isGoing() then
			Broadcast.at(root.Position, "ringBurst", player, root.Position, tuning.burstRadius)
			Blast(player, root.Position, tuning.burstRadius, { damage = tuning.burst * use.power, falloff = 0.4, push = 50, lift = 24, weapon = "Rings", skill = "RingOrbit", track = "Rings" })
		end
		if Progression.isWarded(player, ward) then
			Progression.ward(player, 0, 0)
		end
	end,
})

-- The kick in mid-air. Their own screen moves them.
Abilities.define("RingStep", {
	run = function(use)
		local tuning = moves.step
		Guard.expect(use.player, tuning.up * 0.6)
		Broadcast.at(use.root.Position, "ringStep", use.player)
		Blast(use.player, use.root.Position - Vector3.yAxis * 4, tuning.radius, { damage = tuning.damage, falloff = 0.4, push = tuning.push, lift = tuning.lift, weapon = "Rings", track = "Rings" })
	end,
})

return nil
