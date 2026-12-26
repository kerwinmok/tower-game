--[[
	Enemies: chasing, attacking, getting hurt and getting knocked out.

	Each one is always in a single state:
	idle -> chase -> windup -> (lunge) -> recover -> chase, or stagger when hit.

	Shields, armor plates and weak points are explained in shared/MobTypes.
]]

local PathfindingService = game:GetService("PathfindingService")
local PhysicsService = game:GetService("PhysicsService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local AttackShape = require(ReplicatedStorage.Shared.AttackShape)
local Economy = require(ReplicatedStorage.Shared.Economy)
local Bastion = require(ReplicatedStorage.Shared.Bastion)
local Floors = require(ReplicatedStorage.Shared.Floors)
local Levels = require(ReplicatedStorage.Shared.Levels)
local MobTypes = require(ReplicatedStorage.Shared.MobTypes)
local Weapons = require(ReplicatedStorage.Shared.Weapons)
local Sprawl = require(ReplicatedStorage.Shared.Sprawl)
local Broadcast = require(script.Parent.Broadcast)
local Characters = require(script.Parent.Characters)
local Collapse = require(script.Parent.Collapse)
local Goals = require(script.Parent.Goals)
local Hits = require(script.Parent.Hits)
local Inventory = require(script.Parent.Inventory)
local MobBodies = require(script.Parent.MobBodies)
local Orbs = require(script.Parent.Orbs)
local Progression = require(script.Parent.Progression)
local Ragdoll = require(script.Parent.Ragdoll)
local Rivals = require(script.Parent.Rivals)
local Safe = require(script.Parent.Safe)
local Structure = require(script.Parent.Structure)
local Style = require(script.Parent.Style)
local Training = require(script.Parent.Training)
local Vitals = require(script.Parent.Vitals)
local Wallet = require(script.Parent.Wallet)

local NOTICE, FAR_NOTICE = 55, 100 -- marksmen see farther
local GIVE_UP = 130 -- from where it was spawned
local MAX_ATTACKERS = 3 -- at once on one player; the rest wait their turn
local THINK = 0.08
local CREDIT_TIME = 25 -- seconds an attack counts towards sharing the reward
local CREDIT_SHARE = 0.1 -- of its health someone must have taken off
local LIMP_FOR = 2.6 -- seconds a beaten enemy lies there
local PATHS_PER_SECOND = 8 -- for all enemies together
local ORB_CHANCE = 0.16
local FINISH_BELOW, FINISH_BONUS = 0.3, 1.4 -- the Executioner gloves
local HARVEST = 10 -- energy from the Soul Harvest hat
local BURN_FOR, BURN_TICKS = 3, 6 -- seconds, and how many times it hurts in that time

local BROKEN = 1.6 -- seconds an enemy reels for when its shield or armor breaks
local PIERCED_SHIELD = 0.6 -- of a hit that ignores armor gets through a shield

local MENDS = 4 -- seconds after the last hit that a training dummy is whole again

local STAGGER, HEAVY_STAGGER = 0.38, 0.8 -- seconds a hit interrupts an enemy for
local HELD = 0.45 -- how much of a push still moves a stunned enemy, so it stays in reach

local NOTICE_RISE, CHASE_RISE = 22, 46 -- studs above or below it that still count as the same level
local DROP = 9 -- studs an enemy will step down
local SHUNS = { CrackedLava = math.huge } -- what paths never lead over

local FLAT = Vector3.new(1, 0, 1)

local random = Random.new()

PhysicsService:RegisterCollisionGroup("Mob")
PhysicsService:CollisionGroupSetCollidable("Mob", "Mob", false)
PhysicsService:CollisionGroupSetCollidable("Mob", "SeamRamp", false)
PhysicsService:RegisterCollisionGroup("Window") -- keeps players in, while enemies can be knocked out
PhysicsService:CollisionGroupSetCollidable("Mob", "Window", false)

local Mobs = { all = {} }

local byModel = {}
local pathTokens = PATHS_PER_SECOND

--[[
	options: onDeath(mob, players), leash (false for bosses), stays (keeps its post, for the
	ones up on catwalks), facing (which way it looks at first), notice (from how far it sees
	someone), loot (the floor whose gear it may drop, if not the one it is on), and for a boss
	made from a normal enemy: title, size and toughness.
	Returns nil if its body could not be made.
]]
function Mobs.spawn(typeName, level, position, options)
	local kind = MobTypes[typeName]
	options = options or {}
	local ok, model = Safe.call("Enemy body", MobBodies.take, typeName)
	if not ok then
		return nil
	end
	local size = options.size or kind.scale
	if model:GetScale() ~= size then
		model:ScaleTo(size)
	end
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	humanoid.MaxHealth = kind.health * Levels.power(level) * (options.toughness or 1)
	humanoid.Health = humanoid.MaxHealth
	model.Name = typeName
	model:SetAttribute("Title", options.title or kind.name)
	model:SetAttribute("Level", level)
	model:SetAttribute("Boss", kind.boss or options.title ~= nil)
	model:SetAttribute("Role", kind.role)
	model:SetAttribute("Shield", if kind.shield then 1 else nil)
	model:SetAttribute("Plates", if kind.plates then 1 else nil)
	MobBodies.showPieces(model, "Shield", true)
	MobBodies.showPieces(model, "Plate", true)
	local turn = if options.facing then CFrame.lookAlong(Vector3.zero, options.facing) else CFrame.Angles(0, random:NextNumber(0, 6), 0)
	model:PivotTo(CFrame.new(position + Vector3.yAxis * 3 * size) * turn)
	MobBodies.wake(model)
	model.HumanoidRootPart.Anchored = kind.dummy == true

	local mob = {
		type = typeName, kind = kind, level = level,
		model = model, humanoid = humanoid, root = model.HumanoidRootPart,
		scale = size, grow = size / kind.scale,
		boss = model:GetAttribute("Boss"), home = position, area = Floors.areaAt(position), options = options,
		state = "idle", untilTime = 0, nextWander = 0, nextThink = 0, lastThink = os.clock(),
		readyAt = {}, attackers = {},
		shield = if kind.shield then humanoid.MaxHealth * kind.shield.health else 0,
		plates = if kind.plates then humanoid.MaxHealth * kind.plates.health else 0,
		lastSpot = position, stuckFor = 0,
	}
	for index in kind.attacks do
		mob.readyAt[index] = os.clock() + random:NextNumber(0.4, 1.4)
	end
	byModel[model] = mob
	table.insert(Mobs.all, mob)
	return mob
end

local function forget(mob)
	byModel[mob.model] = nil
	mob.model:SetAttribute("Burning", nil)
	mob.model:SetAttribute("Stunned", nil)
	mob.model:SetAttribute("Shield", nil)
	mob.model:SetAttribute("Plates", nil)
	local index = table.find(Mobs.all, mob)
	if index then
		table.remove(Mobs.all, index)
	end
	mob.gone = true
end

function Mobs.remove(mob)
	if not mob.gone then
		forget(mob)
		MobBodies.park(mob.type, mob.model)
	end
end

function Mobs.of(part)
	local model = part:FindFirstAncestorOfClass("Model")
	return model and byModel[model]
end

-- Living enemies within reach in the same area, nearest first. With a player, that includes
-- the other players they can fight.
function Mobs.near(position, reach, player)
	local area = Floors.areaAt(position)
	local found = {}
	for _, mob in Mobs.all do
		if mob.area == area then
			local distance = (mob.root.Position - position).Magnitude - mob.scale * 1.2
			if distance <= reach then
				table.insert(found, { mob = mob, distance = distance })
			end
		end
	end
	if player and area == 0 then
		Rivals.near(position, reach, player, found)
	end
	table.sort(found, function(a, b)
		return a.distance < b.distance
	end)
	return found
end

-- Enemies in front of someone and not behind a wall, nearest first.
function Mobs.inFront(origin, direction, reach, angle, player)
	local found = {}
	for _, near in Mobs.near(origin, reach, player) do
		if Hits.isAhead(origin, direction, near.mob.root.Position, angle) and Hits.reaches(origin, near.mob.root, near.mob.scale) then
			table.insert(found, near.mob)
		end
	end
	return found
end

-- To everyone who could see it.
local function tell(mob, kind, ...)
	Broadcast.at(mob.root.Position, kind, ...)
end

local function animate(mob, name, speed)
	tell(mob, "animate", mob.model, name, speed)
end

-- by is whoever landed the last hit, and isHeavy whether it was a heavy one.
local function knockOut(mob, knock, by, isHeavy)
	forget(mob)
	local position = mob.root.Position
	if by then
		Goals.reach(by, "streak", Style.knockOut(by))
		if isHeavy then
			Goals.add(by, "heavy", 1)
		end
		if Progression.special(by, "Hat") then
			Vitals.gain(by, HARVEST)
		end
		Characters.heal(by, Progression.stats(by).leech)
	end

	local credited = {}
	for player, work in mob.attackers do
		local isFair = work.damage >= mob.humanoid.MaxHealth * CREDIT_SHARE
		if player.Parent == Players and isFair and os.clock() - work.at < CREDIT_TIME then
			table.insert(credited, player)
			local shards, xp = Economy.kill(mob.kind.worth, mob.level)
			local stats = Progression.stats(player)
			local paid = Wallet.earn(player, shards * (1 + stats.fortune), true)
			Broadcast.to(player, "shards", position, paid)
			Progression.addXp(player, xp * (1 + stats.wisdom))
			Inventory.drop(player, mob.options.loot or mob.area, mob.boss, position)
			if mob.boss and random:NextNumber() < Economy.rollChance(mob.area) then
				Progression.giveRolls(player, 1)
			end
		end
	end

	tell(mob, "knockout", mob.model, position, LIMP_FOR)
	mob.humanoid.Health = 0
	Ragdoll.set(mob.model, true)
	mob.root.AssemblyLinearVelocity = knock * 1.5 + Vector3.yAxis * 22
	mob.root.AssemblyAngularVelocity = random:NextUnitVector() * 9
	task.delay(LIMP_FOR, Safe.call, "Park enemy", MobBodies.park, mob.type, mob.model)
	if #credited > 0 and random:NextNumber() < ORB_CHANCE then
		Orbs.drop(position)
	end
	if mob.options.onDeath then
		task.spawn(Safe.call, "Enemy beaten", mob.options.onDeath, mob, credited)
	end
end

-- Sets an enemy on fire. More fire adds to what is left to burn.
local function ignite(mob, damage, player, track)
	mob.burn = mob.burn or { left = 0, at = os.clock() + BURN_FOR / BURN_TICKS }
	mob.burn.left += damage
	mob.burn.ticks, mob.burn.by, mob.burn.track = BURN_TICKS, player, track
	mob.model:SetAttribute("Burning", true)
end

local function smoulder(mob, now)
	local burn = mob.burn
	if now < burn.at then
		return
	end
	local share = burn.left / burn.ticks
	burn.left -= share
	burn.ticks -= 1
	burn.at += BURN_FOR / BURN_TICKS
	if burn.ticks <= 0 then
		mob.burn = nil
		mob.model:SetAttribute("Burning", nil)
	end
	local by = if burn.by.Parent then burn.by else nil
	Mobs.hurt(mob, share, nil, by, { isBurn = true, track = burn.track })
end

local function isStunned(mob)
	return mob.stunnedUntil ~= nil and os.clock() < mob.stunnedUntil
end

-- Whether an enemy can stand at a point next to it. Only floors have edges to fall off.
local standable

local function isGround(mob, position)
	if mob.area == 0 then
		return true
	end
	if not standable then
		standable = RaycastParams.new()
		standable.FilterType = Enum.RaycastFilterType.Include
		standable.FilterDescendantsInstances = { Workspace.Map, Workspace.Terrain }
		standable.RespectCanCollide = true
	end
	local hit = Workspace:Raycast(position, Vector3.yAxis * -(3 * mob.scale + DROP), standable)
	return hit ~= nil and hit.Material ~= Enum.Material.CrackedLava
end

-- The same, for the way it is about to walk.
local function canStep(mob, way)
	local flat = way * FLAT
	return flat.Magnitude < 0.05 or isGround(mob, mob.root.Position + flat.Unit * (2.5 + 1.5 * mob.scale))
end

-- Interrupts whatever an enemy is doing. A shorter stagger never ends a longer one.
local function stagger(mob, seconds)
	local ends = os.clock() + seconds
	mob.untilTime = if mob.state == "stagger" then math.max(mob.untilTime, ends) else ends
	mob.state = "stagger"
	mob.nextThink = 0
	mob.humanoid:Move(Vector3.zero) -- or it would keep walking to where it was going
	if not isStunned(mob) then
		animate(mob, nil)
	end
end

Mobs.stagger = stagger

local function stun(mob, seconds)
	local now = os.clock()
	if mob.boss then
		if now < (mob.steadyUntil or 0) then
			return
		end
		mob.steadyUntil = now + Weapons.Stun.bossEvery
		seconds *= Weapons.Stun.bossShare
	end
	mob.stunnedUntil = now + seconds
	stagger(mob, seconds)
	animate(mob, "Stunned", 1 / seconds)
	mob.model:SetAttribute("Stunned", Workspace:GetServerTimeNow() + seconds) -- until when, for every screen
end

-- Where a hit came from and which way it went. Whoever fights up close does not say.
local function wayOf(mob, player, how)
	if how.direction then
		return how.origin or mob.root.Position - how.direction * 4, how.direction, true
	end
	local root = player and Characters.rootOf(player)
	local offset = if root then mob.root.Position - root.Position else mob.root.CFrame.LookVector
	return if root then root.Position else mob.root.Position - offset, if offset.Magnitude > 0.1 then offset.Unit else Vector3.zAxis, false
end

-- Whether a hit finds the weak point: from the side it faces, and close enough if aimed.
local function findsWeak(mob, origin, direction, isAimed)
	local weak = mob.kind.weak
	local limb = weak and mob.model:FindFirstChild(weak.limb)
	if not limb or limb.CFrame:VectorToWorldSpace(weak.out):Dot(direction) > -0.3 then
		return false
	elseif not isAimed then
		return weak.fromBehind == true
	end
	local offset = limb.CFrame:PointToWorldSpace(weak.at * mob.scale) - origin
	return (offset - direction * offset:Dot(direction)).Magnitude < weak.size * mob.scale
end

local function breakOff(mob, name)
	mob.model:SetAttribute(if name == "Shield" then "Shield" else "Plates", nil)
	MobBodies.showPieces(mob.model, name, false)
	tell(mob, "broken", mob.model, name)
	stagger(mob, BROKEN)
end

-- What a shield and armor leave of a hit, and what to say about it on screen.
local function guard(mob, damage, player, how, cracks)
	local origin, direction, isAimed = wayOf(mob, player, how)
	local kind, note = mob.kind, nil
	if findsWeak(mob, origin, direction, isAimed) then
		damage *= Weapons.Weak * (how.weak or 1)
		note = "weak"
	end
	local isFacing = -mob.root.CFrame.LookVector:Dot(direction) > math.cos(math.rad(if kind.shield then kind.shield.arc / 2 else 0))
	if mob.shield > 0 and isFacing and not isStunned(mob) then
		mob.shield -= damage * cracks
		damage *= if how.piercing then PIERCED_SHIELD else Weapons.ShieldLeak
		note = "blocked"
		if mob.shield <= 0 then
			breakOff(mob, "Shield")
			note = "broke"
		else
			mob.model:SetAttribute("Shield", mob.shield / (mob.humanoid.MaxHealth * kind.shield.health))
		end
	elseif mob.plates > 0 and not how.piercing and note ~= "weak" then
		mob.plates -= damage * cracks
		damage *= 1 - kind.plates.cut
		note = "armor"
		if mob.plates <= 0 then
			breakOff(mob, "Plate")
			note = "broke"
		else
			mob.model:SetAttribute("Plates", mob.plates / (mob.humanoid.MaxHealth * kind.plates.health))
		end
	end
	return damage, note
end

-- A training dummy is as tough as an enemy of the level of whoever hits it.
local function match(mob, level)
	if mob.level ~= level then
		mob.level = level
		mob.humanoid.MaxHealth = mob.kind.health * Levels.power(level)
		mob.humanoid.Health = mob.humanoid.MaxHealth
		mob.plates = if mob.kind.plates then mob.humanoid.MaxHealth * mob.kind.plates.health else 0
	end
end

--[[
	how: heavy (staggers for longer), stun (seconds it cannot do anything), ignites
	(sets off what is left to burn, this much harder), crit, track (the mastery this hit
	trains), isBurn (only hurts), and isPlain (not a hit of the player's own, so their
	element has no part in it).

	Against protection: piercing (ignores armor), cracks (times the damage to shields and
	armor), stagger (seconds, whoever it is), weak (times the damage to a weak point), and
	origin and direction for anything that was aimed.
]]
function Mobs.hurt(mob, damage, knock, player, how)
	if mob.rival then
		Rivals.hurt(mob, damage, knock, player, how)
		return
	elseif mob.gone then
		return
	end
	how = how or {}
	knock = knock or Vector3.zero
	if mob.kind.dummy and player and not mob.mendAt then
		match(mob, Progression.level(player))
	end
	local most = mob.humanoid.MaxHealth
	local cracks, staggers = how.cracks or 1, nil
	if player and not how.isPlain and not how.isBurn then
		local stats = Progression.stats(player)
		cracks, staggers = cracks * stats.cracks, stats.staggers
		if how.heavy then
			Progression.plate(player)
		end
		knock *= stats.knock
		local left = if how.ignites and mob.burn then mob.burn.left * how.ignites else 0
		if left > 0 then
			mob.burn = nil
			mob.model:SetAttribute("Burning", nil)
		end
		if stats.burn > 0 then
			ignite(mob, damage * stats.burn, player, how.track)
		end
		damage += left
	end
	local note
	if not how.isBurn then
		damage, note = guard(mob, damage, player, how, cracks)
		if note == "blocked" then
			knock *= if staggers then 0.5 else 0.15
		end
	end
	if player then
		if mob.humanoid.Health < most * FINISH_BELOW and Progression.special(player, "Gloves") then
			damage *= FINISH_BONUS
		end
		if how.track and not mob.kind.dummy then
			local share = math.min(damage, mob.humanoid.Health) / most
			Training.hit(player, how.track, share * mob.kind.health * (mob.options.toughness or 1), mob.level)
		end
		if not how.isBurn then
			Goals.reach(player, "combo", Style.hit(player))
		end
		local work = mob.attackers[player] or { damage = 0 }
		work.damage += math.min(damage, mob.humanoid.Health)
		work.at = os.clock()
		mob.attackers[player] = work
		mob.target = mob.target or player
	end
	local left = mob.humanoid.Health - damage
	if mob.kind.dummy then
		mob.mendAt = os.clock() + MENDS
		left = if left <= 0 then most else left -- it never goes down
	end
	mob.humanoid.Health = math.max(left, 0)
	tell(mob, "hurt", mob.model, damage, knock, how.crit, player, how.isBurn, note)
	if mob.humanoid.Health <= 0 then
		knockOut(mob, knock, player, how.heavy)
		return
	elseif how.isBurn then
		return
	end

	if mob.boss then
		mob.root.AssemblyLinearVelocity += knock * 0.12
	else
		mob.root.AssemblyLinearVelocity = knock / mob.scale * (if isStunned(mob) and not how.heavy then HELD else 1)
		if how.stagger then
			stagger(mob, how.stagger)
		elseif note ~= "blocked" and (how.heavy or staggers or not mob.kind.steady) then
			stagger(mob, (if how.heavy then HEAVY_STAGGER else STAGGER) * (staggers or 1))
		end
	end
	if how.stun then
		stun(mob, how.stun)
	end
end

-- The nearest player in the mob's area, and how far away they are. Nobody follows anyone
-- into the Bastion.
local function nearestPlayer(mob)
	local best, bestDistance = nil, math.huge
	for _, player in Players:GetPlayers() do
		if player:GetAttribute("Area") == mob.area then
			local root = Characters.rootOf(player)
			local isLevel = root and (mob.kind.keeps ~= nil or math.abs(root.Position.Y - mob.root.Position.Y) < NOTICE_RISE)
			if isLevel and not (mob.area == 0 and Bastion.contains(root.Position)) then
				local distance = (root.Position - mob.root.Position).Magnitude
				if distance < bestDistance then
					best, bestDistance = player, distance
				end
			end
		end
	end
	return best, bestDistance
end

local function attackersOn(player)
	local count = 0
	for _, mob in Mobs.all do
		if mob.target == player and (mob.state == "windup" or mob.state == "lunge") then
			count += 1
		end
	end
	return count
end

local function face(mob, position)
	local flat = (position - mob.root.Position) * FLAT
	if flat.Magnitude > 0.5 then
		mob.root.CFrame = CFrame.lookAlong(mob.root.Position, flat.Unit)
	end
end

local function chooseAttack(mob, distance)
	local now = os.clock()
	local choice
	for index, attack in mob.kind.attacks do
		local isInRange = distance <= attack.range * mob.grow and distance >= (attack.minRange or 0)
		if now >= mob.readyAt[index] and isInRange then
			choice = index -- special attacks come later in the list and go first when ready
		end
	end
	return choice
end

local function beginAttack(mob, index)
	local attack = mob.kind.attacks[index]
	mob.state = "windup"
	mob.attack, mob.aim = attack, nil
	mob.readyAt[index] = os.clock() + attack.cooldown + attack.delay
	mob.untilTime = os.clock() + attack.delay
	mob.aimUntil = os.clock() + attack.delay * 0.55 -- then it commits to a direction
	mob.humanoid:MoveTo(mob.root.Position)
	animate(mob, attack.windup, 1)
	if attack.shot then
		tell(mob, "aim", mob.model, mob.target.Character, attack.delay, attack.shot)
		return
	end
	local travel = (attack.lunge or 0) * (attack.lungeTime or 0)
	tell(mob, "warn", mob.model, AttackShape.of(attack, mob.grow, travel), attack.delay)
end

-- Players inside the attack's shape with no wall in the way.
local function caught(mob)
	local shape = AttackShape.of(mob.attack, mob.grow)
	local found = {}
	for _, target in Hits.playersIn(mob.area, Characters.rootOf) do
		if AttackShape.contains(shape, mob.root.CFrame, target.root.Position, mob.scale)
			and Hits.reaches(mob.root.Position, target.root) then
			table.insert(found, target)
		end
	end
	return found
end

-- Where bolts leave from.
local function muzzleOf(mob)
	return (mob.root.CFrame * CFrame.new(Vector3.new(0.4, 0.7, -2.4) * mob.scale)).Position
end

-- One bolt, from the gun until it meets a player, a wall or the end of its reach.
local function fly(mob, at, direction)
	local attack, area, power = mob.attack, mob.area, Levels.health(mob.level)
	local shot, gone = attack.shot, 0
	while gone < shot.reach do
		local step = math.min(shot.speed * RunService.Heartbeat:Wait(), shot.reach - gone)
		for _, target in Hits.playersIn(area, Characters.rootOf) do
			local offset = target.root.Position - at
			local nearest = direction * math.clamp(offset:Dot(direction), 0, step)
			if (offset - nearest).Magnitude < shot.width + 1.7 then
				Characters.hurt(target.player, attack.damage * power, (direction * FLAT + Vector3.yAxis * 0.35) * attack.knock)
				return
			end
		end
		if not Hits.clear(at, at + direction * step) then
			return
		end
		at += direction * step
		gone += step
	end
end

local function shoot(mob)
	local attack = mob.attack
	local shot, muzzle = attack.shot, muzzleOf(mob)
	local aim = CFrame.lookAlong(Vector3.zero, mob.aim or mob.root.CFrame.LookVector)
	mob.state = "recover"
	mob.untilTime = os.clock() + attack.recover
	for index = 1, shot.count do
		local direction = (aim * CFrame.Angles(0, math.rad((index - (shot.count + 1) / 2) * (shot.fan or 0)), 0)).LookVector
		tell(mob, "bolt", mob.model, muzzle, direction, shot)
		task.spawn(Safe.call, "Bolt", fly, mob, muzzle, direction)
	end
end

local function land(mob)
	local attack = mob.attack
	local origin, look = mob.root.Position, mob.root.CFrame.LookVector
	mob.state = "recover"
	mob.untilTime = os.clock() + attack.recover
	for _, target in caught(mob) do
		local flat = (target.root.Position - origin) * FLAT
		local away = if flat.Magnitude > 0.5 then flat.Unit else look
		local isHurt = Characters.hurt(target.player, attack.damage * Levels.health(mob.level), (away + Vector3.yAxis * 0.35) * attack.knock)
		local thorns = Progression.stats(target.player).thorns
		if isHurt and thorns > 0 then
			Mobs.hurt(mob, Levels.power(Progression.level(target.player)) * thorns, nil, target.player, { isPlain = true })
		end
	end
	local reach = (attack.radius or attack.reach) * mob.grow
	if attack.breaks then
		local point = if attack.radius then origin else origin + look * reach * 0.6
		Structure.strike(mob.root, point, look, Levels.power(mob.level) * attack.breaks, reach)
	end
	if attack.radius then
		tell(mob, "smash", origin - Vector3.yAxis * 3 * mob.scale, reach)
	end
end

local function followPath(mob, goal)
	if mob.pathing or pathTokens < 1 then
		return
	end
	pathTokens -= 1
	mob.pathing = true
	task.spawn(function()
		local path = PathfindingService:CreatePath({ AgentRadius = 2 * mob.scale, AgentHeight = 5 * mob.scale, AgentCanJump = true, Costs = SHUNS })
		local ok = pcall(path.ComputeAsync, path, mob.root.Position, goal)
		mob.waypoints = if ok and path.Status == Enum.PathStatus.Success then path:GetWaypoints() else nil
		mob.waypoint = 2
		mob.pathUntil = os.clock() + 4
		mob.pathing = false
	end)
end

local function moveTowards(mob, goal, dt)
	local position = mob.root.Position
	if mob.waypoints and os.clock() < mob.pathUntil then
		local point = mob.waypoints[mob.waypoint]
		if point and ((point.Position - position) * FLAT).Magnitude < 3 then
			mob.waypoint += 1
			point = mob.waypoints[mob.waypoint]
		end
		if point then
			if point.Action == Enum.PathWaypointAction.Jump then
				mob.humanoid.Jump = true
			end
			mob.humanoid:MoveTo(point.Position)
			return
		end
		mob.waypoints = nil
	end
	if not canStep(mob, goal - position) then
		mob.humanoid:MoveTo(position) -- it would fall: look for a way round
		followPath(mob, goal)
		return
	end
	mob.humanoid:MoveTo(goal)

	-- Going nowhere: hop, and if that fails find a way round.
	local moved = ((position - mob.lastSpot) * FLAT).Magnitude
	mob.lastSpot = position
	mob.stuckFor = if moved < mob.kind.walk * dt * 0.25 then mob.stuckFor + dt else 0
	if mob.stuckFor > 0.5 then
		mob.stuckFor = 0
		mob.humanoid.Jump = true
		followPath(mob, goal)
	end
end

local think = {}

-- As good as new, for one of the bosses out in the Sprawl that everyone ran away from.
local function restore(mob)
	mob.attackers, mob.summoned = {}, nil
	mob.humanoid.Health = mob.humanoid.MaxHealth
	if mob.kind.plates then
		mob.plates = mob.humanoid.MaxHealth * mob.kind.plates.health
		mob.model:SetAttribute("Plates", 1)
		MobBodies.showPieces(mob.model, "Plate", true)
	end
	if mob.kind.shield then
		mob.shield = mob.humanoid.MaxHealth * mob.kind.shield.health
		mob.model:SetAttribute("Shield", 1)
		MobBodies.showPieces(mob.model, "Shield", true)
	end
end

-- All a training dummy ever does is put itself back together.
local function mend(mob, now)
	if not mob.mendAt or now < mob.mendAt then
		return
	end
	mob.mendAt = nil
	mob.humanoid.Health = mob.humanoid.MaxHealth
	if mob.kind.plates then
		mob.plates = mob.humanoid.MaxHealth * mob.kind.plates.health
		mob.model:SetAttribute("Plates", 1)
		MobBodies.showPieces(mob.model, "Plate", true)
	end
end

function think.idle(mob, now)
	local nearest, distance = nearestPlayer(mob)
	if nearest and distance < (mob.options.notice or if mob.boss then 140 elseif mob.kind.keeps then FAR_NOTICE else NOTICE) then
		mob.target = nearest
		mob.state = "chase"
	elseif now > mob.nextWander and not mob.options.stays then
		mob.nextWander = now + random:NextNumber(3, 7)
		mob.humanoid.WalkSpeed = mob.kind.walk * 0.45
		local spot = mob.home + Vector3.new(random:NextNumber(-12, 12), 0, random:NextNumber(-12, 12))
		if isGround(mob, spot + Vector3.yAxis * 3) and canStep(mob, spot - mob.root.Position) then
			mob.humanoid:MoveTo(spot)
		end
	end
end

local function summonHelp(mob)
	mob.summoned = true
	mob.state = "recover"
	mob.untilTime = os.clock() + 1.1
	animate(mob, "Taunt", 1)
	for step = 1, 4 do
		local angle = step / 4 * math.pi * 2
		local spot = mob.root.Position * FLAT + Vector3.new(math.cos(angle) * 14, mob.home.Y, math.sin(angle) * 14)
		local helper = Mobs.spawn(mob.kind.summons, mob.level - 1, spot, { leash = false, loot = mob.options.loot })
		if helper then
			helper.target = mob.target
			helper.state = "chase"
			helper.master = mob
		end
	end
end

function think.chase(mob, now, dt)
	local target = mob.target
	local root = target and target.Parent and target:GetAttribute("Area") == mob.area and Characters.rootOf(target)
	local fromHome = (mob.root.Position - mob.home).Magnitude
	local isSafe = root and mob.area == 0 and Bastion.contains(root.Position)
	local isAway = root and mob.area ~= 0 and not mob.kind.keeps and math.abs(root.Position.Y - mob.root.Position.Y) > CHASE_RISE
	if not root or isSafe or isAway or (root.Position - mob.root.Position).Magnitude > 150 or (mob.options.leash ~= false and fromHome > GIVE_UP) then
		mob.target = nil
		mob.state = "idle"
		if mob.options.rests then
			restore(mob)
		end
		return
	end
	if mob.kind.summons and not mob.summoned and mob.humanoid.Health < mob.humanoid.MaxHealth * 0.5 then
		summonHelp(mob)
		return
	end
	mob.humanoid.WalkSpeed = mob.kind.walk
	if mob.options.stays and mob.root.Position.Y < mob.home.Y - 3 then
		mob.options.stays = nil -- knocked off its post
	end

	local offset = root.Position - mob.root.Position
	local distance = offset.Magnitude
	local keeps = mob.kind.keeps
	local index = chooseAttack(mob, distance)
	if index and (mob.boss or attackersOn(target) < MAX_ATTACKERS) and Hits.reaches(mob.root.Position, root) then
		beginAttack(mob, index)
	elseif mob.options.stays then
		face(mob, root.Position)
	elseif distance > (if keeps then keeps * 1.9 else mob.kind.attacks[1].range * mob.grow * 0.75) then
		moveTowards(mob, root.Position, dt)
	elseif keeps and distance < keeps and canStep(mob, -offset) then
		mob.humanoid:MoveTo(mob.root.Position - (offset * FLAT).Unit * 8) -- backs away
	else
		-- Close enough: shuffle sideways instead of standing still.
		mob.side = mob.side or (if random:NextNumber() < 0.5 then -1 else 1)
		mob.humanoid.WalkSpeed = mob.kind.walk * 0.4
		local way = offset.Unit:Cross(Vector3.yAxis) * mob.side
		if canStep(mob, way) then
			mob.humanoid:MoveTo(mob.root.Position + way * 5)
		else
			mob.side = -mob.side
			mob.humanoid:MoveTo(mob.root.Position)
		end
	end
end

function think.windup(mob, now)
	local root = mob.target and Characters.rootOf(mob.target)
	if root and now < mob.aimUntil then
		face(mob, root.Position)
		mob.aim = (root.Position - muzzleOf(mob)).Unit
	end
	if now >= mob.untilTime then
		animate(mob, mob.attack.strike, 1)
		if mob.attack.lunge then
			mob.state = "lunge"
			mob.untilTime = now + mob.attack.lungeTime
			mob.lungeDirection = mob.root.CFrame.LookVector
		elseif mob.attack.shot then
			shoot(mob)
		else
			land(mob)
		end
	end
end

function think.lunge(mob, now)
	local velocity = if canStep(mob, mob.lungeDirection) then mob.lungeDirection * mob.attack.lunge else Vector3.zero
	mob.root.AssemblyLinearVelocity = Vector3.new(velocity.X, mob.root.AssemblyLinearVelocity.Y, velocity.Z)
	if now >= mob.untilTime or #caught(mob) > 0 then
		mob.root.AssemblyLinearVelocity *= 0.2
		land(mob)
	end
end

function think.recover(mob, now)
	if now >= mob.untilTime then
		mob.state = if mob.target then "chase" else "idle"
	end
end
think.stagger = think.recover

-- Enemies nobody is near think less often.
local function restFor(mob)
	if mob.state ~= "idle" and mob.state ~= "chase" then
		return 0
	end
	local _, distance = nearestPlayer(mob)
	return if distance < 70 then 0 elseif distance < 160 then 0.25 elseif distance < math.huge then 0.6 else 1.5
end

function Mobs.bringHome(mob)
	mob.root.AssemblyLinearVelocity = Vector3.zero
	mob.root.CFrame = CFrame.new(mob.home + Vector3.yAxis * 3.2 * mob.scale) * mob.root.CFrame.Rotation
end

local function step(mob, now)
	local drop = if mob.root.Parent then mob.home.Y - mob.root.Position.Y else math.huge
	if mob.boss and drop > 16 and drop < math.huge then
		Mobs.bringHome(mob) -- it was knocked off its arena
	elseif drop > 60 then
		forget(mob) -- fell out of the world
		mob.model:Destroy()
		if mob.options.onDeath then
			task.spawn(Safe.call, "Enemy lost", mob.options.onDeath, mob, {})
		end
	elseif mob.master and mob.master.gone then
		Mobs.remove(mob)
	elseif mob.kind.dummy then
		mend(mob, now)
		mob.nextThink = now + 0.25
	else
		think[mob.state](mob, now, math.min(now - mob.lastThink, 1))
		mob.lastThink = now
		mob.nextThink = now + restFor(mob)
	end
end

-- Dropping a building on enemies hurts them, and credits whoever cut it.
local function onCrash(body, change)
	if not body.model.Parent then
		return
	end
	local cframe, size = body.model:GetBoundingBox()
	local owner = body.building.attacker
	owner = if owner and owner.Parent then owner else nil
	local power = if owner then Levels.power(Progression.level(owner)) else 10
	for _, near in Mobs.near(cframe.Position, size.Magnitude / 2 + 4) do
		local mob = near.mob
		local gap = cframe:PointToObjectSpace(mob.root.Position):Abs() - size / 2
		if math.max(gap.X, gap.Y, gap.Z) < 3 then
			local away = (mob.root.Position - cframe.Position) * FLAT
			away = if away.Magnitude > 0.5 then away.Unit else Vector3.xAxis
			Mobs.hurt(mob, power * math.min(change / 10, 6), away * 30, owner, { heavy = true, isPlain = true })
		end
	end
end

function Mobs.start()
	Collapse.onCrash = function(...)
		Safe.call("Crash", onCrash, ...)
	end
	Safe.loop("Enemies", THINK, function(dt)
		pathTokens = math.min(pathTokens + dt * PATHS_PER_SECOND, PATHS_PER_SECOND)
		local now = os.clock()
		for _, mob in table.clone(Mobs.all) do
			if mob.burn and not mob.gone then
				Safe.call("Burning", smoulder, mob, now)
			end
			if not mob.gone and now >= mob.nextThink and not Safe.call("Enemy " .. mob.type, step, mob, now) then
				Mobs.remove(mob)
				if mob.options.onDeath then
					task.spawn(Safe.call, "Enemy lost", mob.options.onDeath, mob, {})
				end
			end
		end
	end)
end

return Mobs
