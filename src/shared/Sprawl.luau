--[[
	The Sprawl: the big city behind the old one, in four districts that get harder the further
	out you go. Its streets are a grid, and what stands on each lot is different on every
	server: Sprawl.layout() works it all out from one number, the seed, which the server picks
	when it starts. So the server that builds it, the map in the menu and the far-off towers
	that every screen draws for itself always agree.

	The same for everyone: the gate, the avenue through the middle, the districts, and the
	court at the far end where the six rings are kept.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local BuildingStyles = require(ReplicatedStorage.Shared.BuildingStyles)
local Floors = require(ReplicatedStorage.Shared.Floors)

local vec, rgb = Vector3.new, Color3.fromRGB
local Material = Enum.Material

local Sprawl = {
	FROM = 135, -- the wall of the old city
	TO = 1236,
	HALF = 330, -- how far it goes to each side
	GATE = 44, -- how wide the way in is
	CELL = 80, -- a lot and the street next to it
	LOT = 56,
	ROWS = 12, COLUMNS = 8,
	NEAR = 145, -- where the first row begins
	DISTRICT = 3, -- rows
	SAFE_WAIT = 8, -- seconds after a fight before anyone may travel
	BEACON = 14, -- studs from which one is lit
	TEMPLE = vec(0, 0, 1130), -- the middle of the court's near edge
}

-- The air and the light of a district are the city's, with these changes.
local function mood(changes)
	local result = table.clone(Floors.cityMood)
	for key, value in changes do
		result[key] = value
	end
	return result
end

--[[
	level       the enemies at the near end of a district and at the far end
	loot        whose set of armor they drop, as the number of a floor
	mobs        what a pack is made of, by how likely each is; pack is how many
	styles      { style, how likely, fewest floors, most floors }
	road        the colour of its streets, and worn what they were patched with
]]
Sprawl.zones = {
	{
		id = "Lowtown", name = "Lowtown", about = "Crowded blocks outside the wall. A good place to start.", level = { 1, 4 }, loot = 1,
		mobs = { Squire = 5, Reaver = 1.5 }, pack = { 2, 3 }, color = rgb(228, 190, 124),
		styles = { { "Tenement", 5, 3, 6 }, { "Market", 2, 2, 3 } }, road = rgb(88, 87, 92), worn = { Material.Asphalt, Material.Concrete, Material.Cobblestone },
		mood = mood({ density = 0.3, haze = 1.9, air = rgb(236, 204, 166) }),
	},
	{
		id = "Ironworks", name = "The Ironworks", about = "Furnaces, depots and smoke. The gangs here wear better steel.", level = { 5, 9 }, loot = 1,
		mobs = { Squire = 3, Reaver = 3, Sentinel = 1.6, Bulwark = 0.8 }, pack = { 3, 4 }, color = rgb(206, 128, 84),
		styles = { { "Works", 4, 2, 4 }, { "Silo", 3, 4, 7 }, { "Depot", 2, 2, 3 } }, road = rgb(80, 74, 72), worn = { Material.Asphalt, Material.DiamondPlate, Material.Metal },
		mood = mood({
			clock = 16.5, density = 0.42, haze = 2.6, glare = 0.3, air = rgb(206, 166, 130), decay = rgb(98, 84, 82), outdoor = rgb(118, 104, 100), ambient = rgb(68, 60, 60),
			tint = rgb(255, 246, 234), motes = rgb(255, 196, 130), mist = rgb(184, 156, 134),
		}),
	},
	{
		id = "Scar", name = "The Scar", about = "Something fell here and burned. Its drones still keep watch.", level = { 10, 14 }, loot = 2,
		mobs = { Drone = 5, Sentinel = 1.4, Vanguard = 1.2, Reaver = 1 }, pack = { 3, 5 }, color = rgb(240, 138, 84),
		styles = { { "Husk", 1, 3, 9 } }, road = rgb(70, 64, 64), worn = { Material.Basalt, Material.Asphalt, Material.Slate },
		mood = mood({
			clock = 17.35, density = 0.42, haze = 2.8, glare = 0.5, air = rgb(214, 140, 96), decay = rgb(92, 62, 62), outdoor = rgb(120, 94, 88), ambient = rgb(70, 54, 54),
			tint = rgb(255, 240, 226), motes = rgb(255, 164, 88), mist = rgb(170, 122, 100), rises = true,
		}),
	},
	{
		id = "Crown", name = "The Heights", about = "White towers, and nobody left in them. The six rings are kept at the far end.", level = { 15, 18 }, loot = 3,
		mobs = { Vanguard = 3, Bulwark = 2, Sentinel = 2, Reaver = 1.4 }, pack = { 3, 4 }, color = rgb(226, 224, 206),
		styles = { { "Citadel", 4, 7, 11 }, { "Gallery", 2, 4, 6 } }, road = rgb(148, 150, 154), worn = { Material.Pavement, Material.Marble, Material.Granite },
		mood = mood({
			clock = 14.6, density = 0.38, haze = 1.7, glare = 0.12, air = rgb(206, 214, 222), decay = rgb(134, 146, 160), outdoor = rgb(140, 146, 158), ambient = rgb(92, 96, 108),
			warmth = rgb(226, 220, 214), tint = rgb(246, 249, 255), saturation = -0.04, motes = rgb(244, 246, 255), mist = rgb(214, 222, 230), brightness = 2.5,
		}),
	},
}

local PACKS = 5 -- open lots with enemies in each district
local BRIDGES = 3 -- elevated roads across the city

function Sprawl.contains(position)
	return position.Z > Sprawl.FROM and position.Z < Sprawl.TO + 40 and math.abs(position.X) < Sprawl.HALF + 40
end

-- The district a position is in, and its number. Nil in the old city.
function Sprawl.zoneAt(position)
	if not Sprawl.contains(position) then
		return nil, nil
	end
	local number = math.clamp(math.floor((position.Z - Sprawl.NEAR) / (Sprawl.CELL * Sprawl.DISTRICT)) + 1, 1, #Sprawl.zones)
	return Sprawl.zones[number], number
end

function Sprawl.levelAt(position)
	local zone, number = Sprawl.zoneAt(position)
	if not zone then
		return 2
	end
	local deep = Sprawl.CELL * Sprawl.DISTRICT
	local share = math.clamp((position.Z - Sprawl.NEAR - (number - 1) * deep) / deep, 0, 1)
	return math.round(zone.level[1] + (zone.level[2] - zone.level[1]) * share)
end

-- The level of the enemies around a place, wherever in the world that is.
function Sprawl.enemyLevel(position)
	local area = Floors.areaAt(position)
	return if area == 0 then Sprawl.levelAt(position) else Floors.levelOf(area)
end

function Sprawl.spot(row, column)
	return vec((column - (Sprawl.COLUMNS + 1) / 2) * Sprawl.CELL, 0, Sprawl.NEAR + (row - 0.5) * Sprawl.CELL)
end

local function choose(random, list)
	local total = 0
	for _, entry in list do
		total += entry[2]
	end
	local left = random:NextNumber() * total
	for _, entry in list do
		left -= entry[2]
		if left <= 0 then
			return entry
		end
	end
	return list[1]
end

local function make(seed)
	local random = Random.new(seed)
	local taken = {}
	local layout = { seed = seed, lots = {}, beacons = {}, packs = {}, bosses = {}, bridges = {} }
	local function take(row, column, kind, rows, columns)
		for r = row, row + (rows or 1) - 1 do
			for c = column, column + (columns or 1) - 1 do
				taken[r * 100 + c] = kind
			end
		end
	end
	local function middle(row, column, rows, columns)
		return (Sprawl.spot(row, column) + Sprawl.spot(row + rows - 1, column + columns - 1)) / 2
	end
	-- A place for something this big that is still free, away from the avenue.
	local function place(number, rows, columns)
		local first = (number - 1) * Sprawl.DISTRICT + 1
		local row = random:NextInteger(first, first + Sprawl.DISTRICT - rows)
		local column = if random:NextNumber() < 0.5 then random:NextInteger(1, 4 - columns) else random:NextInteger(6, 9 - columns)
		return row, column
	end

	-- The way up to the court stays open.
	take(Sprawl.ROWS, 4, "Forecourt", 1, 2)
	-- Two bosses, each with room to fight.
	local row, column = place(2, 1, 2)
	take(row, column, "Arena", 1, 2)
	table.insert(layout.bosses, { id = "Brakk", type = "Bulwark", title = "Brakk, the Wrecking Hand", level = 9, size = 1.95, toughness = 2.6, zone = 2, at = middle(row, column, 1, 2), room = 62 })
	row, column = place(3, 2, 2)
	take(row, column, "Wreck", 2, 2)
	layout.wreck = CFrame.new(middle(row, column, 2, 2)) * CFrame.Angles(0, random:NextInteger(0, 3) * math.pi / 2 + 0.5, 0)
	table.insert(layout.bosses, { id = "Overseer", type = "Overseer", title = "Overseer Unit", level = 14, zone = 3, at = layout.wreck * vec(30, 0, 8), room = 70 })
	table.insert(layout.bosses, { id = "Ringwarden", type = "Ringwarden", title = "The Ringwarden", level = 18, zone = 4, at = Sprawl.TEMPLE + vec(0, 2.8, 20), room = 46, gives = "Rings" })

	for number, zone in Sprawl.zones do
		local first = (number - 1) * Sprawl.DISTRICT + 1
		-- A square next to the avenue, with the beacon of the district on it.
		local side = random:NextInteger(4, 5)
		take(first, side, "Square")
		table.insert(layout.beacons, { name = zone.name, at = Sprawl.spot(first, side), zone = number })
		table.insert(layout.lots, { kind = "Square", at = Sprawl.spot(first, side), zone = number })
		-- Open lots, where the gangs are.
		local found, tries = 0, 0
		while found < PACKS and tries < 60 do
			tries += 1
			local packRow, packColumn = random:NextInteger(first, first + Sprawl.DISTRICT - 1), random:NextInteger(1, Sprawl.COLUMNS)
			if not taken[packRow * 100 + packColumn] then
				found += 1
				take(packRow, packColumn, "Yard")
				local spot = Sprawl.spot(packRow, packColumn)
				table.insert(layout.lots, { kind = "Yard", at = spot, zone = number, seed = random:NextInteger(1, 1e6) })
				table.insert(layout.packs, { at = spot, zone = number })
			end
		end
		-- And two more at crossings.
		for _ = 1, 2 do
			local crossing = Sprawl.spot(random:NextInteger(first, first + Sprawl.DISTRICT - 1), ({ 1, 2, 6, 7 })[random:NextInteger(1, 4)]) + vec(Sprawl.CELL / 2, 0, Sprawl.CELL / 2)
			table.insert(layout.packs, { at = crossing, zone = number })
		end
		-- Buildings on everything that is left.
		for lotRow = first, first + Sprawl.DISTRICT - 1 do
			for lotColumn = 1, Sprawl.COLUMNS do
				if not taken[lotRow * 100 + lotColumn] then
					local spot = Sprawl.spot(lotRow, lotColumn)
					local entry = choose(random, zone.styles)
					local floors = random:NextInteger(entry[3], entry[4])
					if math.abs(spot.X) < Sprawl.CELL then
						floors = math.max(floors - 1, entry[3]) -- a little lower along the avenue, to let the sun in
					end
					local isAlongX = spot.X * (if random:NextNumber() < 0.7 then 1 else -1) > 0
					table.insert(layout.lots, {
						kind = "Building", at = spot, zone = number, style = entry[1], floors = floors, shade = random:NextInteger(1, 4),
						turn = if random:NextNumber() < 0.6 then (if isAlongX then -math.pi / 2 else math.pi / 2) elseif random:NextNumber() < 0.5 then 0 else math.pi,
					})
				end
			end
		end
	end
	-- Elevated roads across the city, over the streets between two rows.
	local rows = { 2, 3, 5, 6, 8, 9, 11 }
	for _ = 1, BRIDGES do
		local index = random:NextInteger(1, #rows)
		table.insert(layout.bridges, { z = Sprawl.NEAR + (table.remove(rows, index) - 1) * Sprawl.CELL, high = random:NextInteger(25, 31) })
	end
	return layout
end

local made

-- Where everything is on this server. On a screen, only once the city has arrived.
function Sprawl.layout()
	local seed = Workspace:GetAttribute("CitySeed")
	if seed and (not made or made.seed ~= seed) then
		made = make(seed)
	end
	return made
end

-- The frame a building stands on, and its style in one of a few shades.
function Sprawl.building(lot)
	local style = BuildingStyles.styles[lot.style]
	return CFrame.new(lot.at + vec(0, 0.4, 0)) * CFrame.Angles(0, lot.turn, 0), BuildingStyles.shaded(style, lot.shade)
end

return Sprawl
