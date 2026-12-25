-- What you see when you find something: a beam of light in the colour of its
-- rarity, with the item turning in it, before it flies over to you.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Gear = require(ReplicatedStorage.Shared.Gear)
local GearModel = require(ReplicatedStorage.Shared.GearModel)
local CameraFx = require(script.Parent.CameraFx)
local Frames = require(script.Parent.Frames)
local Glow = require(script.Parent.Glow)
local Hud = require(script.Parent.Hud)
local Quality = require(script.Parent.Quality)
local Sfx = require(script.Parent.Sfx)
local Ui = require(script.Parent.Ui)
local create = require(script.Parent.Create)

local vec = Vector3.new

local LASTS = { 2.2, 2.4, 2.8, 3.4, 5 } -- seconds, for each rarity
local TALL = { 12, 16, 24, 40, 80 } -- studs of light
local FLOAT = 1.2 -- studs above where the enemy was
local FLY = 0.45 -- seconds to reach you
local EPIC, LEGENDARY = 4, 5

local Drops = {}

-- Soft light is several see-through layers, wide ones behind narrow ones. It is
-- clear around the item, so that can be seen, and fades out at the top.
local LAYERS = { { 0.07, 0.55, 0.65 } } -- width, how clear, how white
for index = 1, 9 do
	table.insert(LAYERS, { index / 9, 0.945, 0.3 * (1 - index / 9) })
end
local ITEM_FROM, ITEM_TO = 1.6, 7 -- studs above the foot

local function pillar(foot, height, width, color, duration)
	local holder = create("Part", {
		Name = "DropLight", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Transparency = 1, Size = Vector3.one * 0.1, CFrame = CFrame.new(foot),
	}, Glow.folder)
	local low, high = create("Attachment", {}, holder), create("Attachment", {}, holder)
	local beams = {}
	for _, layer in LAYERS do
		local clear = layer[2]
		local hidden = 1 - (1 - clear) * 0.25
		table.insert(beams, create("Beam", {
			Attachment0 = low, Attachment1 = high, FaceCamera = true, Segments = 1, LightEmission = 1, LightInfluence = 0, Brightness = 2,
			Color = ColorSequence.new(color:Lerp(Ui.WHITE, layer[3])),
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, clear), NumberSequenceKeypoint.new(ITEM_FROM / height, hidden), NumberSequenceKeypoint.new(ITEM_TO / height, hidden),
				NumberSequenceKeypoint.new(math.min((ITEM_TO + 2) / height, 0.95), clear), NumberSequenceKeypoint.new(1, 1),
			}),
		}, holder))
	end
	Frames.run(duration, function(progress)
		local now = progress * duration
		local rise = 1 - (1 - math.min(now / 0.35, 1)) ^ 3
		local fade = math.clamp((now - duration + 0.5) / 0.5, 0, 1)
		high.Position = Vector3.yAxis * height * rise
		for index, beam in beams do
			local wide = width * LAYERS[index][1] * (1 - fade) * (1 + 0.06 * math.sin(now * 5 + index * 0.5))
			beam.Width0, beam.Width1 = wide, wide
		end
	end, function()
		holder:Destroy()
	end)
end

local function showItem(item, position, color)
	local model = GearModel.display(item)
	if #model:GetChildren() == 0 then
		return
	end
	model.WorldPivot = model:GetBoundingBox()
	if Quality.now.lights > 0 then
		create("PointLight", { Color = color, Range = 8 + item.rarity * 2, Brightness = 1.5, Shadows = false }, model:GetChildren()[1])
	end
	model:PivotTo(CFrame.new(position))
	model.Parent = Glow.folder
	local lasts, from = LASTS[item.rarity], nil
	Frames.run(lasts, function(progress)
		local now = progress * lasts
		local spin = CFrame.Angles(0, now * 2.6, 0)
		local at = position + Vector3.yAxis * (FLOAT * (1 - (1 - math.min(now / 0.5, 1)) ^ 3) + math.sin(now * 2.6) * 0.2)
		local flight = (now - lasts + FLY) / FLY
		local character = Players.LocalPlayer.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if flight > 0 and root then
			from = from or at
			at = from:Lerp(root.Position, flight ^ 2) + Vector3.yAxis * math.sin(flight * math.pi) * 2
			model:ScaleTo(math.max(1 - 0.85 * flight, 0.1))
		end
		model:PivotTo(CFrame.new(at) * spin)
	end, function()
		local last = model:GetPivot().Position
		model:Destroy()
		Glow.sparks(last, color, 14)
		Sfx.play("glint", 0.6)
	end)
end

-- position is where the enemy was beaten.
function Drops.show(item, position)
	local rarity = Gear.rarityOf(item)
	local color, foot = rarity.color, position - Vector3.yAxis * 3
	local lasts = LASTS[item.rarity]
	pillar(foot, TALL[item.rarity], 2.2 + item.rarity * 0.6, color, lasts)
	Glow.ring(foot + Vector3.yAxis * 0.4, 4 + item.rarity * 2, 0.8, 0.5, color)
	Glow.flash(position, color, 14 + item.rarity * 4, 3, 0.6)
	Glow.sparks(position, color, 6 + item.rarity * 5)
	Sfx.playAt("burst", position, 0.4 + item.rarity * 0.1)
	task.spawn(showItem, item, position, color)

	if item.rarity >= EPIC then
		for index = 1, item.rarity - 2 do
			task.delay(index * 0.35, Glow.ring, foot + Vector3.yAxis * (0.4 + index * 0.4), 9 + index * 4, 1, 0.7, color)
		end
	end
	if item.rarity == LEGENDARY then
		CameraFx.shakeFrom(position, 0.7, 120)
		Sfx.playAt("boom", position, 0.7)
		-- A boss also opens the way on, and says so first.
		task.delay(0.9, function()
			Hud.banner("LEGENDARY", string.format("%s: %s", Gear.nameOf(item), Gear.specialOf(item).name), color, true)
			Glow.flash(position, color, 50, 5, 1.2)
			Sfx.play("glint", 1.4)
		end)
	end
end

return Drops
