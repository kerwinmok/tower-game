--[[
	The Bastion: the walled lobby between the city and the Spire, where everyone starts and
	no enemy comes. This says where things in it are; server/Bastion builds it.

	A station is somewhere work gets done, so the server checks that you are standing there.
	A stand shows a weapon that is for sale. A pad throws whoever steps on it.
]]

local vec = Vector3.new

local Bastion = {
	FRONT = -135, -- the wall on the city's side
	BACK = -233, -- the face of the Spire
	HALF = 170, -- how far it goes to each side
	SPAWN = vec(0, 3.2, -152),
	REACH = 26, -- how near a station you have to be
	PAD = 4.5, -- how wide a pad is, from its middle
	CACHE_WAIT = 15 * 60, -- seconds between supply caches
}

Bastion.STATIONS = {
	Weapons = vec(-79, 1, -214),
	Skills = vec(-122, 1, -186),
	Elements = vec(112, 1, -158),
	Forge = vec(79, 1, -213),
	Enchant = vec(144, 1, -186),
	Cache = vec(62, 0, -160),
	Floors = vec(-62, 0, -160),
}

-- In the order of Loadout.ORDER, from left to right.
Bastion.STANDS = {
	Fists = vec(-100, 4, -223),
	Katana = vec(-86, 4, -225),
	Rings = vec(-72, 4, -225),
	Bow = vec(-58, 4, -223),
}

-- to is where a pad throws you, and high how far up you go on the way there.
Bastion.PADS = {
	{ at = vec(-48, 0, -153), to = vec(-48, 23, -139), high = 32 },
	{ at = vec(48, 0, -153), to = vec(48, 23, -139), high = 32 },
	-- On top of the wall: out over the city.
	{ at = vec(-88, 22, -139), to = vec(-70, 1, -36), high = 62 },
	{ at = vec(88, 22, -139), to = vec(70, 1, -36), high = 62 },
}

Bastion.DUMMIES = {
	{ kind = "Dummy", at = vec(-154, 0, -202) },
	{ kind = "PlatedDummy", at = vec(-158, 0, -188) },
	{ kind = "Dummy", at = vec(-154, 0, -174) },
}

-- Is this inside the walls, where nobody may be attacked?
function Bastion.contains(position)
	return position.Z < Bastion.FRONT and position.Z > Bastion.BACK - 4 and math.abs(position.X) < Bastion.HALF and position.Y < 60
end

function Bastion.isAt(position, station)
	return (position - Bastion.STATIONS[station]).Magnitude < Bastion.REACH
end

-- How a pad throws someone: the speed upwards, the speed along the ground, and how long
-- the flight takes.
function Bastion.throw(pad, gravity)
	local up = math.sqrt(2 * gravity * pad.high)
	local drop = pad.high - (pad.to.Y - pad.at.Y)
	local seconds = up / gravity + math.sqrt(2 * drop / gravity)
	local along = (pad.to - pad.at) * vec(1, 0, 1)
	return up, along / seconds, seconds
end

return Bastion
