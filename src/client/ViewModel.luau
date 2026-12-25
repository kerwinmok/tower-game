--[[
	What you see of yourself in first person: two armored gauntlets and whatever they hold.

	Roblox hides your body in first person. These are a separate, smaller set of arms that
	only exist on this screen, right in front of the camera. With fists, the katana and the
	rings they follow the same animations as the real body. The bow has its own way of
	being held, off to the right and below the crosshair.

	Everything is placed once a frame, after the camera and its effects.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local ArmorStyles = require(ReplicatedStorage.Shared.ArmorStyles)
local Config = require(ReplicatedStorage.Shared.Config)
local Elements = require(ReplicatedStorage.Shared.Elements)
local Gear = require(ReplicatedStorage.Shared.Gear)
local Loadout = require(ReplicatedStorage.Shared.Loadout)
local Shapes = require(ReplicatedStorage.Shared.Shapes)
local Bodies = require(script.Parent.Bodies)
local BowState = require(script.Parent.BowState)
local CameraFx = require(script.Parent.CameraFx)
local Cinema = require(script.Parent.Cinema)
local Settings = require(script.Parent.Settings)
local StoneCoat = require(script.Parent.StoneCoat)
local Sword = require(script.Parent.Sword)
local create = require(script.Parent.Create)

local vec = Vector3.new
local METAL, MATT, NEON = Enum.Material.Metal, Enum.Material.SmoothPlastic, Enum.Material.Neon

local SCALE = 0.52 -- compared with the real arms, which would fill the screen
local SLEEVE = 2 -- extra length behind a shoulder, so the end of an arm that reaches out is never in view
local ATTACK_LIFT = 11 -- degrees; brings punches up to the crosshair
local NORMAL_WIDTH = math.tan(math.rad(Config.View.FieldOfView) / 2)
local WALL = 2.3 -- studs ahead at which the arms start to give way to a wall

local function turn(x, y, z)
	return CFrame.Angles(math.rad(x), math.rad(y), math.rad(z))
end

--[[
	How each weapon is held: where the right shoulder is from the camera, how many degrees
	further up the arms reach, and how each one moves aside between attacks. wrist bends the
	sword hand, so its arm comes from below while the blade points ahead, and roll turns
	the edge into view. drop keeps a left hand low that has nothing to do, and hasBoth
	puts it on the handle too.
]]
local function aside(x, y, z, pitch, yaw)
	return CFrame.new(x, y, z) * CFrame.fromOrientation(math.rad(pitch), math.rad(yaw), 0)
end
local HOLDS = {
	Fists = { at = vec(0.6, -1, -0.8), lift = 26, right = aside(0.46, 0.1, -0.2, 0, 0), left = aside(-0.52, -0.2, -0.2, 0, 0) },
	-- The blade stays below the crosshair, and to the right of it.
	Katana = { at = vec(0.7, -0.8, -0.8), lift = 4, wrist = 42, drop = 0.55, roll = math.rad(-52), right = aside(0.46, 0.13, -0.2, -14, -16), left = aside(-0.5, 0, -0.2, 0, 0) },
	-- The same with a longer blade, and the left hand on the handle behind the right one.
	RingBlade = { at = vec(0.6, -0.86, -0.9), lift = 4, wrist = 42, roll = math.rad(-58), hasBoth = true, right = aside(0.34, 0.06, -0.24, -18, -10), left = aside(0, 0, 0, 0, 0) },
	Rings = { at = vec(0.62, -0.98, -0.86), lift = 27, right = aside(0.34, 0.3, -0.24, 10, 5), left = aside(-0.48, -0.1, -0.2, 0, -4) },
}
HOLDS.Bow = HOLDS.Fists -- for the right hand, when it throws or casts something

-- The bow: where its grip is from the camera and how it leans, at rest, drawn, and for each
-- of its abilities. Then the way each forearm runs from the hand to the elbow.
local BOW_SCALE = 0.3
local BOW = {
	rest = CFrame.new(0.52, -0.62, -1.42) * turn(-4, 7, -38),
	drawn = CFrame.new(0.3, -0.36, -1.5) * turn(0, 2, -24),
	flat = CFrame.new(0.22, -0.5, -1.45) * turn(0, 0, -84),
	up = CFrame.new(0.3, -0.34, -1.3) * turn(52, 0, -14),
	big = CFrame.new(0.2, -0.26, -1.45) * turn(0, 0, -12),
	away = CFrame.new(0.05, -0.55, 0.1) * turn(-24, 0, 0), -- while the other hand casts
}
local LEFT_ELBOW, RIGHT_ELBOW = vec(-0.5, -0.72, 0.62), vec(0.62, -0.42, 0.78)
local IDLE_HAND = vec(0.98, -0.84, -0.9) -- the right one, with nothing drawn

--[[
	A gauntlet, drawn around an arm that hangs down: the fist at -Y, and -Z on top once it
	is raised. Shape, size, place, colour, material. bulk marks armor, which each set makes
	thicker or thinner. The left arm is a mirror image.
]]
local GAUNTLET = {
	-- The hand: a palm, four curled fingers and a thumb, with plates over the knuckles.
	{ "octo", vec(0.42, 0.34, 0.34), CFrame.new(0, -0.76, 0), "suit", MATT },
	{ "block", vec(0.095, 0.17, 0.21), CFrame.new(-0.155, -0.965, 0.03), "suit", MATT },
	{ "block", vec(0.095, 0.19, 0.22), CFrame.new(-0.052, -0.975, 0.03), "suit", MATT },
	{ "block", vec(0.095, 0.18, 0.22), CFrame.new(0.052, -0.97, 0.03), "suit", MATT },
	{ "block", vec(0.09, 0.15, 0.2), CFrame.new(0.153, -0.955, 0.03), "suit", MATT },
	{ "block", vec(0.1, 0.24, 0.12), CFrame.new(-0.235, -0.82, 0.04) * turn(0, 0, 14), "suit", MATT },
	{ "octo", vec(0.4, 0.26, 0.1), CFrame.new(0, -0.76, -0.19) * turn(6, 0, 0), "plate", MATT, bulk = true },
	{ "block", vec(0.36, 0.09, 0.12), CFrame.new(0, -0.93, -0.13) * turn(28, 0, 0), "light", METAL, bulk = true },
	-- The wrist.
	{ "octo", vec(0.46, 0.1, 0.46), CFrame.new(0, -0.55, 0), "accent", METAL, bulk = true },
	{ "octo", vec(0.43, 0.035, 0.43), CFrame.new(0, -0.605, 0), "trim", NEON, bulk = true },
	-- The forearm: a shell that widens to the elbow, a raised plate on top with a lit seam, and
	-- a smaller plate on the outside.
	{ "taper", vec(0.6, 0.92, 0.6), CFrame.new(0, -0.05, 0), "plate", MATT, bulk = true },
	{ "octo", vec(0.36, 0.66, 0.12), CFrame.new(0, -0.02, -0.285) * turn(-5, 0, 0), "light", METAL, bulk = true },
	{ "block", vec(0.028, 0.42, 0.03), CFrame.new(0, -0.02, -0.35) * turn(-5, 0, 0), "trim", NEON, bulk = true },
	{ "octo", vec(0.1, 0.5, 0.32), CFrame.new(0.285, 0.06, 0) * turn(0, 0, 5), "light", METAL, bulk = true },
	{ "octo", vec(0.66, 0.12, 0.66), CFrame.new(0, 0.43, 0), "accent", METAL, bulk = true },
}
-- What only one set has.
local EXTRAS = {
	Alley = { -- a fin along the outside, like a folded blade
		{ "wedge", vec(0.05, 0.3, 0.62), CFrame.new(0.36, 0.02, 0) * turn(90, 0, 0), "accent", METAL, bulk = true },
	},
	Lantern = { -- a second layer of plate, and a collar of brass
		{ "taper", vec(0.7, 0.42, 0.68), CFrame.new(0, 0.2, -0.03), "plate", MATT, bulk = true },
		{ "octo", vec(0.62, 0.05, 0.62), CFrame.new(0, -0.04, -0.01), "accent", METAL, bulk = true },
	},
	Railbreaker = { -- a piston down each side
		{ "rod", vec(0.62, 0.09, 0.09), CFrame.new(0.2, -0.02, -0.27) * turn(0, 0, 90), "accent", METAL, bulk = true },
		{ "rod", vec(0.62, 0.09, 0.09), CFrame.new(-0.2, -0.02, -0.27) * turn(0, 0, 90), "accent", METAL, bulk = true },
	},
}

local player = Players.LocalPlayer

local ViewModel = {
	SCALE = SCALE,
	RING_SCALE = 0.25, -- of the rings around these arms
	BOW_SCALE = BOW_SCALE,
	isWanted = false, -- set by View, for first person
	rightArm = nil, leftArm = nil, bow = nil, grip = nil, -- where they are, while they are on screen
}

local model, sword
local arms = {} -- { side, pieces, sleeve, trail, coat }
local styleName -- which armor the gauntlets are
local isStale = true -- the colours or the sword no longer look the way they should
local swings = 0
local rest = 1 -- 0 during an attack, 1 between them
local casting = 0 -- 1 while the right hand is busy with something other than the bow
local tucked = 0
local walls = RaycastParams.new()

-- Springs: how far the arms trail behind the view, and how far a shot threw them back.
local sway, swayVelocity = Vector3.zero, Vector3.zero
local kick, kickVelocity = Vector3.zero, Vector3.zero
local lastLook

-- Building ---------------------------------------------------------------------------

local function mirrored(frame)
	local flip = vec(-1, 1, 1)
	return CFrame.lookAlong(frame.Position * flip, frame.LookVector * flip, frame.UpVector * flip)
end

local function build(name)
	if model then
		model:Destroy()
	end
	styleName, sword, arms, isStale = name, nil, {}, true
	model = create("Model", { Name = "ViewModel" }, nil)
	local style = ArmorStyles[name] or ArmorStyles.none
	for _, side in { 1, -1 } do
		local arm = { side = side, pieces = {} }
		local function add(piece)
			local bulk = if piece.bulk then vec(style.bulk, 1, style.bulk) else Vector3.one
			local frame = piece[3]
			frame = frame.Rotation + frame.Position * bulk
			local part = Shapes.part(piece[1], piece[2] * bulk * SCALE, { Name = "Gauntlet", Material = piece[5], Color = style[piece[4]] }, nil)
			part.Parent = model
			table.insert(arm.pieces, { part = part, tint = piece[4], frame = (if side > 0 then frame else mirrored(frame)) * CFrame.identity })
		end
		for _, piece in GAUNTLET do
			add(piece)
		end
		for _, piece in EXTRAS[name] or {} do
			add(piece)
		end
		for _, piece in arm.pieces do
			piece.frame = piece.frame.Rotation + piece.frame.Position * SCALE
		end
		arm.sleeve = Shapes.part("octo", vec(0.5, 1, 0.5) * SCALE, { Name = "Sleeve", Material = MATT, Color = style.suit }, nil)
		arm.sleeve.Parent = model
		local knuckles = arm.pieces[8].part
		arm.trail = create("Trail", {
			Attachment0 = create("Attachment", { Position = vec(-0.2, 0, 0) * SCALE }, knuckles),
			Attachment1 = create("Attachment", { Position = vec(0.2, 0, 0) * SCALE }, knuckles),
			Lifetime = 0.12, LightEmission = 1, LightInfluence = 0, FaceCamera = true,
			Transparency = NumberSequence.new(0.35, 1), WidthScale = NumberSequence.new(1, 0), Enabled = false,
		}, knuckles)
		arms[side] = arm
	end
end

-- Gives the trim, the trails and the sword the look of the element in use.
local function matchElement()
	isStale = false
	if sword then
		sword:destroy()
		sword = nil
	end
	local element = Elements.of(player:GetAttribute("Element"))
	local trim = ArmorStyles.trim(player:GetAttribute("Element"))
	for _, arm in arms do
		for _, piece in arm.pieces do
			if piece.tint == "trim" then
				piece.part.Color = trim
			end
		end
		arm.trail.Color = ColorSequence.new(element.pale, element.color)
	end
end

local function wornSet(character)
	local worn = character:FindFirstChild("Gear")
	local set = worn and worn:GetAttribute("Gloves")
	return if set then Gear.SETS[set].name else "none"
end

-- Stone around both arms, unless it is on the sword.
local function matchStone(wants)
	for _, arm in arms do
		if wants and not arm.coat then
			arm.coat = StoneCoat.new(model, true, vec(0.46, 0.95, 0.46) * SCALE * 1.16)
		elseif not wants and arm.coat then
			arm.coat:destroy()
			arm.coat = nil
		end
	end
end

-- Moving -----------------------------------------------------------------------------

local function spring(value, velocity, goal, stiff, damping, dt)
	velocity += ((goal - value) * stiff - velocity * damping) * dt
	return value + velocity * dt, velocity
end

-- Throws the arms back: degrees up and to the side, and studs towards you.
function ViewModel.recoil(up, side, back)
	kickVelocity += vec(up, side, back * 22) * 17
end

--[[
	Everything that moves both arms together: a step in time with the camera's, trailing
	behind when the view turns, thrown back by a shot, and pulled in close to a wall.
]]
local function carried(camera, dt)
	local bob, trailing = Settings.get("bob"), Settings.get("sway")
	local look = camera.LookVector
	local pitch, yaw = math.asin(math.clamp(look.Y, -1, 1)), math.atan2(-look.X, -look.Z)
	local turned = Vector3.zero
	if lastLook then
		local spin = (yaw - lastLook.Y + math.pi) % (2 * math.pi) - math.pi
		turned = vec(pitch - lastLook.X, spin, 0) / dt
	end
	lastLook = vec(pitch, yaw, 0)
	local goal = vec(math.clamp(-turned.X * 0.9, -4, 4), math.clamp(-turned.Y * 0.9, -5, 5), math.clamp(turned.Y * 0.7, -4, 4)) * trailing
	sway, swayVelocity = spring(sway, swayVelocity, goal, 170, 21, dt)
	kick, kickVelocity = spring(kick, kickVelocity, Vector3.zero, 210, 19, dt)

	local pace = math.min(CameraFx.speed / 22, 1) * (if CameraFx.grounded then 1 else 0) * bob * (1 - 0.6 * (1 - rest))
	local stride = CameraFx.stride
	local step = vec(math.cos(stride) * 0.022, -math.abs(math.sin(stride)) * 0.026, 0) * pace

	local reach = Workspace:Raycast(camera.Position, look * WALL, walls)
	local near = if reach then 1 - reach.Distance / WALL else 0
	tucked += (near * rest - tucked) * math.min(dt * 16, 1)

	local out = (Settings.get("hands") - 0.5) * 0.5
	return CFrame.new(step + vec(0, -0.2 * tucked - out * 0.12, 0.62 * tucked + kick.Z * 0.03 - out))
		* turn(sway.X + kick.X - 26 * tucked, sway.Y + kick.Y, sway.Z + math.cos(stride) * 0.7 * pace)
end

-- side is 1 for the right arm and -1 for the left. frame is how the real one is held.
local function armAt(chest, hold, side, frame)
	local raised = math.max(-frame.UpVector.Y, 0)
	local drop = if side < 0 and hold.drop then hold.drop else 0
	return chest * CFrame.new(side * hold.at.X, 0.5 * SCALE - drop, 0)
		* CFrame.identity:Lerp(if side > 0 then hold.right else hold.left, rest)
		* CFrame.Angles(math.rad(hold.lift + ATTACK_LIFT * (1 - rest)) * (1 - raised), 0, 0)
		* (frame.Rotation + frame.Position * SCALE)
		* CFrame.new(side * 0.15 * SCALE, -0.5 * SCALE, 0)
end

-- An arm that swings back would block the view, so it has no sleeve and drops away.
local function settle(frame, look)
	local forward = -frame.UpVector:Dot(look)
	return frame + Vector3.yAxis * math.min(forward, 0) * 0.7, SLEEVE * math.clamp(forward * 2 - 0.4, 0, 1)
end

-- An arm with its fist at a point, and the elbow off in some direction from it.
local function reaching(hand, elbow)
	local up = elbow.Unit
	local right = up:Cross(vec(0, 1, 0.2)).Unit -- its back faces up
	return CFrame.fromMatrix(hand + up * 0.86 * SCALE, -right, up)
end

local function blend(from, to, amount)
	return if amount <= 0 then from elseif amount >= 1 then to else from:Lerp(to, amount)
end

-- Where the bow is from the camera, and both arms on it.
local function holdBow(state, cast)
	local grip = blend(BOW.rest, BOW.drawn, state.held)
	grip = blend(blend(blend(grip, BOW.flat, state.flat), BOW.up, state.up), BOW.big, state.big)
	local shake = if state.waited then math.clamp(state.waited / 2.6, 0, 1) else 0 -- it gets heavy
	local clock = os.clock()
	grip *= CFrame.new(math.noise(clock * 9, 1) * 0.012 * shake, math.noise(clock * 9, 2) * 0.012 * shake, 0.09 * state.kick) * turn(5 * state.kick, 0, 0)
	grip = blend(grip, grip * BOW.away, cast)
	local left = reaching(grip * vec(0, 0, 0.03), LEFT_ELBOW)
	local nock = grip * (vec(0.05, 0, 0.62 + 1.55 * math.max(state.draw, 0)) * BOW_SCALE)
	local hand = IDLE_HAND:Lerp(nock, if state.nocked then math.clamp(state.held * 1.2, 0, 1) else 0)
	if state.kick > 0 and not state.nocked then -- it flies back as the string leaves it
		hand = hand:Lerp(vec(0.72, -0.4, -0.42), state.kick * state.held)
	end
	return grip, left, reaching(hand, RIGHT_ELBOW)
end

local function place(arm, frame, sleeve, parts, frames)
	for _, piece in arm.pieces do
		table.insert(parts, piece.part)
		table.insert(frames, frame * piece.frame)
	end
	local long = (0.5 + sleeve) * SCALE
	if math.abs(arm.sleeve.Size.Y - long) > 0.02 then
		arm.sleeve.Size = vec(0.5 * SCALE, long, 0.5 * SCALE)
	end
	table.insert(parts, arm.sleeve)
	table.insert(frames, frame * CFrame.new(0, 0.42 * SCALE + long / 2, 0))
	if arm.coat then
		arm.coat:place(frame)
	end
end

local function show(isShown)
	local parent = if isShown then Workspace.CurrentCamera else nil
	if model and model.Parent ~= parent then
		model.Parent = parent
	end
end

local function step(dt)
	dt = math.clamp(dt, 1 / 400, 1 / 20)
	local character = player.Character
	local body = Bodies.of(character)
	local isShown = model ~= nil and ViewModel.isWanted and not Cinema.covers() and body ~= nil and body.frames.torso ~= nil
	show(isShown)
	if not isShown then
		ViewModel.rightArm, ViewModel.leftArm, ViewModel.bow, ViewModel.grip, lastLook = nil, nil, nil, nil, nil
		return
	end
	local set = wornSet(character)
	if set ~= styleName then
		build(set)
		show(true)
	end
	if isStale then
		matchElement()
	end
	local wantsSword = Bodies.hasSword(character)
	matchStone(not wantsSword and player:GetAttribute("Stone") ~= nil)
	if wantsSword and not sword then
		sword = Sword.new(model, true, SCALE)
	elseif not wantsSword and sword then
		sword:destroy()
		sword = nil
	end

	local info = Loadout.of(character:GetAttribute("Weapon"), character:GetAttribute("Form"))
	local hold = if sword then HOLDS.Katana else HOLDS[info.hold]
	local isBow = hold == HOLDS.Bow and info.hold == "Bow"
	local isBusy = body.action ~= nil
	local isDrawing = isBow and isBusy and string.sub(body.actionName or "", 1, 3) == "Bow"
	rest += ((if isBusy then 0 else 1) - rest) * math.min(dt * 14, 1)
	casting += ((if isBow and isBusy and not isDrawing then 1 else 0) - casting) * math.min(dt * 18, 1)

	-- Only part of the chest's movement, or the arms would leave the screen.
	local frames = body.frames
	-- Arms raised overhead pass close to the camera, so they are held further out.
	local raised = math.max(-frames.rightArm.UpVector.Y, -frames.leftArm.UpVector.Y, 0)
	local lean = CFrame.identity:Lerp(frames.torso, 0.55)
	-- A wider view shrinks what is near the edge, so the arms come closer to match.
	local camera = Workspace.CurrentCamera
	local wider = math.max(math.tan(math.rad(camera.FieldOfView) / 2) / NORMAL_WIDTH, 1) - 1
	local eye = camera.CFrame * carried(camera.CFrame, dt)
	local chest = eye * CFrame.new(0, hold.at.Y - 0.5 * SCALE - 0.5 * raised, hold.at.Z + wider - 1.1 * raised) * (lean.Rotation + lean.Position * SCALE)

	local look = camera.CFrame.LookVector
	local right, left = armAt(chest, hold, 1, frames.rightArm), armAt(chest, hold, -1, frames.leftArm)
	ViewModel.grip = nil
	if hold.wrist then
		local grip = right * Sword.gripOf(SCALE) * CFrame.Angles(0, 0, hold.roll * rest)
		ViewModel.grip = grip
		if sword then
			sword:place(grip)
		end
		local fist = CFrame.new(0, -0.95 * SCALE, 0)
		right *= fist * CFrame.Angles(math.rad(hold.wrist), 0, 0) * fist:Inverse()
		if hold.hasBoth then
			left = eye * reaching(eye:PointToObjectSpace(grip * vec(0, 0, 0.62 * SCALE)), LEFT_ELBOW)
		end
	end
	local rightSleeve, leftSleeve
	right, rightSleeve = settle(right, look)
	left, leftSleeve = settle(left, look)
	ViewModel.bow = nil
	if isBow then
		local grip, onBow, onString = holdBow(BowState.of(character), casting)
		ViewModel.bow = eye * CFrame.new(0, 0, wider * 0.6) * grip
		left, leftSleeve = eye * CFrame.new(0, 0, wider * 0.6) * onBow, SLEEVE
		right, rightSleeve = blend(eye * CFrame.new(0, 0, wider * 0.6) * onString, right, casting), SLEEVE * (1 - casting) + rightSleeve * casting
	end
	ViewModel.rightArm, ViewModel.leftArm = right, left

	local parts, places = {}, {}
	place(arms[1], right, rightSleeve, parts, places)
	place(arms[-1], left, leftSleeve, parts, places)
	Workspace:BulkMoveTo(parts, places, Enum.BulkMoveMode.FireCFrameChanged)
end

-- Light behind the blade.
function ViewModel.swish(duration)
	if sword then
		sword:swish(duration)
	end
end

-- And behind both fists.
function ViewModel.swing(duration)
	swings += 1
	local this = swings
	for _, arm in arms do
		arm.trail.Enabled = true
	end
	task.delay(duration, function()
		if swings == this then
			for _, arm in arms do
				arm.trail.Enabled = false
			end
		end
	end)
end

function ViewModel.start()
	walls.FilterType = Enum.RaycastFilterType.Include
	walls.FilterDescendantsInstances = { Workspace.Map, Workspace.Debris }
	walls.RespectCanCollide = true
	for _, name in Sword.LOOKS do
		player:GetAttributeChangedSignal(name):Connect(function()
			isStale = true
		end)
	end
	task.spawn(function()
		Shapes.load()
		build("none")
	end)
	RunService:BindToRenderStep("ViewModel", Enum.RenderPriority.Camera.Value + 2, step)
end

return ViewModel
