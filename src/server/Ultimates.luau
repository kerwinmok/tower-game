-- The ultimates. The katana's two use the same cutting as the normal slash, on many
-- buildings at once, spread over the length of the animation. The rings break things
-- the way a slam does.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local CutPlane = require(ReplicatedStorage.Shared.CutPlane)
local Floors = require(ReplicatedStorage.Shared.Floors)
local Broadcast = require(script.Parent.Broadcast)
local Buildings = require(script.Parent.Buildings)
local Characters = require(script.Parent.Characters)
local Collapse = require(script.Parent.Collapse)
local Damage = require(script.Parent.Damage)
local Mobs = require(script.Parent.Mobs)
local Progression = require(script.Parent.Progression)
local Safe = require(script.Parent.Safe)
local Slicer = require(script.Parent.Slicer)
local Structure = require(script.Parent.Structure)
local Grove = require(script.Parent.Grove)

local FLAT = Vector3.new(1, 0, 1)
local MOST_TREES = 24 -- that one of them brings down

local Ultimates = {}

-- The numbers for this ultimate, with its evolved ones where the player has them.
local function tuningOf(player, name)
	local isEvolved = Progression.isEvolved(player, name)
	return if isEvolved then setmetatable({}, { __index = function(_, key)
		return Config[name].Evolved[key] or Config[name][key]
	end }) else Config[name], isEvolved
end

local function mapRay(origin, reach)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { Workspace.Map, Workspace.Terrain }
	return Workspace:Raycast(origin, reach, params)
end

-- Buildings in the same area that can still be cut, nearest first.
local function byDistance(position, accept)
	local area = Floors.areaAt(position)
	local found = {}
	for _, building in Buildings.all do
		local offset = (building.cframe.Position - position) * FLAT
		if building.area == area and Slicer.canCut(building) and accept(building, offset) then
			table.insert(found, { building = building, distance = offset.Magnitude })
		end
	end
	table.sort(found, function(a, b)
		return a.distance < b.distance
	end)
	return found
end

-- Nobody can be knocked out during their own ultimate, but they can reset or
-- leave. The cuts still finish then; only the final blow is called off.
local function isStillHere(player, area)
	return Characters.rootOf(player) ~= nil and player:GetAttribute("Area") == area
end

function Ultimates.ThousandCuts(player, origin, direction)
	local tuning, isEvolved = tuningOf(player, "ThousandCuts")
	local area = player:GetAttribute("Area")
	local started = os.clock()
	local hit = mapRay(origin, direction * tuning.Reach)
	local centre = if hit then hit.Position else origin + direction * tuning.Reach * 0.6
	local ground = mapRay(centre + Vector3.yAxis * 2, -Vector3.yAxis * 200)
	centre = if ground then ground.Position else centre

	Characters.makeImmune(player, tuning.Duration)
	Broadcast.at(centre, "ultimate", player, "ThousandCuts", isEvolved, centre)

	local bursts = {}
	local targets = byDistance(centre, function(building, offset)
		return offset.Magnitude < tuning.Radius + building.size.X / 3
	end)
	task.wait(tuning.StartAt)
	for index = 1, math.min(#targets, tuning.MaxBuildings) do
		local building = targets[index].building
		if Slicer.canCut(building) then
			local _, burst = Safe.call("Dice", Slicer.dice, building, tuning.Planes, player)
			table.insert(bursts, burst)
		end
		task.wait()
	end

	task.wait(math.max(tuning.BurstAt - (os.clock() - started), 0))
	for _, burst in bursts do
		Safe.call("Burst", burst)
	end
	Grove.flatten(player, centre, tuning.Radius, MOST_TREES)
	if not isStillHere(player, area) then
		return
	end
	for _, near in Mobs.near(centre, tuning.Radius, player) do
		local away = (near.mob.root.Position - centre) * FLAT
		away = if away.Magnitude > 0.5 then away.Unit else direction
		local amount, isCrit = Damage.toMob(player, "Katana", tuning.Damage, "ThousandCuts")
		Mobs.hurt(near.mob, amount, away * 40, player, { heavy = true, crit = isCrit, track = "Katana" })
	end
end

function Ultimates.WorldEnder(player, origin, direction)
	local tuning, isEvolved = tuningOf(player, "WorldEnder")
	local area = player:GetAttribute("Area")
	Characters.makeImmune(player, tuning.Duration)
	Broadcast.at(origin, "ultimate", player, "WorldEnder", isEvolved, origin, direction)
	task.wait(tuning.SwingAt)
	if not isStillHere(player, area) then
		return
	end

	local ahead = (direction * FLAT).Unit
	local function inPath(offset)
		if offset.Magnitude > tuning.Range then
			return false
		end
		return offset.Magnitude < 12 or offset.Unit:Dot(ahead) > math.cos(math.rad(tuning.HalfAngle))
	end

	local started = os.clock()
	Grove.cut(player, origin, ahead, tuning.Range * 0.7, tuning.HalfAngle, math.huge, MOST_TREES * 2)
	local targets = byDistance(origin, function(_, offset)
		return inPath(offset)
	end)
	local flatAim = (ahead + Vector3.yAxis * math.clamp(direction.Y, -0.1, 0.15)).Unit
	local normal = CutPlane.normalFromAim(flatAim, -1)
	for index = 1, math.min(#targets, tuning.MaxBuildings) do
		local target = targets[index]
		local building = target.building
		-- The tops let go one after another, nearest first.
		local release = tuning.ReleaseAt - tuning.SwingAt + target.distance / 500
		local _, cut = Safe.call(
			"World Ender cut",
			Slicer.cutBuilding,
			building,
			building.cframe.Position + Vector3.yAxis * building.size.Y * 0.5,
			normal,
			math.max(release - (os.clock() - started), 0.1),
			player
		)
		if cut then
			Broadcast.at(origin, "seam", cut, 0.25)
		end
		task.wait()
	end

	task.wait(math.max(tuning.ImpactAt - tuning.SwingAt - (os.clock() - started), 0))
	for _, near in Mobs.near(origin, tuning.Range, player) do
		if inPath((near.mob.root.Position - origin) * FLAT) then
			local amount, isCrit = Damage.toMob(player, "Katana", tuning.Damage, "WorldEnder")
			Mobs.hurt(near.mob, amount, ahead * 70, player, { heavy = true, crit = isCrit, track = "Katana" })
		end
	end
end

-- Breaks the nearest side of a building, as seen from the middle of the crater.
local function breakSide(player, centre, building, tuning)
	local offset = building.cframe.Position - centre
	local hit = mapRay(centre + Vector3.yAxis * 4, (offset * FLAT).Unit * (offset.Magnitude + 20))
	if hit then
		Structure.strike(hit.Instance, hit.Position, (offset * FLAT).Unit, Damage.toBuilding(player, "Rings", tuning.BuildingDamage, "RingFall"), tuning.Splash, player, "Rings")
	end
end

function Ultimates.RingFall(player, origin, direction)
	local tuning, isEvolved = tuningOf(player, "RingFall")
	local area = player:GetAttribute("Area")
	Characters.makeImmune(player, tuning.Duration)
	Broadcast.at(origin, "ultimate", player, "RingFall", isEvolved, origin, direction)
	task.wait(tuning.ImpactAt)
	if not isStillHere(player, area) then
		return
	end

	local ground = mapRay(origin, -Vector3.yAxis * 60)
	local centre = if ground then ground.Position else origin - Vector3.yAxis * 4.5
	Collapse.shockwave(centre, tuning.Radius, tuning.PushSpeed)
	Grove.flatten(player, centre, tuning.Radius, MOST_TREES)
	for _, near in Mobs.near(centre, tuning.Radius, player) do
		local away = (near.mob.root.Position - centre) * FLAT
		away = if away.Magnitude > 0.5 then away.Unit else direction * FLAT
		local share = 1 - 0.4 * math.max(near.distance, 0) / tuning.Radius
		local amount, isCrit = Damage.toMob(player, "Rings", tuning.Damage * share, "RingFall")
		Mobs.hurt(near.mob, amount, away * 62 + Vector3.yAxis * 38, player, { heavy = true, crit = isCrit, track = "Rings" })
	end
	local targets = byDistance(centre, function(building, offset)
		return offset.Magnitude < tuning.Radius + building.size.X / 3
	end)
	for index = 1, math.min(#targets, tuning.MaxBuildings) do
		local building = targets[index].building
		if building.floors <= tuning.Topples then
			local away = (building.cframe.Position - centre) * FLAT
			Safe.call("Ring Fall", Structure.topple, building, if away.Magnitude > 0.5 then away else direction, 34, player)
		else
			Safe.call("Ring Fall", breakSide, player, centre, building, tuning)
		end
		task.wait()
	end
end

return Ultimates
