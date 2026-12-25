--[[
	The longsword that the six rings turn into: two of them cross to make its guard, and the
	other four sit along a blade of dark steel with lit edges. This is only the blade and
	its handle. The rings are moved onto it by RingRig, which also places all of this.

	It points along -Z from the fist that holds it, with its edges up and down.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shapes = require(ReplicatedStorage.Shared.Shapes)
local Sword = require(script.Parent.Sword)
local Tongues = require(script.Parent.Tongues)
local create = require(script.Parent.Create)

local vec, rgb = Vector3.new, Color3.fromRGB
local METAL, MATT, NEON = Enum.Material.Metal, Enum.Material.SmoothPlastic, Enum.Material.Neon
local STEEL, GRIP_COLOR, BRONZE = rgb(58, 62, 72), rgb(30, 30, 35), rgb(150, 116, 74)
local BASE, LONG, TIP = 0.72, 4.5, 0.85 -- where the blade starts, how long it is, and its point
local HALF = 0.25 -- of its width
local SLANT = math.atan2(HALF, TIP)
local FORWARD = CFrame.Angles(-math.pi / 2, 0, 0) -- lays something that stands along Y down the blade

-- Shape, size, place, colour, material. grows is for what gets longer as the blade does.
local PIECES = {
	{ name = "Handle", "rod", vec(1.5, 0.19, 0.19), CFrame.new(0, 0, 0.3) * CFrame.Angles(0, math.pi / 2, 0), GRIP_COLOR, MATT },
	{ name = "Pommel", "octo", vec(0.34, 0.24, 0.34), CFrame.new(0, 0, 1.12) * FORWARD, BRONZE, METAL },
	{ name = "Core", "octo", vec(0.17, LONG, HALF * 2), CFrame.new(0, 0, -BASE - LONG / 2) * FORWARD, STEEL, METAL, grows = "Y" },
	{ name = "Point", "wedge", vec(0.12, HALF, TIP), CFrame.new(0, HALF / 2, -BASE - LONG - TIP / 2), STEEL, METAL },
	{ name = "Point", "wedge", vec(0.12, HALF, TIP), CFrame.new(0, -HALF / 2, -BASE - LONG - TIP / 2) * CFrame.Angles(0, 0, math.pi), STEEL, METAL },
	{ name = "Edge", "block", vec(0.045, 0.05, LONG), CFrame.new(0, HALF, -BASE - LONG / 2), nil, NEON, grows = "Z" },
	{ name = "Edge", "block", vec(0.045, 0.05, LONG), CFrame.new(0, -HALF, -BASE - LONG / 2), nil, NEON, grows = "Z" },
	{ name = "Edge", "block", vec(0.045, 0.05, TIP + 0.06), CFrame.new(0, HALF / 2, -BASE - LONG - TIP / 2) * CFrame.Angles(-SLANT, 0, 0), nil, NEON },
	{ name = "Edge", "block", vec(0.045, 0.05, TIP + 0.06), CFrame.new(0, -HALF / 2, -BASE - LONG - TIP / 2) * CFrame.Angles(SLANT, 0, 0), nil, NEON },
}
-- Where each ring goes: how far along, how big, and which way it leans. The first of each
-- hand cross at the guard.
local SLOTS = {
	{ along = 0.66, size = 0.52, lean = CFrame.Angles(0.42, 0, 0) },
	{ along = 1.3, size = 0.46, lean = CFrame.identity },
	{ along = 2.5, size = 0.42, lean = CFrame.identity },
	{ along = 0.66, size = 0.52, lean = CFrame.Angles(-0.42, 0, 0) },
	{ along = 1.86, size = 0.44, lean = CFrame.identity },
	{ along = 3.2, size = 0.4, lean = CFrame.identity },
}

local Longsword = {}
Longsword.__index = Longsword

function Longsword.new(parent)
	local self = setmetatable({ pieces = {}, scale = nil, grown = nil, element = nil, isStone = nil, swishes = 0 }, Longsword)
	for index, info in PIECES do
		local part = Shapes.part(info[1], info[2], { Name = info.name, Color = info[4], Material = info[5], CastShadow = info[5] ~= NEON }, nil)
		part.Parent = parent
		self.pieces[index] = { part = part, info = info }
		if info.name == "Core" then
			self.core = part
		end
	end
	self.from, self.to = create("Attachment", {}, self.core), create("Attachment", {}, self.core)
	self.trail = create("Trail", {
		Attachment0 = self.from, Attachment1 = self.to, Lifetime = 0.11, LightEmission = 1, LightInfluence = 0, MinLength = 0.05,
		Transparency = NumberSequence.new(0.82, 1), WidthScale = NumberSequence.new(1, 0.3), Enabled = false,
	}, self.core)
	return self
end

-- Where a ring sits on the sword held at grip, and how big it is there.
function Longsword.slot(ring, grip, scale)
	local slot = SLOTS[ring]
	return grip * CFrame.new(0, 0, -slot.along * scale) * slot.lean, slot.size * scale
end

-- The colours of an element, and stone all along it while there is some.
function Longsword:dress(element, isStone, scale)
	if self.element == element and self.isStone == isStone and self.dressedFor == scale then
		return
	end
	self.element, self.isStone, self.dressedFor, self.scale = element, isStone, scale, nil
	for _, piece in self.pieces do
		if piece.info.name == "Edge" then
			piece.part.Color = element.edge or element.neon
		elseif piece.info.name == "Core" or piece.info.name == "Point" then
			piece.part.Material = if isStone then Enum.Material.Slate else METAL
			piece.part.Color = if isStone then rgb(122, 102, 80) else STEEL:Lerp(element.dark, 0.18)
		end
	end
	self.trail.Color = ColorSequence.new(element.glow, element.neon)
	for _, child in self.core:GetChildren() do
		if child:IsA("ParticleEmitter") then
			child:Destroy()
		end
	end
	if self.flames then
		Tongues.stop(self.flames)
	end
	self.flames = Sword.aura(element, self.core, scale)
end

--[[
	Adds every part and its frame to two lists that are moved together. grown runs from 0
	to 1 as the blade comes out of the guard. Sizes are left alone unless they change.
]]
function Longsword:place(grip, scale, grown, parts, frames)
	local isNew = self.scale ~= scale or self.grown ~= grown
	self.scale, self.grown = scale, grown
	local thick = if self.isStone then vec(2.3, 1, 1.5) else Vector3.one
	for _, piece in self.pieces do
		local info = piece.info
		if isNew then
			local size, frame = info[2], info[3]
			if info.name == "Core" then
				size *= thick
			elseif info.name == "Edge" and self.isStone then
				size *= vec(2, 1, 1)
				frame += vec(0, math.sign(frame.Y) * HALF * 0.5, 0)
			end
			if info.name ~= "Handle" and info.name ~= "Pommel" then
				-- Everything past the guard is pulled back towards it.
				frame = frame.Rotation + vec(frame.X, frame.Y, -BASE + (frame.Z + BASE) * grown)
				size = if info.grows == "Y" then size * vec(1, grown, 1) elseif info.grows then size * vec(1, 1, grown) else size * math.min(grown * 2, 1)
			end
			piece.part.Size = size * scale
			piece.frame = frame.Rotation + frame.Position * scale
		end
		table.insert(parts, piece.part)
		table.insert(frames, grip * piece.frame)
	end
	if isNew then
		self.from.Position, self.to.Position = vec(0, LONG * 0.22, 0) * scale, vec(0, LONG / 2 + TIP, 0) * scale
	end
end

-- Light behind the blade.
function Longsword:swish(duration)
	self.swishes += 1
	local this = self.swishes
	self.trail.Enabled = true
	task.delay(duration, function()
		if self.swishes == this then
			self.trail.Enabled = false
		end
	end)
end

function Longsword:destroy()
	for _, piece in self.pieces do
		piece.part:Destroy()
	end
end

return Longsword
