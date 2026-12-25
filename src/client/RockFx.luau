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

return RockFx
