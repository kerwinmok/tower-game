--[[
	What leaves the bow, by its kind:

		beam    there at once, straight through a line of enemies
		arrow   flies in a slight curve, and bursts if it has bursts
		shard   the same, for short heavy pieces

	Every kind takes a spec: reach, speed, drop, width, damage, knock, lift, wallDamage,
	splash, power, skill, how (see Loadout.pairs) and, for some, bursts, zone, pierces and
	walls.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Loadout = require(ReplicatedStorage.Shared.Loadout)
local Blast = require(script.Parent.Blast)
local BurnZones = require(script.Parent.BurnZones)
local Chain = require(script.Parent.Chain)
local Damage = require(script.Parent.Damage)
local Line = require(script.Parent.Line)
local Mobs = require(script.Parent.Mobs)
local Rivals = require(script.Parent.Rivals)
local Vitals = require(script.Parent.Vitals)

local FLAT = Vector3.new(1, 0, 1)
local INSTANT = 1e6
local HIT_ENERGY = 3 -- returned by a basic shot that lands
local TRACK = "Bow"

local Arrows = {}

local function hurt(use, mob, direction, spec, origin, strength)
	local amount, isCrit = Damage.toMob(use.player, "Bow", spec.damage * (spec.power or 1) * (strength or 1), spec.skill)
	local push = direction * FLAT
	push = (if push.Magnitude > 0.05 then push.Unit else Vector3.zero) * spec.knock + Vector3.yAxis * (spec.lift or 0)
	Mobs.hurt(mob, amount, push, use.player, Loadout.how(spec, { heavy = spec.isHeavy, crit = isCrit, track = TRACK, origin = origin, direction = direction }))
	if spec.isBasic and not spec.landed then
		spec.landed = true
		Chain.add(use.player)
		Vitals.gain(use.player, HIT_ENERGY)
	end
end

-- An arrow reached something: what a cast hit, or an enemy that is known already, or neither
-- for one that only came down on open ground.
function Arrows.land(use, position, direction, spec, hit, mob)
	mob = mob or (hit and Mobs.of(hit.Instance))
	if spec.bursts then
		Blast(use.player, position, spec.bursts, {
			damage = spec.damage * (spec.power or 1), falloff = 0.45, push = spec.knock, lift = (spec.lift or 0) + 8, weapon = "Bow", skill = spec.skill, track = TRACK, how = spec.how, isLight = not spec.isHeavy,
		})
	elseif mob then
		hurt(use, mob, direction, spec, position - direction * 4)
	end
	if hit and not mob then
		Line.strike(use.player, hit, direction, spec.wallDamage * (spec.power or 1), if spec.bursts then spec.bursts * 0.55 else spec.splash, "Bow", spec.skill)
	end
	if spec.zone then
		BurnZones.light(use.player, position, spec.zone, { weapon = "Bow", skill = spec.skill, track = TRACK, power = spec.power })
	end
end

local function beam(use, origin, direction, spec)
	Line.shoot(use, origin, direction, {
		reach = spec.reach, width = spec.width, speed = INSTANT, damage = spec.damage * (spec.power or 1), wallDamage = spec.wallDamage * (spec.power or 1),
		walls = spec.walls or 1, splash = spec.splash, weapon = "Bow", skill = spec.skill, most = spec.pierces, tires = 1,
	}, function(mob, strength)
		hurt(use, mob, direction, spec, origin, strength)
	end)
end

local function fly(use, origin, direction, spec)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { Workspace.Map, Workspace.Terrain, Workspace.Debris, Workspace.Mobs }
	local close = Mobs.near(origin + direction * 2, 1.5, use.player)[1]
	if close then -- a cast cannot see what it starts inside of
		Arrows.land(use, origin + direction * 2, direction, spec, nil, close.mob)
		return
	end
	local position, velocity, left = origin, direction * spec.speed, spec.reach
	while left > 0 do
		local dt = math.min(task.wait(), 1 / 15)
		velocity -= Vector3.yAxis * (spec.drop or 0) * dt
		local step = velocity * dt
		local hit = Workspace:Spherecast(position, math.min(spec.width, 2) * 0.5, step, params)
		local met, along = Rivals.onWay(use.player, position, if hit then step.Unit * hit.Distance else step, math.min(spec.width, 2) * 0.5)
		if met then
			Arrows.land(use, position + step.Unit * along, velocity.Unit, spec, nil, met)
			return
		end
		if hit then
			Arrows.land(use, position + step.Unit * hit.Distance, velocity.Unit, spec, hit)
			return
		end
		position += step
		left -= step.Magnitude
	end
end

local kinds = { beam = beam, arrow = fly, shard = fly }

function Arrows.shoot(use, origin, direction, spec)
	kinds[spec.kind or "arrow"](use, origin, direction, spec)
end

return Arrows
