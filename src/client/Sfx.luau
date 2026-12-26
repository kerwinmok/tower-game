--[[
	Sound effects. All of them are free ones published by Pro Sound Effects.

	A sound is made of layers: a sharp start, a body and something low, say. Most
	recordings begin with a moment of near silence, which makes a hit feel late, so
	each one is started right where it gets loud.

	Every recording has a few players of its own that stay loaded. When they are
	all busy, the one that has played longest is used again.
]]

local ContentProvider = game:GetService("ContentProvider")
local SoundService = game:GetService("SoundService")
local Workspace = game:GetService("Workspace")

local Settings = require(script.Parent.Settings)
local create = require(script.Parent.Create)

-- Where each recording really begins and, for long ones, where to stop: seconds.
local TRIM = {
	-- Air
	[9126046512] = { 0.04 }, [9120704978] = { 0.035 }, [9120709477] = { 0.21 }, [9125648149] = { 0.09 },
	-- Hits
	[9113568548] = { 0 }, [9113568908] = { 0 }, [9113568338] = { 0 }, [9113570007] = { 0 }, [9113570289] = { 0 }, [9113568426] = { 0 },
	[9113573976] = { 0.008 }, [9113502506] = { 0.018 }, [9113484620] = { 0.032 },
	-- Blades and metal
	[9119749145] = { 0.03 }, [9126013644] = { 0.1 }, [9126013382] = { 0.085 }, [9126013302] = { 0.09 }, [9126013811] = { 0.138 },
	[9113449585] = { 0 }, [9113449244] = { 0 }, [9113449377] = { 0 }, [9113133466] = { 0 }, [9119747269] = { 0.26 }, [9125921121] = { 1.045 },
	-- Fire
	[9117983605] = { 0.385 }, [9117987278] = { 0.355 }, [9117988736] = { 0.1 }, [9117987817] = { 0.035 }, [9125616715] = { 0.026 }, [9114463219] = { 0.3 },
	-- Rock
	[9118617342] = { 0.045 }, [9118587493] = { 0.026 }, [9125869797] = { 0 }, [9118584349] = { 0 }, [9125869504] = { 0 }, [9113806729] = { 0.15 },
	-- Light
	[9117405979] = { 0.05 }, [9117406165] = { 0.02 }, [9117406326] = { 0.02 }, [9114464178] = { 0.11 }, [9116279339] = { 0 },
	-- Low
	[9125402735] = { 0.005 }, [9125404320] = { 0.05 },
	-- Buildings
	[9114361856] = { 0 }, [9116477061] = { 0.09 }, [9118661726] = { 0.7, 2.2 }, [9120369181] = { 0 }, [9120826936] = { 0.045 }, [9119462099] = { 0 },
}

local WHOOSH = { 9126046512, 9120704978 }
local SMACK = { 9113568548, 9113568908, 9113568338, 9113570007 }
local BLADE = { 9119749145, 9126013382, 9126013302 }

-- One of the ids is picked each time. after is a delay, in seconds.
local SOUNDS = {
	-- Fists
	swing = { { ids = WHOOSH, volume = 0.5, speed = 1.7 } },
	heavySwing = { { ids = { 9126046512 }, volume = 0.9, speed = 1.05 }, { ids = { 9120709477 }, volume = 0.5, speed = 0.7 } },
	charge = { { ids = { 9125648149 }, volume = 0.35, speed = 0.8 } },
	punch = { { ids = SMACK, volume = 0.8, speed = 1.05 }, { ids = { 9125869797 }, volume = 0.45, speed = 1.3 } },
	gut = { { ids = SMACK, volume = 0.95, speed = 1 }, { ids = { 9113568426 }, volume = 0.8, speed = 0.95 } },
	thump = {
		{ ids = { 9113568548, 9113568338 }, volume = 1, speed = 0.85 }, { ids = { 9113502506, 9113484620 }, volume = 1, speed = 0.85 },
		{ ids = { 9125402735 }, volume = 0.5, speed = 1.5 },
	},

	-- Katana
	slash = { { ids = BLADE, volume = 0.75, speed = 1.1 }, { ids = { 9126046512 }, volume = 0.35, speed = 1.35 } },
	slice = {
		{ ids = { 9126013811, 9126013644 }, volume = 0.8, speed = 1.2 }, { ids = { 9113573976, 9113570289 }, volume = 0.8, speed = 0.9 },
		{ ids = { 9113449244, 9113449377 }, volume = 0.22, speed = 1.6 },
	},
	sheathe = { { ids = { 9119747269 }, volume = 1.1, speed = 1.5 } },
	click = { { ids = { 9125921121 }, volume = 1.3, speed = 1 }, { ids = { 9113449585 }, volume = 0.5, speed = 1.7 } },
	glint = { { ids = { 9119747269 }, volume = 0.5, speed = 3 } },

	-- The rings: iron that hums, scrapes and rings out. The names of their strikes are
	-- those of the paths in RingRig.
	ringWind = { { ids = { 9119747269 }, volume = 0.35, speed = 1.7 }, { ids = { 9125648149 }, volume = 0.3, speed = 1.3 } },
	ringshot = {
		{ ids = { 9125402735 }, volume = 0.75, speed = 1.25 }, { ids = { 9120709477 }, volume = 0.5, speed = 1.35 },
		{ ids = { 9113449244 }, volume = 0.4, speed = 1.3 }, { ids = WHOOSH, volume = 0.45, speed = 1.2 },
	},
	ringPierce = { { ids = { 9125402735 }, volume = 0.6, speed = 1 }, { ids = { 9113449377 }, volume = 0.35, speed = 0.85 } },
	ringsixfold = {
		{ ids = { 9126046512 }, volume = 0.9, speed = 0.85 }, { ids = { 9113133466 }, volume = 0.4, speed = 1.1 }, { ids = { 9113449377 }, volume = 0.45, speed = 0.8 },
		{ ids = { 9125402735 }, volume = 0.9, speed = 1.1, after = 0.05 },
	},
	ringCharge = { { ids = { 9125648149 }, volume = 0.4, speed = 0.65 }, { ids = { 9119747269 }, volume = 0.4, speed = 0.9 } },
	ringHit = { { ids = { 9113449585, 9113449377 }, volume = 0.45, speed = 1.15 }, { ids = { 9113573976, 9113570289 }, volume = 0.6, speed = 0.95 }, { ids = { 9113133466 }, volume = 0.14, speed = 1.8 } },
	ringHome = { { ids = { 9113449585 }, volume = 0.4, speed = 1.5 }, { ids = { 9125921121 }, volume = 0.35, speed = 1.3 } },
	ringRise = { { ids = { 9119747269 }, volume = 0.6, speed = 0.8 }, { ids = { 9125648149 }, volume = 0.4, speed = 0.8 } },
	ringFull = { { ids = { 9113449585 }, volume = 0.45, speed = 0.8 }, { ids = { 9125402735 }, volume = 0.4, speed = 1.9 } },
	ringOrbit = { { ids = { 9120709477 }, volume = 0.8, speed = 0.75 }, { ids = { 9119747269 }, volume = 0.6, speed = 1 }, { ids = { 9125402735 }, volume = 0.7, speed = 1.2 }, { ids = { 9113133466 }, volume = 0.25, speed = 1 } },
	ringSpin = { { ids = WHOOSH, volume = 0.35, speed = 1.15 }, { ids = { 9113449377 }, volume = 0.08, speed = 1.9 } },
	ringStep = { { ids = { 9126046512 }, volume = 0.7, speed = 1.2 }, { ids = { 9113449377 }, volume = 0.35, speed = 1.1 }, { ids = { 9125402735 }, volume = 0.45, speed = 1.7 } },
	ringDive = { { ids = { 9120709477 }, volume = 1, speed = 1.1 }, { ids = { 9119747269 }, volume = 0.7, speed = 1.7 } },
	ringFall = { { ids = { 9113133466 }, volume = 0.8, speed = 0.55 }, { ids = { 9113449377 }, volume = 0.7, speed = 0.6 }, { ids = { 9125402735 }, volume = 1.2, speed = 0.7 }, { ids = { 9118617342 }, volume = 0.8, speed = 0.7, after = 0.06 } },

	-- The bow: a creak and a hum as it is drawn, a click when it is full, and a crack as it
	-- is let go, with something of the element on top.
	bowDraw = { { ids = { 9125648149 }, volume = 0.32, speed = 1.15 }, { ids = { 9119747269 }, volume = 0.16, speed = 0.9 }, { ids = { 9113449585 }, volume = 0.25, speed = 1.2 } },
	bowHum = { { ids = { 9119462099 }, volume = 0, speed = 0.8 } },
	bowReady = { { ids = { 9125921121 }, volume = 0.8, speed = 1.6 }, { ids = { 9113449585 }, volume = 0.45, speed = 2.3 } },
	bowLoose = { { ids = { 9113573976, 9113570289 }, volume = 0.55, speed = 1.5 }, { ids = WHOOSH, volume = 0.7, speed = 1.5 }, { ids = { 9113449244 }, volume = 0.22, speed = 1.9 }, { ids = { 9125402735 }, volume = 0.5, speed = 1.7 } },
	bowLooseLight = { { ids = { 9114464178 }, volume = 0.55, speed = 1.7 }, { ids = { 9116279339 }, volume = 0.3, speed = 2.1 } },
	bowLooseFire = { { ids = { 9117983605, 9117987278 }, volume = 0.55, speed = 1.35 } },
	bowLooseRock = { { ids = { 9118584349 }, volume = 0.55, speed = 1.35 }, { ids = { 9125402735 }, volume = 0.5, speed = 1.1 } },
	bowHeavy = { { ids = { 9125402735 }, volume = 0.9, speed = 0.95 }, { ids = { 9120709477 }, volume = 0.5, speed = 1.2 } },
	bowHit = { { ids = { 9113573976, 9113570289 }, volume = 0.75, speed = 1.1 }, { ids = { 9113502506 }, volume = 0.6, speed = 1.15 } },
	bowVolley = { { ids = WHOOSH, volume = 0.9, speed = 1.15 }, { ids = { 9120709477 }, volume = 0.7, speed = 1.15 }, { ids = { 9125402735 }, volume = 0.85, speed = 1.15 }, { ids = { 9113449377 }, volume = 0.25, speed = 1.7 } },
	bowRainHit = { { ids = { 9113573976, 9113570289 }, volume = 0.6, speed = 0.9 }, { ids = { 9125402735 }, volume = 0.45, speed = 1.5 } },
	bowHorizonDraw = { { ids = { 9125648149 }, volume = 0.7, speed = 0.5 }, { ids = { 9119747269 }, volume = 0.5, speed = 0.6 }, { ids = { 9117406165 }, volume = 0.35, speed = 0.7, after = 0.4 } },
	bowHorizon = { { ids = { 9114361856 }, volume = 1, speed = 0.9 }, { ids = { 9125402735 }, volume = 1.2, speed = 0.7 }, { ids = { 9120709477 }, volume = 1, speed = 0.7 }, { ids = { 9113133466 }, volume = 0.4, speed = 0.8 } },
	ignite = { { ids = { 9117988736, 9117987817 }, volume = 0.55, speed = 1 }, { ids = { 9114463219 }, volume = 0.35, speed = 1.2, after = 0.1 } },

	-- Armor and shields
	shieldHit = { { ids = { 9113449585, 9113449377 }, volume = 0.6, speed = 0.8 }, { ids = { 9113573976 }, volume = 0.6, speed = 0.75 } },
	shieldBreak = { { ids = { 9120369181 }, volume = 0.7, speed = 0.9 }, { ids = { 9113133466 }, volume = 0.5, speed = 1 }, { ids = { 9125402735 }, volume = 0.8, speed = 1 } },
	weakHit = { { ids = { 9113449244 }, volume = 0.5, speed = 2.1 }, { ids = { 9125921121 }, volume = 0.4, speed = 1.8 } },
	mobAim = { { ids = { 9125648149 }, volume = 0.4, speed = 1.5 } },
	mobShoot = { { ids = { 9114464178 }, volume = 0.5, speed = 0.9 }, { ids = { 9125402735 }, volume = 0.55, speed = 1.5 } },

	-- The longsword they turn into: six locks shutting, one after another, and then steel.
	bladeForm = {
		{ ids = { 9113449585 }, volume = 0.5, speed = 1.3 }, { ids = { 9125921121 }, volume = 0.5, speed = 1.1, after = 0.05 }, { ids = { 9113449585 }, volume = 0.55, speed = 1, after = 0.1 },
		{ ids = BLADE, volume = 0.7, speed = 0.8, after = 0.1 }, { ids = { 9125402735 }, volume = 0.5, speed = 1.3, after = 0.1 },
	},
	bladePart = { { ids = { 9125921121 }, volume = 0.5, speed = 1 }, { ids = WHOOSH, volume = 0.5, speed = 1.5, after = 0.05 }, { ids = { 9113449585 }, volume = 0.45, speed = 1.5, after = 0.11 } },
	bladeSwing = { { ids = BLADE, volume = 0.65, speed = 0.86 }, { ids = WHOOSH, volume = 0.55, speed = 1.2 }, { ids = { 9119747269 }, volume = 0.22, speed = 1.7 } },
	bladeHeavy = { { ids = BLADE, volume = 0.8, speed = 0.66 }, { ids = { 9120709477 }, volume = 0.8, speed = 1 }, { ids = { 9125402735 }, volume = 0.7, speed = 1 } },
	bladeHit = { { ids = { 9113449585, 9113449377 }, volume = 0.4, speed = 0.95 }, { ids = { 9113573976, 9113570289 }, volume = 0.65, speed = 0.9 }, { ids = { 9125402735 }, volume = 0.45, speed = 1.4 } },
	bladeCharge = { { ids = { 9125648149 }, volume = 0.35, speed = 0.8 }, { ids = { 9119747269 }, volume = 0.35, speed = 1.1 } },
	bladeFull = { { ids = { 9113449585 }, volume = 0.45, speed = 1.05 }, { ids = BLADE, volume = 0.3, speed = 1.5 } },
	-- The World Cutting Slash: a breath, one long edge, and the air falling back in.
	worldOn = { { ids = BLADE, volume = 0.5, speed = 0.7 }, { ids = { 9119747269 }, volume = 0.4, speed = 0.8 } },
	worldOff = { { ids = { 9125921121 }, volume = 0.45, speed = 1.2 } },
	worldReady = { { ids = WHOOSH, volume = 0.4, speed = 0.8 }, { ids = { 9119747269 }, volume = 0.35, speed = 1.5 } },
	worldCut = { { ids = BLADE, volume = 0.9, speed = 0.6 }, { ids = { 9126046512 }, volume = 0.7, speed = 0.75 }, { ids = { 9120709477 }, volume = 0.9, speed = 0.8 }, { ids = { 9114361856 }, volume = 0.6, speed = 1.1, after = 0.06 } },

	-- What an element adds to a swing and to a hit
	swingLight = { { ids = { 9117405979 }, volume = 0.22, speed = 2 } },
	swingFire = { { ids = { 9117988736, 9117987817 }, volume = 0.38, speed = 1.45 } },
	swingRock = { { ids = { 9113806729 }, volume = 0.45, speed = 0.9 } },
	hitLight = { { ids = { 9114464178 }, volume = 0.45, speed = 1.7 }, { ids = { 9113449585 }, volume = 0.2, speed = 2.2 } },
	hitFire = { { ids = { 9117983605, 9117987278 }, volume = 0.6, speed = 1.35 } },
	hitRock = { { ids = { 9118617342 }, volume = 0.8, speed = 1.1 }, { ids = { 9125869504 }, volume = 0.45, speed = 1.1, after = 0.03 }, { ids = { 9125402735 }, volume = 0.4, speed = 1.1 } },
	rockHeavy = { { ids = { 9125402735 }, volume = 0.95, speed = 0.7 }, { ids = { 9114361856 }, volume = 0.5, speed = 1.15 }, { ids = { 9118587493 }, volume = 0.55, speed = 0.95, after = 0.04 } },
	rockPlate = { { ids = { 9118584349 }, volume = 0.5, speed = 1.5 }, { ids = { 9118617342 }, volume = 0.45, speed = 1.5, after = 0.07 } },

	-- Their quick blasts, and an ability that comes straight out of a chain of hits
	weaveLight = { { ids = { 9114464178 }, volume = 0.75, speed = 1.35 }, { ids = { 9116279339 }, volume = 0.45, speed = 1.9 }, { ids = { 9125402735 }, volume = 0.5, speed = 1.9 } },
	weaveFire = { { ids = { 9117987278, 9117983605 }, volume = 0.85, speed = 1.3 }, { ids = { 9126046512 }, volume = 0.5, speed = 1.5 }, { ids = { 9125402735 }, volume = 0.35, speed = 1.7 } },
	weaveRock = { { ids = { 9118584349 }, volume = 0.65, speed = 1.25 }, { ids = { 9118617342 }, volume = 0.9, speed = 1, after = 0.08 }, { ids = { 9125402735 }, volume = 0.9, speed = 0.9, after = 0.08 }, { ids = { 9118587493 }, volume = 0.6, speed = 1, after = 0.14 } },
	chained = { { ids = { 9116279339 }, volume = 0.6, speed = 1.15 }, { ids = { 9125402735 }, volume = 0.75, speed = 1.05 }, { ids = { 9113449377 }, volume = 0.3, speed = 2 } },
	link = { { ids = { 9113449585 }, volume = 0.16, speed = 2 } },

	-- Their moves
	lightStrike = { { ids = BLADE, volume = 0.4, speed = 1.6 }, { ids = { 9117405979 }, volume = 0.25, speed = 2.2 } },
	lightBurst = { { ids = { 9114464178 }, volume = 0.9, speed = 1 }, { ids = { 9116279339 }, volume = 0.6, speed = 1.3 }, { ids = { 9125402735 }, volume = 0.6, speed = 1.3 } },
	fireCast = { { ids = { 9125616715 }, volume = 0.7, speed = 1.35 }, { ids = { 9117983605 }, volume = 0.7, speed = 1.1, after = 0.14 } },
	fireBurst = { { ids = { 9117983605 }, volume = 1, speed = 0.8 }, { ids = { 9125402735 }, volume = 0.9, speed = 1.1 }, { ids = { 9114463219 }, volume = 0.5, speed = 1.1, after = 0.08 } },
	rockCast = { { ids = { 9118584349 }, volume = 0.8, speed = 1.1 }, { ids = { 9125869504 }, volume = 0.6, speed = 0.9 } },
	rockBurst = {
		{ ids = { 9118617342 }, volume = 1, speed = 0.8 }, { ids = { 9118587493 }, volume = 0.8, speed = 0.85 }, { ids = { 9125402735 }, volume = 1.1, speed = 0.65 }, { ids = { 9114361856 }, volume = 0.7, speed = 0.9 },
		{ ids = { 9113133466 }, volume = 0.3, speed = 0.7 },
	},
	imbueLight = { { ids = { 9117406165 }, volume = 0.5, speed = 1.5 }, { ids = { 9114464178 }, volume = 0.4, speed = 1.3 } },
	imbueFire = { { ids = { 9117987278 }, volume = 0.7, speed = 1 } },
	imbueRock = { { ids = { 9118587493 }, volume = 0.7, speed = 1.1 }, { ids = { 9113133466 }, volume = 0.25, speed = 0.8 } },

	-- Moving
	dash = { { ids = WHOOSH, volume = 0.75, speed = 1.1 } },
	dashLightDash = { { ids = { 9125648149 }, volume = 0.5, speed = 1.9 }, { ids = { 9116279339 }, volume = 0.25, speed = 1.9 } },
	dashFireDash = { { ids = { 9117983605 }, volume = 0.6, speed = 1.2 }, { ids = { 9114463219 }, volume = 0.4, speed = 1.2, after = 0.1 } },
	dashRockDash = { { ids = { 9118584349 }, volume = 0.75, speed = 1.25 } },
	dashLong = { { ids = { 9120709477 }, volume = 0.8, speed = 0.8 }, { ids = { 9125648149 }, volume = 0.4, speed = 1.1 } },
	leap = { { ids = { 9126046512 }, volume = 0.9, speed = 0.85 }, { ids = { 9125402735 }, volume = 0.45, speed = 1.6 } },
	vanish = { { ids = { 9125648149 }, volume = 0.6, speed = 1.7 }, { ids = { 9117405979 }, volume = 0.3, speed = 1.5 } },
	arrive = { { ids = { 9126046512 }, volume = 0.7, speed = 1.2 }, { ids = { 9125402735 }, volume = 0.5, speed = 1.7 } },
	wind = { { ids = { 9119462099 }, volume = 0, speed = 1.2 } },

	-- The world
	boom = { { ids = { 9114361856 }, volume = 1.2, speed = 0.75 }, { ids = { 9125402735, 9125404320 }, volume = 0.8, speed = 0.85 } },
	crash = { { ids = { 9116477061 }, volume = 1.2, speed = 0.95 }, { ids = { 9118617342 }, volume = 0.5, speed = 0.7 } },
	treeCut = { { ids = { 9120826936 }, volume = 0.6, speed = 1.5 }, { ids = { 9113573976, 9113570289 }, volume = 0.55, speed = 1.2 } },
	treeFall = { { ids = { 9116477061 }, volume = 0.75, speed = 1.15 }, { ids = { 9120826936 }, volume = 0.6, speed = 0.8 }, { ids = { 9125402735 }, volume = 0.7, speed = 0.95 } },
	rubble = { { ids = { 9125869504, 9118661726 }, volume = 0.8, speed = 1 } },
	crack = { { ids = { 9120826936, 9118617342 }, volume = 0.75, speed = 1 } },
	glass = { { ids = { 9120369181 }, volume = 0.5, speed = 1.6 } },
	burst = { { ids = { 9117406165 }, volume = 0.6, speed = 1.1 }, { ids = { 9125402735 }, volume = 0.6, speed = 1.3 } },

	-- The machines on the floors of the Spire
	press = { { ids = { 9125402735 }, volume = 1, speed = 0.7 }, { ids = { 9113449377 }, volume = 0.7, speed = 0.5 }, { ids = { 9114361856 }, volume = 0.5, speed = 1 } },
	gate = { { ids = { 9125648149 }, volume = 0.6, speed = 0.5 }, { ids = { 9113449377 }, volume = 0.6, speed = 0.45, after = 0.1 }, { ids = { 9125402735 }, volume = 0.8, speed = 0.6, after = 2.1 } },
	engineStart = { { ids = { 9119747269 }, volume = 0.9, speed = 0.45 }, { ids = { 9125648149 }, volume = 0.6, speed = 0.55 } },
	engineFire = { { ids = { 9117983605 }, volume = 1.2, speed = 0.55 }, { ids = { 9120709477 }, volume = 1, speed = 0.6 }, { ids = { 9114361856 }, volume = 0.9, speed = 0.8 }, { ids = { 9114463219 }, volume = 0.9, speed = 0.6, after = 0.2 } },
	vent = { { ids = { 9120709477 }, volume = 1.1, speed = 0.45 }, { ids = { 9126046512 }, volume = 0.8, speed = 0.5, after = 0.5 } },
	pour = { { ids = { 9119747269 }, volume = 0.6, speed = 0.5 }, { ids = { 9117987278 }, volume = 1, speed = 0.6, after = 0.9 }, { ids = { 9114463219 }, volume = 0.8, speed = 0.7, after = 1.1 } },
	pulseWarn = { { ids = { 9119747269 }, volume = 0.9, speed = 0.6 }, { ids = { 9117406165 }, volume = 0.6, speed = 0.7, after = 0.3 } },
	pulse = { { ids = { 9114464178 }, volume = 0.9, speed = 0.6 }, { ids = { 9125402735 }, volume = 1, speed = 0.6 }, { ids = { 9120709477 }, volume = 0.8, speed = 0.7 } },
	zap = { { ids = { 9114464178 }, volume = 0.9, speed = 1.5 }, { ids = { 9116279339 }, volume = 0.6, speed = 2 }, { ids = { 9125402735 }, volume = 0.6, speed = 1.6 } },
	lift = { { ids = { 9125648149 }, volume = 0.45, speed = 1 }, { ids = { 9119747269 }, volume = 0.4, speed = 1.1 } },

	-- Menus
	bought = { { ids = { 9117406326 }, volume = 0.5, speed = 1.5 }, { ids = { 9113449377 }, volume = 0.35, speed = 1.9 } },
	button = { { ids = { 9113449585, 9113449377 }, volume = 0.13, speed = 2.6 } },
}
local MOST_VOICES = 3 -- of the same recording, for each kind of player below
local SHORTEST_GAP = 0.03

local Sfx = {}

local output, master, crisp, glue, limit
local voices = { near = {}, far = {} } -- [id] = players for our own sounds, and for sounds in the world
local lastPlayed = {}

local function wire(from, to)
	create("Wire", { SourceInstance = from, TargetInstance = to }, from)
end

local function newVoice(kind, id)
	local spot = if kind == "far" then create("Attachment", { Name = "SoundSpot" }, Workspace.Terrain) else SoundService
	local player = create("AudioPlayer", { Asset = "rbxassetid://" .. id }, spot)
	if kind == "far" then
		local emitter = create("AudioEmitter", {}, spot)
		emitter:SetDistanceAttenuation({ [0] = 1, [30] = 0.9, [120] = 0.45, [320] = 0 })
		wire(player, emitter)
	else
		wire(player, master)
	end
	return { player = player, spot = spot, started = 0 }
end

local function takeVoice(kind, id)
	local list = voices[kind][id]
	if not list then
		list = {}
		voices[kind][id] = list
	end
	local oldest
	for _, voice in list do
		if not voice.player.IsPlaying then
			return voice
		elseif not oldest or voice.started < oldest.started then
			oldest = voice
		end
	end
	if #list < MOST_VOICES then
		table.insert(list, newVoice(kind, id))
		return list[#list]
	end
	return oldest
end

local function start(kind, layer, volume, pitch, position)
	local id = layer.ids[math.random(#layer.ids)]
	local voice, trim = takeVoice(kind, id), TRIM[id]
	local player = voice.player
	voice.started = os.clock()
	player:Stop()
	player.Volume = layer.volume * volume
	player.PlaybackSpeed = layer.speed * pitch
	player.TimePosition = trim[1]
	if position then
		voice.spot.WorldPosition = position
	end
	player:Play()
	if trim[2] then
		local started = voice.started
		task.delay((trim[2] - trim[1]) / player.PlaybackSpeed, function()
			if voice.started == started then
				player:Stop()
			end
		end)
	end
end

local function play(kind, name, volume, pitch, position)
	local now = os.clock()
	local key = kind .. name
	if now - (lastPlayed[key] or 0) < SHORTEST_GAP then
		return
	end
	lastPlayed[key] = now
	pitch = (pitch or 1) * (0.96 + math.random() * 0.08) -- never quite the same twice
	for _, layer in SOUNDS[name] do
		if layer.after then
			task.delay(layer.after, start, kind, layer, volume, pitch, position)
		else
			start(kind, layer, volume, pitch, position)
		end
	end
end

function Sfx.has(name)
	return SOUNDS[name] ~= nil
end

-- Heard at full volume, for the player's own actions. pitch is 1 if left out.
function Sfx.play(name, volume, pitch)
	if SOUNDS[name] then
		play("near", name, volume or 1, pitch)
	end
end

-- Heard from a place in the world.
function Sfx.playAt(name, position, volume, pitch)
	if SOUNDS[name] then
		play("far", name, (volume or 1) * Settings.get("sfx"), pitch, position)
	end
end

function Sfx.loop(name)
	local layer = SOUNDS[name][1]
	local player = create("AudioPlayer", {
		Asset = "rbxassetid://" .. layer.ids[1], PlaybackSpeed = layer.speed, Looping = true, Volume = 0,
	}, SoundService)
	wire(player, master)
	player:Play()
	return player
end

function Sfx.start()
	-- Our own sounds get a little more top and bottom, and loud ones are held back
	-- just enough that a pile of layers never distorts.
	output = create("AudioDeviceOutput", { Name = "SfxOutput" }, SoundService)
	master = create("AudioFader", { Name = "SfxVolume" }, SoundService)
	crisp = create("AudioEqualizer", { Name = "SfxCrisp", LowGain = 1.5, MidGain = -1.5, HighGain = 2.5 }, SoundService)
	glue = create("AudioCompressor", { Name = "SfxGlue", Threshold = -12, Ratio = 3, Attack = 0.008, Release = 0.12, MakeupGain = 1.5 }, SoundService)
	limit = create("AudioLimiter", { Name = "SfxLimit", MaxLevel = -1, Release = 0.08 }, SoundService)
	wire(master, crisp)
	wire(crisp, glue)
	wire(glue, limit)
	wire(limit, output)
	Settings.watch("sfx", function(volume)
		master.Volume = volume
	end)
	-- Loaded before they are needed, or the first hit of a fight would be silent.
	task.spawn(function()
		local players = {}
		for id in TRIM do
			voices.near[id] = { newVoice("near", id) }
			table.insert(players, voices.near[id][1].player)
		end
		ContentProvider:PreloadAsync(players)
	end)
end

return Sfx
