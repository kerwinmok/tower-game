-- Shows worn gear on a player's body, for everyone to see.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Gear = require(ReplicatedStorage.Shared.Gear)
local GearModel = require(ReplicatedStorage.Shared.GearModel)
local Limbs = require(ReplicatedStorage.Shared.Limbs)
local Profile = require(script.Parent.Profile)
local Ragdoll = require(script.Parent.Ragdoll)

local MOVING = { Turbine = true, Piston = true } -- these hang on a joint that GearFx turns

local Outfit = {}

local function fix(part, limb, offset, isMoving)
	local joint = Instance.new(if isMoving then "Motor6D" else "Weld")
	joint.Name = Ragdoll.GEAR_JOINT
	joint.Part0, joint.Part1, joint.C0 = limb, part, offset
	joint.Parent = part
	part.CFrame = limb.CFrame * offset
end

local function putOn(folder, body, item, elementName)
	for _, piece in GearModel.list(item) do
		local part = Limbs.mount(body, piece.limb) and GearModel.make(piece, item, elementName)
		if part then
			local limb, offset = Limbs.fit(part, body, piece, item.slot)
			fix(part, limb, offset, MOVING[piece.kind])
			part.Parent = folder
		end
	end
end

--[[
	Puts items = { [slot] = item } on a body, replacing what was there. All of
	it goes in a folder called Gear, which says what is worn: { Hat = set number,
	HatRarity = 1 to 5, Element = name, ... }. The first-person arms and GearFx read that.
]]
function Outfit.fit(body, items, elementName)
	local folder = Instance.new("Folder")
	folder.Name = "Gear"
	folder:SetAttribute("Element", elementName)
	local matching = 0
	for _, slot in Gear.SLOTS do
		local item = items[slot]
		if item then
			putOn(folder, body, item, elementName) -- waits here if the models are still loading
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

-- Puts whatever the player wears on this body.
function Outfit.dress(player, body)
	local data = Profile.get(player)
	if not data or not body or not Limbs.mount(body, "Torso") then
		return
	end
	local items = {}
	for _, slot in Gear.SLOTS do
		items[slot] = data.worn[slot] and Gear.find(data.bag, data.worn[slot])
	end
	Outfit.fit(body, items, player:GetAttribute("Element"))
end

-- Lights the trim up in the colours of the element the player uses now.
function Outfit.retint(player)
	local folder = player.Character and player.Character:FindFirstChild("Gear")
	local elementName = player:GetAttribute("Element")
	if not folder or folder:GetAttribute("Element") == elementName then
		return
	end
	for _, part in folder:GetChildren() do
		local slot = string.match(part.Name, "^%a+_(%a+)_")
		GearModel.light(part, folder:GetAttribute(slot .. "Rarity"), elementName)
	end
	folder:SetAttribute("Element", elementName)
end

return Outfit
