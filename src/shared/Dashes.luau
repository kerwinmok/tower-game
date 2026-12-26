--[[
	Every dash. immune is how long nothing can hit you, counted from the start.

	A blink moves you in an instant instead. Both sides work out where it ends
	with Dashes.blinkTo, and the server's answer is the one that counts.

	shoves is the damage to enemies in the way, in plain punches. breaks is what it
	does to walls: it goes through as many as walls, if it is strong enough for them.
	evolved is what changes at the top rank.

	Everyone starts with Step: a short, plain dash that costs little and goes through
	nothing. All the others are earned.

	Each element has a dash too, for whoever has bought it. It may also leave something behind: a trail that burns whoever stands in it, a
	ram that breaks the wall it ends at, and a burst where it ends.
]]

local Workspace = game:GetService("Workspace")

local Floors = require(script.Parent.Floors)

local BODY = Vector3.new(2, 4.4, 1.6)

local Dashes = {}

-- Element stands for the dash of whichever element is in use.
local BREAKS = { damage = 2.4, splash = 3, walls = 2 }

Dashes.START = "Step"
Dashes.ORDER = { "Step", "Element", "Evade", "Burst", "Long", "Blink" }
Dashes.list = {
	Step = { name = "Dash", energy = 8, distance = 10, cooldown = 1.1, duration = 0.32, immune = 0.14, breaks = false, evolved = { distance = 15, duration = 0.28 } },
	LightDash = { name = "Flash Step", energy = 13, distance = 20, cooldown = 0.8, duration = 0.11, immune = 0.3, evolved = { charges = 2 } },
	FireDash = {
		name = "Flame Dash", energy = 16, distance = 17, cooldown = 1, duration = 0.2, immune = 0.3,
		trail = { damage = 0.45, lasts = 2.5, every = 0.5, width = 4.5 }, evolved = { burst = { damage = 1.8, radius = 11 } },
	},
	RockDash = {
		name = "Boulder Charge", energy = 20, distance = 17, cooldown = 1.4, duration = 0.32, immune = 0.4,
		shoves = 1.8, movesAll = true, breaks = { damage = 6, splash = 4.4, walls = 4 }, ram = { damage = 7, splash = 5.5 }, burst = { damage = 1.2, radius = 9 }, evolved = { burst = { damage = 2.6, radius = 15 } },
	},
	Evade = { name = "Evade Step", energy = 16, distance = 17, cooldown = 1, duration = 0.26, immune = 0.5, cancels = true, evolved = { refunds = true } },
	Burst = { name = "Burst Dash", energy = 24, distance = 28, cooldown = 1.8, duration = 0.26, immune = 0.34, shoves = 0.8, breaks = { damage = 3.4, splash = 3.4, walls = 3 }, evolved = { shoves = 2.4, movesAll = true } },
	Long = { name = "Long Dash", energy = 36, distance = 50, cooldown = 3.5, duration = 0.42, immune = 0.4, breaks = { damage = 3, splash = 3, walls = 4 }, evolved = { shoves = 1.6 } },
	Blink = { name = "Instant Transmission", energy = 50, distance = 65, cooldown = 7, duration = 0.16, immune = 0.5, blink = true, evolved = { strikes = 2.5 } },
}

for _, dash in Dashes.list do
	if not dash.blink and dash.breaks == nil then
		dash.breaks = BREAKS
	end
	dash.evolved = setmetatable(dash.evolved, { __index = dash })
end

-- Where walls are struck, from the middle of the body: at the chest, then at the knees for
-- whatever is left of them.
Dashes.HEIGHTS = { Vector3.new(0, 0.8, 0), Vector3.new(0, -1.7, 0) }

-- The id of a dash someone has chosen, out of what they own.
function Dashes.idOf(name, element, owned)
	local id = if name == "Element" then element .. "Dash" else name
	return if (owned[id] or 0) > 0 then id else Dashes.START
end

function Dashes.of(name, isEvolved)
	local dash = Dashes.list[name]
	return if dash and isEvolved then dash.evolved else dash
end

local solid

local function solidParams()
	if not solid then
		solid = RaycastParams.new()
		solid.FilterType = Enum.RaycastFilterType.Include
		solid.FilterDescendantsInstances = { Workspace.Map, Workspace.Terrain, Workspace.Debris, Workspace.Barriers }
		solid.RespectCanCollide = true
	end
	return solid
end

local function hasRoom(position)
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { Workspace.Map, Workspace.Debris, Workspace.Barriers }
	params.RespectCanCollide = true
	params.MaxParts = 1
	return #Workspace:GetPartBoundsInBox(CFrame.new(position), BODY * 0.96, params) == 0
end

--[[
	Slides a body-sized box from one place towards another and returns where it
	can stand, or nil if there is nowhere worth going.
]]
function Dashes.blinkTo(from, direction, distance)
	local flat = direction * Vector3.new(1, 0, 1)
	if flat.Magnitude < 0.05 then
		return nil
	end
	flat = flat.Unit
	local low, high = Floors.bounds(Floors.areaAt(from))
	-- Starting a little higher clears kerbs and small rubble.
	local start = from + Vector3.yAxis * 0.4
	local ground = Workspace:Raycast(from + flat * distance + Vector3.yAxis * 16, Vector3.yAxis * -32, solidParams())
	if ground and ground.Instance:IsA("Terrain") then -- up a hill instead of into it
		flat += Vector3.yAxis * math.clamp((ground.Position.Y + 3.2 - from.Y) / distance, 0, 0.8)
	end
	local hit = Workspace:Blockcast(CFrame.new(start), BODY * 0.96, flat * distance, solidParams())
	local reach = if hit then hit.Distance / flat.Magnitude - 0.6 else distance
	while reach >= 4 do
		local spot = start + flat * reach
		local isInside = spot.X > low.X + 2 and spot.X < high.X - 2 and spot.Z > low.Z + 2 and spot.Z < high.Z - 2
		if isInside and hasRoom(spot) then
			return spot
		end
		reach -= 2
	end
	return nil
end

return Dashes
