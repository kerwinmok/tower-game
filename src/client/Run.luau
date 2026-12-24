--[[
	Moving around. Everyone has the normal run. Blitz Run builds up to a much
	higher speed for as long as its key is held and there is energy left.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Catalog = require(ReplicatedStorage.Shared.Catalog)
local Config = require(ReplicatedStorage.Shared.Config).Run
local Energy = require(ReplicatedStorage.Shared.Energy)
local Abilities = require(script.Parent.Abilities)
local ActionState = require(script.Parent.ActionState)
local CameraFx = require(script.Parent.CameraFx)
local Data = require(script.Parent.Data)
local Glow = require(script.Parent.Glow)
local Keybinds = require(script.Parent.Keybinds)
local Settings = require(script.Parent.Settings)
local Sfx = require(script.Parent.Sfx)
local SpeedLines = require(script.Parent.SpeedLines)
local Ui = require(script.Parent.Ui)

local JUMP = 9
local FLAT = Vector3.new(1, 0, 1)

local player = Players.LocalPlayer

local Run = { isRunning = false }

local wind
local blend = 0
local isToggled = false
local isAtTop = false
local isSpent = false -- ran out of energy; let go of the key before trying again

local function wantsBlitz(isMoving)
	local isHeld = Keybinds.actions.Run:GetState()
	if Settings.get("run") == "Toggle" then
		isHeld = isToggled
	end
	if not isHeld then
		isSpent = false
	end
	if not isMoving or not isHeld or isSpent or ActionState.isHeld() or Ui.isMenuOpen() then
		return false
	end
	if not Data.has("Run") then
		return false
	end
	local energy = Abilities.energy()
	if energy <= 0.5 or (not Run.isRunning and energy < Energy.RUN_START) then
		isSpent = true
		Abilities.onBlocked("energy", "Run")
		return false
	end
	return true
end

local function setRunning(character, isRunning)
	Run.isRunning = isRunning
	character:SetAttribute("Running", isRunning) -- shows at once here; the server tells everyone else
	Data.ask("run", isRunning)
end

local function update(dt)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not humanoid or not root or ActionState.isDown() then
		blend, isToggled = 0, false
		Run.isRunning = false
		CameraFx.runBlend = 0
		wind.Volume = 0
		SpeedLines.update(0, Vector3.zero, dt)
		return
	end

	local isMoving = humanoid.MoveDirection.Magnitude > 0.1
	if not isMoving then
		isToggled = false
	end
	local isRunning = wantsBlitz(isMoving)
	if isRunning ~= Run.isRunning then
		setRunning(character, isRunning)
	end
	blend = if isRunning then math.min(blend + dt / Config.RampUp, 1) else math.max(blend - dt / Config.RampDown, 0)

	-- Most of the speed arrives early, so it feels strong straight away.
	local eased = 1 - (1 - blend) ^ 2
	local base, top = Catalog.runSpeed(Data.owned), Catalog.blitzSpeed(Data.owned)
	local isHeld = ActionState.isHeld()
	humanoid.WalkSpeed = if isHeld then 0 else (base + (top - base) * eased) * Data.stats().speed
	humanoid.JumpHeight = if isHeld then 0 else JUMP
	CameraFx.runBlend = eased

	if blend == 1 and not isAtTop then
		isAtTop = true
		CameraFx.punchZoom(12)
		CameraFx.shake(0.3)
		Sfx.play("burst")
		Glow.ring(root.Position - Vector3.yAxis * 2, 14, 1.1, 0.35, Color3.fromRGB(130, 230, 255))
	elseif blend < 0.5 then
		isAtTop = false
	end

	local velocity = root.AssemblyLinearVelocity * FLAT
	local strength = math.clamp((eased - 0.3) / 0.7, 0, 1) * math.clamp(velocity.Magnitude / top, 0, 1)
	wind.Volume = strength * 0.5
	wind.PlaybackSpeed = 0.9 + strength * 0.6
	SpeedLines.update(strength, velocity, dt)
end

function Run.start()
	SpeedLines.start()
	wind = Sfx.loop("wind")
	Keybinds.actions.Run.Pressed:Connect(function()
		isToggled = not isToggled
		if not Data.has("Run") then
			Abilities.onBlocked("locked", "Run")
		end
	end)
	RunService.PreSimulation:Connect(update)
end

return Run
