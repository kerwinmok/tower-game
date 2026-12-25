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

-- A spear that stays, for show. Returns its part, which points the way that it looks.
function LightFx.still(size, long)
	local spear = make()
	show(spear, size, true)
	widen(spear, size)
	spear.tail.Position = vec(0, 0, long)
	return spear.part
end

-- A ring in the air that something goes straight through. A double one has a second, finer
-- line just inside it.
function LightFx.halo(position, direction, radius, thickness, seconds, isDouble)
	if (Workspace.CurrentCamera.CFrame.Position - position).Magnitude < math.max(radius * 0.8, CLOSE) then
		return
	end
	local frame = CFrame.lookAlong(position, direction) * CFrame.Angles(-math.pi / 2, 0, 0)
	Glow.arc(frame, math.pi, radius * 0.72, radius, thickness, seconds, LIGHT.glow)
	if isDouble then
		Glow.arc(frame, math.pi, radius * 0.6, radius * 0.86, thickness * 0.5, seconds * 0.9, LIGHT.pale)
	end
end

--[[
	A spear from one point to another. info has:
		size    how long its head is, about
		fly     seconds it takes to get there
		hold    seconds it stays there before it fades
		ring    how wide the widest ring is, in studs from its middle; none if left out
		apart   how far the rings are from each other
		lines   how many fine lines come in behind it
]]
function LightFx.spear(from, to, info)
	local along = to - from
	local reach = along.Magnitude
	if reach < 0.5 then
		return
	end
	local direction, size = along.Unit, info.size
	local fly, hold = info.fly or 0.05, info.hold or 0.06
	local turned = CFrame.lookAlong(Vector3.zero, direction) * CFrame.Angles(0, 0, math.random() * math.pi)
	local spear = spears:take()
	if spear then
		local total = fly + hold + FADE
		show(spear, size, true)
		widen(spear, size)
		Frames.run(total, function(progress)
			local now = progress * total
			local gone = reach * math.min(now / fly, 1)
			spear.part.CFrame = turned + from + direction * gone
			spear.tail.Position = vec(0, 0, math.max(gone, size * HEAD.back))
			if now > fly + hold then
				local fade = (now - fly - hold) / FADE
				widen(spear, size * (1 - fade) ^ 1.5)
			end
		end, function()
			for _, item in spear.strips do
				item.beam.Enabled = false
			end
			spear.part.CFrame = AWAY
			spears:give(spear)
		end)
	end

	if info.ring then
		local count = math.clamp(math.floor(reach / (info.apart or reach / 4)), 1, 12)
		for index = 1, count do
			local share = (index - 0.35) / count
			local wide = RINGS[(index - 1) % #RINGS + 1] * info.ring
			task.delay(fly * share, LightFx.halo, from + along * share, direction, wide, 0.05 + wide * 0.04, 0.24 + 0.05 * (index % 3), wide > info.ring * 0.6)
		end
	end
	for _ = 1, math.round((info.lines or 0) * Quality.now.particles) do
		local angle, away = math.random() * math.pi * 2, size * (0.35 + math.random() * 0.6)
		local out = turned:VectorToWorldSpace(vec(math.cos(angle), math.sin(angle), 0)) * away
		local long = size * (1.6 + math.random() * 2.2)
		local spot = to - direction * (size * (0.8 + math.random()) + long / 2)
		Glow.streak(spot + out, direction * long - out * 0.7, long, 0.03 + size * 0.005, 0.05, LIGHT.pale)
	end
end

-- Something was hit: the point of a spear comes out on the other side.
function LightFx.hit(position, isHeavy, direction)
	local size = if isHeavy then 2.6 else 1.4
	LightFx.spear(position - direction * size * 1.4, position + direction * size * 1.2, { size = size, fly = 0.03, hold = 0.03, lines = if isHeavy then 5 else 2 })
	LightFx.halo(position, direction, if isHeavy then 3.6 else 1.7, if isHeavy then 0.2 else 0.12, if isHeavy then 0.26 else 0.18, isHeavy)
	Glow.motes(position, LIGHT.glow, if isHeavy then 16 else 6, if isHeavy then 0.7 else 0.4, 18)
	Glow.flash(position, LIGHT.glow, if isHeavy then 22 else 12, 3, 0.14)
end

-- A star of spears, all the way round.
function LightFx.burst(position, radius, shown)
	local first = math.random() * math.pi
	for index = 1, 8 do
		local angle = first + index / 8 * math.pi * 2
		local way = vec(math.cos(angle), (index % 2) * 0.55 - 0.08, math.sin(angle)).Unit
		LightFx.spear(position + way * radius * 0.12, position + way * radius * (if index % 2 == 0 then 1.05 else 0.8), { size = radius * 0.2, fly = 0.08, hold = 0.07, lines = 1 })
	end
	Glow.ring(position, radius * 1.05, 0.5 * shown, 0.32, LIGHT.glow)
	Glow.ring(position, radius * 0.85, 0.22 * shown, 0.28, LIGHT.pale)
	Glow.halo(position, radius * 0.7, 0.3 * shown, 0.3, LIGHT.glow)
	Glow.motes(position, LIGHT.glow, 30 * shown, 0.9, 34)
	Glow.flash(position, LIGHT.glow, radius * 3, 7 * shown, 0.3)
end

return LightFx
