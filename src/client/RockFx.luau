--[[
	What Rock does to the ground: splinters of basalt and obsidian that burst out of it with
	a line of heat inside them, cracks that glow and go out, and pieces that fly.

	Everything here is taken from pools and put back. A spike only moves while it comes up
	and goes down again, so a whole row of them costs next to nothing in between.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Elements = require(ReplicatedStorage.Shared.Elements)
local Shapes = require(ReplicatedStorage.Shared.Shapes)
local CameraFx = require(script.Parent.CameraFx)
local Frames = require(script.Parent.Frames)
local Glow = require(script.Parent.Glow)
local Pool = require(script.Parent.Pool)
local Quality = require(script.Parent.Quality)
local Sfx = require(script.Parent.Sfx)
local WorldFx = require(script.Parent.WorldFx)
local create = require(script.Parent.Create)

local rgb, vec = Color3.fromRGB, Vector3.new
local ROCK = Elements.list.Rock
local UP, FLAT = Vector3.yAxis, vec(1, 0, 1)
local AWAY = CFrame.new(0, -200, 0)
local BASALT, OBSIDIAN, COLD = rgb(58, 52, 54), rgb(22, 20, 26), rgb(58, 30, 18)
local RISE, SINK = 0.09, 0.4 -- seconds
local DEEP = 30 -- studs below that still count as the ground
local GRAVITY = 90

local RockFx = { BASALT = BASALT, OBSIDIAN = OBSIDIAN }

local ground = RaycastParams.new()
ground.FilterType = Enum.RaycastFilterType.Include
ground.FilterDescendantsInstances = { Workspace:WaitForChild("Map") }

-- The ground under a point, or nil if there is none close by.
function RockFx.floor(position)
	local hit = Workspace:Raycast(position + UP, UP * -DEEP, ground)
	return hit and hit.Position
end

-- Spikes ----------------------------------------------------------------------------

local spikes = Pool.new(64, function()
	local body = Shapes.part("spike", Vector3.one, { Name = "Spike", CFrame = AWAY, Parent = Glow.folder })
	-- The same shape, thin and a little deeper, so that it only shows as a line up its faces.
	local vein = Shapes.part("spike", Vector3.one, { Name = "Vein", CFrame = AWAY, Material = Enum.Material.Neon, Parent = Glow.folder })
	return { body = body, vein = vein }
end)

local function put(spike, frame)
	spike.body.CFrame, spike.vein.CFrame = frame, frame * spike.turn
end

--[[
	One spike out of the ground at foot. lean is how far it tips over, in radians, towards
	the flat direction way, and lasts how long it stands.
]]
function RockFx.spike(foot, height, width, way, lean, lasts)
	local spike = spikes:take()
	if not spike then
		return
	end
	local isGlass = math.random() < 0.35
	local body, vein = spike.body, spike.vein
	body.Material = if isGlass then Enum.Material.SmoothPlastic else Enum.Material.Basalt
	body.Color = if isGlass then OBSIDIAN else BASALT:Lerp(ROCK.color, math.random() * 0.14)
	body.Reflectance = if isGlass then 0.03 else 0
	local size = vec(width * (0.85 + math.random() * 0.3), height, width * (0.85 + math.random() * 0.3))
	body.Size, vein.Size = size, vec(0.09 + width * 0.03, height * 0.97, size.Z * 1.03)
	vein.Color = ROCK.pale
	spike.turn = CFrame.Angles(0, math.rad(math.random(-14, 14)), 0)

	local stand = CFrame.lookAlong(foot, way) * CFrame.Angles(-lean, 0, 0) * CFrame.Angles(0, math.random() * math.pi * 2, 0)
	local total = RISE + lasts + SINK
	local isStill, shade = false, nil
	Frames.run(total, function(progress)
		local now = progress * total
		if now < RISE then
			put(spike, stand * CFrame.new(0, height * (1.06 * (1 - (1 - now / RISE) ^ 3) - 0.6), 0))
		elseif now < RISE + lasts then
			if not isStill then
				isStill = true
				put(spike, stand * CFrame.new(0, height * 0.42, 0))
			end
			-- Cools down in a few steps.
			local cooled = math.floor(math.min((now - RISE) / math.max(lasts, 0.1), 1) * 8) / 8
			if shade ~= cooled then
				shade = cooled
				vein.Color = if cooled < 0.25 then ROCK.pale:Lerp(ROCK.neon, cooled * 4) else ROCK.neon:Lerp(COLD, (cooled - 0.25) / 0.75)
			end
		else
			put(spike, stand * CFrame.new(0, height * (0.42 - 1.05 * ((now - RISE - lasts) / SINK) ^ 2), 0))
		end
	end, function()
		body.CFrame, vein.CFrame = AWAY, AWAY
		spikes:give(spike)
	end)
end

-- Pieces ----------------------------------------------------------------------------

local shards = Pool.new(56, function()
	return Shapes.part("spike", Vector3.one, { Name = "Shard", CFrame = AWAY, Material = Enum.Material.Basalt, Parent = Glow.folder })
end)

local function hide(shard)
	shard.CFrame = AWAY
	shards:give(shard)
end

-- Sharp pieces thrown out of a point, mostly towards direction, that land on the ground.
function RockFx.debris(position, direction, count, size, force)
	local flying = {}
	local floor = RockFx.floor(position)
	local low = if floor then floor.Y + 0.1 else position.Y - 12
	for index = 1, math.round(count * Quality.now.particles) do
		local shard = shards:take()
		if not shard then
			break
		end
		local scale = size * (0.45 + math.random() * 0.8)
		shard.Color = if index % 3 == 0 then OBSIDIAN else BASALT:Lerp(ROCK.color, math.random() * 0.2)
		shard.Size = vec(scale * 0.62, scale * 1.25, scale * 0.55)
		flying[index] = {
			shard = shard, at = position, turn = CFrame.Angles(math.random() * 6, math.random() * 6, 0),
			speed = direction * force * (0.35 + math.random() * 0.75) + vec(math.random() - 0.5, 0.25 + math.random() * 0.75, math.random() - 0.5) * force,
			spin = vec(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 26,
		}
	end
	local total = 0.95
	Frames.run(total, function(progress)
		local now = progress * total
		local parts, frames = {}, {}
		for index, piece in flying do
			local at = piece.at + piece.speed * now - UP * GRAVITY / 2 * now * now
			if at.Y < low and not piece.landed then
				piece.landed, piece.turnedFor = vec(at.X, low, at.Z), now
			end
			if piece.landed then -- stays there, until it sinks away
				at = piece.landed - UP * math.max(progress - 0.7, 0) * 4
			end
			local turned = piece.turnedFor or now
			parts[index] = piece.shard
			frames[index] = CFrame.new(at) * piece.turn * CFrame.Angles(piece.spin.X * turned, piece.spin.Y * turned, piece.spin.Z * turned)
		end
		Workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end, function()
		for _, piece in flying do
			hide(piece.shard)
		end
	end)
end

-- Cracks ------------------------------------------------------------------------------

local cracks = Pool.new(80, function()
	return create("Part", {
		Name = "Crack", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false,
		Material = Enum.Material.SmoothPlastic, Color = rgb(16, 13, 13), CFrame = AWAY,
	}, Glow.folder)
end)

-- The ground splits open around a point: dark cracks that get thinner on their way out,
-- with a glow inside that goes out long before they close.
function RockFx.fracture(floor, radius, lasts)
	local dark, lit = {}, {}
	local arms = math.round(math.clamp(4 + radius / 4, 4, 8) * math.max(Quality.now.particles, 0.4))
	local first = math.random() * math.pi * 2
	for arm = 1, arms do
		local heading = first + arm / arms * math.pi * 2 + (math.random() - 0.5) * 0.5
		local from = floor
		local length = radius * (0.75 + math.random() * 0.35) / 3
		for step = 1, 3 do
			heading += (math.random() - 0.5) * 1.1
			local to = from + vec(math.cos(heading), 0, math.sin(heading)) * length
			local crack = cracks:take()
			if not crack then
				break
			end
			local wide = (0.22 + radius * 0.017) * (1.3 - 0.36 * step)
			crack.Size, crack.Transparency = vec(wide, 0.07, length * 1.06), 0
			crack.CFrame = CFrame.lookAt((from + to) / 2, to) + UP * 0.03
			table.insert(dark, crack)
			local glow = step < 3 and Glow.part(ROCK.pale)
			if glow then
				glow.Size = vec(wide * 0.22, 0.09, length * 1.02)
				glow.CFrame = crack.CFrame
				table.insert(lit, glow)
			end
			from = to
		end
	end
	local shade
	Frames.run(lasts, function(progress)
		local step = math.floor(progress * 24) / 24
		if shade == step then
			return
		end
		shade = step
		for _, glow in lit do
			glow.Color = if step < 0.08 then ROCK.pale:Lerp(ROCK.neon, step / 0.08) else ROCK.neon:Lerp(COLD, math.min((step - 0.08) / 0.4, 1))
			glow.Transparency = math.clamp((step - 0.55) / 0.2, 0, 1)
		end
		for _, crack in dark do
			crack.Transparency = math.clamp((step - 0.75) / 0.25, 0, 1)
		end
	end, function()
		for _, glow in lit do
			Glow.give(glow)
		end
		for _, crack in dark do
			crack.CFrame = AWAY
			cracks:give(crack)
		end
	end)
end

return RockFx
