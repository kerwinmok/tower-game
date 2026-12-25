-- What each move does. damage multiplies the player's power. splash is how far,
-- in studs, a hit spreads through a wall; without it only one block is hit.

local Weapons = {}

Weapons.Fists = {
	range = 8,
	reset = 0.9, -- pause that sends the combo back to the first punch
	combo = {
		-- The first three barely push, so the enemy stays close enough for the next.
		{ anim = "Jab", hitAt = 0.1, duration = 0.3, damage = 1, knock = 7 },
		{ anim = "Cross", hitAt = 0.1, duration = 0.32, damage = 1.1, knock = 8 },
		{ anim = "Hook", hitAt = 0.12, duration = 0.36, damage = 1.25, knock = 9 },
		{ anim = "Uppercut", hitAt = 0.13, duration = 0.5, damage = 1.7, knock = 30, lift = 28 },
	},
	heavy = { anim = "Haymaker", hitAt = 0.09, duration = 0.55, damage = 3, splash = 4.5, evolvedSplash = 7, knock = 48, lift = 20 },
	chargeAfter = 0.36, -- holding the button this long starts a heavy punch
	chargeTime = 0.3,
}

Weapons.Katana = {
	-- One after another. The odd ones cut "/" and the even ones "\". rest is how long
	-- until the next, and power a share of what Config.Slash says a slash does.
	swings = {
		{ anim = "SlashDown", rest = 0.42, power = 0.26, knock = 5 },
		{ anim = "SlashAcross", rest = 0.42, power = 0.26, knock = 5 },
		{ anim = "SlashRise", rest = 0.46, power = 0.32, knock = 7 },
		{ anim = "SlashSpin", rest = 1.2, power = 0.86, knock = 38, isLast = true },
	},
	reset = 0.9, -- pause, after it could be used again, that goes back to the first

	-- The one cut that goes through everything, in the katana's other form. What of a
	-- building it goes through depends on Catalog.cutsFloors. reach is for enemies and
	-- loose walls, and angle how far to each side of the middle.
	world = {
		anim = "WorldCut", hitAt = 0.2, duration = 0.9, frees = 0.55, damage = 8, knock = 60, lift = 10, reach = 60, angle = 40, most = 14,
		wallDamage = 14, splash = 6, kick = 5, recoil = 26,
	},
}

--[[
	Six Vows: six iron rings, three on each arm, that go where they are sent and
	come back. Hard to stop: each blow costs its owner a wind-up and a kick back, and
	lands harder than anything else that can be held.

	A click throws one ring, from each hand in turn, and that ring cannot be thrown again
	until it is back (see RingPool). home is how fast they return. Holding gathers all six
	on one arm. The charge begins as soon as the button goes down, and letting go within
	tap seconds is a click after all. A heavy blow needs at least needs rings; each one
	missing takes a share off it, and so does a charge cut short: least and quickest are
	what is left of its damage, and of the time it takes, with no charge at all.

	path is the way the rings fly, in client/RingRig, and side the arm they leave: 1
	is the right, -1 the left. hitAt is when they leave.

	They go on through enemies less than width from their line, and through as many walls
	as walls. topples is the most floors a building can have and still be knocked over by
	it, once it is fully charged.

	recoil is how fast it throws its owner back, and kick how many degrees it throws
	the view up.
]]
Weapons.Rings = {
	range = 70,
	reset = 1.2,
	speed = 420,
	home = 260,
	tap = 0.15,
	combo = {
		{ anim = "RingPalm", path = "shot", side = -1, hitAt = 0.09, duration = 0.5, damage = 2.6, knock = 28, lift = 6, angle = 8, width = 3, walls = 2, splash = 3.2, recoil = 15, kick = 2.4 },
		{ anim = "RingCross", path = "shot", side = 1, hitAt = 0.09, duration = 0.54, damage = 2.8, knock = 32, lift = 6, angle = 8, width = 3, walls = 2, splash = 3.2, recoil = 17, kick = 2.8 },
	},
	-- All six on one arm, let go at once.
	heavy = {
		anim = "RingSixfold", path = "sixfold", side = 1, hitAt = 0.12, duration = 1.15, damage = 13, knock = 92, lift = 26, reach = 140, angle = 8, width = 6.5, walls = 16, splash = 7, evolvedSplash = 9.5,
		topples = 4, evolvedTopples = 6, recoil = 50, kick = 9, needs = 3, least = 0.35, quickest = 0.65,
	},
	chargeTime = 0.8,

	-- The rings circle their owner, who can go on fighting inside them.
	orbit = {
		lasts = 8, every = 0.4, radius = 9, damage = 0.62, push = 12, defense = 60, duration = 0.5, frees = 0.36,
		evolved = { lasts = 11, burst = 9, burstRadius = 22 },
	},
	-- A kick off the rings in mid-air.
	step = { most = 2, up = 60, ahead = 24, radius = 8, damage = 2, push = 26, lift = 26 },
}
Weapons.Rings.orbit.evolved = setmetatable(Weapons.Rings.orbit.evolved, { __index = Weapons.Rings.orbit })

--[[
	What the six rings turn into with their other form: a longsword held in both hands. It
	is clicked and held in the same way. A swing reaches angle to each side, hits at most
	most enemies, and breaks what is in the directions of sweeps. lunge is how fast it
	carries its owner at an enemy ahead, and cut how the blade goes: the angle it leans at.
]]
Weapons.RingBlade = {
	reset = 1,
	tap = 0.15,
	combo = {
		{ anim = "BladeCleave", cut = -38, hitAt = 0.1, duration = 0.42, damage = 2.3, knock = 9, lift = 0, reach = 13, angle = 62, most = 6, sweeps = { 0 }, kick = 1.2, lunge = 34 },
		{ anim = "BladeReturn", cut = 24, hitAt = 0.1, duration = 0.42, damage = 2.5, knock = 9, lift = 0, reach = 13, angle = 62, most = 6, sweeps = { 0 }, kick = 1.2, lunge = 34 },
		{ anim = "BladeRise", cut = 84, hitAt = 0.11, duration = 0.48, damage = 2.9, knock = 12, lift = 20, reach = 13, angle = 50, most = 6, sweeps = { 0 }, splash = 2.6, kick = 1.8, lunge = 30 },
		{ anim = "BladeFall", cut = -90, hitAt = 0.16, duration = 0.82, damage = 4.6, knock = 44, lift = 16, reach = 15, angle = 70, most = 8, sweeps = { -24, 0, 24 }, splash = 4, kick = 3.4, lunge = 40, isLast = true },
	},
	heavy = {
		anim = "BladeLunge", cut = 8, hitAt = 0.14, duration = 0.95, damage = 9, knock = 70, lift = 18, reach = 19, angle = 46, most = 10, sweeps = { -14, 0, 14 }, splash = 5.5, kick = 5, lunge = 92,
		isLast = true, least = 0.45, quickest = 0.7, evolvedReach = 1.5,
	},
	chargeTime = 0.65,
}

--[[
	The bow. Holding the button draws it, and letting go sends the arrow. Pairs of two
	numbers are for a bow that is barely drawn and one that is fully drawn. What the
	arrow turns into depends on the element, in Loadout.pairs.

	ready is how long a full draw can be held before the arm starts to shake.
]]
Weapons.Bow = {
	range = 340,
	drawTime = 0.72, least = 0.16, -- seconds, and what a quick tap counts as
	rest = 0.24, -- after letting go, before the next draw
	ready = 2.6,
	speed = { 170, 430 }, drop = 24, -- studs a second, and how hard gravity pulls
	damage = { 0.9, 4.4 }, knock = { 8, 44 }, lift = 8, width = 1.3,
	wallDamage = { 1, 5 }, splash = { 0, 3.4 },
	recoil = { 0, 12 }, kick = { 0.8, 3.4 },
	pull = 11, -- degrees the view narrows as it is drawn

	volley = { drawFor = 0.2, duration = 0.62, frees = 0.36, damage = 1.4, reach = 150, speed = 260, knock = 22, wallDamage = 2.4, splash = 3 },
	rain = { drawFor = 0.26, duration = 0.7, frees = 0.44, startsAt = 0.75, reach = 150, across = 15, high = 70, wallDamage = 1.4, splash = 3 },
	-- The ultimate: one arrow through everything ahead.
	horizon = {
		reach = 420, speed = 620, width = 8, damage = 34, wallDamage = 30, walls = 40, splash = 9, topples = 4, knock = 90, lift = 30, recoil = 70,
		evolved = { width = 12, topples = 6 },
	},
}
Weapons.Bow.horizonTiming = { releaseAt = 1.25, duration = 2.1 }
Weapons.Bow.horizon.evolved = setmetatable(Weapons.Bow.horizon.evolved, { __index = Weapons.Bow.horizon })

-- How far a weapon with a tap is charged after this long: 0 to 1.
function Weapons.charge(moves, seconds, pace)
	return math.clamp((seconds - moves.tap) / math.max(moves.chargeTime / pace - moves.tap, 0.05), 0, 1)
end

-- The share of its damage, and of its time, that a heavy blow has with this much charge.
function Weapons.charged(move, charge)
	return move.least + (1 - move.least) * charge, move.quickest + (1 - move.quickest) * charge
end

-- A number between the two of a pair, for how far something is drawn.
function Weapons.between(pair, charge)
	return pair[1] + (pair[2] - pair[1]) * charge
end

-- Ground that burns: how often it hurts, and how much of it there may be.
Weapons.Zones = { every = 0.5, perPlayer = 6, overlaps = 2 }

--[[
	What happens to something that goes on through a wall: how far behind it the next
	one is looked for, what is left of its strength, and how much of a wall a window
	counts for. Both sides use this, in server/Rings and client/Walls.
]]
Weapons.Through = { gap = 1.4, tires = 0.88, glass = 0.25 }

--[[
	Basic hits that land one after another build a chain. The next ability used
	spends it, and does this much more damage for each hit in it.
]]
Weapons.Chain = { most = 3, lasts = 1.6, perHit = 0.1 }

-- How long a boss shrugs off stuns after one has worked, and how much shorter they
-- are on it.
Weapons.Stun = { bossEvery = 6, bossShare = 0.5 }

-- How much harder a hit on a weak point is, and what a shield lets through.
Weapons.Weak, Weapons.ShieldLeak = 1.6, 0.2

return Weapons
