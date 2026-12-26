--[[
	Everything on a floor that moves or can be used, as it looks on this screen: lifts,
	presses, the crane, the test engine, the pulse of the core. Each is an unseen part with the
	tag Gadgets.TAG (see server/Devices), and what moves is worked out from the shared clock,
	so nothing has to be sent while it does.

	Pads and lifts also carry the player's own body from here, and the wind pulls at it.
]]

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Floors = require(ReplicatedStorage.Shared.Floors)
local Gadgets = require(ReplicatedStorage.Shared.Gadgets)
local Shapes = require(ReplicatedStorage.Shared.Shapes)
local ActionState = require(script.Parent.ActionState)
local CameraFx = require(script.Parent.CameraFx)
local Data = require(script.Parent.Data)
local FireFx = require(script.Parent.FireFx)
local Frames = require(script.Parent.Frames)
local Glow = require(script.Parent.Glow)
local Messages = require(script.Parent.hud.Messages)
local Quality = require(script.Parent.Quality)
local Sfx = require(script.Parent.Sfx)
local Throw = require(script.Parent.Throw)
local Tongues = require(script.Parent.Tongues)
local Ui = require(script.Parent.Ui)
local WorldFx = require(script.Parent.WorldFx)
local create = require(script.Parent.Create)

local vec, rgb, at = Vector3.new, Color3.fromRGB, CFrame.new
local METAL, NEON = Enum.Material.Metal, Enum.Material.Neon
local UP, FLAT = Vector3.yAxis, vec(1, 0, 1)
local LYING = CFrame.Angles(0, 0, math.pi / 2) -- a rod, standing up
local HEAT, CORE = rgb(230, 100, 30), rgb(246, 168, 76)
local WARN = rgb(255, 84, 52)
local READY, RESTING = rgb(134, 214, 150), rgb(150, 52, 40)
local STEEL, IRON, DARK = rgb(120, 128, 138), rgb(74, 70, 70), rgb(38, 41, 47)
local SEEN = 260 -- studs from which any of it is worth moving
local PAD_WAIT = 0.6 -- seconds after landing before a pad works again
local BUBBLES = 0.16 -- seconds between bubbles in a lake of metal

local player = Players.LocalPlayer
local folder = create("Folder", { Name = "Gadgets" }, Glow.folder)

local GadgetFx = {}

local items = {} -- [part] = what is drawn for it
local told = {} -- hints this player has seen

local function clock()
	return Workspace:GetServerTimeNow()
end

local function body()
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	return root, humanoid
end

local function hint(kind, text)
	if not told[kind] then
		told[kind] = true
		Messages.toast(text, Ui.GOLD)
	end
end

-- Building blocks -------------------------------------------------------------------------

local function solid(item, shape, size, color, material, transparency)
	local part = Shapes.part(shape, size, { Name = "Gadget", Color = color, Material = material or METAL, Parent = item.folder })
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
	part.Transparency = transparency or 0
	return part
end

-- A circle that can change its size, out of curves. With isWall it stands up like a fence.
local function circle(item, width, color, isWall)
	local arcs = {}
	for index = 1, 6 do
		local from, to = create("Attachment", {}, item.holder), create("Attachment", {}, item.holder)
		arcs[index] = {
			from = from, to = to, first = CFrame.Angles(0, (index - 1) * math.pi / 3, 0), second = CFrame.Angles(0, index * math.pi / 3, 0),
			beam = create("Beam", {
				Attachment0 = from, Attachment1 = to, Width0 = width, Width1 = width, FaceCamera = not isWall, Segments = 10, LightEmission = 1, LightInfluence = 0,
				Brightness = 2, Color = ColorSequence.new(color), Transparency = NumberSequence.new(if isWall then 0.4 else 0.1), Enabled = false,
			}, item.holder),
		}
	end
	return arcs
end

local BEND = 4 / 3 * math.tan(math.pi / 12) -- how a curve has to bulge to be a sixth of a circle
local STANDING = CFrame.Angles(math.pi / 2, 0, 0) -- turns the width of a curve upright

local function setCircle(arcs, position, radius, isWall)
	for _, arc in arcs do
		arc.beam.Enabled = radius ~= nil
		if radius then
			local out = vec(0, 0, -radius)
			local middle = at(position)
			-- Curves leave along the attachments' sideways direction.
			local from, to = middle * arc.first * at(out) * CFrame.Angles(0, math.pi, 0), middle * arc.second * at(out) * CFrame.Angles(0, math.pi, 0)
			arc.from.WorldCFrame, arc.to.WorldCFrame = if isWall then from * STANDING else from, if isWall then to * STANDING else to
			arc.beam.CurveSize0, arc.beam.CurveSize1 = BEND * radius, BEND * radius
		end
	end
end

local function tint(arcs, color, transparency)
	for _, arc in arcs do
		arc.beam.Color = ColorSequence.new(color)
		arc.beam.Transparency = NumberSequence.new(transparency)
	end
end

-- Seconds since a device was switched on, or nil if it is resting.
local function since(part, now)
	local from = part:GetAttribute("At")
	return from and now - from
end

-- What each kind looks like ---------------------------------------------------------------
-- make(item, part) builds it, and step(item, part, now, dt) moves it.

local kinds = {}

kinds.Console = {
	step = function(_, part, now)
		local left = (part:GetAttribute("ReadyAt") or 0) - now
		Ui.set(part, "Color", if left <= 0 then READY else RESTING)
	end,
}

kinds.Pylon = {
	make = function(item, part)
		item.ball = solid(item, "ball", Vector3.one * 2.6, item.glow, NEON)
		item.ball.CFrame = part.CFrame
		item.shell = solid(item, "ball", Vector3.one * 4, item.glow, Enum.Material.ForceField)
		item.shell.CFrame = part.CFrame
	end,
	step = function(item, part, now)
		local left = (part:GetAttribute("ReadyAt") or 0) - now
		local share = if left <= 0 then 1 else math.clamp(1 - left / Gadgets.Pylon.again, 0, 1) * 0.6
		item.ball.Size = Vector3.one * (1.2 + 1.4 * share + 0.25 * math.sin(now * 5) * share)
		item.ball.Color = DARK:Lerp(item.glow, share)
		item.shell.Transparency = if left <= 0 then 0 else 1
	end,
}

kinds.Pad = {
	step = function(item, part, now)
		if now > (item.nextRing or 0) and item.away < 90 then
			item.nextRing = now + 1.7
			Glow.ring(part.Position + UP * 0.8, 6, 0.22, 0.9, item.glow)
		end
	end,
}

kinds.Lift = {
	make = function(item, part)
		local top, radius = part:GetAttribute("Top"), Gadgets.Lift.radius
		item.shaft = solid(item, "rod", vec(top, radius * 2, radius * 2), item.glow, NEON, 1)
		item.shaft.CFrame = part.CFrame * at(0, top / 2, 0) * LYING
		item.base = solid(item, "rod", vec(0.3, radius * 2, radius * 2), item.glow, NEON, 1)
		item.base.CFrame = part.CFrame * at(0, 0.3, 0) * LYING
		local box = solid(item, "block", vec(radius * 1.5, 0.2, radius * 1.5), item.glow, METAL, 1)
		box.CFrame = part.CFrame
		item.flow = create("ParticleEmitter", {
			Texture = "rbxasset://textures/particles/SquareParticle.png", Color = ColorSequence.new(item.glow), LightEmission = 1, LightInfluence = 0, Brightness = 2,
			Size = NumberSequence.new(0.3), Squash = NumberSequence.new(3), Orientation = Enum.ParticleOrientation.VelocityParallel, EmissionDirection = Enum.NormalId.Top,
			Speed = NumberRange.new(38, 60), Lifetime = NumberRange.new(top / 60, top / 46), SpreadAngle = Vector2.zero, Rate = 26, Enabled = false,
			Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(0.8, 0.4), NumberSequenceKeypoint.new(1, 1) }),
		}, box)
		item.arcs = circle(item, 0.5, item.glow)
	end,
	step = function(item, part, now)
		local isOn = part:GetAttribute("On") == true
		item.shaft.Transparency = if isOn then 0.9 + 0.03 * math.sin(now * 3) else 1
		item.base.Transparency = if isOn then 0.45 else 1
		item.flow.Enabled = isOn and Quality.now.particles > 0.4
		setCircle(item.arcs, part.Position + UP * (now * 26 % part:GetAttribute("Top")), if isOn then Gadgets.Lift.radius else nil)
	end,
}

kinds.Press = {
	make = function(item, part)
		local size = part:GetAttribute("Size")
		item.parts = {
			{ solid(item, "block", vec(size.X, 5, size.Z), IRON), at(0, 2.5, 0) },
			{ solid(item, "block", vec(size.X - 2, 0.5, size.Z - 2), DARK, Enum.Material.DiamondPlate), at(0, -0.1, 0) },
			{ solid(item, "block", vec(size.X + 1.4, 1.4, size.Z + 1.4), DARK), at(0, 4.6, 0) },
			{ solid(item, "octo", vec(size.X * 0.6, 4, size.Z * 0.6), IRON), at(0, 7, 0) },
			{ solid(item, "rod", vec(44, 5, 5), STEEL), at(0, 30, 0) * LYING },
			{ solid(item, "block", vec(size.X + 0.2, 0.7, size.Z + 0.2), rgb(214, 164, 70)), at(0, 1.2, 0) },
		}
		item.lines = {}
		for side = -1, 1, 2 do
			for _, line in { { vec(0.5, 0.1, size.Z), vec(side * size.X / 2, 0.16, 0) }, { vec(size.X, 0.1, 0.5), vec(0, 0.16, side * size.Z / 2) } } do
				local strip = solid(item, "block", line[1], WARN, NEON)
				strip.CFrame = part.CFrame * at(line[2])
				table.insert(item.lines, strip)
			end
		end
	end,
	step = function(item, part, now)
		local info = Gadgets.Press
		local down, left = Gadgets.press(now, part:GetAttribute("Offset"))
		local shiver = if left > 0 and left < 0.5 then math.sin(now * 90) * 0.12 else 0
		local place = part.CFrame * at(shiver, (1 - down) * info.high + 0.1, 0)
		for _, piece in item.parts do
			piece[1].CFrame = place * piece[2]
		end
		local isNear = left > 0 and left < info.warns
		for _, strip in item.lines do
			strip.Transparency = if isNear then 0.1 + 0.5 * (left * 5 % 1) else 0.75
			strip.Color = if isNear then WARN else rgb(150, 110, 60)
		end
		if left <= 0 and (item.left or 0) > 0 then
			local size = part:GetAttribute("Size")
			for side = -1, 1, 2 do
				Glow.dust(part.Position + vec(side * size.X / 2, 0.6, 0), 9, 4, 20)
				Glow.sparks(part.Position + vec(side * size.X / 2, 0.8, 0), CORE, 8)
			end
			CameraFx.shakeFrom(part.Position, 0.5, 90)
			Sfx.playAt("press", part.Position, 1)
		end
		item.left = left
	end,
}

kinds.Pulse = {
	make = function(item)
		item.wall = circle(item, Gadgets.Pulse.low, item.glow, true)
		item.line = circle(item, 0.9, item.glow:Lerp(Color3.new(1, 1, 1), 0.6))
	end,
	step = function(item, part, now)
		local inner, outer = part:GetAttribute("Inner"), part:GetAttribute("Outer")
		local radius, left, turn = Gadgets.pulse(now, inner, outer)
		local fade = if radius then math.clamp((radius - outer * 0.75) / (outer * 0.25), 0, 1) else 0
		if radius then
			tint(item.wall, item.glow, 0.35 + 0.65 * fade)
			tint(item.line, item.glow:Lerp(Color3.new(1, 1, 1), 0.6), fade)
		end
		setCircle(item.wall, part.Position + UP * Gadgets.Pulse.low / 2, radius, true)
		setCircle(item.line, part.Position + UP * 0.4, radius)
		if left < Gadgets.Pulse.warns and item.warned ~= turn then
			item.warned = turn
			Sfx.playAt("pulseWarn", part.Position + UP * 8, 1)
			Glow.ring(part.Position + UP, inner + 12, 0.8, Gadgets.Pulse.warns, item.glow)
			local root = body()
			if root and (root.Position - part.Position).Magnitude < outer and math.abs(root.Position.Y - part.Position.Y) < 20 then
				hint("Pulse", "The core is about to pulse. Jump over the wave!")
			end
		elseif item.turn and item.turn ~= turn then
			Sfx.playAt("pulse", part.Position + UP * 8, 1.2)
			CameraFx.shakeFrom(part.Position, 0.4, 160)
			Glow.flash(part.Position + UP * 10, item.glow, 60, 5, 0.6)
		end
		item.turn = turn
	end,
}

kinds.Crane = {
	make = function(item)
		local crate, dark = rgb(158, 84, 52), rgb(92, 48, 34)
		item.trolley = {
			{ solid(item, "block", vec(10, 3, 20), rgb(214, 164, 70)), at(0, 25, 0) },
			{ solid(item, "block", vec(6, 5, 8), DARK), at(0, 22, 0) },
		}
		item.load = {
			{ solid(item, "block", vec(22, 10, 10), crate), at(0, 5, 0) },
			{ solid(item, "block", vec(22.6, 1, 10.6), dark), at(0, 0.6, 0) },
			{ solid(item, "block", vec(22.6, 1, 10.6), dark), at(0, 9.6, 0) },
			{ solid(item, "block", vec(3, 1.4, 3), STEEL), at(0, 11, 0) },
		}
		for index = -2, 2 do
			table.insert(item.load, { solid(item, "block", vec(1, 9, 10.7), dark), at(index * 5.1, 5, 0) })
		end
		item.cables = { solid(item, "block", Vector3.one, DARK), solid(item, "block", Vector3.one, DARK) }
		item.ring = circle(item, 0.6, WARN)
		item.cross = circle(item, 0.4, WARN)
	end,
	step = function(item, part, now)
		local info, time = Gadgets.Crane, since(part, now)
		local hook = Gadgets.trolley(part, now)
		local down = if time then Gadgets.load(time) else 0
		local isLoose = time ~= nil and time < info.falls
		local sway = if time then 0 else math.sin(now * 1.3) * 0.02
		local load = at(hook - UP * info.high * down) * CFrame.Angles(sway, 0, if isLoose then time * 0.12 else sway)
		for _, piece in item.trolley do
			piece[1].CFrame = at(hook) * piece[2]
		end
		for _, piece in item.load do
			piece[1].CFrame = load * piece[2]
		end
		for index, cable in item.cables do
			local top, bottom = hook + vec(0, 21, index * 3 - 4.5), load * vec(0, 11.6, index * 1.6 - 2.4)
			local long = (top - bottom).Magnitude
			cable.Size, cable.CFrame = vec(0.35, 0.35, long), CFrame.lookAt((top + bottom) / 2, bottom)
			cable.Transparency = if isLoose then 1 else 0
		end
		local ground = hook - UP * (info.high - 0.25)
		setCircle(item.ring, ground, if time and time > info.falls then nil else info.radius)
		setCircle(item.cross, ground, if time and time > info.falls then nil else info.radius * (0.3 + 0.6 * (1 - now * 0.7 % 1)))
	end,
}

kinds.Jet = {
	make = function(item, part)
		item.from, item.to = create("Attachment", {}, item.holder), create("Attachment", {}, item.holder)
		item.from.WorldPosition = part.Position
		item.to.WorldPosition = part.CFrame * vec(0, 0, -Gadgets.Jet.long)
		item.flames = {}
		for index, look in {
			{ 17, 11, rgb(240, 84, 30), rgb(200, 40, 18), 0.25 }, { 12, 6, rgb(255, 168, 60), rgb(255, 110, 30), 0.15 }, { 7, 2, rgb(200, 226, 255), rgb(255, 214, 140), 0 },
		} do
			item.flames[index] = create("Beam", {
				Attachment0 = item.from, Attachment1 = item.to, FaceCamera = true, Segments = 1, Width0 = look[1], Width1 = look[2], LightEmission = 0.5, LightInfluence = 0, Brightness = 1.8,
				Color = ColorSequence.new(look[3], look[4]), Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, look[5]), NumberSequenceKeypoint.new(0.75, look[5] + 0.15), NumberSequenceKeypoint.new(1, 1) }),
				ZOffset = index, Enabled = false,
			}, item.holder)
			item.flames[index]:SetAttribute("Wide", look[1])
		end
		item.mouth = solid(item, "rod", vec(1, 13, 13), DARK, NEON)
		item.mouth.CFrame = part.CFrame * at(0, 0, 0.6) * CFrame.Angles(0, math.pi / 2, 0)
		item.light = create("PointLight", { Range = 60, Color = HEAT, Brightness = 0, Shadows = false }, item.mouth)
	end,
	step = function(item, part, now)
		local info, time = Gadgets.Jet, since(part, now)
		local isOn = time ~= nil and time > info.starts and time < info.starts + info.lasts
		local spool = if not time then 0 elseif time < info.starts then time / info.starts elseif isOn then 1 else 0
		item.mouth.Color = rgb(26, 22, 22):Lerp(rgb(255, 190, 110), spool ^ 2)
		item.light.Brightness = if isOn then 5 + math.noise(now * 12) * 3 else spool * 1.5
		for _, flame in item.flames do
			flame.Enabled = isOn
			if isOn then
				local wide = flame:GetAttribute("Wide")
				flame.Width0 = wide * (0.9 + 0.25 * math.noise(now * 16, wide))
				flame.Width1 = wide * (0.7 + 0.5 * math.noise(now * 11, wide + 9))
			end
		end
		if time and not item.isSpooling then
			Sfx.playAt("engineStart", part.Position, 1.2)
		elseif isOn and not item.isOn then
			Sfx.playAt("engineFire", part.Position, 1.4)
			CameraFx.shakeFrom(part.Position, 0.8, 170)
		end
		item.isSpooling, item.isOn = time ~= nil, isOn
		if isOn and now > (item.nextPuff or 0) then
			item.nextPuff = now + 0.05
			local look = part.CFrame.LookVector
			local spot = part.CFrame * vec(math.random(-7, 7), math.random(-7, 5), -math.random(20, info.long))
			Tongues.lick(spot, look + UP * 0.2, 7 + math.random() * 7, 4, 0.3, look * 60)
			Tongues.fleck(spot, look * 70 + UP * math.random(4, 22), 2, 0.5)
			CameraFx.shakeFrom(part.CFrame * vec(0, 0, -info.long / 2), 0.05, 120)
		end
	end,
}

kinds.Pour = {
	make = function(item)
		item.stream = { solid(item, "rod", Vector3.one, HEAT, NEON), solid(item, "rod", Vector3.one, CORE, NEON) }
		item.pool = { solid(item, "rod", Vector3.one, HEAT, NEON), solid(item, "rod", Vector3.one, CORE, NEON) }
		item.ring = circle(item, 0.7, WARN)
		item.light = create("PointLight", { Range = 50, Color = HEAT, Brightness = 0, Shadows = false }, item.pool[1])
	end,
	step = function(item, part, now)
		local info, time = Gadgets.Pour, since(part, now)
		local radius, from = part:GetAttribute("Radius"), part:GetAttribute("From")
		if time then
			item.began = now - time -- it cools down for a while after the server is done with it
		end
		local past = item.began and now - item.began or math.huge
		local ends = info.starts + info.lasts
		local falls = math.clamp((past - info.starts + 0.35) / 0.35, 0, 1) -- how far down the front of it is
		local tail = math.clamp((past - ends) / 0.4, 0, 1) -- and its end
		local top, bottom = from * (1 - tail), from * (1 - falls)
		for index, part2 in item.stream do
			local wide = (if index == 1 then 5.4 else 3) * (1 + 0.12 * math.noise(now * 9, index))
			local isShown = top - bottom > 0.2 and past < ends + 0.5
			part2.Transparency = if isShown then 0 else 1
			part2.Size = vec(math.max(top - bottom, 0.1), wide, wide)
			part2.CFrame = part.CFrame * at(0, (top + bottom) / 2, 0) * LYING
		end
		local spread = math.clamp((past - info.starts) / 0.5, 0, 1)
		local cooled = math.clamp((past - ends) / 1.6, 0, 1)
		for index, disc in item.pool do
			local across = radius * 2 * spread * (if index == 1 then 1 else 0.62 * (1 - cooled))
			disc.Transparency = if spread <= 0 or cooled >= 1 then 1 else cooled ^ 2
			disc.Size = vec(0.2 + index * 0.05, math.max(across, 0.1), math.max(across, 0.1))
			disc.Color = (if index == 1 then HEAT else CORE):Lerp(rgb(70, 24, 16), cooled)
			disc.CFrame = part.CFrame * at(0, 0.14, 0) * LYING
		end
		item.light.Brightness = 4 * spread * (1 - cooled)
		setCircle(item.ring, part.Position + UP * 0.4, if past < ends then radius else nil)
		if time and not item.isOn then
			Sfx.playAt("pour", part.Position, 1.1)
		end
		item.isOn = time ~= nil
		if spread > 0 and cooled <= 0 and now > (item.nextPuff or 0) then
			item.nextPuff = now + 0.08
			local angle = math.random() * math.pi * 2
			local spot = part.Position + vec(math.cos(angle), 0, math.sin(angle)) * radius * math.random()
			Tongues.lick(spot, UP, 4 + math.random() * 4, 2.4, 0.4, UP * 6)
			Tongues.fleck(spot, vec(math.cos(angle) * 18, 22, math.sin(angle) * 18), 1.4, 0.5)
		end
	end,
}

kinds.Vent = {
	step = function(item, part, now)
		local info, time = Gadgets.Vent, since(part, now)
		if time and not item.isOn then
			Sfx.playAt("vent", Workspace.CurrentCamera.CFrame.Position, 1.2)
			Messages.banner("BAY OPEN", "Enemies go out. Hold on!", Ui.ORANGE)
		end
		item.isOn = time ~= nil
		if not time or time < info.starts or time > info.starts + info.lasts or now < (item.nextPuff or 0) then
			return
		end
		item.nextPuff = now + 0.03
		local size, look = part:GetAttribute("Size"), part.CFrame.LookVector
		local spot = part.CFrame * vec((math.random() - 0.5) * size.X, (math.random() - 0.7) * size.Y * 0.7, (math.random() - 0.3) * size.Z * 0.8)
		Glow.streak(spot, look, math.random(16, 34), 0.12, 0.08, rgb(222, 234, 246))
		if math.random() < 0.3 then
			Glow.dust(vec(spot.X, part.Position.Y - 24, spot.Z), 3, 4, 30, Vector2.new(20, 20))
		end
		CameraFx.shake(0.03)
	end,
}

kinds.Lava = {
	step = function(item, part, now)
		if now < (item.nextBubble or 0) then
			return
		end
		item.nextBubble = now + BUBBLES / math.max(Quality.now.particles, 0.2)
		local eye = Workspace.CurrentCamera.CFrame.Position
		local angle, away = math.random() * math.pi * 2, 24 + math.random() * 90
		local spot = vec(eye.X + math.cos(angle) * away, part.Position.Y, eye.Z + math.sin(angle) * away)
		local offset = spot - part.Position
		local half = part:GetAttribute("Half")
		local hit = math.abs(offset.X) < half and math.abs(offset.Z) < half and Workspace:Raycast(spot + UP * 7, UP * -9)
		if hit and hit.Material == Enum.Material.CrackedLava then
			Tongues.lick(spot, UP + vec(math.random() - 0.5, 0, math.random() - 0.5) * 0.4, 3 + math.random() * 5, 2 + math.random() * 1.6, 0.5 + math.random() * 0.4, UP * 3)
			if math.random() < 0.35 then
				Glow.sparks(spot + UP, HEAT, 5)
			end
		end
	end,
}

-- Hoops that turn around the core, each its own way.
kinds.Hoops = {
	make = function(item, part)
		item.hoops = {}
		for index = 1, part:GetAttribute("Count") do
			local radius = part:GetAttribute("Radius") + index % 2 * 3
			local hoop = { y = (index - 0.5) * part:GetAttribute("Gap"), spin = (if index % 2 == 0 then 1 else -1) * (0.25 + 0.08 * index), parts = {} }
			for piece = 0, 5 do
				local place = CFrame.Angles(0, piece * math.pi / 3, 0) * at(0, 0, radius)
				local long = radius * 0.86
				table.insert(hoop.parts, { solid(item, "block", vec(long, 2.4, 1.6), rgb(196, 206, 210)), place })
				table.insert(hoop.parts, { solid(item, "block", vec(long * 0.7, 0.5, 0.4), item.glow, NEON), place * at(0, 0, 0.9) })
			end
			item.hoops[index] = hoop
		end
	end,
	step = function(item, part, now)
		for index, hoop in item.hoops do
			local tilt = math.sin(now * 0.6 + index) * 0.09
			local middle = part.CFrame * at(0, hoop.y + math.sin(now * 0.8 + index * 2) * 1.5, 0) * CFrame.Angles(tilt, now * hoop.spin, 0)
			for _, piece in hoop.parts do
				piece[1].CFrame = middle * piece[2]
			end
		end
	end,
}

-- Keeping them up to date --------------------------------------------------------------------

local function remove(part)
	local item = items[part]
	items[part] = nil
	if item and item.folder then
		item.folder:Destroy()
	end
end

local function add(part)
	if part:IsDescendantOf(Workspace) and not items[part] then
		items[part] = { area = Floors.areaAt(part.Position), kind = kinds[part.Name], name = part.Name }
	end
end

local function show(item, part)
	local floor = Floors.list[item.area]
	item.glow = if floor then floor.glow else Ui.BLUE
	item.folder = create("Folder", { Name = part.Name }, folder)
	item.holder = create("Part", { Name = "Holder", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Transparency = 1, Size = Vector3.one, CFrame = part.CFrame }, item.folder)
	if item.kind.make then
		item.kind.make(item, part)
	end
end

local function step(dt)
	local area, now, eye = player:GetAttribute("Area") or 0, clock(), Workspace.CurrentCamera.CFrame.Position
	for part, item in items do
		if not item.kind then
			continue
		elseif item.area ~= area then
			if item.folder then -- it is on a floor the player has left
				item.folder:Destroy()
				items[part] = { area = item.area, kind = item.kind, name = item.name }
			end
			continue
		end
		if not item.folder then
			show(item, part)
		end
		item.away = (part.Position - eye).Magnitude
		if item.away < SEEN or item.name == "Vent" or item.name == "Lava" then
			item.kind.step(item, part, now, dt)
		end
	end
end

-- Carrying the player --------------------------------------------------------------------------

local paddedAt, risenAt = 0, 0

local function carry(_, dt)
	local area = player:GetAttribute("Area") or 0
	local root, humanoid = body()
	if area == 0 or not root or not humanoid or ActionState.isDown() then
		return
	end
	local now = os.clock()
	for part, item in items do
		if item.area ~= area then
			continue
		end
		local offset = root.Position - part.Position
		local flat = (offset * FLAT).Magnitude
		if item.name == "Pad" and now > paddedAt and offset.Y > 1 and offset.Y < 4.6 and flat < Gadgets.Pad.radius * 0.85 and ActionState.canBegin("dash") then
			local pad = { at = part.Position, to = part:GetAttribute("To"), high = part:GetAttribute("High") }
			local seconds = Throw.fromPad(pad, root, humanoid)
			if seconds then
				paddedAt = now + seconds + PAD_WAIT
				Data.ask("launch", part)
			end
			return
		elseif item.name == "Lift" and part:GetAttribute("On") and flat < Gadgets.Lift.radius and offset.Y > 0 and now > risenAt then
			local info, top = Gadgets.Lift, part:GetAttribute("Top")
			local feet = offset.Y - 3
			local velocity = root.AssemblyLinearVelocity
			if feet > top - 1 then
				-- Whoever is in the middle of something waits at the top until it is over.
				local pad = { at = root.Position - UP * 3.2, to = part:GetAttribute("To"), high = info.high }
				local seconds = Throw.fromPad(pad, root, humanoid)
				if seconds then
					risenAt = now + seconds + PAD_WAIT
					Data.ask("launch", part)
				else
					root.AssemblyLinearVelocity = vec(velocity.X, 4, velocity.Z)
				end
			else
				if not item.isCarrying then
					Sfx.play("lift", 0.9)
					humanoid:ChangeState(Enum.HumanoidStateType.Freefall)
				end
				-- Off the ground it holds on to them, whichever way they walk.
				local along = if feet < 4 then velocity * FLAT else offset * FLAT * -info.pull
				root.AssemblyLinearVelocity = along + UP * math.min(velocity.Y + 9, info.speed)
			end
			item.isCarrying = true
			return
		elseif item.name == "Lift" then
			item.isCarrying = false
		elseif item.name == "Vent" then
			local time, info, half = since(part, clock()), Gadgets.Vent, part:GetAttribute("Size") / 2
			local inside = part.CFrame:PointToObjectSpace(root.Position)
			if time and time > info.starts and time < info.starts + info.lasts and math.abs(inside.X) < half.X and math.abs(inside.Z) < half.Z then
				root.CFrame += part.CFrame.LookVector * 11 * dt
			end
		end
	end
end

-- Messages from the server --------------------------------------------------------------------

local seen = {}

function seen.blast(position, radius)
	FireFx.burst(position, radius * 0.62, 1)
	WorldFx.slam(position - UP * 2.4, radius * 0.8, HEAT)
	CameraFx.shakeFrom(position, 0.9, 110)
	Sfx.playAt("fireBurst", position, 1.1)
	Sfx.playAt("boom", position, 0.8)
end

function seen.load(ground, radius)
	WorldFx.slam(ground, radius, rgb(255, 190, 110))
	Glow.dust(ground + UP, 26, 9, 34)
	CameraFx.shakeFrom(ground, 1, 150)
	Sfx.playAt("crash", ground, 1.2)
	Sfx.playAt("press", ground, 1.2)
end

function seen.splash(position)
	FireFx.burst(position, 5, 0.6)
	Sfx.playAt("ignite", position, 0.8)
end

-- Lightning from one point to others: a few straight pieces that do not quite line up.
function seen.arc(from, targets)
	local color = Floors.list[Floors.areaAt(from)].glow
	Glow.flash(from, color, 50, 6, 0.4)
	Sfx.playAt("zap", from, 1.1)
	if #targets == 0 then
		Glow.sparks(from, color, 16)
	end
	for _, to in targets do
		for strand = 0, 1 do
			local last, pieces = from, 7
			for index = 1, pieces do
				local loose = if index == pieces then 0 else 3.2
				local point = from:Lerp(to, index / pieces) + vec(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * loose
				Glow.streak((last + point) / 2, point - last, (point - last).Magnitude + 0.3, if strand == 0 then 0.34 else 0.12, 0.12 + strand * 0.08, if strand == 0 then color else Color3.new(1, 1, 1))
				last = point
			end
		end
		Glow.sparks(to, color, 12)
		Glow.halo(to, 6, 0.6, 0.3, color)
	end
	CameraFx.shakeFrom(from, 0.5, 80)
end

function GadgetFx.seen(what, ...)
	seen[what](...)
end

function GadgetFx.start()
	Shapes.load()
	CollectionService:GetInstanceAddedSignal(Gadgets.TAG):Connect(add)
	CollectionService:GetInstanceRemovedSignal(Gadgets.TAG):Connect(remove)
	for _, part in CollectionService:GetTagged(Gadgets.TAG) do
		add(part)
	end
	Frames.always(step)
	RunService.PreSimulation:Connect(carry)
end

return GadgetFx
