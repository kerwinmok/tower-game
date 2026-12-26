--[[
	Ground that burns for a while. One loop looks after all of it. Each player can only
	have a few at once, and an enemy standing in several is only hurt by two of them.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Zones = require(ReplicatedStorage.Shared.Weapons).Zones
local Broadcast = require(script.Parent.Broadcast)
local Damage = require(script.Parent.Damage)
local Mobs = require(script.Parent.Mobs)
local Safe = require(script.Parent.Safe)

local FLAT = Vector3.new(1, 0, 1)
local FALLS = 16 -- studs below a burst that the ground can still catch fire
local TALL = 7

local BurnZones = {}

local zones = {} -- oldest first
local nextId = 0

local function groundBelow(position)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { Workspace.Map, Workspace.Terrain }
	params.RespectCanCollide = true
	local hit = Workspace:Raycast(position + Vector3.yAxis * 2, -Vector3.yAxis * FALLS, params)
	return if hit and hit.Normal.Y > 0.6 then hit.Position else nil
end

local function putOut(index)
	local zone = table.remove(zones, index)
	Broadcast.at(zone.position, "zoneOut", zone.id)
end

--[[
	Sets the ground under a point on fire. zone has a radius, lasts and damage (each time
	it hurts). hit says whose damage it is: weapon, skill, track and power.
]]
function BurnZones.light(player, position, zone, hit)
	local ground = groundBelow(position)
	if not ground then
		return
	end
	local mine, oldest = 0, nil
	for index, other in zones do
		if other.player == player then
			mine += 1
			oldest = oldest or index
		end
	end
	if mine >= Zones.perPlayer then
		putOut(oldest)
	end
	nextId += 1
	table.insert(zones, { id = nextId, player = player, position = ground, radius = zone.radius, damage = zone.damage * (hit.power or 1), hit = hit, ends = os.clock() + zone.lasts })
	Broadcast.at(ground, "zone", nextId, ground, zone.radius, zone.lasts)
end

function BurnZones.start()
	Safe.loop("Burning ground", Zones.every, function()
		local now, times = os.clock(), {}
		for index = #zones, 1, -1 do
			local zone = zones[index]
			if now > zone.ends or not zone.player.Parent then
				table.remove(zones, index)
				continue
			end
			for _, near in Mobs.near(zone.position, zone.radius + 2, zone.player) do
				local offset = near.mob.root.Position - zone.position
				local isInside = (offset * FLAT).Magnitude < zone.radius + near.mob.scale and math.abs(offset.Y) < TALL * near.mob.scale
				if isInside and (times[near.mob] or 0) < Zones.overlaps then
					times[near.mob] = (times[near.mob] or 0) + 1
					local amount = Damage.toMob(zone.player, zone.hit.weapon, zone.damage, zone.hit.skill)
					Mobs.hurt(near.mob, amount, nil, zone.player, { isBurn = true, track = zone.hit.track })
				end
			end
		end
	end)
end

return BurnZones
