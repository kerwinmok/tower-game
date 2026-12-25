--[[
	What a player fights with: always exactly one weapon and one element.

	This table is the only place that says how weapons differ from each other. To add
	one, give it an entry here, its moves in Weapons, its skills in Skills and its
	prices in Catalog, then say what its attack key does in client/Arsenal. To add an
	element, give it an entry in Elements, and what it does to a weapon in pairs.
]]

local Loadout = {}

Loadout.ORDER = { "Fists", "Katana", "Rings", "Bow" }
Loadout.SLOTS = { "Attack", "Skill1", "Skill2", "Ultimate" }
Loadout.START = "Fists"

--[[
	track     the mastery it trains
	keys      the usual keyboard and gamepad key to take it in hand
	stance    how the body is held, in R6Poses.stances
	hold      how the first-person arms are held, in client/ViewModel
	reticle   what is drawn around the aim point, in client/Reticle
	castsLeft the right hand is full, so elements are cast with the left
	slots     what each key does. skill is an entry in Skills; the name comes from the
	          shop item that unlocks it, unless there is a title.
	usual     what its normal form is called, for a weapon that has another
	forms     the other forms it can be switched to. skill is what switches it, and
	          anything else in there takes the place of what the weapon itself says.
]]
Loadout.weapons = {
	Fists = {
		name = "Fists", track = "Fist", keys = { "One", "DPadUp" }, stance = "Fists", hold = "Fists", reticle = "Dot",
		slots = {
			Attack = { title = "Punch, hold for heavy", icon = "Fists", skill = "Punch" },
			Skill1 = { icon = "Slam", skill = "Slam" },
			Skill2 = { icon = "ThousandCuts", skill = "ThousandCuts" },
			Ultimate = { icon = "WorldEnder", skill = "WorldEnder" },
		},
	},
	Katana = {
		name = "Katana", track = "Katana", keys = { "Two", "DPadRight" }, stance = "Katana", hold = "Katana", reticle = "Blade", castsLeft = true,
		slots = {
			Attack = { title = "Slash", icon = "Katana", skill = "Slash" },
			Skill1 = { icon = "WorldCut", skill = "WorldStance" },
			Skill2 = { icon = "ThousandCuts", skill = "ThousandCuts" },
			Ultimate = { icon = "WorldEnder", skill = "WorldEnder" },
		},
		usual = "Normal cuts",
		forms = {
			World = {
				title = "World Cut", skill = "WorldStance", stance = "KatanaWorld",
				-- cast is what the attack key uses while it is ready, shown on this key.
				slots = {
					Attack = { title = "World Cutting Slash", icon = "WorldCut", skill = "WorldCut" },
					Skill1 = { title = "World Cut: on", icon = "WorldCut", skill = "WorldStance", cast = "WorldCut", isOn = true },
				},
			},
		},
	},
	Rings = {
		name = "Rings", track = "Rings", keys = { "Three", "Unknown" }, stance = "Rings", hold = "Rings", reticle = "Rings",
		slots = {
			Attack = { title = "Throw, hold for all six", icon = "Rings", skill = "RingStrike" },
			Skill1 = { icon = "RingBlade", skill = "RingBlade" },
			Skill2 = { icon = "RingOrbit", skill = "RingOrbit" },
			Ultimate = { icon = "RingFall", skill = "RingFall" },
		},
		usual = "Ranged",
		forms = {
			Blade = {
				title = "Longsword", skill = "RingBlade", stance = "RingBlade", hold = "RingBlade", reticle = "Longsword",
				slots = {
					Attack = { title = "Cut, hold to lunge", icon = "RingBlade", skill = "BladeStrike" },
					Skill1 = { title = "Back to rings", icon = "Rings", skill = "RingBlade", isOn = true },
				},
			},
		},
	},
	Bow = {
		name = "Bow", track = "Bow", keys = { "Four", "Unknown" }, stance = "Bow", hold = "Bow", reticle = "Bow",
		slots = {
			Attack = { title = "Hold to draw", icon = "Bow", skill = "BowShot" },
			Skill1 = { icon = "BowVolley", skill = "BowVolley" },
			Skill2 = { icon = "BowRain", skill = "BowRain" },
			Ultimate = { icon = "BowHorizon", skill = "BowHorizon" },
		},
	},
}

--[[
	What an element does to one weapon, on top of what it does to every attack (see
	Elements). A pair that is not here simply plays by the weapon's own numbers.

	how is passed on to every hit: piercing ignores armor, cracks multiplies damage to
	shields, stagger is seconds, and weak multiplies hits on weak points.
]]
Loadout.pairs = {
	Rings = {
		-- recall is how fast rings come home, walls how many more they go through and
		-- tires what is left of their strength after each.
		Light = { recall = 1.7, walls = 2, tires = 1, how = { weak = 1.3 } },
		Fire = { recall = 1, burns = 0.45, how = { piercing = true } },
		Rock = { recall = 0.82, knock = 1.45, how = { cracks = 1.8, stagger = 1.1 } },
	},
	Bow = {
		Light = {
			shot = { kind = "beam", width = 1.9, pierces = 10, walls = 1, how = { weak = 1.35 } },
			volley = { kind = "beam", count = 7, spread = 20, reach = 190, width = 1.6, pierces = 6, damage = 1.25 },
			rain = { count = 16, every = 0.085, radius = 4, damage = 0.8 },
		},
		Fire = {
			shot = { kind = "arrow", bursts = 7.5, zone = { radius = 7.5, lasts = 4.5, damage = 0.2 }, how = { piercing = true } },
			volley = { kind = "arrow", count = 5, spread = 36, reach = 110, bursts = 5, damage = 1.7, zone = { radius = 5, lasts = 3, damage = 0.16 } },
			rain = { count = 11, every = 0.13, radius = 5, damage = 1, zone = { radius = 5.5, lasts = 4, damage = 0.18 }, zoneEvery = 2 },
		},
		Rock = {
			shot = { kind = "arrow", speed = 0.82, drop = 1.5, width = 1.6, knock = 1.8, wallDamage = 2, how = { cracks = 1.8, stagger = 1.2 } },
			volley = { kind = "shard", count = 9, spread = 46, reach = 75, width = 1.8, damage = 1.35, knock = 40 },
			rain = { count = 9, every = 0.16, radius = 6, damage = 1.7, knock = 24 },
		},
	},
}

local NOTHING = {}

for _, weapon in Loadout.weapons do
	for _, form in weapon.forms or NOTHING do
		setmetatable(form.slots, { __index = weapon.slots })
		setmetatable(form, { __index = weapon })
	end
end

-- form is the other form the weapon is in, or nil for its usual one.
function Loadout.of(weapon, form)
	local info = Loadout.weapons[weapon] or Loadout.weapons[Loadout.START]
	return form and info.forms and info.forms[form] or info
end

function Loadout.pair(weapon, element)
	local pairs = Loadout.pairs[weapon]
	return pairs and pairs[element] or NOTHING
end

-- What a key does while this weapon is held.
function Loadout.slot(weapon, slot, form)
	return Loadout.of(weapon, form).slots[slot]
end

-- The hit options of a pair, with more added to them.
function Loadout.how(pair, more)
	local how = table.clone(pair.how or NOTHING)
	for key, value in more do
		how[key] = value
	end
	return how
end

return Loadout
