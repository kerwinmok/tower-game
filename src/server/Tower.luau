--[[
	The Spire: its outside, and the maps inside it. A floor is built when someone
	enters and taken down once it is empty.

	What a floor looks like, and where everything on it is, comes from its plan in
	server/Spire. Each goes through the same stages, kept as an attribute on its folder so
	every screen can show them: hunt -> seal -> boss -> clear. The hunt leads through three
	sections, and beating enough enemies in one opens the way to the next.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Economy = require(ReplicatedStorage.Shared.Economy)
local Floors = require(ReplicatedStorage.Shared.Floors)
local Levels = require(ReplicatedStorage.Shared.Levels)
local Shapes = require(ReplicatedStorage.Shared.Shapes)
local Broadcast = require(script.Parent.Broadcast)
local Buildings = require(script.Parent.Buildings)
local Characters = require(script.Parent.Characters)
local Collapse = require(script.Parent.Collapse)
local Devices = require(script.Parent.Devices)
local Fixtures = require(script.Parent.Fixtures)
local FloorKit = require(script.Parent.FloorKit)
local Goals = require(script.Parent.Goals)
local Mobs = require(script.Parent.Mobs)
local Progression = require(script.Parent.Progression)
local Safe = require(script.Parent.Safe)
local Structure = require(script.Parent.Structure)
local Wallet = require(script.Parent.Wallet)
local Weathering = require(script.Parent.Weathering)

local PLANS = { require(script.Parent.Spire.Hangar), require(script.Parent.Spire.Foundry), require(script.Parent.Spire.Reactor) }
local SECTIONS = 3 -- before the boss
local BOSS = SECTIONS + 1
local EMPTY_FOR = 15 -- seconds before an empty floor is taken down
local MAX_ACTIVE = 4
local UNREADY = 1e9 -- armor nobody can beat
local BUILD_LIMIT = 20 -- seconds a floor may take before it counts as failed

local newPart = Buildings.newPart
local rgb, vec = Color3.fromRGB, Vector3.new
local CONCRETE, METAL, NEON, PAINT = Enum.Material.Concrete, Enum.Material.Metal, Enum.Material.Neon, Enum.Material.SmoothPlastic
local random = Random.new()

local Tower = {}

local active = {} -- [number] = floor

-- Building ------------------------------------------------------------------

-- The gate in front of the boss: a sheet of light behind bars, with a lock in the middle.
-- Whatever is on it goes away with it.
local function buildSeal(floor)
	local kit, info = floor.kit, floor.info
	local place, wide, high = floor.plan.seal.place, floor.plan.seal.wide, floor.plan.seal.high
	local middle = place * CFrame.new(0, high / 2, 0)
	local seal = newPart("Seal", vec(wide, high, 4), CFrame.new(floor.origin) * middle, info.glow, NEON, floor.folder)
	seal.Transparency, seal.CastShadow = 0.72, false
	seal:SetAttribute("HitPoints", Levels.power(info.sealLevel) * 14)
	seal:SetAttribute("Armor", UNREADY)
	local pieces = {}
	local function add(size, offset, color, material)
		table.insert(pieces, kit.trim("block", size, middle * offset, color, material))
	end
	for bar = -3, 3 do
		add(vec(1.1, high, 5), CFrame.new(bar * wide / 7, 0, 0), kit.darker)
	end
	for side = -1, 1, 2 do
		add(vec(wide, 1.6, 5.6), CFrame.new(0, side * high / 3, 0), kit.dark)
	end
	for size, look in { [11] = { kit.dark, PAINT, 6 }, [8.6] = { info.glow, NEON, 6.3 }, [7.4] = { kit.darker, PAINT, 6.6 } } do
		add(vec(size, size, look[3]), CFrame.Angles(0, 0, math.pi / 4), look[1], look[2])
	end
	add(vec(1.6, 1.6, 7), CFrame.new(0, 0.8, 0) * CFrame.Angles(0, 0, math.pi / 4), info.glow, NEON) -- a keyhole
	add(vec(0.8, 2.6, 7), CFrame.new(0, -0.9, 0), info.glow, NEON)
	for _, piece in pieces do
		piece.Parent = seal
	end
	return seal
end

-- The hall itself: ground, walls, roof, and the way back out.
local function buildShell(floor)
	local info, folder, kit = floor.info, floor.folder, floor.kit
	local size, height = Floors.SIZE, Floors.HEIGHT
	local base = CFrame.new(floor.origin)

	newPart("Ground", vec(size, 6, size), base * CFrame.new(0, -3, 0), info.ground, info.skin.ground, folder)
	Weathering.ground(kit, 0, 0, size, size, info.skin.wear, floor.number or 1)
	newPart("Ceiling", vec(size, 4, size), base * CFrame.new(0, height + 2, 0), kit.darker, Enum.Material.SmoothPlastic, folder).CastShadow = false
	for line = -4, 4 do -- seams between the plates of the floor, and beams under the roof
		kit.trim("block", vec(0.5, 0.06, size), CFrame.new(line * 48, 0.02, 0), kit.dark)
		kit.trim("block", vec(size, 0.06, 0.5), CFrame.new(0, 0.02, line * 48), kit.dark)
		if line % 2 == 0 then
			kit.trim("block", vec(size, 7, 5), CFrame.new(0, height - 3.5, line * 48), kit.dark)
		end
	end

	for side = 0, 3 do
		local face = CFrame.Angles(0, side * math.pi / 2, 0) * CFrame.new(0, 0, -size / 2)
		newPart("Wall", vec(size, height, 4), base * face * CFrame.new(0, height / 2, -2), info.wall, info.skin.wall, folder).CastShadow = false
		kit.solid(vec(size, 9, 3), face * CFrame.new(0, 4.5, 1.5)).CastShadow = false
		kit.glow(vec(size, 0.5, 0.3), face * CFrame.new(0, 9.4, 2.6))
		kit.trim("rod", vec(size, 3, 3), face * CFrame.new(0, 47, 2), kit.darker)
		kit.glow(vec(size, 0.8, 0.4), face * CFrame.new(0, 51, 0.3))
		for bay = -4, 3 do
			local x = (bay + 0.5) * size / 8
			kit.trim("block", vec(36, 24, 0.8), face * CFrame.new(x, 28, 0.4), kit.dark, if bay % 2 == 0 then info.skin.wall else nil)
			kit.trim("block", vec(36, 40, 0.8), face * CFrame.new(x, 80, 0.4), kit.dark, if bay % 2 == 0 then nil else info.skin.wall)
			if bay > -4 then
				local rib = face * CFrame.new(bay * size / 8, 0, 0)
				kit.trim("block", vec(6, 44, 5), rib * CFrame.new(0, 22, 2.5), kit.darker)
				kit.trim("block", vec(4, height, 3.4), rib * CFrame.new(0, height / 2, 1.7), kit.darker)
				kit.glow(vec(0.5, 26, 0.3), rib * CFrame.new(0, 26, 5.1))
			end
		end
	end

	-- The wall in front of the boss, with the Seal in the middle of it.
	local gap = 36
	local side = (size - gap) / 2
	for _, direction in { -1, 1 } do
		kit.solid(vec(side, 46, 6), CFrame.new(direction * (gap / 2 + side / 2), 23, SEAL_Z), info.wall)
		kit.solid(vec(7, 50, 11), CFrame.new(direction * (gap / 2 + 3.5), 25, SEAL_Z), kit.darker)
		kit.glow(vec(1, 40, 0.4), CFrame.new(direction * (gap / 2 + 3.5), 24, SEAL_Z + 5.6))
		for rib = 1, 4 do
			kit.trim("block", vec(4, 46, 9), CFrame.new(direction * (gap / 2 + rib * 42), 23, SEAL_Z), kit.dark)
		end
		kit.glow(vec(side - 8, 0.6, 0.4), CFrame.new(direction * (gap / 2 + side / 2 + 4), 36, SEAL_Z + 3.1))
		kit.glow(vec(9, 1.4, 0.4), CFrame.new(direction * 4, 32, SEAL_Z + 3.3) * CFrame.Angles(0, 0, direction * math.rad(38))) -- an arrow down to it
	end
	kit.solid(vec(gap, 22, 6), CFrame.new(0, 35, SEAL_Z), info.wall)
	floor.seal = buildSeal(floor, gap)
	-- Players could jump the wall from rubble, so an unseen part closes it.
	floor.lid = Buildings.addBarrier(vec(size, height - 46, 4), base * CFrame.new(0, 46 + (height - 46) / 2, SEAL_Z))

	-- The boss's hall.
	for _, direction in { -1, 1 } do
		kit.pillar(direction * 66, -128, 9)
		kit.pillar(direction * 66, -180, 9)
		kit.grate(direction * 120, ARENA.Z - 4, 60, 40, true)
		kit.light(vec(direction * 58, 22, ARENA.Z), 58, 1.4)
	end
	kit.ring(0, ARENA.Z - 4, 40)
	kit.ring(0, ARENA.Z - 4, 26)
	kit.skylight(0, ARENA.Z - 4, 60, 44)

	local back = Fixtures.door(folder, base * CFrame.new(START + vec(0, 0, 18)), rgb(130, 190, 255))
	Fixtures.prompt(back, "Return to the lobby", "Doorway", function(player)
		Tower.send(player, 0)
	end)
end

local function setStage(floor, stage)
	floor.stage = stage
	floor.folder:SetAttribute("Stage", stage)
end

local function openExit(floor)
	local nextNumber = floor.number + 1
	local isLast = Floors.list[nextNumber] == nil
	local door = Fixtures.door(floor.folder, CFrame.new(floor.origin + EXIT), rgb(255, 220, 120))
	Fixtures.prompt(door, if isLast then "Return to the lobby" else "Climb to floor " .. nextNumber, "Doorway", function(player)
		Tower.send(player, if isLast then 0 else nextNumber)
	end)
end

local function playersOn(number)
	local found = {}
	for _, player in Players:GetPlayers() do
		if player:GetAttribute("Area") == number then
			table.insert(found, player)
		end
	end
	return found
end

local function spawnBoss(floor)
	local info = floor.info
	floor.boss = Mobs.spawn(info.boss, info.bossLevel, floor.origin + floor.plan.arena, {
		leash = false,
		title = info.bossTitle, -- set for a boss built from a normal enemy
		size = info.bossSize,
		toughness = if info.bossTitle then 3 else 1,
		onDeath = function()
			if active[floor.number] ~= floor then
				return
			end
			setStage(floor, "clear")
			openExit(floor)
			for _, player in playersOn(floor.number) do
				Characters.heal(player, 1)
				local isFirst = Progression.openFloor(player, floor.number + 1)
				local share = if isFirst then 1 else Economy.REPEAT_CLEAR
				local paid = Wallet.earn(player, info.shards * share, true)
				Progression.addXp(player, info.reward * share)
				Broadcast.to(player, "cleared", floor.number, paid, isFirst)
			end
		end,
	})
end

local function pickMob(info)
	local total = 0
	for _, weight in info.mobs do
		total += weight
	end
	local roll = random:NextNumber(0, total)
	for name, weight in info.mobs do
		roll -= weight
		if roll <= 0 then
			return name
		end
	end
	return next(info.mobs)
end

-- A post on a walkway that nobody has taken.
local function freePerch(floor)
	local free = {}
	for _, perch in floor.kit.perches do
		if not perch.mob or perch.mob.gone then
			table.insert(free, perch)
		end
	end
	return free[1] and free[random:NextInteger(1, #free)]
end

local function spawnMob(floor)
	-- Marksmen go to a post. The rest appear in a lane, away from everyone.
	local kind = pickMob(floor.info)
	local perch = if kind == "Sentinel" then freePerch(floor) else nil
	local lane = floor.lanes[random:NextInteger(1, #floor.lanes)]
	local spot = vec(random:NextNumber(-150, 150), 0, lane)
	local position = if perch then perch.position else floor.origin + spot
	for _, player in playersOn(floor.number) do
		local root = Characters.rootOf(player)
		if root and (root.Position - position).Magnitude < 38 then
			return
		end
	end
	if not perch then
		for _, block in floor.kit.blocked do
			if math.abs(spot.X - block.x) < block.radius and math.abs(spot.Z - block.z) < block.radius then
				return
			end
		end
		for _, building in floor.buildings do
			if Buildings.contains(building, position + Vector3.yAxis * 3) then
				return
			end
		end
	end
	local mob = Mobs.spawn(kind, floor.info.level + random:NextInteger(-1, 1), position, {
		stays = perch ~= nil,
		onDeath = function(mob, credited)
			floor.alive -= 1
			floor.mobs[mob] = nil
			if floor.stage == "hunt" and #credited > 0 then
				floor.kills += 1
				floor.folder:SetAttribute("Kills", floor.kills)
				if floor.kills >= floor.info.kills then
					setStage(floor, "seal")
					floor.seal:SetAttribute("Armor", Levels.power(floor.info.sealLevel) * 0.95)
				end
			end
		end,
	})
	if mob then
		if perch then
			perch.mob = mob
		end
		floor.alive += 1
		floor.mobs[mob] = true
	end
end

local function reserve(number)
	local info = Floors.list[number]
	local folder = Instance.new("Folder")
	folder.Name = "Floor" .. number
	folder:SetAttribute("Kills", 0)
	folder:SetAttribute("Needed", info.kills)
	local floor = {
		number = number, info = info, folder = folder, origin = Floors.origin(number),
		plan = PLANS[number], buildings = {}, mobs = {}, devices = {}, opens = {}, section = 1,
		alive = 0, kills = 0, lastKill = os.clock(), emptySince = os.clock(), startedAt = os.clock(),
	}
	active[number] = floor
	setStage(floor, "hunt")
	Goals.choose(number, folder)
	return floor
end

local function build(floor)
	local number, info, folder, plan = floor.number, floor.info, floor.folder, floor.plan
	Shapes.load()
	floor.kit = FloorKit.new(folder, floor.origin, info, info.height)
	folder.Parent = Buildings.map

	-- A plan calls this now and then, so nobody else on the server notices.
	local function pause()
		task.wait()
		assert(active[number] == floor, "given up on")
	end
	-- What a section adds: when(section, open) runs open() as soon as it is reached.
	local function when(section, open)
		floor.opens[section] = floor.opens[section] or {}
		table.insert(floor.opens[section], open)
	end
	plan.build(floor, floor.kit, pause, when)
	floor.seal = buildSeal(floor)

	local back = Fixtures.door(folder, CFrame.new(floor.origin) * plan.back, rgb(130, 190, 255))
	Fixtures.prompt(back, "Return to the lobby", "Doorway", function(player)
		Tower.send(player, 0)
	end)

	for _, plot in plan.plots do
		pause() -- a building per frame
		table.insert(floor.buildings, Buildings.add({
			style = plot[1], floors = plot[2], scale = info.scale, folder = folder,
			cframe = CFrame.new(floor.origin + plot[3]) * CFrame.Angles(0, math.rad(plot[4] or 0), 0),
		}))
	end

	Structure.onBreak(floor.seal, function()
		local place = floor.seal.Position
		floor.seal:Destroy()
		floor.lid:Destroy()
		setStage(floor, "boss")
		spawnBoss(floor)
		Broadcast.area(number, "sealBroken", number, floor.origin + vec(0, 12, SEAL_Z))
	end)
	floor.ready = true
end

local function takeDown(floor)
	active[floor.number] = nil
	if floor.lid then
		floor.lid:Destroy()
	end
	for _, mob in table.clone(Mobs.all) do
		if mob.area == floor.number then
			Mobs.remove(mob)
		end
	end
	for _, building in floor.buildings do
		Collapse.discardAll(building)
		Buildings.remove(building)
	end
	floor.folder:Destroy()
end

-- Travel --------------------------------------------------------------------

function Tower.spawnPoint(number)
	local floor = active[number]
	local start = PLANS[number].starts[if floor then floor.section else 1]
	return CFrame.new(Floors.origin(number)) * start * CFrame.new(random:NextNumber(-6, 6), 3.2, 0)
end

local lobbyPoint
local moving = {}

-- Gets a floor ready, building it if nobody is there. Returns nil if it can't.
local function prepare(player, number)
	local floor = active[number]
	if not floor then
		local count = 0
		for _ in active do
			count += 1
		end
		if count >= MAX_ACTIVE then
			Broadcast.to(player, "notice", "The Spire is full. Try again in a moment.")
			return nil
		end
		floor = reserve(number)
		task.spawn(function()
			if not Safe.call("Build floor", build, floor) then
				floor.failed = true
			end
		end)
	end
	while not floor.ready do
		if floor.failed or os.clock() - floor.startedAt > BUILD_LIMIT then
			if active[number] == floor then
				Safe.call("Clear floor", takeDown, floor)
			end
			Broadcast.to(player, "notice", "That floor could not be opened. Please try again.")
			return nil
		end
		task.wait()
	end
	floor.emptySince = os.clock()
	return floor
end

-- Moves a player to a floor, or to the lobby for floor 0.
function Tower.send(player, number)
	if moving[player] or not Characters.rootOf(player) then
		return
	end
	if number ~= 0 and (not Floors.list[number] or number > player:GetAttribute("Highest")) then
		return
	end
	moving[player] = true
	if number == 0 or prepare(player, number) then
		player:SetAttribute("Area", number)
		Goals.reset(player)
		if Characters.rootOf(player) then
			Characters.arrive(player, if number == 0 then lobbyPoint() else Tower.spawnPoint(number))
		end
	end
	moving[player] = nil
end

-- For tests: the waves are over, and the Seal is ready to break.
function Tower.skipWaves(number)
	local floor = active[number]
	if floor and floor.ready and floor.stage == "hunt" then
		floor.kills = floor.info.kills
		floor.folder:SetAttribute("Kills", floor.kills)
		setStage(floor, "seal")
		floor.seal:SetAttribute("Armor", 0)
		floor.seal:SetAttribute("HitPoints", 1)
	end
end

-- Outside -------------------------------------------------------------------

local function buildOutside()
	local folder = Instance.new("Folder")
	folder.Name = "Spire"
	local width = Floors.WIDTH
	local stone, dark = rgb(132, 138, 148), rgb(66, 72, 82)
	local base = CFrame.new(Floors.TOWER)

	for tier = 1, Floors.TOTAL do
		local bottom = (tier - 1) * Floors.SPACING
		local info = Floors.list[tier]
		local glow = if info then info.glow else rgb(120, 124, 150)
		for side = 0, 3 do
			local face = base * CFrame.Angles(0, side * math.pi / 2, 0) * CFrame.new(0, bottom, -width / 2)
			local wall = newPart("Wall", vec(width, Floors.SPACING, 4), face * CFrame.new(0, Floors.SPACING / 2, 0), stone:Lerp(dark, tier / 14), CONCRETE, folder)
			wall.CastShadow = false
			if tier <= 2 then -- near enough to see what they are made of
				for column = -5, 5 do
					for row = 0, 7 do
						local middle = face * CFrame.new(column * width / 11.4, 26 + row * 48, -2.3)
						if (column * 3 + row * 5 + side) % 4 ~= 0 then
							newPart("Panel", vec(36, 44, 1), middle, Weathering.shade(stone:Lerp(dark, 0.22), middle.Position, 0.34), if (column + row) % 3 == 0 then Enum.Material.Limestone elseif (column + row) % 3 == 1 then CONCRETE else Enum.Material.Slate, folder).CastShadow = false
						end
					end
				end
			end
			newPart("Ledge", vec(width + 16, 12, 12), face * CFrame.new(0, Floors.SPACING - 6, -4), dark, CONCRETE, folder).CastShadow = false
			newPart("Band", vec(width * 0.82, 5, 1), face * CFrame.new(0, Floors.SPACING * 0.55, -3.2), glow, NEON, folder).CastShadow = false
			for column = -4, 4 do -- tall windows, for a sense of scale
				if column ~= 0 and math.abs(column) ~= 2 then
					newPart("Window", vec(9, 70, 1), face * CFrame.new(column * width / 9.4, Floors.SPACING * (0.3 + 0.5 * (column % 2)), -2.9), glow:Lerp(rgb(255, 236, 200), 0.6), Enum.Material.Glass, folder).CastShadow = false
				end
			end
			for _, x in { -0.5, -0.25, 0.25, 0.5 } do
				newPart("Buttress", vec(14, Floors.SPACING, 16), face * CFrame.new(x * width, Floors.SPACING / 2, -5), dark, CONCRETE, folder).CastShadow = false
			end
		end
	end
	local top = Floors.TOTAL * Floors.SPACING
	local crown = newPart("Crown", vec(60, 260, 60), base * CFrame.new(0, top + 130, 0) * CFrame.Angles(0, math.pi / 4, 0), rgb(255, 226, 150), NEON, folder)
	crown.CastShadow = false
	folder.Parent = Buildings.map

	-- The gate, facing the lobby.
	local front = CFrame.new(Floors.TOWER + vec(0, 0, width / 2 + 4))
	local METAL, light = Enum.Material.Metal, rgb(150, 210, 255)
	newPart("GateFrame", vec(54, 50, 6), front * CFrame.new(0, 25, 0), dark:Lerp(rgb(20, 24, 30), 0.4), METAL, folder)
	newPart("GateWell", vec(34, 38, 0.6), front * CFrame.new(0, 19, 3), rgb(14, 18, 24), METAL, folder)
	for _, side in { -1, 1 } do -- stepped jambs with a line of light in the seam
		newPart("GateJamb", vec(5, 44, 5), front * CFrame.new(side * 20, 22, 4), rgb(92, 99, 109), METAL, folder)
		newPart("GateJamb", vec(4, 50, 8), front * CFrame.new(side * 25, 25, 4), dark, METAL, folder)
		newPart("GateLight", vec(0.5, 36, 0.4), front * CFrame.new(side * 17.2, 19, 6.4), light, NEON, folder).CastShadow = false
		newPart("GateBrace", vec(17, 3, 4), front * CFrame.new(side * 10, 41, 4.2) * CFrame.Angles(0, 0, side * math.rad(-14)), rgb(92, 99, 109), METAL, folder)
	end
	newPart("GateLintel", vec(54, 5, 8), front * CFrame.new(0, 47.5, 4), dark, METAL, folder)
	newPart("GateLight", vec(26, 0.5, 0.4), front * CFrame.new(0, 45, 8.2), light, NEON, folder).CastShadow = false
	-- The way in: a thin sheet of light over the dark behind it.
	local gate = newPart("Gate", vec(34, 38, 0.4), front * CFrame.new(0, 19, 3.8), rgb(110, 180, 230), Enum.Material.ForceField, folder)
	gate.Transparency = 0.2
	gate.CanCollide, gate.CastShadow = false, false
	local prompt = Fixtures.prompt(gate, "Choose a floor", "The Spire", function(player)
		Broadcast.to(player, "gate")
	end)
	prompt.MaxActivationDistance = 30
	Tower.gate = gate
end

function Tower.start(lobby)
	lobbyPoint = lobby
	buildOutside()

	Players.PlayerRemoving:Connect(function(player)
		moving[player] = nil
	end)

	local function tend(number, floor)
		if #playersOn(number) > 0 then
			floor.emptySince = nil
			if floor.alive < floor.info.alive and (floor.stage == "hunt" or floor.alive < 4) then
				spawnMob(floor)
			end
		elseif not floor.emptySince then
			floor.emptySince = os.clock()
		elseif os.clock() - floor.emptySince > EMPTY_FOR then
			takeDown(floor)
		end
	end
	Safe.loop("Tower", 0.6, function()
		for number, floor in table.clone(active) do
			if floor.ready then
				Safe.call("Floor " .. number, tend, number, floor)
			end
		end
	end)
end

return Tower
