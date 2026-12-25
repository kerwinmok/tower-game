--[[
	What Light looks like: a spear of white gold with a barbed head, thin rings of light
	hanging along the way it went, and fine lines drawn in towards its point.

	Every attack is some size of LightFx.spear, from a jab to the bow's ultimate.
]]

local Workspace = game:GetService("Workspace")

local Elements = require(game:GetService("ReplicatedStorage").Shared.Elements)
local Frames = require(script.Parent.Frames)
local Glow = require(script.Parent.Glow)
local Pool = require(script.Parent.Pool)
local Quality = require(script.Parent.Quality)
local create = require(script.Parent.Create)

local vec = Vector3.new
local LIGHT = Elements.list.Light
local AWAY = CFrame.new(0, -200, 0)
local FADE = 0.2 -- seconds a spear takes to thin out
local CLOSE = 5 -- studs from the eyes; no ring is drawn any nearer than this

-- A spear is drawn at a size of 1, with its point at the middle and the rest behind it
-- along Z: gold on the outside and white inside.
local LAYERS = {
	{ color = LIGHT.glow, wide = 1, emission = 0.4, brightness = 1.25, layer = 0 },
	{ color = LIGHT.pale, wide = 0.46, emission = 0.2, brightness = 1.7, layer = 0.06 },
}
local HEAD = { long = 0.62, wide = 0.27, back = 1.15 }
-- Rows of barbs: where they leave the shaft, how long and how wide they are, and how far
-- they stand off it.
local BARBS = {
	{ at = 0.34, long = 0.42, wide = 0.15, out = 0.24 },
	{ at = 0.6, long = 0.5, wide = 0.15, out = 0.3 },
	{ at = 0.92, long = 0.5, wide = 0.1, out = 0.22 },
}
local AROUND = 3 -- in each row
local SHAFT = 0.085
-- The rings along the way, over and over: how wide each is, of the widest.
local RINGS = { 0.42, 1, 0.66, 0.36 }

local LightFx = {}

local function frameAt(position, tangent, normal)
	tangent = tangent.Unit
	return CFrame.fromMatrix(position, tangent, (normal - tangent * normal:Dot(tangent)).Unit)
end

local function make()
	local part = create("Part", {
		Name = "Spear", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Transparency = 1, Size = Vector3.one * 0.1, CFrame = AWAY,
	}, Glow.folder)
	local spear = { part = part, strips = {}, spots = {} }
	-- Everything scales from its place at a size of 1.
	local function spot(frame)
		local attachment = create("Attachment", {}, part)
		spear.spots[attachment] = frame
		return attachment
	end
	local function strip(from, to, first, last, bend)
		for _, look in LAYERS do
			table.insert(spear.strips, {
				beam = create("Beam", {
					Attachment0 = from, Attachment1 = to, FaceCamera = true, Segments = if bend then 8 else 1, LightInfluence = 0, LightEmission = look.emission, Brightness = look.brightness,
					Color = ColorSequence.new(look.color), Transparency = NumberSequence.new(0), Enabled = false,
				}, part),
				first = first * look.wide, last = last * look.wide, bend = bend or 0, layer = look.layer,
			})
		end
	end
	local point, neck, waist = spot(CFrame.identity), spot(CFrame.new(0, 0, HEAD.long)), spot(CFrame.new(0, 0, HEAD.back))
	strip(point, neck, 0, HEAD.wide)
	strip(neck, waist, HEAD.wide, SHAFT)
	for row, barb in BARBS do
		for index = 1, AROUND do
			local angle = (index + row / 2) / AROUND * math.pi * 2
			local out = vec(math.cos(angle), math.sin(angle), 0)
			local normal = out:Cross(Vector3.zAxis)
			local root = spot(frameAt(vec(0, 0, barb.at), Vector3.zAxis + out * 0.25, normal))
			local tip = spot(frameAt(out * barb.out + vec(0, 0, barb.at + barb.long), Vector3.zAxis * 0.55 + out, normal))
			strip(root, tip, barb.wide, 0, barb.long * 0.42)
		end
	end
	spear.tail = create("Attachment", {}, part)
	spear.shaft = #spear.strips + 1
	strip(waist, spear.tail, SHAFT, 0)
	return spear
end

local spears = Pool.new(22, make)

local function show(spear, size, isOn)
	for attachment, frame in spear.spots do
		attachment.CFrame = frame.Rotation + frame.Position * size
	end
	for _, item in spear.strips do
		item.beam.Enabled = isOn
		item.beam.CurveSize0, item.beam.CurveSize1, item.beam.ZOffset = item.bend * size, item.bend * size, item.layer * size
	end
end

local function widen(spear, size)
	for _, item in spear.strips do
		item.beam.Width0, item.beam.Width1 = item.first * size, item.last * size
	end
end

return LightFx
