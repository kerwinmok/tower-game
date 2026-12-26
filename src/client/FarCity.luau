--[[
	The Sprawl from far away. The server only puts up the buildings near somebody, so every
	screen draws a plain copy of all the others for itself: a dark core with a band around
	each floor, which looks the same from a few streets away and costs a tenth of it. A copy
	goes away as soon as the real building is there.

	Behind the walls stand towers nobody can reach, so the city never seems to end.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local BuildingStyles = require(ReplicatedStorage.Shared.BuildingStyles)
local Floors = require(ReplicatedStorage.Shared.Floors)
local Sprawl = require(ReplicatedStorage.Shared.Sprawl)

local vec, at = Vector3.new, CFrame.new
local FLOOR, COLUMN = 12, 3
local EVERY = 0.2 -- seconds between looks
local PATIENCE = 2 -- how long a building may take to arrive before its copy goes anyway
local EMPTY = 60 -- studs between the wall and the towers behind it
local PER_STEP = 5 -- buildings drawn at a time while joining
local BLACK = Color3.new()

local FarCity = {}

local folder

local function part(size, frame, color, material, parent)
	local block = Instance.new("Part")
	block.Name, block.Size, block.CFrame, block.Color, block.Material = "Far", size, frame, color, material
	block.Anchored, block.CanCollide, block.CanQuery, block.CanTouch, block.CastShadow = true, false, false, false, false
	block.Parent = parent
	return block
end

local function draw(lot, index)
	local frame, style = Sprawl.building(lot)
	local model = Instance.new("Model")
	model.Name = "Lot" .. index
	local width, depth, high = style.width, style.depth, lot.floors * FLOOR
	if style.paints then -- cargo
		for floor = 0, lot.floors - 1 do
			part(vec(width - 0.4, FLOOR, depth - 0.4), frame * at(0, (floor + 0.5) * FLOOR, 0), style.paints[(floor + style.shift) % #style.paints + 1], Enum.Material.Metal, model)
		end
		return model
	end
	local dark = style.glass:Lerp(BLACK, 0.35)
	local core = part(vec(width - 1.4, high - 1, depth - 1.4), frame * at(0, high / 2, 0), dark, Enum.Material.SmoothPlastic, model)
	core.CastShadow, core.Reflectance = true, 0.1
	for floor = 0, lot.floors - 1 do
		local band = if floor == lot.floors - 1 then 4.5 else 6
		part(vec(width - 0.3, band, depth - 0.3), frame * at(0, floor * FLOOR + 9 + band / 2, 0), style.wall, style.wallMaterial, model)
	end
	part(vec(width - 0.3, 3, depth - 0.3), frame * at(0, 1.5, 0), style.wall, style.wallMaterial, model)
	for x = -1, 1, 2 do
		for z = -1, 1, 2 do
			part(vec(COLUMN, high, COLUMN), frame * at(x * (width - COLUMN) / 2, high / 2, z * (depth - COLUMN) / 2), style.trim, style.trimMaterial, model)
		end
	end
	part(vec(width * 0.4, 4, depth * 0.3), frame * at(0, high + 2, -depth / 6), style.trim, Enum.Material.Metal, model)
	return model
end

-- Two rows of towers behind the walls on every side but the one towards the old city.
local function drawBeyond(seed)
	local random = Random.new(seed)
	local model = Instance.new("Model")
	model.Name = "Beyond"
	local count = 0
	local function tower(x, z, number, isBack)
		local zone = Sprawl.zones[number]
		local style = BuildingStyles.styles[zone.styles[1][1]]
		local wide, deep = random:NextInteger(44, 62), random:NextInteger(44, 62)
		local high = random:NextInteger(60, 110) + number * 16 + (if isBack then random:NextInteger(30, 90) else 0)
		local spot = vec(x + random:NextInteger(-8, 8), high / 2 - 2, z + random:NextInteger(-8, 8))
		part(vec(wide, high, deep), at(spot), style.wall:Lerp(BLACK, 0.12 + random:NextNumber(0, 0.14)), style.wallMaterial, model)
		if not isBack then
			for index = 1, 3 do
				part(vec(wide + 0.6, 4, deep + 0.6), at(spot + vec(0, high * (index / 4 - 0.5), 0)), style.glass:Lerp(BLACK, 0.3), Enum.Material.SmoothPlastic, model)
			end
		end
		part(vec(wide * 0.5, 9, deep * 0.5), at(spot + vec(0, high / 2 + 4, 0)), style.trim, Enum.Material.Metal, model)
		count += 1
		if count % PER_STEP == 0 then
			task.wait()
		end
	end
	local deep = Sprawl.CELL * Sprawl.DISTRICT
	for row = 0, 1 do
		for side = -1, 1, 2 do
			local x = side * (Sprawl.HALF + EMPTY / 2 + 14 + row * 84)
			for z = Sprawl.NEAR + 30, Sprawl.TO + 60, 82 do
				tower(x, z + row * 40, math.clamp((z - Sprawl.NEAR) // deep + 1, 1, #Sprawl.zones), row == 1)
			end
		end
		for x = -Sprawl.HALF + 40, Sprawl.HALF - 40, 82 do
			tower(x + row * 40, Sprawl.TO + 56 + row * 84, #Sprawl.zones, row == 1)
		end
	end
	for side = -1, 1, 2 do -- and next to the court
		for x = 105, Sprawl.HALF - 30, 82 do
			tower(side * x, Sprawl.TO - 62, #Sprawl.zones, false)
		end
	end
	model.Parent = folder
end

-- The Spire can be seen from everywhere. This stands just inside the real one, which is not
-- always there.
local function drawSpire()
	local model = Instance.new("Model")
	model.Name = "Spire"
	local wide = Floors.WIDTH - 12
	local stone, dark = Color3.fromRGB(132, 138, 148), Color3.fromRGB(66, 72, 82)
	for tier = 1, Floors.TOTAL do
		local info = Floors.list[tier]
		local middle = at(Floors.TOWER + vec(0, (tier - 0.5) * Floors.SPACING, 0))
		if tier > 1 then -- the first one is open to the front
			part(vec(wide, Floors.SPACING, wide), middle, stone:Lerp(dark, tier / 14), Enum.Material.Concrete, model)
		end
		part(vec(wide + 8, 12, wide + 8), middle * at(0, Floors.SPACING / 2 - 6, 0), dark, Enum.Material.Concrete, model)
		if info and tier > 1 then
			part(vec(wide + 4, 5, wide + 4), middle * at(0, Floors.SPACING * 0.05, 0), info.glow:Lerp(BLACK, 0.4), Enum.Material.Neon, model)
		end
	end
	part(vec(58, 256, 58), at(Floors.TOWER + vec(0, Floors.TOTAL * Floors.SPACING + 128, 0)) * CFrame.Angles(0, math.pi / 4, 0), Color3.fromRGB(255, 226, 150), Enum.Material.Neon, model)
	model.Parent = folder
end

-- Swaps the copies and the real ones.
local function watch(copies)
	local real = Workspace:WaitForChild("Map"):WaitForChild("Sprawl"):WaitForChild("Lots")
	while true do
		local now = os.clock()
		for name, copy in copies do
			local model = real:FindFirstChild(name)
			if copy.isAway and model and (model:FindFirstChildWhichIsA("BasePart") or model:GetAttribute("Damaged")) then
				continue -- nothing changed, and counting all of its parts is slow
			end
			local count = if model then #model:GetChildren() else 0
			local isThere = count > 0 or (model and model:GetAttribute("Damaged"))
			if not isThere then
				copy.since = nil
			else
				copy.since = copy.since or now
				-- Once it has gone it stays away, however little is left of the building.
				isThere = copy.isAway or count >= (model:GetAttribute("Pieces") or 0) or now - copy.since > PATIENCE
			end
			if isThere ~= copy.isAway then
				copy.isAway = isThere
				copy.model.Parent = if isThere then nil else folder
			end
		end
		task.wait(EVERY)
	end
end

function FarCity.start()
	if (Workspace:GetAttribute("Floor") or 0) ~= 0 then
		return
	end
	task.spawn(function()
		while not Workspace:GetAttribute("CitySeed") do
			task.wait(0.2)
		end
		folder = Instance.new("Folder")
		folder.Name = "FarCity"
		folder.Parent = Workspace
		local layout, copies = Sprawl.layout(), {}
		local count = 0
		for index, lot in layout.lots do
			if lot.kind == "Building" then
				local model = draw(lot, index)
				model.Parent = folder
				copies[model.Name] = { model = model, isAway = false }
				count += 1
				if count % PER_STEP == 0 then
					task.wait()
				end
			end
		end
		drawSpire()
		task.spawn(drawBeyond, layout.seed)
		watch(copies)
	end)
end

return FarCity
