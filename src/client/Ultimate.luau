--[[
	The ultimates, as seen on screen. The server does the real cutting to the
	same timing, which is in Config.

	A stunt double (Actor) acts them out for everyone nearby. Whoever uses one
	also gets camera shots (Cinema), unless cutscenes are off in the settings.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local R6Poses = require(ReplicatedStorage.Shared.R6Poses)
local Abilities = require(script.Parent.Abilities)
local ActionState = require(script.Parent.ActionState)
local Actor = require(script.Parent.Actor)
local Bodies = require(script.Parent.Bodies)
local CameraFx = require(script.Parent.CameraFx)
local Cinema = require(script.Parent.Cinema)
local ElementFx = require(script.Parent.ElementFx)
local Glow = require(script.Parent.Glow)
local ImpactFrames = require(script.Parent.ImpactFrames)
local Keybinds = require(script.Parent.Keybinds)
local Music = require(script.Parent.Music)
local RingRig = require(script.Parent.RingRig)
local Settings = require(script.Parent.Settings)
local Sfx = require(script.Parent.Sfx)
local Smear = require(script.Parent.Smear)
local View = require(script.Parent.View)
local WorldFx = require(script.Parent.WorldFx)

local vec = Vector3.new
local FLAT = vec(1, 0, 1)
local HIPS = 3 -- how high a standing body's middle is
local NEAR = 280 -- studs; ultimates further away are only seen as effects
local HOLD_TO_SKIP = 0.3
local KEYS = { ThousandCuts = "Skill2", WorldEnder = "Ultimate", RingFall = "Ultimate" }
local UNARMED = { RingFall = true } -- done without the katana

local WHITE, SPARK = Color3.new(1, 1, 1), Color3.fromRGB(255, 168, 72)
local SKY = 38 -- studs up from which the sword falls into the hand

local CUT_POSES = { "CutHigh", "CutAcross", "CutRise", "CutBack", "CutThrust" }
-- Cuts the camera goes close to: the pose, and the side it turns its chest to.
-- The double stays there for two cuts, and a shadow does the second. Between them the
-- camera flies through the cuts itself.
local HEROES = {
	[5] = { pose = "CutHigh", side = -1 },
	[12] = { pose = "CutRise", side = 1 },
}

local Ultimate = {}

local mine -- our own ultimate's action, while it lasts

-- Finding room ------------------------------------------------------------------------

local function mapParams(params)
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { Workspace.Map, Workspace.Terrain }
	params.RespectCanCollide = true
	return params
end

-- The ground under a body, facing the way it is about to go.
local function groundFrame(root, ahead)
	local hit = Workspace:Raycast(root.Position, vec(0, -60, 0), mapParams(RaycastParams.new()))
	local ground = if hit then hit.Position else root.Position - vec(0, HIPS, 0)
	ahead *= FLAT
	return CFrame.lookAlong(ground, if ahead.Magnitude > 0.5 then ahead.Unit else root.CFrame.LookVector)
end

-- Places in the open air around the area, each facing its middle. One after
-- another they are on nearly opposite sides.
local function openSpots(centre, radius, count)
	local params = mapParams(OverlapParams.new())
	local spots = {}
	local start = math.random() * 360
	for index = 1, count do
		local best
		for try = 0, 9 do
			local angle = math.rad(start + index * 137 + try * 31)
			local distance = radius * (0.4 + 0.05 * try)
			local height = 5 + (index * 7 + try * 5) % 24
			local at = centre + vec(math.cos(angle) * distance, height, math.sin(angle) * distance)
			best = CFrame.lookAt(at, centre + vec(0, height * 0.8, 0))
			if #Workspace:GetPartBoundsInRadius(at, 3.5, params) == 0 then
				break
			end
		end
		spots[index] = best
	end
	return spots
end

-- Straight ways through the area with nothing in them, for the camera to fly along. Each
-- comes from another side. Returns { frame, long } for each.
local function openFlights(centre, radius, count)
	local params, overlap = mapParams(RaycastParams.new()), mapParams(OverlapParams.new())
	local ways = {}
	for step = 0, 23 do
		local heading = math.rad(step * 15)
		local along = vec(math.sin(heading), 0, math.cos(heading))
		local across = vec(along.Z, 0, -along.X)
		for _, height in { 5, 11, 19 } do
			for _, side in { 0, -0.4, 0.4 } do
				local from = centre - along * radius * 0.95 + across * side * radius + vec(0, height, 0)
				local hit = Workspace:Raycast(from, along * radius * 1.6, params)
				table.insert(ways, { frame = CFrame.lookAlong(from, along), heading = heading, long = if hit then hit.Distance - 3 else radius * 1.6, order = math.random() * 8 })
			end
		end
	end
	table.sort(ways, function(a, b)
		return a.long + a.order > b.long + b.order
	end)
	local found = {}
	for _, way in ways do
		local isNew = #Workspace:GetPartBoundsInRadius(way.frame.Position, 2, overlap) == 0
		for _, other in found do
			isNew = isNew and math.abs(math.atan2(math.sin(way.heading - other.heading), math.cos(way.heading - other.heading))) > 0.8
		end
		if isNew then
			table.insert(found, way)
			if #found == count then
				break
			end
		end
	end
	while #found < count do
		table.insert(found, found[1] or ways[1])
	end
	return found
end

local function roomAbove(ground, wanted)
	local hit = Workspace:Raycast(ground.Position + vec(0, HIPS, 0), vec(0, wanted + 9, 0), mapParams(RaycastParams.new()))
	return if hit then math.clamp(hit.Distance - 9, 1, wanted) else wanted
end

-- How much of a short drift backwards is free of walls, down here and up there.
local function roomBehind(ground, lift)
	local least = 1
	for _, height in { HIPS, HIPS + lift } do
		local hit = Workspace:Raycast(ground.Position + vec(0, height, 0), -ground.LookVector * 6.5, mapParams(RaycastParams.new()))
		if hit then
			least = math.min(least, math.clamp((hit.Distance - 2) / 4, 0, 1))
		end
	end
	return least
end

-- Shots -------------------------------------------------------------------------------

local function glint(position, facing)
	local across = facing.RightVector
	Glow.streak(position, across, 2.6, 0.035, 0.06, Color3.new(1, 1, 1))
	Glow.streak(position, Vector3.yAxis, 1.5, 0.03, 0.06, Color3.new(1, 1, 1))
end

local function thousandCutsShots(ground, centre, radius, actor)
	local tuning = Config.ThousandCuts
	local ending = tuning.Duration - Cinema.LEAVE
	local function hand()
		return actor:handPosition()
	end
	local function face()
		return CFrame.new(actor.head.Position) * ground.Rotation
	end
	local shots = {
		{ -- looking straight up at the sword as it falls past the lens
			start = 0, finish = tuning.CatchAt, ease = "even", fov = { 46, 92 }, roll = { -40, 12 }, shake = 0.5,
			from = vec(1.5, 6.6, -1.7), to = vec(1.2, 6.9, -1.4),
			lookAt = function()
				return actor:swordPosition()
			end,
		},
		{ -- caught
			start = tuning.CatchAt, finish = tuning.CrouchAt, ease = "whip", fov = { 88, 58 }, roll = { 22, 6 }, shake = 1.2,
			from = vec(-1.1, 5.3, -2.1), to = vec(-1.9, 4.7, -3), lookAt = hand,
		},
		{ -- a small figure far off, down in the dust
			start = tuning.CrouchAt, finish = tuning.CrouchAt + 0.24, ease = "even", fov = { 25, 23 }, smear = -14,
			from = vec(5, 0.8, -33), to = vec(4.6, 0.8, -32), lookAt = vec(0, 1.9, 0),
		},
		{ -- and right up to it
			start = tuning.CrouchAt + 0.24, finish = tuning.StareAt, ease = "rush", fov = { 25, 98 }, roll = { 0, -15 }, shake = 0.6,
			from = vec(4.6, 0.8, -32), to = vec(1.5, 0.9, -4.4), lookAt = vec(0, 2, -0.4),
		},
		{ -- the eyes, and the blade across them
			start = tuning.StareAt, finish = tuning.VanishAt, ease = "whip", fov = { 104, 90 }, roll = { -20, -9 }, shake = 0.5,
			on = face, from = vec(-1.3, -0.5, -3.3), to = vec(-0.7, -0.3, -2.85), lookAt = vec(0, 0.05, 0),
		},
	}
	-- Through the cuts, as the one who makes them sees it.
	local from = tuning.VanishAt
	local flights = openFlights(centre, radius, 3)
	local function fly(number, finish)
		local flight, side = flights[number], if number % 2 == 0 then 1 else -1
		table.insert(shots, {
			start = from, finish = finish, ease = "even", fov = { 108, 92 }, roll = { side * 34, side * -18 }, shake = 1.3, smear = number == 1 and -24, seesThrough = true,
			on = flight.frame, from = Vector3.zero, to = vec(0, 1.5, -math.clamp(flight.long, 6, 62)), lookAt = vec(0, 0, -300),
		})
	end
	for number, index in { 5, 12 } do
		local hero, start = HEROES[index], tuning.StartAt + (index - 1) * tuning.Interval
		fly(number, start)
		table.insert(shots, {
			start = start, finish = start + tuning.Interval * 2, ease = "whip", fov = { 112, 94 }, roll = { hero.side * 26, hero.side * 12 }, isBusy = true, shake = 1,
			on = function()
				return actor.base
			end,
			from = vec(hero.side * 2.6, 1, -4), to = vec(hero.side * 3.4, 0.7, -4.6), lookAt = vec(0, 0.4, 0),
		})
		from = start + tuning.Interval * 2
	end
	fly(3, tuning.ReturnAt - 0.17)
	table.move({
		{ -- nothing. Then, all at once, they are there
			start = tuning.ReturnAt - 0.17, finish = tuning.ReturnAt + 0.17, ease = "even", fov = { 62, 58 },
			from = vec(3.4, 1.1, -8), to = vec(3.2, 1.1, -7.6), lookAt = vec(0, 2.4, 0),
		},
		{ -- close behind their back, with the target in front of them
			start = tuning.ReturnAt + 0.17, finish = tuning.BurstAt, ease = "whip", fov = { 104, 78 }, roll = { 24, -3 }, shake = 0.4,
			from = vec(-3, 0.9, 3.4), to = vec(1.9, 2.5, 6.4), lookAt = vec(0.1, 3.4, -1),
		},
		{ -- everything in front of them falls apart
			start = tuning.BurstAt, finish = ending, ease = "out", fov = { 66, 82 }, roll = { -3, 0 }, shake = 0.8,
			from = vec(1.9, 2.5, 6.4), to = vec(3.4, 3.4, 12), lookAt = vec(0.1, 3.6, -1), lookTo = vec(0, 6.5, -12),
		},
	}, 1, 3, #shots + 1, shots)
	return shots
end

local function worldEnderShots(ground, lift, actor)
	local tuning = Config.WorldEnder
	local ending = tuning.Duration - Cinema.LEAVE
	local top = lift + HIPS
	local function body()
		return actor.root.Position
	end
	local function face()
		return CFrame.new(actor.head.Position) * ground.Rotation
	end
	return {
		{ -- on the ground, right in front of the planted blade
			start = 0, finish = tuning.LeapAt, ease = "out", fov = { 100, 84 }, roll = { -20, 5 }, shake = 0.5,
			from = vec(-3.6, 0.5, -6.4), to = vec(-1.5, 0.6, -4.7), lookAt = vec(0, 2.3, 0),
		},
		{ -- up they go, over the lens
			start = tuning.LeapAt, finish = tuning.RaiseAt, ease = "whip", fov = { 108, 72 }, roll = { 26, 0 }, smear = -82, shake = 0.8,
			from = vec(-1.4, 0.6, -5), to = vec(-4.5, top * 0.4, -11), lookAt = body,
		},
		{ -- round behind and away, for the whole blade and the city
			start = tuning.RaiseAt, finish = tuning.StillAt, ease = "both", fov = { 74, 88 }, roll = { -14, 0 }, shake = 0.3,
			on = ground * CFrame.new(0, top, 0), orbit = { 150, 16 }, radius = { 7, 42 }, height = { -4, 5 },
			lookAt = vec(0, 1.5, 0), lookTo = vec(0, 15, -10),
		},
		{ -- the face, and silence
			start = tuning.StillAt, finish = tuning.SwingAt, ease = "even", fov = { 92, 78 }, roll = { -10, -4 },
			on = face, from = vec(0.9, 1.75, -2.9), to = vec(0.55, 1.55, -2.45), lookAt = vec(0, 0.1, 0), -- from above: they are bent over backwards
		},
		{ -- from the side as it comes down
			start = tuning.SwingAt, finish = tuning.ImpactAt + 0.05, ease = "rush", fov = { 86, 112 }, roll = { -30, 8 }, smear = 64, shake = 1.4,
			from = vec(15, top * 0.75, -5), to = vec(6, 1.4, -8),
			lookAt = function()
				return actor.root.Position + ground.LookVector * 2
			end,
		},
		{ -- far in front, looking back; nothing has fallen yet
			start = tuning.ImpactAt + 0.05, finish = tuning.ReleaseAt, ease = "whip", fov = { 58, 34 }, roll = { 7, 0 },
			from = vec(3.4, 1, -11), to = vec(5.6, 1.2, -24), lookAt = vec(0, 2.3, 0),
		},
		{ -- behind them, as the city slides apart
			start = tuning.ReleaseAt, finish = ending, ease = "whip", fov = { 102, 84 }, roll = { 20, -2 }, shake = 0.5,
			from = vec(-3, 1, 3.6), to = vec(2.2, 3, 9), lookAt = vec(0.1, 3.4, -1), lookTo = vec(0, 6.5, -12),
		},
	}
end

local function ringFallShots(ground, lift, actor)
	local tuning = Config.RingFall
	local ending = tuning.Duration - Cinema.LEAVE
	local top = lift + HIPS
	local function body()
		return actor.root.Position
	end
	local function face()
		return CFrame.new(actor.head.Position) * ground.Rotation
	end
	return {
		{ -- low, circling the other way from the rings
			start = 0, finish = tuning.LeapAt, ease = "out", fov = { 100, 82 }, roll = { 18, -6 }, shake = 0.4,
			on = ground * CFrame.new(0, HIPS, 0), orbit = { 250, 160 }, radius = { 9, 5.6 }, height = { -2.4, -2 }, lookAt = vec(0, 0.4, 0),
		},
		{ -- up they go, and the rings after them
			start = tuning.LeapAt, finish = tuning.LeapAt + 0.6, ease = "whip", fov = { 108, 76 }, roll = { -26, 0 }, smear = -98, shake = 0.8,
			from = vec(1.6, 0.6, -5.4), to = vec(5, top * 0.45, -12), lookAt = body,
		},
		{ -- over their shoulder, straight down the column
			start = tuning.LeapAt + 0.6, finish = tuning.StillAt, ease = "whip", fov = { 100, 84 }, roll = { 34, 0 }, shake = 0.3,
			from = vec(1.6, top + 4.5, 4.4), to = vec(1.4, top + 6.2, 5), lookAt = vec(0, top * 0.35, 0),
		},
		{ -- the face, and silence
			start = tuning.StillAt, finish = tuning.DiveAt, ease = "even", fov = { 94, 78 }, roll = { 8, 14 },
			on = face, from = vec(1.5, -0.9, -3.1), to = vec(1.1, -0.7, -2.6), lookAt = vec(0, 0, 0),
		},
		{ -- lying on the ground, looking up through all six
			start = tuning.DiveAt, finish = tuning.ImpactAt + 0.05, ease = "even", fov = { 80, 112 }, roll = { 26, -14 }, smear = 90, shake = 1.4,
			from = vec(1.6, 0.5, -3.4), to = vec(2.2, 0.6, -5), lookAt = body,
		},
		{ -- the blow, wide
			start = tuning.ImpactAt + 0.05, finish = tuning.ReturnAt, ease = "whip", fov = { 104, 72 }, roll = { -16, 0 }, shake = 1,
			from = vec(3, 0.8, -5.4), to = vec(12, 5.5, -20), lookAt = vec(0, 2.4, 0),
		},
		{ -- standing in the crater as each ring comes back
			start = tuning.ReturnAt, finish = ending, ease = "whip", fov = { 92, 66 }, roll = { 16, 0 },
			from = vec(-4.6, 0.5, -5.4), to = vec(-2, 1, -6.4), lookAt = vec(0, 3, 0),
		},
	}
end

-- What rushes past the camera while it flies through the cuts: crescents and lines of
-- light, and sparks along the way it goes.
local function rushOfCuts(at, first, last, color)
	local count = 0
	for time = first, last, 0.028 do
		count += 1
		local isSpark = count % 2 == 0
		at(time, function()
			if not Cinema.isPlaying() then
				return
			end
			local camera = Workspace.CurrentCamera.CFrame
			local angle = math.random() * math.pi * 2
			local out = camera.RightVector * math.cos(angle) + camera.UpVector * math.sin(angle)
			local ahead = camera.Position + camera.LookVector * (17 + math.random() * 20)
			local crescent = CFrame.lookAlong(ahead + out * (3 + math.random() * 6), out, camera.LookVector) * CFrame.Angles(math.rad(math.random(-50, 50)), 0, math.rad(math.random(-60, 60)))
			Glow.arc(crescent, math.rad(60 + math.random() * 25), 1, 8 + math.random() * 7, 1.1 + math.random(), 0.17, if isSpark then color else WHITE)
			if isSpark then
				Glow.streak(ahead + out * (2 + math.random() * 5), camera.LookVector + out * 0.12, 16 + math.random() * 14, 0.07, 0.02, SPARK)
			end
		end)
	end
end

-- Choreography ------------------------------------------------------------------------

-- at(time, fn) only runs fn if the ultimate is still going by then.
local scenes = {}

function scenes.ThousandCuts(stage, at)
	local tuning, actor, color = Config.ThousandCuts, stage.actor, stage.color
	local radius = if stage.isEvolved then tuning.Evolved.Radius else tuning.Radius
	local ground = groundFrame(stage.root, stage.position - stage.root.Position)
	local spots = openSpots(stage.position, radius, tuning.Cuts)
	WorldFx.thousandCuts(stage.position, radius, spots, color)
	at(tuning.CrouchAt, function()
		if stage.sees then
			ImpactFrames.dim(tuning.BurstAt - tuning.CrouchAt)
		end
	end)
	if not actor then
		return nil
	end

	local standing = ground * CFrame.new(0, HIPS, 0)
	local sky = roomAbove(ground, SKY)
	actor:moveTo(standing)
	actor:play("CutsReady")
	actor:throw(function(time) -- turning over and over, to land in the raised hand point up
		local left = math.max(1 - time / tuning.CatchAt, 0)
		return CFrame.new(actor:handPosition()) * ground.Rotation * CFrame.new(left * 2.5, sky * left, -left * 5) * CFrame.Angles(math.rad(90 - 1080 * left), 0, math.rad(40 * left))
	end)
	Sfx.playAt("ringSpin", actor.head.Position, 0.9)
	at(tuning.CatchAt, function()
		actor:hold("hand")
		local hand = actor:handPosition()
		Glow.halo(hand, 4, 0.4, 0.22, WHITE)
		Glow.sparks(hand, SPARK, 22)
		Glow.flash(hand, color, 22, 4, 0.25)
		Sfx.playAt("click", hand, 1.6)
		Glow.dust(ground.Position, 10, 4, 14, Vector2.new(80, 80))
	end)
	at(tuning.CrouchAt, function()
		Glow.ghost(actor.model, color, 0.35)
		Glow.dust(ground.Position, 22, 7, 30, Vector2.new(84, 84))
		Glow.ring(ground.Position + vec(0, 0.3, 0), 14, 0.7, 0.35, WHITE)
		Sfx.playAt("leap", ground.Position, 0.9)
	end)
	at(tuning.StareAt, function()
		actor:throw(function(time) -- drawn slowly across, right in front of the eyes
			return CFrame.new(actor.head.Position) * ground.Rotation * CFrame.new(1.5 + time * 0.7, -0.42 + time * 0.2, -1.15) * CFrame.lookAlong(Vector3.zero, vec(-0.96, 0.27, -0.06))
		end)
		Sfx.playAt("glint", actor.head.Position, 1.2)
	end)
	at(tuning.StareAt + 0.07, function()
		glint(actor.head.Position + ground.LookVector * 0.75 + vec(0, 0.18, 0), ground)
	end)
	at(tuning.VanishAt, function()
		Glow.ghost(actor.model, color, 0.7)
		Glow.ring(ground.Position + vec(0, 0.3, 0), 13, 1, 0.3, color)
		Glow.dust(ground.Position, 12, 5, 22, Vector2.new(80, 80))
		Sfx.playAt("vanish", ground.Position, 1.3)
		actor:show(false)
		actor:hold("hand")
	end)
	for index, spot in spots do
		at(tuning.StartAt + (index - 1) * tuning.Interval, function()
			local pose = if HEROES[index] then HEROES[index].pose else CUT_POSES[(index - 1) % #CUT_POSES + 1]
			if HEROES[index - 1] then
				Glow.ghostAt(spot, R6Poses.actions[pose][3][2], color, 0.4)
				return
			end
			if index > 1 then
				Glow.ghost(actor.model, color, 0.4)
			end
			actor:moveTo(spot)
			actor:play(pose, true)
			actor:scatter(0.7)
			actor:show(true)
			actor:swish(0.1)
		end)
	end
	at(tuning.ReturnAt - 0.17, function()
		actor:show(false)
	end)
	at(tuning.ReturnAt, function()
		actor:moveTo(standing)
		actor:hold("hand")
		actor:play("CutsReturn", true)
		actor:scatter(1)
		actor:show(true)
		actor:swish(0.2)
		Glow.ghost(actor.model, color, 0.3)
		Glow.dust(ground.Position, 16, 5, 24, Vector2.new(80, 80))
		Glow.ring(ground.Position + vec(0, 0.3, 0), 12, 0.9, 0.25, color)
		Sfx.playAt("vanish", ground.Position, 1.2)
	end)
	at(tuning.RestAt, function()
		actor:hold("shoulder")
		Sfx.playAt("swing", actor:handPosition(), 0.6)
	end)
	at(tuning.RestAt + 0.2, function()
		Sfx.playAt("click", actor:handPosition(), 1.6)
	end)
	for time = tuning.ReturnAt + 0.25, tuning.Duration, 0.11 do -- light that is left hanging in the air
		at(time, function()
			Glow.motes(ground * vec((math.random() - 0.5) * 7, 1.5 + math.random() * 5, (math.random() - 0.5) * 6), WHITE, 3, 0.16, 1.6)
		end)
	end
	at(tuning.BurstAt, function()
		actor:freeze(0.1)
	end)
	return thousandCutsShots(ground, stage.position, radius, actor)
end

function scenes.WorldEnder(stage, at)
	local tuning, actor, color = Config.WorldEnder, stage.actor, stage.color
	local halfAngle = if stage.isEvolved then tuning.Evolved.HalfAngle else tuning.HalfAngle
	local ground = groundFrame(stage.root, stage.direction)
	local lift = roomAbove(ground, tuning.Lift)
	WorldFx.worldEnder(ground, stage.position, halfAngle, {
		hand = function()
			return if actor then actor:handPosition() else stage.root.Position + vec(0, 3, 0)
		end,
		point = function(along)
			if actor then
				actor:point(along)
			end
		end,
		isAlive = stage.isAlive,
	}, color)
	if stage.sees then
		ImpactFrames.dim(tuning.ImpactAt)
	end
	if not actor then
		return nil
	end

	actor:moveTo(ground * CFrame.new(0, HIPS, 0))
	actor:hold("planted")
	actor:play("WorldEnder", false, lift, roomBehind(ground, lift))
	at(tuning.LeapAt, function()
		actor:hold("hand")
		Glow.ghost(actor.model, color, 0.5)
	end)
	at(tuning.SwingAt + 0.05, function()
		Glow.ghost(actor.model, color, 0.35)
	end)
	at(tuning.ImpactAt, function()
		actor:scatter(0.9)
	end)
	at(tuning.ImpactAt + 0.04, function()
		actor:freeze(0.16)
	end)
	at(tuning.ImpactAt + 0.12, function()
		actor:hold("hand")
	end)
	at(tuning.ReleaseAt + 0.2, function()
		actor:hold("shoulder")
	end)
	return worldEnderShots(ground, lift, actor)
end

function scenes.RingFall(stage, at)
	local tuning, actor, color = Config.RingFall, stage.actor, stage.color
	local radius = if stage.isEvolved then tuning.Evolved.Radius else tuning.Radius
	local ground = groundFrame(stage.root, stage.direction)
	local lift = roomAbove(ground, tuning.Lift)
	local feet = ground.Position + vec(0, 0.3, 0)
	RingRig.play(stage.root.Parent, {
		path = "fall", lasts = tuning.Duration, ground = ground, lift = lift,
		onHome = function(number, position) -- each a note higher than the last
			Sfx.playAt("ringHome", position, 1.4, 0.8 + 0.07 * number)
			Glow.halo(position, 1.8, 0.14, 0.18, color)
		end,
	})
	if stage.sees then
		ImpactFrames.dim(tuning.ImpactAt)
	end
	Sfx.playAt("ringRise", ground.Position, 1.3)
	Glow.dust(ground.Position, 10, 4, 14, Vector2.new(80, 80))
	at(0.45, function()
		Glow.ring(feet, 9, 0.7, 0.35, color)
		Sfx.playAt("ringSpin", ground.Position, 1.2)
	end)
	at(tuning.LeapAt, function()
		WorldFx.leap(ground.Position, color)
		Sfx.playAt("vanish", ground.Position, 1.2)
		if actor then
			Glow.ghost(actor.model, color, 0.5)
		end
	end)
	at(tuning.LeapAt + 0.35, function()
		Sfx.playAt("ringOrbit", ground.Position + vec(0, lift, 0), 0.8)
	end)
	at(tuning.DiveAt, function()
		Sfx.playAt("ringDive", ground.Position, 1.4)
		if actor then
			Glow.ghost(actor.model, color, 0.4)
		end
	end)
	for index = 1, 6 do -- through one ring after another
		at(tuning.DiveAt + (tuning.ImpactAt - tuning.DiveAt) * index / 7, function()
			Glow.ring(ground.Position + vec(0, (lift + HIPS) * (1 - (index / 7) ^ 2), 0), 9 + index * 1.4, 0.8, 0.3, color)
		end)
	end
	at(tuning.ImpactAt, function()
		WorldFx.slam(ground.Position, radius, color)
		Sfx.playAt("ringFall", ground.Position, 1.5)
		Glow.shards(ground.Position + vec(0, 1, 0), 26)
		Glow.streak(ground.Position + vec(0, 26, 0), Vector3.yAxis, 54, 1.6, 0.1, color)
		for index = 1, 3 do
			task.delay(index * 0.07, Glow.ring, feet + vec(0, index * 1.6, 0), radius * (0.3 + 0.16 * index), 1.4, 0.4, color)
		end
	end)
	if not actor then
		return nil
	end

	actor:moveTo(ground * CFrame.new(0, HIPS, 0))
	actor:play("RingFall", false, lift, roomBehind(ground, lift))
	at(tuning.StillAt + 0.32, function()
		glint(actor.head.Position + ground.LookVector * 0.75 + vec(0, 0.18, 0), ground)
		Sfx.playAt("glint", actor.head.Position, 1)
	end)
	at(tuning.ImpactAt, function()
		actor:scatter(0.9)
	end)
	at(tuning.ImpactAt + 0.03, function()
		actor:freeze(0.14)
	end)
	return ringFallShots(ground, lift, actor)
end

-- What only the person using it sees and feels.
local personal = {}

function personal.ThousandCuts(at, action, color)
	local tuning = Config.ThousandCuts
	local function stamp()
		if Cinema.isPlaying() and action.actor then
			ImpactFrames.stamp(action.actor.model, color)
		end
	end
	at(tuning.CrouchAt, function()
		Music.hush(tuning.StartAt - tuning.CrouchAt)
	end)
	at(tuning.StareAt + 0.16, stamp)
	rushOfCuts(at, tuning.VanishAt, tuning.ReturnAt - 0.3, color)
	for index = 1, tuning.Cuts do
		at(tuning.StartAt + (index - 1) * tuning.Interval, function()
			local side = if index % 2 == 0 then 1 else -1
			View.swish(0.08)
			Sfx.play("slash", 0.6, 1.1)
			if not Cinema.isPlaying() then
				CameraFx.kick(math.random() - 0.5, side * 1.4, side * -2)
			end
		end)
	end
	at(tuning.ReturnAt - 0.15, function()
		Music.hush(tuning.BurstAt - tuning.ReturnAt + 0.15)
	end)
	at(tuning.ReturnAt + 0.02, stamp)
	at(tuning.BurstAt, function()
		ImpactFrames.play(-1, {}, 1.3)
		CameraFx.punchZoom(14)
	end)
end

function personal.WorldEnder(at)
	local tuning = Config.WorldEnder
	at(tuning.LeapAt, function()
		CameraFx.kick(3, 0, 0)
	end)
	at(tuning.StillAt, function()
		Music.hush(tuning.SwingAt - tuning.StillAt)
	end)
	at(tuning.SwingAt, function()
		View.swish(0.3)
		if not Cinema.isPlaying() then
			CameraFx.kick(-5, 2, -5)
			CameraFx.punchZoom(22)
		end
	end)
	at(tuning.ImpactAt, function()
		local _, _, hit = View.aim(tuning.Range)
		ImpactFrames.play(-1, { hit and hit.Instance:FindFirstAncestorOfClass("Model") }, 1.8)
	end)
end

function personal.RingFall(at)
	local tuning = Config.RingFall
	at(tuning.LeapAt, function()
		CameraFx.kick(3, 0, 0)
	end)
	at(tuning.StillAt, function()
		Music.hush(tuning.DiveAt - tuning.StillAt)
	end)
	at(tuning.DiveAt, function()
		if not Cinema.isPlaying() then
			CameraFx.kick(-5, 0, 3)
			CameraFx.punchZoom(20)
		end
	end)
	at(tuning.ImpactAt, function()
		ImpactFrames.play(-1, {}, 1.6)
		CameraFx.shake(1)
	end)
end

-- Using one ---------------------------------------------------------------------------

-- Pressing the key again during the shots, and holding it, goes back to the
-- normal camera. The ultimate itself carries on.
local function skip(key)
	task.delay(HOLD_TO_SKIP, function()
		if Keybinds.actions[key]:GetState() and mine and Cinema.isPlaying() then
			Cinema.stop()
		end
	end)
end

function Ultimate.use(name)
	if mine then
		skip(KEYS[name])
		return
	end
	if not Bodies.mine() or not ActionState.canBegin("ultimate") then
		return
	end
	local action
	local origin, direction = View.aim(10)
	local isUsed = Abilities.use(name, {
		undo = function()
			ActionState.finish(action)
		end,
	}, origin, direction)
	if not isUsed then
		return
	end
	action = ActionState.begin("ultimate", {
		duration = Config[name].Duration,
		holds = true,
		onStop = function()
			mine = nil
			if action.actor then
				action.actor:destroy(Bodies.mine())
			end
			RingRig.stop(Players.LocalPlayer.Character, "fall")
			Cinema.stop()
			ImpactFrames.clear()
			Music.hush(0)
		end,
	})
	mine = action
	CameraFx.punchZoom(-6)
end

-- Everyone near an ultimate sees it, starting when the server allows it.
function Ultimate.started(player, name, isEvolved, position, direction)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	local tuning = Config[name]
	local action = if player == Players.LocalPlayer then mine else nil
	local function isAlive()
		if player == Players.LocalPlayer then
			return action ~= nil and action.alive
		end
		return character.Parent ~= nil and not character:GetAttribute("Down")
	end
	local function at(time, fn)
		task.delay(time, function()
			if isAlive() then
				fn()
			end
		end)
	end

	-- The real body acts too, for the arms in first person and as a fallback.
	if not UNARMED[name] then
		Bodies.drawSword(character, tuning.Duration)
	end
	Bodies.play(character, name .. "Arms")

	local distance = (Workspace.CurrentCamera.CFrame.Position - root.Position).Magnitude
	local isFilmed = action ~= nil and Settings.get("cutscenes")
	local needsDouble = if player == Players.LocalPlayer then action ~= nil and (isFilmed or not View.firstPerson) else distance < NEAR
	local actor = if needsDouble then Actor.new(character, root.CFrame, tuning.Duration + 0.1, UNARMED[name]) else nil
	local shots = scenes[name]({
		root = root, actor = actor, isAlive = isAlive, isEvolved = isEvolved,
		position = position, direction = direction, color = ElementFx.of(player).glow,
		sees = player == Players.LocalPlayer or distance < 150,
	}, at)

	if action then
		action.actor = actor
		action.ends = os.clock() + tuning.Duration -- from now, to match the server
		personal[name](at, action, ElementFx.of(player).glow)
		if shots and isFilmed then
			for _, shot in shots do
				if shot.smear then
					at((shot.after or shot.start) - Smear.LEAD, function()
						if Cinema.isPlaying() then
							Smear.play(ElementFx.of(player).glow, shot.smear)
						end
					end)
				end
			end
			local key = Keybinds.label(KEYS[name])
			Cinema.play(shots, groundFrame(root, if direction then direction else position - root.Position), {
				hint = if key ~= "" then "Hold " .. key .. " to skip" else nil,
			})
		end
	end
end

return Ultimate
