--[[
	First and third person, and the arms you see in first person.

	Roblox hides your body in first person, so the arms are a copy of it that
	follows the camera and moves exactly like the real ones.
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Gear = require(game:GetService("ReplicatedStorage").Shared.Gear)
local ActionState = require(script.Parent.ActionState)
local Bodies = require(script.Parent.Bodies)
local CameraFx = require(script.Parent.CameraFx)
local Sword = require(script.Parent.Sword)
local Ui = require(script.Parent.Ui)
local create = require(script.Parent.Create)

local ZOOM = 12
local SHOULDER = Vector3.new(2.2, 0.8, 0) -- the camera looks past the right shoulder
local ARMS_AT = CFrame.new(0, -1.5, -1.55) -- the copy's chest, from the camera
local ARM_SIZE = Vector3.new(0.5, 1.9, 0.5) -- slimmer than the real ones, which fill the screen
local BAND = Color3.fromRGB(60, 190, 255)
local FLAT = Vector3.new(1, 0, 1)

local player = Players.LocalPlayer

local View = {
	firstPerson = true, -- what is on screen now
}

local prefersFirst = true -- what the player chose
local reasons = {} -- why the body is shown anyway, such as an ultimate

local arms, rightArm, leftArm, sword
local bands, cuffs = {}, {} -- on each arm; cuffs only show with gloves on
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

	bands, cuffs = {}, {}
	local function copy(real)
		local arm = real:Clone()
		arm:ClearAllChildren()
		arm.Anchored = true
		arm.Size = ARM_SIZE
		arm.CanCollide, arm.CanQuery, arm.CanTouch, arm.CastShadow = false, false, false, false
		arm.LocalTransparencyModifier = 0
		arm.Parent = arms
		bands[arm] = create("Part", {
			Name = "Band", Size = Vector3.new(0.54, 0.08, 0.54), Color = BAND, Material = Enum.Material.Neon,
			Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false,
		}, arms)
		cuffs[arm] = create("Part", {
			Name = "Cuff", Size = Vector3.new(0.56, 0.46, 0.56), Transparency = 1,
			Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false,
		}, arms)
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

local function placeArms()
	local character = player.Character
	local body = Bodies.of(character)
	local visible = arms ~= nil and View.firstPerson and body ~= nil and body.frames.torso ~= nil
	showArms(visible)
	if not visible then
		return
	end

	local wantsSword = Bodies.hasSword(character)
	if wantsSword and not sword then
		sword = Sword.new(arms, true)
	elseif not wantsSword and sword then
		sword:destroy()
		sword = nil
	end

	-- Only part of the chest's movement, or the arms would leave the screen.
	local frames = body.frames
	-- Arms raised overhead pass close to the camera, so they are held further out.
	local raised = math.max(-frames.rightArm.UpVector.Y, -frames.leftArm.UpVector.Y, 0)
	local chest = Workspace.CurrentCamera.CFrame * ARMS_AT * CFrame.new(0, -0.7 * raised, -1.6 * raised) * CFrame.identity:Lerp(frames.torso, 0.55)
	local right = chest * CFrame.new(1, 0.5, 0) * frames.rightArm * CFrame.new(0.15, -0.5, 0)
	local left = chest * CFrame.new(-1, 0.5, 0) * frames.leftArm * CFrame.new(-0.15, -0.5, 0)
	rightArm.CFrame, leftArm.CFrame = right, left
	local gloves = Gear.SETS[character:GetAttribute("Gloves")]
	for arm, wristband in bands do
		wristband.CFrame = arm.CFrame * CFrame.new(0, -0.42, 0)
		wristband.Color = if gloves then gloves.trim else BAND
		cuffs[arm].CFrame = arm.CFrame * CFrame.new(0, -0.66, 0)
		cuffs[arm].Transparency = if gloves then 0 else 1
		cuffs[arm].Color = if gloves then gloves.main else BAND
	end
	if sword then
		sword:place(right)
	end
end

function View.swish(duration)
	Bodies.swish(player.Character, duration)
	if sword then
		sword:swish(duration)
	end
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
	humanoid.AutoRotate = View.firstPerson
	humanoid.CameraOffset = if View.firstPerson then Vector3.zero else SHOULDER
	if View.firstPerson or Ui.isMenuOpen() then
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
	player.CharacterAdded:Connect(onCharacter)
	if player.Character then
		task.spawn(onCharacter, player.Character)
	end
	RunService:BindToRenderStep("ViewArms", Enum.RenderPriority.Camera.Value + 2, placeArms)
	RunService:BindToRenderStep("ViewSteer", Enum.RenderPriority.Camera.Value + 3, steer)
end

return View
