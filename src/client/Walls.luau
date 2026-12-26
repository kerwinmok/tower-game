--[[
	Guesses which walls something will go through, by the rules of the server, so that
	it can be shown at once. The server still decides what really breaks.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Toughness = require(ReplicatedStorage.Shared.Toughness)
local through = require(ReplicatedStorage.Shared.Weapons).Through

local BODY = Vector3.new(3.4, 4.4, 0)

local Walls = {}

local function folders()
	return { Workspace.Map, Workspace.Terrain, Workspace.Debris }
end

local function breaks(part, damage)
	local model = part:FindFirstAncestorOfClass("Model")
	local scale = model and model:GetAttribute("Toughness")
	if not scale and not part:GetAttribute("HitPoints") then
		return false -- the ground, or the edge of the world
	end
	local hp, armor = Toughness.of(part, scale or 1)
	return damage > armor and damage >= hp
end

--[[
	What is on a straight line: { position, distance, breaks } for each wall, nearest
	first, and how far something gets that has this much damage and can go through this
	many of them.
]]
function Walls.through(origin, direction, reach, damage, most)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = folders()
	local found, at = {}, 0
	while at < reach do
		local hit = Workspace:Raycast(origin + direction * at, direction * (reach - at), params)
		if not hit then
			return found, reach
		end
		at += hit.Distance
		local isGlass, isBroken = hit.Instance.Material == Enum.Material.Glass, breaks(hit.Instance, damage)
		table.insert(found, { position = hit.Position, distance = at, breaks = isBroken, isGlass = isGlass })
		most -= if isGlass then through.glass else 1
		if not isBroken or most <= 0 then
			return found, at
		end
		damage *= if isGlass then 1 else through.tires
		at += through.gap
	end
	return found, reach
end

-- Lets our own body pass through whatever a dash is about to break, since the hole itself
-- only comes once the server has heard of it. Anything still standing closes again.
function Walls.open(position, direction, reach, damage, seconds)
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = folders()
	params.RespectCanCollide = true
	local opened = {}
	for _, part in Workspace:GetPartBoundsInBox(CFrame.lookAlong(position + direction * reach / 2, direction), BODY + Vector3.zAxis * reach, params) do
		if breaks(part, damage) then
			part.CanCollide = false
			table.insert(opened, part)
		end
	end
	task.delay(seconds, function()
		for _, part in opened do
			part.CanCollide = true
		end
	end)
end

return Walls
