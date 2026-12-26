--[[
	Punching things apart. A hit damages blocks of a wall until they burst, and
	whatever is no longer held up comes down.

	A floor stands on four corner columns. With three gone, everything above it
	falls. Pieces no longer touching anything solid fall too.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Economy = require(ReplicatedStorage.Shared.Economy)
local Floors = require(ReplicatedStorage.Shared.Floors)
local Levels = require(ReplicatedStorage.Shared.Levels)
local Mastery = require(ReplicatedStorage.Shared.Mastery)
local Toughness = require(ReplicatedStorage.Shared.Toughness)
local Sprawl = require(ReplicatedStorage.Shared.Sprawl)
local Broadcast = require(script.Parent.Broadcast)
local Buildings = require(script.Parent.Buildings)
local Collapse = require(script.Parent.Collapse)
local Goals = require(script.Parent.Goals)
local Progression = require(script.Parent.Progression)
local Training = require(script.Parent.Training)
local Wallet = require(script.Parent.Wallet)

local FLOOR = 12
local DECK = 8.4 -- walls above this height belong to the floor above
local TRAINING = 0.25 -- mastery from walls, compared with enemies
local MAX_SPLASH_PARTS = 70
local CELL = 8
local TIP = 1.5 -- how fast a building knocked over turns, in radians a second
local MAX_SHOWN = 24 -- broken blocks sent to the players' screens at once

local Structure = {}

local damageOf = setmetatable({}, { __mode = "k" }) -- [part] = { [block] = damage }
local handlers = setmetatable({}, { __mode = "k" }) -- [part] = called when it breaks

--[[
	For one-off things such as a floor's Seal or a tree, which carry their own toughness.
	Calls handler(player, direction, position). If that returns true, whatever it does is
	shown instead of the usual rubble.
]]
function Structure.onBreak(part, handler)
	handlers[part] = handler
end

local function keyOf(x, y, z)
	return x + y * 100 + z * 10000
end

-- Replaces a part with what is left of it once the broken blocks are gone.
local function carve(building, part, grid, broken)
	local size = part.Size / grid
	local damage = damageOf[part] or {}
	local used = table.clone(broken)

	local function isPlain(x, y, z)
		local key = keyOf(x, y, z)
		return not used[key] and not damage[key]
	end

	for x = 0, grid.X - 1 do
		for y = 0, grid.Y - 1 do
			for z = 0, grid.Z - 1 do
				local key = keyOf(x, y, z)
				if used[key] then
					continue
				end
				-- Grow undamaged blocks into the biggest boxes that fit.
				local endX, endZ = x, z
				if not damage[key] then
					while endX + 1 < grid.X and isPlain(endX + 1, y, z) do
						endX += 1
					end
					local function rowIsPlain(row)
						for column = x, endX do
							if not isPlain(column, y, row) then
								return false
							end
						end
						return true
					end
					while endZ + 1 < grid.Z and rowIsPlain(endZ + 1) do
						endZ += 1
					end
				end
				for column = x, endX do
					for row = z, endZ do
						used[keyOf(column, y, row)] = true
					end
				end

				local count = Vector3.new(endX - x + 1, 1, endZ - z + 1)
				local middle = Vector3.new(x, y, z) + count / 2 - grid / 2
				local rest = part:Clone()
				rest.Size = size * count
				rest.CFrame = part.CFrame * CFrame.new(middle * size)
				rest.Parent = part.Parent
				table.insert(building.parts, rest)
				if damage[key] then
					damageOf[rest] = { [0] = damage[key] }
				end
			end
		end
	end

	if part.Name == "Column" then
		building.columns[part:GetAttribute("Chunk")] = nil
	end
	table.remove(building.parts, table.find(building.parts, part))
	part:Destroy()
end

-- The space a part takes up, measured along the building's own axes.
local function boxOf(building, part)
	local cframe = building.cframe:ToObjectSpace(part.ExtentsCFrame)
	local half = part.ExtentsSize / 2
	local right, up, look = cframe.RightVector, cframe.UpVector, cframe.LookVector
	local reach = Vector3.new(
		math.abs(right.X) * half.X + math.abs(up.X) * half.Y + math.abs(look.X) * half.Z,
		math.abs(right.Y) * half.X + math.abs(up.Y) * half.Y + math.abs(look.Y) * half.Z,
		math.abs(right.Z) * half.X + math.abs(up.Z) * half.Y + math.abs(look.Z) * half.Z
	)
	return cframe.Position, reach
end

local function drop(building, parts, velocity, spin)
	local body = Collapse.prepare(building, parts)
	Collapse.release(body, nil, velocity, spin)
	return body
end

local function takeOut(building, wanted)
	local kept, taken = {}, {}
	for _, part in building.parts do
		table.insert(if wanted(part) then taken else kept, part)
	end
	building.parts = kept
	return taken
end

-- Pays whoever brought down this many storeys.
function Structure.creditFall(building, storeys)
	if building.attacker then
		local shards, xp = Economy.collapse(storeys, Sprawl.enemyLevel(building.cframe.Position))
		Wallet.earn(building.attacker, shards)
		Progression.addXp(building.attacker, xp)
	end
end

-- Everything above a floor comes down. Without a velocity and a spin it leans towards
-- the columns that are gone.
local function dropAbove(building, floor, velocity, spin)
	local missing, lean = 0, Vector3.zero
	for side = 1, 4 do
		if not building.columns[floor * 4 + side] then
			local x = if side <= 2 then 1 else -1
			local z = if side == 1 or side == 4 then 1 else -1
			lean += Vector3.new(x, 0, z)
			missing += 1
		end
	end
	local line = floor * FLOOR + (building.style.deck or DECK)
	local top = takeOut(building, function(part)
		local centre, reach = boxOf(building, part)
		return centre.Y - reach.Y >= line
	end)
	if #top == 0 then
		return
	end

	local direction = if lean.Magnitude > 0.1 then building.cframe:VectorToWorldSpace(lean.Unit) else Vector3.xAxis
	drop(building, top, velocity or direction * 4, spin or Vector3.yAxis:Cross(direction) * 0.45)
	building.model:SetAttribute("Cuttable", false)
	building.cuts = math.huge
	Structure.creditFall(building, building.floors - floor)
	Broadcast.at(building.cframe.Position, "buckle", building.cframe * CFrame.new(0, line, 0), building.size)
end

-- Drops every piece that no longer reaches the ground through solid neighbours.
local function dropUnsupported(building)
	-- Sorting the pieces into a coarse grid means each one is only compared with
	-- those near it.
	local boxes, cells = {}, {}
	local function eachCell(box, visit)
		local low, high = (box.centre - box.reach) / CELL, (box.centre + box.reach) / CELL
		for x = math.floor(low.X - 0.02), math.floor(high.X + 0.02) do
			for y = math.floor(low.Y - 0.02), math.floor(high.Y + 0.02) do
				for z = math.floor(low.Z - 0.02), math.floor(high.Z + 0.02) do
					visit(x + 50 + (y + 50) * 100 + (z + 50) * 10000)
				end
			end
		end
	end
	for index, part in building.parts do
		local centre, reach = boxOf(building, part)
		local box = { part = part, centre = centre, reach = reach, solid = part.Name ~= "Glass" }
		boxes[index] = box
		eachCell(box, function(key)
			local cell = cells[key]
			if cell then
				table.insert(cell, box)
			else
				cells[key] = { box }
			end
		end)
	end

	local function spread(start, visited)
		local queue, group = { start }, {}
		visited[start] = true
		while #queue > 0 do
			local box = table.remove(queue)
			table.insert(group, box.part)
			if box.solid then
				eachCell(box, function(key)
					for _, other in cells[key] or {} do
						if not visited[other] then
							local gap = (box.centre - other.centre):Abs() - box.reach - other.reach
							if gap.X < 0.15 and gap.Y < 0.15 and gap.Z < 0.15 then
								visited[other] = true
								table.insert(queue, other)
							end
						end
					end
				end)
			end
		end
		return group
	end

	local held = {}
	for _, box in boxes do
		if not held[box] and box.solid and box.centre.Y - box.reach.Y < 0.8 then
			spread(box, held)
		end
	end
	local groups = {}
	for _, box in boxes do
		if not held[box] and box.solid then
			table.insert(groups, spread(box, held))
		end
	end
	for _, box in boxes do
		if not held[box] then -- glass with nothing around it
			held[box] = true
			table.insert(groups, { box.part })
		end
	end
	if #groups == 0 then
		return
	end

	local falling = {}
	for _, group in groups do
		for _, part in group do
			falling[part] = true
		end
	end
	takeOut(building, function(part)
		return falling[part] == true
	end)
	for _, group in groups do
		if #group == 1 and group[1].Name == "Glass" then
			Broadcast.at(building.cframe.Position, "glass", group[1].ExtentsCFrame, group[1].ExtentsSize)
			group[1]:Destroy()
		else
			drop(building, group, Vector3.zero, Vector3.zero)
		end
	end
end

function Structure.settle(building)
	if building.removed then
		return
	end
	for floor = 0, building.floors - 1 do
		local standing = 0
		for side = 1, 4 do
			if building.columns[floor * 4 + side] then
				standing += 1
			end
		end
		if standing <= 1 then
			dropAbove(building, floor)
			break
		end
	end
	dropUnsupported(building)
end

-- Leaves a random few when there are too many to show.
local function showBroken(position, broken, direction)
	for index = #broken, 1, -1 do
		if broken[index].isShown then
			table.remove(broken, index)
		end
	end
	if #broken == 0 then
		return
	end
	while #broken > MAX_SHOWN do
		table.remove(broken, math.random(#broken))
	end
	Broadcast.at(position, "break", broken, direction)
end

--[[
	Knocks a whole building over, away from a blow. Returns whether it fell.

	The ground floor is blown out first. Left standing, it would hold the rest up:
	their edges fit together, and no push gets them apart.
]]
function Structure.topple(building, direction, speed, player)
	if building.busy or building.removed or not next(building.columns) then
		return false
	end
	local way = (direction * Vector3.new(1, 0, 1)).Unit
	Buildings.touch(building, player)
	local line = building.style.deck or DECK
	local broken = {}
	for _, part in takeOut(building, function(part)
		local centre, reach = boxOf(building, part)
		return centre.Y - reach.Y < line
	end) do
		if part.Name == "Column" then
			building.columns[part:GetAttribute("Chunk")] = nil
		end
		local grid = Toughness.grid(part)
		local size = part.ExtentsSize / grid
		for x = 0, grid.X - 1 do
			for y = 0, grid.Y - 1 do
				for z = 0, grid.Z - 1 do
					local middle = (Vector3.new(x, y, z) + Vector3.one / 2) * size - part.ExtentsSize / 2
					table.insert(broken, { part.ExtentsCFrame * CFrame.new(middle), size, part.Color, part.Material })
				end
			end
		end
		part:Destroy()
	end
	showBroken(building.cframe.Position + Vector3.yAxis * line / 2, broken, way)
	dropAbove(building, 0, way * speed + Vector3.yAxis * speed * 0.4, Vector3.yAxis:Cross(way) * TIP)
	table.clear(building.columns)
	return true
end

-- Damages one part. Results collect into report.
local function strikePart(part, position, damage, splash, report)
	local building = Buildings.ownerOf(part)
	local special = handlers[part]
	if not special and (not building or building.busy) then
		return
	end

	local scale = if building then building.scale else 1
	local hp, armor = Toughness.of(part, scale)
	local grid = Toughness.grid(part)
	local half = part.ExtentsSize / 2
	local cframe = part.ExtentsCFrame
	local size = part.ExtentsSize / grid
	local offset = cframe:PointToObjectSpace(position)
	local wear = damageOf[part] or {}
	damageOf[part] = wear
	local broken, anyBroken = {}, false

	local inside = (offset + half) / size
	local hitBlock = Vector3.new(
		math.clamp(math.floor(inside.X), 0, grid.X - 1),
		math.clamp(math.floor(inside.Y), 0, grid.Y - 1),
		math.clamp(math.floor(inside.Z), 0, grid.Z - 1)
	)

	local function strikeBlock(block, strength)
		local dealt = damage * strength
		if dealt <= armor then
			report.bounced = true
			return
		end
		local key = keyOf(block.X, block.Y, block.Z)
		wear[key] = (wear[key] or 0) + dealt
		if wear[key] >= hp then
			broken[key] = true
			anyBroken = true
			local middle = (block + Vector3.one / 2) * size - half
			table.insert(report.broken, { cframe * CFrame.new(middle), size, part.Color, part.Material })
			report.hp += hp
		elseif wear[key] / hp > report.wear then
			report.wear = wear[key] / hp
			report.worn = part
		end
	end

	if splash then
		for x = 0, grid.X - 1 do
			for y = 0, grid.Y - 1 do
				for z = 0, grid.Z - 1 do
					local block = Vector3.new(x, y, z)
					local low = block * size - half
					local nearest = offset:Max(low):Min(low + size)
					local distance = (nearest - offset).Magnitude
					if distance <= splash then
						strikeBlock(block, 1 - 0.5 * distance / splash)
					end
				end
			end
		end
	else
		strikeBlock(hitBlock, 1)
	end

	if not anyBroken then
		return
	end
	if special then
		handlers[part] = nil
		report.broken[#report.broken].isShown = special(report.player, report.direction, position)
	elseif part:IsA("Part") then
		carve(building, part, grid, broken)
	else
		table.remove(building.parts, table.find(building.parts, part))
		part:Destroy()
	end
	if building then
		report.buildings[building] = true
	end
end

local function strikeBody(body, part, position, damage, direction, report)
	if body.busy then
		return
	end
	local chunk = Collapse.chunkOf(body, part)
	if not chunk then
		return
	end
	local hp = Toughness.of(chunk.root, body.building.scale) * 0.7
	chunk.wear = (chunk.wear or 0) + damage
	if chunk.wear < hp then
		report.wear, report.worn = chunk.wear / hp, part
		Collapse.push(body, (direction + Vector3.yAxis * 0.3) * math.min(damage * 40 / body.root.AssemblyMass, 1) * 60)
	else
		for _, piece in chunk.parts do
			if piece.Parent then
				table.insert(report.broken, { piece.ExtentsCFrame, piece.ExtentsSize, piece.Color, piece.Material })
			end
		end
		report.hp += hp * 0.5
		Collapse.shatter(body, chunk)
	end
end

--[[
	The one way anything gets broken. damage is final, splash is optional, and
	player gets the reward, with mastery in track. Returns what happened.
]]
function Structure.strike(part, position, direction, damage, splash, player, track)
	local report = { player = player, direction = direction, broken = {}, buildings = {}, hp = 0, wear = 0, bounced = false }

	local parts = { part }
	if splash then
		local params = OverlapParams.new()
		params.FilterType = Enum.RaycastFilterType.Include
		params.FilterDescendantsInstances = { Workspace.Map, Workspace.Debris }
		params.MaxParts = MAX_SPLASH_PARTS
		parts = Workspace:GetPartBoundsInRadius(position, splash, params)
	end

	local struckBodies = {}
	for _, target in parts do
		if not target.Parent then
			continue
		end
		local body = Collapse.bodyOf(target)
		if body then
			if not struckBodies[body] then
				struckBodies[body] = true
				strikeBody(body, target, position, damage, direction, report)
			end
		else
			strikePart(target, position, damage, splash, report)
		end
	end

	for building in report.buildings do
		Buildings.touch(building, player)
		Structure.settle(building)
	end
	if player and report.hp > 0 then
		local punches = report.hp / Levels.power(Progression.level(player))
		local level = Sprawl.enemyLevel(position)
		local shards, xp = Economy.walls(punches, level)
		Wallet.earn(player, shards)
		Progression.addXp(player, xp)
		Goals.add(player, "walls", #report.broken)
		if track then
			Training.add(player, track, punches * TRAINING * Mastery.worth(Progression.level(player), level))
		end
	end

	if #report.broken > 0 then
		showBroken(position, table.clone(report.broken), direction)
	elseif report.wear > 0 then
		-- What breaks as one piece, like a tree, would leave the cracks hanging in the air.
		Broadcast.at(position, if report.worn.Name == "Trunk" then "chop" else "crack", report.worn, position, report.wear)
	elseif report.bounced and player then
		Broadcast.at(position, "bounce", position, player)
	end
	return report
end

return Structure
