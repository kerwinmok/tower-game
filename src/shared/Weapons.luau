-- What each move does. damage multiplies the player's power. splash is how far,
-- in studs, a hit spreads through a wall; without it only one block is hit.

local Weapons = {}

Weapons.Fists = {
	range = 8,
	reset = 0.9, -- pause that sends the combo back to the first punch
	combo = {
		{ anim = "Jab", hitAt = 0.1, duration = 0.3, damage = 1, knock = 8 },
		{ anim = "Cross", hitAt = 0.1, duration = 0.32, damage = 1.1, knock = 10 },
		{ anim = "Hook", hitAt = 0.12, duration = 0.36, damage = 1.25, knock = 14 },
		{ anim = "Uppercut", hitAt = 0.13, duration = 0.5, damage = 1.7, knock = 30, lift = 28 },
	},
	heavy = { anim = "Haymaker", hitAt = 0.09, duration = 0.55, damage = 3, splash = 4.5, evolvedSplash = 7, knock = 48, lift = 20 },
	chargeAfter = 0.36, -- holding the button this long starts a heavy punch
	chargeTime = 0.3,
}

Weapons.Katana = {
	-- One after another. The odd ones cut "/" and the even ones "\".
	swings = { "SlashDown", "SlashAcross", "SlashRise", "SlashSpin" },
	reset = 1.6, -- pause, after it could be used again, that goes back to the first
}

return Weapons
