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

-- How far the wave from the core has come, or nil before it leaves; and seconds until it does.
function Gadgets.pulse(now, inner, outer)
	local pulse = Gadgets.Pulse
	local time = now % pulse.every
	local left = pulse.every - time
	local radius = inner + time * pulse.speed
	return if radius < outer then radius else nil, left, now // pulse.every
end

--[[
	Where the hook of a crane is. Its part stands at one end of the rail with, as attributes:
	Rail (the way to the other end), Every (seconds to get there), Shift (seconds it stood
	still so far) and At (when it last let go, while it is busy with that).
]]
function Gadgets.trolley(part, now)
	local time = (((part:GetAttribute("At") or now) - part:GetAttribute("Shift")) / part:GetAttribute("Every")) % 2
	local share = if time < 1 then time else 2 - time
	return part.Position + part:GetAttribute("Rail") * (share * share * (3 - 2 * share))
end

-- How far its load hangs down, from 0 to 1 on the ground, so many seconds after it let go.
function Gadgets.load(time)
	local crane = Gadgets.Crane
	if time < crane.falls then
		return (time / crane.falls) ^ 2
	elseif time < crane.falls + crane.stays then
		return 1
	end
	return math.clamp(1 - (time - crane.falls - crane.stays) / crane.rises, 0, 1)
end

--[[
	How something gets thrown from pad.at to pad.to, pad.high studs up on the way: the speed
	upwards, the speed along the ground, and how long the flight takes.
]]
function Gadgets.throw(pad, gravity)
	local up = math.sqrt(2 * gravity * pad.high)
	local drop = math.max(pad.high - (pad.to.Y - pad.at.Y), 0)
	local seconds = up / gravity + math.sqrt(2 * drop / gravity)
	return up, (pad.to - pad.at) * FLAT / seconds, seconds
end

return Gadgets
