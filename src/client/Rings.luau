--[[
	Six Vows, the legendary weapon: six rings that fly wherever they are sent.

	Click to throw, from each hand in turn, and hold to gather them all on one arm. A
	thrown ring has to come back before it can be thrown again; Rings.pool knows where
	they are. The skill keys turn them into a longsword (see Blade), set them circling
	(orbit) and call down the ultimate, and a second jump in mid-air kicks off them.

	How the rings fly is in RingRig. This decides when, and what it feels like.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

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
local RockFx = require(script.Parent.RockFx)
local ViewModel = require(script.Parent.ViewModel)
local Walls = require(script.Parent.Walls)
local WorldFx = require(script.Parent.WorldFx)

local moves = Weapons.Rings
local FLAT, UP = Vector3.new(1, 0, 1), Vector3.yAxis
local MOST_IMPACTS = 5 -- drawn along one line
local REPEATS = 0.12 -- a held jump key asks again faster than this
local AIRBORNE = 0.16 -- seconds off the ground before the rings can be kicked off

-- Camera kick (pitch, yaw, roll) as each throw is wound up, by its number. What the
-- shot itself does to the view is in Weapons.
local KICKS = { Vector3.new(-0.5, -1, -0.6), Vector3.new(-0.5, 1.2, 0.8), [0] = Vector3.new(-1.2, 1.2, 1.4) }
-- How heavy each kind of throw feels: shake, seconds the body is held still, and how
-- far the view is thrown open.
local WEIGHTS = {
	shot = { shake = 0.3, freeze = 0.05, zoom = 9 },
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

-- Rock does not glow: what the others light up, it tears dust and stones out of.
local function trailOfDust(muzzle, direction, reach, isBig)
	local step = if isBig then 9 else 7
	for index = 1, math.min(math.floor(reach / step), 7) do
		task.delay(index * step / moves.speed, RockFx.dust, muzzle + direction * index * step, if isBig then 4 else 2, if isBig then 4 else 2, 5)
	end
	if isBig then
		RockFx.debris(muzzle + direction * 5, direction, 8, 0.7, 34)
	end
end

-- What it looks like when a shot leaves: the air bursts open in front of the hand, and a
-- line is left hanging along the way it went.
local function blastOff(move, root, muzzle, direction, reach, element)
	local isBig = move.path ~= "shot"
	-- Far enough ahead to stay clear of the eyes in first person.
	local size = if isBig then 7 else 2.4
	local isRock = element.name == "Rock"
	if isRock then
		trailOfDust(muzzle, direction, reach, isBig)
	end
	hoopAt(muzzle + direction * 7, direction, size, if isRock then 0.12 elseif isBig then 0.4 else 0.18, 0.18, element.pale)
	if isRock and not isBig then
		return
	end
	if not isRock then
		hoopAt(muzzle + direction * 12, direction, size * 0.8, if isBig then 0.3 else 0.14, 0.22, element.neon)
	end
	Glow.streak(muzzle + direction * (reach / 2 + 2), direction, reach, if isBig then 0.5 else 0.2, if isBig then 0.1 else 0.04, element.pale)
	if isBig then
		-- The blow goes into the ground behind them too.
		Glow.flash(muzzle + direction * 3, element.glow, 30, 6, 0.2)
		Glow.dust(root.Position - UP * 2.6, 14, 5, 26, Vector2.new(80, 80))
		if isRock then
			return
		end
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

-- Strikes ----------------------------------------------------------------------------

-- How far a move gets and which walls it goes through, for damage that is ours.
local function lineOf(move, origin, direction)
	local walls = move.walls + (Loadout.pair("Rings", Data.element).walls or 0)
	return Walls.through(origin, direction, move.reach or moves.range, Data.wallPower("Rings") * move.damage, walls)
end

-- How fast rings come home, in studs a second.
local function homeSpeed(elementName)
	return moves.home * (Loadout.pair("Rings", elementName).recall or 1)
end

local function cameHome(ring, position)
	Sfx.play("ringHome", 0.55, 0.92 + 0.05 * (ring % 3))
	Glow.sparks(position, Elements.of(Data.element).pale, 3)
	CameraFx.kick(-0.25, 0, RingPool.sideOf(ring) * 0.3)
end

-- The view, the body and the legs all take the blow of letting go. share is how much of a
-- full charge there was to it.
local function recoil(move, body, direction, element, share)
	local weight = WEIGHTS[move.path]
	CameraFx.kick(move.kick * share, move.side * move.kick * 0.35 * share, -move.side * move.kick * 0.5 * share)
	CameraFx.shake(weight.shake * element.weight * share)
	CameraFx.punchZoom(weight.zoom * share)
	ViewModel.recoil((3 + 9 * weight.shake) * share, move.side * 2, (0.5 + 1.6 * weight.shake) * share)
	body:freeze(weight.freeze * element.weight * share)
	Recoil.shove(body.root, direction, move.recoil * share)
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

-- The moment the rings are let go.
local function fire(move, number, body, act, charge)
	local element = Elements.of(Data.element)
	local origin, direction = aimAt(move)
	Abilities.send("RingStrike", nil, origin, direction, number, charge, act.rings[1])
	local isBig = number == 0
	local share = if isBig then 0.5 + 0.5 * charge else 1
	local walls, reach = lineOf(move, origin, direction)
	local home = homeSpeed(Data.element)
	for _, ring in act.rings do
		pool:send(ring, os.clock(), RingPool.flight(reach, moves.speed, home))
	end
	RingRig.release(act, origin, direction, reach, moves.speed, home, cameHome)
	blastOff(move, body.root, origin + direction * 1.5 - UP * 0.6, direction, reach, element)
	recoil(move, body, direction, element, share)
	Sfx.play("ring" .. move.path, share, if move.side == -1 then 1.05 else 1)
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

-- body and action come from Striker, once it is clear that the throw can start.
local function throw(move, number, body, action, charge)
	local pace, root = Data.stats().pace, body.root
	local rings = pool:home(os.clock())
	if number > 0 then
		local ring, side = pool:next(os.clock())
		rings, move = { ring }, moves.combo[if side > 0 then 2 else 1] -- the hand whose turn it is
	end
	local act = { rings = rings, path = move.path, lasts = RingRig.LASTS[move.path], pace = pace, side = move.side, hitAt = move.hitAt }
	body:play(move.anim, pace)
	RingRig.play(body.model, act)
	Sfx.play("ringWind", if number == 0 then 0.5 else 0.6, 1.1 * (0.6 + 0.4 * pace))
	local kick = KICKS[number]
	CameraFx.kick(kick.X, kick.Y, kick.Z)

	if number == 0 and charge > 0.9 and Settings.get("cutscenes") then -- a glimpse from the side
		Cinema.play({
			{ start = 0, finish = move.hitAt / pace + 0.16, ease = "out", fov = { 74, 62 }, from = Vector3.new(8, 0.2, -1), to = Vector3.new(9.5, 0.6, 1), lookAt = Vector3.new(0, 0.6, -6) },
		}, root.CFrame, { quiet = true, weight = if View.firstPerson then 0.16 else 0.42, enter = 0.05 })
	end
	task.delay(move.hitAt / pace, function()
		if not action.alive then -- dodged out of, or knocked out
			RingRig.stop(body.model, move.path)
			return
		end
		ActionState.finish(action)
		fire(move, number, body, act, charge)
	end)
end

Rings.striker = Striker.new(moves, throw, {
	anim = "RingGather",
	sound = "ringCharge",
	full = "ringFull",
	onStart = function()
		RingRig.play(player.Character, { path = "gather", lasts = 60, full = moves.chargeTime / Data.stats().pace })
	end,
	onFull = function()
		CameraFx.kick(-0.5, 0, 0.5)
		CameraFx.shake(0.1)
	end,
	onStop = function()
		RingRig.stop(player.Character, "gather")
	end,
}, {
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

-- Somebody else's. Word of it comes as it is let go.
function Rings.struck(who, number, pace, direction, rings, charge)
	local body = Bodies.of(who.Character)
	if who == player or not body then
		return
	end
	local move = if number == 0 then moves.heavy else moves.combo[if RingPool.sideOf(rings[1]) > 0 then 2 else 1]
	local element, root = ElementFx.of(who), body.root
	local reach, eyes = move.reach or moves.range, root.Position + UP * 1.5
	local act = { rings = rings, path = move.path, lasts = RingRig.LASTS[move.path], pace = pace, side = move.side, hitAt = move.hitAt }
	body:play(move.anim, pace)
	RingRig.play(who.Character, act)
	RingRig.release(act, eyes, direction, reach, moves.speed, homeSpeed(element.name))
	blastOff(move, root, eyes, direction, reach, element)
	CameraFx.shakeFrom(eyes, WEIGHTS[move.path].shake * 0.7 * (if number == 0 then charge else 1), 50)
	Sfx.playAt("ring" .. move.path, root.Position, 0.9)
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
	Glow.flash(root.Position, element.glow, 26, 4, 0.25)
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
	WorldFx.slam(position - UP * 2.8, radius, element.glow)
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
