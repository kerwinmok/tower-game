--[[
	Something thrown that does not stop at the first thing it meets: it goes on through
	enemies and walls, and can knock whole buildings over. Rings and arrows both use it.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local through = require(ReplicatedStorage.Shared.Weapons).Through
local Buildings = require(script.Parent.Buildings)
local Characters = require(script.Parent.Characters)
local Damage = require(script.Parent.Damage)
local Mobs = require(script.Parent.Mobs)
local Structure = require(script.Parent.Structure)

local TOPPLE_SPEED = 26

local Line = {}

function Line.isUp(use)
	return Characters.rootOf(use.player) == use.root
end

function Line.castAtWalls(origin, reach)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { Workspace.Map, Workspace.Debris }
	return Workspace:Raycast(origin, reach, params)
end

function Line.strike(player, hit, direction, damage, splash, weapon, skill)
	if hit.Instance.Parent then
		return Structure.strike(hit.Instance, hit.Position, direction, Damage.toBuilding(player, weapon, damage, skill), splash, player, weapon)
	end
	return nil
end

-- Enemies close to a line, between two distances along it, nearest first.
local function onLine(origin, direction, from, to, width)
	local found = {}
	for _, near in Mobs.near(origin + direction * (from + to) / 2, (to - from) / 2 + width + 2) do
		local offset = near.mob.root.Position - origin
		local along = offset:Dot(direction)
		if along > from and along < to and (offset - direction * along).Magnitude < width + near.mob.scale then
			table.insert(found, { mob = near.mob, along = along })
		end
	end
	table.sort(found, function(a, b)
		return a.along < b.along
	end)
	return found
end

-- The buildings a line enters from outside, nearest first, however many holes they have.
local function onWay(origin, direction, reach)
	local found = {}
	for _, building in Buildings.all do
		local size = building.size
		local cframe = building.cframe * CFrame.new(0, size.Y / 2, 0)
		local from, along = cframe:PointToObjectSpace(origin), cframe:VectorToObjectSpace(direction)
		local enters, leaves = 0, reach
		for _, axis in { "X", "Y", "Z" } do
			local half, start, speed = size[axis] / 2, from[axis], along[axis]
			if math.abs(speed) < 1e-4 then
				if math.abs(start) > half then
					leaves = -1
				end
			else
				local one, two = (-half - start) / speed, (half - start) / speed
				enters, leaves = math.max(enters, math.min(one, two)), math.min(leaves, math.max(one, two))
			end
		end
		if enters > 0 and enters < leaves then
			table.insert(found, { building = building, distance = enters })
		end
	end
	table.sort(found, function(a, b)
		return a.distance < b.distance
	end)
	return found
end

--[[
	shot has a reach, width, speed, damage, walls (how many it goes through), splash and
	weapon, and may have wallDamage where walls take another share, topples (floors),
	most (enemies), tires (what is left of it after a wall) and skill. felt(mob, strength)
	is each enemy it goes through. knocked(building), if there is one, says whether a
	building small enough to fall does.

	Returns how far it got.
]]
function Line.shoot(use, origin, direction, shot, felt, knocked)
	local player, began = use.player, os.clock()
	local at, walls, strength, struck, count = -1, shot.walls, 1, {}, 0
	local tires = shot.tires or through.tires
	local ahead = if shot.topples then onWay(origin, direction, shot.reach) else {}
	local function arrive(distance)
		local left = distance / shot.speed - (os.clock() - began)
		if left > 0.004 then -- as good as instant otherwise
			task.wait(left)
		end
		return Line.isUp(use)
	end
	local function topple(to)
		while ahead[1] and ahead[1].distance < to do
			local building = table.remove(ahead, 1).building
			if building.floors <= shot.topples and (not knocked or knocked(building)) then
				Structure.topple(building, direction, TOPPLE_SPEED, player)
			end
		end
	end
	while at < shot.reach do
		local start = math.max(at, 0)
		local hit = Line.castAtWalls(origin + direction * start, direction * (shot.reach - start))
		local to = if hit then start + hit.Distance else shot.reach
		for _, met in onLine(origin, direction, at, to + 1, shot.width) do
			if not struck[met.mob] then
				struck[met.mob] = true
				if not arrive(met.along) then
					return met.along
				elseif not met.mob.gone then
					felt(met.mob, strength)
					count += 1
					if shot.most and count >= shot.most then
						return met.along
					end
				end
			end
		end
		if not arrive(to) then
			return to
		end
		topple(to - 1)
		if not hit then
			return to
		end
		local isGlass = hit.Instance.Material == Enum.Material.Glass
		local report = Line.strike(player, hit, direction, (shot.wallDamage or shot.damage) * strength, shot.splash, shot.weapon, shot.skill)
		if report and #report.broken == 0 then
			return to -- too strong for it
		end
		topple(to + 2)
		walls -= if isGlass then through.glass else 1
		strength *= if isGlass then 1 else tires
		if walls <= 0 then
			return to
		end
		at = to + through.gap
	end
	return shot.reach
end

return Line
