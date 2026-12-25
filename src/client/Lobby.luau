--[[
	What moves in the Bastion: the pads that throw you, the fire in the forge and the Smith at
	work, the Enchanter's crystal, the three elements, how hard you hit the training dummies
	and when the supply cache opens again.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Bastion = require(ReplicatedStorage.Shared.Bastion)
local Elements = require(ReplicatedStorage.Shared.Elements)
local MobTypes = require(ReplicatedStorage.Shared.MobTypes)
local Shapes = require(ReplicatedStorage.Shared.Shapes)
local ActionState = require(script.Parent.ActionState)
local Bodies = require(script.Parent.Bodies)
local CameraFx = require(script.Parent.CameraFx)
local Data = require(script.Parent.Data)
local Exhibits = require(script.Parent.Exhibits)
local Glow = require(script.Parent.Glow)
local Quality = require(script.Parent.Quality)
local Sfx = require(script.Parent.Sfx)
local Ui = require(script.Parent.Ui)
local create = require(script.Parent.Create)

local vec, rgb = Vector3.new, Color3.fromRGB
local FLAME, EMBER, SMOKE = "rbxasset://textures/particles/fire_main.dds", "rbxasset://textures/particles/SquareParticle.png", "rbxasset://textures/particles/smoke_main.dds"
local SEEN = 190 -- studs from which any of this is worth moving
local PAD_WAIT = 0.6 -- seconds after landing before a pad works again
local HAMMER, STRIKES = 2.6, 0.56 -- seconds between swings, and into one before it lands
local FORGET = 4 -- seconds without a hit before the dummies count from nothing again

local player = Players.LocalPlayer

local Lobby = {}

local folder -- everything in here is under Map.Bastion

-- Pads -----------------------------------------------------------------------------------

local paddedAt = 0

local function throw(index, pad, root, humanoid)
	local up, along, seconds = Bastion.throw(pad, Workspace.Gravity)
	local action = ActionState.begin("dash", { duration = seconds, frees = 0.3 })
	if not action then
		return
	end
	paddedAt = os.clock() + seconds
	Data.ask("pad", index)
	humanoid:ChangeState(Enum.HumanoidStateType.Freefall)
	root.CFrame = CFrame.new(pad.at + vec(0, 3.2, 0)) * root.CFrame.Rotation
	root.AssemblyLinearVelocity = along + vec(0, up, 0)
	local body = Bodies.of(player.Character)
	if body then
		body:play("Leap")
	end
	CameraFx.punchZoom(10)
	CameraFx.kick(-3, 0, 0)
	Sfx.play("leap", 1)
	Glow.ring(pad.at + vec(0, 0.6, 0), 11, 0.6, 0.45, Ui.BLUE)
	Glow.dust(pad.at + vec(0, 0.6, 0), 14, 2, 12)
	local started = os.clock()
	while action.alive and root.Parent and os.clock() - started < seconds do
		-- Walking in the air would slow the flight down.
		root.AssemblyLinearVelocity = vec(along.X, root.AssemblyLinearVelocity.Y, along.Z)
		RunService.PreSimulation:Wait()
	end
end

local function checkPads()
	if os.clock() - paddedAt < PAD_WAIT or player:GetAttribute("Area") ~= 0 then
		return
	end
	local character = player.Character
	local root, humanoid = character and character:FindFirstChild("HumanoidRootPart"), character and character:FindFirstChildOfClass("Humanoid")
	if not root or not humanoid then
		return
	end
	for index, pad in Bastion.PADS do
		local away = root.Position - pad.at
		if away.Y > 1 and away.Y < 4.4 and (away * vec(1, 0, 1)).Magnitude < Bastion.PAD * 0.8 and ActionState.canBegin("dash") then
			throw(index, pad, root, humanoid)
			return
		end
	end
end

-- Training -------------------------------------------------------------------------------

local tally = { from = 0, last = 0, total = 0, best = 0 }
local board

-- Called with every hit of your own.
function Lobby.hit(model, damage)
	local kind = MobTypes[model.Name]
	if not (kind and kind.dummy and board) then
		return
	end
	local now = os.clock()
	if now - tally.last > FORGET then
		tally.from, tally.total = now, 0
	end
	tally.last = now
	tally.total += damage
	local rate = tally.total / math.max(now - tally.from, 1)
	tally.best = math.max(tally.best, rate)
	board.Text = string.format("%s PER SECOND\nBest %s\nTotal %s", Ui.number(rate), Ui.number(tally.best), Ui.number(tally.total))
end

return Lobby
