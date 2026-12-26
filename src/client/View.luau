--[[
	First and third person: which one is on screen, which way the body faces, and where
	attacks are aimed. The arms you see in first person are in ViewModel.
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local ActionState = require(script.Parent.ActionState)
local Bodies = require(script.Parent.Bodies)
local CameraFx = require(script.Parent.CameraFx)
local Cinema = require(script.Parent.Cinema)
local ElementFx = require(script.Parent.ElementFx)
local Ui = require(script.Parent.Ui)
local ViewModel = require(script.Parent.ViewModel)

local ZOOM = 12
local SHOULDER = Vector3.new(2.2, 0.8, 0) -- the camera looks past the right shoulder
local FLAT = Vector3.new(1, 0, 1)
local INSIDE = 4.5 -- studs from the head at which the camera would look through the helmet

local player = Players.LocalPlayer

local View = {
	firstPerson = true, -- what is on screen now
}

local prefersFirst = true -- what the player chose
local reasons = {} -- why the body is shown anyway, such as an ultimate
local targets = RaycastParams.new()

-- Light behind the blade, on the body and in first person.
function View.swish(duration)
	Bodies.swish(player.Character, duration)
	ViewModel.swish(duration)
end

-- The same for a punch: light behind both fists.
function View.swing(duration)
	ElementFx.swing(player, duration)
	ViewModel.swing(duration)
end

local function apply()
	View.firstPerson = prefersFirst and next(reasons) == nil
	ViewModel.isWanted = View.firstPerson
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

-- Coming back into the head, the body has to be gone at once. The default camera
-- scripts fade it out slowly, which fills the screen with the inside of a helmet.
local function hideNearby(character)
	local head = character:FindFirstChild("Head")
	if not head or head.LocalTransparencyModifier >= 1 or (Workspace.CurrentCamera.CFrame.Position - head.Position).Magnitude > INSIDE then
		return
	end
	for _, part in character:GetDescendants() do
		if part:IsA("BasePart") or part:IsA("Decal") then
			part.LocalTransparencyModifier = 1
		end
	end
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
	if View.firstPerson then
		hideNearby(character)
	end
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
	apply()
end

function View.start()
	targets.FilterType = Enum.RaycastFilterType.Include
	targets.FilterDescendantsInstances = { Workspace.Map, Workspace.Terrain, Workspace.Debris, Workspace.Mobs }
	ActionState.onReset(function()
		reasons = { down = if player.Character and ActionState.isDown() then true else nil }
		apply()
	end)
	player.CharacterAdded:Connect(onCharacter)
	if player.Character then
		task.spawn(onCharacter, player.Character)
	end
	RunService:BindToRenderStep("ViewSteer", Enum.RenderPriority.Camera.Value + 3, steer)
end

return View
