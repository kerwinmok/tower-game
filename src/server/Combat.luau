-- What each attack and dash does once it has been allowed.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Catalog = require(ReplicatedStorage.Shared.Catalog)
local Config = require(ReplicatedStorage.Shared.Config)
local CutPlane = require(ReplicatedStorage.Shared.CutPlane)
local Dashes = require(ReplicatedStorage.Shared.Dashes)
local Elements = require(ReplicatedStorage.Shared.Elements)
local Weapons = require(ReplicatedStorage.Shared.Weapons)
local Abilities = require(script.Parent.Abilities)
local Blast = require(script.Parent.Blast)
local Broadcast = require(script.Parent.Broadcast)
local Buildings = require(script.Parent.Buildings)
local Chain = require(script.Parent.Chain)
local Characters = require(script.Parent.Characters)
local Collapse = require(script.Parent.Collapse)
local Damage = require(script.Parent.Damage)
local Elemental = require(script.Parent.Elemental)
local Goals = require(script.Parent.Goals)
local Guard = require(script.Parent.Guard)
local Hits = require(script.Parent.Hits)
local Mobs = require(script.Parent.Mobs)
local Profile = require(script.Parent.Profile)
local Progression = require(script.Parent.Progression)
local Slicer = require(script.Parent.Slicer)
local Steps = require(script.Parent.Steps)
local Structure = require(script.Parent.Structure)
local Style = require(script.Parent.Style)
local Training = require(script.Parent.Training)
local Ultimates = require(script.Parent.Ultimates)
local Vitals = require(script.Parent.Vitals)

local GRACE = 0.15
local HIT_ENERGY = 2 -- returned by each basic hit that lands
local STRIKE_RADIUS = 11 -- around where the evolved blink arrives
local FLAT = Vector3.new(1, 0, 1)

local Combat = {}

local function findStructure(origin, reach)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { Workspace.Map, Workspace.Debris }
	return Workspace:Raycast(origin, reach, params)
end

-- A dash knocks a hole in each wall in its way, until one is too strong for it.
local function breakThrough(use)
	local breaks, direction = use.dash.breaks, use.direction
	local damage = Damage.toBuilding(use.player, "Fists", breaks.damage, use.name)
	for _, height in Dashes.HEIGHTS do
		-- They are a little further on their own screen, so this starts behind them.
		local from = use.root.Position + height - direction * 2
		local left = use.dash.distance + 5
		for _ = 1, breaks.walls do
			local hit = findStructure(from, direction * left)
			if not hit then
				break
			end
			local report = Structure.strike(hit.Instance, hit.Position, direction, damage, breaks.splash, use.player, "Movement")
			if #report.broken == 0 then
				break
			end
			from = hit.Position + direction * 1.2
			left -= hit.Distance + 1.2
		end
	end
end

-- step is 1 to 4 for the combo, or 0 for a heavy punch.
Abilities.define("Punch", {
	aims = true,
	prepare = function(use)
		return Steps.take(use, Weapons.Fists)
	end,
	run = function(use)
		local player, step, move, direction = use.player, use.step, use.move, use.direction
		local stats = Progression.stats(player)
		local reach = Weapons.Fists.range * stats.reach + 1
		local anim = if step == #Weapons.Fists.combo then Elements.of(Progression.element(player)).finisher else move.anim
		Broadcast.at(use.root.Position, "punch", player, anim, stats.pace)
		local push = (direction * FLAT + Vector3.yAxis * 0.1) * move.knock + Vector3.yAxis * (move.lift or 0)
		local targets = Mobs.inFront(use.origin, direction, reach, 50)
		for index = 1, math.min(#targets, 3) do
			local amount, isCrit = Damage.toMob(player, "Fists", move.damage)
			Mobs.hurt(targets[index], amount, push, player, { heavy = step == 0 or step == 4, crit = isCrit, track = "Fist" })
			Vitals.gain(player, HIT_ENERGY)
		end
		if #targets > 0 then
			Chain.add(player)
		else
			local hit = findStructure(use.origin, direction * reach)
			if hit then
				local splash = move.splash and (if Progression.isEvolved(player, "Fists") then move.evolvedSplash else move.splash)
				Structure.strike(hit.Instance, hit.Position, direction, Damage.toBuilding(player, "Fists", move.damage), splash, player, "Fist")
			end
		end
	end,
})

-- The first argument is which of the four swings it is. They take turns leaning
-- to either side, and the cut leans with them. Enemies feel every one of them, but
-- only so many a second are strong enough to cut through a building.
Abilities.define("Slash", {
	aims = true,
	prepare = function(use)
		local number = use.args[1]
		use.swing = if type(number) == "number" then Weapons.Katana.swings[number] else nil
		if not use.swing then
			return "bad"
		end
		use.number, use.side = number, if number % 2 == 1 then -1 else 1
		use.cooldown = use.swing.rest / Progression.stats(use.player).pace
		return nil
	end,
	run = function(use)
		local player, origin, direction, side = use.player, use.origin, use.direction, use.side
		local stats, swing, record = Progression.stats(player), use.swing, use.record
		record.swing = use.number
		local impactAt = Config.Slash.ImpactAt / stats.pace
		local report = { player = player, origin = origin, direction = direction, side = side, swing = use.number, pace = stats.pace }
		local owned = Progression.owned(player)
		local reach = Config.Slash.MobRange * stats.reach * (if Catalog.isEvolved(owned, "Katana") then 1.5 else 1)
		local targets = Mobs.inFront(origin, direction, reach, 55)
		for _, mob in targets do
			local amount, isCrit = Damage.toMob(player, "Katana", Config.Slash.Damage * swing.power)
			task.delay(impactAt, Mobs.hurt, mob, amount, direction * FLAT * swing.knock, player, { heavy = swing.isLast, crit = isCrit, track = "Katana" })
			Vitals.gain(player, HIT_ENERGY)
		end
		if #targets > 0 then
			Chain.add(player)
		end

		-- What the blade cuts clean through depends on Severing Slash.
		local mostFloors = Catalog.cutsFloors(owned)
		local mayCut = os.clock() > (record.cutsAt or 0)
		local function cut()
			record.cutsAt = os.clock() + Weapons.Katana.cutEvery / stats.pace * 0.9
		end
		local hit = findStructure(origin, direction * (Config.Slash.Range + 5))
		if hit then
			report.point = hit.Position
			local normal = CutPlane.normalFromAim(direction, side)
			local building = Buildings.ownerOf(hit.Instance)
			local body = Collapse.bodyOf(hit.Instance)
			if building and building.floors <= mostFloors and mayCut then
				if Slicer.canCut(building) then
					cut()
					report.cut = Slicer.cutBuilding(building, hit.Position, normal, Config.Slash.ReleaseAt, player)
				end
			elseif body then
				if mostFloors > 0 and mayCut and body.cuttable and not body.busy and body.building.cuts < Config.Slash.MaxCuts then
					cut()
					report.cut = Slicer.cutFalling(body, hit.Position, normal, player)
				elseif not body.busy then
					task.delay(impactAt, function()
						if body.root.Parent then
							Collapse.push(body, (direction + Vector3.yAxis * 0.35).Unit * Config.Slash.RubblePush)
						end
					end)
				end
			else
				local cutsWalls = Catalog.rank(owned, "Severing") > 0
				if hit.Distance < (if cutsWalls then Config.Slash.WallRange else reach) then
					local move = (if cutsWalls then Config.Slash.WallDamage else Config.Slash.Damage) * swing.power
					local splash = if cutsWalls then Config.Slash.WallSplash else nil
					task.delay(impactAt, function()
						if hit.Instance.Parent then
							Structure.strike(hit.Instance, hit.Position, direction, Damage.toBuilding(player, "Katana", move), splash, player, "Katana")
						end
					end)
				end
			end
		end
		Broadcast.at(use.root.Position, "slash", report)
	end,
})

Abilities.define("Slam", {
	run = function(use)
		use.record.leaptAt, use.record.leapFrom = os.clock(), use.root.Position.Y
		use.record.rose = false
		Chain.spend(use)
		use.record.slamPower = use.power
		Characters.makeImmune(use.player, 1)
		Guard.expect(use.player, Config.Slam.LeapHeight * 2.5)
		Broadcast.at(use.root.Position, "leap", use.player, use.root.Position)
		-- The landing only counts if they really went up.
		while use.root.Parent and os.clock() - use.record.leaptAt < 1.2 do
			if use.root.Position.Y > use.record.leapFrom + Config.Slam.LeapHeight * 0.35 then
				use.record.rose = true
				break
			end
			task.wait()
		end
	end,
})

local function shockwave(use, position, radius, damage)
	local player = use.player
	Collapse.shockwave(position, radius, Config.Slam.PushSpeed)
	Blast(player, position, radius, { damage = damage, falloff = 0.5, push = 40, lift = 30, skill = "Slam", track = "Fist" })
	Structure.strike(use.root, position + Vector3.yAxis * 2, Vector3.yAxis, Damage.toBuilding(player, "Fists", damage, "Slam"), radius * 0.45, player, "Fist")
end

Abilities.define("SlamLand", {
	prepare = function(use)
		local record = use.record
		if not record.rose or os.clock() - record.leaptAt > 5 then
			return "cooldown"
		end
		record.rose = false -- one landing per leap
		return nil
	end,
	run = function(use)
		local player = use.player
		local position = use.root.Position - Vector3.yAxis * 3
		local radius = Catalog.slamRadius(Progression.owned(player))
		local damage = Config.Slam.Damage * (use.record.slamPower or 1)
		Broadcast.at(position, "slam", player, position, radius)
		shockwave(use, position, radius, damage)
		if Progression.isEvolved(player, "Slam") then
			task.wait(Config.Slam.SecondAfter)
			Broadcast.at(position, "slam", false, position, radius * 1.4)
			shockwave(use, position, radius * 1.4, damage * 0.6)
		end
	end,
})

Abilities.define("Dash", {
	prepare = function(use)
		local data = Profile.get(use.player)
		if not data then
			return "bad"
		end
		local name = Dashes.idOf(data.dash, data.element)
		local dash = Dashes.of(name, Progression.isEvolved(use.player, name))
		local direction = use.args[1]
		if use.args[2] ~= name or not Hits.isVector(direction) or (direction * FLAT).Magnitude < 0.5 then
			return "bad"
		end
		use.dash, use.name = dash, name
		use.direction = (direction * FLAT).Unit
		use.rank = Progression.rank(use.player, name)
		use.cost = dash.energy * Progression.stats(use.player).dashCost * Catalog.dashCost(use.rank)
		use.cooldown, use.cooldownKey = dash.cooldown, "Dash " .. name
		if dash.charges == 2 and os.clock() < (use.record.readyAt[use.cooldownKey] or 0) - GRACE then
			use.cooldownKey ..= " 2"
		end
		if dash.blink then
			-- Starts from where their screen says they are, if that is believable.
			local claimed = use.args[3]
			if not Hits.isVector(claimed) or not Hits.aim(use.player, use.root, claimed, use.direction) then
				return "aim"
			end
			use.from = claimed
			use.to = Dashes.blinkTo(claimed, use.direction, dash.distance)
			if not use.to or not Hits.clear(use.root.Position, claimed) then
				return "room"
			end
		end
		return nil
	end,
	run = function(use)
		local dash, player, root = use.dash, use.player, use.root
		Characters.makeImmune(player, dash.immune)
		Training.dashed(player)
		use.record.dodge = { cost = use.cost, till = os.clock() + dash.immune + 0.1, refunds = dash.refunds }
		Broadcast.at(root.Position, "dash", player, use.name, use.direction, use.from, use.to)
		Guard.expect(player, dash.distance)
		if dash.blink then
			-- Their screen has already moved them. If they turn up anywhere they
			-- could not have reached from here, they are put where they should be.
			task.wait(0.5)
			local off = if root.Parent then ((root.Position - use.to) * FLAT).Magnitude else 0
			if off > Guard.topSpeed(player) * 0.8 + 10 and Characters.rootOf(player) == root then
				Characters.place(player, CFrame.new(use.to) * root.CFrame.Rotation)
			end
			if dash.strikes then
				Broadcast.at(use.to, "smash", use.to - Vector3.yAxis * 2.5, STRIKE_RADIUS)
				Blast(player, use.to, STRIKE_RADIUS, { damage = dash.strikes, push = 40, lift = 16 })
			end
			return
		end
		if dash.shoves then
			for _, near in Mobs.near(root.Position + use.direction * dash.distance / 2, dash.distance / 2 + 3) do
				local mob = near.mob
				local offset = (mob.root.Position - root.Position) * FLAT
				local across = offset - use.direction * offset:Dot(use.direction)
				if (dash.movesAll or (not mob.boss and mob.scale < 1.3)) and across.Magnitude < 5 and offset:Dot(use.direction) > -2 then
					local away = if across.Magnitude > 0.3 then across.Unit else use.direction:Cross(Vector3.yAxis)
					local amount, isCrit = Damage.toMob(player, "Fists", dash.shoves)
					Mobs.hurt(mob, amount, away * 46 + Vector3.yAxis * 18, player, { heavy = true, crit = isCrit })
				end
			end
		end
		if dash.breaks then
			breakThrough(use)
		end
		Elemental.dashed(use)
	end,
})

for name in { ThousandCuts = true, WorldEnder = true, RingFall = true } do
	Abilities.define(name, {
		aims = true,
		prepare = function(use)
			if (use.direction * FLAT).Magnitude < 0.05 then
				use.direction = use.root.CFrame.LookVector
			end
			return nil
		end,
		run = function(use)
			use.record.busyUntil = os.clock() + Config[name].Duration
			Vitals.setRunning(use.player, false)
			Ultimates[name](use.player, use.origin, use.direction)
		end,
	})
end

-- An attack that would have hit, had the player not been dodging.
Characters.onDodged = function(player)
	local dodge = Abilities.recordOf(player).dodge
	if not dodge or os.clock() > dodge.till then
		return -- safe for some other reason, such as an ultimate
	end
	Abilities.recordOf(player).dodge = nil -- one reward for each dash
	Style.dodge(player)
	Training.dodged(player)
	Goals.add(player, "dodge", 1)
	if dodge.refunds or Progression.special(player, "Legs") then
		Vitals.gain(player, dodge.cost)
	end
end

return Combat
