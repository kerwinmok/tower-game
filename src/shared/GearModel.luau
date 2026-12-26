--[[
	The gear's 3D models. The server loads every mesh once and keeps it as a
	template in ReplicatedStorage; bodies, first-person arms and menus copy those.

	A mesh is named after its set, slot, limb and kind, such as
	"Lantern_Hat_Head_Main". Main is painted and Trim is metal. Glow and Core light up,
	in the first and second colour of whatever element the wearer uses. A Cape needs a
	Rare item and a Crest a Legendary one. Moving kinds are up to the client's GearFx.
]]

local AssetService = game:GetService("AssetService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local ArmorStyles = require(script.Parent.ArmorStyles)
local Gear = require(script.Parent.Gear)
local GearMeshes = require(script.Parent.GearMeshes)

local rgb = Color3.fromRGB
local WHITE = rgb(255, 255, 255)
local PATIENCE = 15 -- seconds to wait for a mesh before going without it

-- The colours are painted on the meshes. These only wear them down, or light them up.
local WEAR = {
	{ paint = rgb(150, 143, 136), metal = rgb(128, 120, 112), glow = 0.35 },
	{ paint = rgb(214, 212, 210), metal = WHITE, glow = 0.65 },
	{ paint = WHITE, metal = WHITE, glow = 1 },
	{ paint = WHITE, metal = WHITE, glow = 1 },
	{ paint = WHITE, metal = WHITE, glow = 1 },
}
-- Main has thousands of triangles, and a shadow draws them several times over. The body
-- inside it casts nearly the same one.
local FINISH = { -- of each kind of mesh
	Main = { material = Enum.Material.SmoothPlastic },
	Cape = { material = Enum.Material.SmoothPlastic, shadow = true },
	Scarf = { material = Enum.Material.SmoothPlastic, shadow = true },
	Trim = { material = Enum.Material.Metal, isMetal = true, shine = 0.08 },
	Turbine = { material = Enum.Material.Metal, isMetal = true },
	Piston = { material = Enum.Material.Metal, isMetal = true, shine = 0.12 },
	Glow = { material = Enum.Material.Neon, isGlow = true },
	Core = { material = Enum.Material.Neon, isGlow = true, isAccent = true },
	Crest = { material = Enum.Material.SmoothPlastic, shadow = true },
}
local LIMBS = { Head = "Head", Torso = "Torso", LeftArm = "Left Arm", RightArm = "Right Arm", LeftLeg = "Left Leg", RightLeg = "Right Leg" }
local NEEDS = { Cape = 3, Crest = 5 } -- the rarity from which an item has these

-- What of the avatar's own things would stick out through each slot.
local Kind = Enum.AccessoryType
local COVERS = {
	Hat = { Kind.Hat, Kind.Hair, Kind.Face, Kind.Eyebrow, Kind.Eyelash },
	Body = { Kind.Neck, Kind.Shoulder, Kind.Front, Kind.Back, Kind.Waist, Kind.TShirt, Kind.Shirt, Kind.Jacket, Kind.Sweater },
	Legs = { Kind.Pants, Kind.Shorts, Kind.DressSkirt, Kind.LeftShoe, Kind.RightShoe },
}

-- Under armor everyone wears a plain dark suit, because it leaves the joints open.
local SUIT = rgb(26, 27, 31)
local CLOTHES = {
	Body = { class = "Shirt", picture = "ShirtTemplate", skin = { "TorsoColor3", "LeftArmColor3", "RightArmColor3" } },
	Legs = { class = "Pants", picture = "PantsTemplate", skin = { "LeftLegColor3", "RightLegColor3" } },
}

local GearModel = {}

GearModel.meshes = GearMeshes

local pieces = {} -- [set name][slot] = list of { name, limb, kind, at }
for name, info in GearMeshes do
	local set, slot, limb, kind = string.match(name, "^(%a+)_(%a+)_(%a+)_(%a+)$")
	if set then
		pieces[set] = pieces[set] or {}
		pieces[set][slot] = pieces[set][slot] or {}
		table.insert(pieces[set][slot], { name = name, limb = LIMBS[limb], kind = kind, at = info.at })
	end
end

local folder

-- Loads one mesh, trying again if Roblox is busy.
local function newTemplate(name, info)
	local part
	for try = 1, 4 do
		local ok, result = pcall(function()
			return AssetService:CreateMeshPartAsync(Content.fromAssetId(info.id), { CollisionFidelity = Enum.CollisionFidelity.Box })
		end)
		if ok then
			part = result
			break
		elseif try == 4 then
			warn("[GearModel] " .. name .. " did not load: " .. tostring(result))
			return
		end
		task.wait(try)
	end
	part.Name = name
	part.Size = info.size
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.Massless = false, false, false, false, true
	part.CastShadow = false
	local made = {}
	for _, bone in info.bones or {} do -- parents come before their children
		local item = Instance.new("Bone")
		item.Name = bone[1]
		local at = bone[3] - info.at
		local parent = made[bone[2]]
		item.CFrame = if parent then parent.at:ToObjectSpace(at) else at
		item.Parent = if parent then parent.bone else part
		made[bone[1]] = { bone = item, at = at }
	end
	part.Parent = folder
end

-- Server only. Returns at once; the meshes arrive over the next second or so.
function GearModel.load()
	folder = Instance.new("Folder")
	folder.Name = "GearModels"
	folder.Parent = ReplicatedStorage
	for name, info in GearMeshes do
		task.spawn(newTemplate, name, info)
	end
end

-- A copy of one mesh, or nil if it could not be loaded. May wait for it.
function GearModel.copy(name)
	folder = folder or ReplicatedStorage:WaitForChild("GearModels", PATIENCE)
	local template = folder and (folder:FindFirstChild(name) or folder:WaitForChild(name, PATIENCE))
	return if template then template:Clone() else nil
end

-- What an item is made of, as { name, limb, kind, at }.
function GearModel.list(item)
	local list = {}
	for _, piece in pieces[Gear.SETS[item.set].name][item.slot] do
		if item.rarity >= (NEEDS[piece.kind] or 0) then
			table.insert(list, piece)
		end
	end
	return list
end

-- Lights a glowing piece in the colours of an element. Remembers the colour as its
-- Glow attribute, because GearFx makes it pulse.
function GearModel.light(part, rarity, elementName)
	local kind = string.match(part.Name, "_(%a+)$")
	if not FINISH[kind].isGlow then
		return
	end
	local color, accent = ArmorStyles.trim(elementName)
	part.Color = (if FINISH[kind].isAccent then accent else color):Lerp(rgb(24, 24, 28), 1 - WEAR[rarity].glow)
	part:SetAttribute("Glow", part.Color)
end

-- One piece of an item, coloured for its rarity and the wearer's element. A menu shows
-- the player's own element.
function GearModel.make(piece, item, elementName)
	local part = GearModel.copy(piece.name)
	local finish, wear = FINISH[piece.kind], WEAR[item.rarity]
	if not part then
		return nil
	end
	part.Material = finish.material
	part.CastShadow = finish.shadow == true
	if finish.isGlow then
		GearModel.light(part, item.rarity, elementName or Players.LocalPlayer:GetAttribute("Element"))
		if wear.glow < 1 then
			part.Material = Enum.Material.SmoothPlastic
		end
	else
		part.Color = if finish.isMetal then wear.metal else wear.paint
		part.Reflectance = if item.rarity > 1 then finish.shine or 0 else 0
	end
	return part
end

-- An item by itself, for icons and drops: a model standing around the origin.
-- With isOne, only the right glove or boot.
function GearModel.display(item, isOne)
	local model = Instance.new("Model")
	model.Name = "Item"
	local places = {
		Head = CFrame.new(0, 1.5, 0), Torso = CFrame.identity,
		["Left Arm"] = CFrame.new(-1.5, 0, 0), ["Right Arm"] = CFrame.new(1.5, 0, 0),
		["Left Leg"] = CFrame.new(-0.5, -2, 0), ["Right Leg"] = CFrame.new(0.5, -2, 0),
	}
	for _, piece in GearModel.list(item) do
		local isSpare = isOne and item.slot ~= "Body" and piece.limb and string.sub(piece.limb, 1, 4) == "Left"
		if piece.limb and not isSpare then
			local part = GearModel.make(piece, item)
			if part then
				part.Anchored, part.CastShadow = true, false
				part.CFrame = places[piece.limb] * CFrame.new(piece.at)
				part.Parent = model
			end
		end
	end
	return model
end

-- Changes a property for as long as isChanged, and puts what it was back after that.
local function change(item, property, value, isChanged)
	local before = item:GetAttribute("Own" .. property)
	if isChanged and before == nil then
		item:SetAttribute("Own" .. property, item[property])
		item[property] = value
	elseif not isChanged and before ~= nil then
		item[property] = before
		item:SetAttribute("Own" .. property, nil)
	end
end

-- Hides the avatar's accessories and clothes that are under gear, and shows the others again.
function GearModel.hideCovered(body, isWorn)
	local colors = body:FindFirstChildOfClass("BodyColors")
	for slot, info in CLOTHES do
		local clothing = body:FindFirstChildOfClass(info.class)
		if clothing then
			change(clothing, info.picture, "", isWorn(slot))
		end
		for _, name in if colors then info.skin else {} do
			change(colors, name, SUIT, isWorn(slot))
		end
	end
	for _, accessory in body:GetChildren() do
		local handle = accessory:IsA("Accessory") and accessory:FindFirstChild("Handle")
		if handle then
			local isHidden = false
			for slot, kinds in COVERS do
				isHidden = isHidden or (isWorn(slot) and table.find(kinds, accessory.AccessoryType) ~= nil)
			end
			handle.Transparency = if isHidden then 1 else 0
		end
	end
end

if RunService:IsClient() then
	GearModel.load = nil
end

return GearModel
