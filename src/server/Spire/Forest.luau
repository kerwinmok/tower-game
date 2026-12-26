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

	-- How far a place is from the path.
	local function toPath(x, z)
		local nearest = math.huge
		for index = 1, #points - 1 do
			nearest = math.min(nearest, toSegment(x, z, points[index], points[index + 1]))
		end
		return nearest + noise(x / 11, z / 11, seed % 97) * 3
	end

	-- How far the rock reaches here: 0 is none, and 1 is the top of a ridge. And how open
	-- the ground is: 0 on paths and in clearings.
	local function rockAt(x, z)
		local rock = 0
		for _, ridge in ridges do
			local along, off = if ridge.alongZ then z else x, (if ridge.alongZ then x else z) - ridge.line
			if along > ridge.from - 12 and along < ridge.to + 12 then
				local open = if ridge.pass then smooth((math.abs(along - ridge.pass) - PASS / 2 - 1) / 7) else 1
				off += noise(along / 24, ridge.line, seed % 89) * 6 * open
				rock = math.max(rock, smooth((17 - math.abs(off)) / 9) * open)
			end
		end
		return rock
	end
	local function rimAt(x, z)
		local edge = HALF - math.max(math.abs(x), math.abs(z)) + noise(x / 26, z / 26, seed % 83) * 7
		-- Room for the two doorways, with the rock right behind them.
		local aside = math.abs(x - (if z < 0 then startX else exitX)) - 11
		return smooth((22 - edge) / 13) * smooth(math.max(aside, math.abs(z) - DOOR - 3) / 7)
	end
	local function openAt(x, z)
		local open = smooth((toPath(x, z) - PATH) / 14)
		for _, flat in flats do
			if open <= 0 then
				break
			end
			open = math.min(open, smooth((math.sqrt((flat[1] - x) ^ 2 + (flat[2] - z) ^ 2) - flat[3]) / 14))
		end
		return open
	end
	local function height(x, z)
		local bumps = (noise(x / 58, z / 58, seed % 101) + 0.5) * 11 + noise(x / 19, z / 19, seed % 71) * 2.4
		local ground = math.max(bumps, 0) * openAt(x, z)
		local rough = noise(x / 15, z / 15, seed % 67) * 7
		return math.max(ground, rockAt(x, z) * (RIDGE + rough), rimAt(x, z) * (RIM + rough))
	end

	function plan.ground(x, z)
		return height(back(x, z))
	end
	function plan.look(x, z) -- how high, how rocky, how open, and how close to the path
		x, z = back(x, z)
		return height(x, z), math.max(rockAt(x, z), rimAt(x, z)), openAt(x, z), toPath(x, z)
	end
	-- The unseen walls along the ridges, so nobody climbs over into the next section.
	plan.fences = {}
	for _, ridge in ridges do
		local pieces = if ridge.pass then { { ridge.from, ridge.pass - PASS / 2 - 4 }, { ridge.pass + PASS / 2 + 4, ridge.to } } else { { ridge.from, ridge.to } }
		for _, piece in pieces do
			local middle, long = (piece[1] + piece[2]) / 2, piece[2] - piece[1]
			table.insert(plan.fences, { at = if ridge.alongZ then frame(ridge.line, middle, 0, 1) else frame(middle, ridge.line, 1, 0), long = long })
		end
	end
	plan.random, plan.seed = random, seed
	return plan
end

-- The ground ----------------------------------------------------------------------------

local function writeGround(floor, plan, pause)
	local terrain, origin = Workspace.Terrain, floor.origin
	for material, color in COLORS do
		terrain:SetMaterialColor(material, color)
	end
	local fromX, fromZ = math.floor((origin.X - HALF - 4) / CELL) * CELL, math.floor((origin.Z - HALF - 4) / CELL) * CELL
	local count = math.ceil((HALF * 2 + 12) / CELL)
	local bottom = math.floor((origin.Y - DEEP) / CELL) * CELL
	local layers = math.ceil((origin.Y + RIM + 12 - bottom) / CELL)
	local AIR = Enum.Material.Air
	for startX = 0, count - 1, CHUNK do
		for startZ = 0, count - 1, CHUNK do
			local wide, deep = math.min(CHUNK, count - startX), math.min(CHUNK, count - startZ)
			local materials, occupancies = table.create(wide), table.create(wide)
			for x = 1, wide do
				local slabM, slabO = table.create(layers), table.create(layers)
				for layer = 1, layers do
					slabM[layer], slabO[layer] = table.create(deep, AIR), table.create(deep, 0)
				end
				for z = 1, deep do
					local worldX, worldZ = fromX + (startX + x - 0.5) * CELL, fromZ + (startZ + z - 0.5) * CELL
					local high, rock, open, away = plan.look(worldX - origin.X, worldZ - origin.Z)
					local patch = noise(worldX / 24, worldZ / 24, 7.7)
					local material = if rock > 0.3
						then (if patch > 0.1 then Enum.Material.Rock else Enum.Material.Slate)
						elseif away < PATH then (if patch > 0.2 then Enum.Material.Ground else Enum.Material.Mud)
						elseif patch > 0.3 then Enum.Material.Ground
						elseif open < 0.4 and patch < -0.1 then Enum.Material.Grass
						else Enum.Material.LeafyGrass
					local top = origin.Y + high - bottom
					for layer = 1, layers do
						local full = math.clamp(top / CELL - (layer - 1), 0, 1)
						if full <= 0 then
							break
						end
						slabM[layer][z], slabO[layer][z] = material, full
					end
				end
				materials[x], occupancies[x] = slabM, slabO
			end
			local corner = vec(fromX + startX * CELL, bottom, fromZ + startZ * CELL)
			terrain:WriteVoxels(Region3.new(corner, corner + vec(wide, layers, deep) * CELL), CELL, materials, occupancies)
			pause()
		end
	end
	return function() -- takes it all away again
		local size = vec(count, layers, count) * CELL
		terrain:FillBlock(at(vec(fromX, bottom, fromZ) + size / 2), size, AIR)
	end
end

-- What stands on it ---------------------------------------------------------------------

-- The glass house around it all: ribs, and dirty panes between them.
local function buildShell(kit)
	local pale = rgb(126, 138, 128)
	for side = 0, 3 do
		local face = CFrame.Angles(0, side * math.pi / 2, 0) * at(0, 0, -HALF - 1)
		local pane = kit.trim("block", vec(HALF * 2, HIGH - 24, 0.6), face * at(0, HIGH / 2 + 12, 0), rgb(150, 178, 160), GLASS)
		pane.Transparency = 0.72
		for rib = -4, 4 do
			kit.trim("block", vec(4, HIGH, 5), face * at(rib * HALF / 4, HIGH / 2, 1), pale, METAL)
		end
		for _, y in { 52, 84, HIGH } do
			kit.trim("block", vec(HALF * 2, 2.6, 4), face * at(0, y, 1), pale, METAL)
		end
		kit.barrier(vec(HALF * 2, HIGH + DEEP, 4), face * at(0, (HIGH - DEEP) / 2, 9))
	end
	for rib = -4, 4 do -- the roof, open to the sky by now
		kit.trim("block", vec(3, 5, HALF * 2), at(rib * HALF / 4, HIGH, 0), pale, METAL)
		if rib % 2 == 0 then
			kit.trim("block", vec(HALF * 2, 4, 3), at(0, HIGH + 1, rib * HALF / 4), pale, METAL)
		end
	end
	kit.barrier(vec(HALF * 2, 4, HALF * 2), at(0, HIGH + 6, 0))
end

local function buildRidges(kit, plan, when)
	for _, fence in plan.fences do
		kit.barrier(vec(4, HIGH, fence.long), fence.at * at(0, HIGH / 2, 0))
	end
	for index, place in plan.passes do
		when(index + 1, kit.gate(place, PASS, 18))
		kit.barrier(vec(PASS + 12, HIGH - 20, 4), place * at(0, (HIGH + 20) / 2, 0))
	end
	-- The posts the Seal hangs between.
	local place, high = plan.seal.place, plan.seal.high
	for side = -1, 1, 2 do
		kit.solid(vec(6, high + 7, 9), place * at(side * (PASS / 2 + 3), (high + 7) / 2, 0), kit.darker, METAL)
		kit.trim("block", vec(7.4, 4, 10.4), place * at(side * (PASS / 2 + 3), 2, 0), kit.dark, METAL)
	end
	kit.solid(vec(PASS + 12, 5, 8), place * at(0, high + 4, 0), kit.dark, METAL)
	kit.barrier(vec(PASS + 12, HIGH - high, 4), place * at(0, (HIGH + high) / 2, 0))
end

-- A hide between four trunks, with a jump pad that leads up to it.
local function buildLookout(floor, kit, lookout)
	local spot, high = lookout.at, 13
	for x = -1, 1, 2 do
		for z = -1, 1, 2 do
			kit.solid(vec(1.4, high + 4, 1.4), at(spot + vec(x * 5, high / 2 + 1, z * 5)) * CFrame.Angles(0, x * z * 0.4, 0), BARK, WOOD)
		end
	end
	kit.solid(vec(12, 0.9, 12), at(spot + vec(0, high - 0.45, 0)), rgb(112, 92, 72), Enum.Material.WoodPlanks)
	for side = 0, 3 do
		if side ~= 2 then
			kit.trim("block", vec(11, 0.6, 0.5), at(spot) * CFrame.Angles(0, side * math.pi / 2, 0) * at(0, high + 2.6, 5.2), BARK, WOOD)
		end
	end
	kit.trim("cone", vec(17, 5, 17), at(spot + vec(0, high + 9.4, 0)), MOSS, Enum.Material.LeafyGrass)
	for x = -1, 1, 2 do
		kit.trim("block", vec(0.6, 7, 0.6), at(spot + vec(x * 5, high + 5, x * 5)), BARK, WOOD)
	end
	kit.perch(lookout.section, spot.X, high, spot.Z)
	Devices.pad(floor, kit, lookout.from, spot + vec(0, high + 0.4, 0), high + 9)
end

-- Rocks, ferns and rotten logs: only there to be looked at.
local function scatter(kit, plan, pause)
	local random = plan.random
	for index = 1, 260 do
		local x, z = random:NextNumber(-HALF + 24, HALF - 24), random:NextNumber(-HALF + 24, HALF - 24)
		local y, rock, open, away = plan.look(x, z)
		local turn = CFrame.Angles(random:NextNumber(-0.2, 0.2), random:NextNumber(0, 6.3), random:NextNumber(-0.2, 0.2))
		if away < PATH + 1 or rock > 0.25 then
			continue
		elseif index % 9 == 0 then
			local size = random:NextNumber(2.4, 7)
			kit.trim("stone", vec(size * 1.3, size, size), at(x, y + size * 0.2, z) * turn, rgb(104, 108, 102), STONE)
		elseif index % 14 == 0 and open > 0.5 then
			local thick = random:NextNumber(1.6, 2.8)
			kit.trim("octo", vec(thick, random:NextNumber(12, 22), thick), at(x, y + thick * 0.36, z) * turn * CFrame.Angles(math.pi / 2, 0, 0), BARK, WOOD)
		else
			local size = random:NextNumber(2, 4.4)
			kit.trim("cone", vec(size * 1.5, size * 0.8, size * 1.5), at(x, y + size * 0.26, z) * turn, LEAVES[random:NextInteger(1, #LEAVES)]:Lerp(Color3.new(), 0.3), Enum.Material.LeafyGrass)
		end
		if index % 60 == 0 then
			pause()
		end
	end
end

local function pickTree(random)
	local roll = random:NextNumber(0, TREES.Pine + TREES.Broad + TREES.Giant)
	for _, kind in TreeKit.ORDER do
		roll -= TREES[kind] or 0
		if TREES[kind] and roll <= 0 then
			return kind
		end
	end
	return "Pine"
end

local function plant(floor, plan, pause)
	local random, trees, level = plan.random, {}, floor.info.level
	local function add(kind, x, y, z, scale)
		table.insert(trees, {
			kind = kind, scale = scale, leaves = LEAVES[random:NextInteger(1, #LEAVES)], level = level,
			foot = at(floor.origin + vec(x, y - 0.8, z)) * CFrame.Angles(0, random:NextNumber(0, 6.3), 0),
		})
	end
	for _, spot in plan.arenaTrees do
		add("Giant", spot.X, plan.ground(spot.X, spot.Z), spot.Z, random:NextNumber(0.72, 0.9))
	end
	for column = -HALF + 12, HALF - 12, STEP do
		for row = -HALF + 12, HALF - 12, STEP do
			local x, z = column + random:NextNumber(-SPREAD, SPREAD) * STEP, row + random:NextNumber(-SPREAD, SPREAD) * STEP
			local y, rock, open, away = plan.look(x, z)
			local thick = 0.62 + noise(x / 52, z / 52, plan.seed % 59) * 0.7
			if away > PATH + 2 and (open > 0.35 or rock > 0.9) and not (rock > 0.12 and rock < 0.9) and random:NextNumber() < thick then
				local kind = pickTree(random)
				if kind == "Giant" and (open < 1 or rock > 0) then
					kind = "Pine"
				end
				add(kind, x, y, z, if kind == "Giant" then random:NextNumber(0.75, 1) else random:NextNumber(0.75, 1.3))
			end
		end
	end
	Grove.plant(floor.folder, trees, pause)
end

-- The plan ------------------------------------------------------------------------------

-- A new one for every time the floor is built.
function Forest.fresh()
	local plan = layOut(Random.new():NextInteger(1, 2 ^ 30))
	function plan.build(floor, kit, pause, when)
		local clearGround = writeGround(floor, plan, pause)
		floor.onGone = clearGround
		buildShell(kit)
		buildRidges(kit, plan, when)
		pause()
		for _, lookout in plan.lookouts do
			buildLookout(floor, kit, lookout)
		end
		for _, spot in plan.coils do
			Devices.pylon(floor, kit, spot.X, spot.Z)
		end
		for _, spot in plan.drums do
			Devices.drum(floor, kit, spot.X, spot.Z)
		end
		pause()
		scatter(kit, plan, pause)
		plant(floor, plan, pause)
	end
	return plan
end

Forest.starts = { at(0, 0, 0) } -- only until there is a plan

return Forest
