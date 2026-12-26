--[[
	The body carries the camera. A blow that turns the shoulders and throws the weight
	forward takes the view along: back and down with the wind-up, through with the hit, and
	home again. It is read off the pose the body is in, so every attack of every weapon has
	it: a heavy one fully, anything else a little.
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Bodies = require(script.Parent.Bodies)
local CameraFx = require(script.Parent.CameraFx)
local View = require(script.Parent.View)

-- How much of the body's movement the camera takes over, during these. The ones above 1
-- have a calmer pose for the arms in first person, which is what the camera then goes by.
local HEAVY = {
	Charge = 1, Haymaker = 1,
	RingGather = 1.7, RingSixfold = 1,
	BladeCharge = 1.7, BladeLunge = 1, BladeFall = 0.8,
	WorldCut = 1.5, SlashSpin = 0.7,
}
local LIGHT = 0.3 -- during any other move
local MOVE = Vector3.new(0.5, 0.75, 0.85) -- shares of how far the chest goes: sideways, up and forwards
local TURN = Vector3.new(0.13, 0.095, 0.1) -- and of how far it leans and twists
local ROLL = -0.045 -- the head tips into a twist
local FOLLOW, SETTLE = 24, 5 -- how fast the view goes along, and gets used to a pose that is held
local BEHIND, MOST_BEHIND = 0.05, 2.6 -- seconds the view in third person trails a body that takes off, and studs
local FURTHER = 1.6 -- times as far in third person, where everything is further away

local Carry = {}

local heft = 0 -- which of the shares above applies, eased
local place, turn, held = Vector3.zero, Vector3.zero, Vector3.zero
local usual = Vector3.zero -- the speed the camera has got used to

local function step(dt)
	dt = math.min(dt, 1 / 20)
	local body = Bodies.mine()
	if not body or not body.frames.torso then -- nobody there, or not drawn yet
		CameraFx.carry, CameraFx.trail = CFrame.identity, Vector3.zero
		return
	end
	local isMoving = body.action ~= nil
	local wanted = if not isMoving then 0 elseif View.firstPerson then HEAVY[body.actionName] or LIGHT else math.min(HEAVY[body.actionName] or LIGHT, 1)
	heft += (wanted - heft) * math.min(dt * (if wanted > heft then 30 else 9), 1)

	local torso = body.frames.torso
	local pitch, yaw, roll = torso:ToOrientation()
	local angles = Vector3.new(math.deg(pitch), math.deg(yaw), math.deg(roll))
	-- A wind-up can be held for as long as you like, and must not leave the crosshair beside
	-- what is aimed at: only the change of a pose turns the view, not the pose itself.
	held = held:Lerp(angles, math.min(dt * SETTLE, 1))
	local change = (angles - held) * heft
	local goal = Vector3.new(change.X * TURN.X, change.Y * TURN.Y, change.Z * TURN.Z + change.Y * ROLL)
	local along = math.min(dt * FOLLOW, 1)
	turn = turn:Lerp(goal, along)
	place = place:Lerp(torso.Position * MOVE * heft * (if View.firstPerson then 1 else FURTHER), along)
	CameraFx.carry = CFrame.new(place) * CFrame.fromOrientation(math.rad(turn.X), math.rad(turn.Y), math.rad(turn.Z))

	-- In third person the body tears away, and drags the camera after it.
	local velocity = body.root.AssemblyLinearVelocity * Vector3.new(1, 0.4, 1)
	usual = usual:Lerp(velocity, math.min(dt * 7, 1))
	local trail = (usual - velocity) * BEHIND * math.min(heft, 1)
	if trail.Magnitude > MOST_BEHIND then
		trail = trail.Unit * MOST_BEHIND
	end
	CameraFx.trail = CameraFx.trail:Lerp(if View.firstPerson then Vector3.zero else trail, along)
end

function Carry.start()
	local walls = RaycastParams.new()
	walls.FilterType = Enum.RaycastFilterType.Include
	walls.FilterDescendantsInstances = { Workspace.Map, Workspace.Terrain, Workspace.Debris }
	CameraFx.walls = walls
	Players.LocalPlayer.CharacterAdded:Connect(function()
		place, turn, held, usual, heft = Vector3.zero, Vector3.zero, Vector3.zero, Vector3.zero, 0
	end)
	RunService:BindToRenderStep("Carry", Enum.RenderPriority.Camera.Value - 2, step)
end

return Carry
