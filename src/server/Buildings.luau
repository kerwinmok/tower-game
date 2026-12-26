-- Every building: putting it up, finding it from one of its parts, removing it.

local Workspace = game:GetService("Workspace")

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BuildingStyles = require(ReplicatedStorage.Shared.BuildingStyles)
local Floors = require(ReplicatedStorage.Shared.Floors)
local Weathering = require(script.Parent.Weathering)

local Buildings = {}

Buildings.all = {}

local map = Instance.new("Folder")
map.Name = "Map"
map.Parent = Workspace
Buildings.map = map

-- Walls nobody can see. They stop bodies and blinks, but not aim.
local barriers = Instance.new("Folder")
barriers.Name = "Barriers"
barriers.Parent = Workspace

local byModel = {}
local THIN = 1.8 -- studs, both of the shorter sides together

function Buildings.newPart(name, size, cframe, color, material, parent)
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	part.Material = material
	part.Anchored = true
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = parent
	return part
end

-- group is the collision group, for one that some things can pass.
function Buildings.addBarrier(size, cframe, group)
	local wall = Buildings.newPart("Barrier", size, cframe, Color3.new(1, 1, 1), Enum.Material.SmoothPlastic, barriers)
	wall.Transparency = 1
	wall.CastShadow = false
	wall.CollisionGroup = group or "Default"
	return wall
end

-- Too thin on two sides to stand on, run into or see the shadow of.
local function isThin(size)
	return size.X + size.Y + size.Z - math.max(size.X, size.Y, size.Z) <= THIN
end

--[[
	Puts up the whole building at once, or floor by floor when given isBlocked: a
	floor waits for as long as isBlocked(building, floor) says someone is there.
]]
function Buildings.construct(building, isBlocked)
	local model = Instance.new("Model")
	model.Name = building.name or building.style.name
	model:SetAttribute("Cuttable", true)
	model:SetAttribute("Toughness", building.scale)
	model:SetAttribute("Floors", building.floors)
	model:SetAttribute("Pieces", #BuildingStyles.pieces(building.style, building.floors))
	model.Parent = building.folder

	local parts, columns = {}, {}
	local lastFloor = -1
	for _, piece in BuildingStyles.pieces(building.style, building.floors) do
		local floor = (piece.chunk - 1) // 4
		if isBlocked and floor > lastFloor then
			lastFloor = floor
			repeat
				task.wait(0.12)
				if building.removed then
					model:Destroy()
					return
				end
			until not isBlocked(building, floor)
		end
		local part = Buildings.newPart("Block", piece.size, building.cframe * CFrame.new(piece.offset), piece.color, piece.material, model)
		if piece.material ~= Enum.Material.Neon then
			part.Color = Weathering.shade(piece.color, part.Position, if piece.glass then 0.06 else 0.16)
		end
		part:SetAttribute("Chunk", piece.chunk)
		if isThin(piece.size) then -- fins, posts and lights: there are hundreds on a tower
			part.CanCollide, part.CastShadow = false, false
		end
		if piece.glass then
			part.Name, part.CastShadow = "Glass", false
			part.Transparency, part.Reflectance = 0.3, 0.14
		end
		if piece.column then
			part.Name = "Column"
			columns[piece.chunk] = true
		end
		table.insert(parts, part)
	end

	if building.model then
		byModel[building.model] = nil
	end
	byModel[model] = building
	building.model = model
	building.parts = parts
	building.columns = columns -- the ones still standing, by chunk
	building.cuts = 0
	building.lastHit = 0
	building.damaged = false
	building.busy = false
end

-- plan: style, floors, cframe (centre of the base), scale (toughness), folder, and maybe a name
function Buildings.add(plan)
	plan.size = BuildingStyles.size(plan.style, plan.floors)
	plan.area = Floors.areaAt(plan.cframe.Position)
	Buildings.construct(plan)
	table.insert(Buildings.all, plan)
	return plan
end

function Buildings.remove(building)
	building.removed = true
	byModel[building.model] = nil
	building.model:Destroy()
	table.remove(Buildings.all, table.find(Buildings.all, building))
end

function Buildings.ownerOf(part)
	return byModel[part:FindFirstAncestorOfClass("Model")]
end

-- Remembers who hit it, so they get the credit when it comes down.
function Buildings.touch(building, player)
	if not building.damaged then
		building.damaged = true
		building.model:SetAttribute("Damaged", true)
	end
	building.lastHit = os.clock()
	building.attacker = player or building.attacker
end

-- The space a building needs, with a little room around it.
function Buildings.volume(building)
	local size = building.size + Vector3.new(4, 12, 4)
	return building.cframe * CFrame.new(0, size.Y / 2, 0), size
end

function Buildings.contains(building, position)
	local cframe, size = Buildings.volume(building)
	local offset = cframe:PointToObjectSpace(position)
	return math.abs(offset.X) < size.X / 2 + 2 and math.abs(offset.Y) < size.Y / 2 + 4 and math.abs(offset.Z) < size.Z / 2 + 2
end

return Buildings
