--[[
	Floor 4: the Overgrowth, the Spire's old garden under glass. It has gone wild, and it is
	laid out anew every time: which corner the way starts in and which way around it goes,
	where the passes, the clearings and the ruins are, and every tree.

	The four sections are the four quarters of the floor, with ridges of rock between them.
	Everything is first laid out one way around: the start in the corner at -x -z, then +x -z,
	+x +z, and the boss at -x +z. put() then turns and mirrors that into place.

	The rest of a plan is described in server/Spire/Hangar.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local BuildingStyles = require(ReplicatedStorage.Shared.BuildingStyles)
local Floors = require(ReplicatedStorage.Shared.Floors)
local TreeKit = require(ReplicatedStorage.Shared.TreeKit)
local Devices = require(script.Parent.Parent.Devices)
local Grove = require(script.Parent.Parent.Grove)

local at, vec, rgb = CFrame.new, Vector3.new, Color3.fromRGB
local METAL, GLASS, STONE, WOOD = Enum.Material.Metal, Enum.Material.Glass, Enum.Material.Slate, Enum.Material.Wood
local noise = math.noise

local HALF, HIGH = Floors.SIZE / 2, 120
local CELL, CHUNK, DEEP = 4, 36, 14 -- studs of a voxel, voxels along a piece of ground, and studs of it below the paths
local RIDGE, RIM = 30, 38 -- how high the rock is between the sections, and around them all
local PASS = 26 -- how wide the ways through are
local DOOR = 195 -- how far out the doorways are
local PATH = 6 -- half the width of the path
local STEP, SPREAD = 13, 0.42 -- studs between trees, and how far they stray from that
local TREES = { Pine = 5, Broad = 2.6, Giant = 0.35 }
local LEAVES = { rgb(104, 160, 112), rgb(128, 176, 112), rgb(92, 146, 122), rgb(148, 170, 98) }
local BARK, MOSS = rgb(88, 74, 62), rgb(92, 112, 74)
local COLORS = {
	[Enum.Material.LeafyGrass] = rgb(66, 86, 58), [Enum.Material.Mud] = rgb(72, 64, 52), [Enum.Material.Ground] = rgb(104, 90, 70),
	[Enum.Material.Rock] = rgb(104, 104, 100), [Enum.Material.Slate] = rgb(84, 92, 92), [Enum.Material.Grass] = rgb(98, 118, 62),
}

local function smooth(value)
	value = math.clamp(value, 0, 1)
	return value * value * (3 - 2 * value)
end

local function toSegment(x, z, a, b)
	local dx, dz = b.X - a.X, b.Y - a.Y
	local share = math.clamp(((x - a.X) * dx + (z - a.Y) * dz) / math.max(dx * dx + dz * dz, 0.01), 0, 1)
	return math.sqrt((x - a.X - dx * share) ^ 2 + (z - a.Y - dz * share) ^ 2)
end

-- Laying it out -------------------------------------------------------------------------

local Forest = {}

local function layOut(seed)
	local random = Random.new(seed)
	local function near(low, high)
		return random:NextNumber(low, high)
	end
	local turns, isMirrored = random:NextInteger(0, 3), random:NextNumber() < 0.5
	local function put(x, z)
		if isMirrored then
			x, z = z, x
		end
		for _ = 1, turns do
			x, z = -z, x
		end
		return x, z
	end
	local function back(x, z)
		for _ = 1, turns do
			x, z = z, -x
		end
		if isMirrored then
			x, z = z, x
		end
		return x, z
	end
	local function spot(x, y, z)
		x, z = put(x, z)
		return vec(x, y, z)
	end
	-- Standing at x, z and looking along wayX, wayZ.
	local function frame(x, z, wayX, wayZ)
		return CFrame.lookAlong(spot(x, 0, z), spot(wayX, 0, wayZ))
	end

	local midX, midZ = near(-20, 20), near(-20, 20)
	local pass = { near(-150, -64), near(64, 150), near(64, 150) }
	-- Each ridge runs along a line: which way, where, from, to, and the way through it.
	local ridges = {
		{ alongZ = true, line = midX, from = -HALF, to = midZ, pass = pass[1] },
		{ alongZ = false, line = midZ, from = midX, to = HALF, pass = pass[2] },
		{ alongZ = true, line = midX, from = midZ, to = HALF, pass = pass[3] },
		{ alongZ = false, line = midZ, from = -HALF, to = midX },
	}
	local quarters = {
		{ -HALF, midX, -HALF, midZ }, { midX, HALF, -HALF, midZ }, { midX, HALF, midZ, HALF }, { -HALF, midX, midZ, HALF },
	}
	local startX = near(-150, -80)
	local arena = Vector2.new((midX - HALF) / 2 - 4, (midZ + HALF) / 2 + 4)
	local exitX = arena.X + near(-24, 24)

	-- Clearings: flat ground with nothing growing on it. { x, z, radius }
	local flats = { { startX, -176, 24 }, { startX, -DOOR, 13 }, { arena.X, arena.Y, 52 }, { exitX, 184, 18 }, { exitX, DOOR, 13 } }
	local function isFree(x, z, away, quarter)
		if x < quarter[1] + 38 or x > quarter[2] - 32 or z < quarter[3] + 38 or z > quarter[4] - 32 then
			return false
		end
		for _, flat in flats do
			if (flat[1] - x) ^ 2 + (flat[2] - z) ^ 2 < (flat[3] + away) ^ 2 then
				return false
			end
		end
		return true
	end
	-- Finds room for something, and clears it.
	local function clear(quarter, radius, away)
		for try = 1, 60 do
			local x, z = near(quarter[1] + 38, quarter[2] - 32), near(quarter[3] + 38, quarter[4] - 32)
			if isFree(x, z, radius + away - try * 0.15, quarter) then
				table.insert(flats, { x, z, radius })
				return x, z
			end
		end
		return nil
	end

	local plan = { plots = {}, spots = { {}, {}, {}, {} }, landings = {}, lookouts = {}, coils = {}, drums = {}, passes = {} }

	-- The path leads from pass to pass, by way of somewhere in the middle of each quarter.
	local points = { Vector2.new(startX, -178) }
	local ends = { Vector2.new(midX, pass[1]), Vector2.new(pass[2], midZ), Vector2.new(midX, pass[3]) }
	local before = { Vector2.new(-1, 0), Vector2.new(0, -1), Vector2.new(1, 0) }
	for section = 1, 3 do
		local quarter = quarters[section]
		table.insert(points, Vector2.new((quarter[1] + quarter[2]) / 2 + near(-34, 34), (quarter[3] + quarter[4]) / 2 + near(-34, 34)))
		table.insert(points, ends[section] + before[section] * 26)
		table.insert(points, ends[section] - before[section] * 26)
	end
	table.insert(points, arena)

	-- What stands in the clearings.
	for section = 1, 3 do
		local quarter = quarters[section]
		for _ = 1, random:NextInteger(2, 3) do
			local x, z = clear(quarter, 21, 4)
			if x then
				local style = BuildingStyles.shaded(BuildingStyles.styles.Overgrown, random:NextInteger(1, 3))
				table.insert(plan.plots, { style, random:NextInteger(1, 3), spot(x, 0, z), random:NextInteger(0, 3) * 90 })
				table.insert(plan.drums, spot(x + 19, 0, z + near(-9, 9)))
			end
		end
		for _ = 1, 2 do
			local x, z = clear(quarter, 9, 5)
			if x then
				table.insert(plan.lookouts, { section = section, at = spot(x, 0, z), from = spot(x + near(-4, 4), 0, z - 20) })
				table.insert(flats, { x, z - 20, 7 })
			end
		end
		local x, z = clear(quarter, 9, 4)
		if x then
			table.insert(plan.coils, spot(x, 0, z))
		end
		for _ = 1, 9 do
			x, z = clear(quarter, 7, 3)
			if x then
				table.insert(plan.spots[section], spot(x, 0, z))
			end
		end
	end
	for index = 1, 6 do
		local angle = index / 6 * math.pi * 2
		table.insert(plan.spots[4], spot(arena.X + math.cos(angle) * 42, 0, arena.Y + math.sin(angle) * 42))
	end

	plan.starts = {
		frame(startX, -176, 0, 1),
		frame(ends[1].X + 26, ends[1].Y, 1, 0),
		frame(ends[2].X, ends[2].Y + 26, 0, 1),
		frame(ends[3].X - 26, ends[3].Y, -1, 0),
	}
	plan.back = frame(startX, -DOOR, 0, -1)
	plan.exit = frame(exitX, DOOR, 0, 1)
	plan.arena = spot(arena.X, 0, arena.Y)
	plan.passes = { frame(ends[1].X, ends[1].Y, 1, 0), frame(ends[2].X, ends[2].Y, 0, 1) }
	plan.seal = { place = frame(ends[3].X, ends[3].Y, 1, 0), wide = PASS, high = 20 }
	plan.arenaTrees = {}
	for index = 1, 5 do
		local angle = index / 5 * math.pi * 2 + near(-0.3, 0.3)
		table.insert(plan.arenaTrees, spot(arena.X + math.cos(angle) * 57, 0, arena.Y + math.sin(angle) * 57))
	end
end

return Forest
