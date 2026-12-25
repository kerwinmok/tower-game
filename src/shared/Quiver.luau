--[[
	The numbers of every arrow, worked out the same way by the server, which decides what
	it hits, and by every screen, which only draws it. See Weapons.Bow for the bow itself
	and Loadout.pairs for what each element turns its arrows into.
]]

local Loadout = require(script.Parent.Loadout)
local Weapons = require(script.Parent.Weapons)

local bow, between = Weapons.Bow, Weapons.between

local Quiver = {}

local PLAIN = { -- without an element
	shot = { kind = "arrow" },
	volley = { kind = "arrow", count = 5, spread = 30 },
	rain = { count = 10, every = 0.12, radius = 4.5, damage = 1 },
}

local function changeOf(element, move)
	return Loadout.pair("Bow", element)[move] or PLAIN[move]
end

-- What an element does to everything the arrow hits.
function Quiver.how(element)
	return changeOf(element, "shot").how
end

-- The drawn shot. charge runs from 0 to 1, and reach multiplies how far it goes.
function Quiver.shot(element, charge, reach)
	local change = changeOf(element, "shot")
	return {
		kind = change.kind, reach = bow.range * reach, speed = between(bow.speed, charge) * (change.speed or 1), drop = bow.drop * (change.drop or 1),
		width = change.width or bow.width, damage = between(bow.damage, charge ^ 1.3), knock = between(bow.knock, charge) * (change.knock or 1), lift = bow.lift * charge,
		wallDamage = between(bow.wallDamage, charge) * (change.wallDamage or 1), splash = between(bow.splash, charge),
		pierces = change.pierces, walls = change.walls, how = change.how,
		bursts = if change.bursts then change.bursts * (0.45 + 0.55 * charge) else nil,
		zone = if charge > 0.6 then change.zone else nil,
		isHeavy = charge >= 0.98,
	}
end

-- The fan of a volley: a list of { direction, spec }.
function Quiver.volley(element, direction, power)
	local change, tuning = changeOf(element, "volley"), bow.volley
	local spec = { drop = 6, width = bow.width, lift = 6, how = Quiver.how(element), skill = "BowVolley", power = power }
	for _, part in { tuning, change } do
		for key, value in part do
			spec[key] = value
		end
	end
	local arrows = {}
	for index = 1, change.count do
		local turn = math.rad((index - (change.count + 1) / 2) * change.spread / math.max(change.count - 1, 1))
		arrows[index] = { direction = CFrame.fromAxisAngle(Vector3.yAxis, turn) * direction, spec = spec }
	end
	return arrows
end

function Quiver.rain(element)
	return changeOf(element, "rain")
end

return Quiver
