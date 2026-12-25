-- Shows worn gear on a player's R6 body, for everyone to see.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Gear = require(ReplicatedStorage.Shared.Gear)
local GearModel = require(ReplicatedStorage.Shared.GearModel)
local Profile = require(script.Parent.Profile)
local Ragdoll = require(script.Parent.Ragdoll)

local SHARDS = 3 -- around each hand
local HAND = CFrame.new(0, -0.7, 0)
local MOVING = { Turbine = true, Piston = true } -- these hang on a joint that GearFx turns

local Outfit = {}

local function fix(part, limb, offset, isMoving)
	local joint = Instance.new(if isMoving then "Motor6D" else "Weld")
	joint.Name = Ragdoll.GEAR_JOINT
	joint.Part0, joint.Part1, joint.C0 = limb, part, offset
	joint.Parent = part
	part.CFrame = limb.CFrame * offset
end

local function putOn(folder, body, item)
	for _, piece in GearModel.list(item) do
		if piece.kind == "Shard" then
			for _, limb in { "Left Arm", "Right Arm" } do
				for index = 1, SHARDS do
					local part = GearModel.make(piece, item)
					if part then
						part:SetAttribute("Index", index)
						fix(part, body[limb], HAND, true)
						part.Parent = folder
					end
				end
			end
		else
			local part = GearModel.make(piece, item)
			if part then
				fix(part, body[piece.limb], CFrame.new(piece.at), MOVING[piece.kind])
				part.Parent = folder
			end
		end
	end
end

--[[
	Puts whatever the player wears on this body, replacing what was there. All of
	it goes in a folder called Gear, which says what is worn: { Hat = set number,
	HatRarity = 1 to 5, ... }. The first-person arms and GearFx read that.
]]
function Outfit.dress(player, body)
	local data = Profile.get(player)
	if not data or not body or not body:FindFirstChild("Torso") then
		return
	end
	local folder = Instance.new("Folder")
	folder.Name = "Gear"
	local matching = 0
	for _, slot in Gear.SLOTS do
		local item = data.worn[slot] and Gear.find(data.bag, data.worn[slot])
		if item then
			putOn(folder, body, item) -- waits here if the models are still loading
			folder:SetAttribute(slot, item.set)
			folder:SetAttribute(slot .. "Rarity", item.rarity)
			matching += if item.set == folder:GetAttribute(Gear.SLOTS[1]) then 1 else 0
		end
	end
	if matching == #Gear.SLOTS then
		folder:SetAttribute("FullSet", folder:GetAttribute(Gear.SLOTS[1]))
	end
	local old = body:FindFirstChild("Gear")
	if old then
		old:Destroy()
	end
	CollectionService:AddTag(folder, "WornGear")
	folder.Parent = body
	GearModel.hideCovered(body, function(slot)
		return folder:GetAttribute(slot) ~= nil
	end)
end

return Outfit
