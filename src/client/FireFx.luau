--[[
	Fire, drawn like a cartoon: flat flames with hooked tips and hard edges between red,
	orange and yellow, and loose slivers that fly off them (both from client/Tongues). Only a
	faint glow, a few embers and a light that flickers go with them, or the edges would blur.

	There is a budget. Everything here shares a pool of particles that refills over time,
	and what is far away gets less of it, so a whole squad throwing fire at once gives
	thinner flames and not a slower game.
]]

local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Elements = require(game:GetService("ReplicatedStorage").Shared.Elements)
local Frames = require(script.Parent.Frames)
local Glow = require(script.Parent.Glow)
local Pool = require(script.Parent.Pool)
local Quality = require(script.Parent.Quality)
local Sfx = require(script.Parent.Sfx)
local Tongues = require(script.Parent.Tongues)
local create = require(script.Parent.Create)

local rgb, vec = Color3.fromRGB, Vector3.new
local FIRE = Elements.list.Fire
local YELLOW, AMBER, ORANGE, RED = rgb(255, 226, 132), rgb(255, 186, 74), FIRE.color, FIRE.accent
local SOFT = "rbxasset://textures/particles/explosion01_implosion_main.dds" -- a ball of light with no edge
local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
local EMBER = "rbxasset://textures/particles/SquareParticle.png"
local UP = Vector3.yAxis
local EVERYWHERE = Vector2.new(180, 180)
local AWAY = CFrame.new(0, -200, 0)

local MOST, REFILL = 340, 620 -- particles saved up, and how many come back each second
local FAR = 130 -- studs; from here on fire gets a third of what it asks for
local IN, OUT = 0.14, 0.5 -- seconds a burning patch takes to appear and to go out

local function keys(...)
	local points = {}
	for index, pair in { ... } do
		points[index] = NumberSequenceKeypoint.new(pair[1], pair[2])
	end
	return NumberSequence.new(points)
end

-- What the particles look like. Size, speed and number depend on the fire.
local LAYERS = {
	glow = {
		Texture = SOFT, Color = ColorSequence.new(ORANGE, RED), LightEmission = 1, LightInfluence = 0, Brightness = 1, ZOffset = -0.6,
		Transparency = keys({ 0, 0.8 }, { 0.4, 0.87 }, { 1, 1 }), Lifetime = NumberRange.new(0.2, 0.36), Speed = NumberRange.new(0, 1),
	},
	ember = {
		Texture = EMBER, Color = ColorSequence.new(YELLOW, RED), LightEmission = 1, LightInfluence = 0, Brightness = 4, Orientation = Enum.ParticleOrientation.VelocityParallel, Squash = NumberSequence.new(1.6, 0.2),
		Size = keys({ 0, 0.13 }, { 0.7, 0.08 }, { 1, 0 }), Lifetime = NumberRange.new(0.5, 1.4), Drag = 2.4, Acceleration = vec(0, 12, 0),
	},
	smoke = {
		Texture = SMOKE, Color = ColorSequence.new(rgb(58, 44, 38), rgb(24, 22, 24)), LightInfluence = 0.5, Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-40, 40), ZOffset = -1.2,
		Transparency = keys({ 0, 1 }, { 0.22, 0.76 }, { 0.6, 0.88 }, { 1, 1 }), Lifetime = NumberRange.new(0.8, 1.7), Drag = 1.6, Acceleration = vec(0, 9, 0),
	},
}

local FireFx = {}

local saved, refilledAt = MOST, 0

-- How many of this many particles there is room for right now.
local function allowed(count, position)
	local now = os.clock()
	saved, refilledAt = math.min(saved + (now - refilledAt) * REFILL, MOST), now
	local distance = (Workspace.CurrentCamera.CFrame.Position - position).Magnitude
	count *= Quality.now.particles * (if distance > FAR then 0.35 elseif distance > FAR / 2 then 0.7 else 1)
	count = math.min(math.round(count), math.floor(saved))
	saved -= count
	return count
end

local holder = create("Part", { Name = "Fire", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Transparency = 1, Size = Vector3.one }, Glow.folder)

local puffs = Pool.new(30, function()
	local spot = create("Attachment", {}, holder)
	local puff = { spot = spot }
	for _, name in { "glow", "ember" } do
		local properties = table.clone(LAYERS[name])
		properties.Enabled = false
		puff[name] = create("ParticleEmitter", properties, spot)
	end
	return puff
end)

-- A random way within a cone around straight up, or anywhere but mostly up.
local function scattered(spread)
	if spread then
		local lean, turn = math.rad(spread.X) * math.random(), math.random() * math.pi * 2
		return vec(math.cos(turn) * math.sin(lean), math.cos(lean), math.sin(turn) * math.sin(lean))
	end
	return vec(math.random() - 0.5, math.random() - 0.22, math.random() - 0.5).Unit
end

--[[
	One puff of fire. size is how big its flames get, speed how fast they fly apart, and
	spread the cone they do it in (every way if left out).
]]
function FireFx.flames(position, count, size, speed, spread)
	if (Workspace.CurrentCamera.CFrame.Position - position).Magnitude < size * 2 then
		count, size = math.ceil(count * 0.3), size * 0.55 -- it would hide everything
	end
	for _ = 1, math.clamp(math.round(count * 0.34), 1, 9) do
		local way = scattered(spread)
		Tongues.lick(position + way * size * 0.2, way + UP * 0.35, size * (1 + math.random() * 0.9), size * (0.42 + math.random() * 0.28), 0.22 + math.random() * 0.22, way * speed * 0.3 + UP * 2)
	end
	for _ = 1, math.clamp(math.round(count * 0.2), 0, 5) do
		local way = scattered(spread)
		Tongues.fleck(position + way * size * 0.8, way * (speed * 1.6 + 6), size * (0.34 + math.random() * 0.26), 0.35 + math.random() * 0.25)
	end
	count = allowed(count * 0.7, position)
	local puff = count > 0 and puffs:take()
	if not puff then
		return
	end
	puff.spot.WorldPosition = position
	spread = spread or EVERYWHERE
	puff.glow.Size = NumberSequence.new(size * 1.6, size * 2.4)
	puff.ember.Speed, puff.ember.SpreadAngle = NumberRange.new(speed * 0.5, speed * 1.8 + 3), spread
	puff.glow:Emit(1)
	puff.ember:Emit(math.ceil(count * 0.6))
	task.delay(1.8, function()
		puffs:give(puff)
	end)
end

-- A light that flickers as it dies down.
function FireFx.light(position, range, brightness, seconds)
	Glow.flash(position, AMBER, range, brightness, seconds)
	task.delay(seconds * 0.4, Glow.flash, position + vec(0, 1.5, 0), ORANGE, range * 0.8, brightness * 0.55, seconds)
end

-- Something bursting into flames.
function FireFx.burst(position, radius, shown)
	local count = math.ceil(13 * shown)
	for index = 1, count do -- tongues of it shoot out all around
		local angle = (index + math.random() * 0.7) / count * math.pi * 2
		local way = vec(math.cos(angle), math.random() * 1.45 - 0.25, math.sin(angle)).Unit
		Tongues.lick(position + way * radius * 0.16, way, radius * (0.65 + math.random() * 0.6), radius * (0.3 + math.random() * 0.18), 0.32 + math.random() * 0.26, way * radius * 0.8)
		if index % 2 == 0 then
			Tongues.fleck(position + way * radius * 0.7, (way + UP * 0.3) * radius * 4.5, radius * (0.16 + math.random() * 0.12), 0.45 + math.random() * 0.3)
		end
	end
	for _ = 1, math.ceil(4 * shown) do -- and a pillar stays for a moment longer
		local offset = vec(math.random() - 0.5, 0, math.random() - 0.5) * radius * 0.7
		Tongues.lick(position + offset, UP + offset * 0.1, radius * (0.9 + math.random() * 0.6), radius * 0.44, 0.45 + math.random() * 0.25, UP * radius * 0.6)
	end
	FireFx.flames(position, 26 * shown, radius * 0.5, radius * 3.4)
	Glow.ring(position, radius * 1.15, 0.9 * shown, 0.24, AMBER)
	Glow.ring(position, radius * 0.7, 0.4 * shown, 0.18, YELLOW)
	FireFx.light(position, radius * 4, 6 * shown, 0.4)
end

--[[
	What burns behind something that flies: three flat tapers inside each other that whip
	about, for the flames around it to break up. FireFx.sway keeps it moving, and
	FireFx.setTail turns it on and off.
]]
local TAIL = {
	{ wide = 2.5, long = 9.5, base = rgb(240, 76, 24), tip = rgb(222, 42, 18) },
	{ wide = 1.8, long = 7, base = rgb(255, 156, 38), tip = rgb(255, 118, 28) },
	{ wide = 1.1, long = 4.4, base = rgb(255, 238, 158), tip = rgb(255, 204, 76) },
}

function FireFx.tail(part, size)
	local tail = { size = size, beams = {}, seed = math.random() * 100, isOn = false, base = create("Attachment", {}, part) }
	for index, look in TAIL do
		tail.beams[index] = create("Beam", {
			Attachment0 = tail.base, Attachment1 = create("Attachment", {}, part), FaceCamera = false, Segments = 12, Width0 = look.wide * size, Width1 = 0, ZOffset = (index - 2) * 0.3 * size,
			LightInfluence = 0, LightEmission = 0, Brightness = 1.25, Color = ColorSequence.new(look.base, look.tip), Transparency = NumberSequence.new(0), Enabled = false,
		}, part)
	end
	return tail
end

function FireFx.setTail(tail, isOn)
	tail.isOn = isOn
	for _, beam in tail.beams do
		beam.Enabled = isOn
	end
end

-- position and way are where it is and where it flies.
function FireFx.sway(tail, position, way)
	local now, seed = os.clock() * 9, tail.seed
	local frame = CFrame.lookAlong(Vector3.zero, -way)
	tail.base.WorldCFrame = Tongues.facing(position, -way)
	for index, look in TAIL do
		local beam, long = tail.beams[index], look.long * tail.size
		local lash = frame:VectorToWorldSpace(vec(math.noise(now, seed), math.noise(now, seed + 30), 0))
		beam.Attachment1.WorldCFrame = Tongues.facing(position - way * long + lash * long * 0.28, lash * 1.6 - way)
		beam.CurveSize0, beam.CurveSize1 = long * 0.45, long * 0.4
	end
end

-- Burning ground ---------------------------------------------------------------------

--[[
	A patch that hurts has to be readable at a glance: a crisp ring right on its edge,
	scorched ground that glows in the middle, low flames, and sparks rising from all over
	it. The ring and the scorch are drawn on the ground, so they stay sharp at any size.
]]
local EDGE = 0.965 -- of the drawing's width; the rest is for the ring's own thickness

local function disc(size, color, transparency, layer, parent)
	local circle = create("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(size, size), BackgroundColor3 = color, BackgroundTransparency = transparency, BorderSizePixel = 0, ZIndex = layer,
	}, parent)
	create("UICorner", { CornerRadius = UDim.new(0.5, 0) }, circle)
	return circle
end

local CANVAS = 320 -- pixels across a mark on the ground
local REDRAWS = 12 -- a second

local patches = Pool.new(16, function()
	local patch = {}
	patch.scorch = create("Part", {
		Name = "Scorch", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Transparency = 1, Size = vec(1, 0.05, 1), CFrame = AWAY,
	}, Glow.folder)
	patch.gui = create("SurfaceGui", {
		Face = Enum.NormalId.Top, SizingMode = Enum.SurfaceGuiSizingMode.FixedSize, CanvasSize = Vector2.one * CANVAS, LightInfluence = 0, Brightness = 2, MaxDistance = 260, Enabled = false,
	}, patch.scorch)
	local black = create("CanvasGroup", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, patch.gui)
	for step = 1, 7 do
		disc(EDGE * (1 - (step - 1) * 0.08), rgb(16, 8, 6), 0.8, step, black)
	end
	local heat = create("CanvasGroup", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 2 }, patch.gui)
	for step = 1, 9 do
		disc(0.74 - step * 0.068, RED:Lerp(AMBER, step / 9), 0.86, step, heat)
	end
	patch.black, patch.heat = black, heat
	patch.ring = create("UIStroke", { Thickness = CANVAS / 50, Color = AMBER }, disc(EDGE, AMBER, 1, 3, patch.gui))
	patch.inner = create("UIStroke", { Thickness = CANVAS / 170, Color = ORANGE }, disc(EDGE - 0.075, ORANGE, 1, 3, patch.gui))
	local function layer(name, more)
		local properties = table.clone(LAYERS[name])
		properties.Enabled, properties.Shape, properties.ShapeStyle = false, Enum.ParticleEmitterShape.Cylinder, Enum.ParticleEmitterShapeStyle.Volume
		for key, value in more do
			properties[key] = value
		end
		return create("ParticleEmitter", properties, patch.scorch)
	end
	patch.layers = {
		{ emitter = layer("glow", { Speed = NumberRange.new(1, 3), SpreadAngle = Vector2.new(12, 12), Lifetime = NumberRange.new(0.4, 0.8) }), rate = 0.07, size = 3 },
		{ emitter = layer("ember", { Speed = NumberRange.new(2, 7), SpreadAngle = Vector2.new(20, 20), Lifetime = NumberRange.new(0.8, 1.7) }), rate = 0.26 },
		{ emitter = layer("smoke", { Speed = NumberRange.new(2, 4), SpreadAngle = Vector2.new(12, 12) }), rate = 0.02, size = 2.2 },
	}
	patch.flames = {
		Enabled = false, seconds = { 0.45, 0.9 }, long = { 1.8, 3.8 }, wide = { 0.9, 1.6 }, count = 1, flecks = 0.3, isLoose = true,
		position = function() -- more of them near the edge, so that it can be told where that is
			local angle, away = math.random() * math.pi * 2, math.sqrt(math.random()) * patch.radius * 0.93
			return patch.place.Position + vec(math.cos(angle) * away, 0, math.sin(angle) * away)
		end,
	}
	patch.light = create("PointLight", { Color = AMBER, Range = 14, Brightness = 0, Enabled = false, Shadows = false }, patch.scorch)
	return patch
end)

local burning = {} -- [id] = patch
local count = 0

local function setFire(patch, isOn)
	local share = if count > 6 then 0.6 else 1 -- many patches share what there is
	for _, layer in patch.layers do
		layer.emitter.Rate = layer.rate * patch.radius * patch.radius * Quality.now.particles * share
		layer.emitter.Enabled = isOn
	end
	if isOn then
		patch.flames.count = math.clamp(math.floor(patch.radius * 2.6 * share), 6, 23)
		patch.flames.Enabled = true
		Tongues.burn(patch.flames)
	else
		Tongues.stop(patch.flames)
	end
end

local function putOut(id)
	local patch = burning[id]
	if patch and not patch.outAt then
		patch.outAt = os.clock()
		setFire(patch, false)
	end
end

-- The server set the ground on fire. ground is a point on it.
function FireFx.zone(id, ground, radius, lasts)
	local patch = patches:take()
	if not patch then
		return
	end
	patch.radius, patch.began, patch.ends, patch.outAt, patch.place = radius, os.clock(), os.clock() + lasts - OUT * 0.5, nil, CFrame.new(ground + vec(0, 0.12, 0)) * CFrame.Angles(0, math.random() * 6, 0)
	patch.scorch.Size = vec(radius * 2 / EDGE, 0.05, radius * 2 / EDGE)
	patch.scorch.CFrame, patch.gui.Enabled = patch.place, true
	for _, layer in patch.layers do
		if layer.size then
			local size = layer.size * (0.7 + radius * 0.07)
			layer.emitter.Size = keys({ 0, size * 0.5 }, { 0.3, size }, { 1, size * 0.6 })
		end
	end
	patch.light.Range = radius * 2.6
	patch.light.Enabled = Quality.now.lights > 0 and count < 2 -- they lie close together, so one or two light it all
	burning[id] = patch
	count += 1
	setFire(patch, true)
	Sfx.playAt("ignite", ground, 0.8)
end

FireFx.zoneOut = putOut

local function step()
	local now = os.clock()
	for id, patch in burning do
		if now > patch.ends then
			putOut(id)
		end
		local shown = math.min((now - patch.began) / IN, 1)
		if patch.outAt then
			shown = 1 - math.min((now - patch.outAt) / OUT, 1)
			if shown <= 0 then
				burning[id] = nil
				count -= 1
				patch.gui.Enabled, patch.light.Enabled = false, false
				task.delay(1.8, function() -- once its last smoke is gone
					patch.scorch.CFrame = AWAY
					patches:give(patch)
				end)
				continue
			end
		end
		-- The mark is drawn anew whenever anything on it changes, which is too much work for
		-- every frame. Patches take turns, so that not all of them do it in the same one.
		local beat = math.floor((now + patch.began * 7 % 1) * REDRAWS)
		if beat == patch.beat and shown > 0 then
			continue
		end
		patch.beat = beat
		local flicker = 0.5 + 0.5 * math.noise(now * 7, patch.began)
		patch.ring.Thickness = (8 + 5 * flicker) * CANVAS / 512
		patch.ring.Color = AMBER:Lerp(YELLOW, flicker * 0.6)
		patch.ring.Transparency, patch.inner.Transparency = 1 - shown, 1 - 0.6 * shown
		patch.black.GroupTransparency = 1 - shown
		patch.heat.GroupTransparency = 1 - (0.55 + 0.45 * flicker) * shown
		patch.light.Brightness = (1.4 + 1.6 * flicker) * shown
	end
end

function FireFx.start()
	refilledAt = os.clock()
	Tongues.start()
	RunService.PreRender:Connect(step)
end

return FireFx
