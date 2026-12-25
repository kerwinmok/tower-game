-- The bow: the drawn shot, the volley, the rain and its ultimate. What the arrows do is
-- in Arrows, and their numbers in Quiver.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Loadout = require(ReplicatedStorage.Shared.Loadout)
local Quiver = require(ReplicatedStorage.Shared.Quiver)
local Rain = require(ReplicatedStorage.Shared.Rain)
local Weapons = require(ReplicatedStorage.Shared.Weapons)
local Abilities = require(script.Parent.Abilities)
local Arrows = require(script.Parent.Arrows)
local Blast = require(script.Parent.Blast)
local Broadcast = require(script.Parent.Broadcast)
local BurnZones = require(script.Parent.BurnZones)
local Chain = require(script.Parent.Chain)
local Characters = require(script.Parent.Characters)
local Damage = require(script.Parent.Damage)
local Line = require(script.Parent.Line)
local Mobs = require(script.Parent.Mobs)
local Progression = require(script.Parent.Progression)

local GRACE = 0.25 -- seconds of draw that the network may have hidden
local FLAT = Vector3.new(1, 0, 1)
local HIGHEST = 34 -- studs above a hit that a building's roof may be

local moves = Weapons.Bow

local Bow = {}

local function drawTime(player)
	return moves.drawTime * (if Progression.isEvolved(player, "Bow") then 0.75 else 1) / Progression.stats(player).pace
end

-- Their screen says when the string is pulled and let go, for others to see.
function Bow.draw(player, isDrawing)
	local body = player.Character
	if body and body:GetAttribute("Weapon") == "Bow" then
		Abilities.recordOf(player).drawnAt = if isDrawing == true then os.clock() else nil
		body:SetAttribute("Drawing", if isDrawing == true then Workspace:GetServerTimeNow() else nil)
	end
end

Abilities.define("BowShot", {
	aims = true,
	prepare = function(use)
		local record, asked, now = use.record, use.args[1], os.clock()
		if type(asked) ~= "number" or asked ~= asked then
			return "bad"
		elseif now < (record.nextPunch or 0) - GRACE then
			return "cooldown"
		end
		local since = math.max(record.drawnAt or 0, (record.nextPunch or 0) - GRACE)
		local most = (now - since + GRACE) / drawTime(use.player)
		use.charge = math.clamp(math.min(asked, most), moves.least, 1)
		record.nextPunch = now + moves.rest / Progression.stats(use.player).pace
		return nil
	end,
	run = function(use)
		local player, charge = use.player, use.charge
		Bow.draw(player, false)
		local spec = Quiver.shot(Progression.element(player), charge, Progression.stats(player).reach)
		spec.isBasic = true
		Broadcast.at(use.root.Position, "arrow", player, use.origin, use.direction, charge)
		Arrows.shoot(use, use.origin, use.direction, spec)
	end,
})

Abilities.define("BowVolley", {
	aims = true,
	run = function(use)
		local player, tuning = use.player, moves.volley
		local isEvolved = Progression.isEvolved(player, "BowVolley")
		Chain.spend(use)
		Chain.flow(use, tuning.frees)
		Bow.draw(player, false)
		Broadcast.at(use.root.Position, "bowVolley", player, use.origin, use.direction, isEvolved)
		local offset = use.origin - use.root.Position
		for fan = 1, if isEvolved then 2 else 1 do
			task.wait(if fan == 1 then tuning.drawFor else 0.24)
			if not Line.isUp(use) then
				return
			end
			for _, arrow in Quiver.volley(Progression.element(player), use.direction, use.power * (if fan == 2 then 0.6 else 1)) do
				task.spawn(Arrows.shoot, use, use.root.Position + offset, arrow.direction, arrow.spec)
			end
		end
	end,
})

-- Where the middle of the rain is: whatever is aimed at, and the ground under it.
local function aimedAt(use, reach)
	local hit = Line.castAtWalls(use.origin, use.direction * reach)
	local point = if hit then hit.Position else use.origin + use.direction * reach
	local ground = Line.castAtWalls(point - use.direction * 1.5 + Vector3.yAxis, -Vector3.yAxis * 200)
	return if ground then ground.Position else nil
end

Abilities.define("BowRain", {
	aims = true,
	run = function(use)
		local player, tuning = use.player, moves.rain
		local element = Progression.element(player)
		local change, how = Quiver.rain(element), Quiver.how(element)
		Chain.spend(use)
		Chain.flow(use, tuning.frees)
		Bow.draw(player, false)
		local centre = aimedAt(use, tuning.reach)
		if not centre then
			return
		end
		local seed, more = math.random(1, 1e6), if Progression.isEvolved(player, "BowRain") then 1.5 else 1
		Broadcast.at(use.root.Position, "bowRain", player, element, centre, seed, more)
		task.wait(tuning.startsAt)
		local began = os.clock()
		for _, drop in Rain.drops(seed, change, tuning.across, more) do
			task.wait(math.max(drop.at - (os.clock() - began), 0))
			if not player.Parent then
				return
			end
			local top = centre + drop.offset + Vector3.yAxis * HIGHEST
			local hit = Line.castAtWalls(top, -Vector3.yAxis * (HIGHEST + 20))
			local at = if hit then hit.Position else centre + drop.offset
			Blast(player, at, change.radius, {
				damage = change.damage * use.power, falloff = 0.3, push = change.knock or 6, lift = if change.knock then 14 else 0, weapon = "Bow", skill = "BowRain", track = "Bow", how = how, isLight = change.knock == nil,
			})
			if hit and hit.Instance:FindFirstAncestorOfClass("Model") then
				Line.strike(player, hit, -Vector3.yAxis, tuning.wallDamage * use.power, tuning.splash, "Bow", "BowRain")
			end
			if change.zone and drop.index % change.zoneEvery == 1 then
				BurnZones.light(player, at, change.zone, { weapon = "Bow", skill = "BowRain", track = "Bow", power = use.power })
			end
		end
	end,
})

Abilities.define("BowHorizon", {
	aims = true,
	run = function(use)
		local player = use.player
		local timing = moves.horizonTiming
		local tuning = if Progression.isEvolved(player, "BowHorizon") then moves.horizon.evolved else moves.horizon
		local how = Quiver.how(Progression.element(player))
		use.record.busyUntil = os.clock() + timing.duration
		Characters.makeImmune(player, timing.duration)
		Broadcast.at(use.root.Position, "bowHorizon", player, use.origin, use.direction, tuning.width)
		task.wait(timing.releaseAt)
		if not Line.isUp(use) then
			return
		end
		local ahead = (use.direction * FLAT)
		ahead = if ahead.Magnitude > 0.05 then ahead.Unit else use.root.CFrame.LookVector
		Line.shoot(use, use.origin, use.direction, {
			reach = tuning.reach, width = tuning.width, speed = tuning.speed, damage = tuning.damage, wallDamage = tuning.wallDamage, walls = tuning.walls,
			splash = tuning.splash, topples = tuning.topples, weapon = "Bow", skill = "BowHorizon",
		}, function(mob, strength)
			local amount, isCrit = Damage.toMob(player, "Bow", tuning.damage * strength, "BowHorizon")
			Mobs.hurt(mob, amount, ahead * tuning.knock + Vector3.yAxis * tuning.lift, player, Loadout.how({ how = how }, { heavy = true, crit = isCrit, noCharge = true, track = "Bow" }))
		end)
	end,
})

return Bow
