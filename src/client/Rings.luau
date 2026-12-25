--[[
	Six Vows, the legendary weapon: six rings that fly wherever they are sent.

	Click to throw, from each hand in turn, and hold to gather them all on one arm. A
	thrown ring has to fly back before it can be thrown again; Rings.pool knows where
	they are. The skill keys throw them all (volley), set them circling (orbit) and call
	down the ultimate, and a second jump in mid-air kicks off them.

	How the rings fly is in RingRig. This decides when, and what it feels like.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Catalog = require(ReplicatedStorage.Shared.Catalog)
local Elements = require(ReplicatedStorage.Shared.Elements)
local Loadout = require(ReplicatedStorage.Shared.Loadout)
local RingPool = require(ReplicatedStorage.Shared.RingPool)
local Weapons = require(ReplicatedStorage.Shared.Weapons)
local Abilities = require(script.Parent.Abilities)
local ActionState = require(script.Parent.ActionState)
local Bodies = require(script.Parent.Bodies)
local CameraFx = require(script.Parent.CameraFx)
local Cinema = require(script.Parent.Cinema)
local Combo = require(script.Parent.Combo)
local Data = require(script.Parent.Data)
local ElementFx = require(script.Parent.ElementFx)
local Glow = require(script.Parent.Glow)
local RingRig = require(script.Parent.RingRig)
local Recoil = require(script.Parent.Recoil)
local Settings = require(script.Parent.Settings)
local Sfx = require(script.Parent.Sfx)
local Striker = require(script.Parent.Striker)
local View = require(script.Parent.View)
local ViewModel = require(script.Parent.ViewModel)
local Walls = require(script.Parent.Walls)
local WorldFx = require(script.Parent.WorldFx)

local moves = Weapons.Rings
local FLAT, UP = Vector3.new(1, 0, 1), Vector3.yAxis
local LAST = #moves.combo
local CLOSE = 8 -- studs from an enemy that the whip and the wheel step up to
local LUNGE = 14 -- and how much further than they reach that can start
local MOST_IMPACTS = 5 -- drawn along one line
local REPEATS = 0.12 -- a held jump key asks again faster than this
local AIRBORNE = 0.16 -- seconds off the ground before the rings can be kicked off

-- Camera kick (pitch, yaw, roll) as each strike is wound up, by its number. What the
-- shot itself does to the view is in Weapons.
local KICKS = {
	Vector3.new(-0.5, -1, -0.6), Vector3.new(-0.5, 1.2, 0.8), Vector3.new(-0.4, -3, 2.6), Vector3.new(0.8, 3.4, -2.2), Vector3.new(-1.6, -1.4, -1.2),
	[0] = Vector3.new(-1.2, 1.2, 1.4),
}
-- How heavy each kind of strike feels: shake, seconds the body is held still, and how
-- far the view is thrown open.
local WEIGHTS = {
	shot = { shake = 0.3, freeze = 0.05, zoom = 9 },
	whip = { shake = 0.34, freeze = 0.06, zoom = -5 },
	wheel = { shake = 0.36, freeze = 0.06, zoom = -5 },
	ram = { shake = 0.75, freeze = 0.11, zoom = 20 },
	sixfold = { shake = 1, freeze = 0.15, zoom = 28 },
}

local player = Players.LocalPlayer

local Rings = {
	pool = RingPool.new(), -- which of ours are home
	onEmpty = function() end, -- set by the reticle: a click with every ring away
}

local pool = Rings.pool
local steps, groundedAt, askedAt = 0, 0, 0

-- Effects ----------------------------------------------------------------------------

local function hoopAt(position, direction, size, thickness, duration, color)
	Glow.arc(CFrame.lookAlong(position, direction) * CFrame.Angles(-math.pi / 2, 0, 0), math.pi, size * 0.2, size, thickness, duration, color)
end

local function impact(position, element, isBig, direction)
	ElementFx.hit(position, element, isBig, direction)
	Glow.sparks(position, element.pale, if isBig then 18 else 8)
end

-- What it looks like when a shot leaves: the air bursts open in front of the hand, and a
-- line is left hanging along the way it went.
local function blastOff(move, root, muzzle, direction, reach, element)
	local isBig = move.path ~= "shot"
	-- Far enough ahead to stay clear of the eyes in first person.
	local size = if move.path == "sixfold" then 7 elseif isBig then 5.5 else 2.4
	hoopAt(muzzle + direction * 7, direction, size, if isBig then 0.4 else 0.18, 0.18, element.pale)
	hoopAt(muzzle + direction * 12, direction, size * 0.8, if isBig then 0.3 else 0.14, 0.22, element.neon)
	Glow.streak(muzzle + direction * (reach / 2 + 2), direction, reach, if isBig then 0.5 else 0.2, if isBig then 0.1 else 0.04, element.pale)
	if isBig then
		-- The blow goes into the ground behind them too.
		Glow.flash(muzzle + direction * 3, element.color, 30, 6, 0.2)
		Glow.dust(root.Position - UP * 2.6, 14, 5, 26, Vector2.new(80, 80))
		Glow.ring(root.Position - UP * 2.7, 12, 0.9, 0.3, element.neon)
		for index = 1, math.min(math.floor(reach / 18), 6) do -- and rings out all along the line
			task.delay(index * 18 / moves.speed, hoopAt, muzzle + direction * index * 18, direction, size * 0.8, 0.3, 0.28, element.neon)
		end
	end
end

-- And when it goes through a wall, or ends at one.
local function punchThrough(wall, direction, element, isBig, isMine)
	local position = wall.position
	hoopAt(position, direction, if isBig then 11 else 6, 0.6, 0.26, element.pale)
	Glow.sparks(position, element.pale, if isBig then 20 else 10)
	Glow.dust(position - direction * 2, if isBig then 9 else 5, 5, 24, Vector2.new(60, 60))
	if wall.breaks then
		Glow.dust(position + direction * 5, if isBig then 9 else 5, 6, 30, Vector2.new(40, 40))
	end
	Sfx.playAt("ringPierce", position, if isBig then 1.1 else 0.8, if isBig then 0.85 else 1)
	if isMine then
		CameraFx.shakeFrom(position, if isBig then 0.5 else 0.25, 110)
	end
end

local function flourish(move, root, reach, element)
	if move.path == "wheel" then
		Glow.ring(root.Position - UP * 2.4, reach, 0.9, 0.26, element.neon)
		Glow.dust(root.Position - UP * 2.6, 10, 4, 20, Vector2.new(80, 80))
	end
end

-- Strikes ----------------------------------------------------------------------------

-- How far a move gets and which walls it goes through, for damage that is ours.
local function lineOf(move, origin, direction)
	local walls = move.walls + (Loadout.pair("Rings", Data.element).walls or 0)
	return Walls.through(origin, direction, move.reach or moves.range, Data.wallPower("Rings") * move.damage, walls)
end

-- How long a ring that got this far takes to fly back.
local function homeFor(reach, elementName)
	return reach / (moves.home * (Loadout.pair("Rings", elementName).recall or 1))
end

local function cameHome(ring, position)
	Sfx.play("ringHome", 0.55, 0.92 + 0.05 * (ring % 3))
	Glow.sparks(position, Elements.of(Data.element).pale, 3)
	CameraFx.kick(-0.25, 0, RingPool.sideOf(ring) * 0.3)
end

-- The view, the body and the legs all take the blow of letting go.
local function recoil(move, body, direction, element)
	local weight = WEIGHTS[move.path]
	local side = move.side or (math.random(0, 1) * 2 - 1)
	CameraFx.kick(move.kick, side * move.kick * 0.35, -side * move.kick * 0.5)
	CameraFx.shake(weight.shake * element.weight)
	CameraFx.punchZoom(weight.zoom)
	ViewModel.recoil(3 + 9 * weight.shake, side * 2, 0.5 + 1.6 * weight.shake)
	body:freeze(weight.freeze * element.weight)
	if move.recoil then
		Recoil.shove(body.root, direction, move.recoil)
	end
end

local function hitSounds(position, element, isBig)
	Sfx.playAt("ringHit", position, if isBig then 1.1 else 0.8)
	Sfx.play(if isBig then "thump" else "gut", if isBig then 1.1 else 0.7)
	Sfx.play("hit" .. element.name, if isBig then 0.9 else 0.5)
end

-- Aims at an enemy close to the crosshair, for whatever goes in a straight line.
local function aimAt(move)
	local reach = move.reach or moves.range
	local origin, direction = View.aim(reach)
	local target = Combo.target(origin, direction, reach, move.angle)
	if target and (target.Position - origin).Magnitude > 1 then
		direction = (target.Position - origin).Unit
	end
	return origin, direction
end

-- The moment the rings of a shot are let go.
local function fire(move, number, isFar, body, act)
	local element = Elements.of(Data.element)
	local origin, direction = aimAt(move)
	Abilities.send("RingStrike", nil, origin, direction, number, isFar, act.rings[1])
	local isBig = move.path ~= "shot"
	local walls, reach = lineOf(move, origin, direction)
	local home = homeFor(reach, Data.element)
	for _, ring in act.rings do
		pool:send(ring, os.clock(), reach / moves.speed + RingPool.HANG + home)
	end
	RingRig.release(act, origin, direction, reach, moves.speed, home, cameHome)
	blastOff(move, body.root, origin + direction * 1.5 - UP * 0.6, direction, reach, element)
	recoil(move, body, direction, element)
	Sfx.play("ring" .. move.path, 1, if move.side == -1 then 1.05 else 1)
	Sfx.play("swing" .. element.name, 0.5)

	for index, wall in walls do
		if index <= MOST_IMPACTS then
			task.delay(wall.distance / moves.speed, punchThrough, wall, direction, element, isBig, true)
		end
	end
	local met = Combo.onLine(origin, direction, reach, move.width)
	if met[1] then
		Combo.landed()
	end
	for index, mob in met do
		if index <= MOST_IMPACTS then
			task.delay(math.max(mob.distance, 0) / moves.speed, function()
				impact(mob.position, element, isBig, direction)
				hitSounds(mob.position, element, isBig)
				CameraFx.shake(if isBig then 0.3 else 0.16)
			end)
		end
	end
end

-- The whip and the wheel, which stay in reach of the hands.
local function sweep(move, number, body)
	local element, stats = Elements.of(Data.element), Data.stats()
	local reach = move.reach * stats.reach + 1
	local origin, direction, hit = View.aim(reach)
	Abilities.send("RingStrike", nil, origin, direction, number)
	flourish(move, body.root, reach, element)
	recoil(move, body, direction, element)
	local position, isMob = Combo.touch(origin, direction, reach, move.angle, hit)
	if isMob then
		Combo.landed()
	end
	if position then
		impact(position, element, true, direction)
		hitSounds(position, element, true)
	end
	for _, angle in move.sweeps do
		local way = CFrame.fromAxisAngle(UP, math.rad(angle)) * direction
		local walls = Walls.through(origin, way, reach, Data.wallPower("Rings") * move.damage, 1)
		if walls[1] then
			punchThrough(walls[1], way, element, false, true)
		end
	end
end

-- body and action come from Striker, once it is clear that the strike can start.
local function throw(move, number, body, action, isFar)
	local element, stats = Elements.of(Data.element), Data.stats()
	local pace, root = stats.pace, body.root
	local origin, direction = View.aim(1)
	local offset = origin - root.Position
	local rings = pool:home(os.clock())
	if move.path == "shot" then
		local ring, side = pool:next(os.clock())
		rings, move = { ring }, moves.combo[if side > 0 then 2 else 1] -- the hand whose turn it is
	end
	local act = {
		rings = rings, path = move.path, lasts = RingRig.LASTS[move.path], pace = pace, side = move.side, hitAt = move.hitAt, reach = move.reach, direction = direction,
		origin = function()
			return root.Position + offset
		end,
	}
	body:play(move.anim, pace)
	RingRig.play(body.model, act)
	if move.walls then
		Sfx.play("ringWind", if number == 0 then 0.5 elseif number == LAST then 0.9 else 0.6, (if number == LAST then 0.85 else 1.1) * (0.6 + 0.4 * pace))
	else
		Sfx.play("ring" .. move.path, 0.9, 0.6 + 0.4 * pace)
		Sfx.play("swing" .. element.name, 0.5)
	end
	local kick = KICKS[number]
	CameraFx.kick(kick.X, kick.Y, kick.Z)

	if (number == 0 or number == LAST) and Settings.get("cutscenes") then -- a glimpse from the side
		local side = if number == 0 then 1 else -1
		Cinema.play({
			{ start = 0, finish = move.hitAt / pace + 0.16, ease = "out", fov = { 74, 62 }, from = Vector3.new(8 * side, 0.2, -1), to = Vector3.new(9.5 * side, 0.6, 1), lookAt = Vector3.new(0, 0.6, -6) },
		}, root.CFrame, { quiet = true, weight = if View.firstPerson then 0.16 else 0.42, enter = 0.05 })
	end
	if not move.walls and CameraFx.grounded then
		local near, space = Combo.target(origin, direction, move.reach + LUNGE, 40)
		if near and space > CLOSE then
			root.AssemblyLinearVelocity += ((near.Position - root.Position) * FLAT).Unit * math.clamp((space - CLOSE) * 5, 0, 64)
		end
	end
	if move.path == "wheel" then
		root.AssemblyLinearVelocity += UP * 16
	end
	task.delay(move.hitAt / pace, function()
		if not action.alive then -- dodged out of, or knocked out
			RingRig.stop(body.model, move.path)
			return
		end
		ActionState.finish(action)
		if move.walls then
			fire(move, number, isFar, body, act)
		else
			sweep(move, number, body)
		end
	end)
end

-- Whether a sweep would hit nothing where they stand: then the rings are thrown instead.
local function isFar(move)
	if move.needs then
		return #pool:home(os.clock()) < move.needs
	end
	local origin, direction, hit = View.aim(move.reach)
	return not hit and not Combo.target(origin, direction, move.reach + LUNGE, if move.angle >= 180 then 120 else 50)
end

local striker = Striker.new("Rings", moves, throw, {
	anim = "RingGather",
	sound = "ringCharge",
	onStart = function()
		RingRig.play(player.Character, { path = "gather", lasts = 60, full = moves.chargeTime / Data.stats().pace })
	end,
	onStop = function()
		RingRig.stop(player.Character, "gather")
	end,
}, isFar, {
	wait = function()
		return pool:wait(os.clock())
	end,
	onEmpty = function()
		Sfx.play("link", 0.8, 0.6)
		Rings.onEmpty()
	end,
	hasHeavy = function()
		return #pool:home(os.clock()) >= moves.heavy.needs
	end,
})
Rings.striker = striker

-- Somebody else's. Word of it comes as it is let go.
function Rings.struck(who, number, pace, direction, rings)
	local body = Bodies.of(who.Character)
	if who == player or not body then
		return
	end
	local move = if number == 0 then moves.heavy else moves.combo[number]
	if move.path == "shot" then
		move = moves.combo[if RingPool.sideOf(rings[1]) > 0 then 2 else 1]
	end
	local element, root = ElementFx.of(who), body.root
	local reach, eyes = move.reach or moves.range, root.Position + UP * 1.5
	local act = {
		rings = rings, path = move.path, lasts = RingRig.LASTS[move.path], pace = pace, side = move.side, hitAt = move.hitAt, reach = reach, direction = direction,
		origin = function()
			return root.Position + UP * 1.5
		end,
	}
	body:play(move.anim, pace)
	RingRig.play(who.Character, act)
	if move.walls then
		RingRig.release(act, eyes, direction, reach, moves.speed, homeFor(reach, element.name))
		blastOff(move, root, eyes, direction, reach, element)
		CameraFx.shakeFrom(eyes, WEIGHTS[move.path].shake * 0.7, 50)
	else
		flourish(move, root, reach, element)
	end
	Sfx.playAt("ring" .. move.path, root.Position, 0.9)
end

-- Volley -----------------------------------------------------------------------------

-- Where a goal is right now. Enemies move, and may be gone before a ring gets there.
local function follow(goal)
	if typeof(goal) == "Vector3" then
		return function()
			return goal
		end
	end
	local last = goal and goal:GetPivot().Position or Vector3.zero
	return function()
		local root = goal and goal.Parent and goal:FindFirstChild("HumanoidRootPart")
		last = if root then root.Position else last
		return last
	end
end

-- lines are the walls in the way of each shot, for our own.
local function playVolley(who, body, direction, goals, isEvolved, lines)
	local tuning = if isEvolved then moves.volley.evolved else moves.volley
	local element, isMine, root = ElementFx.of(who), who == player, body.root
	local offset = if isMine then (View.aim(1)) - root.Position else UP * 1.5
	local following = {}
	for shot, goal in goals do
		following[shot] = follow(goal)
	end
	body:play(if isEvolved then "RingVolleyLong" else "RingVolley")
	RingRig.play(body.model, {
		path = "volley", lasts = RingRig.volleyLasts(tuning), tuning = tuning, goals = following, direction = direction,
		origin = function()
			return root.Position + offset
		end,
		onFire = function(shot, position)
			local pitch, side = 0.94 + 0.02 * ((shot - 1) % 6), shot % 2 * 2 - 1
			hoopAt(position, direction, 3.4, 0.4, 0.18, element.neon)
			if not isMine then
				Sfx.playAt("ringThrow", position, 0.9, pitch)
				return
			end
			Sfx.play("ringThrow", 1, pitch)
			CameraFx.kick(tuning.kick, side * 0.9, -side * 1.2)
			CameraFx.shake(0.22)
			CameraFx.punchZoom(4)
			Recoil.shove(root, direction, tuning.recoil)
			for _, wall in lines and lines[shot] or {} do
				task.delay(wall.distance / tuning.speed, punchThrough, wall, direction, element, false, true)
			end
		end,
		onLand = function(shot, position)
			if typeof(goals[shot]) == "Vector3" then
				return -- it only got to the end of its line
			end
			impact(position, element, true, direction)
			Glow.halo(position, 5, 0.5, 0.2, element.neon)
			Sfx.playAt("ringHit", position, 1, 0.95 + 0.03 * ((shot - 1) % 6))
			if isMine then
				CameraFx.shake(0.12)
			end
		end,
		onHome = function(shot, position)
			Sfx.playAt("ringHome", position, 0.5, 0.94 + 0.03 * ((shot - 1) % 6))
		end,
	})
	Sfx.playAt("ringRise", root.Position, 0.7, 1.4)
end

-- The same choice as the server's: enemies ahead take turns, or else straight on. Returns
-- the walls each one goes through too.
local function goalsFor(origin, direction, tuning)
	local targets = Combo.targets(origin, direction, tuning.range, tuning.angle)
	local goals, lines = {}, {}
	local damage = Data.wallPower("Rings", "RingVolley") * tuning.wallDamage
	for shot = 1, tuning.shots do
		if #targets > 0 then
			goals[shot] = targets[(shot - 1) % math.min(#targets, tuning.most) + 1].Parent
		else
			local turn = CFrame.fromAxisAngle(direction, shot * math.pi / 3) * CFrame.Angles(math.rad(3.5), 0, 0) * CFrame.fromAxisAngle(direction, -shot * math.pi / 3)
			local way = turn * direction
			local walls, reach = Walls.through(origin, way, tuning.range, damage, tuning.walls)
			goals[shot], lines[shot] = origin + way * reach, walls
		end
	end
	return goals, lines
end

function Rings.volley()
	local body = Bodies.mine()
	if not body or not ActionState.canBegin("skill") then
		return
	end
	local isEvolved = Catalog.isEvolved(Data.owned, "RingVolley")
	local tuning = if isEvolved then moves.volley.evolved else moves.volley
	local origin, direction = View.aim(tuning.range)
	local isUsed = Abilities.use("RingVolley", {
		undo = function()
			RingRig.stop(player.Character, "volley")
		end,
	}, origin, direction)
	if not isUsed then
		return
	end
	pool:recall()
	local chained = Combo.spend()
	ActionState.begin("skill", { duration = tuning.duration, frees = tuning.frees })
	Striker.flow(tuning.frees)
	CameraFx.punchZoom(5)
	ElementFx.chained(origin + direction * 3, Elements.of(Data.element), chained)
	local goals, lines = goalsFor(origin, direction, tuning)
	playVolley(player, body, direction, goals, isEvolved, lines)
end

function Rings.volleySeen(who, direction, goals, isEvolved)
	local body = Bodies.of(who.Character)
	if who ~= player and body then
		playVolley(who, body, direction, goals, isEvolved)
	end
end

-- Orbit ------------------------------------------------------------------------------

local function playOrbit(who, body)
	local element, root = ElementFx.of(who), body.root
	body:play("RingOrbit")
	task.wait(0.14) -- the arms are crossed until then
	RingRig.play(body.model, { path = "orbit", lasts = 0.6 }) -- until the server's word gets here
	local feet = root.Position - UP * 2.7
	Glow.ring(feet, 13, 1.3, 0.34, element.neon)
	Glow.ring(feet + UP * 0.3, 7, 0.7, 0.24, element.pale)
	Glow.dust(feet, 14, 5, 22, Vector2.new(80, 80))
	Glow.flash(root.Position, element.color, 26, 4, 0.25)
	Sfx.playAt("ringOrbit", root.Position, 1)
	task.wait(0.5)
	while root.Parent and (who:GetAttribute("Orbit") or 0) > Workspace:GetServerTimeNow() do
		Sfx.playAt("ringSpin", root.Position, 0.5)
		task.wait(0.42)
	end
end

function Rings.orbit()
	local body = Bodies.mine()
	if not body or not ActionState.canBegin("skill") then
		return
	elseif not Abilities.use("RingOrbit") then
		return
	end
	local tuning = moves.orbit
	pool:recall()
	Combo.spend()
	ActionState.begin("skill", { duration = tuning.duration, frees = tuning.frees })
	Striker.flow(tuning.frees)
	task.delay(0.14, function()
		CameraFx.shake(0.4)
		CameraFx.punchZoom(9)
	end)
	playOrbit(player, body)
end

function Rings.orbitSeen(who)
	local body = Bodies.of(who.Character)
	if who ~= player and body then
		playOrbit(who, body)
	end
end

-- The end of an evolved orbit.
function Rings.burst(who, position, radius)
	local element = ElementFx.of(who)
	WorldFx.slam(position - UP * 2.8, radius, element.color)
	Sfx.playAt("ringsixfold", position, 1)
end

-- The kick in mid-air ----------------------------------------------------------------

local function playStep(who, body)
	local element, root = ElementFx.of(who), body.root
	local feet = root.Position - UP * 3
	body:play("RingStep")
	RingRig.play(body.model, { path = "step", lasts = RingRig.LASTS.step, from = feet })
	Glow.ring(feet, 8, 0.9, 0.26, element.neon)
	Glow.ring(feet - UP * 1.5, 5, 0.6, 0.3, element.pale)
	Sfx.playAt("ringStep", feet, 1)
end

local function step()
	local body = Bodies.mine()
	local humanoid = body and player.Character:FindFirstChildOfClass("Humanoid")
	if not humanoid or steps >= moves.step.most or not ActionState.isFree("dash") or not Abilities.use("RingStep") then
		return
	end
	steps += 1
	ActionState.begin("dash", { duration = 0.14 })
	local root = body.root
	root.AssemblyLinearVelocity = root.AssemblyLinearVelocity * FLAT * 0.7 + humanoid.MoveDirection * moves.step.ahead + UP * moves.step.up
	CameraFx.kick(-1.6, 0, 0)
	CameraFx.punchZoom(7)
	playStep(player, body)
end

function Rings.stepSeen(who)
	local body = Bodies.of(who.Character)
	if who ~= player and body then
		playStep(who, body)
	end
end

function Rings.start()
	RunService.PreSimulation:Connect(function()
		if CameraFx.grounded then
			steps, groundedAt = 0, os.clock()
		end
	end)
	UserInputService.JumpRequest:Connect(function()
		local now = os.clock()
		local isRepeat = now - askedAt < REPEATS
		askedAt = now
		local character = player.Character
		if not isRepeat and now - groundedAt > AIRBORNE and character and character:GetAttribute("Weapon") == "Rings" and not ActionState.isHeld() then
			step()
		end
	end)
end

return Rings
