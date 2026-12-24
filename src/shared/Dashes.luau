--[[
	Every dash. immune is how long nothing can hit you, counted from the start.

	A blink moves you in an instant instead. Both sides work out where it ends
	with Dashes.blinkTo, and the server's answer is the one that counts.

	shoves is the damage to enemies in the way, in plain punches. evolved is what
	changes at the top rank.
]]

local Workspace = game:GetService("Workspace")

local Floors = require(script.Parent.Floors)

local BODY = Vector3.new(2, 4.4, 1.6)

local Dashes = {}

Dashes.ORDER = { "Normal", "Evade", "Burst", "Long", "Blink" }
Dashes.list = {
	Normal = { name = "Dash", energy = 12, distance = 14, cooldown = 0.8, duration = 0.2, immune = 0.3, evolved = { charges = 2 } },
	Evade = { name = "Evade Step", energy = 16, distance = 17, cooldown = 1, duration = 0.26, immune = 0.5, cancels = true, evolved = { refunds = true } },
	Burst = { name = "Burst Dash", energy = 24, distance = 28, cooldown = 1.8, duration = 0.26, immune = 0.34, shoves = 0.8, evolved = { shoves = 2.4, movesAll = true } },
	Long = { name = "Long Dash", energy = 36, distance = 50, cooldown = 3.5, duration = 0.42, immune = 0.4, evolved = { shoves = 1.6 } },
	Blink = { name = "Instant Transmission", energy = 50, distance = 65, cooldown = 7, duration = 0.16, immune = 0.5, blink = true, evolved = { strikes = 2.5 } },
}

for _, dash in Dashes.list do
	dash.evolved = setmetatable(dash.evolved, { __index = dash })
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
		solid.FilterDescendantsInstances = { Workspace.Map, Workspace.Debris, Workspace.Barriers }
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
	local hit = Workspace:Blockcast(CFrame.new(start), BODY * 0.96, flat * distance, solidParams())
	local reach = if hit then hit.Distance - 0.6 else distance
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
