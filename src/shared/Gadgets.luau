--[[
	The numbers behind everything on a floor that moves or can be used. The server decides
	who gets hurt and every screen draws it, so both work out where things are from the same
	clock: Workspace:GetServerTimeNow().

	power is a share of what a player of the floor's level hits for, so the same trap is
	worth as much on every floor.
]]

local vec = Vector3.new
local FLAT = vec(1, 0, 1)

local Gadgets = {
	TAG = "Gadget",

	-- Things that are always there
	Pad = { radius = 4.5 },
	Lift = { radius = 9, speed = 54, high = 14, pull = 5 }, -- studs a second going up, how high it throws at the top, and how firmly it holds
	Drum = { radius = 17, power = 8, knock = 62, again = 28 },
	Pylon = { reach = 40, most = 5, power = 5, stun = 1.6, again = 16 },
	Lava = { hurts = 0.1, high = 20 }, -- of a player's health, and how high it throws them
	Press = { every = 4.4, warns = 1.2, falls = 0.13, stays = 0.9, rises = 1.4, power = 15, hurts = 0.2, high = 15 },
	Pulse = { every = 14, warns = 2.2, speed = 44, low = 5, power = 1.6, stun = 1.3, hurts = 0.1, knock = 46 },

	-- Things that are switched on at a console: waits is the time until it can be used again
	Crane = { waits = 18, falls = 0.55, stays = 2.4, rises = 3.6, radius = 13, power = 17, knock = 58, high = 52 },
	Vent = { waits = 34, starts = 0.7, lasts = 3.2, speed = 58 },
	Jet = { waits = 24, starts = 0.9, lasts = 2.8, every = 0.35, power = 2.6, hurts = 0.05, long = 116, wide = 17, knock = 46 },
	Pour = { waits = 26, starts = 1, lasts = 2.6, every = 0.4, power = 3, hurts = 0.07 },
}

-- What a boss takes of all this, so that a floor helps against one but does not win by itself.
Gadgets.BOSS_SHARE = 0.45

--[[
	Where a press is in its round: how far down it is (0 up, 1 down), and seconds until it
	lands, which is negative once it has.
]]
function Gadgets.press(now, offset)
	local press = Gadgets.Press
	local time = (now + offset) % press.every
	local lands = press.every - press.stays - press.rises
	local left = lands - time
	if left > press.falls then
		return 0, left
	elseif left > 0 then
		return (1 - left / press.falls) ^ 2, left
	elseif -left < press.stays then
		return 1, left
	end
	return 1 - (-left - press.stays) / press.rises, left
end

return Gadgets
