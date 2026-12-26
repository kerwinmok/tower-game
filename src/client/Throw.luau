-- Throws the player's own body through the air: off a pad, or back out of something hot.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Gadgets = require(ReplicatedStorage.Shared.Gadgets)
local ActionState = require(script.Parent.ActionState)
local Bodies = require(script.Parent.Bodies)
local CameraFx = require(script.Parent.CameraFx)
local Glow = require(script.Parent.Glow)
local Sfx = require(script.Parent.Sfx)
local Ui = require(script.Parent.Ui)

local vec = Vector3.new

local Throw = {}

-- pad has at, to and high. Whatever the player starts in the air ends the flight.
local function fly(pad, root, humanoid, action)
	local up, along, seconds = Gadgets.throw(pad, Workspace.Gravity)
	humanoid:ChangeState(Enum.HumanoidStateType.Freefall)
	root.AssemblyLinearVelocity = along + vec(0, up, 0)
	local body = Bodies.of(Players.LocalPlayer.Character)
	if body then
		body:play("Leap")
	end
	task.spawn(function()
		local started = os.clock()
		while action.alive and root.Parent and os.clock() - started < seconds do
			-- Walking in the air would slow the flight down.
			root.AssemblyLinearVelocity = vec(along.X, root.AssemblyLinearVelocity.Y, along.Z)
			RunService.PreSimulation:Wait()
		end
	end)
	return seconds
end

local function begin(pad)
	local _, _, seconds = Gadgets.throw(pad, Workspace.Gravity)
	return ActionState.begin("dash", { duration = seconds, frees = 0.3 })
end

-- Returns how long the flight takes, or nil if the player is busy.
function Throw.fromPad(pad, root, humanoid)
	local action = begin(pad)
	if not action then
		return nil
	end
	root.CFrame = CFrame.new(pad.at + vec(0, 3.2, 0)) * root.CFrame.Rotation
	CameraFx.punchZoom(10)
	CameraFx.kick(-3, 0, 0)
	Sfx.play("leap", 1)
	Glow.ring(pad.at + vec(0, 0.6, 0), 11, 0.6, 0.45, Ui.BLUE)
	Glow.dust(pad.at + vec(0, 0.6, 0), 14, 2, 12)
	return fly(pad, root, humanoid, action)
end

-- The server says the player fell into something: back to solid ground.
function Throw.back(from, to, high)
	local character = Players.LocalPlayer.Character
	local root, humanoid = character and character:FindFirstChild("HumanoidRootPart"), character and character:FindFirstChildOfClass("Humanoid")
	if not root or not humanoid or ActionState.isDown() then
		return
	end
	local pad = { at = root.Position, to = to + vec(0, 3, 0), high = math.max(high, to.Y - root.Position.Y + 9) }
	CameraFx.shake(0.6)
	CameraFx.kick(-4, 0, math.random(-5, 5))
	fly(pad, root, humanoid, begin(pad) or { alive = true })
end

return Throw
