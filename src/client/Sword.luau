-- The katana. Either welded to a body in the world, normally to its right arm, or
-- placed by hand for the first-person arms.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Catalog = require(ReplicatedStorage.Shared.Catalog)
local Elements = require(ReplicatedStorage.Shared.Elements)
local GearModel = require(ReplicatedStorage.Shared.GearModel)
local Tongues = require(script.Parent.Tongues)
local create = require(script.Parent.Create)

local rgb, vec = Color3.fromRGB, Vector3.new
local WHITE = rgb(255, 255, 255)
local GLOWS_FROM = 3 -- the rank at which the edge lights up

-- Where the grip is on an arm: in the fist, with the blade pointing forward.
local GRIP = CFrame.new(0, -1, -0.1) * CFrame.Angles(math.rad(-14), 0, 0)
-- Where the empty sheath hangs, seen from the chest.
local HIP = CFrame.lookAlong(vec(-1.14, -0.86, -1.15), vec(-0.1, -0.2, 0.97))

local PIECES = { Handle = "Katana_Loose_Handle", Guard = "Katana_Loose_Guard", Blade = "Katana_Loose_Blade", Edge = "Katana_Loose_Edge" }
local MATERIALS = { Handle = Enum.Material.SmoothPlastic, Guard = Enum.Material.Metal, Blade = Enum.Material.Metal, Edge = Enum.Material.Metal }

local ROCK = Elements.list.Rock
local STONE = vec(3.4, 1.5, 1.02) -- how much bigger the blade is while it is coated in stone

local Sword = {}
Sword.__index = Sword

function Sword.isPiece(name)
	return PIECES[name] ~= nil or name == "Sheath"
end

-- What changes how it looks. All three are attributes of the player.
Sword.LOOKS = { "KatanaRank", "Element", "Stone" }

-- The better its rank in the shop, the better it looks, in the colour of the
-- element it is imbued with. Rock can coat it in stone for a while.
local function lookOf(model)
	local player = if model then Players:GetPlayerFromCharacter(model) else Players.LocalPlayer
	local rank = if player then player:GetAttribute("KatanaRank") or 1 else GLOWS_FROM
	local element = Elements.of(player and player:GetAttribute("Element"))
	local isLit, isEvolved = rank >= GLOWS_FROM, rank >= Catalog.EVOLVED
	return {
		blade = if isEvolved then element.dark:Lerp(rgb(24, 22, 34), 0.6) else WHITE,
		edge = if isLit then element.neon else rgb(226, 236, 246):Lerp(element.glow, 0.4),
		trail = element.glow,
		isLit = isLit,
		hasAura = isEvolved,
		isStone = player ~= nil and player:GetAttribute("Stone") ~= nil,
		element = element,
	}
end

local function particles(properties, parent)
	properties.LightInfluence, properties.LockedToPart, properties.Rotation = 0, true, NumberRange.new(0, 360)
	create("ParticleEmitter", properties, parent)
end

-- Which way a blade runs, as its part sees it, and how long it is.
local function runOf(edge)
	local size = edge.Size
	if size.Y > size.Z then
		return Vector3.yAxis, size.Y
	end
	return -Vector3.zAxis, size.Z
end

-- Small flames or glints along the blade. Returns what has to be put out by hand.
local AURAS = {
	Fire = function(edge, scale)
		particles({
			Texture = "rbxasset://textures/particles/SquareParticle.png", Color = ColorSequence.new(rgb(255, 226, 132), rgb(239, 68, 68)), LightEmission = 1, Brightness = 3,
			Size = NumberSequence.new(0.026 * scale, 0), Lifetime = NumberRange.new(0.3, 0.7), Rate = 9, Speed = NumberRange.new(0.6 * scale, 2 * scale), EmissionDirection = Enum.NormalId.Top,
		}, edge)
		return Tongues.burn({
			part = edge, count = 11, seconds = { 0.22, 0.42 }, long = { 0.5 * scale, 1.15 * scale }, wide = { 0.2 * scale, 0.36 * scale },
			spot = function()
				local run, long = runOf(edge)
				return run * (math.random() - 0.44) * long * 0.86
			end,
			way = function() -- up, and a little towards the tip
				return Vector3.yAxis + edge.CFrame:VectorToWorldSpace((runOf(edge))) * 0.5
			end,
		})
	end,
	Light = function(edge, scale)
		particles({
			Texture = "rbxasset://textures/particles/sparkles_main.dds", Color = ColorSequence.new(rgb(255, 240, 170)), LightEmission = 1, Brightness = 3,
			Size = NumberSequence.new(0.3 * scale, 0), Lifetime = NumberRange.new(0.2, 0.45), Rate = 11, Speed = NumberRange.new(0.1, 0.8 * scale),
		}, edge)
	end,
}

-- Gives any other blade the same flames or glints. What it returns goes to Tongues.stop
-- when the blade changes its element.
function Sword.aura(element, part, scale)
	return AURAS[element.name] and AURAS[element.name](part, scale)
end

local function newPart(name, mesh, scale, anchored, parent)
	local part = GearModel.copy(mesh)
	if not part then -- better a plain bar than an empty hand
		part = create("Part", {})
		part.Size = GearModel.meshes[mesh].size
		part.CanCollide, part.CanQuery, part.CanTouch, part.Massless = false, false, false, true
	end
	part.Name = name
	part.Size *= scale
	part.Anchored = anchored
	part.CastShadow = not anchored
	part.Material = MATERIALS[name] or Enum.Material.SmoothPlastic
	part.Color = WHITE
	part.Parent = parent
	return part, CFrame.new(GearModel.meshes[mesh].at * scale)
end

-- owner is whose sword it is, if that is not the player. scale is for the small
-- first-person arms.
function Sword.new(parent, anchored, scale, owner)
	scale = scale or 1
	local look = lookOf(owner)
	local sword = setmetatable({ pieces = {}, welds = {}, grip = Sword.gripOf(scale) }, Sword)
	for name, mesh in PIECES do
		local part, offset = newPart(name, mesh, scale, anchored, parent)
		sword.pieces[part] = offset
		if name == "Blade" then
			part.Color, part.Reflectance = look.blade, 0.12
			if look.isStone then
				part.Size *= STONE
				part.Material, part.Color, part.Reflectance = Enum.Material.Slate, rgb(122, 102, 80), 0
			end
		elseif name == "Edge" then
			part.Color = look.edge
			part.Material = if look.isLit or look.isStone then Enum.Material.Neon else Enum.Material.Metal
			part.CastShadow = false
			if look.isStone then -- still shows, as a glowing crack along the stone
				part.Size *= vec(2.2, 1.25, 1.02)
			end
			-- Only behind the last part of the blade: the whole blade drags a wide sheet.
			sword.trail = create("Trail", {
				Attachment0 = create("Attachment", { Position = vec(0, 0.12, -1.05) * scale }, part),
				Attachment1 = create("Attachment", { Position = vec(0, 0.2, -2.14) * scale }, part),
				Lifetime = 0.13,
				LightEmission = 1,
				LightInfluence = 0,
				Color = ColorSequence.new(look.trail, look.element.neon),
				Transparency = NumberSequence.new(0.3, 1),
				WidthScale = NumberSequence.new(1, 0.25),
				Enabled = false,
			}, part)
			if look.hasAura then
				particles({
					Texture = "rbxasset://textures/particles/smoke_main.dds", Color = ColorSequence.new(look.edge, look.element.dark),
					LightEmission = 0.7, Size = NumberSequence.new(0.35 * scale, 0.7 * scale), Transparency = NumberSequence.new(0.6, 1),
					Lifetime = NumberRange.new(0.25, 0.5), Rate = 26, Speed = NumberRange.new(0.2, 0.8),
				}, part)
			end
			Sword.aura(look.element, part, scale)
		end
	end
	return sword
end

-- The sheath, fixed to a chest. grip is where the sword's handle would be in it.
function Sword.sheath(parent, torso, grip)
	local part, offset = newPart("Sheath", "Katana_Loose_Sheath", 1, false, parent)
	local place = (grip or HIP) * offset
	part.CFrame = torso.CFrame * place
	create("Weld", { Part0 = torso, Part1 = part, C0 = place }, part)
	return part
end

-- grip is where the handle is on that limb; in the fist if left out. Can be
-- called again to hold it another way.
function Sword:weldTo(limb, grip)
	for part, offset in self.pieces do
		local place = (grip or self.grip) * offset
		local weld = self.welds[part]
		if weld then
			weld.C0 = place
			if weld.Part0 ~= limb then
				weld.Part0 = limb
			end
		else
			part.CFrame = limb.CFrame * place
			self.welds[part] = create("Weld", { Part0 = limb, Part1 = part, C0 = place }, part)
		end
	end
end

-- Where the handle is on an arm of some size.
function Sword.gripOf(scale)
	return GRIP.Rotation + GRIP.Position * scale
end

-- grip is where the handle is in the world.
function Sword:place(grip)
	for part, offset in self.pieces do
		part.CFrame = grip * offset
	end
end

function Sword:swish(duration)
	self.trail.Enabled = true
	task.delay(duration, function()
		self.trail.Enabled = false
	end)
end

function Sword:destroy()
	for part in self.pieces do
		part:Destroy()
	end
end

return Sword
