-- Shared checks for anything that tries to hit something.

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local EYE_REACH = 7 -- how far from the body an attack may start
local MOST_REACH = 26

local Hits = {}

local walls

local function wallParams()
	if not walls then
		walls = RaycastParams.new()
		walls.FilterType = Enum.RaycastFilterType.Include
		walls.FilterDescendantsInstances = { Workspace.Map, Workspace.Terrain }
		walls.RespectCanCollide = true
	end
	return walls
end

-- True when no standing wall is in the way.
function Hits.clear(from, to)
	return Workspace:Raycast(from, to - from, wallParams()) == nil
end

-- Can an attack from here touch this body? Chest or head is enough.
function Hits.reaches(from, root, scale)
	return Hits.clear(from, root.Position) or Hits.clear(from, root.Position + Vector3.yAxis * 1.5 * (scale or 1))
end

function Hits.isVector(value)
	return typeof(value) == "Vector3" and value == value and value.Magnitude < 1e5 -- NaN is never equal to itself
end

--[[
	Checks where a player says an attack started and which way it went. Returns
	the direction, or nil if it cannot be true. The server sees a moving player
	slightly in the past, so the allowance grows with their speed and ping.
]]
function Hits.aim(player, root, origin, direction)
	if not Hits.isVector(origin) or not Hits.isVector(direction) or direction.Magnitude < 0.9 then
		return nil
	end
	local delay = math.min(player:GetNetworkPing() * 2 + 0.12, 0.5)
	local reach = math.min(EYE_REACH + root.AssemblyLinearVelocity.Magnitude * delay, MOST_REACH)
	if (origin - root.Position).Magnitude > reach then
		return nil
	end
	return direction.Unit
end

function Hits.isAhead(origin, direction, position, angle)
	local offset = position - origin
	return offset.Magnitude < 4 or offset.Unit:Dot(direction) > math.cos(math.rad(angle))
end

-- Living players in one area, with their bodies. Worked out once per use.
function Hits.playersIn(area, rootOf)
	local found = {}
	for _, player in Players:GetPlayers() do
		if player:GetAttribute("Area") == area then
			local root = rootOf(player)
			if root then
				table.insert(found, { player = player, root = root })
			end
		end
	end
	return found
end

return Hits
