--[[
	The Spire: its outside, and the maps inside it. A floor is built when someone
	enters and taken down once it is empty.

	Each floor goes through the same stages, kept as an attribute on its folder so
	every screen can show them: hunt -> seal -> boss -> clear.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BuildingStyles = require(ReplicatedStorage.Shared.BuildingStyles)
local Economy = require(ReplicatedStorage.Shared.Economy)
local Floors = require(ReplicatedStorage.Shared.Floors)
local Levels = require(ReplicatedStorage.Shared.Levels)
local Broadcast = require(script.Parent.Broadcast)
local Buildings = require(script.Parent.Buildings)
local Characters = require(script.Parent.Characters)
local Collapse = require(script.Parent.Collapse)
local Goals = require(script.Parent.Goals)
local Mobs = require(script.Parent.Mobs)
local Progression = require(script.Parent.Progression)
local Safe = require(script.Parent.Safe)
local Structure = require(script.Parent.Structure)
local Wallet = require(script.Parent.Wallet)

local SEAL_Z = -96 -- the wall between the streets and the boss
local START = Vector3.new(0, 0, 186)
local EXIT = Vector3.new(0, 0, -190)
local ARENA = Vector3.new(0, 0, -150)
local EMPTY_FOR = 15 -- seconds before an empty floor is taken down
local MAX_ACTIVE = 4
local UNREADY = 1e9 -- armor nobody can beat
local BUILD_LIMIT = 20 -- seconds a floor may take before it counts as failed

local newPart = Buildings.newPart
local rgb, vec = Color3.fromRGB, Vector3.new
local CONCRETE, METAL, NEON, SLATE = Enum.Material.Concrete, Enum.Material.Metal, Enum.Material.Neon, Enum.Material.Slate
local random = Random.new()

local Tower = {}

local active = {} -- [number] = floor

-- Layouts ------------------------------------------------------------------

local styles = BuildingStyles.styles

-- Each returns a list of { style, floors, x, z, turn } and where enemies appear.
local layouts = {
	function() -- Back Alleys: tight rows of tall brick blocks
		local plots = {}
		for row, z in { 118, 60, 2, -54 } do
			for column = -2, 2 do
				if not (row == 1 and column == 0) then
					table.insert(plots, { styles.Tenement, 2 + (row + column) % 3, column * 46 + (if row % 2 == 0 then 12 else -6), z, row * 90 })
				end
			end
		end
		return plots, { 146, 89, 31, -26, -78 }
	end,
	function() -- Lantern Market: a street of stalls with teahouses behind
		local plots = {}
		for index = 0, 5 do
			local z = 136 - index * 36
			table.insert(plots, { if index % 2 == 0 then styles.RedStall else styles.BlueStall, 1, -20, z, 90 })
			table.insert(plots, { if index % 2 == 0 then styles.BlueStall else styles.RedStall, 1, 20, z, -90 })
			if index % 2 == 0 then
				table.insert(plots, { styles.Teahouse, 2 + index % 3, -66, z - 14, 90 })
				table.insert(plots, { styles.Teahouse, 3 - index % 3 // 2, 66, z - 14, -90 })
				table.insert(plots, { styles.Shop, 2, 130, z - 8, -90 })
				table.insert(plots, { styles.Shop, 2, -130, z - 8, 90 })
			end
		end
		return plots, { 150, 100, 45, -10, -70 }
	end,
	function() -- Subway Depot: trains on tracks between offices
		local plots = {}
		for index, z in { 128, 72, 16, -40 } do
			for _, x in { -92, -30, 32, 94 } do
				if (index + x // 30) % 3 ~= 0 then
					table.insert(plots, { styles.Carriage, 1, x, z, 0 })
				end
			end
		end
		for _, z in { 100, 44, -12, -66 } do
			table.insert(plots, { styles.Depot, 2, -160, z, 90 })
			table.insert(plots, { styles.Depot, 2, 160, z, -90 })
		end
		return plots, { 150, 100, 44, -12, -70 }
	end,
}

-- Building ------------------------------------------------------------------

local function buildLamps(floor)
	for index, lane in floor.lanes do
		for column = -1, 2 do
			local at = floor.origin + vec((column - 0.5) * 84 + (if index % 2 == 0 then 26 else 0), 0, lane)
			local blocked = false
			for _, building in floor.buildings do
				blocked = blocked or Buildings.contains(building, at + Vector3.yAxis * 3)
			end
			if not blocked then
				newPart("LampPost", vec(0.8, 13, 0.8), CFrame.new(at + vec(0, 6.5, 0)), rgb(44, 46, 56), METAL, floor.folder)
				local lamp = newPart("Lamp", vec(2.4, 1.6, 2.4), CFrame.new(at + vec(0, 13.6, 0)), floor.info.glow, NEON, floor.folder)
				local light = Instance.new("PointLight")
				light.Color = floor.info.glow
				light.Range = 38
				light.Brightness = 1.4
				light.Parent = lamp
			end
		end
	end
end

local function addPrompt(part, action, object, callback)
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = action
	prompt.ObjectText = object
	prompt.HoldDuration = 0.3
	prompt.MaxActivationDistance = 14
	prompt.RequiresLineOfSight = false
	prompt.Style = Enum.ProximityPromptStyle.Custom -- drawn by the client's Hud module
	prompt.KeyboardKeyCode = Enum.KeyCode.F
	prompt.GamepadKeyCode = Enum.KeyCode.ButtonX
	local eyeLevel = Instance.new("Attachment") -- doors are tall, and their middle is off the screen up close
	eyeLevel.Position = vec(0, 4 - part.Size.Y / 2, 0)
	eyeLevel.Parent = part
	prompt.Parent = eyeLevel
	prompt.Triggered:Connect(callback)
	return prompt
end

-- A glowing doorway standing on the floor. Returns the glowing part.
local function buildDoor(folder, cframe, color)
	for _, x in { -6, 6 } do
		newPart("Post", vec(2, 14, 2.4), cframe * CFrame.new(x, 7, 0), rgb(50, 52, 62), SLATE, folder)
	end
	newPart("Lintel", vec(15, 2.4, 3), cframe * CFrame.new(0, 15.2, 0), rgb(50, 52, 62), SLATE, folder)
	local glow = newPart("Doorway", vec(10, 14, 0.6), cframe * CFrame.new(0, 7, 0), color, NEON, folder)
	glow.Transparency = 0.35
	glow.CanCollide = false
	return glow
end

local function buildShell(floor)
	local info, folder, origin = floor.info, floor.folder, floor.origin
	local size, height = Floors.SIZE, Floors.HEIGHT
	local base = CFrame.new(origin)

	newPart("Ground", vec(size, 6, size), base * CFrame.new(0, -3, 0), info.ground, SLATE, folder)
	local ceiling = newPart("Ceiling", vec(size, 4, size), base * CFrame.new(0, height + 2, 0), info.wall, CONCRETE, folder)
	ceiling.CastShadow = false
	for side = 0, 3 do
		local face = base * CFrame.Angles(0, side * math.pi / 2, 0) * CFrame.new(0, 0, -size / 2)
		newPart("Wall", vec(size, height, 4), face * CFrame.new(0, height / 2, -2), info.wall, CONCRETE, folder).CastShadow = false
		for rib = -3, 3 do
			newPart("Rib", vec(5, height, 3), face * CFrame.new(rib * 60, height / 2, 1.5), info.wall:Lerp(Color3.new(), 0.3), CONCRETE, folder).CastShadow = false
		end
		newPart("Strip", vec(size, 1.2, 0.6), face * CFrame.new(0, 34, 0.4), info.glow, NEON, folder)
	end
	for x = -1, 1 do -- light panels
		for z = -2, 2 do
			newPart("Panel", vec(50, 0.6, 8), base * CFrame.new(x * 120, height - 0.4, z * 80), info.glow:Lerp(Color3.new(1, 1, 1), 0.5), NEON, folder).CastShadow = false
		end
	end

	-- The wall in front of the boss, with the Seal in the middle of it.
	local gap = 36
	local side = (size - gap) / 2
	for _, direction in { -1, 1 } do
		newPart("Divider", vec(side, 46, 6), base * CFrame.new(direction * (gap / 2 + side / 2), 23, SEAL_Z), info.wall, CONCRETE, folder)
	end
	newPart("Divider", vec(gap, 22, 6), base * CFrame.new(0, 35, SEAL_Z), info.wall, CONCRETE, folder)
	local seal = newPart("Seal", vec(gap, 24, 4), base * CFrame.new(0, 12, SEAL_Z), info.glow, Enum.Material.ForceField, folder)
	seal:SetAttribute("HitPoints", Levels.power(info.sealLevel) * 14)
	seal:SetAttribute("Armor", UNREADY)
	floor.seal = seal
	-- Players could jump the wall from rubble, so an unseen part closes it.
	floor.lid = Buildings.addBarrier(vec(size, height - 46, 4), base * CFrame.new(0, 46 + (height - 46) / 2, SEAL_Z))

	local back = buildDoor(folder, base * CFrame.new(START + vec(0, 0, 18)), rgb(130, 190, 255))
	addPrompt(back, "Return to the lobby", "Doorway", function(player)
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
	local door = buildDoor(floor.folder, CFrame.new(floor.origin + EXIT), rgb(255, 220, 120))
	addPrompt(door, if isLast then "Return to the lobby" else "Climb to floor " .. nextNumber, "Doorway", function(player)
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
	floor.boss = Mobs.spawn(info.boss, info.bossLevel, floor.origin + ARENA, {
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

local function spawnMob(floor)
	-- In a street, out of the way of whoever is nearest the start.
	local lane = floor.lanes[random:NextInteger(1, #floor.lanes)]
	local position = floor.origin + vec(random:NextNumber(-150, 150), 0, lane)
	for _, player in playersOn(floor.number) do
		local root = Characters.rootOf(player)
		if root and (root.Position - position).Magnitude < 38 then
			return
		end
	end
	for _, building in floor.buildings do
		if Buildings.contains(building, position + Vector3.yAxis * 3) then
			return
		end
	end
	local mob = Mobs.spawn(pickMob(floor.info), floor.info.level + random:NextInteger(-1, 1), position, {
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
		buildings = {}, mobs = {}, alive = 0, kills = 0, emptySince = os.clock(), startedAt = os.clock(),
	}
	active[number] = floor
	setStage(floor, "hunt")
	Goals.choose(number, folder)
	return floor
end

local function build(floor)
	local number, info, folder = floor.number, floor.info, floor.folder
	buildShell(floor)
	folder.Parent = Buildings.map

	local plots, lanes = layouts[number]()
	floor.lanes = lanes
	for _, plot in plots do
		if active[number] ~= floor then
			return -- given up on
		end
		table.insert(floor.buildings, Buildings.add({
			style = plot[1], floors = plot[2], scale = info.scale, folder = folder,
			cframe = CFrame.new(floor.origin + vec(plot[3], 0, plot[4])) * CFrame.Angles(0, math.rad(plot[5]), 0),
		}))
		task.wait() -- a building per frame, so nobody else notices
	end

	buildLamps(floor)

	Structure.onBreak(floor.seal, function()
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
	local position = Floors.origin(number) + START + vec(random:NextNumber(-8, 8), 3.2, 0)
	return CFrame.new(position) -- faces the Seal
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

-- Outside -------------------------------------------------------------------

local function buildOutside()
	local folder = Instance.new("Folder")
	folder.Name = "Spire"
	local width = Floors.WIDTH
	local stone, dark = rgb(138, 134, 152), rgb(84, 82, 100)
	local base = CFrame.new(Floors.TOWER)

	for tier = 1, Floors.TOTAL do
		local bottom = (tier - 1) * Floors.SPACING
		local info = Floors.list[tier]
		local glow = if info then info.glow else rgb(120, 124, 150)
		for side = 0, 3 do
			local face = base * CFrame.Angles(0, side * math.pi / 2, 0) * CFrame.new(0, bottom, -width / 2)
			local wall = newPart("Wall", vec(width, Floors.SPACING, 4), face * CFrame.new(0, Floors.SPACING / 2, 0), stone:Lerp(dark, tier / 14), CONCRETE, folder)
			wall.CastShadow = false
			newPart("Ledge", vec(width + 16, 12, 12), face * CFrame.new(0, Floors.SPACING - 6, -4), dark, CONCRETE, folder).CastShadow = false
			newPart("Band", vec(width * 0.82, 5, 1), face * CFrame.new(0, Floors.SPACING * 0.55, -2.6), glow, NEON, folder).CastShadow = false
			for column = -4, 4 do -- tall windows, for a sense of scale
				if column ~= 0 and math.abs(column) ~= 2 then
					newPart("Window", vec(9, 70, 1), face * CFrame.new(column * width / 9.4, Floors.SPACING * (0.3 + 0.5 * (column % 2)), -2.2), glow:Lerp(rgb(255, 236, 200), 0.6), Enum.Material.Glass, folder).CastShadow = false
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
	newPart("GateFrame", vec(54, 50, 6), front * CFrame.new(0, 25, 0), dark, SLATE, folder)
	local gate = newPart("Gate", vec(34, 38, 1), front * CFrame.new(0, 19, 3.2), rgb(40, 96, 170), NEON, folder)
	gate.Transparency = 0.3
	gate.CanCollide = false
	local prompt = addPrompt(gate, "Choose a floor", "The Spire", function(player)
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
