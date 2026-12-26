-- Builds each kind of enemy once: an R6 body in the armor from MobArmor. Bodies are
-- parked out of sight after a fight and used again.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local MobTypes = require(game:GetService("ReplicatedStorage").Shared.MobTypes)
local MobArmor = require(script.Parent.MobArmor)
local PlainBody = require(script.Parent.PlainBody)
local Ragdoll = require(script.Parent.Ragdoll)

local PARKED = CFrame.new(0, -120, 0)
local MOST_PARKED = 8 -- of each kind
local STATES_OFF = { "Climbing", "Swimming", "Seated", "FallingDown", "Ragdoll", "Dead" }

local MobBodies = {}

local templates = {}
local parked = {} -- [type] = bodies ready to use

local folder = Instance.new("Folder")
folder.Name = "Mobs"
folder.Parent = Workspace

local function build(kind)
	local suit = kind.look.dark -- what shows between the plates
	local description = Instance.new("HumanoidDescription")
	for _, limb in { "Head", "LeftArm", "RightArm", "Torso", "LeftLeg", "RightLeg" } do
		description[limb .. "Color"] = suit
	end
	local ok, model = pcall(Players.CreateHumanoidModelFromDescriptionAsync, Players, description, Enum.HumanoidRigType.R6)
	if not ok or not model:FindFirstChild("Torso") then
		model = PlainBody(suit)
	end
	for _, child in model:GetChildren() do
		if child:IsA("LocalScript") or child:IsA("Script") then
			child:Destroy()
		end
	end
	model.PrimaryPart = model.HumanoidRootPart
	for _, item in model.Head:GetChildren() do
		if item:IsA("Decal") then
			item:Destroy() -- the helmet is its face
		end
	end
	MobArmor(model, kind)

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
	humanoid.HipHeight += kind.hover or 0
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

-- Shows or hides what can be broken off: "Shield" or "Plate".
function MobBodies.showPieces(model, name, isShown)
	for _, part in model:GetChildren() do
		if part.Name == name then
			part.Transparency = if isShown then 0 else 1
		end
	end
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
