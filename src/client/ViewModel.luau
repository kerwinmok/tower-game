--[[
	What you see of yourself in first person: two armored gauntlets and whatever they hold.

	Roblox hides your body in first person. These are a separate, smaller set of arms that
	only exist on this screen, right in front of the camera. In an attack they follow the
	same animations as the real body. Between attacks a blade is held in both hands, up and
	to the right where all of it shows, and so is the bow.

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
local BLADE = 0.6 -- the same for a sword, which would look thin at the size of the arms
local FIST = 0.8 -- from the middle of an arm to what its hand holds
local SLEEVE = 2 -- extra length behind a shoulder, so the end of an arm that reaches out is never in view
local ATTACK_LIFT = 11 -- degrees; brings punches up to the crosshair
local NORMAL_WIDTH = math.tan(math.rad(Config.View.FieldOfView) / 2)
local WALL = 2.3 -- studs ahead at which the arms start to give way to a wall

local function turn(x, y, z)
	return CFrame.Angles(math.rad(x), math.rad(y), math.rad(z))
end

--[[
	How each weapon is held: where the right shoulder is from the camera, how many degrees
	further up the arms reach, and how each one moves aside between attacks.

	A blade has more. wrist bends the hand in an attack, so its arm comes from below while the
	blade points ahead. elbow is the way each forearm runs from its hand, and behind how far
	down the handle the left hand is.
]]
local function aside(x, y, z, pitch, yaw)
	return CFrame.new(x, y, z) * CFrame.fromOrientation(math.rad(pitch), math.rad(yaw), 0)
end
local HOLDS = {
	Fists = { at = vec(0.6, -1, -0.8), lift = 26, right = aside(0.46, 0.1, -0.2, 0, 0), left = aside(-0.52, -0.2, -0.2, 0, 0) },
	Katana = { at = vec(0.7, -0.8, -0.8), lift = 4, wrist = 42, right = CFrame.identity, left = CFrame.identity, behind = 0.5, elbow = vec(0.62, -0.62, 0.5), leftElbow = vec(-0.5, -0.8, 0.42) },
	RingBlade = { at = vec(0.6, -0.86, -0.9), lift = 4, wrist = 42, right = CFrame.identity, left = CFrame.identity, behind = 0.62, elbow = vec(0.62, -0.62, 0.5), leftElbow = vec(-0.5, -0.8, 0.42) },
	Rings = { at = vec(0.62, -0.98, -0.86), lift = 27, right = aside(0.34, 0.3, -0.24, 10, 5), left = aside(-0.48, -0.1, -0.2, 0, -4) },
}
-- Where the handle of a blade is between attacks, by stance: seen from the camera, and turned
-- so that its broad side shows.
local RESTS = {
	Katana = CFrame.new(0.6, -0.5, -1.36) * turn(44, 7, -64),
	KatanaWorld = CFrame.new(0.56, -0.3, -1.2) * turn(68, -24, -78),
	RingBlade = CFrame.new(0.56, -0.54, -1.42) * turn(40, 9, -62),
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

	It is as blocky as the body it belongs to: the same width all the way along, and half as
	wide as it is long, like any arm of six blocks.
]]
local WIDE = 0.86
local GAUNTLET = {
	-- The forearm, its lit seam, and a band at each end.
	{ "octo", vec(WIDE, 1.04, WIDE), CFrame.new(0, 0.06, 0), "plate", MATT, bulk = true },
	{ "octo", vec(WIDE + 0.08, 0.17, WIDE + 0.08), CFrame.new(0, -0.36, 0), "accent", METAL, bulk = true },
	{ "octo", vec(WIDE + 0.03, 0.04, WIDE + 0.03), CFrame.new(0, -0.24, 0), "trim", NEON, bulk = true },
	{ "octo", vec(WIDE + 0.08, 0.17, WIDE + 0.08), CFrame.new(0, 0.52, 0), "accent", METAL, bulk = true },
	-- One thick plate on top, and one on the outside.
	{ "block", vec(0.56, 0.56, 0.12), CFrame.new(0, 0.12, -WIDE / 2 - 0.02), "light", METAL, bulk = true },
	{ "block", vec(0.12, 0.56, 0.5), CFrame.new(WIDE / 2 + 0.02, 0.12, 0), "light", METAL, bulk = true },
}
-- The fist: one block, closed around whatever runs along Z, with a plate on the back of it.
-- An empty fist is the same one with its back turned up.
local HAND = {
	{ "block", vec(WIDE - 0.1, 0.12, WIDE - 0.1), CFrame.new(0, -0.49, 0), "suit", MATT },
	{ "octo", vec(WIDE, 0.52, WIDE), CFrame.new(0, -0.79, 0), "suit", MATT },
	{ "block", vec(0.12, 0.34, 0.6), CFrame.new(WIDE / 2, -0.76, 0), "plate", MATT },
	{ "block", vec(0.6, 0.1, 0.66), CFrame.new(0.06, -1.04, 0), "light", METAL },
}
local KNUCKLES = 4 -- which piece of the hand its trail comes from
local UPTURNED = turn(0, 90, 0)
-- What only one set has.
local EXTRAS = {
	Alley = { -- a fin along the outside, like a folded blade
		{ "wedge", vec(0.07, 0.36, 0.8), CFrame.new(0.56, 0.1, 0) * turn(90, 0, 0), "accent", METAL, bulk = true },
	},
	Lantern = { -- a second layer of plate, and a collar of brass
		{ "octo", vec(0.98, 0.36, 0.98), CFrame.new(0, 0.3, 0), "plate", MATT, bulk = true },
		{ "octo", vec(0.94, 0.05, 0.94), CFrame.new(0, 0.09, 0), "accent", METAL, bulk = true },
	},
	Railbreaker = { -- a piston down each side
		{ "rod", vec(0.8, 0.13, 0.13), CFrame.new(0.36, 0.08, -0.43) * turn(0, 0, 90), "accent", METAL, bulk = true },
		{ "rod", vec(0.8, 0.13, 0.13), CFrame.new(-0.36, 0.08, -0.43) * turn(0, 0, 90), "accent", METAL, bulk = true },
	},
}

local player = Players.LocalPlayer

local ViewModel = {
	SCALE = SCALE,
	BLADE = BLADE,
	RING_SCALE = 0.42, -- of the rings around these arms
	BOW_SCALE = BOW_SCALE,
	isWanted = false, -- set by View, for first person
	rightArm = nil, leftArm = nil, bow = nil, grip = nil, -- where they are, while they are on screen
}

local model, sword
local arms = {} -- { side, pieces, hand, sleeve, trail, coat }
local resting -- where the handle of a blade is between attacks, on its way to one of RESTS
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
		local arm = { side = side, pieces = {}, hand = {} }
		local function sized(frame)
			frame = if side > 0 then frame else mirrored(frame)
			return frame.Rotation + frame.Position * SCALE
		end
		local function add(list, piece)
			local bulk = if piece.bulk then vec(style.bulk, 1, style.bulk) else Vector3.one
			local frame = piece[3]
			frame = frame.Rotation + frame.Position * bulk
			local part = Shapes.part(piece[1], piece[2] * bulk * SCALE, { Name = "Gauntlet", Material = piece[5], Color = style[piece[4]] }, nil)
			part.Parent = model
			table.insert(list, { part = part, tint = piece[4], frame = sized(frame), upturned = sized(UPTURNED * frame) })
		end
		for _, piece in GAUNTLET do
			add(arm.pieces, piece)
		end
		for _, piece in EXTRAS[name] or {} do
			add(arm.pieces, piece)
		end
		for _, piece in HAND do
			add(arm.hand, piece)
		end
		arm.sleeve = Shapes.part("octo", vec(WIDE - 0.06, 1, WIDE - 0.06) * SCALE, { Name = "Sleeve", Material = MATT, Color = style.suit }, nil)
		arm.sleeve.Parent = model
		local knuckles = arm.hand[KNUCKLES].part
		arm.trail = create("Trail", {
			Attachment0 = create("Attachment", { Position = vec(-0.3, 0, 0) * SCALE }, knuckles),
			Attachment1 = create("Attachment", { Position = vec(0.3, 0, 0) * SCALE }, knuckles),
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
		arm.trail.Color = ColorSequence.new(element.pale, element.glow)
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
			arm.coat = StoneCoat.new(model, true, vec(WIDE, 0.95, WIDE) * SCALE * 1.1)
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
	return chest * CFrame.new(side * hold.at.X, 0.5 * SCALE, 0)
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

-- An arm with its hand closed around something that runs along a line.
local function gripping(hand, elbow, along)
	local up = elbow.Unit
	local front = along - up * along:Dot(up)
	if front.Magnitude < 0.05 then
		return reaching(hand, elbow)
	end
	local back = -front.Unit
	return CFrame.fromMatrix(hand + up * FIST * SCALE, up:Cross(back), up, back)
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
	local left = gripping(grip * vec(0, 0, 0.03), LEFT_ELBOW, grip.UpVector)
	local nock = grip * (vec(0.05, 0, 0.62 + 1.55 * math.max(state.draw, 0)) * BOW_SCALE)
	local hand = IDLE_HAND:Lerp(nock, if state.nocked then math.clamp(state.held * 1.2, 0, 1) else 0)
	if state.kick > 0 and not state.nocked then -- it flies back as the string leaves it
		hand = hand:Lerp(vec(0.72, -0.4, -0.42), state.kick * state.held)
	end
	return grip, left, reaching(hand, RIGHT_ELBOW)
end

-- isHolding is whether the hand is closed around something, and not just a fist.
local function place(arm, frame, sleeve, isHolding, parts, frames)
	for _, piece in arm.pieces do
		table.insert(parts, piece.part)
		table.insert(frames, frame * piece.frame)
	end
	for _, piece in arm.hand do
		table.insert(parts, piece.part)
		table.insert(frames, frame * (if isHolding then piece.frame else piece.upturned))
	end
	local long = (0.5 + sleeve) * SCALE
	if math.abs(arm.sleeve.Size.Y - long) > 0.02 then
		arm.sleeve.Size = vec((WIDE - 0.06) * SCALE, long, (WIDE - 0.06) * SCALE)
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
		sword = Sword.new(model, true, BLADE)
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
	local rightSleeve, leftSleeve
	if hold.wrist then
		-- An attack moves the arm, and the arm the blade. Between attacks it is the other way
		-- round: the blade is held somewhere, and both arms reach for it.
		local goal = RESTS[info.stance] or RESTS.Katana
		resting = if resting then resting:Lerp(goal, math.min(dt * 11, 1)) else goal
		local breath = os.clock() * 1.7
		local still = eye * CFrame.new(0, math.sin(breath) * 0.01, 0) * resting * CFrame.Angles(math.sin(breath + 0.8) * 0.008, 0, 0)
		local eased = rest * rest * (3 - 2 * rest)
		local grip = (right * Sword.gripOf(SCALE)):Lerp(still, eased)
		ViewModel.grip = grip
		if sword then
			sword:place(grip)
		end
		local bent = (right * CFrame.Angles(math.rad(hold.wrist), 0, 0)).UpVector
		local along = grip.LookVector
		right = gripping(grip.Position, bent:Lerp(eye:VectorToWorldSpace(hold.elbow).Unit, 0.4 + 0.6 * eased), along)
		left = gripping(grip * vec(0, 0, hold.behind * BLADE), eye:VectorToWorldSpace(hold.leftElbow), along)
		rightSleeve, leftSleeve = SLEEVE, SLEEVE
	else
		resting = nil
		right, rightSleeve = settle(right, look)
		left, leftSleeve = settle(left, look)
	end
	ViewModel.bow = nil
	if isBow then
		local grip, onBow, onString = holdBow(BowState.of(character), casting)
		ViewModel.bow = eye * CFrame.new(0, 0, wider * 0.6) * grip
		left, leftSleeve = eye * CFrame.new(0, 0, wider * 0.6) * onBow, SLEEVE
		right, rightSleeve = blend(eye * CFrame.new(0, 0, wider * 0.6) * onString, right, casting), SLEEVE * (1 - casting) + rightSleeve * casting
	end
	ViewModel.rightArm, ViewModel.leftArm = right, left

	local parts, places = {}, {}
	place(arms[1], right, rightSleeve, hold.wrist ~= nil, parts, places)
	place(arms[-1], left, leftSleeve, hold.wrist ~= nil or isBow, parts, places)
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
	walls.FilterDescendantsInstances = { Workspace.Map, Workspace.Terrain, Workspace.Debris }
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
