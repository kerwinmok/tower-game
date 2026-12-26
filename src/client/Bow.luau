--[[
	Longwatch, the bow. Hold to draw and let go to shoot: the further it is drawn, the
	faster the arrow flies and the harder it hits. The skill keys fire a fan of arrows
	(volley), bring them down on a circle from above (rain) and loose the ultimate.

	What the arrows are depends on the element in use. That is all in shared/Loadout; how
	they fly is in ArrowFx, and how the bow is held in BowState and BowRig.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Catalog = require(ReplicatedStorage.Shared.Catalog)
local Elements = require(ReplicatedStorage.Shared.Elements)
local Limbs = require(ReplicatedStorage.Shared.Limbs)
local Quiver = require(ReplicatedStorage.Shared.Quiver)
local Weapons = require(ReplicatedStorage.Shared.Weapons)
local Abilities = require(script.Parent.Abilities)
local ActionState = require(script.Parent.ActionState)
local ArrowFx = require(script.Parent.ArrowFx)
local Bodies = require(script.Parent.Bodies)
local BowState = require(script.Parent.BowState)
local CameraFx = require(script.Parent.CameraFx)
local Cinema = require(script.Parent.Cinema)
local Combo = require(script.Parent.Combo)
local Data = require(script.Parent.Data)
local ElementFx = require(script.Parent.ElementFx)
local Glow = require(script.Parent.Glow)
local ImpactFrames = require(script.Parent.ImpactFrames)
local Recoil = require(script.Parent.Recoil)
local Settings = require(script.Parent.Settings)
local Sfx = require(script.Parent.Sfx)
local Smear = require(script.Parent.Smear)
local Striker = require(script.Parent.Striker)
local View = require(script.Parent.View)
local ViewModel = require(script.Parent.ViewModel)
local Walls = require(script.Parent.Walls)

local bow, between = Weapons.Bow, Weapons.between
local vec, UP = Vector3.new, Vector3.yAxis
local TAP = 0.11 -- seconds; a quick click still draws this long
local EYES = UP * 1.5

local player = Players.LocalPlayer

local Bow = {}

local drawing -- { action, body, started, full, isReady }
local isHeld = false
local nextAt = 0
local hum

-- Seconds a full draw takes.
local function drawTime()
	return bow.drawTime * (if Catalog.isEvolved(Data.owned, "Bow") then 0.75 else 1) / Data.stats().pace
end

-- How far the bow is drawn, from 0 to 1, or nil while it is not. Then whether it is full.
function Bow.drawn()
	if not drawing then
		return nil, false
	end
	return math.clamp((os.clock() - drawing.started) / drawing.full, 0, 1), drawing.isReady
end

-- Where on the screen an arrow leaves from.
local function muzzleOf(body)
	if body.model == player.Character and ViewModel.bow then
		return (ViewModel.bow * CFrame.new(0, 0, -0.5)).Position
	end
	local arm = Limbs.mount(body.model, "Left Arm")
	return if arm then (arm.CFrame * CFrame.new(0, -1.6, 0)).Position else body.root.Position + EYES
end

-- What is seen of one arrow. For our own beams the walls they go through are known too.
local function show(who, body, element, origin, direction, spec)
	local isMine = who == player
	local shot = { element = element, spec = spec, origin = origin, direction = direction, muzzle = muzzleOf(body), isMine = isMine }
	if spec.kind == "beam" then
		local power = if isMine then Data.wallPower("Bow") * spec.wallDamage else 0
		local walls, reach = Walls.through(origin, direction, spec.reach, power, spec.walls or 1)
		shot.reachSeen = reach
		for _, wall in walls do
			Glow.sparks(wall.position, element.pale, 10)
			Glow.dust(wall.position - direction * 2, 5, 4, 18)
			Sfx.playAt("ringPierce", wall.position, 0.6, 1.3)
		end
	end
	ArrowFx.shoot(shot)
end

-- The basic shot --------------------------------------------------------------------

local function loose()
	local drawn = drawing
	if not drawn or drawn.isLoosed then
		return
	end
	drawn.isLoosed = true
	local charge = math.max((Bow.drawn()), bow.least)
	local body, pace = drawn.body, Data.stats().pace
	local element = Elements.of(Data.element)
	local origin, direction = View.aim(bow.range)
	ActionState.finish(drawn.action)
	nextAt = os.clock() + bow.rest / pace

	Abilities.send("BowShot", nil, origin, direction, charge)
	local spec = Quiver.shot(Data.element, charge, Data.stats().reach)
	spec.isBasic = true
	show(player, body, element, origin, direction, spec)
	ArrowFx.release(muzzleOf(body), direction, element, charge)
	BowState.play(body.model, "loose", charge)
	body:play("BowRelease", pace)

	-- The kick of it.
	local kick = between(bow.kick, charge)
	CameraFx.kick(kick, (math.random() - 0.5) * kick * 0.6, -kick * 0.45)
	CameraFx.punchZoom(4 + 9 * charge)
	CameraFx.shake(0.06 + 0.24 * charge ^ 2)
	ViewModel.recoil(2 + 5 * charge, -1.2 * charge, 0.4 + 1.1 * charge)
	Recoil.shove(body.root, direction, between(bow.recoil, charge ^ 2) * element.weight)
	Sfx.play("bowLoose", 0.55 + 0.45 * charge, 1.18 - 0.28 * charge)
	Sfx.play("bowLoose" .. element.name, 0.35 + 0.65 * charge, 1.1 - 0.15 * charge)
	if charge >= 0.98 then
		Sfx.play("bowHeavy", 0.8)
	end
end

local function begin()
	local body = Bodies.mine()
	if drawing or not body or body.model:GetAttribute("Weapon") ~= "Bow" then
		return
	end
	local mine = { body = body, started = os.clock(), full = drawTime() }
	mine.action = ActionState.begin("attack", {
		onStop = function()
			drawing = nil
			if not mine.isLoosed then -- called off
				body:stop("BowDraw")
				BowState.stop(body.model, "draw")
				Data.ask("draw", false)
			end
		end,
	})
	if not mine.action then
		return
	end
	drawing = mine
	body:play("BowDraw", bow.drawTime / mine.full)
	BowState.play(body.model, "draw", mine.full)
	Data.ask("draw", true)
	Sfx.play("bowDraw", 0.8, 0.72 / mine.full)
	if not isHeld then
		task.delay(TAP, function()
			if drawing == mine then
				loose()
			end
		end)
	end
end

local function left()
	return nextAt - os.clock()
end

function Bow.press()
	isHeld = true
	if not drawing then
		Combo.press("attack", begin, left)
	end
end

function Bow.release()
	isHeld = false
	local mine = drawing
	if mine then
		task.delay(math.max(TAP - (os.clock() - mine.started), 0), function()
			if drawing == mine then
				loose()
			end
		end)
	end
end

function Bow.cancel()
	isHeld = false
	if drawing then
		ActionState.finish(drawing.action)
	end
end

-- While it is drawn: the hum climbs, the view narrows, and a click and a flash say that it
-- will not get any stronger.
local function step(dt)
	local charge = Bow.drawn()
	local pull = if charge then bow.pull * charge ^ 1.4 else 0
	CameraFx.pull += (pull - CameraFx.pull) * math.min(dt * (if charge then 14 else 26), 1)
	if not charge then
		if hum and hum.Volume > 0 then
			hum.Volume = 0
		end
		return
	end
	hum = hum or Sfx.loop("bowHum")
	hum.Volume = 0.05 + 0.3 * charge
	hum.PlaybackSpeed = 0.7 + 1.15 * charge ^ 1.2 + (if drawing.isReady then 0.03 * math.sin(os.clock() * 40) else 0)
	local held = os.clock() - drawing.started - drawing.full
	if held > 0 and not drawing.isReady then
		drawing.isReady = true
		local element = Elements.of(Data.element)
		Sfx.play("bowReady", 0.9)
		CameraFx.punchZoom(-3)
		local muzzle = muzzleOf(drawing.body)
		Glow.motes(muzzle, element.pale, 8, 0.12, 3)
		Glow.flash(muzzle, element.glow, 12, 3, 0.16)
	elseif held > bow.ready then -- the arms begin to shake
		CameraFx.shake(dt * 0.9 * math.min((held - bow.ready) / 2, 1))
	end
end

-- Somebody else's.
function Bow.arrowSeen(who, origin, direction, charge)
	local body = Bodies.of(who.Character)
	if who == player or not body then
		return
	end
	local element = ElementFx.of(who)
	show(who, body, element, origin, direction, Quiver.shot(element.name, charge, 1))
	ArrowFx.release(muzzleOf(body), direction, element, charge)
	BowState.play(body.model, "loose", charge)
	body:play("BowRelease")
	Sfx.playAt("bowLoose", body.root.Position, 0.5 + 0.5 * charge, 1.18 - 0.28 * charge)
	Sfx.playAt("bowLoose" .. element.name, body.root.Position, 0.8 * charge)
end

local function watchDraw(who)
	local function watch(character)
		character:GetAttributeChangedSignal("Drawing"):Connect(function()
			local body = Bodies.of(character)
			if who == player or not body then
				return
			elseif character:GetAttribute("Drawing") then
				body:play("BowDraw")
				BowState.play(character, "draw", bow.drawTime)
			else
				body:stop("BowDraw")
				BowState.stop(character, "draw")
			end
		end)
	end
	who.CharacterAdded:Connect(watch)
	if who.Character then
		watch(who.Character)
	end
end

-- The fan ----------------------------------------------------------------------------

local function playVolley(who, body, origin, direction, isEvolved, power)
	local element, isMine = ElementFx.of(who), who == player
	local offset = origin - body.root.Position
	body:play("BowVolley")
	BowState.play(body.model, "volley")
	if isMine then
		Sfx.play("bowDraw", 0.7, 2.2)
	end
	for fan = 1, if isEvolved then 2 else 1 do
		task.wait(if fan == 1 then bow.volley.drawFor else 0.24)
		if not body.root.Parent or body.isDown then
			return
		end
		local muzzle = muzzleOf(body)
		for _, arrow in Quiver.volley(element.name, direction, power) do
			show(who, body, element, body.root.Position + offset, arrow.direction, arrow.spec)
		end
		ArrowFx.release(muzzle, direction, element, 0.9)
		if isMine then
			CameraFx.kick(1.4, 0, if fan == 1 then 3 else -3)
			CameraFx.punchZoom(12)
			CameraFx.shake(0.3)
			ViewModel.recoil(4, 0, 1.3)
			Recoil.shove(body.root, direction, 10)
			Sfx.play("bowVolley", 1)
			Sfx.play("bowLoose" .. element.name, 1)
		else
			Sfx.playAt("bowVolley", muzzle, 1)
		end
	end
end

-- Starts one of the skills. Returns where it is aimed, or nil.
local function beginSkill(name, tuning)
	local body = Bodies.mine()
	if not body or not ActionState.canBegin("skill") then
		return nil
	end
	local origin, direction = View.aim(tuning.reach)
	if not Abilities.use(name, nil, origin, direction) then
		return nil
	end
	local chained = Combo.spend()
	ActionState.begin("skill", { duration = tuning.duration, frees = tuning.frees })
	Striker.flow(tuning.frees)
	nextAt = os.clock() + tuning.frees
	ElementFx.chained(origin + direction * 3, Elements.of(Data.element), chained)
	return body, origin, direction
end

function Bow.volley()
	local body, origin, direction = beginSkill("BowVolley", bow.volley)
	if body then
		playVolley(player, body, origin, direction, Catalog.isEvolved(Data.owned, "BowVolley"), 1)
	end
end

function Bow.volleySeen(who, origin, direction, isEvolved)
	local body = Bodies.of(who.Character)
	if who ~= player and body then
		playVolley(who, body, origin, direction, isEvolved, 1)
	end
end

-- From above -------------------------------------------------------------------------

local function playRain(who, body)
	local element = ElementFx.of(who)
	body:play("BowRain")
	BowState.play(body.model, "rain")
	task.wait(bow.rain.drawFor)
	if not body.root.Parent or body.isDown then
		return
	end
	local muzzle = muzzleOf(body)
	for index = 1, 4 do -- away into the sky
		local way = (UP + vec(math.random() - 0.5, 0, math.random() - 0.5) * 0.24).Unit
		Glow.streak(muzzle + way * (18 + index * 6), way, 38, 0.2, 0.06, if index % 2 == 0 then element.pale else element.neon)
	end
	ArrowFx.release(muzzle, UP, element, 1)
	if who == player then
		CameraFx.kick(-2.4, 0, 0)
		CameraFx.punchZoom(9)
		ViewModel.recoil(-5, 0, 0.8)
		Sfx.play("bowVolley", 0.9, 0.85)
	else
		Sfx.playAt("bowVolley", muzzle, 0.9, 0.85)
	end
end

function Bow.rain()
	local body = beginSkill("BowRain", bow.rain)
	if body then
		playRain(player, body)
	end
end

-- The server chose where it comes down, for everyone. Our own bow has long moved by then.
function Bow.rainSeen(who, elementName, centre, seed, more)
	local element = Elements.of(elementName)
	task.spawn(ArrowFx.rain, element, Quiver.rain(elementName), centre, seed, more, who == player)
	local body = Bodies.of(who.Character)
	if who ~= player and body then
		playRain(who, body)
	end
end

-- The ultimate -----------------------------------------------------------------------

local ultimate -- our own, while it lasts

local function filmHorizon(root, direction)
	if not Settings.get("cutscenes") then
		return nil
	end
	local timing = bow.horizonTiming
	local flat = direction * vec(1, 0, 1)
	local on = CFrame.lookAlong(root.Position, if flat.Magnitude > 0.05 then flat.Unit else root.CFrame.LookVector)
	View.showBody("horizon", true)
	return Cinema.play({
		{ start = 0, finish = 0.62, ease = "whip", fov = { 104, 78 }, roll = { -24, -5 }, shake = 0.5, from = vec(-6, -2.2, -5.4), to = vec(-3.4, -1.6, -4.8), lookAt = vec(0, 0.3, 0) },
		{ start = 0.62, finish = timing.releaseAt - 0.02, ease = "even", fov = { 86, 70 }, roll = { 12, 5 }, shake = 0.3, from = vec(1.7, 1, -3.4), to = vec(1.4, 0.9, -2.9), lookAt = vec(0.1, 0.9, 0) },
		{ start = timing.releaseAt - 0.02, finish = timing.duration - Cinema.LEAVE, ease = "whip", fov = { 112, 80 }, roll = { 20, 0 }, shake = 0.8, from = vec(1.4, 0.4, 3.2), to = vec(3.6, 2.4, 9.5), lookAt = vec(0, 2, -40) },
	}, on, { hint = "Last Horizon" })
end

local function playHorizon(who, body, origin, direction, width)
	local element, isMine = ElementFx.of(who), who == player
	local timing = bow.horizonTiming
	local offset = origin - body.root.Position
	body:play("BowHorizon")
	BowState.play(body.model, "horizon")
	Sfx.playAt("bowHorizonDraw", body.root.Position, 1)
	local feet = body.root.Position - UP * 2.7
	Glow.ring(feet, 9, 0.8, 0.4, element.neon)
	for beat = 1, 4 do -- light is drawn in along the arrow
		task.delay(beat * 0.26, function()
			if body.root.Parent and not body.isDown then
				local tip = muzzleOf(body) + direction * 2
				Glow.arc(CFrame.lookAlong(tip, direction) * CFrame.Angles(-math.pi / 2, 0, 0), math.pi, 6 - beat, 0.6, 0.2, 0.22, if beat % 2 == 0 then element.accent else element.neon)
				Glow.motes(tip, element.pale, 8, 0.4, 7)
				Glow.dust(feet, 3, 3, 10, Vector2.new(80, 80))
			end
		end)
	end
	task.wait(timing.releaseAt)
	if not body.root.Parent or body.isDown then
		return
	end
	local from, muzzle = body.root.Position + offset, muzzleOf(body)
	ArrowFx.horizon(element, muzzle, from, direction, { reach = bow.horizon.reach, speed = bow.horizon.speed, width = width })
	Glow.ring(feet, 20, 1.6, 0.4, element.neon)
	Glow.dust(feet, 22, 7, 34, Vector2.new(80, 80))
	Sfx.playAt("bowHorizon", from, 1.4)
	if isMine then
		CameraFx.kick(6, 1, -3)
		CameraFx.punchZoom(26)
		CameraFx.shake(1)
		ViewModel.recoil(12, -3, 2.4)
		ImpactFrames.play(-1, {}, 1.3)
		Recoil.shove(body.root, direction, bow.horizon.recoil)
	end
end

function Bow.horizon()
	local body = Bodies.mine()
	if ultimate or not body or not ActionState.canBegin("ultimate") then
		return
	end
	local tuning = if Catalog.isEvolved(Data.owned, "BowHorizon") then bow.horizon.evolved else bow.horizon
	local origin, direction = View.aim(tuning.reach)
	local action, film
	local isUsed = Abilities.use("BowHorizon", {
		undo = function()
			ActionState.finish(action)
		end,
	}, origin, direction)
	if not isUsed then
		return
	end
	action = ActionState.begin("ultimate", {
		duration = bow.horizonTiming.duration, holds = true,
		onStop = function()
			ultimate = nil
			View.showBody("horizon", false)
			if film then
				Cinema.stop(film)
			end
		end,
	})
	ultimate = action
	film = filmHorizon(body.root, direction)
	task.delay(bow.horizonTiming.releaseAt - 0.02 - Smear.LEAD, function()
		if film and Cinema.isPlaying() then
			Smear.play(ElementFx.of(player).glow, 0)
		end
	end)
	task.delay(bow.horizonTiming.duration - Cinema.LEAVE + 0.1, function()
		if ultimate == action then
			View.showBody("horizon", false) -- before the camera comes back into their head
		end
	end)
	playHorizon(player, body, origin, direction, tuning.width)
end

function Bow.horizonSeen(who, origin, direction, width)
	local body = Bodies.of(who.Character)
	if who ~= player and body then
		playHorizon(who, body, origin, direction, width)
	end
end

function Bow.start()
	Players.PlayerAdded:Connect(watchDraw)
	for _, who in Players:GetPlayers() do
		watchDraw(who)
	end
	ActionState.onReset(function()
		isHeld, nextAt = false, 0
	end)
	RunService.PreRender:Connect(step)
end

return Bow
