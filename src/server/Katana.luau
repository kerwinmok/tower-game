--[[
	The katana: four quick cuts, one after another, and in its other form the World Cutting
	Slash, which goes through everything ahead. That one costs energy and has to recharge,
	and until it has, the usual cuts take its place.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Catalog = require(ReplicatedStorage.Shared.Catalog)
local Config = require(ReplicatedStorage.Shared.Config).Slash
local CutPlane = require(ReplicatedStorage.Shared.CutPlane)
local Moves = require(ReplicatedStorage.Shared.Weapons).Katana
local Abilities = require(script.Parent.Abilities)
local Broadcast = require(script.Parent.Broadcast)
local Buildings = require(script.Parent.Buildings)
local Chain = require(script.Parent.Chain)
local Collapse = require(script.Parent.Collapse)
local Damage = require(script.Parent.Damage)
local Line = require(script.Parent.Line)
local Mobs = require(script.Parent.Mobs)
local Progression = require(script.Parent.Progression)
local Slicer = require(script.Parent.Slicer)
local Vitals = require(script.Parent.Vitals)
local Grove = require(script.Parent.Grove)

local HIT_ENERGY = 2 -- returned by each basic hit that lands
local FLAT = Vector3.new(1, 0, 1)
local WAVE_SPEED = 400 -- studs a second, for the World Cutting Slash
local TIMBER = 3 -- times the damage of a cut to trees
local FEW, MANY = 3, 24 -- trees that a usual cut and the World Cutting Slash can fell

local function push(body, direction)
	if body.root.Parent then
		Collapse.push(body, (direction + Vector3.yAxis * 0.35).Unit * Config.RubblePush)
	end
end

-- The first argument is which of the four swings it is. They take turns leaning
-- to either side, and the cut leans with them.
Abilities.define("Slash", {
	aims = true,
	prepare = function(use)
		local number = use.args[1]
		use.swing = if type(number) == "number" then Moves.swings[number] else nil
		if not use.swing then
			return "bad"
		end
		use.number, use.side = number, if number % 2 == 1 then -1 else 1
		use.cooldown = use.swing.rest / Progression.stats(use.player).pace
		return nil
	end,
	run = function(use)
		local player, origin, direction, swing = use.player, use.origin, use.direction, use.swing
		local stats, owned = Progression.stats(player), Progression.owned(player)
		use.record.swing = use.number
		local impactAt = Config.ImpactAt / stats.pace
		local reach = Config.MobRange * stats.reach * (if Catalog.isEvolved(owned, "Katana") then 1.5 else 1)
		Broadcast.at(use.root.Position, "slash", {
			player = player, origin = origin, direction = direction, side = use.side, swing = use.number, pace = stats.pace, reach = reach,
		})
		local targets = Mobs.inFront(origin, direction, reach, 55, player)
		for _, mob in targets do
			local amount, isCrit = Damage.toMob(player, "Katana", Config.Damage * swing.power)
			task.delay(impactAt, Mobs.hurt, mob, amount, direction * FLAT * swing.knock, player, { heavy = swing.isLast, crit = isCrit, track = "Katana" })
			Vitals.gain(player, HIT_ENERGY)
		end
		if #targets > 0 then
			Chain.add(player)
		end

		task.delay(impactAt, Grove.cut, player, origin, direction, reach, 55, Damage.toBuilding(player, "Katana", Config.Damage * swing.power * TIMBER), FEW)
		local hit = Line.castAtWalls(origin, direction * reach)
		local body = hit and Collapse.bodyOf(hit.Instance)
		if body then
			if not body.busy then
				task.delay(impactAt, push, body, direction)
			end
		elseif hit then
			local isSharp = Catalog.rank(owned, "Severing") > 0
			task.delay(impactAt, Line.strike, player, hit, direction, (if isSharp then Config.WallDamage else Config.Damage) * swing.power, if isSharp then Config.WallSplash else nil, "Katana")
		end
	end,
})

-- Cuts a building, or a piece of one that is falling, clean in two if they can. Returns
-- the cut to show, if there is one.
local function sever(use, hit, normal)
	local player = use.player
	local mostFloors = Catalog.cutsFloors(Progression.owned(player))
	local building, body = Buildings.ownerOf(hit.Instance), Collapse.bodyOf(hit.Instance)
	if building and building.floors <= mostFloors and Slicer.canCut(building) then
		return Slicer.cutBuilding(building, hit.Position, normal, Config.ReleaseAt, player)
	elseif body and mostFloors > 0 and body.cuttable and not body.busy and body.building.cuts < Config.MaxCuts then
		return Slicer.cutFalling(body, hit.Position, normal, player)
	end
	return nil
end

-- The first argument is the side it leans to: -1 cuts "/" and 1 cuts "\".
Abilities.define("WorldCut", {
	aims = true,
	run = function(use)
		local player, root, origin, direction = use.player, use.root, use.origin, use.direction
		local stats, move = Progression.stats(player), Moves.world
		local side = if use.args[1] == 1 then 1 else -1
		Chain.spend(use)
		Chain.flow(use, move.frees / stats.pace)
		local report = { player = player, origin = origin, direction = direction, side = side, pace = stats.pace }
		local hit = Line.castAtWalls(origin, direction * (Config.Range + 5))
		if hit then
			report.point = hit.Position
			report.cut = sever(use, hit, CutPlane.normalFromAim(direction, side))
		end
		Broadcast.at(root.Position, "worldCut", report)

		task.wait(move.hitAt / stats.pace)
		if not Line.isUp(use) then
			return
		end
		local reach = move.reach * stats.reach
		local targets = Mobs.inFront(origin, direction, reach, move.angle, player)
		for index = 1, math.min(#targets, move.most) do
			local mob = targets[index]
			local away = (mob.root.Position - root.Position) * FLAT
			local amount, isCrit = Damage.toMob(player, "Katana", move.damage * use.power)
			task.delay(away.Magnitude / WAVE_SPEED, Mobs.hurt, mob, amount, (direction * FLAT).Unit * move.knock + Vector3.yAxis * move.lift, player, {
				heavy = true, crit = isCrit, track = "Katana", cracks = 2, origin = origin, direction = direction,
			})
		end
		Grove.cut(player, origin, direction, reach * 1.4, move.angle, Damage.toBuilding(player, "Katana", move.wallDamage * use.power), MANY)
		-- Whatever was not cut in two still gets a gash along the way of the blade.
		if hit and not report.cut then
			local across = direction:Cross(CutPlane.normalFromAim(direction, side)).Unit
			for _, along in { -1, 0, 1 } do
				local way = (direction + across * along * 0.14).Unit
				local wall = Line.castAtWalls(origin, way * (Config.Range + 5))
				local body = wall and Collapse.bodyOf(wall.Instance)
				if body and not body.busy then
					push(body, direction)
				elseif wall and not body then
					Line.strike(player, wall, way, move.wallDamage * use.power, move.splash, "Katana")
				end
			end
		end
	end,
})

return nil
