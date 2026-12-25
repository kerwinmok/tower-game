--[[
	Fire, in layers: bright amber streaks at its heart, softer flames around them, embers
	that rise and drift, thin wisps of smoke, and a light that flickers.

	There is a budget. Everything here shares a pool of particles that refills over time,
	and what is far away gets less of it, so a whole squad throwing fire at once gives
	thinner flames and not a slower game.
]]

local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Elements = require(game:GetService("ReplicatedStorage").Shared.Elements)
local Glow = require(script.Parent.Glow)
local Pool = require(script.Parent.Pool)
local Quality = require(script.Parent.Quality)
local Sfx = require(script.Parent.Sfx)
local create = require(script.Parent.Create)

local rgb, vec = Color3.fromRGB, Vector3.new
local FIRE = Elements.list.Fire
local AMBER, YELLOW, ORANGE, RED = rgb(255, 186, 74), rgb(255, 232, 150), FIRE.color, FIRE.accent
local FLAME = "rbxasset://textures/particles/fire_main.dds"
local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
local EMBER = "rbxasset://textures/particles/SquareParticle.png"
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

-- What every layer looks like. Size, speed and number depend on the fire.
local HOT = ColorSequence.new({ ColorSequenceKeypoint.new(0, YELLOW), ColorSequenceKeypoint.new(0.35, AMBER), ColorSequenceKeypoint.new(1, ORANGE) })
local SOFT = ColorSequence.new({ ColorSequenceKeypoint.new(0, AMBER), ColorSequenceKeypoint.new(0.4, ORANGE), ColorSequenceKeypoint.new(1, RED:Lerp(rgb(60, 12, 8), 0.55)) })
local LAYERS = {
	core = {
		Texture = FLAME, Color = HOT, LightEmission = 1, LightInfluence = 0, Brightness = 3.2, Orientation = Enum.ParticleOrientation.VelocityParallel, Squash = NumberSequence.new(1.1, 0.5),
		Transparency = keys({ 0, 0.05 }, { 0.5, 0.3 }, { 1, 1 }), Lifetime = NumberRange.new(0.16, 0.36), Drag = 3.4, Acceleration = vec(0, 18, 0),
	},
	body = {
		Texture = FLAME, Color = SOFT, LightEmission = 0.75, LightInfluence = 0, Brightness = 1.7, Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-150, 150),
		Transparency = keys({ 0, 0.35 }, { 0.5, 0.55 }, { 1, 1 }), Lifetime = NumberRange.new(0.26, 0.6), Drag = 4, Acceleration = vec(0, 15, 0),
	},
	ember = {
		Texture = EMBER, Color = ColorSequence.new(YELLOW, ORANGE), LightEmission = 1, LightInfluence = 0, Brightness = 4, Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-220, 220),
		Size = keys({ 0, 0.15 }, { 0.7, 0.1 }, { 1, 0 }), Lifetime = NumberRange.new(0.5, 1.3), Drag = 2.6, Acceleration = vec(0, 11, 0),
	},
	smoke = {
		Texture = SMOKE, Color = ColorSequence.new(rgb(74, 62, 56), rgb(34, 32, 34)), LightInfluence = 0.6, Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-30, 30),
		Transparency = keys({ 0, 1 }, { 0.25, 0.78 }, { 1, 1 }), Lifetime = NumberRange.new(0.8, 1.7), Drag = 1.6, Acceleration = vec(0, 7, 0),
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
	for name, look in LAYERS do
		local properties = table.clone(look)
		properties.Enabled = false
		puff[name] = create("ParticleEmitter", properties, spot)
	end
	return puff
end)

local function grown(size)
	return keys({ 0, size * 0.5 }, { 0.3, size }, { 1, size * 0.12 })
end

--[[
	One puff of fire. size is how big its flames get, speed how fast they fly apart, and
	spread the cone they do it in (every way if left out).
]]
function FireFx.flames(position, count, size, speed, spread)
	if (Workspace.CurrentCamera.CFrame.Position - position).Magnitude < size * 2 then
		count, size = math.ceil(count * 0.3), size * 0.55 -- it would hide everything
	end
	count = allowed(count * 1.5, position)
	local puff = count > 0 and puffs:take()
	if not puff then
		return
	end
	puff.spot.WorldPosition = position
	spread = spread or EVERYWHERE
	puff.core.Size, puff.core.Speed, puff.core.SpreadAngle = grown(size * 0.62), NumberRange.new(speed * 0.6, speed * 1.5), spread
	puff.body.Size, puff.body.Speed, puff.body.SpreadAngle = grown(size), NumberRange.new(speed * 0.2, speed * 0.8), spread
	puff.ember.Speed, puff.ember.SpreadAngle = NumberRange.new(speed * 0.5, speed * 1.8 + 3), spread
	puff.smoke.Size, puff.smoke.Speed, puff.smoke.SpreadAngle = NumberSequence.new(size * 0.5, size * 1.3), NumberRange.new(speed * 0.1, speed * 0.4), spread
	puff.core:Emit(math.ceil(count * 0.36))
	puff.body:Emit(math.floor(count * 0.26))
	puff.ember:Emit(math.floor(count * 0.28))
	puff.smoke:Emit(math.floor(count * 0.1))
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
	FireFx.flames(position, 30 * shown, radius * 0.62, radius * 3.6)
	FireFx.flames(position + vec(0, 1, 0), 14 * shown, radius * 0.42, radius * 2.4, Vector2.new(48, 48))
	for index = 1, 7 do -- tongues of it shoot out all around
		local angle = (index + math.random() * 0.6) / 7 * math.pi * 2
		local way = vec(math.cos(angle), 0.25 + math.random() * 0.7, math.sin(angle)).Unit
		Glow.streak(position + way * radius * 0.55, way, radius * (0.7 + math.random() * 0.5), 0.16, 0.03, if index % 2 == 0 then YELLOW else AMBER)
	end
	Glow.ring(position, radius * 1.1, 1.1 * shown, 0.24, AMBER)
	Glow.ring(position, radius * 0.65, 0.5 * shown, 0.18, YELLOW)
	FireFx.light(position, radius * 4, 6 * shown, 0.4)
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

local patches = Pool.new(16, function()
	local patch = {}
	patch.scorch = create("Part", {
		Name = "Scorch", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Transparency = 1, Size = vec(1, 0.05, 1), CFrame = AWAY,
	}, Glow.folder)
	patch.gui = create("SurfaceGui", {
		Face = Enum.NormalId.Top, SizingMode = Enum.SurfaceGuiSizingMode.FixedSize, CanvasSize = Vector2.new(512, 512), LightInfluence = 0, Brightness = 2, MaxDistance = 260, Enabled = false,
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
	patch.ring = create("UIStroke", { Thickness = 10, Color = AMBER }, disc(EDGE, AMBER, 1, 3, patch.gui))
	patch.inner = create("UIStroke", { Thickness = 3, Color = ORANGE }, disc(EDGE - 0.075, ORANGE, 1, 3, patch.gui))
	local function layer(name, more)
		local properties = table.clone(LAYERS[name])
		properties.Enabled, properties.Shape, properties.ShapeStyle = false, Enum.ParticleEmitterShape.Cylinder, Enum.ParticleEmitterShapeStyle.Volume
		for key, value in more do
			properties[key] = value
		end
		return create("ParticleEmitter", properties, patch.scorch)
	end
	patch.layers = {
		{ emitter = layer("core", { Speed = NumberRange.new(2.5, 6), SpreadAngle = Vector2.new(9, 9), Lifetime = NumberRange.new(0.25, 0.5) }), rate = 0.42, size = 0.95 },
		{ emitter = layer("body", { Speed = NumberRange.new(1, 3), SpreadAngle = Vector2.new(16, 16), Lifetime = NumberRange.new(0.35, 0.7) }), rate = 0.2, size = 1.35 },
		{ emitter = layer("ember", { Speed = NumberRange.new(2, 7), SpreadAngle = Vector2.new(20, 20), Lifetime = NumberRange.new(0.8, 1.7) }), rate = 0.26 },
		{ emitter = layer("smoke", { Speed = NumberRange.new(2, 4), SpreadAngle = Vector2.new(12, 12) }), rate = 0.045, size = 2.2 },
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
			layer.emitter.Size = grown(layer.size * (0.7 + radius * 0.07))
		end
	end
	patch.light.Range = radius * 2.6
	patch.light.Enabled = Quality.now.lights > 0 and count < 5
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
		local flicker = 0.5 + 0.5 * math.noise(now * 7, patch.began)
		patch.ring.Thickness = 8 + 5 * flicker
		patch.ring.Color = AMBER:Lerp(YELLOW, flicker * 0.6)
		patch.ring.Transparency, patch.inner.Transparency = 1 - shown, 1 - 0.6 * shown
		patch.black.GroupTransparency = 1 - shown
		patch.heat.GroupTransparency = 1 - (0.55 + 0.45 * flicker) * shown
		patch.light.Brightness = (1.4 + 1.6 * flicker) * shown
	end
end

function FireFx.start()
	refilledAt = os.clock()
	RunService.PreRender:Connect(step)
end

return FireFx
