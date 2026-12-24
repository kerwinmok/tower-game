-- Shows worn gear on a player's R6 body, for everyone to see.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Gear = require(ReplicatedStorage.Shared.Gear)
local Profile = require(script.Parent.Profile)
local attach = require(script.Parent.Attach)

local at, turn, vec = CFrame.new, CFrame.Angles, Vector3.new
local METAL, FABRIC, NEON, PLATE = Enum.Material.Metal, Enum.Material.Fabric, Enum.Material.Neon, Enum.Material.DiamondPlate
local ARMS = { "Left Arm", "Right Arm" }
local LEGS = { "Left Leg", "Right Leg" }

-- add(limb, size, offset, color, material) puts one part on.
local LOOKS = {
	{ -- Alley
		Hat = function(add, main, trim)
			add("Head", vec(1.4, 0.34, 1.4), at(0, 0.66, 0.02), main, FABRIC)
			add("Head", vec(1.4, 1.35, 0.26), at(0, 0.06, 0.66), main, FABRIC)
			for _, side in { -1, 1 } do
				add("Head", vec(0.2, 1.35, 1.15), at(side * 0.68, 0.06, 0.12), main, FABRIC)
			end
			add("Head", vec(1.2, 0.1, 0.1), at(0, 0.5, -0.68), trim, NEON)
		end,
		Body = function(add, main, trim)
			for _, side in { -1, 1 } do
				add("Torso", vec(0.74, 1.95, 1.16), at(side * 0.66, 0, 0), main, FABRIC)
				add("Torso", vec(0.08, 1.95, 1.2), at(side * 0.28, 0, 0), trim)
			end
			add("Torso", vec(2.06, 0.3, 1.2), at(0, -0.86, 0), main, FABRIC)
		end,
		Gloves = function(add, main, trim)
			for _, limb in ARMS do
				add(limb, vec(1.1, 0.7, 1.1), at(0, -0.62, 0), main, FABRIC)
				add(limb, vec(1.14, 0.12, 1.14), at(0, -0.3, 0), trim, NEON)
			end
		end,
		Legs = function(add, main, trim)
			for _, limb in LEGS do
				add(limb, vec(1.08, 0.75, 1.12), at(0, -0.62, 0), main)
				add(limb, vec(1.1, 0.14, 1.3), at(0, -0.93, -0.08), trim)
			end
		end,
	},
	{ -- Lantern
		Hat = function(add, main, trim)
			for step = 0, 4 do -- a wide woven hat, in shrinking rings
				local width = 2.6 - step * 0.52
				add("Head", vec(width, 0.14, width), at(0, 0.62 + step * 0.13, 0) * turn(0, step * 0.4, 0), if step % 2 == 0 then trim else main, FABRIC)
			end
		end,
		Body = function(add, main, trim)
			add("Torso", vec(2.1, 1.5, 1.16), at(0, 0.22, 0), main)
			for row = 0, 2 do
				add("Torso", vec(2.16, 0.1, 1.22), at(0, 0.7 - row * 0.45, 0), trim, METAL)
			end
			add("Torso", vec(2.14, 0.3, 1.2), at(0, -0.75, 0), trim, FABRIC)
			for _, side in { -1, 1 } do
				add(if side < 0 then "Left Arm" else "Right Arm", vec(1.3, 0.3, 1.3), at(0, 0.9, 0) * turn(0, 0, side * -0.2), main)
				add(if side < 0 then "Left Arm" else "Right Arm", vec(1.24, 0.12, 1.24), at(0, 0.7, 0) * turn(0, 0, side * -0.2), trim, METAL)
			end
		end,
		Gloves = function(add, main, trim)
			for _, limb in ARMS do
				add(limb, vec(1.12, 0.85, 1.12), at(0, -0.35, 0), main)
				add(limb, vec(1.18, 0.12, 1.18), at(0, 0.02, 0), trim, METAL)
				add(limb, vec(1.18, 0.12, 1.18), at(0, -0.72, 0), trim, METAL)
			end
		end,
		Legs = function(add, main, trim)
			for _, limb in LEGS do
				add(limb, vec(1.12, 1, 1.12), at(0, -0.45, 0), main)
				add(limb, vec(0.5, 0.9, 0.12), at(0, -0.4, -0.6), trim, METAL)
			end
		end,
	},
	{ -- Railbreaker
		Hat = function(add, main, trim)
			add("Head", vec(1.36, 0.8, 1.36), at(0, 0.42, 0.02), main, METAL)
			add("Head", vec(1.4, 0.7, 0.4), at(0, -0.2, 0.52), main, METAL)
			add("Head", vec(1.2, 0.2, 0.14), at(0, 0.14, -0.66), trim, NEON)
			add("Head", vec(0.2, 0.5, 1.5), at(0, 0.9, 0.05), trim, METAL)
		end,
		Body = function(add, main, trim)
			add("Torso", vec(2.16, 2.04, 1.22), at(0, 0, 0), main, PLATE)
			add("Torso", vec(0.56, 0.56, 0.14), at(0, 0.3, -0.64), trim, NEON)
			add("Torso", vec(1.3, 1.3, 0.4), at(0, 0.2, 0.75), main, METAL)
			for _, side in { -1, 1 } do
				add("Torso", vec(0.3, 0.9, 0.2), at(side * 0.36, 0.2, 0.96), trim, NEON)
				add(if side < 0 then "Left Arm" else "Right Arm", vec(1.4, 0.7, 1.4), at(side * 0.08, 0.76, 0), main, METAL)
			end
		end,
		Gloves = function(add, main, trim)
			for _, limb in ARMS do
				add(limb, vec(1.24, 1, 1.24), at(0, -0.5, 0), main, METAL)
				add(limb, vec(1.28, 0.14, 1.28), at(0, -0.22, 0), trim, NEON)
				add(limb, vec(1.3, 0.24, 1.3), at(0, -0.88, 0), main, PLATE)
			end
		end,
		Legs = function(add, main, trim)
			for _, limb in LEGS do
				add(limb, vec(1.2, 1.1, 1.2), at(0, -0.42, 0), main, METAL)
				add(limb, vec(0.6, 0.12, 0.1), at(0, -0.1, -0.62), trim, NEON)
				add(limb, vec(1.24, 0.24, 1.4), at(0, -0.88, -0.08), main, PLATE)
			end
		end,
	},
}
local COVERS = { [Enum.AccessoryType.Hat] = true, [Enum.AccessoryType.Hair] = true }

local Outfit = {}

local function setHeadwear(body, isHidden)
	for _, accessory in body:GetChildren() do
		if accessory:IsA("Accessory") and COVERS[accessory.AccessoryType] then
			local handle = accessory:FindFirstChild("Handle")
			if handle then
				handle.Transparency = if isHidden then 1 else 0
			end
		end
	end
end

-- Puts whatever the player wears on this body, replacing what was there.
function Outfit.dress(player, body)
	local data = Profile.get(player)
	if not data or not body or not body:FindFirstChild("Torso") then
		return
	end
	for _, part in body:GetChildren() do
		if part.Name == "Gear" then
			part:Destroy()
		end
	end
	for _, slot in Gear.SLOTS do
		local item = data.worn[slot] and Gear.find(data.bag, data.worn[slot])
		if item then
			local set = Gear.SETS[item.set]
			LOOKS[item.set][slot](function(...)
				attach(body, ...)
			end, set.main, set.trim)
			-- The first-person arms copy their colors from here.
			body:SetAttribute(slot, item.set)
		else
			body:SetAttribute(slot, nil)
		end
	end
	setHeadwear(body, data.worn.Hat ~= nil)
end

return Outfit
