--[[
	The Spire: its outside in the city, and the floors inside it. Each floor is on a server of
	its own, which builds it when it starts and closes once everyone has left. Where players
	cannot be sent to another server, a floor is built in this one when someone enters, and
	taken down once it is empty.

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
local Travel = require(script.Parent.Travel)
local Wallet = require(script.Parent.Wallet)
local Weathering = require(script.Parent.Weathering)
local World = require(script.Parent.World)

-- A plan with fresh() is laid out anew every time its floor is built.
local PLANS = { require(script.Parent.Spire.Hangar), require(script.Parent.Spire.Foundry), require(script.Parent.Spire.Reactor), require(script.Parent.Spire.Forest) }
local SECTIONS = 3 -- before the boss
local BOSS = SECTIONS + 1
local EMPTY_FOR = 15 -- seconds before an empty floor is taken down
local MAX_ACTIVE = 4
local UNREADY = 1e9 -- armor nobody can beat
local BUILD_LIMIT = 20 -- seconds a floor may take before it counts as failed
local NEVER_CLOSER, NOT_FARTHER = 38, 110 -- studs between a new enemy and the nearest player
local SPARE = 2 -- how many more enemies there may be than a section still needs
local HELPERS = 3 -- enemies around while the Seal or the boss is what matters
local LEFT_BEHIND = 90 -- studs from everyone at which an idle enemy is taken away
local QUIET, TOO_FAR = 12, 125 -- after this long without a kill, idle ones this far away are taken away too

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
	local glow = info.glow:Lerp(Color3.new(), 0.45) -- people stand with their faces in it
	local seal = newPart("Seal", vec(wide, high, 4), CFrame.new(floor.origin) * middle, glow, NEON, floor.folder)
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
	for size, look in { [11] = { kit.dark, PAINT, 6 }, [8.6] = { glow, NEON, 6.3 }, [7.4] = { kit.darker, PAINT, 6.6 } } do
		add(vec(size, size, look[3]), CFrame.Angles(0, 0, math.pi / 4), look[1], look[2])
	end
	add(vec(1.6, 1.6, 7), CFrame.new(0, 0.8, 0) * CFrame.Angles(0, 0, math.pi / 4), glow, NEON) -- a keyhole
	add(vec(0.8, 2.6, 7), CFrame.new(0, -0.9, 0), glow, NEON)
	for _, piece in pieces do
		piece.Parent = seal
	end
	return seal
end

-- Every screen points the way there until its player has been close.
local function pointTo(floor, place)
	floor.folder:SetAttribute("Way", floor.origin + place)
end

local function setStage(floor, stage)
	floor.stage = stage
	floor.folder:SetAttribute("Stage", stage)
end

-- Enough enemies are beaten, so the Seal can be broken.
local function readySeal(floor)
	setStage(floor, "seal")
	pointTo(floor, floor.plan.seal.place.Position)
	floor.seal:SetAttribute("Armor", Levels.power(floor.info.sealLevel) * 0.95)
end

-- The way to the next section opens. The boss is what comes after the last one.
local function openSection(floor, section)
	floor.section = section
	floor.folder:SetAttribute("Section", section)
	pointTo(floor, if section == BOSS then floor.plan.arena else floor.plan.starts[section].Position)
	for _, open in floor.opens[section] or {} do
		Safe.call("Open section", open)
	end
end

local function openExit(floor)
	local nextNumber = floor.number + 1
	local isLast = Floors.list[nextNumber] == nil
	local door = Fixtures.door(floor.folder, CFrame.new(floor.origin) * floor.plan.exit, rgb(255, 220, 120))
	pointTo(floor, floor.plan.exit.Position)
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
		loot = info.loot,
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

-- A post of the open section that nobody has taken. Most enemies have to be within reach of
-- a fist, so only a third of them get one.
local function freePerch(floor, most)
	local free, taken = {}, 0
	for _, perch in floor.kit.perches do
		if perch.mob and not perch.mob.gone then
			taken += 1
		elseif perch.section == floor.section then
			table.insert(free, perch)
		end
	end
	return if taken < most // 3 then free[1] and free[random:NextInteger(1, #free)] else nil
end

local function nearestTo(floor, position)
	local nearest = math.huge
	for _, player in playersOn(floor.number) do
		local root = Characters.rootOf(player)
		if root then
			nearest = math.min(nearest, (root.Position - position).Magnitude)
		end
	end
	return nearest
end

local function isInBuilding(floor, position)
	for _, building in floor.buildings do
		if Buildings.contains(building, position + Vector3.yAxis * 3) then
			return true
		end
	end
	return false
end

-- How many enemies there should be now.
local function wanted(floor)
	if floor.stage ~= "hunt" then
		return if floor.stage == "clear" then 0 else HELPERS
	end
	local needed = math.ceil(floor.section * floor.info.kills / SECTIONS) - floor.kills
	local leftBehind = 0
	for mob in floor.mobs do
		leftBehind += if mob.section ~= floor.section then 1 else 0
	end
	return math.min(needed + SPARE + leftBehind, floor.info.alive)
end

-- Somewhere in the open section: close enough to matter, and not in anyone's face.
local function pickSpot(floor)
	local spots = floor.plan.spots[floor.section]
	local spare
	for _ = 1, 12 do
		local spot = spots[random:NextInteger(1, #spots)]
		spot += vec(random:NextNumber(-7, 7), 0, random:NextNumber(-7, 7))
		if floor.plan.ground then -- it is not flat here
			spot = vec(spot.X, floor.plan.ground(spot.X, spot.Z), spot.Z)
		end
		local position = floor.origin + spot
		local away = nearestTo(floor, position)
		if away > NEVER_CLOSER and not isInBuilding(floor, position) then
			if away < NOT_FARTHER then
				return position
			end
			spare = position
		end
	end
	return spare
end

local function onBeaten(floor)
	floor.kills += 1
	floor.lastKill = os.clock()
	floor.folder:SetAttribute("Kills", floor.kills)
	if floor.kills >= floor.info.kills then
		readySeal(floor)
		return
	end
	local section = floor.kills * SECTIONS // floor.info.kills + 1
	if section > floor.section then
		openSection(floor, section)
		Broadcast.area(floor.number, "section", floor.number, section)
	end
end

local function spawnMob(floor)
	-- Marksmen go to a post if one is free.
	local kind = pickMob(floor.info)
	local perch = if kind == "Sentinel" then freePerch(floor, wanted(floor)) else nil
	if perch and nearestTo(floor, perch.position) < NEVER_CLOSER then
		perch = nil
	end
	local position = if perch then perch.position else pickSpot(floor)
	if not position then
		return
	end
	local mob = Mobs.spawn(kind, floor.info.level + random:NextInteger(-1, 1), position, {
		stays = perch ~= nil, loot = floor.info.loot,
		onDeath = function(mob, credited)
			floor.alive -= 1
			floor.mobs[mob] = nil
			-- Only the open section counts, so there is something to do in each.
			if floor.stage == "hunt" and #credited > 0 and mob.section == floor.section then
				onBeaten(floor)
			end
		end,
	})
	if mob then
		if perch then
			perch.mob = mob
		end
		mob.section = floor.section
		floor.alive += 1
		floor.mobs[mob] = true
	end
end

-- Enemies nobody will meet again make room for new ones, so a section never runs dry.
local function recycle(floor)
	local isQuiet = os.clock() - floor.lastKill > QUIET
	for mob in table.clone(floor.mobs) do
		local reach = if mob.section ~= floor.section then LEFT_BEHIND elseif isQuiet then TOO_FAR else math.huge
		if mob.state == "idle" and nearestTo(floor, mob.root.Position) > reach then
			Mobs.remove(mob)
			floor.alive -= 1
			floor.mobs[mob] = nil
		end
	end
	if isQuiet then
		floor.lastKill = os.clock()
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
		plan = if PLANS[number].fresh then PLANS[number].fresh() else PLANS[number], buildings = {}, mobs = {}, devices = {}, opens = {}, section = 1,
		alive = 0, kills = 0, lastKill = os.clock(), emptySince = os.clock(), startedAt = os.clock(),
	}
	-- The nearest place in the sections that are open for someone who fell.
	function floor.landing(position)
		local best, nearest
		for _, landing in floor.plan.landings or {} do
			local spot = floor.origin + landing.at
			local away = ((spot - position) * vec(1, 0, 1)).Magnitude
			if landing.section <= floor.section and (not nearest or away < nearest) then
				best, nearest = spot, away
			end
		end
		return best or Tower.spawnPoint(number).Position
	end
	active[number] = floor
	folder:SetAttribute("Section", 1)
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
		openSection(floor, BOSS)
		setStage(floor, "boss")
		spawnBoss(floor)
		Broadcast.area(number, "sealBroken", number, place)
	end)
	floor.lastKill = os.clock()
	floor.ready = true
end

local function takeDown(floor)
	active[floor.number] = nil
	for _, wall in if floor.kit then floor.kit.barriers else {} do
		wall:Destroy()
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
	if floor.onGone then
		floor.onGone()
	end
end

-- Travel --------------------------------------------------------------------

-- Where to stand up on a floor: at the start of the section that was opened last.
function Tower.spawnPoint(number)
	local floor = active[number]
	local start = (if floor then floor.plan else PLANS[number]).starts[if floor then floor.section else 1]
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
	if Travel.works and number ~= World.floor then
		Travel.send(player, number)
		if Travel.works or not player.Parent then
			moving[player] = nil
			return
		end
	end
	if World.floor == 0 and (number == 0 or prepare(player, number)) then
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
		for section = floor.section + 1, SECTIONS do
			openSection(floor, section)
		end
		floor.folder:SetAttribute("Kills", floor.kills)
		readySeal(floor)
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
			-- The hangar is open to the front, so nothing may stand before it.
			local isOpen = nil
			if tier == 1 and side == 2 then
				isOpen = PLANS[1].outside(folder, face * CFrame.Angles(0, math.pi, 0), stone:Lerp(dark, tier / 14), dark)
			else
				newPart("Wall", vec(width, Floors.SPACING, 4), face * CFrame.new(0, Floors.SPACING / 2, 0), stone:Lerp(dark, tier / 14), CONCRETE, folder).CastShadow = false
			end
			if tier <= 2 then -- near enough to see what they are made of
				for column = -5, 5 do
					for row = 0, 7 do
						local middle = face * CFrame.new(column * width / 11.4, 26 + row * 48, -2.3)
						if (column * 3 + row * 5 + side) % 4 ~= 0 and not (isOpen and isOpen(column * width / 11.4, 26 + row * 48, 18, 22)) then
							newPart("Panel", vec(36, 44, 1), middle, Weathering.shade(stone:Lerp(dark, 0.22), middle.Position, 0.34), if (column + row) % 3 == 0 then Enum.Material.Limestone elseif (column + row) % 3 == 1 then CONCRETE else Enum.Material.Slate, folder).CastShadow = false
						end
					end
				end
			end
			newPart("Ledge", vec(width + 16, 12, 12), face * CFrame.new(0, Floors.SPACING - 6, -4), dark, CONCRETE, folder).CastShadow = false
			newPart("Band", vec(width * 0.82, 5, 1), face * CFrame.new(0, Floors.SPACING * 0.55, -3.2), glow, NEON, folder).CastShadow = false
			for column = -4, 4 do -- tall windows, for a sense of scale
				local y = Floors.SPACING * (0.3 + 0.5 * (column % 2))
				if column ~= 0 and math.abs(column) ~= 2 and not (isOpen and isOpen(column * width / 9.4, y, 5, 35)) then
					newPart("Window", vec(9, 70, 1), face * CFrame.new(column * width / 9.4, y, -2.9), glow:Lerp(rgb(255, 236, 200), 0.6), Enum.Material.Glass, folder).CastShadow = false
				end
			end
			for _, x in { -0.5, -0.25, 0.25, 0.5 } do
				local isCut = isOpen and math.abs(x) < 0.5
				for _, piece in if isCut then { { 0, 54 }, { 168, Floors.SPACING } } else { { 0, Floors.SPACING } } do
					newPart("Buttress", vec(14, piece[2] - piece[1], 16), face * CFrame.new(x * width, (piece[1] + piece[2]) / 2, -5), dark, CONCRETE, folder).CastShadow = false
				end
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

-- Returns once there is somewhere to stand.
function Tower.start(lobby)
	lobbyPoint = lobby
	if World.floor == 0 then
		buildOutside()
	else
		local floor = reserve(World.floor)
		if not Safe.call("Build floor", build, floor) then
			World.failed = true
		end
	end

	Players.PlayerRemoving:Connect(function(player)
		moving[player] = nil
	end)

	local function tend(number, floor)
		if #playersOn(number) > 0 then
			floor.emptySince = nil
			recycle(floor)
			if floor.alive < wanted(floor) then
				spawnMob(floor)
			end
		elseif not floor.emptySince then
			floor.emptySince = os.clock()
		elseif World.floor == 0 and os.clock() - floor.emptySince > EMPTY_FOR then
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
	Safe.loop("Devices", 0.1, function()
		for number, floor in table.clone(active) do
			if floor.ready and #playersOn(number) > 0 then
				Devices.step(floor)
			end
		end
	end)
end

return Tower
