--[[
	What every ability needs before it can be used. The server enforces this and
	the client reads the same numbers to know what to show.

	unlock is the shop item it comes with, and ranked the one whose rank shortens
	its cooldown. energy is spent on use. isUltimate ones cost none and take much longer
	to come back. perSecond and burst limit how often the server even listens.

	weapon is the one that has to be held, and form which of its forms in Loadout it has to
	be in, or false for the usual one. With draws, using it takes that weapon in
	hand for this many seconds, and then gives back the one before.
]]

return {
	Punch = { energy = 0, cooldown = 0, perSecond = 9, burst = 6, weapon = "Fists" },
	Slash = { energy = 0, cooldown = 0.42, perSecond = 5, burst = 5, weapon = "Katana", unlock = "Katana" }, -- each swing has its own, in Weapons
	WorldStance = { energy = 0, cooldown = 1.2, perSecond = 3, burst = 3, weapon = "Katana", unlock = "Severing" },
	WorldCut = { energy = 30, cooldown = 5, perSecond = 3, burst = 3, weapon = "Katana", form = "World", unlock = "Severing", ranked = "Severing" },
	Dash = { energy = 0, cooldown = 0, perSecond = 4, burst = 4 }, -- each dash has its own cost and cooldown
	Weave = { energy = 8, cooldown = 1.8, perSecond = 4, burst = 4 }, -- the quick blast of each element, in Elements
	Element = { energy = 30, cooldown = 6, perSecond = 3, burst = 3 }, -- so does the move of each element
	Slam = { energy = 35, cooldown = 6, perSecond = 2, burst = 3, unlock = "Slam", ranked = "Slam" },
	SlamLand = { energy = 0, cooldown = 0, perSecond = 2, burst = 3 },
	ThousandCuts = { energy = 0, isUltimate = true, cooldown = 60, perSecond = 1, burst = 2, weapon = "Katana", draws = 5.4, unlock = "ThousandCuts", ranked = "ThousandCuts" },
	WorldEnder = { energy = 0, isUltimate = true, cooldown = 90, perSecond = 1, burst = 2, weapon = "Katana", draws = 4.7, unlock = "WorldEnder", ranked = "WorldEnder" },

	RingStrike = { energy = 0, cooldown = 0, perSecond = 9, burst = 6, weapon = "Rings", form = false, unlock = "Rings" },
	RingStep = { energy = 18, cooldown = 0.5, perSecond = 3, burst = 3, weapon = "Rings", unlock = "Rings" },
	RingBlade = { energy = 0, cooldown = 1.4, perSecond = 3, burst = 3, weapon = "Rings", unlock = "RingBlade" },
	BladeStrike = { energy = 0, cooldown = 0, perSecond = 9, burst = 6, weapon = "Rings", form = "Blade", unlock = "RingBlade" },
	RingOrbit = { energy = 0, isUltimate = true, cooldown = 45, perSecond = 1, burst = 2, weapon = "Rings", unlock = "RingOrbit", ranked = "RingOrbit" },
	RingFall = { energy = 0, isUltimate = true, cooldown = 75, perSecond = 1, burst = 2, weapon = "Rings", unlock = "RingFall", ranked = "RingFall" },

	BowShot = { energy = 0, cooldown = 0, perSecond = 5, burst = 5, weapon = "Bow", unlock = "Bow" },
	BowVolley = { energy = 28, cooldown = 6, perSecond = 2, burst = 3, weapon = "Bow", unlock = "BowVolley", ranked = "BowVolley" },
	BowRain = { energy = 38, cooldown = 13, perSecond = 2, burst = 3, weapon = "Bow", unlock = "BowRain", ranked = "BowRain" },
	BowHorizon = { energy = 0, isUltimate = true, cooldown = 75, perSecond = 1, burst = 2, weapon = "Bow", unlock = "BowHorizon", ranked = "BowHorizon" },
}
