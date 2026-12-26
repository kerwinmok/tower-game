--[[
	Shake, kicks, lean and field of view, layered on top of the normal camera.

	The normal camera reads its own last position every frame, so the effects are
	taken off again before it runs. Otherwise every shake would move your aim.

	It also only runs while the camera's type is Custom. Nothing in this game needs any
	other, so if something changes that, it is put back at once: the view would stand still
	and the player walk away from it.
]]

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Config = require(game:GetService("ReplicatedStorage").Shared.Config)
local Cinema = require(script.Parent.Cinema)
local Settings = require(script.Parent.Settings)

local RUN_SPEED = 22 -- the speed at which the view bobs fully
local CLEAR = 0.6 -- studs the view stays away from a wall it is carried towards
local CameraFx = {
	runBlend = 0, -- 0 to 1 as Blitz Run builds up; set by the run ability
	stride = 0, -- advances with each step, shared with the arms
	speed = 0,
	bobbing = 1, -- turned down in third person
	pull = 0, -- degrees that a drawn bow narrows the view by
	carry = CFrame.identity, -- how the body takes the view along, set by Carry
	trail = Vector3.zero, -- and how far the view is behind it, in the world
	walls = nil, -- what the view may not be carried into
}

local clean, applied
local held -- the way the player looked when a sequence took over the screen
local trauma = 0
local kick, kickVelocity = Vector3.zero, Vector3.zero
local zoom, zoomVelocity = 0, 0
local lean = 0
local stretch = 0 -- how far the view widens with speed, less when not running forward
local clock = 0

local function comfort()
	return (if GuiService.ReducedMotionEnabled then 0.25 else 1) * Settings.get("shake")
end

function CameraFx.shake(amount)
	trauma = math.min(trauma + amount * comfort(), 1)
end

-- Fades the shake out with distance.
function CameraFx.shakeFrom(position, amount, reach)
	local distance = (Workspace.CurrentCamera.CFrame.Position - position).Magnitude
	CameraFx.shake(amount * math.clamp(1 - distance / reach, 0, 1))
end

-- Degrees of pitch, yaw and roll that spring back.
function CameraFx.kick(pitch, yaw, roll)
	kickVelocity += Vector3.new(pitch, yaw, roll) * 24 * comfort()
end

function CameraFx.punchZoom(degrees)
	zoomVelocity += degrees * 18 * comfort()
end

-- Where the player is really looking, without any effects.
function CameraFx.aim()
	local cframe = clean or Workspace.CurrentCamera.CFrame
	return cframe.Position, cframe.LookVector
end

local function spring(value, velocity, dt)
	velocity += (-260 * value - 22 * velocity) * dt
	return value + velocity * dt, velocity
end

local function restore()
	-- If the camera moved since, something else placed it (a respawn, say).
	local camera = Workspace.CurrentCamera
	if camera.CameraType ~= Enum.CameraType.Custom then
		camera.CameraType = Enum.CameraType.Custom
	end
	if clean and camera.CFrame:FuzzyEq(applied, 1e-3) then
		camera.CFrame = clean
	end
end

-- Where the body has taken the view, short of any wall in the way.
local function carried(view)
	local much = comfort()
	local moved = view:VectorToWorldSpace(CameraFx.carry.Position) + CameraFx.trail
	moved *= much
	local far = moved.Magnitude
	if far > 0.02 and CameraFx.walls then
		local hit = Workspace:Raycast(view.Position, moved.Unit * (far + CLEAR), CameraFx.walls)
		if hit then
			moved = moved.Unit * math.max(hit.Distance - CLEAR, 0)
		end
	end
	return (view.Rotation * CFrame.identity:Lerp(CameraFx.carry.Rotation, math.min(much, 1))) + view.Position + moved
end

-- The mouse does nothing one can see during a cutscene, so it must not turn the view
-- either: the player would come back looking somewhere else.
local function steady(camera)
	local view = camera.CFrame
	if not Cinema.isPlaying() then
		held = nil
		return view
	end
	held = held or view.Rotation
	local focus = camera.Focus.Position
	return held + focus - held.LookVector * (view.Position - focus).Magnitude
end

local function apply(dt)
	dt = math.min(dt, 1 / 20)
	local camera = Workspace.CurrentCamera
	clean = steady(camera)
	clock += dt

	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local velocity = if root then root.AssemblyLinearVelocity * Vector3.new(1, 0, 1) else Vector3.zero
	local grounded = humanoid and humanoid.FloorMaterial ~= Enum.Material.Air
	CameraFx.speed = velocity.Magnitude
	CameraFx.grounded = grounded
	if grounded then
		CameraFx.stride += velocity.Magnitude * dt * (0.44 - 0.13 * CameraFx.runBlend)
	end

	kick, kickVelocity = spring(kick, kickVelocity, dt)
	zoom, zoomVelocity = spring(zoom, zoomVelocity, dt)
	trauma = math.max(trauma - dt * 1.5, 0)

	local run = CameraFx.runBlend
	-- Leans into sideways movement, more so in Blitz Run.
	local sideways = velocity:Dot(clean.RightVector)
	local ahead = if velocity.Magnitude > 1 then math.max(velocity.Unit:Dot(clean.LookVector), 0) else 0
	lean += (-sideways * 0.055 * (0.5 + run) * math.max(comfort(), 0.3) - lean) * math.min(dt * 8, 1)
	stretch += (run * (0.45 + 0.55 * ahead) - stretch) * math.min(dt * 7, 1)

	local step = math.min(velocity.Magnitude / RUN_SPEED, 1) * (if grounded then 1 else 0) * comfort() * CameraFx.bobbing * Settings.get("bob")
	local bob = Vector3.new(
		math.cos(CameraFx.stride) * 0.05,
		-math.abs(math.sin(CameraFx.stride)) * 0.1,
		0
	) * step * (1 + run * 1.1)

	local shake = trauma * trauma
	local function noise(seed)
		return math.noise(seed, clock * 22) * 2 * shake
	end

	-- During an ultimate the picture comes from a camera shot instead.
	local normal = Settings.get("fov") + (Config.View.RunFieldOfView - Config.View.FieldOfView) * stretch - CameraFx.pull
	local view, fov, filmed = Cinema.apply(carried(clean), normal, dt)
	-- Close-ups magnify every movement, so they get less of it.
	local size = 1 + (math.min(fov / normal, 1) - 1) * filmed
	bob *= 1 - filmed

	camera.CFrame = view
		* CFrame.new(bob + Vector3.new(noise(1), noise(2), 0) * 0.7 * size)
		* CFrame.fromOrientation(
			math.rad((kick.X + noise(3) * 4) * size),
			math.rad((kick.Y + noise(4) * 4) * size),
			math.rad((kick.Z + noise(5) * 5) * size + lean * (1 - filmed))
		)
	applied = camera.CFrame
	camera.FieldOfView = math.clamp(fov + zoom * size, if filmed > 0 then 18 else 40, 118)
end

function CameraFx.start()
	local priority = Enum.RenderPriority.Camera.Value
	RunService:BindToRenderStep("CameraFxRestore", priority - 1, restore)
	RunService:BindToRenderStep("CameraFxApply", priority + 1, apply)
end

return CameraFx
