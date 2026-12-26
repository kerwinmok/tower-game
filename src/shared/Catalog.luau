--[[
	Everything Shards can buy. Mastery opens an item, Shards buy it, and more
	Shards raise its rank. The last step evolves it into a stronger form.

	owned is a player's { [id] = rank }. Rank 0 is not bought yet.
]]

local Elements = require(script.Parent.Elements)
local Mastery = require(script.Parent.Mastery)

local Catalog = {}

local RANKS = 5
local RANK_PRICE = { 0.12, 0.18, 0.25, 0.35 } -- of the item's own price, for ranks 2 to 5
local EVOLVE_PRICE = 0.5

Catalog.EVOLVED = RANKS + 1
Catalog.LEAST_ULTIMATE = 45 -- seconds; nothing may bring an ultimate below this

--[[
	base is what ranks are priced from, for things everyone starts with. found says where
	something comes from that cannot be bought; only its ranks can. steps
	replaces the usual ranks with a list of { price, mastery, about }.
]]
Catalog.list = {
	-- Movement
	SwiftRun = {
		track = "Movement", name = "Swift Run", about = "Your normal run is faster, all the time.",
		steps = { { 100, 1, "Run 14% faster" } },
	},
	Run = {
		track = "Movement", name = "Blitz Run", price = 500, mastery = 3, after = "SwiftRun", about = "Hold the run key to burn energy and tear down the street.",
		ranks = "+3 top speed", evolved = { "Storm Run", "Burns half the energy" },
	},
	Step = {
		track = "Movement", dash = true, name = "Dash", base = 250, mastery = 1, about = "Short and plain, but it costs next to nothing.",
		ranks = "-5% energy, -4% cooldown", evolved = { "Quickstep", "Half as far again, and quicker" },
	},
	Evade = {
		track = "Movement", dash = true, name = "Evade Step", price = 300, mastery = 1, about = "A spin with the longest window in which nothing can hit you.",
		ranks = "-5% energy, -4% cooldown", evolved = { "Phantom Step", "Dodging an attack gives its energy back" },
	},
	Burst = {
		track = "Movement", dash = true, name = "Burst Dash", price = 900, mastery = 3, about = "Knocks smaller enemies out of the way, and holes in walls.",
		ranks = "-5% energy, -4% cooldown", evolved = { "Breaker Dash", "Three times the damage, and big enemies move too" },
	},
	Long = {
		track = "Movement", dash = true, name = "Long Dash", price = 2000, mastery = 5, about = "Crosses a whole street, and what stands in it.",
		ranks = "-5% energy, -4% cooldown", evolved = { "Comet Dash", "Hits every enemy on the way" },
	},
	Blink = {
		track = "Movement", dash = true, name = "Instant Transmission", price = 6000, mastery = 8, about = "Vanish and appear somewhere else. Walls still stop you.",
		ranks = "-5% energy, -4% cooldown", evolved = { "Afterimage", "Strikes everyone where you appear" },
	},

	-- Elements. The first of each comes with its move; the dash is bought.
	Light = {
		track = "Element", element = "Light", name = "Light", found = "Roll to get it", price = 2500, mastery = 3, about = "Quick hits that land one after another.",
		ranks = "+4% damage with Light", evolved = { "Radiance", "Critical hits come more often and deal 35% more" },
	},
	LightMove = {
		track = "Element", element = "Light", name = "Light Barrage", base = 1000, mastery = 2, after = "Light", about = "Eight strikes in half a second.",
		ranks = "+10% damage, -4% cooldown", evolved = { "Starfall Barrage", "Twelve strikes, then a burst of light" },
	},
	LightDash = {
		track = "Element", element = "Light", dash = true, name = "Flash Step", price = 700, mastery = 2, after = "Light", about = "Gone before they see it.",
		ranks = "-5% energy, -4% cooldown", evolved = { "Twin Flash", "Two dashes before the cooldown" },
	},
	Fire = {
		track = "Element", element = "Fire", name = "Fire", found = "Roll to get it", price = 2500, mastery = 3, about = "Longer reach, and everything you hit burns.",
		ranks = "+4% damage with Fire", evolved = { "Inferno", "Burning hurts half as much again" },
	},
	FireMove = {
		track = "Element", element = "Fire", name = "Fireball", base = 1000, mastery = 2, after = "Fire", about = "Throw a ball of fire that bursts where it lands.",
		ranks = "+10% damage, -4% cooldown", evolved = { "Phoenix Volley", "Three fireballs at once" },
	},
	FireDash = {
		track = "Element", element = "Fire", dash = true, name = "Flame Dash", price = 700, mastery = 2, after = "Fire", about = "Leaves a burning trail.",
		ranks = "-5% energy, -4% cooldown", evolved = { "Phoenix Dash", "Ends in an explosion" },
	},
	Rock = {
		track = "Element", element = "Rock", name = "Rock", found = "Roll to get it", price = 2500, mastery = 3, about = "Slow, crushing hits that shatter shields, armor and walls.",
		ranks = "+4% damage with Rock", evolved = { "Bedrock", "+25 more defense" },
	},
	RockMove = {
		track = "Element", element = "Rock", name = "Stone Edge", base = 1000, mastery = 2, after = "Rock",
		about = "Slam the ground, then fight coated in stone: +35% damage, +40 defense for 8 s.",
		ranks = "+10% damage, -4% cooldown", evolved = { "Mountain Edge", "A wider slam that heals you, and 10 s of stone" },
	},
	RockDash = {
		track = "Element", element = "Rock", dash = true, name = "Boulder Charge", price = 700, mastery = 2, after = "Rock", about = "Ram through enemies and walls, and crack the ground.",
		ranks = "-5% energy, -4% cooldown", evolved = { "Avalanche", "Ends in a far bigger shockwave" },
	},

	-- Fist
	Fists = {
		track = "Fist", name = "Street Fists", base = 800, mastery = 1, about = "Click for a four-hit combo. Hold for a heavy punch.",
		ranks = "+6% fist damage", evolved = { "Titan Fists", "Heavy punches break far more of a wall" },
	},
	Slam = {
		track = "Fist", name = "Meteor Slam", price = 900, mastery = 4, about = "Leap up, then crash down where you look.",
		ranks = "+10% damage, wider, -4% cooldown", evolved = { "Cataclysm", "A second, wider shockwave follows" },
	},

	-- Katana
	Katana = {
		track = "Katana", name = "Katana", price = 700, mastery = 1, about = "A fast blade that hits everyone in front of you.",
		ranks = "+6% katana damage", evolved = { "Moonlit Katana", "Slashes reach half as far again" },
	},
	Severing = {
		track = "Katana", name = "World Cutting Slash", after = "Katana",
		about = "Switch it on, and your next cut goes through everything ahead. Costs energy and has to recharge.",
		steps = {
			{ 600, 3, "Cuts through walls and enemies far ahead" },
			{ 2500, 6, "Cuts small buildings in half, up to 2 floors" },
			{ 8000, 10, "Cuts any building in half" },
		},
	},
	ThousandCuts = {
		track = "Katana", ultimate = true, name = "Thousand Cuts", price = 3000, mastery = 7, after = "Katana", about = "Ultimate. A storm of cuts that takes a whole block apart.",
		ranks = "+10% damage, -4% cooldown", evolved = { "Endless Cuts", "A wider storm that dices more buildings" },
	},
	WorldEnder = {
		track = "Katana", ultimate = true, name = "World Ender", price = 10000, mastery = 10, after = "Katana", about = "Ultimate. One swing through every building ahead.",
		ranks = "+10% damage, -4% cooldown", evolved = { "End of Days", "A far wider swing through more buildings" },
	},

	-- Rings: the legendary weapon, with a set of moves of its own
	Rings = {
		track = "Rings", legendary = true, name = "Six Vows", found = "Kept by the Ringwarden", price = 12000, mastery = 1,
		about = "Legendary. Six iron rings that go straight through walls. Slow to throw, and nothing hits harder. Jump again in mid-air to kick off them.",
		ranks = "+6% ring damage", evolved = { "Unbroken Vows", "Heavy ring hits knock over even the tallest buildings in the city" },
	},
	RingBlade = {
		track = "Rings", name = "Longsword Vow", price = 2500, mastery = 2, after = "Rings",
		about = "Six rings lock into one longsword. Press again to split them.",
		ranks = "+10% longsword damage", evolved = { "Oathkeeper", "The charged lunge reaches half as far again" },
	},
	RingOrbit = {
		track = "Rings", ultimate = true, name = "Iron Orbit", price = 4000, mastery = 5, after = "Rings",
		about = "Rings circle you for 8 s: +60 defense, and they shred anyone close.",
		ranks = "+10% damage, -4% cooldown", evolved = { "Unbroken Orbit", "Lasts 11 seconds and ends in a burst" },
	},
	RingFall = {
		track = "Rings", ultimate = true, name = "Sixfold Fall", price = 10000, mastery = 8, after = "Rings", about = "Ultimate. Dive from the sky through all six rings.",
		ranks = "+10% damage, -4% cooldown", evolved = { "Heaven's Fall", "A far wider crater that throws over more buildings" },
	},

	-- Bow
	Bow = {
		track = "Bow", name = "Longwatch", price = 1800, mastery = 1, about = "Hold to draw, let go to shoot. The arrow is whatever your element is: a beam, an explosion or a slab of rock.",
		ranks = "+6% bow damage", evolved = { "Longwatch Prime", "Draws a quarter faster" },
	},
	BowVolley = {
		track = "Bow", name = "Volley", price = 1200, mastery = 3, after = "Bow", about = "A fan of arrows in one shot.",
		ranks = "+10% damage, -4% cooldown", evolved = { "Twin Volley", "A second fan follows the first" },
	},
	BowRain = {
		track = "Bow", name = "Skyfall", price = 2600, mastery = 5, after = "Bow", about = "Shoot at the sky, and it all comes down where you aim.",
		ranks = "+10% damage, -4% cooldown", evolved = { "Endless Skyfall", "Falls for half as long again" },
	},
	BowHorizon = {
		track = "Bow", ultimate = true, name = "Last Horizon", price = 9000, mastery = 8, after = "Bow", about = "Ultimate. One arrow through everything ahead of you.",
		ranks = "+10% damage, -4% cooldown", evolved = { "Beyond the Horizon", "Half as wide again, and it topples taller buildings" },
	},
}

-- The order the shop shows them in. Elements have a page of their own.
Catalog.ORDER = {
	Movement = { "Step", "SwiftRun", "Run", "Evade", "Burst", "Long", "Blink" },
	Fist = { "Fists", "Slam" },
	Katana = { "Katana", "Severing", "ThousandCuts", "WorldEnder" },
	Rings = { "Rings", "RingBlade", "RingOrbit", "RingFall" },
	Bow = { "Bow", "BowVolley", "BowRain", "BowHorizon" },
}

-- What everyone starts with, besides the element they are born with.
Catalog.FREE = { Fists = 1, Step = 1 }

function Catalog.rank(owned, id)
	return owned[id] or 0
end

function Catalog.most(id)
	local item = Catalog.list[id]
	return if item.steps then #item.steps else Catalog.EVOLVED
end

--[[
	The next thing to buy: { price, mastery, rank, text, evolves }, or nil when
	there is nothing left.
]]
function Catalog.nextStep(owned, id)
	local item = Catalog.list[id]
	local rank = Catalog.rank(owned, id) + 1
	if rank > Catalog.most(id) then
		return nil
	elseif item.steps then
		local step = item.steps[rank]
		return { price = step[1], mastery = step[2], rank = rank, text = step[3] }
	elseif rank == 1 then
		return { price = item.price, mastery = item.mastery, rank = 1, text = item.about }
	end
	local base = item.price or item.base
	if rank == Catalog.EVOLVED then
		return { price = math.round(base * EVOLVE_PRICE), mastery = Mastery.MAX, rank = rank, text = item.evolved[1] .. ": " .. item.evolved[2], evolves = true }
	end
	return { price = math.round(base * RANK_PRICE[rank - 1]), mastery = item.mastery, rank = rank, text = item.ranks }
end

-- Why the next step can't be bought yet, or nil if it can.
-- shards may be left out to ignore the price.
function Catalog.problem(owned, id, masteryLevel, shards)
	local step = Catalog.nextStep(owned, id)
	local after = Catalog.list[id].after
	if not step then
		return "max"
	elseif step.rank == 1 and Catalog.list[id].found then
		return "found"
	elseif after and Catalog.rank(owned, after) == 0 then
		return "after"
	elseif masteryLevel < step.mastery then
		return "mastery"
	elseif shards and shards < step.price then
		return "shards"
	end
	return nil
end

-- Adds an element with its move, or everything that belongs to it at a higher rank.
function Catalog.awaken(owned, element, rank)
	for _, id in Elements.items(element) do
		if rank or not Catalog.list[id].dash then
			owned[id] = math.max(owned[id] or 0, rank or 1)
		end
	end
end

function Catalog.nameOf(owned, id)
	local item = Catalog.list[id]
	return if item.evolved and Catalog.rank(owned, id) >= Catalog.EVOLVED then item.evolved[1] else item.name
end

function Catalog.isEvolved(owned, id)
	return Catalog.list[id].evolved ~= nil and Catalog.rank(owned, id) >= Catalog.EVOLVED
end

-- What ranks do -----------------------------------------------------------------

local function past(rank)
	return math.clamp(rank - 1, 0, RANKS - 1)
end

function Catalog.skillPower(rank)
	return 1 + 0.1 * past(rank)
end

function Catalog.weaponPower(rank)
	return 1 + 0.06 * past(rank)
end

function Catalog.dashCost(rank)
	return 1 - 0.05 * past(rank)
end

-- The real cooldown of anything, after its rank and the player's stats.
function Catalog.cooldown(seconds, rank, stats, isUltimate)
	local result = seconds * (1 - 0.04 * past(rank)) * stats.cooldown
	return if isUltimate then math.max(result * stats.ultimate, Catalog.LEAST_ULTIMATE) else result
end

function Catalog.runSpeed(owned)
	return if Catalog.rank(owned, "SwiftRun") > 0 then 25 else 22
end

function Catalog.blitzSpeed(owned)
	return 34 + 3 * past(Catalog.rank(owned, "Run"))
end

function Catalog.blitzDrain(owned)
	return if Catalog.isEvolved(owned, "Run") then 0.5 else 1
end

function Catalog.slamRadius(owned)
	return 20 + 2.5 * past(Catalog.rank(owned, "Slam"))
end

-- How many floors a building may have and still be cut in half.
function Catalog.cutsFloors(owned)
	local rank = Catalog.rank(owned, "Severing")
	return if rank >= 3 then math.huge elseif rank == 2 then 2 else 0
end

return Catalog
