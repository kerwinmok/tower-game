--[[
	What enemies do from afar, and how their protection looks when it is hit.

	A marksman's line follows you while it takes aim, then stops moving and turns white: that
	is the moment to step aside. Its bolt follows the path the server uses for the real hit.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local MobTypes = require(ReplicatedStorage.Shared.MobTypes)
local Frames = require(script.Parent.Frames)
local Glow = require(script.Parent.Glow)
local Pool = require(script.Parent.Pool)
local Sfx = require(script.Parent.Sfx)
local create = require(script.Parent.Create)

local rgb, vec = Color3.fromRGB, Vector3.new
local RED, LOCKED = rgb(255, 72, 48), rgb(255, 236, 220)
local STEEL, AMBER = rgb(196, 214, 232), rgb(255, 190, 90)
local FOLLOWS = 0.55 -- of the time it aims, the same as on the server
local AWAY = CFrame.new(0, -200, 0)

local MobFx = {}

local aims = {} -- [model] = the line that is showing

local walls = RaycastParams.new()
walls.RespectCanCollide = true

local bolts = Pool.new(16, function()
	local part = create("Part", {
		Name = "Bolt", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false,
		Material = Enum.Material.Neon, Color = RED, Size = vec(0.3, 0.3, 4), CFrame = AWAY,
	}, Glow.folder)
	local trail = create("Trail", {
		Attachment0 = create("Attachment", { Position = vec(0, 0.35, 1.6) }, part), Attachment1 = create("Attachment", { Position = vec(0, -0.35, 1.6) }, part),
		Lifetime = 0.22, LightEmission = 1, LightInfluence = 0, FaceCamera = true, Brightness = 2, Enabled = false,
		Color = ColorSequence.new(rgb(255, 150, 110), RED), Transparency = NumberSequence.new(0.15, 1), WidthScale = NumberSequence.new(1, 0),
	}, part)
	return { part = part, trail = trail }
end)

-- How far a line gets before a wall.
local function reachOf(from, direction, most)
	walls.FilterType = Enum.RaycastFilterType.Include
	walls.FilterDescendantsInstances = { Workspace.Map, Workspace.Terrain }
	local hit = Workspace:Raycast(from, direction * most, walls)
	return if hit then hit.Distance else most
end

local function muzzleOf(root, scale)
	return (root.CFrame * CFrame.new(vec(0.4, 0.7, -2.4) * scale)).Position
end

function MobFx.aim(model, target, duration, shot)
	local root = model and model:FindFirstChild("HumanoidRootPart")
	local goal = target and target:FindFirstChild("HumanoidRootPart")
	if not root or not goal then
		return
	end
	MobFx.unaim(model)
	local lines = {}
	for index = 1, shot.count do
		lines[index] = Glow.part(RED)
	end
	Sfx.playAt("mobAim", root.Position, 0.7)
	local scale, direction, isLocked = model:GetScale(), nil, false
	aims[model] = Frames.run(duration, function(progress)
		if not root.Parent or not goal.Parent then
			MobFx.unaim(model) -- the enemy or the player is gone
			return
		end
		local muzzle = muzzleOf(root, scale)
		if progress < FOLLOWS or not direction then
			direction = (goal.Position - muzzle).Unit
		elseif not isLocked then
			isLocked = true
			Glow.halo(muzzle, 1.6 * scale, 0.4, 0.25, LOCKED)
		end
		local thick = if isLocked then 0.14 + 0.1 * math.abs(math.sin(progress * 60)) else 0.05 + 0.07 * progress
		for index, line in lines do
			local way = (CFrame.lookAlong(Vector3.zero, direction) * CFrame.Angles(0, math.rad((index - (shot.count + 1) / 2) * (shot.fan or 0)), 0)).LookVector
			local long = reachOf(muzzle, way, shot.reach)
			line.Color = if isLocked then LOCKED else RED
			line.Transparency = if isLocked then 0.15 else 0.6 - 0.3 * progress
			line.Size = vec(thick, thick, long)
			line.CFrame = CFrame.lookAlong(muzzle + way * long / 2, way)
		end
	end, function()
		for _, line in lines do
			Glow.give(line)
		end
		aims[model] = nil
	end)
end

function MobFx.unaim(model)
	if model and aims[model] then
		Frames.stop(aims[model])
	end
end

function MobFx.bolt(_, from, direction, shot)
	Glow.flash(from, RED, 14, 3, 0.18)
	Glow.sparks(from, rgb(255, 150, 110), 8)
	Glow.halo(from + direction, 2.2, 0.5, 0.16, RED)
	Sfx.playAt("mobShoot", from, 0.9)
	local item = bolts:take()
	if not item then
		return
	end
	local long = reachOf(from, direction, shot.reach)
	local hitsWall = long < shot.reach
	item.part.Size = vec(0.3 * shot.width, 0.3 * shot.width, 4)
	item.part.CFrame = CFrame.lookAlong(from, direction)
	item.trail:Clear()
	item.trail.Enabled = true
	Frames.run(long / shot.speed, function(progress)
		item.part.CFrame = CFrame.lookAlong(from + direction * long * progress, direction)
	end, function()
		item.trail.Enabled = false
		item.part.CFrame = AWAY
		bolts:give(item)
		if hitsWall then
			Glow.sparks(from + direction * long, RED, 10)
			Glow.dust(from + direction * long, 3, 2, 6)
		end
	end)
end

-- A shield or armor gives way: its pieces fly off.
function MobFx.broken(model, name)
	local root = model and model:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	local scale = model:GetScale()
	local position = root.Position + root.CFrame.LookVector * scale + Vector3.yAxis * 0.5
	local color = if name == "Shield" then STEEL else AMBER
	Glow.halo(position, 7 * scale, 1.1, 0.35, color)
	Glow.sparks(position, color, 30)
	Glow.shards(position, 14)
	Glow.flash(position, color, 24, 4, 0.3)
	Glow.number(root.Position + Vector3.yAxis * 4 * scale, if name == "Shield" then "SHIELD BROKEN" else "ARMOR BROKEN", color, 24)
	Sfx.playAt("shieldBreak", position, 1.1)
end

-- What the server said about a hit: blocked, armor, weak or nothing. Returns the colour
-- for the damage number, and a word to go with it.
function MobFx.note(model, note, isOurs)
	local root = model:FindFirstChild("HumanoidRootPart")
	local scale = model:GetScale()
	if note == "blocked" then
		local position = root.Position + root.CFrame.LookVector * 1.8 * scale
		Glow.halo(position, 2.6 * scale, 0.5, 0.18, STEEL)
		Glow.sparks(position, STEEL, 10)
		Sfx.playAt("shieldHit", position, if isOurs then 0.9 else 0.5)
		return STEEL, " BLOCKED"
	elseif note == "armor" then
		Glow.sparks(root.Position, STEEL, 6)
		Sfx.playAt("shieldHit", root.Position, if isOurs then 0.55 else 0.3)
		return rgb(178, 186, 198), ""
	elseif note == "weak" then
		local kind = MobTypes[model.Name]
		local limb = kind and model:FindFirstChild(kind.weak.limb)
		local position = if limb then limb.CFrame:PointToWorldSpace(kind.weak.at * scale) else root.Position
		Glow.halo(position, 3 * scale, 0.6, 0.22, AMBER)
		Glow.sparks(position, AMBER, 16)
		if isOurs then
			Sfx.play("weakHit", 0.8)
		end
		return AMBER, ""
	end
	return nil, ""
end

return MobFx
