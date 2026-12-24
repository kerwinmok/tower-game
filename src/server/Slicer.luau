-- Turns buildings into separate halves with the Cutter, and lets them fall.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local CutPlane = require(ReplicatedStorage.Shared.CutPlane)
local Buildings = require(script.Parent.Buildings)
local Collapse = require(script.Parent.Collapse)
local Cutter = require(script.Parent.Cutter)
local Safe = require(script.Parent.Safe)
local Structure = require(script.Parent.Structure)
local Structure = require(script.Parent.Structure)

local random = Random.new()

local Slicer = {}

-- Swaps the old blocks for the cut ones without a visible gap.
local function replaceParts(newParts, model, oldParts)
	for _, part in newParts do
		part.Anchored = true
		if part.Parent ~= model then
			part.Parent = model
		end
	end
	for _, part in oldParts do
		part:Destroy()
	end
end

function Slicer.canCut(building)
	return not building.busy and not building.removed and building.cuts < Config.Slash.MaxCuts
end

-- One clean cut. Returns what the players' screens need to show it, or nil.
function Slicer.cutBuilding(building, point, normal, releaseAfter, player)
	building.busy = true
	point, normal = CutPlane.fitToBuilding(point, normal, building.cframe, building.size)
	local ok, above, below, replaced = pcall(Cutter.cut, building.parts, point, normal)
	if not ok then
		building.busy = false
		error(above)
	elseif #above == 0 or #below == 0 then
		building.busy = false
		return nil
	end

	building.cuts += 1
	Buildings.touch(building, player)
	if building.cuts == 1 then
		Structure.creditFall(building, building.floors / 2)
	end
	building.parts = below
	local top = Collapse.prepare(building, above)
	replaceParts(below, building.model, replaced)
	if building.cuts >= Config.Slash.MaxCuts then
		building.model:SetAttribute("Cuttable", false)
	end

	task.delay(releaseAfter, function()
		building.busy = false
		Safe.call("Release top", Collapse.release, top, { point = point, normal = normal })
	end)
	return {
		models = { building.model, top.model },
		point = point, normal = normal,
		cframe = building.cframe * CFrame.new(0, building.size.Y / 2, 0), size = building.size,
	}
end

-- Cuts something that is already falling.
function Slicer.cutFalling(body, point, normal, player)
	local cframe, size = body.model:GetBoundingBox()
	Collapse.freeze(body)
	local velocity, spin, building = body.velocity, body.spin, body.building
	local seam = if body.onStump then body.seam else nil -- still sliding, so the lower half keeps doing so
	local above, below, replaced = Cutter.cut(Collapse.partsOf(body), point, normal)

	if #above == 0 or #below == 0 then
		Collapse.release(body, seam, velocity, spin)
		return nil
	end

	building.cuts += 1
	Buildings.touch(building, player)
	for _, part in above do
		part.Anchored = true
	end
	for _, part in below do
		part.Anchored = true
	end
	local halves = { Collapse.prepare(building, above), Collapse.prepare(building, below) }
	for _, part in replaced do
		part:Destroy()
	end
	Collapse.discard(body)

	task.delay(Config.Slash.ReleaseAt, function()
		Collapse.release(halves[1], nil, velocity + normal * 8, spin)
		Collapse.release(halves[2], seam, velocity - normal * (if seam then 0 else 8), spin)
	end)
	return { models = { halves[1].model, halves[2].model }, point = point, normal = normal, cframe = cframe, size = size }
end

--[[
	Cuts a building along several crossing planes while it still stands. Returns
	a function that lets all the pieces go at once.
]]
function Slicer.dice(building, planes, player)
	building.busy = true
	building.model:SetAttribute("Cuttable", false)
	Buildings.touch(building, player)
	if building.cuts == 0 then
		Structure.creditFall(building, building.floors)
	end
	building.cuts = math.huge

	local middle = building.cframe * CFrame.new(0, building.size.Y / 2, 0)
	local groups = { building.parts }
	local turn = random:NextNumber(0, 360)
	for index = 1, planes do
		local heading = math.rad(turn + index * 137)
		local tilt = math.rad(random:NextNumber(28, 58))
		local normal = Vector3.new(math.cos(heading) * math.sin(tilt), math.cos(tilt), math.sin(heading) * math.sin(tilt))
		local point = middle.Position + Vector3.yAxis * building.size.Y * 0.22 * (index - (planes + 1) / 2)
		local nextGroups = {}
		for _, group in groups do
			local above, below, replaced = Cutter.cut(group, point, normal)
			for _, half in { above, below } do
				replaceParts(half, building.model, {})
				if #half > 0 then
					table.insert(nextGroups, half)
				end
			end
			for _, part in replaced do
				part:Destroy()
			end
		end
		groups = nextGroups
	end

	building.parts = {}
	for _, group in groups do
		table.move(group, 1, #group, #building.parts + 1, building.parts)
	end

	return function()
		building.busy = false
		if building.removed then
			return
		end
		local base = building.cframe.Y
		local standing = {}
		for _, group in groups do
			local lowest = math.huge
			local centre = Vector3.zero
			for _, part in group do
				lowest = math.min(lowest, part.ExtentsCFrame.Y - part.ExtentsSize.Y / 2)
				centre += part.ExtentsCFrame.Position / #group
			end
			if lowest < base + 1 then
				table.move(group, 1, #group, #standing + 1, standing)
			else
				local away = (centre - middle.Position) * Vector3.new(1, 0.3, 1)
				away = if away.Magnitude > 0.5 then away.Unit else Vector3.xAxis
				local body = Collapse.prepare(building, group)
				Collapse.release(body, nil, away * random:NextNumber(9, 16), random:NextUnitVector() * 0.5)
			end
		end
		building.parts = standing
		building.columns = {}
		Structure.settle(building)
	end
end

return Slicer
