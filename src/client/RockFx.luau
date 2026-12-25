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

-- Put together ------------------------------------------------------------------------

local function flat(direction, otherwise)
	local way = direction * FLAT
	return if way.Magnitude > 0.05 then way.Unit else otherwise
end

-- A few spikes that break out under one point.
function RockFx.cluster(floor, height, way)
	for index = 1, 3 do
		local angle = index / 3 * math.pi * 2 + math.random()
		local out = vec(math.cos(angle), 0, math.sin(angle))
		RockFx.spike(floor + out * height * 0.2, height * (1.1 - 0.2 * index), height * 0.34, (out + way * 0.6).Unit, 0.3 + math.random() * 0.2, 0.55)
	end
end

-- A blow that lands. The heavy ones break the ground open below it.
function RockFx.hit(position, isHeavy, direction)
	RockFx.debris(position, -direction * 0.5, if isHeavy then 9 else 4, if isHeavy then 0.8 else 0.45, if isHeavy then 26 else 17)
	Glow.dust(position, if isHeavy then 9 else 3, if isHeavy then 4.4 else 2.4, 11)
	Glow.halo(position, if isHeavy then 6 else 3, if isHeavy then 0.7 else 0.3, 0.18, ROCK.neon)
	if not isHeavy then
		return
	end
	Sfx.playAt("rockHeavy", position, 0.9)
	CameraFx.shakeFrom(position, 0.4, 60)
	local floor = RockFx.floor(position)
	if floor and position.Y - floor.Y < 9 then
		RockFx.fracture(floor, 7, 2.2)
		RockFx.cluster(floor, 3.6, flat(direction, Vector3.zAxis))
	end
end

--[[
	A row of spikes that runs along the ground and gets taller, at speed studs a second.
	met is how far along it there is an enemy, each of whom gets a bigger bunch of them.
]]
function RockFx.line(from, way, reach, speed, met)
	local floor = RockFx.floor(from)
	if not floor then
		return
	end
	local across = way:Cross(UP)
	local count = math.max(math.floor((reach - 2) / 2.5), 2)
	for index = 1, count do
		local share = index / count
		local ahead = 2.4 + (reach - 2.4) * share
		task.delay(ahead / speed, function()
			local spot = floor + way * ahead
			local side = if index % 2 == 0 then 1 else -1
			local height = 1.5 + 3.4 * share
			RockFx.spike(spot + across * side * (0.35 + share * 0.7), height, 0.8 + 0.75 * share, (way + across * side * 0.55).Unit, 0.32 + math.random() * 0.16, 0.5 + 0.2 * share)
			if index % 2 == 0 then
				RockFx.spike(spot - across * side * (1.1 + share * 0.8) - way * 0.8, height * 0.55, 0.6 + 0.4 * share, (way - across * side).Unit, 0.55, 0.45)
				Glow.dust(spot, 4, 3 + 2 * share, 15, Vector2.new(60, 60))
				RockFx.debris(spot + UP * 0.5, UP * 0.6, 2, 0.5, 18)
			end
		end)
	end
	for index, distance in met do
		if index <= 5 then
			task.delay(distance / speed, function()
				RockFx.cluster(floor + way * distance, 6, way)
				RockFx.debris(floor + way * distance + UP, UP * 0.9, 6, 0.8, 26)
				CameraFx.shakeFrom(floor + way * distance, 0.3, 60)
			end)
		end
	end
	task.delay(reach / speed, function()
		local spot = floor + way * reach
		RockFx.fracture(spot, 8, 2)
		RockFx.cluster(spot, 5.4, way)
		Glow.ring(spot + UP * 0.4, 7, 1, 0.24, ROCK.neon)
		Sfx.playAt("rockHeavy", spot, 0.8)
	end)
	CameraFx.shakeFrom(from, 0.28, 60)
end

-- The ground breaks open around a point, and rings of spikes run outwards from it.
function RockFx.shockwave(position, radius)
	local floor = RockFx.floor(position)
	if not floor then
		return
	end
	RockFx.fracture(floor, radius * 1.05, 3)
	RockFx.debris(floor + UP, UP * 0.7, 14, 1.1, 30)
	for wave, info in { { at = 0.5, count = 8, height = 0.27, lean = 0.45 }, { at = 0.86, count = 11, height = 0.17, lean = 0.7 } } do
		task.delay((wave - 1) * 0.07, function()
			local count = math.round(info.count * math.max(Quality.now.particles, 0.5))
			for index = 1, count do
				local angle = (index + wave * 0.5) / count * math.pi * 2 + (math.random() - 0.5) * 0.25
				local out = vec(math.cos(angle), 0, math.sin(angle))
				local height = math.max(radius * info.height, 1.8) * (0.75 + math.random() * 0.5)
				RockFx.spike(floor + out * radius * info.at, height, height * 0.36, out, info.lean, 0.7)
			end
		end)
	end
	Glow.ring(floor + UP * 0.6, radius * 1.15, 2, 0.32, ROCK.neon)
	for index = 1, 6 do
		local angle = index / 6 * math.pi * 2
		Glow.dust(floor + vec(math.cos(angle), 0.1, math.sin(angle)) * radius * 0.5, 5, 6, 18, Vector2.new(65, 65))
	end
	CameraFx.shakeFrom(position, math.clamp(radius * 0.06, 0.45, 1), 120)
end

-- Pieces tear loose all around someone and close in on goal, a point next to them. In first
-- person they stay small and low, out of the player's face.
function RockFx.gather(root, goal, seconds, isFirstPerson)
	local feet = RockFx.floor(root.Position) or root.Position - UP * 3
	RockFx.fracture(feet, 5, 1.2)
	for index = 1, math.round(10 * math.max(Quality.now.particles, 0.4)) do
		local shard = shards:take()
		if not shard then
			break
		end
		local angle = index / 10 * math.pi * 2 + math.random() * 0.5
		local from = feet + vec(math.cos(angle), 0, math.sin(angle)) * (4 + math.random() * 2.5)
		local size = (0.7 + math.random() * 0.9) * (if isFirstPerson then 0.55 else 1)
		local turn = CFrame.Angles(math.random() * 6, math.random() * 6, 0)
		local height = (2.5 + math.random() * 2.5) * (if isFirstPerson then 0.4 else 1)
		shard.Color, shard.Size = if index % 3 == 0 then OBSIDIAN else BASALT, vec(size * 0.6, size * 1.2, size * 0.6)
		Frames.run(seconds, function(progress)
			local rise = math.min(progress / 0.55, 1)
			local close = math.clamp((progress - 0.55) / 0.45, 0, 1) ^ 2
			local at = (from + UP * height * (1 - (1 - rise) ^ 2)):Lerp(root.Position + goal, close)
			shard.CFrame = CFrame.new(at) * turn * CFrame.Angles(progress * 7, 0, progress * 4)
		end, function()
			hide(shard)
		end)
	end
end

-- Plates --------------------------------------------------------------------------------

local PLATES = 6

-- Slabs of stone snap shut around someone and break up again: they are harder to hurt for a
-- moment. In first person they come up low in front of the feet.
local function showPlates(player)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local distance = root and (Workspace.CurrentCamera.CFrame.Position - root.Position).Magnitude
	if not root or distance > Quality.now.bodies then
		return
	end
	local isInside = distance < 4
	local plates = {}
	for index = 1, PLATES do
		local shard = shards:take()
		if not shard then
			break
		end
		shard.Color = if index % 2 == 0 then OBSIDIAN else BASALT
		shard.Size = if isInside then vec(1, 1.5, 0.3) else vec(1.5, 2.7, 0.34)
		plates[index] = shard
	end
	Sfx.playAt("rockPlate", root.Position, 0.7)
	Glow.ring(root.Position - UP * 2.4, 4.5, 0.6, 0.22, ROCK.neon)
	Frames.run(0.62, function(progress)
		local shut = 1 - (1 - math.min(progress / 0.2, 1)) ^ 3
		local gone = math.clamp((progress - 0.6) / 0.4, 0, 1) ^ 2
		local parts, frames = {}, {}
		for index, plate in plates do
			local out = if isInside then 5 - 1.6 * shut else 4.6 - 2.5 * shut
			parts[index] = plate
			frames[index] = CFrame.new(root.Position) * CFrame.Angles(0, index / PLATES * math.pi * 2 + progress * 0.7, 0)
				* CFrame.new(0, (if isInside then -2.6 else -0.6) + 0.5 * shut - 4 * gone, -out) * CFrame.Angles(0.16 - 0.1 * shut, 0, 0)
		end
		Workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end, function()
		for _, plate in plates do
			hide(plate)
		end
	end)
end

function RockFx.start()
	-- Makes most of them ahead of time, a few per frame, so the first blow does not stutter.
	task.spawn(function()
		Shapes.load()
		for _, pool in { spikes, shards, cracks } do
			local ready = {}
			for index = 1, math.floor(pool.most * 0.6) do
				ready[index] = pool:take()
				if index % 4 == 0 then
					task.wait()
				end
			end
			for _, item in ready do
				pool:give(item)
			end
		end
	end)
	local lastShown = {}
	local function watch(player)
		player:GetAttributeChangedSignal("Plated"):Connect(function()
			local now = os.clock()
			if player:GetAttribute("Plated") and now - (lastShown[player] or 0) > 1.2 then
				lastShown[player] = now
				showPlates(player)
			end
		end)
	end
	Players.PlayerAdded:Connect(watch)
	for _, player in Players:GetPlayers() do
		watch(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		lastShown[player] = nil
	end)
end

return RockFx
