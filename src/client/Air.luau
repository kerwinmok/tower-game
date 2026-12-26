--[[
	What hangs in the air around the camera: specks that catch the light, thin mist over the
	ground, and clouds over the city. Its colours come from the mood of each place, in
	shared/Floors.
]]

local RunService = game:GetService("RunService")

local Quality = require(script.Parent.Quality)
local create = require(script.Parent.Create)

local vec = Vector3.new
local HIDDEN = { Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Transparency = 1 }
local MOTES, MIST = 16, 3.2 -- how many appear each second
local GROUND = 14 -- how far under the camera the mist may look for ground
local EVERY = 0.25 -- seconds between moves

local Air = {}

local motes, mist, clouds
local moteBox, mistBox
local shown, isOpen

local function box(name, size)
	local part = create("Part", HIDDEN, nil)
	part.Name, part.Size = name, size
	part.Parent = workspace.CurrentCamera
	return part
end

local function refresh()
	if not shown then
		return
	end
	local amount = Quality.now.particles
	motes.Rate = if shown.motes then MOTES * amount * (if shown.rises then 1.6 else 1) else 0
	clouds.Enabled = isOpen and Quality.now.clouds
	mist.Rate = if shown.mist and amount > 0.5 then MIST * amount else 0
end

-- mood is one of the moods in shared/Floors.
function Air.show(mood, isOutside)
	shown = mood
	if mood.motes then
		motes.Color = ColorSequence.new(mood.motes)
		motes.Acceleration = if mood.rises then vec(0, 1.6, 0) else vec(0, -0.05, 0)
		motes.Speed = if mood.rises then NumberRange.new(0.6, 2.2) else NumberRange.new(0.15, 0.7)
		motes.LightEmission = if mood.rises then 1 else 0.7
	end
	if mood.mist then
		mist.Color = ColorSequence.new(mood.mist)
	end
	isOpen = isOutside
	motes:Clear()
	mist:Clear()
	refresh()
end

function Air.start()
	moteBox, mistBox = box("Motes", vec(80, 36, 80)), box("Mist", vec(150, 1, 150))
	motes = create("ParticleEmitter", {
		Texture = "rbxasset://textures/whiteCircle.png",
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.05, 0.02), NumberSequenceKeypoint.new(1, 0.09, 0.05) }),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.2, 0.25), NumberSequenceKeypoint.new(0.8, 0.35), NumberSequenceKeypoint.new(1, 1) }),
		Lifetime = NumberRange.new(5, 9), SpreadAngle = Vector2.new(180, 180), Drag = 0.2, LightInfluence = 0.2, Rate = 0,
	}, moteBox)
	mist = create("ParticleEmitter", {
		Texture = "rbxasset://textures/particles/smoke_main.dds",
		Size = NumberSequence.new(16, 26),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.35, 0.92), NumberSequenceKeypoint.new(0.7, 0.93), NumberSequenceKeypoint.new(1, 1) }),
		Lifetime = NumberRange.new(8, 12), Speed = NumberRange.new(0.6, 1.6), SpreadAngle = Vector2.new(180, 6), Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-4, 4), LightInfluence = 0.7, ZOffset = -2, Rate = 0,
	}, mistBox)
	clouds = create("Clouds", { Cover = 0.6, Density = 0.5, Color = Color3.fromRGB(255, 228, 208), Enabled = false }, workspace.Terrain)

	local rules = RaycastParams.new()
	rules.RespectCanCollide = true
	local wait, floorY = 0, 0
	RunService.Heartbeat:Connect(function(dt)
		wait -= dt
		if wait > 0 then
			return
		end
		wait = EVERY
		local camera = workspace.CurrentCamera
		local position = camera.CFrame.Position
		moteBox.CFrame = CFrame.new(position + camera.CFrame.LookVector * 26)
		local hit = workspace:Raycast(position, vec(0, -GROUND, 0), rules)
		floorY = if hit then hit.Position.Y else floorY
		mistBox.CFrame = CFrame.new(position.X, floorY + 1.5, position.Z)
		refresh()
	end)
end

return Air
