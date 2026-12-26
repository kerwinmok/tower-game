--[[
	The building blocks of every effect: rings, arcs, streaks, puffs, flashes of
	light, afterimages and pop-up numbers. All of them are reused, never thrown away.
]]

local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Limbs = require(game:GetService("ReplicatedStorage").Shared.Limbs)
local R6Animator = require(game:GetService("ReplicatedStorage").Shared.R6Animator)
local Frames = require(script.Parent.Frames)
local Pool = require(script.Parent.Pool)
local Quality = require(script.Parent.Quality)
local Settings = require(script.Parent.Settings)
local create = require(script.Parent.Create)

local rgb, vec = Color3.fromRGB, Vector3.new
local AWAY = CFrame.new(0, -200, 0) -- where unused parts wait

local Glow = {}

local folder = create("Folder", { Name = "Effects" }, Workspace)
Glow.folder = folder

local holder = create("Part", {
	Name = "Holder", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Transparency = 1, Size = Vector3.one,
}, folder)

-- Glowing parts ---------------------------------------------------------------

local parts = Pool.new(140, function()
	return create("Part", {
		Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false,
		Material = Enum.Material.Neon, Size = Vector3.one * 0.05, CFrame = AWAY,
	}, folder)
end)

function Glow.part(color)
	local part = parts:take()
	if part then
		part.Color = color
		part.Transparency = 0
		part.Shape = Enum.PartType.Block
	end
	return part
end

function Glow.give(part)
	part.CFrame = AWAY
	part.Transparency = 1
	parts:give(part)
end

-- Curves ------------------------------------------------------------------------

local curves = Pool.new(112, function()
	local from, to = create("Attachment", {}, holder), create("Attachment", {}, holder)
	local beam = create("Beam", {
		Attachment0 = from, Attachment1 = to, FaceCamera = true, Segments = 14,
		LightEmission = 1, LightInfluence = 0, Brightness = 2.5, Enabled = false,
	}, holder)
	return { from = from, to = to, beam = beam }
end)

--[[
	An expanding arc of light. frame's look direction is the middle of the arc,
	its up direction the axis it curves around, and halfAngle how far it reaches
	to each side. Anything narrower than a full circle is pointed at both ends.
]]
function Glow.arc(frame, halfAngle, fromRadius, toRadius, thickness, duration, color)
	local isRing = halfAngle >= math.pi
	local count = if isRing then 4 else 2
	local step = halfAngle * 2 / count
	local bend = 4 / 3 * math.tan(step / 4) -- how a curve has to bulge to be part of a circle
	local pieces = {}
	for index = 1, count do
		local piece = curves:take()
		if not piece then
			break
		end
		local first = -halfAngle + step * (index - 1)
		piece.fromWay = CFrame.Angles(0, first, 0)
		piece.toWay = CFrame.Angles(0, first + step, 0)
		piece.beam.Color = ColorSequence.new(color)
		piece.beam.Transparency = NumberSequence.new(0.1)
		piece.beam.Enabled = true
		-- Curves leave along the attachments' sideways direction.
		piece.from.WorldCFrame = frame * piece.fromWay * CFrame.Angles(0, math.pi, 0)
		piece.to.WorldCFrame = frame * piece.toWay * CFrame.Angles(0, math.pi, 0)
		table.insert(pieces, piece)
	end
	Frames.run(duration, function(progress)
		local radius = fromRadius + (toRadius - fromRadius) * (1 - (1 - progress) ^ 2)
		local width = thickness * (1 - progress) ^ 0.7
		for index, piece in pieces do
			piece.from.WorldPosition = (frame * piece.fromWay * CFrame.new(0, 0, -radius)).Position
			piece.to.WorldPosition = (frame * piece.toWay * CFrame.new(0, 0, -radius)).Position
			piece.beam.CurveSize0, piece.beam.CurveSize1 = bend * radius, bend * radius
			piece.beam.Width0 = if isRing or index == 2 then width else 0
			piece.beam.Width1 = if isRing or index == 1 then width else 0
		end
	end, function()
		for _, piece in pieces do
			piece.beam.Enabled = false
			curves:give(piece)
		end
	end)
end

function Glow.ring(position, radius, thickness, duration, color)
	Glow.arc(CFrame.new(position), math.pi, 1, radius, thickness, duration, color)
end

-- A ring in the air that faces the camera, a little askew. A flat one at the height
-- of the eyes would be a bright bar across the whole view in first person.
function Glow.halo(position, radius, thickness, duration, color)
	local toCamera = Workspace.CurrentCamera.CFrame.Position - position
	local frame = CFrame.lookAlong(position, if toCamera.Magnitude > 0.1 then toCamera else Vector3.zAxis)
	local tilt = CFrame.Angles(math.rad(-90 + math.random(-24, 24)), math.rad(math.random(-24, 24)), 0)
	Glow.arc(frame * tilt, math.pi, 0.6, radius, thickness, duration, color)
end

-- A straight, pointed line of light through a point.
function Glow.streak(position, along, length, width, hold, color)
	local line = Glow.part(color)
	if not line then
		return
	end
	line.CFrame = CFrame.lookAlong(position, along)
	local total = hold + 0.23
	Frames.run(total, function(progress)
		local now = progress * total
		if now < 0.05 then
			local grow = now / 0.05
			line.Size = vec(width * (2.4 - 1.4 * grow), width * (2.4 - 1.4 * grow), length * (0.2 + 0.8 * grow))
		elseif now > hold + 0.05 then
			local fade = (now - hold - 0.05) / 0.18
			line.Size = vec(math.max(width * (1 - fade), 0.05), math.max(width * (1 - fade), 0.05), length * (1 + 0.15 * fade))
			line.Transparency = fade
		else
			line.Size = vec(width, width, length)
		end
	end, function()
		Glow.give(line)
	end)
end

-- Particles -----------------------------------------------------------------------

local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
local SHARD = "rbxasset://textures/particles/SquareParticle.png"
local STAR = "rbxasset://textures/particles/sparkles_main.dds"
local EVERYWHERE = Vector2.new(180, 180)

local GREY = ColorSequence.new(rgb(190, 180, 168))

local STYLES = {
	dust = {
		Texture = SMOKE, Color = GREY,
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 1) }),
		Lifetime = NumberRange.new(0.8, 2), Drag = 3, Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-40, 40), LightInfluence = 1,
	},
	spark = {
		-- Thin lines that point the way they fly.
		Texture = SHARD, LightEmission = 1, LightInfluence = 0, Brightness = 2, Squash = NumberSequence.new(2.2, 0.8),
		Lifetime = NumberRange.new(0.15, 0.4), Speed = NumberRange.new(14, 38), SpreadAngle = EVERYWHERE, Drag = 4, Orientation = Enum.ParticleOrientation.VelocityParallel,
	},
	mote = {
		Texture = STAR, LightEmission = 1, LightInfluence = 0, Brightness = 3, Transparency = NumberSequence.new(0, 1),
		Lifetime = NumberRange.new(0.25, 0.7), SpreadAngle = EVERYWHERE, Drag = 5, Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-200, 200),
	},
	glass = {
		Texture = SHARD, Color = ColorSequence.new(rgb(200, 235, 250)), LightEmission = 0.4,
		Size = NumberSequence.new(0.2, 0.06), Transparency = NumberSequence.new(0.1, 0.6),
		Lifetime = NumberRange.new(0.5, 1.1), Speed = NumberRange.new(8, 26), SpreadAngle = EVERYWHERE,
		Acceleration = vec(0, -70, 0), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-400, 400),
	},
}
local LIMITS = { dust = 40, spark = 16, glass = 12, mote = 14 }

local emitters = {}
for style, properties in STYLES do
	emitters[style] = Pool.new(LIMITS[style], function()
		local spot = create("Attachment", {}, holder)
		local emitter = create("ParticleEmitter", properties, spot)
		emitter.Enabled = false
		return { spot = spot, emitter = emitter }
	end)
end

local function emit(style, position, count, setUp)
	count = math.round(count * Quality.now.particles)
	local puff = count > 0 and emitters[style]:take()
	if not puff then
		return
	end
	if setUp then
		setUp(puff.emitter)
	end
	puff.spot.WorldPosition = position
	puff.emitter:Emit(count)
	task.delay(puff.emitter.Lifetime.Max + 0.1, function()
		emitters[style]:give(puff)
	end)
end

function Glow.dust(position, count, size, speed, spread, color)
	-- Thin it out right in front of the player, or it hides everything.
	if (Workspace.CurrentCamera.CFrame.Position - position).Magnitude < size * 1.6 then
		count = math.ceil(count * 0.25)
	end
	emit("dust", position, count, function(emitter)
		emitter.Color = color or GREY
		emitter.Size = NumberSequence.new(size * 0.4, size)
		emitter.Speed = NumberRange.new(speed * 0.3, speed)
		emitter.SpreadAngle = spread or EVERYWHERE
	end)
end

function Glow.sparks(position, color, count)
	local distance = (Workspace.CurrentCamera.CFrame.Position - position).Magnitude
	emit("spark", position, count, function(emitter)
		emitter.Color = ColorSequence.new(color)
		emitter.Size = NumberSequence.new(math.clamp(distance * 0.022, 0.03, 0.15), 0)
	end)
end

function Glow.shards(position, count)
	emit("glass", position, count)
end

function Glow.motes(position, color, count, size, speed)
	size *= math.clamp((Workspace.CurrentCamera.CFrame.Position - position).Magnitude / 12, 0.2, 1) -- tiny right in front of the eyes
	emit("mote", position, count, function(emitter)
		emitter.Color = ColorSequence.new(color)
		emitter.Size = NumberSequence.new(size, size * 0.1)
		emitter.Speed = NumberRange.new(speed * 0.3, speed)
	end)
end

-- Light ----------------------------------------------------------------------------

local lights = Pool.new(6, function()
	local spot = create("Attachment", {}, holder)
	return { spot = spot, light = create("PointLight", { Enabled = false, Shadows = false }, spot) }
end)
local litNow = 0
local lit = {} -- [flash] = true while it shines

-- A burst of light that throws its colour on everything around it.
function Glow.flash(position, color, range, brightness, duration)
	if litNow >= Quality.now.lights then
		return
	end
	-- What lands together lights up once: lights that overlap are slow, and look like one.
	local now = os.clock()
	for other in lit do
		if now - other.began < 0.1 and range < other.range * 1.5 and (other.position - position).Magnitude < other.range * 0.5 then
			return
		end
	end
	local flash = lights:take()
	if not flash then
		return
	end
	litNow += 1
	flash.began, flash.range, flash.position = now, range, position
	lit[flash] = true
	flash.spot.WorldPosition = position
	flash.light.Color = color
	flash.light.Range = range
	flash.light.Enabled = true
	Frames.run(duration, function(progress)
		flash.light.Brightness = brightness * (1 - progress) ^ 2
	end, function()
		litNow -= 1
		lit[flash] = nil
		flash.light.Enabled = false
		lights:give(flash)
	end)
end

-- Afterimages ----------------------------------------------------------------------

local LIMBS = { "Head", "Torso", "Right Arm", "Left Arm", "Right Leg", "Left Leg" }

local ghosts = Pool.new(14, function()
	local ghost = {}
	for _, name in LIMBS do
		ghost[name] = create("Part", {
			Name = "Ghost", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false,
			Material = Enum.Material.Neon, CFrame = AWAY,
			Size = if name == "Torso" then vec(1.9, 1.9, 0.9) elseif name == "Head" then vec(1.15, 1.15, 1.15) else vec(0.9, 1.9, 0.9),
		}, folder)
	end
	return ghost
end)

local function showGhost(frameOf, color, duration)
	local ghost = ghosts:take()
	if not ghost then
		return
	end
	for name, part in ghost do
		part.CFrame = frameOf(name)
		part.Color = color
	end
	Frames.run(duration, function(progress)
		for _, part in ghost do
			part.Transparency = 0.68 + 0.32 * progress
		end
	end, function()
		for _, part in ghost do
			part.CFrame = AWAY
			part.Transparency = 1
		end
		ghosts:give(ghost)
	end)
end

-- Leaves a fading copy of a body where it is right now.
function Glow.ghost(model, color, duration)
	if model then
		showGhost(function(name)
			local limb = Limbs.mount(model, name)
			return if limb then limb.CFrame else AWAY
		end, color, duration)
	end
end

-- A fading body in a pose from R6Poses, anywhere.
function Glow.ghostAt(rootFrame, pose, color, duration)
	local placed = R6Animator.placed(pose, rootFrame)
	showGhost(function(name)
		return placed[name]
	end, color, duration)
end

-- Numbers -----------------------------------------------------------------------------

local numbers = Pool.new(18, function()
	local spot = create("Attachment", {}, holder)
	local gui = create("BillboardGui", { Size = UDim2.fromOffset(200, 60), AlwaysOnTop = true, LightInfluence = 0, Adornee = spot, Enabled = false }, spot)
	local label = create("TextLabel", {
		Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Font = Enum.Font.BuilderSansExtraBold, TextStrokeTransparency = 0.4,
	}, gui)
	return { spot = spot, gui = gui, label = label }
end)

-- A number (or word) that pops up and drifts away.
function Glow.number(position, text, color, size)
	local item = Settings.get("numbers") and numbers:take()
	if not item then
		return
	end
	local sideways = (math.random() - 0.5) * 2.5
	item.spot.WorldPosition = position
	item.label.Text, item.label.TextColor3 = text, color
	item.gui.Enabled = true
	Frames.run(0.8, function(progress)
		local pop = math.clamp(progress / 0.18, 0, 1)
		local fade = math.clamp((progress - 0.55) / 0.45, 0, 1)
		item.label.TextSize = size * (1.6 - 0.6 * TweenService:GetValue(pop, Enum.EasingStyle.Back, Enum.EasingDirection.Out))
		item.label.TextTransparency, item.label.TextStrokeTransparency = fade, 0.4 + 0.6 * fade
		item.gui.StudsOffset = vec(sideways, 0.5 + 2.6 * (1 - (1 - progress) ^ 2), 0)
	end, function()
		item.gui.Enabled = false
		numbers:give(item)
	end)
end

return Glow
