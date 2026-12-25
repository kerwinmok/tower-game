--[[
	What the elements look and sound like: every hit, the blast, the move and the
	dash of each one, trails on fists, and what burning and stunned enemies show.
]]

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Dashes = require(ReplicatedStorage.Shared.Dashes)
local Elements = require(ReplicatedStorage.Shared.Elements)
local CameraFx = require(script.Parent.CameraFx)
local Combo = require(script.Parent.Combo)
local FireFx = require(script.Parent.FireFx)
local Frames = require(script.Parent.Frames)
local Glow = require(script.Parent.Glow)
local LightFx = require(script.Parent.LightFx)
local Pool = require(script.Parent.Pool)
local Quality = require(script.Parent.Quality)
local RockFx = require(script.Parent.RockFx)
local Sfx = require(script.Parent.Sfx)
local Tongues = require(script.Parent.Tongues)
local WorldFx = require(script.Parent.WorldFx)
local create = require(script.Parent.Create)

local rgb, vec = Color3.fromRGB, Vector3.new
local LIGHT, FIRE, ROCK = Elements.list.Light, Elements.list.Fire, Elements.list.Rock
local UP = Vector3.yAxis
local BLACK = rgb(8, 6, 12)
local EMBER = "rbxasset://textures/particles/SquareParticle.png"
local ElementFx = {}

function ElementFx.of(player)
	return Elements.of(player and player:GetAttribute("Element"))
end

local function around(size)
	return vec(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * size
end

-- Sparks that rise off something burning.
local function embers(properties, parent)
	local emitter = create("ParticleEmitter", {
		Texture = EMBER, LightEmission = 1, LightInfluence = 0, Brightness = 4, Color = ColorSequence.new(FIRE.pale, FIRE.color), Size = NumberSequence.new(0.14, 0),
		Lifetime = NumberRange.new(0.5, 1.1), Acceleration = vec(0, 9, 0), Drag = 2, SpreadAngle = Vector2.new(40, 40), Rotation = NumberRange.new(0, 360), Enabled = false,
	}, nil)
	for name, value in properties do
		emitter[name] = value
	end
	emitter.Parent = parent
	return emitter
end

-- Hits ------------------------------------------------------------------------------

local hits = { Light = LightFx.hit, Rock = RockFx.hit }

function hits.Fire(position, isHeavy)
	FireFx.flames(position, if isHeavy then 20 else 8, if isHeavy then 3.4 else 1.9, if isHeavy then 20 else 11)
	Glow.sparks(position, FIRE.pale, if isHeavy then 14 else 6)
	FireFx.light(position, if isHeavy then 22 else 13, 3.5, 0.2)
end

-- A hit that landed. element is one from Elements.list, or Elements.none.
function ElementFx.hit(position, element, isHeavy, direction)
	WorldFx.hitSpark(position, isHeavy, element.pale)
	local more = hits[element.name]
	if more then
		more(position, isHeavy, direction)
	end
end

-- Punches ---------------------------------------------------------------------------

local swings = {}

function swings.Light(from, direction, reach, isHeavy)
	LightFx.spear(from + direction * reach * 0.3, from + direction * reach * 0.95, { size = if isHeavy then 2.2 else 1.2, fly = 0.04, hold = 0.01, lines = if isHeavy then 3 else 0 })
end

function swings.Fire(from, direction, reach, isHeavy) -- a tongue of flame, as far as the punch goes
	for step = 1, if isHeavy then 5 else 3 do
		local way = direction + around(if isHeavy then 0.7 else 0.4)
		Tongues.lick(from + direction * reach * 0.3, way, reach * (0.5 + 0.16 * step), if isHeavy then 1.5 else 0.8, 0.16 + 0.03 * step, direction * reach * 1.6)
	end
	FireFx.flames(from + direction * reach * 0.85, if isHeavy then 8 else 3, if isHeavy then 1.7 else 0.9, 6)
end

function swings.Rock(from, direction, reach, isHeavy)
	RockFx.dust(from + direction * reach * 0.7, if isHeavy then 7 else 4, if isHeavy then 3.2 else 1.9, 8)
	RockFx.debris(from + direction * reach * 0.45, direction, if isHeavy then 5 else 2, if isHeavy then 0.55 else 0.34, if isHeavy then 24 else 16)
end

-- What a punch throws out in front of it, whether or not it hits.
function ElementFx.punch(origin, direction, reach, element, isHeavy)
	local swing = swings[element.name]
	if swing then
		local across = direction:Cross(UP)
		local side = if across.Magnitude > 0.05 then across.Unit else Vector3.xAxis
		swing(origin - UP * 0.55 + side * 0.25, direction, reach, isHeavy)
	end
end

local fistTrails = {} -- [character] = { trails, swing }

local function fistTrailsOf(character)
	local known = fistTrails[character]
	if known then
		return known
	end
	known = { trails = {}, swing = 0 }
	for _, name in { "Right Arm", "Left Arm", "Right Leg" } do
		local limb = character:FindFirstChild(name)
		if limb then
			table.insert(known.trails, create("Trail", {
				Attachment0 = create("Attachment", { Position = vec(-0.36, -0.9, 0) }, limb),
				Attachment1 = create("Attachment", { Position = vec(0.36, -0.9, 0) }, limb),
				Lifetime = 0.16, LightEmission = 1, LightInfluence = 0, FaceCamera = true,
				Transparency = NumberSequence.new(0.25, 1), WidthScale = NumberSequence.new(1, 0), Enabled = false,
			}, limb))
		end
	end
	fistTrails[character] = known
	character.Destroying:Once(function()
		fistTrails[character] = nil
	end)
	return known
end

-- Light behind the fists (and the kicking foot) of a body for a moment.
function ElementFx.swing(player, duration)
	local character = player.Character
	if not character then
		return
	end
	local known, element = fistTrailsOf(character), ElementFx.of(player)
	known.swing += 1
	local this = known.swing
	for _, trail in known.trails do
		trail.Color = ColorSequence.new(element.pale, element.glow)
		trail.Enabled = true
	end
	task.delay(duration, function()
		if known.swing == this then
			for _, trail in known.trails do
				trail.Enabled = false
			end
		end
	end)
end

-- Bursts ----------------------------------------------------------------------------

-- shown is 1, or less for a burst so close to the camera that it would hide
-- everything.
local bursts = {}

function bursts.Light(position, radius, shown)
	LightFx.burst(position, radius, shown)
	Sfx.playAt("lightBurst", position, 1)
	CameraFx.shakeFrom(position, 0.4, 90)
end

function bursts.Fire(position, radius, shown)
	FireFx.burst(position, radius, shown)
	Sfx.playAt("fireBurst", position, math.min(0.5 + radius * 0.06, 1))
	CameraFx.shakeFrom(position, math.min(radius * 0.06, 0.55), 110)
end

function bursts.Rock(position, radius, shown)
	RockFx.shockwave(position, radius)
	Glow.flash(position, ROCK.color, radius * 2, 4 * shown, 0.25)
	Sfx.playAt("rockBurst", position, 1)
end

-- A lick of flame off something that flies along way.
function ElementFx.lick(position, isBig, way)
	local size = if isBig then 1.5 else 0.85
	Tongues.lick(position + around(size * 0.4), around(0.7) - way, size * 2.4, size * 0.7, 0.18 + math.random() * 0.1, way * 14)
end

function ElementFx.burst(name, position, radius)
	local distance = (Workspace.CurrentCamera.CFrame.Position - position).Magnitude
	bursts[name](position, radius, math.clamp((distance - 5) / (radius * 1.3), 0.12, 1))
end

-- Somebody came down hard on the ground.
function ElementFx.slam(position, radius, element)
	WorldFx.slam(position, radius, element.glow)
	if element == ROCK then
		RockFx.shockwave(position, radius * 0.7)
		Sfx.playAt("rockBurst", position, 0.9)
	end
end

-- Blasts ----------------------------------------------------------------------------

--[[
	An ability came straight out of a chain of hits: forks of black lightning with a
	bright edge, and more of everything the longer the chain was.
]]
function ElementFx.chained(position, element, hits)
	if hits == 0 then
		return
	end
	for _ = 1, hits + 1 do
		local at, way = position, around(2).Unit
		for _ = 1, 2 do
			local along = (way + around(1.5)).Unit * (1.3 + math.random() * 1.6)
			Glow.streak(at + along / 2, along, along.Magnitude, 0.17, 0.05, element.neon)
			Glow.streak(at + along / 2, along, along.Magnitude * 1.05, 0.08, 0.09, BLACK)
			at += along
		end
	end
	Glow.ring(position - UP * 2.5, 3 + 2 * hits, 0.3 + 0.2 * hits, 0.24, element.neon) -- over the ground
	Sfx.playAt("chained", position, 0.3 + 0.25 * hits, 0.9 + 0.07 * hits)
	if hits >= 3 then
		CameraFx.shakeFrom(position, 0.3, 50)
		Glow.flash(position, element.glow, 26, 5, 0.16)
	end
end

local function palmOf(weave)
	local side = weave.direction:Cross(UP)
	return weave.origin + weave.direction * 1.8 - UP * 0.55 - (if side.Magnitude > 0.05 then side.Unit else Vector3.xAxis) * 0.4
end

--[[
	Each gets a weave: player, isMine, isFirstPerson, root, origin, direction, to (where
	it ends), delay, hasHit, and chained (how many hits it came out of).
]]
local weaves = {}

function weaves.Light(weave) -- one spear, through rings that open up around it
	local from, to = palmOf(weave), weave.to
	LightFx.spear(from + weave.direction * 1.2, to, { size = if weave.isFirstPerson then 2.4 else 3, fly = 0.06, hold = 0.1, ring = if weave.isFirstPerson then 1.7 else 2.6, lines = 7 })
	Glow.motes(from, LIGHT.pale, 6, if weave.isFirstPerson then 0.12 else 0.4, 14)
	Glow.motes(to, LIGHT.glow, if weave.hasHit then 20 else 8, 0.8, 22)
	Glow.flash(to, LIGHT.glow, 24, 5, 0.16)
	if weave.hasHit then
		task.wait(0.05)
		LightFx.halo(to, weave.direction, 3.6, 0.22, 0.32, true)
		for index = 1, 5 do
			local angle = index / 5 * math.pi * 2 + math.random()
			local way = weave.root.CFrame:VectorToWorldSpace(vec(math.cos(angle), math.sin(angle), -0.4))
			Glow.streak(to + way * 2, way, 2.6, 0.07, 0.03, LIGHT.neon)
		end
	end
end

function weaves.Fire(weave) -- a sheet of flame, swept from right to left
	local from = palmOf(weave)
	for index = -2, 2 do
		task.delay((index + 2) * 0.012, function()
			local way = CFrame.Angles(0, math.rad(index * 17), 0) * weave.direction
			Tongues.lick(from + way * 1.2, way, 8.5 + math.random() * 2, 2.1, 0.26 + math.random() * 0.08, way * 16)
			Tongues.lick(from + way * 3 + UP * 0.4, way + UP * 0.25, 6, 1.5, 0.3, way * 20)
			FireFx.flames(from + way * 9, 5, 1.9, 9)
			if index % 2 == 0 then
				Glow.streak(from + way * 5, way, 8, 0.1, 0.02, FIRE.neon)
			end
		end)
	end
	Glow.sparks(from + weave.direction * 5, FIRE.pale, 16)
	FireFx.light(from + weave.direction * 5, 26, 5, 0.25)
	if weave.hasHit then
		FireFx.flames(weave.to, 16, 3, 16)
		Glow.halo(weave.to, 4.6, 0.45, 0.2, FIRE.neon)
	end
end

function weaves.Rock(weave) -- a boulder that tears up the ground, as far as the first wall
	local way = weave.direction * vec(1, 0, 1)
	way = if way.Magnitude > 0.05 then way.Unit else weave.root.CFrame.LookVector
	local from, info = weave.root.Position, ROCK.weave
	local walls = RaycastParams.new()
	walls.FilterType = Enum.RaycastFilterType.Include
	walls.FilterDescendantsInstances = { Workspace.Map, Workspace.Debris }
	local wall = Workspace:Raycast(from, way * info.reach, walls)
	local reach = if wall then math.max(wall.Distance, 4) else info.reach
	local met = {}
	for index, mob in Combo.onLine(from, way, reach, info.width) do
		met[index] = math.max(mob.distance, 2)
	end
	RockFx.line(from, way, reach, info.speed, met)
end

function ElementFx.weave(name, weave)
	local element = Elements.list[name]
	if weave.isMine then
		Sfx.play("weave" .. name, 1, 0.97 + 0.04 * weave.chained)
	else
		Sfx.playAt("weave" .. name, weave.origin, 0.9)
	end
	task.wait(weave.delay)
	weaves[name](weave)
	ElementFx.chained(if weave.hasHit then weave.to else palmOf(weave) + weave.direction * 3, element, weave.chained)
	if weave.isMine then
		CameraFx.kick(1.6, 1.4, 1.2)
		CameraFx.punchZoom(-6 - 2 * weave.chained)
		CameraFx.shake(0.16 + 0.05 * weave.chained)
		if weave.hasHit then
			Sfx.play("hit" .. name, 1)
		end
	end
end

-- Moves -----------------------------------------------------------------------------

--[[
	Each gets a cast: player, isMine, isFirstPerson, isLeft, root, origin, direction, tuning,
	and isAlive, which turns false if it is cut short.
]]
local casts = {}

function casts.Light(cast)
	local tuning, direction = cast.tuning, cast.direction
	local side = direction:Cross(UP)
	side = if side.Magnitude > 0.05 then side.Unit else Vector3.xAxis
	local above = side:Cross(direction).Unit
	local offset = cast.origin - cast.root.Position
	for index = 1, tuning.strikes do
		task.delay(index * tuning.every, function()
			if not cast.isAlive() then
				return
			end
			local origin = cast.root.Position + offset
			local spread = side * (math.random() - 0.5) * 6 + above * ((math.random() - 0.5) * 3.6 - 0.3)
			local from = origin + direction * 3 + spread * 0.3 - above * 0.5
			local to = origin + direction * tuning.reach * (0.8 + math.random() * 0.2) + spread
			LightFx.spear(from, to, { size = 1.5, fly = 0.04, hold = 0.03, lines = 1 })
			LightFx.halo(to, direction, 1.8, 0.12, 0.16, false)
			Glow.motes(to, LIGHT.glow, 4, 0.5, 16)
			if index % 3 == 1 then
				Glow.flash(to, LIGHT.glow, 16, 4, 0.1)
				if not cast.isFirstPerson then -- it would fill the screen from inside
					Glow.ghost(cast.player.Character, LIGHT.glow, 0.16)
				end
			end
			local pitch = 0.95 + index * 0.035 -- climbs as it goes
			if cast.isMine then
				Sfx.play("lightStrike", 0.8, pitch)
				CameraFx.kick((math.random() - 0.5) * 0.7, (index % 2 - 0.5) * 1.5, (index % 2 - 0.5) * 1.6)
				CameraFx.shake(0.07)
			else
				Sfx.playAt("lightStrike", origin, 0.8, pitch)
			end
		end)
	end
end

local balls = Pool.new(12, function()
	local ball = create("Part", {
		Name = "Fireball", Shape = Enum.PartType.Ball, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false,
		Material = Enum.Material.Neon, Color = rgb(255, 192, 112), Size = Vector3.one * 1.5, Transparency = 1, CFrame = CFrame.new(0, -200, 0),
	}, Glow.folder)
	local sparks = embers({ Rate = 24, Speed = NumberRange.new(1, 6), SpreadAngle = Vector2.new(180, 180) }, ball)
	local light = create("PointLight", { Color = FIRE.color, Range = 22, Brightness = 5, Enabled = false }, ball)
	local item = { ball = ball, tail = FireFx.tail(ball, 1), sparks = sparks, light = light, way = Vector3.zAxis }
	item.flames = { -- they start all around the front of it and are swept back
		Enabled = false, part = ball, count = 13, seconds = { 0.16, 0.32 }, long = { 3.2, 6.4 }, wide = { 1.3, 2.2 }, flecks = 0.4,
		spot = function()
			local angle, back = math.random() * math.pi * 2, math.random()
			local out = CFrame.lookAlong(Vector3.zero, item.way):VectorToWorldSpace(vec(math.cos(angle), math.sin(angle), 0))
			return out * (0.45 + 0.4 * back) + item.way * (0.9 - 1.7 * back), out * (0.75 - 0.35 * back) - item.way
		end,
	}
	return item
end)

local CLEAR = 11 -- studs from your own eyes at which a fireball catches fire

local flying = {} -- [player] = { [shot] = the flight of that ball }

local function hideBall(item)
	item.ball.Transparency, item.sparks.Enabled, item.light.Enabled = 1, false, false
	FireFx.setTail(item.tail, false)
	Tongues.stop(item.flames)
	task.delay(0.45, function()
		item.ball.CFrame = CFrame.new(0, -200, 0)
		balls:give(item)
	end)
end

--[[
	Follows the same path as the server's. Our own bursts at once where it lands on
	this screen; for anybody else's the server says when and where.
]]
local function fly(cast, shot, direction)
	local tuning = cast.tuning
	local item = balls:take()
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { Workspace.Map, Workspace.Debris, Workspace.Mobs }
	local start = cast.root.Position + cast.origin - cast.startedAt
	local side = direction:Cross(UP)
	local hand = (if side.Magnitude > 0.05 then side.Unit else Vector3.xAxis) * (if cast.isLeft then -1.1 else 1.1) - UP * 0.7
	local last, ended = start, nil
	if item then
		item.way = direction
		item.ball.CFrame = CFrame.new(start + hand + direction * 2)
		item.ball.Transparency = 0
		item.sparks.Rate = 24 * Quality.now.particles
		item.sparks.Enabled, item.light.Enabled = true, Quality.now.lights > 0
	end
	local seconds = tuning.range / tuning.speed
	local flight
	flight = Frames.run(seconds, function(progress)
		if ended then
			return
		end
		local distance = progress * tuning.range
		local now = start + direction * distance
		local hit = Workspace:Spherecast(last, 1.2, now - last, params)
		if hit then
			ended = last + direction * hit.Distance
			Frames.stop(flight)
			return
		end
		last = now
		if item then -- leaves from the hand and eases onto the line
			item.ball.CFrame = CFrame.new(now + hand * math.max(1 - distance / 22, 0))
			local grown = if cast.isFirstPerson then math.clamp(distance / CLEAR, 0.22, 1) else 1
			item.ball.Size = Vector3.one * (1.2 + math.random() * 0.4) * grown
			FireFx.sway(item.tail, item.ball.Position, direction)
			if not item.tail.isOn and distance > (if cast.isFirstPerson then CLEAR else 2) then -- it would hide the view any nearer
				FireFx.setTail(item.tail, true)
				Tongues.burn(item.flames)
				item.flames.Enabled = true
			end
			item.light.Brightness = 4 + 2.5 * math.random()
		end
	end, function()
		if item then
			hideBall(item)
		end
		if cast.isMine then
			ElementFx.burst("Fire", ended or last, tuning.radius)
		end
	end)
	if not cast.isMine then
		flying[cast.player] = flying[cast.player] or {}
		flying[cast.player][shot] = flight
	end
end

-- A fireball of somebody else's reached something.
function ElementFx.landed(player, shot)
	local flight = flying[player] and flying[player][shot]
	if flight then
		flying[player][shot] = nil
		Frames.stop(flight)
	end
end

function casts.Fire(cast)
	local tuning = cast.tuning
	local hand = cast.root.Position + cast.root.CFrame.RightVector * (if cast.isLeft then -1.4 else 1.4) + UP
	if not cast.isMine or not cast.isFirstPerson then
		FireFx.flames(hand, 12, 1.5, 4) -- gathers in the hand
	end
	Glow.flash(hand, FIRE.color, 16, 4, 0.2)
	if cast.isMine then
		Sfx.play("fireCast", 1)
	else
		Sfx.playAt("fireCast", cast.origin, 1)
	end
	task.delay(tuning.throwAt, function()
		if not cast.isAlive() then
			return
		end
		for shot = 1, tuning.shots do
			fly(cast, shot, CFrame.Angles(0, math.rad((shot - (tuning.shots + 1) / 2) * tuning.spread), 0) * cast.direction)
		end
		if cast.isMine then
			CameraFx.kick(-1.4, if cast.isLeft then 2 else -2, if cast.isLeft then 1.6 else -1.6)
			CameraFx.punchZoom(-7)
			CameraFx.shake(0.25)
		end
	end)
end

function casts.Rock(cast)
	local tuning, root = cast.tuning, cast.root
	local feet = root.Position - UP * 2.9
	RockFx.dust(feet, 10, 4, 14, Vector2.new(75, 75))
	if cast.isMine then
		Sfx.play("rockCast", 1)
	else
		Sfx.playAt("rockCast", feet, 1)
	end
	local goal = if cast.isFirstPerson then cast.direction * vec(2.4, 0, 2.4) - UP * 0.9 else UP * 0.4
	RockFx.gather(root, goal, tuning.landAt + 0.12, cast.isFirstPerson)
	task.delay(tuning.landAt, function()
		if not cast.isAlive() then
			return
		end
		ElementFx.burst("Rock", root.Position, tuning.radius)
		if cast.isMine then
			CameraFx.kick(-3, 0, 0)
			CameraFx.punchZoom(-9)
		end
		if tuning.heals then
			Glow.motes(root.Position, rgb(150, 255, 150), 18, 0.7, 10)
		end
	end)
end

function ElementFx.cast(name, cast)
	cast.startedAt = cast.root.Position
	casts[name](cast)
end

-- Dashes ----------------------------------------------------------------------------

local lines = Pool.new(8, function()
	local part = create("Part", {
		Name = "Flames", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Transparency = 1, CFrame = CFrame.new(0, -200, 0),
	}, Glow.folder)
	local flames = {
		Enabled = false, part = part, count = 10, seconds = { 0.35, 0.7 }, long = { 2, 4.6 }, wide = { 0.9, 1.7 }, flecks = 0.3, isLoose = true,
		spot = function()
			return vec(math.random() - 0.5, 0, math.random() - 0.5) * part.Size
		end,
	}
	return { part = part, flames = flames, sparks = embers({ Speed = NumberRange.new(3, 9), SpreadAngle = Vector2.new(18, 18) }, part) }
end)

-- Flames on the ground along a line.
local function burnLine(from, to, seconds)
	local item = (to - from).Magnitude > 1 and lines:take()
	if not item then
		return
	end
	item.part.Size = vec(2.4, 0.2, (to - from).Magnitude)
	item.part.CFrame = CFrame.lookAt((from + to) / 2, to) - UP * 2.8
	item.flames.count = math.clamp(math.floor(item.part.Size.Z * 0.75), 5, 20)
	item.flames.Enabled = true
	Tongues.burn(item.flames)
	item.sparks.Rate = 2 * item.part.Size.Z * Quality.now.particles
	item.sparks.Enabled = true
	FireFx.light((from + to) / 2, 26, 4, seconds)
	task.delay(seconds, function()
		Tongues.stop(item.flames)
		item.sparks.Enabled = false
		task.wait(0.8)
		lines:give(item)
	end)
end

local dashes = {}

function dashes.LightDash(root, direction, dash)
	local from = root.Position
	Glow.motes(from, LIGHT.glow, 14, 0.7, 16)
	LightFx.halo(from, direction, 3.4, 0.2, 0.3, true)
	task.wait(dash.duration)
	local way = root.Position - from
	if way.Magnitude > 2 then
		LightFx.spear(from, root.Position + way.Unit * 1.5, { size = 3, fly = 0.03, hold = 0.08, ring = 2.6, lines = 5 })
	end
	Glow.ring(root.Position - UP * 2, 5, 0.4, 0.2, LIGHT.glow)
end

function dashes.FireDash(root, direction, dash)
	local from = root.Position
	FireFx.flames(from - UP * 1.5, 14, 2.6, 12)
	task.wait(dash.duration)
	burnLine(from, root.Position, dash.trail.lasts)
end

function dashes.RockDash(root, direction, dash) -- like a boulder, with the ground thrown up behind it
	local started, threw = os.clock(), 0
	local isInside = (Workspace.CurrentCamera.CFrame.Position - root.Position).Magnitude < 4
	local boulder = RockFx.boulder(3.6)
	if boulder then
		boulder:grow(if isInside then 0.02 else 0.55) -- only the dust, from the inside
	end
	while os.clock() - started < dash.duration and root.Parent do
		local feet = root.Position - UP * 2.4
		if boulder then
			boulder:move(feet + direction * (if isInside then -2 else 1.4) + UP * 0.6, direction)
		end
		if os.clock() - threw > 0.07 then
			threw = os.clock()
			RockFx.debris(feet, UP * 0.6 - direction * 0.4, 3, 0.7, 20)
			RockFx.dust(feet, 4, 3.5, 12, Vector2.new(60, 60))
		end
		task.wait()
	end
	if boulder then
		boulder:smash(direction)
	end
	Sfx.playAt("hitRock", root.Position, 0.9)
end

-- Runs next to the usual trails and afterimages.
function ElementFx.dash(root, name, direction)
	if dashes[name] then
		task.spawn(dashes[name], root, direction, Dashes.list[name])
	end
end

-- Burning -----------------------------------------------------------------------------

local function watchBurning(model)
	local fire, sparks
	local function refresh()
		local isBurning = model:GetAttribute("Burning") == true
		if isBurning and not fire then
			local torso = model:FindFirstChild("Torso")
			if not torso then
				return
			end
			local size = model:GetScale()
			fire = Tongues.burn({
				part = torso, count = 5, seconds = { 0.3, 0.6 }, long = { 1.4 * size, 2.6 * size }, wide = { 0.6 * size, 1 * size },
				spot = function()
					return around(2 * size) * vec(1, 1, 0.8)
				end,
			})
			sparks = embers({ Speed = NumberRange.new(2, 7) }, torso)
		end
		if fire then
			sparks.Rate = 10 * Quality.now.particles
			fire.Enabled, sparks.Enabled = isBurning, isBurning
		end
	end
	model:GetAttributeChangedSignal("Burning"):Connect(refresh)
	refresh()
end

-- Stunned ----------------------------------------------------------------------------

-- Three stars go round the head of an enemy for as long as it is stunned.
local function watchStunned(model)
	local isTurning = false
	local function left()
		return (model:GetAttribute("Stunned") or 0) - Workspace:GetServerTimeNow()
	end
	model:GetAttributeChangedSignal("Stunned"):Connect(function()
		local head = model:FindFirstChild("Head")
		if isTurning or not head or left() <= 0 then
			return
		end
		isTurning = true
		local color = LIGHT.neon
		local size = model:GetScale()
		local stars = {}
		for index = 1, 3 do
			stars[index] = Glow.part(color)
		end
		local started = os.clock()
		while left() > 0 and head.Parent and #stars > 0 do
			local time = os.clock() - started
			for index, star in stars do
				local angle = time * 7 + index / 3 * math.pi * 2
				star.Size = Vector3.one * 0.15 * size * math.min(left() * 6, 1)
				star.CFrame = CFrame.new(head.Position + vec(math.cos(angle) * 0.95, 1.15 + math.sin(angle * 2) * 0.12, math.sin(angle) * 0.95) * size) * CFrame.Angles(time * 6, time * 5, 0)
			end
			task.wait()
		end
		for _, star in stars do
			Glow.give(star)
		end
		isTurning = false
	end)
end

function ElementFx.start()
	FireFx.start()
	RockFx.start()
	local function watch(model)
		watchBurning(model)
		watchStunned(model)
	end
	CollectionService:GetInstanceAddedSignal("Mob"):Connect(watch)
	for _, model in CollectionService:GetTagged("Mob") do
		watch(model)
	end
	Players.PlayerRemoving:Connect(function(player)
		flying[player] = nil
	end)
end

return ElementFx
