-- Builds each kind of enemy once: an R6 body plus gear made from parts. Bodies
-- are parked out of sight after a fight and used again.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local MobTypes = require(game:GetService("ReplicatedStorage").Shared.MobTypes)
local PlainBody = require(script.Parent.PlainBody)
local Ragdoll = require(script.Parent.Ragdoll)
local attach = require(script.Parent.Attach)

local vec = Vector3.new
local PLASTIC, METAL = Enum.Material.SmoothPlastic, Enum.Material.Metal

local PARKED = CFrame.new(0, -120, 0)
local MOST_PARKED = 8 -- of each kind
local STATES_OFF = { "Climbing", "Swimming", "Seated", "FallingDown", "Ragdoll", "Dead" }

local MobBodies = {}

local templates = {}
local parked = {} -- [type] = bodies ready to use

local folder = Instance.new("Folder")
folder.Name = "Mobs"
folder.Parent = Workspace

local at = CFrame.new

local GEAR = {
	Scowl = function(model, kind) -- covers the default smile
		local dark = Color3.fromRGB(30, 24, 24)
		attach(model, "Head", vec(0.72, 0.36, 0.1), at(0, -0.25, -0.57), kind.skin)
		attach(model, "Head", vec(0.4, 0.07, 0.06), at(0, -0.27, -0.63), dark)
		for _, side in { -1, 1 } do
			attach(model, "Head", vec(0.36, 0.09, 0.08), at(side * 0.21, 0.32, -0.6) * CFrame.Angles(0, 0, side * 0.42), dark)
		end
	end,
	Bandana = function(model, kind)
		attach(model, "Head", vec(1.28, 0.3, 1.28), at(0, 0.32, 0), kind.accent)
		attach(model, "Head", vec(0.3, 0.7, 0.12), at(0.15, 0, 0.68) * CFrame.Angles(0.25, 0, 0.2), kind.accent)
	end,
	Vest = function(model, kind)
		attach(model, "Torso", vec(0.72, 1.9, 1.14), at(-0.66, 0, 0), kind.accent:Lerp(Color3.new(), 0.45))
		attach(model, "Torso", vec(0.72, 1.9, 1.14), at(0.66, 0, 0), kind.accent:Lerp(Color3.new(), 0.45))
	end,
	Hood = function(model, kind)
		attach(model, "Head", vec(1.4, 0.35, 1.4), at(0, 0.62, 0), kind.shirt)
		attach(model, "Head", vec(1.4, 1.3, 0.25), at(0, 0.05, 0.62), kind.shirt)
		for _, side in { -1, 1 } do
			attach(model, "Head", vec(0.2, 1.3, 1.1), at(side * 0.66, 0.05, 0.12), kind.shirt)
		end
	end,
	Mask = function(model, kind)
		attach(model, "Head", vec(1.1, 0.45, 0.2), at(0, -0.3, -0.56), kind.accent, PLASTIC)
	end,
	Mohawk = function(model, kind)
		for index = -2, 2 do
			attach(model, "Head", vec(0.22, 0.75 - math.abs(index) * 0.1, 0.24), at(0, 0.8, index * 0.24), kind.accent)
		end
	end,
	Knuckles = function(model)
		for _, limb in { "Left Arm", "Right Arm" } do
			attach(model, limb, vec(1.12, 0.3, 1.12), at(0, -0.78, 0), Color3.fromRGB(190, 160, 90), METAL)
		end
	end,
	Coat = function(model, kind)
		attach(model, "Torso", vec(2.2, 2.1, 0.2), at(0, -0.05, 0.6), kind.shirt)
		attach(model, "Torso", vec(2.1, 1.7, 0.16), at(0, -1.7, 0.66) * CFrame.Angles(-0.12, 0, 0), kind.shirt)
		attach(model, "Torso", vec(2.3, 0.35, 1.3), at(0, 0.95, 0), kind.accent)
		for _, side in { -1, 1 } do
			attach(model, "Torso", vec(0.5, 2.05, 1.16), at(side * 0.78, 0, 0), kind.shirt)
			attach(model, if side < 0 then "Left Arm" else "Right Arm", vec(1.25, 0.4, 1.25), at(0, 0.85, 0), kind.accent, METAL)
		end
	end,
	Crown = function(model, kind)
		attach(model, "Head", vec(1.3, 0.25, 1.3), at(0, 0.6, 0), kind.accent, METAL)
		for index = 0, 5 do
			local angle = index / 6 * math.pi * 2
			attach(model, "Head", vec(0.2, 0.5, 0.2), at(math.cos(angle) * 0.52, 0.92, math.sin(angle) * 0.52), kind.accent, METAL)
		end
	end,
}

local function build(kind)
	local description = Instance.new("HumanoidDescription")
	description.HeadColor = kind.skin
	description.LeftArmColor = kind.skin
	description.RightArmColor = kind.skin
	description.TorsoColor = kind.shirt
	description.LeftLegColor = kind.pants
	description.RightLegColor = kind.pants
	local ok, model = pcall(Players.CreateHumanoidModelFromDescriptionAsync, Players, description, Enum.HumanoidRigType.R6)
	if not ok or not model:FindFirstChild("Torso") then
		model = PlainBody(kind.skin)
		model.Torso.Color = kind.shirt
		model["Left Leg"].Color, model["Right Leg"].Color = kind.pants, kind.pants
	end
	for _, child in model:GetChildren() do
		if child:IsA("LocalScript") or child:IsA("Script") then
			child:Destroy()
		end
	end
	model.PrimaryPart = model.HumanoidRootPart
	GEAR.Scowl(model, kind)
	for _, gear in kind.gear do
		GEAR[gear](model, kind)
	end

	local humanoid = model:FindFirstChildOfClass("Humanoid")
	humanoid.BreakJointsOnDeath = false
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	humanoid.WalkSpeed = kind.walk
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			part.CollisionGroup = "Mob"
		end
	end
	Ragdoll.rig(model)
	model:ScaleTo(kind.scale)
	return model, ok
end

-- A body ready to fight, with full use of its limbs. Place it, then call wake.
function MobBodies.take(typeName)
	local model = parked[typeName] and table.remove(parked[typeName])
	if not model then
		if not templates[typeName] then
			local built, isProper = build(MobTypes[typeName])
			templates[typeName] = built
			if not isProper then -- a stand-in: try for the real one next time
				task.delay(30, function()
					templates[typeName] = nil
				end)
			end
		end
		model = templates[typeName]:Clone()
		-- These settings are not part of a copy.
		local humanoid = model:FindFirstChildOfClass("Humanoid")
		for _, state in STATES_OFF do
			humanoid:SetStateEnabled(Enum.HumanoidStateType[state], false)
		end
		model.HumanoidRootPart.Anchored = true
	end
	return model
end

function MobBodies.wake(model)
	local root = model.HumanoidRootPart
	model.Parent = folder
	model:FindFirstChildOfClass("Humanoid").EvaluateStateMachine = true
	root.Anchored = false
	root:SetNetworkOwner(nil)
	root.AssemblyLinearVelocity, root.AssemblyAngularVelocity = Vector3.zero, Vector3.zero
	CollectionService:AddTag(model, "Mob")
end

function MobBodies.park(typeName, model)
	CollectionService:RemoveTag(model, "Mob")
	local root = model:FindFirstChild("HumanoidRootPart")
	parked[typeName] = parked[typeName] or {}
	if not root or not model.Parent or #parked[typeName] >= MOST_PARKED then
		model:Destroy()
		return
	end
	Ragdoll.set(model, false)
	root.Anchored = true
	model:FindFirstChildOfClass("Humanoid").EvaluateStateMachine = false
	if model:GetScale() ~= MobTypes[typeName].scale then
		model:ScaleTo(MobTypes[typeName].scale) -- it was a floor's boss
	end
	model:PivotTo(PARKED * CFrame.new(#parked[typeName] * 12, 0, 0))
	table.insert(parked[typeName], model)
end

return MobBodies
