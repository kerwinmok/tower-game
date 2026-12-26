-- Hits every enemy around a point, harder the closer they are to it.

local Loadout = require(game:GetService("ReplicatedStorage").Shared.Loadout)
local Damage = require(script.Parent.Damage)
local Mobs = require(script.Parent.Mobs)

local FLAT = Vector3.new(1, 0, 1)

--[[
	hit: damage in plain punches, push and lift (speeds), and what Damage and Mobs
	need to know about it: weapon (Fists if left out), skill, track and how (what an
	element adds, see Loadout.pairs). isLight is for one that does not stagger for long.
	falloff is the share of the damage lost at the edge.
]]
return function(player, position, radius, hit)
	for _, near in Mobs.near(position, radius, player) do
		local away = (near.mob.root.Position - position) * FLAT
		away = if away.Magnitude > 0.5 then away.Unit else Vector3.xAxis
		local share = 1 - (hit.falloff or 0) * math.max(near.distance, 0) / radius
		local amount, isCrit = Damage.toMob(player, hit.weapon or "Fists", hit.damage * share, hit.skill)
		Mobs.hurt(near.mob, amount, away * hit.push + Vector3.yAxis * hit.lift, player, Loadout.how(hit, { heavy = not hit.isLight, crit = isCrit, track = hit.track }))
	end
end
