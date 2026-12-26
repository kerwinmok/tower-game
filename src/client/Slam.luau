-- Meteor Slam: leap, hang for a moment, then dive where you are looking.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Catalog = require(ReplicatedStorage.Shared.Catalog)
local Config = require(ReplicatedStorage.Shared.Config).Slam
local Elements = require(ReplicatedStorage.Shared.Elements)
local Abilities = require(script.Parent.Abilities)
local ActionState = require(script.Parent.ActionState)
local Bodies = require(script.Parent.Bodies)
local CameraFx = require(script.Parent.CameraFx)
local Cinema = require(script.Parent.Cinema)
local Combo = require(script.Parent.Combo)
local Data = require(script.Parent.Data)
local ElementFx = require(script.Parent.ElementFx)
local Settings = require(script.Parent.Settings)
local View = require(script.Parent.View)
local WorldFx = require(script.Parent.WorldFx)

local LONGEST = 4 -- seconds before giving up on ever landing

local vec = Vector3.new

local Slam = {}

local function isLanding(root)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { Workspace.Map, Workspace.Terrain, Workspace.Debris }
	params.RespectCanCollide = true
	return Workspace:Spherecast(root.Position, 1, vec(0, -4.5, 0), params) ~= nil
end

-- In third person the camera drops below at the top, then dives with them. The
-- crosshair's camera underneath does not move, so aiming stays the same.
local function film(root)
	if View.firstPerson or not Settings.get("cutscenes") then
		return nil
	end
	return Cinema.play({
		{
			start = 0, finish = Config.HangTime, ease = "out", fov = { 72, 66 }, from = vec(2.5, -3, 10), to = vec(2.5, -7, 9), lookAt = vec(0, 0.5, 0),
		},
		{
			start = Config.HangTime, finish = Config.HangTime + 1.5, ease = "out", fov = { 80, 96 }, from = vec(1.5, 5, 9), to = vec(1.5, 9, 7), lookAt = vec(0, -3, -3),
		},
	}, function()
		local _, look = CameraFx.aim()
		return CFrame.lookAlong(root.Position, (look * vec(1, 0, 1)).Unit)
	end, { quiet = true, weight = 0.7, enter = 0.12 })
end

local function run(action, body, root, humanoid)
	local function waitWhile(seconds, isGoing)
		local started = os.clock()
		while action.alive and root.Parent and os.clock() - started < seconds and isGoing(os.clock() - started) do
			RunService.PreSimulation:Wait()
		end
		return action.alive and root.Parent ~= nil
	end

	-- Leap
	humanoid:ChangeState(Enum.HumanoidStateType.Freefall)
	local drift = root.AssemblyLinearVelocity * vec(0.6, 0, 0.6)
	root.AssemblyLinearVelocity = drift + vec(0, math.sqrt(2 * Workspace.Gravity * Config.LeapHeight), 0)
	body:play("Leap")
	CameraFx.punchZoom(8)
	CameraFx.kick(-2, 0, 0)
	local isUp = waitWhile(1, function(elapsed)
		return elapsed < 0.1 or root.AssemblyLinearVelocity.Y > 12
	end)
	if not isUp then
		return
	end

	-- Hang
	action.shots = film(root)
	CameraFx.punchZoom(-10)
	local isHanging = waitWhile(Config.HangTime, function()
		root.AssemblyLinearVelocity = drift * 0.3 + vec(0, Workspace.Gravity / 120, 0)
		return true
	end)
	if not isHanging then
		return
	end

	-- Dive: always mostly downward, whatever the player is looking at
	local _, look = CameraFx.aim()
	local direction = vec(look.X, math.min(look.Y, -0.8), look.Z).Unit
	body:play("Plunge")
	CameraFx.punchZoom(16)
	local isDown = waitWhile(1.5, function()
		root.AssemblyLinearVelocity = direction * Config.DiveSpeed
		return not isLanding(root)
	end)
	if not isDown then
		return
	end

	-- Land
	root.AssemblyLinearVelocity = Vector3.zero
	humanoid:ChangeState(Enum.HumanoidStateType.Landed)
	Abilities.send("SlamLand")
	body:play("Land")
	CameraFx.kick(-4, 0, 0)
	CameraFx.punchZoom(-12)
	ElementFx.slam(root.Position - vec(0, 2.9, 0), Catalog.slamRadius(Data.owned), Elements.of(Data.element))
end

function Slam.use()
	local body = Bodies.mine()
	local humanoid = body and body.model:FindFirstChildOfClass("Humanoid")
	if not humanoid or not ActionState.canBegin("skill") then
		return
	end
	local action
	local isUsed = Abilities.use("Slam", {
		undo = function()
			ActionState.finish(action)
			body:stop()
		end,
	})
	if isUsed then
		ElementFx.chained(body.root.Position, Elements.of(Data.element), Combo.spend())
		action = ActionState.begin("skill", {
			duration = LONGEST,
			onStop = function()
				if action.shots then
					Cinema.stop(action.shots)
				end
			end,
		})
		run(action, body, body.root, humanoid)
		ActionState.finish(action)
	end
end

return Slam
