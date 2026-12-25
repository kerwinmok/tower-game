--[[
	First and third person, and the arms you see in first person.

	Roblox hides your body in first person, so the arms are a copy of it that
	follows the camera and moves exactly like the real ones.
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = game:GetService("ReplicatedStorage").Shared
local Config = require(Shared.Config)
local Elements = require(Shared.Elements)
local GearModel = require(Shared.GearModel)
local ActionState = require(script.Parent.ActionState)
local Bodies = require(script.Parent.Bodies)
local CameraFx = require(script.Parent.CameraFx)
local Cinema = require(script.Parent.Cinema)
local ElementFx = require(script.Parent.ElementFx)
local StoneCoat = require(script.Parent.StoneCoat)
local Sword = require(script.Parent.Sword)
local Ui = require(script.Parent.Ui)
local create = require(script.Parent.Create)

local ZOOM = 12
local SHOULDER = Vector3.new(2.2, 0.8, 0) -- the camera looks past the right shoulder
-- The arms are a smaller, slimmer copy of the real ones, which would fill the screen.
local SCALE = 0.52
local ARM_SIZE = Vector3.new(0.46, 1.9, 0.46) * SCALE
local SLEEVE = 2 * SCALE -- extra length behind a shoulder, so the end of an arm that reaches out is never in view
-- How they are held: where the right shoulder is from the camera, how many degrees
-- further up the arms reach, and how each one moves aside between attacks. wrist
-- bends the sword hand, so its arm comes from below while the blade points ahead,
-- and roll turns the edge into view.
-- The other hand has nothing to do then, and is kept low by drop.
local function aside(x, y, z, pitch, yaw)
	return CFrame.new(x, y, z) * CFrame.fromOrientation(math.rad(pitch), math.rad(yaw), 0)
end
local HOLDS = {
	Fists = { at = Vector3.new(0.6, -1, -0.8), lift = 26, right = aside(0.46, 0.1, -0.2, 0, 0), left = aside(-0.52, -0.2, -0.2, 0, 0) },
	-- The blade stays below the crosshair, and to the right of it.
	Katana = { at = Vector3.new(0.7, -0.8, -0.8), lift = 4, wrist = 42, drop = 0.55, roll = math.rad(-52), right = aside(0.46, 0.13, -0.2, -14, -16), left = aside(-0.5, 0, -0.2, 0, 0) },
}
-- Worn gloves are slimmed to these arms, but kept a little too big for them.
local GLOVE = Vector3.new(0.4, 0.5, 0.4) * SCALE
local ATTACK_LIFT = 11 -- brings punches up to the crosshair
local FLAT = Vector3.new(1, 0, 1)
local NORMAL_WIDTH = math.tan(math.rad(Config.View.FieldOfView) / 2)

local player = Players.LocalPlayer

local View = {
	firstPerson = true, -- what is on screen now
}

local prefersFirst = true -- what the player chose
local reasons = {} -- why the body is shown anyway, such as an ultimate

local arms, rightArm, leftArm, sword
local bands = {} -- on each bare arm
local trails = {} -- behind each fist
local swings = 0
local coats = {} -- [arm] = the stone around it, while there is any
local isStale = false -- the sword and the arms no longer look the way they should
local gloves = {} -- [part] = { arm, offset from it, whether it is a piston }
local glovesFor -- which gloves those are
local rest = 1 -- 0 during an attack, 1 between them
local targets = RaycastParams.new()

local function buildArms(character)
	local realRight, realLeft = character:WaitForChild("Right Arm"), character:WaitForChild("Left Arm")
	if arms then
		arms:Destroy()
	end
	arms = create("Model", { Name = "FirstPersonArms" }, nil)
	local humanoid = create("Humanoid", { -- lets the arms wear the avatar's shirt
		RequiresNeck = false,
		BreakJointsOnDeath = false,
		DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None,
		HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff,
		EvaluateStateMachine = false,
	}, arms)
	humanoid:SetStateEnabled(Enum.HumanoidStateType.Dead, false)

	bands, trails, coats, gloves, glovesFor = {}, {}, {}, {}, nil
	isStale = true
	local function copy(real)
		local arm = real:Clone()
		arm:ClearAllChildren()
		arm.Anchored = true
		arm.Size = ARM_SIZE
		arm.CanCollide, arm.CanQuery, arm.CanTouch, arm.CastShadow = false, false, false, false
		arm.LocalTransparencyModifier = 0
		arm.Parent = arms
		bands[arm] = create("Part", {
			Name = "Band", Size = Vector3.new(0.5, 0.08, 0.5) * SCALE, Material = Enum.Material.Neon,
			Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false,
		}, arms)
		table.insert(trails, create("Trail", {
			Attachment0 = create("Attachment", { Position = Vector3.new(-0.2, -0.3, 0) * SCALE }, bands[arm]),
			Attachment1 = create("Attachment", { Position = Vector3.new(0.2, -0.3, 0) * SCALE }, bands[arm]),
			Lifetime = 0.12, LightEmission = 1, LightInfluence = 0, FaceCamera = true,
			Transparency = NumberSequence.new(0.35, 1), WidthScale = NumberSequence.new(1, 0), Enabled = false,
		}, bands[arm]))
		return arm
	end
	rightArm, leftArm = copy(realRight), copy(realLeft)
	for _, child in character:GetChildren() do
		if child:IsA("Shirt") or child:IsA("BodyColors") then
			child:Clone().Parent = arms
		end
	end
	sword = nil
end

local function showArms(visible)
	if arms then
		local parent = if visible then Workspace.CurrentCamera else nil
		if arms.Parent ~= parent then
			arms.Parent = parent
		end
	end
end

-- Copies the gloves the body wears, whenever they are swapped for others.
local function matchGloves(character)
	local worn = character:FindFirstChild("Gear")
	local set, rarity = worn and worn:GetAttribute("Gloves"), worn and worn:GetAttribute("GlovesRarity")
	local wanted = if set then set .. "," .. rarity else "none"
	if wanted == glovesFor then
		return
	end
	glovesFor = wanted
	for part in gloves do
		part:Destroy()
	end
	gloves = {}
	for arm, band in bands do
		band.Transparency = if set then 1 else 0
		local item = { set = set, slot = "Gloves", rarity = rarity }
		for _, piece in if set then GearModel.list(item) else {} do
			local isMine = piece.limb == (if arm == rightArm then "Right Arm" else "Left Arm")
			local part = isMine and GearModel.make(piece, item)
			if part then
				part.Size *= GLOVE
				part.Anchored, part.CastShadow = true, false
				-- Both fists end in the same place, though the glove is not as long as the arm.
				local at = (piece.at + Vector3.yAxis) * GLOVE - Vector3.yAxis * ARM_SIZE.Y / 2
				gloves[part] = { arm = arm, at = CFrame.new(at), isPiston = piece.kind == "Piston" }
				part.Parent = arms
			end
		end
	end
end

-- Gives the arms and the sword the look of the element in use.
local function matchElement()
	isStale = false
	if sword then
		sword:destroy()
		sword = nil
	end
	local element = Elements.of(player:GetAttribute("Element"))
	for _, band in bands do
		band.Color = element.neon
	end
	for _, trail in trails do
		trail.Color = ColorSequence.new(element.pale, element.color)
	end
end

-- Stone around both arms, unless it is on the sword.
local function matchStone(wants)
	if wants == (next(coats) ~= nil) then
		return
	end
	for _, coat in coats do
		coat:destroy()
	end
	coats = {}
	for arm in if wants then bands else {} do
		coats[arm] = StoneCoat.new(arms, true, ARM_SIZE / Vector3.new(1, 2, 1) * 1.12)
	end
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
local function drawArm(arm, frame, look)
	local forward = -frame.UpVector:Dot(look)
	frame += Vector3.yAxis * math.min(forward, 0) * 0.7
	local sleeve = SLEEVE * math.clamp(forward * 2 - 0.4, 0, 1)
	arm.Size = ARM_SIZE + Vector3.yAxis * sleeve
	arm.CFrame = frame * CFrame.new(0, sleeve / 2, 0)
	return frame
end

local function placeArms(dt)
	local character = player.Character
	local body = Bodies.of(character)
	local visible = arms ~= nil and View.firstPerson and not Cinema.covers() and body ~= nil and body.frames.torso ~= nil
	showArms(visible)
	if not visible then
		return
	end

	if isStale then
		matchElement()
	end
	local wantsSword = Bodies.hasSword(character)
	matchStone(not wantsSword and player:GetAttribute("Stone") ~= nil)
	if wantsSword and not sword then
		sword = Sword.new(arms, true, SCALE)
	elseif not wantsSword and sword then
		sword:destroy()
		sword = nil
	end

	-- Only part of the chest's movement, or the arms would leave the screen.
	local frames = body.frames
	-- Arms raised overhead pass close to the camera, so they are held further out.
	local raised = math.max(-frames.rightArm.UpVector.Y, -frames.leftArm.UpVector.Y, 0)
	local sway = CFrame.identity:Lerp(frames.torso, 0.55)
	rest += ((if body.action then 0 else 1) - rest) * math.min(dt * 14, 1)
	local hold = if sword then HOLDS.Katana else HOLDS.Fists
	-- A wider view shrinks what is near the edge, so the arms come closer to match.
	local camera = Workspace.CurrentCamera
	local wider = math.max(math.tan(math.rad(camera.FieldOfView) / 2) / NORMAL_WIDTH, 1) - 1
	local chest = camera.CFrame
		* CFrame.new(0, hold.at.Y - 0.5 * SCALE - 0.5 * raised, hold.at.Z + wider - 1.1 * raised)
		* (sway.Rotation + sway.Position * SCALE)
	local look = camera.CFrame.LookVector
	local right, left = armAt(chest, hold, 1, frames.rightArm), armAt(chest, hold, -1, frames.leftArm)
	if sword then
		sword:place(right, hold.roll * rest)
		local fist = CFrame.new(0, -0.95 * SCALE, 0)
		right *= fist * CFrame.Angles(math.rad(hold.wrist), 0, 0) * fist:Inverse()
	end
	right, left = drawArm(rightArm, right, look), drawArm(leftArm, left, look)
	matchGloves(character)
	for arm, wristband in bands do
		wristband.CFrame = (if arm == rightArm then right else left) * CFrame.new(0, -0.42 * SCALE, 0)
	end
	for arm, coat in coats do
		coat:place(if arm == rightArm then right else left)
	end
	for part, glove in gloves do
		local pump = if glove.isPiston then CFrame.new(0, (0.12 - 0.34 * (1 - rest)) * GLOVE.Y, 0) else CFrame.identity
		part.CFrame = (if glove.arm == rightArm then right else left) * glove.at * pump
	end
end

function View.swish(duration)
	Bodies.swish(player.Character, duration)
	if sword then
		sword:swish(duration)
	end
end

-- The same for a punch: light behind both fists.
function View.swing(duration)
	ElementFx.swing(player, duration)
	swings += 1
	local this = swings
	for _, trail in trails do
		trail.Enabled = true
	end
	task.delay(duration, function()
		if swings == this then
			for _, trail in trails do
				trail.Enabled = false
			end
		end
	end)
end

local function apply()
	View.firstPerson = prefersFirst and next(reasons) == nil
	local body = Bodies.mine()
	if body then
		body.firstPerson = View.firstPerson
	end
	CameraFx.bobbing = if View.firstPerson then 1 else 0.3
	if View.firstPerson then
		player.CameraMinZoomDistance = 0.5
		player.CameraMode = Enum.CameraMode.LockFirstPerson
	else
		player.CameraMode = Enum.CameraMode.Classic
		player.CameraMaxZoomDistance = ZOOM
		player.CameraMinZoomDistance = ZOOM
	end
end

function View.toggle()
	prefersFirst = not prefersFirst
	apply()
end

-- Steps back to show the whole body for as long as the reason lasts.
function View.showBody(reason, isShown)
	reasons[reason] = if isShown then true else nil
	apply()
end

-- In third person the body turns to face wherever the camera looks.
local function steer()
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if Ui.isMenuOpen() then
		UserInputService.MouseBehavior = Enum.MouseBehavior.Default
	elseif not View.firstPerson then
		UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
	end
	if not humanoid or not root or ActionState.isDown() then
		return
	end
	local body = Bodies.of(character)
	if body then
		body.firstPerson = View.firstPerson
	end
	-- The body would turn to face the camera shot.
	humanoid.AutoRotate = View.firstPerson and not Cinema.isPlaying()
	humanoid.CameraOffset = if View.firstPerson then Vector3.zero else SHOULDER
	if View.firstPerson or Ui.isMenuOpen() or Cinema.isPlaying() then
		return
	end
	local _, look = CameraFx.aim()
	local flat = look * FLAT
	if flat.Magnitude > 0.01 then
		root.CFrame = CFrame.lookAlong(root.Position, flat.Unit)
	end
end

-- Where an attack starts, which way it goes, and what it would touch.
function View.aim(reach)
	local eye, look = CameraFx.aim()
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if View.firstPerson or not root then
		return eye, look, Workspace:Raycast(eye, look * reach, targets)
	end
	-- From the head, towards whatever the crosshair is on.
	local head = root.Position + Vector3.yAxis * 1.5
	local start = eye + look * math.max((head - eye):Dot(look), 0)
	local seen = Workspace:Raycast(start, look * (reach + 8), targets)
	local goal = if seen then seen.Position else start + look * reach
	local direction = if (goal - head).Magnitude > 1 then (goal - head).Unit else look
	return head, direction, Workspace:Raycast(head, direction * reach, targets)
end

local function onCharacter(character)
	local humanoid = character:WaitForChild("Humanoid")
	Workspace.CurrentCamera.CameraSubject = humanoid
	-- Falling rubble should shove the player, not knock them flat, and an empty
	-- health bar is handled by the server without ending this body.
	for _, state in { "FallingDown", "Ragdoll", "Dead" } do
		humanoid:SetStateEnabled(Enum.HumanoidStateType[state], false)
	end
	buildArms(character)
	apply()
end

function View.start()
	targets.FilterType = Enum.RaycastFilterType.Include
	targets.FilterDescendantsInstances = { Workspace.Map, Workspace.Debris, Workspace.Mobs }
	ActionState.onReset(function()
		reasons = { down = if player.Character and ActionState.isDown() then true else nil }
		apply()
	end)
	for _, name in Sword.LOOKS do
		player:GetAttributeChangedSignal(name):Connect(function()
			isStale = true
		end)
	end
	player.CharacterAdded:Connect(onCharacter)
	if player.Character then
		task.spawn(onCharacter, player.Character)
	end
	RunService:BindToRenderStep("ViewArms", Enum.RenderPriority.Camera.Value + 2, placeArms)
	RunService:BindToRenderStep("ViewSteer", Enum.RenderPriority.Camera.Value + 3, steer)
end

return View
