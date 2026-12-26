-- What the six rings do: throws, the longsword they turn into, the orbit and the kick in
-- mid-air.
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
local Grove = require(script.Parent.Grove)

local HIT_ENERGY = 2 -- returned by each basic hit that lands
local LATE = 0.3 -- seconds a ring may still be on its way back, for network jitter
local FLAT = Vector3.new(1, 0, 1)
local TIMBER = 1.6 -- times the damage of the longsword to trees

local moves, blade = Weapons.Rings, Weapons.RingBlade

-- The numbers of a move, for this player and their element.
local function shotOf(player, move, share, isFull)
	local isEvolved, pair = Progression.isEvolved(player, "Rings"), Loadouts.pair(player)
	return {
		reach = (move.reach or moves.range) * Progression.stats(player).reach, width = move.width, speed = moves.speed, damage = move.damage * share,
		walls = move.walls + (pair.walls or 0), tires = pair.tires, weapon = "Rings",
		splash = if isEvolved then move.evolvedSplash or move.splash else move.splash,
		topples = if not isFull then nil elseif isEvolved then move.evolvedTopples else move.topples,
	}
end

-- Where everybody's rings are. A new life, another weapon or another form starts with all
-- six at home, and whatever was still on its way is over.
local pools = {}

local function poolOf(player)
	pools[player] = pools[player] or RingPool.new()
	return pools[player]
end

local function forget(player)
	pools[player] = nil
end

Loadouts.onChange(forget)
Players.PlayerRemoving:Connect(forget)

--[[
	Which rings a strike uses, or nil if they are not there. A click sends the one that was
	asked for, if it is home. All six at once are weaker for every one that is missing: the
	second result is what is left of it.
]]
local function gather(use, move)
	local pool, at = poolOf(use.player), os.clock() + LATE
	if use.step > 0 then
		local ring = use.args[3]
		if type(ring) ~= "number" or ring % 1 ~= 0 or ring < 1 or ring > RingPool.COUNT or not pool:isHome(ring, at) then
			return nil
		end
		return { ring }, 1
	end
	local home = pool:home(at)
	if #home < move.needs then
		return nil
	end
	return home, (0.4 + 0.6 * #home / RingPool.COUNT) * Weapons.charged(move, use.charge)
end

-- 1 and 2 for a ring from either hand, 0 for all six from one arm.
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
		local pool, home = poolOf(player), moves.home * (pair.recall or 1)
		Broadcast.at(use.root.Position, "ringStrike", player, use.step, stats.pace, direction, use.rings, use.charge)
		for _, ring in use.rings do
			pool:send(ring, os.clock(), RingPool.LONGEST) -- at the very latest
		end
		local shot, hits = shotOf(player, move, use.share, use.step == 0 and use.charge > 0.9), 0
		function shot.isGoing()
			return pools[player] == pool -- not called home
		end
		local reached = Line.shoot(use, use.origin, direction, shot, function(mob, strength)
			local amount, isCrit = Damage.toMob(player, "Rings", move.damage * use.share * strength)
			Mobs.hurt(mob, amount, (direction * FLAT).Unit * move.knock * (pair.knock or 1) + Vector3.yAxis * move.lift, player, Loadout.how(pair, {
				heavy = use.step == 0, crit = isCrit, track = "Rings", burns = pair.burns, origin = use.origin, direction = direction,
			}))
			hits += 1
			if hits == 1 then
				Chain.add(player)
			end
			if hits <= 3 then
				Vitals.gain(player, HIT_ENERGY)
			end
		end)
		for _, ring in use.rings do
			pool:send(ring, os.clock(), RingPool.HANG + reached / home)
		end
	end,
})

-- The longsword ------------------------------------------------------------------------

-- 1 to 4 for the combo, 0 for the lunge.
Abilities.define("BladeStrike", {
	aims = true,
	prepare = function(use)
		return Steps.take(use, blade)
	end,
	run = function(use)
		local player, move, origin, direction = use.player, use.move, use.origin, use.direction
		local stats, pair = Progression.stats(player), Loadouts.pair(player)
		local isHeavy = move.isLast == true
		local share = if use.step == 0 then (Weapons.charged(move, use.charge)) else 1
		local longer = if move.evolvedReach and Progression.isEvolved(player, "RingBlade") then move.evolvedReach else 1
		local reach = move.reach * longer * stats.reach + 1
		if use.step == 0 then
			Guard.expect(player, move.lunge * 0.3)
		end
		Broadcast.at(use.root.Position, "bladeStrike", player, use.step, stats.pace, direction, reach)
		local targets = Mobs.inFront(origin, direction, reach, move.angle, player)
		for index = 1, math.min(#targets, move.most) do
			local way = (targets[index].root.Position - use.root.Position) * FLAT
			way = if way.Magnitude > 0.5 then way.Unit else (direction * FLAT).Unit
			local amount, isCrit = Damage.toMob(player, "Rings", move.damage * share, "RingBlade")
			Mobs.hurt(targets[index], amount, way * move.knock * (pair.knock or 1) + Vector3.yAxis * move.lift, player, Loadout.how(pair, {
				heavy = isHeavy, crit = isCrit, track = "Rings", burns = pair.burns, origin = origin, direction = direction,
			}))
			if index <= 3 then
				Vitals.gain(player, HIT_ENERGY)
			end
		end
		if #targets > 0 then
			Chain.add(player)
		end
		Grove.cut(player, origin, direction, reach, move.angle, Damage.toBuilding(player, "Rings", move.damage * share, "RingBlade") * TIMBER, if isHeavy then 6 else 3)
		for _, angle in move.sweeps do
			local way = CFrame.fromAxisAngle(Vector3.yAxis, math.rad(angle)) * direction
			local hit = Line.castAtWalls(origin, way * reach)
			if hit then
				Line.strike(player, hit, way, move.damage * share, move.splash, "Rings", "RingBlade")
			end
		end
	end,
})

-- Orbit -------------------------------------------------------------------------------

Abilities.define("RingOrbit", {
	run = function(use)
		local player, root = use.player, use.root
		local tuning = if Progression.isEvolved(player, "RingOrbit") then moves.orbit.evolved else moves.orbit
		forget(player) -- every ring comes back for it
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
			for _, near in Mobs.near(root.Position, tuning.radius, player) do
				local away = (near.mob.root.Position - root.Position) * FLAT
				local amount, isCrit = Damage.toMob(player, "Rings", tuning.damage * use.power, "RingOrbit")
				Mobs.hurt(near.mob, amount, if away.Magnitude > 0.5 then away.Unit * tuning.push else Vector3.zero, player, { crit = isCrit, track = "Rings" })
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
