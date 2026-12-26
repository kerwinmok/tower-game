-- The quick blast and the move that come with each element, and what their dashes
-- leave behind.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Elements = require(ReplicatedStorage.Shared.Elements)
local Abilities = require(script.Parent.Abilities)
local Blast = require(script.Parent.Blast)
local Broadcast = require(script.Parent.Broadcast)
local Chain = require(script.Parent.Chain)
local Characters = require(script.Parent.Characters)
local Collapse = require(script.Parent.Collapse)
local Damage = require(script.Parent.Damage)
local Mobs = require(script.Parent.Mobs)
local Progression = require(script.Parent.Progression)
local Rivals = require(script.Parent.Rivals)
local Structure = require(script.Parent.Structure)

local BALL = 1.2 -- half the width of a fireball
local STRIKE_MOST = 3 -- enemies that one strike of a barrage can hit
local LATE = 0.4 -- seconds a player's own movement may take to get here
local FLAT = Vector3.new(1, 0, 1)

local Elemental = {}

local function isUp(use)
	return Characters.rootOf(use.player) == use.root
end

local function raycast(folders)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = folders
	return params
end

-- Breaks whatever wall is within reach.
local function strikeWall(use, origin, reach, damage, splash, skill)
	local hit = Workspace:Raycast(origin, reach, raycast({ Workspace.Map, Workspace.Terrain, Workspace.Debris }))
	if hit then
		Structure.strike(hit.Instance, hit.Position, reach.Unit, Damage.toBuilding(use.player, "Fists", damage, skill), splash, use.player, "Element")
	end
end

-- Every enemy that stands on a line along the ground, nearest first, and how far along it.
local function onLine(player, from, along, width)
	local found = {}
	for _, near in Mobs.near(from + along / 2, along.Magnitude / 2 + width, player) do
		local offset = near.mob.root.Position - from
		local reached = math.clamp(offset:Dot(along) / math.max(along:Dot(along), 0.01), 0, 1)
		if (offset - along * reached).Magnitude < width + near.mob.scale then
			table.insert(found, { mob = near.mob, distance = reached * along.Magnitude })
		end
	end
	table.sort(found, function(a, b)
		return a.distance < b.distance
	end)
	return found
end

local function weaponOf(player)
	return player.Character:GetAttribute("Weapon") or "Fists"
end

-- Blasts --------------------------------------------------------------------------

Abilities.define("Weave", {
	aims = true,
	prepare = function(use)
		local name = Progression.element(use.player)
		if not name or use.args[1] ~= name then
			return "bad"
		end
		use.name, use.tuning, use.cooldownKey = name, Elements.list[name].weave, name .. "Weave"
		use.rank = Progression.rank(use.player, name)
		use.cost, use.cooldown = use.tuning.energy, use.tuning.cooldown
		return nil
	end,
	run = function(use)
		local tuning, player, direction = use.tuning, use.player, use.direction
		Chain.spend(use)
		Chain.flow(use, tuning.duration / Progression.stats(player).pace)
		local reach, targets = tuning.reach, {}
		if tuning.width then
			-- Along the ground, up to the first wall. That gets the end of it.
			direction = if (direction * FLAT).Magnitude > 0.05 then (direction * FLAT).Unit else use.root.CFrame.LookVector
			local wall = Workspace:Raycast(use.root.Position, direction * reach, raycast({ Workspace.Map, Workspace.Terrain, Workspace.Debris }))
			reach = if wall then wall.Distance + 1 else reach
			targets = onLine(use.player, use.root.Position, direction * reach, tuning.width)
			Progression.plate(player)
		else
			for index, mob in Mobs.inFront(use.origin, direction, reach, tuning.angle, player) do
				targets[index] = { mob = mob, distance = 0 }
			end
		end
		Broadcast.at(use.root.Position, "weave", player, use.name, use.origin, direction, if targets[1] then targets[1].mob.root.Position else nil, use.chained)
		if #targets == 0 or tuning.width then
			strikeWall(use, if tuning.width then use.root.Position else use.origin, direction * (reach + 1), tuning.wallDamage * use.power, 3)
		end
		local push = direction * FLAT * tuning.push + Vector3.yAxis * tuning.lift
		for index = 1, math.min(#targets, tuning.most) do
			local target = targets[index]
			local function hit()
				if target.mob.gone then
					return
				end
				local amount, isCrit = Damage.toMob(player, weaponOf(player), tuning.damage * use.power)
				Mobs.hurt(target.mob, amount, push, player, { crit = isCrit, track = "Element", stun = tuning.stun, ignites = tuning.ignites, cracks = tuning.cracks })
			end
			if tuning.speed then
				task.delay(target.distance / tuning.speed, hit)
			else
				hit()
			end
		end
	end,
})

-- Moves ---------------------------------------------------------------------------

local moves = {}

function moves.Light(use)
	local tuning, player, direction = use.tuning, use.player, use.direction
	local offset = use.origin - use.root.Position
	for _ = 1, tuning.strikes do
		task.wait(tuning.every)
		if not isUp(use) then
			return
		end
		local targets = Mobs.inFront(use.root.Position + offset, direction, tuning.reach, 50, player)
		for index = 1, math.min(#targets, STRIKE_MOST) do
			local amount, isCrit = Damage.toMob(player, use.weapon, tuning.damage * use.power, use.skill)
			Mobs.hurt(targets[index], amount, direction * FLAT * 5, player, { crit = isCrit, track = "Element" })
		end
	end
	strikeWall(use, use.root.Position + offset, direction * tuning.reach, tuning.wallDamage, 4, use.skill)
	if tuning.burst then
		local position = use.root.Position + direction * FLAT * 6
		Broadcast.at(position, "burst", "Light", position, tuning.radius)
		Blast(player, position, tuning.radius, { damage = tuning.burst * use.power, push = 42, lift = 20, weapon = use.weapon, skill = use.skill, track = "Element" })
	end
end

-- One ball, from the hand until it touches something.
local function fly(use, shot, direction)
	local tuning, player = use.tuning, use.player
	local params = raycast({ Workspace.Map, Workspace.Terrain, Workspace.Debris, Workspace.Mobs })
	local position, left = use.root.Position + (use.origin - use.startedAt), tuning.range
	local hit
	if #Mobs.near(position + direction * 2, 2, player) > 0 then
		left = 0 -- a cast cannot see what it starts inside of
	end
	while left > 0 and not hit do
		local step = math.min(tuning.speed * task.wait(), left)
		hit = Workspace:Spherecast(position, BALL, direction * step, params)
		local met, along = Rivals.onWay(player, position, direction * (if hit then hit.Distance else step), BALL)
		if met then
			position += direction * along
			hit = nil
			break
		end
		position += direction * (if hit then hit.Distance else step)
		left -= step
	end
	Broadcast.at(position, "burst", "Fire", position, tuning.radius, player, shot)
	Blast(player, position, tuning.radius, { damage = tuning.damage * use.power, falloff = 0.5, push = 26, lift = 16, weapon = use.weapon, skill = use.skill, track = "Element" })
	if hit and not hit.Instance:IsDescendantOf(Workspace.Mobs) then
		local damage = Damage.toBuilding(player, use.weapon, tuning.wallDamage, use.skill)
		Structure.strike(hit.Instance, hit.Position, direction, damage, tuning.radius * 0.55, player, "Element")
	end
end

function moves.Fire(use)
	local tuning = use.tuning
	use.startedAt = use.root.Position
	task.wait(tuning.throwAt)
	if not isUp(use) then
		return
	end
	for shot = 1, tuning.shots do
		local turn = CFrame.Angles(0, math.rad((shot - (tuning.shots + 1) / 2) * tuning.spread), 0)
		task.spawn(fly, use, shot, turn * use.direction)
	end
end

function moves.Rock(use)
	local tuning, player = use.tuning, use.player
	Progression.plate(player)
	Progression.reinforce(player, tuning.power, tuning.defense, tuning.lasts)
	if tuning.heals then
		Characters.heal(player, tuning.heals)
	end
	task.wait(tuning.landAt)
	if isUp(use) then
		local position = use.root.Position - Vector3.yAxis * 3
		Collapse.shockwave(position, tuning.radius, 55)
		Blast(player, position, tuning.radius, {
			damage = tuning.damage * use.power, falloff = 0.4, push = 34, lift = 28, weapon = use.weapon, skill = use.skill, track = "Element", how = tuning.how,
		})
	end
end

Abilities.define("Element", {
	aims = true,
	prepare = function(use)
		local player = use.player
		local name = Progression.element(player)
		if not name or use.args[1] ~= name then
			return "bad"
		end
		local id = name .. "Move"
		use.name, use.skill, use.cooldownKey = name, id, id
		use.rank = Progression.rank(player, id)
		use.isEvolved = Progression.isEvolved(player, id)
		use.tuning = Elements.moveOf(name, use.isEvolved)
		use.cost, use.cooldown = use.tuning.energy, use.tuning.cooldown
		use.weapon = weaponOf(player)
		return nil
	end,
	run = function(use)
		Chain.spend(use)
		Chain.flow(use, use.tuning.frees)
		Broadcast.at(use.root.Position, "element", use.player, use.name, use.isEvolved, use.origin, use.direction)
		moves[use.name](use)
	end,
})

-- Dashes --------------------------------------------------------------------------

-- Burns whoever stands on the line, for as long as it lasts.
local function burnTrail(use, from, to)
	local trail = use.dash.trail
	local along = to - from
	for _ = 1, math.floor(trail.lasts / trail.every) do
		for _, met in onLine(use.player, from, along, trail.width) do
			Mobs.hurt(met.mob, (Damage.toMob(use.player, "Fists", trail.damage)), Vector3.zero, use.player, { isBurn = true, track = "Element" })
		end
		task.wait(trail.every)
	end
end

-- Waits for the end of a dash and returns where it was. Players move themselves,
-- so the server sees all of it a little late.
local function arrival(use, from)
	local dash, root = use.dash, use.root
	task.wait(dash.duration)
	local till, last = os.clock() + LATE, root.Position
	while os.clock() < till and (last - from).Magnitude < dash.distance * 0.95 do
		task.wait(0.05)
		local now = root.Position
		if (now - from).Magnitude > 2 and (now - last).Magnitude < 0.3 then
			break -- something was in the way
		end
		last = now
	end
	return root.Position
end

function Elemental.dashed(use)
	local dash, player, root = use.dash, use.player, use.root
	if not (dash.trail or dash.ram or dash.burst) then
		return
	end
	local from = root.Position
	local to = arrival(use, from)
	if not isUp(use) then
		return
	end
	if dash.ram then
		strikeWall(use, to, use.direction * 5, dash.ram.damage, dash.ram.splash)
	end
	if dash.burst then
		Broadcast.at(to, "burst", Progression.element(player), to, dash.burst.radius)
		Blast(player, to, dash.burst.radius, { damage = dash.burst.damage, falloff = 0.4, push = 36, lift = 20, track = "Element" })
	end
	if dash.trail then
		burnTrail(use, from, to)
	end
end

return Elemental
