--[[
	What the elements look and sound like: every hit, the move and the dash of
	each one, trails on fists, and flames on whatever is burning.
]]

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Dashes = require(ReplicatedStorage.Shared.Dashes)
local Elements = require(ReplicatedStorage.Shared.Elements)
local CameraFx = require(script.Parent.CameraFx)
local Frames = require(script.Parent.Frames)
local Glow = require(script.Parent.Glow)
local Pool = require(script.Parent.Pool)
local Quality = require(script.Parent.Quality)
local Sfx = require(script.Parent.Sfx)
local WorldFx = require(script.Parent.WorldFx)
local create = require(script.Parent.Create)

local rgb, vec = Color3.fromRGB, Vector3.new
local LIGHT, FIRE, ROCK = Elements.list.Light, Elements.list.Fire, Elements.list.Rock
local UP = Vector3.yAxis
local FLAME = "rbxasset://textures/particles/fire_main.dds"
local FLAME_COLORS = ColorSequence.new({
	ColorSequenceKeypoint.new(0, rgb(255, 200, 96)), ColorSequenceKeypoint.new(0.3, rgb(255, 104, 22)), ColorSequenceKeypoint.new(1, rgb(120, 20, 6)),
})
local FLAME_FADE = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.25), NumberSequenceKeypoint.new(0.6, 0.5), NumberSequenceKeypoint.new(1, 1) })

local ElementFx = {}

function ElementFx.of(player)
	return Elements.of(player and player:GetAttribute("Element"))
end

local function around(size)
	return vec(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * size
end

local function flame(properties, parent)
	local emitter = create("ParticleEmitter", {
		Texture = FLAME, LightEmission = 0.8, LightInfluence = 0, Brightness = 1.5, Color = FLAME_COLORS, Transparency = FLAME_FADE,
		Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-160, 160), Enabled = false,
	}, nil)
	for name, value in properties do
		emitter[name] = value
	end
	emitter.Parent = parent
	return emitter
end

-- Hits ------------------------------------------------------------------------------

local hits = {}

function hits.Light(position, isHeavy)
	for _ = 1, if isHeavy then 5 else 3 do
		Glow.streak(position, around(2), if isHeavy then 7 else 3.6, 0.09, 0.02, LIGHT.neon)
	end
	Glow.motes(position, LIGHT.pale, if isHeavy then 18 else 7, if isHeavy then 0.8 else 0.5, 18)
	Glow.flash(position, LIGHT.color, if isHeavy then 22 else 12, 3, 0.14)
end

function hits.Fire(position, isHeavy)
	Glow.flames(position, if isHeavy then 20 else 8, if isHeavy then 3.4 else 1.9, if isHeavy then 20 else 11)
	Glow.sparks(position, FIRE.color, if isHeavy then 18 else 7)
	Glow.flash(position, FIRE.color, if isHeavy then 22 else 13, 3.5, 0.22)
end

function hits.Rock(position, isHeavy, direction)
	WorldFx.chips(CFrame.new(position), Vector3.one * 1.8, ROCK.dark:Lerp(ROCK.color, 0.35), Enum.Material.Slate, -direction * 0.6, if isHeavy then 9 else 4)
	Glow.dust(position, if isHeavy then 10 else 4, if isHeavy then 5 else 2.6, 11)
	Glow.ring(position, if isHeavy then 9 else 4.5, if isHeavy then 1.2 else 0.7, 0.2, ROCK.neon)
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
	Glow.streak(from + direction * reach * 0.62, direction, reach * 0.6, if isHeavy then 0.2 else 0.09, 0.01, LIGHT.neon)
end

function swings.Fire(from, direction, reach, isHeavy) -- a tongue of flame, as far as the punch goes
	for step = 1, 3 do
		Glow.flames(from + direction * reach * (0.34 + 0.22 * step), if isHeavy then 7 else 3, (if isHeavy then 1.5 else 0.8) + step * 0.35, 5)
	end
end

function swings.Rock(from, direction, reach, isHeavy)
	Glow.dust(from + direction * reach * 0.7, if isHeavy then 6 else 3, if isHeavy then 3 else 1.8, 6)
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
		trail.Color = ColorSequence.new(element.pale, element.color)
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
	for index = 1, 10 do
		local angle = index / 10 * math.pi * 2
		local way = vec(math.cos(angle), (math.random() - 0.3) * 0.7, math.sin(angle)).Unit
		Glow.streak(position + way * radius * 0.5, way, radius * 0.9, 0.22, 0.03, if index % 2 == 0 then LIGHT.pale else LIGHT.neon)
	end
	Glow.ring(position, radius, 1.6 * shown, 0.3, LIGHT.neon)
	Glow.motes(position, LIGHT.color, 34 * shown, 1, 34)
	Glow.flash(position, LIGHT.color, radius * 3, 7 * shown, 0.3)
	Sfx.playAt("lightBurst", position, 1)
	CameraFx.shakeFrom(position, 0.4, 90)
end

function bursts.Fire(position, radius, shown)
	Glow.flames(position, 28 * shown, radius * 0.6, radius * 3.4)
	Glow.flames(position + UP, 12 * shown, radius * 0.4, radius * 2, Vector2.new(50, 50))
	Glow.sparks(position, FIRE.pale, 34)
	Glow.ring(position, radius * 1.15, 1.8 * shown, 0.28, FIRE.neon)
	Glow.ring(position, radius * 0.7, 0.8 * shown, 0.2, FIRE.pale)
	Glow.dust(position, 9 * shown, radius * 0.7, 18)
	Glow.flash(position, FIRE.color, radius * 4, 7 * shown, 0.4)
	Sfx.playAt("fireBurst", position, 1)
	CameraFx.shakeFrom(position, 0.55, 110)
end

function bursts.Rock(position, radius, shown)
	local ground = position - UP * 2.6
	WorldFx.groundCracks(ground, radius * 1.4, ROCK.color)
	WorldFx.chips(CFrame.new(ground + UP), vec(radius * 0.6, 1, radius * 0.6), ROCK.dark:Lerp(ROCK.color, 0.35), Enum.Material.Slate, UP * 0.9, 14)
	Glow.ring(ground + UP * 0.6, radius * 1.2, 2, 0.32, ROCK.neon)
	for index = 1, 6 do
		local angle = index / 6 * math.pi * 2
		Glow.dust(ground + vec(math.cos(angle), 0.1, math.sin(angle)) * radius * 0.5, 5, 6, 18, Vector2.new(65, 65))
	end
	Glow.flash(position, ROCK.color, radius * 2, 4 * shown, 0.25)
	Sfx.playAt("rockBurst", position, 1)
	CameraFx.shakeFrom(position, 0.75, 110)
end

function ElementFx.burst(name, position, radius)
	local distance = (Workspace.CurrentCamera.CFrame.Position - position).Magnitude
	bursts[name](position, radius, math.clamp((distance - 5) / (radius * 1.3), 0.12, 1))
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
			Glow.streak((from + to) / 2, to - from, (to - from).Magnitude, 0.15, 0.02, if index % 2 == 0 then LIGHT.pale else LIGHT.neon)
			Glow.ring(to, 2.4, 0.4, 0.12, LIGHT.neon)
			Glow.motes(to, LIGHT.color, 4, 0.55, 16)
			if index % 3 == 1 then
				Glow.flash(to, LIGHT.color, 16, 4, 0.1)
				if not cast.isFirstPerson then -- it would fill the screen from inside
					Glow.ghost(cast.player.Character, LIGHT.color, 0.16)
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
		Material = Enum.Material.Neon, Color = FIRE.pale, Size = Vector3.one * 1.5, Transparency = 1, CFrame = CFrame.new(0, -200, 0),
	}, Glow.folder)
	local fire = flame({ Size = NumberSequence.new(2.9, 0.3), Lifetime = NumberRange.new(0.16, 0.36), Rate = 90, Speed = NumberRange.new(0, 3), SpreadAngle = Vector2.new(180, 180) }, ball)
	local light = create("PointLight", { Color = FIRE.color, Range = 22, Brightness = 5, Enabled = false }, ball)
	return { ball = ball, fire = fire, light = light }
end)

local flying = {} -- [player] = { [shot] = the flight of that ball }

local function hideBall(item)
	item.ball.Transparency, item.fire.Enabled, item.light.Enabled = 1, false, false
	task.delay(0.4, function()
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
		item.ball.CFrame = CFrame.new(start + hand + direction * 2)
		item.ball.Transparency = 0
		item.fire.Rate = 90 * Quality.now.particles
		item.fire.Enabled, item.light.Enabled = true, Quality.now.lights > 0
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
			item.ball.Size = Vector3.one * (1.3 + math.random() * 0.5)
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
		Glow.flames(hand, 12, 1.5, 4) -- gathers in the hand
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

local stones = Pool.new(20, function()
	return create("Part", {
		Name = "Stone", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false,
		Material = Enum.Material.Slate, CFrame = CFrame.new(0, -200, 0),
	}, Glow.folder)
end)

function casts.Rock(cast)
	local tuning, root = cast.tuning, cast.root
	local feet = root.Position - UP * 2.9
	Glow.dust(feet, 10, 4, 14, Vector2.new(75, 75))
	if cast.isMine then
		Sfx.play("rockCast", 1)
	else
		Sfx.playAt("rockCast", feet, 1)
	end
	-- Stones tear loose all around, then close in on the arms as they land. In first
	-- person they stay small and low, out of the player's face.
	local goal = if cast.isFirstPerson then cast.direction * vec(2.4, 0, 2.4) - UP * 0.9 else UP * 0.4
	for index = 1, math.round(9 * math.max(Quality.now.particles, 0.4)) do
		local stone = stones:take()
		if not stone then
			break
		end
		local angle = index / 9 * math.pi * 2 + math.random() * 0.5
		local from = feet + vec(math.cos(angle), 0, math.sin(angle)) * (4 + math.random() * 2.5)
		local size = (0.5 + math.random() * 0.8) * (if cast.isFirstPerson then 0.55 else 1)
		local turn = CFrame.Angles(math.random() * 6, math.random() * 6, 0)
		local height = (2.5 + math.random() * 2.5) * (if cast.isFirstPerson then 0.4 else 1)
		stone.Color = ROCK.dark:Lerp(ROCK.color, math.random() * 0.4)
		stone.Size = vec(size, size * 0.8, size * 1.1)
		Frames.run(tuning.landAt + 0.12, function(progress)
			local rise = math.min(progress / 0.55, 1)
			local close = math.clamp((progress - 0.55) / 0.45, 0, 1) ^ 2
			local at = (from + UP * height * (1 - (1 - rise) ^ 2)):Lerp(root.Position + goal, close)
			stone.CFrame = CFrame.new(at) * turn * CFrame.Angles(progress * 7, 0, progress * 4)
			stone.Size = vec(size, size * 0.8, size * 1.1) * (1 - 0.6 * close)
		end, function()
			stone.CFrame = CFrame.new(0, -200, 0)
			stones:give(stone)
		end)
	end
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
	local fire = flame({
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 2.3), NumberSequenceKeypoint.new(1, 0.3) }),
		Lifetime = NumberRange.new(0.35, 0.75), Speed = NumberRange.new(3, 8), Drag = 1, SpreadAngle = Vector2.new(14, 14),
	}, part)
	return { part = part, fire = fire }
end)

-- Flames on the ground along a line.
local function burnLine(from, to, seconds)
	local item = (to - from).Magnitude > 1 and lines:take()
	if not item then
		return
	end
	item.part.Size = vec(2.4, 0.2, (to - from).Magnitude)
	item.part.CFrame = CFrame.lookAt((from + to) / 2, to) - UP * 2.8
	item.fire.Rate = 4.5 * item.part.Size.Z * Quality.now.particles
	item.fire.Enabled = true
	Glow.flash((from + to) / 2, FIRE.color, 26, 4, seconds)
	task.delay(seconds, function()
		item.fire.Enabled = false
		task.wait(0.8)
		lines:give(item)
	end)
end

local dashes = {}

function dashes.LightDash(root, direction, dash)
	local from = root.Position
	Glow.motes(from, LIGHT.color, 14, 0.7, 16)
	task.wait(dash.duration)
	local way = root.Position - from
	if way.Magnitude > 2 then
		for index = -1, 1 do
			Glow.streak(from + way / 2 + UP * index * 1.1, way, way.Magnitude, 0.12, 0.06, if index == 0 then LIGHT.pale else LIGHT.neon)
		end
	end
	Glow.ring(root.Position - UP * 2, 5, 0.7, 0.2, LIGHT.neon)
end

function dashes.FireDash(root, direction, dash)
	local from = root.Position
	Glow.flames(from - UP * 1.5, 14, 2.6, 12)
	task.wait(dash.duration)
	burnLine(from, root.Position, dash.trail.lasts)
end

function dashes.RockDash(root, direction, dash)
	local started = os.clock()
	while os.clock() - started < dash.duration and root.Parent do -- throws up the ground as it goes
		local feet = root.Position - UP * 2.6
		WorldFx.chips(CFrame.new(feet), vec(2.4, 0.4, 2.4), ROCK.dark:Lerp(ROCK.color, 0.3), Enum.Material.Slate, UP * 0.7 - direction * 0.4, 3)
		Glow.dust(feet, 4, 3.5, 12, Vector2.new(60, 60))
		task.wait(0.07)
	end
	Glow.ring(root.Position + direction * 1.5, 6, 1, 0.2, ROCK.neon)
	CameraFx.shakeFrom(root.Position, 0.35, 60)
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
	local fire
	local function refresh()
		local isBurning = model:GetAttribute("Burning") == true
		if isBurning and not fire then
			local torso = model:FindFirstChild("Torso")
			if not torso then
				return
			end
			local size = model:GetScale()
			fire = flame({
				Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6 * size), NumberSequenceKeypoint.new(0.3, 1.25 * size), NumberSequenceKeypoint.new(1, 0.2 * size) }),
				Lifetime = NumberRange.new(0.3, 0.6), Rate = 24, Speed = NumberRange.new(2, 6), SpreadAngle = Vector2.new(25, 25), Drag = 1,
			}, torso)
		end
		if fire then
			fire.Rate = 24 * Quality.now.particles
			fire.Enabled = isBurning
		end
	end
	model:GetAttributeChangedSignal("Burning"):Connect(refresh)
	refresh()
end

function ElementFx.start()
	CollectionService:GetInstanceAddedSignal("Mob"):Connect(watchBurning)
	for _, model in CollectionService:GetTagged("Mob") do
		watchBurning(model)
	end
	Players.PlayerRemoving:Connect(function(player)
		flying[player] = nil
	end)
end

return ElementFx
