-- The two ultimates, as seen on screen. The server does the real cutting to the
-- same timing, which is in Config.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local Abilities = require(script.Parent.Abilities)
local ActionState = require(script.Parent.ActionState)
local Bodies = require(script.Parent.Bodies)
local CameraFx = require(script.Parent.CameraFx)
local ImpactFrames = require(script.Parent.ImpactFrames)
local Settings = require(script.Parent.Settings)
local Sfx = require(script.Parent.Sfx)
local View = require(script.Parent.View)
local WorldFx = require(script.Parent.WorldFx)

local Ultimate = {}

-- What only the person using it sees and feels. at(time, fn) only runs fn if
-- the ultimate is still going by then.
local personal = {}

function personal.ThousandCuts(at)
	local tuning = Config.ThousandCuts
	CameraFx.punchZoom(-10)
	for index = 1, tuning.Cuts do
		at(tuning.StartAt + (index - 1) * tuning.Interval, function()
			local side = if index % 2 == 0 then 1 else -1
			View.swish(0.1)
			CameraFx.kick(math.random() - 0.5, side * 1.4, side * -2)
			Sfx.play("swing", 0.5)
		end)
	end
	at(tuning.BurstAt, function()
		ImpactFrames.play(-1, {}, 1.3)
		CameraFx.punchZoom(14)
	end)
end

function personal.WorldEnder(at)
	local tuning = Config.WorldEnder
	CameraFx.punchZoom(-14)
	at(0.4, function()
		CameraFx.kick(3, 0, 0)
	end)
	at(tuning.SwingAt, function()
		View.swish(0.3)
		CameraFx.kick(-5, 2, -5)
		CameraFx.punchZoom(22)
	end)
	at(tuning.ImpactAt, function()
		local _, _, hit = View.aim(tuning.Range)
		ImpactFrames.play(-1, { hit and hit.Instance:FindFirstAncestorOfClass("Model") }, 1.8)
	end)
end

function Ultimate.use(name)
	local body = Bodies.mine()
	if not body or not ActionState.canBegin("ultimate") then
		return
	end
	local action
	local origin, direction = View.aim(10)
	local isUsed = Abilities.use(name, {
		undo = function()
			ActionState.finish(action)
		end,
	}, origin, direction)
	if not isUsed then
		return
	end
	action = ActionState.begin("ultimate", {
		duration = Config[name].Duration,
		holds = true,
		onStop = function()
			View.showBody("ultimate", false)
			ImpactFrames.clear()
		end,
	})
	View.showBody("ultimate", Settings.get("cutscenes"))
	personal[name](function(time, fn)
		task.delay(time, function()
			if action.alive then
				fn()
			end
		end)
	end)
end

-- Everyone near an ultimate sees it, starting when the server allows it.
function Ultimate.started(player, name, isEvolved, position, direction)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	local tuning = Config[name]
	Bodies.drawSword(character, tuning.Duration)
	Bodies.play(character, name)
	if player == Players.LocalPlayer or (Workspace.CurrentCamera.CFrame.Position - position).Magnitude < 150 then
		ImpactFrames.dim(if name == "ThousandCuts" then tuning.BurstAt else tuning.ImpactAt)
	end
	if name == "ThousandCuts" then
		WorldFx.thousandCuts(position, if isEvolved then tuning.Evolved.Radius else tuning.Radius)
	else
		WorldFx.worldEnder(root, position, direction, if isEvolved then tuning.Evolved.HalfAngle else tuning.HalfAngle)
	end
end

return Ultimate
