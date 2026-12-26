--[[
	The six rings as everyone sees them: three around each forearm, or wherever their
	owner has sent them.

	Nothing here follows physics. Each kind of flight is a path: a function that says
	where one ring is at one moment. Whenever the path changes, a ring slides over
	from wherever it was, so any of them can be cut short by any other.
]]

local GeometryService = game:GetService("GeometryService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = game:GetService("ReplicatedStorage").Shared
local Catalog = require(Shared.Catalog)
local Config = require(Shared.Config)
local Elements = require(Shared.Elements)
local Limbs = require(Shared.Limbs)
local RingPool = require(Shared.RingPool)
local Shapes = require(Shared.Shapes)
local Actor = require(script.Parent.Actor)
local Glow = require(script.Parent.Glow)
local Longsword = require(script.Parent.Longsword)
local Quality = require(script.Parent.Quality)
local Sfx = require(script.Parent.Sfx)
local Sword = require(script.Parent.Sword)
local View = require(script.Parent.View)
local ViewModel = require(script.Parent.ViewModel)
local create = require(script.Parent.Create)

local vec, rgb = Vector3.new, Color3.fromRGB
local COUNT = RingPool.COUNT
local WIDE = 1.78 -- a ring from side to side, at a scale of 1
local HOLE = 1.44
local THICK = 0.25 -- along the arm
local AXIS = CFrame.Angles(0, 0, math.pi / 2) -- turns the ring's axis along an arm
local FACING = CFrame.Angles(0, math.pi / 2, 0) -- or along the way something looks
local AWAY = CFrame.new(0, -200, 0)
local TRAIL = 0.06 -- half the width of what a ring draws behind it, for its size
local SLIDE = 0.09 -- seconds to get from one path to the next
local SIZES = 20 -- steps in the size of a ring, since giving it a new one costs far more than moving it
local TAIL = 20 -- studs of light behind a ring on its way home
local WHITE = rgb(255, 255, 255)
local GROWS, SHRINKS = 0.2, 0.1 -- seconds for the blade to come out, and go
local IRON, OLD_IRON = rgb(168, 124, 74), rgb(104, 94, 96) -- the second once evolved
local TAU = math.pi * 2
local HANG = RingPool.HANG

local RingRig = {
	-- Set by Rings: called when somebody's rings turn into the longsword, or back.
	onFormed = function(_player, _isBlade) end,
}

local rigs = {} -- [model] = rig
local bandShape, lineShape

-- Shapes -----------------------------------------------------------------------------

local function cylinder(across, along)
	return create("Part", { Shape = Enum.PartType.Cylinder, Size = vec(along, across, across), Anchored = true, CFrame = AWAY }, nil)
end

local OPTIONS = { CollisionFidelity = Enum.CollisionFidelity.Box, RenderFidelity = Enum.RenderFidelity.Automatic, SplitApart = false }

-- A heavy band with a raised, notched rim, and a thin line of light inside it.
local function makeShapes()
	local rim = GeometryService:UnionAsync(cylinder(WIDE - 0.12, THICK), { cylinder(WIDE, THICK / 2) }, OPTIONS)[1]
	local cuts = { cylinder(HOLE, 1) }
	for index = 1, 12 do
		local isDeep = index % 3 == 0
		table.insert(cuts, create("Part", {
			Size = if isDeep then vec(0.5, 0.15, 0.17) else vec(0.5, 0.07, 0.06), Anchored = true,
			CFrame = AWAY * CFrame.Angles(index * TAU / 12, 0, 0) * CFrame.new(0, WIDE / 2, 0),
		}, nil))
	end
	local band = GeometryService:SubtractAsync(rim, cuts, OPTIONS)[1]
	local line = GeometryService:SubtractAsync(cylinder(HOLE + 0.06, 0.07), { cylinder(HOLE - 0.05, 1) }, OPTIONS)[1]
	for _, shape in { band, line } do
		shape.UsePartColor = true
		shape.Anchored, shape.CanCollide, shape.CanQuery, shape.CanTouch, shape.CastShadow = true, false, false, false, false
	end
	band.Name, band.Material, band.CastShadow = "Ring", Enum.Material.Metal, true
	line.Name, line.Material = "RingLight", Enum.Material.Neon
	bandShape, lineShape = band, line
end

-- Rigs -------------------------------------------------------------------------------

local function newRig(model, player)
	local folder = create("Model", { Name = "Rings" }, Glow.folder)
	local rig = { model = model, player = player, folder = folder, rings = {}, isBlade = false, formedAt = 0 }
	-- It stays at the middle of the world, so what is attached to it is where it says.
	local anchor = create("Part", {
		Name = "Anchor", Transparency = 1, Size = Vector3.one * 0.1, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CFrame = CFrame.identity,
	}, folder)
	for index = 1, COUNT do
		local band, line = bandShape:Clone(), lineShape:Clone()
		band.Parent, line.Parent = folder, folder
		local tail, head = create("Attachment", {}, anchor), create("Attachment", {}, anchor)
		local top, bottom = create("Attachment", {}, band), create("Attachment", {}, band)
		rig.rings[index] = {
			index = index,
			side = RingPool.sideOf(index), -- the arm it lives on
			place = (index - 1) % 3, -- 0 is nearest the elbow
			band = band, line = line, size = band.Size, lineSize = line.Size,
			top = top, bottom = bottom,
			trail = create("Trail", {
				Attachment0 = top, Attachment1 = bottom, Lifetime = 0.14, LightEmission = 1, LightInfluence = 0, FaceCamera = true, MinLength = 0.05,
				Transparency = NumberSequence.new(0.45, 1), WidthScale = NumberSequence.new(1, 0), Enabled = false,
			}, band),
			-- All there is to see of it on its way home.
			tail = tail, head = head,
			streak = create("Beam", {
				Attachment0 = tail, Attachment1 = head, FaceCamera = true, LightEmission = 1, LightInfluence = 0, Brightness = 4, Segments = 1,
				Width0 = 0, Width1 = 0.24, Color = ColorSequence.new(WHITE), Transparency = NumberSequence.new(1, 0), Enabled = false,
			}, anchor),
			frame = nil, scale = 1, -- as last drawn
			from = nil, fromScale = 1, slidAt = 0, path = nil,
			spin = math.random() * TAU,
			act = nil, -- where it has been sent, if anywhere
			isAway = false, -- on its way home, with nothing to see but the streak
		}
	end
	return rig
end

local function dropRig(model)
	if rigs[model] then
		rigs[model].folder:Destroy()
		rigs[model] = nil
	end
end

function RingRig.of(model)
	return model and rigs[model]
end

--[[
	Sends the rings somewhere. act has a path (one of those below), and lasts in
	seconds. Everything else in it is for that path. pace speeds it up. rings is a list of
	the ones to use; the others carry on with what they were doing, such as flying home.
	gather is different: rings join it as soon as they have nothing else to do.

	Whatever is thrown stays wound up until RingRig.release says where it goes.
]]
function RingRig.play(model, act)
	local rig = RingRig.of(model)
	if rig then
		act.started = os.clock()
		act.pace = act.pace or 1
		act.done = {}
		if act.path == "gather" then
			rig.held = act
			return
		end
		for _, ring in rig.rings do
			if not act.rings or table.find(act.rings, ring.index) then
				ring.act = act
			end
		end
	end
end

-- Fires the rings of this act along a line, at a speed in studs a second. This is real
-- time: a faster attack does not make them fly any faster.
-- home is how fast they come back, and onHome(ring, position) is told when each has.
function RingRig.release(act, origin, direction, reach, speed, home, onHome)
	act.released = os.clock()
	act.origin, act.direction, act.reach, act.speed = origin, direction, reach, speed
	act.home, act.onHome = home, onHome
	act.lasts = math.huge -- until each of them has turned round
end

-- Turns a ring round: from here on it is a streak of light, straight back to its owner.
local function sendHome(ring, act, from, seconds)
	ring.head.Position, ring.tail.Position = from, from
	ring.act = { path = "home", started = os.clock(), pace = 1, lasts = math.huge, from = from, seconds = seconds, onHome = act.onHome }
end

-- Only ends the path with this name, if one is given.
function RingRig.stop(model, path)
	local rig = RingRig.of(model)
	if rig and (not path or path == "gather") then
		rig.held = nil
	end
	for _, ring in if rig then rig.rings else {} do
		if ring.act and (not path or ring.act.path == path) then
			ring.act = nil
		end
	end
end

-- Where the arms are --------------------------------------------------------------------

--[[
	Whichever arms are on screen: the first-person ones, a stunt double's, or the real
	ones. length is how long they are compared with real ones, and scale how big a
	ring has to be to fit around them.
]]
local function stageOf(rig)
	local actor = Actor.of(rig.model)
	if actor then
		return { right = actor.arm.CFrame, left = Limbs.mount(actor.model, "Left Arm").CFrame, chest = actor.torso.CFrame, look = actor.torso.CFrame.LookVector, length = 1, scale = 1, blade = 1, actor = actor }
	end
	local torso = Limbs.mount(rig.model, "Torso")
	if rig.player == Players.LocalPlayer and View.firstPerson then
		if not ViewModel.rightArm then
			return nil -- the camera is somewhere else, and the body is hidden
		end
		local camera = Workspace.CurrentCamera.CFrame
		return { right = ViewModel.rightArm, left = ViewModel.leftArm, chest = CFrame.new(rig.model.HumanoidRootPart.Position) * camera.Rotation, look = camera.LookVector, length = ViewModel.SCALE * 0.95, scale = ViewModel.RING_SCALE, blade = ViewModel.BLADE, grip = ViewModel.grip, isFirst = true }
	end
	return { right = Limbs.mount(rig.model, "Right Arm").CFrame, left = Limbs.mount(rig.model, "Left Arm").CFrame, chest = torso.CFrame, look = rig.model.HumanoidRootPart.CFrame.LookVector, length = 1, scale = 1, blade = 1 }
end

local function armOf(stage, side)
	return if side > 0 then stage.right else stage.left
end

local function handOf(stage, side)
	return (armOf(stage, side) * CFrame.new(0, -stage.length, 0)).Position
end

local function out(progress) -- fast, then slower
	return 1 - (1 - math.clamp(progress, 0, 1)) ^ 3
end

local function into(progress) -- slow, then faster
	return math.clamp(progress, 0, 1) ^ 2
end

local function smooth(progress)
	progress = math.clamp(progress, 0, 1)
	return progress * progress * (3 - 2 * progress)
end

-- A hoop at a point, seen from the front by whoever looks along.
local function hoop(position, along)
	return CFrame.lookAlong(position, if along.Magnitude > 0.01 then along else Vector3.zAxis) * FACING
end

-- Where a ring is on the arm: 0 near the elbow, 2 at the wrist.
local function worn(stage, side, place, now, index)
	local bob = math.sin(now * 2.2 + index * 1.3) * 0.025
	return armOf(stage, side)
		* CFrame.new(0, (if stage.isFirst then 0.2 - 0.3 * place + bob else -0.06 - 0.36 * place + bob) * stage.length, 0) -- clear of the fist
		* CFrame.Angles(math.sin(now * 1.7 + index * 2) * 0.05, 0, math.cos(now * 1.4 + index) * 0.05)
		* AXIS
end

-- Where the longsword is held.
local function gripOf(stage)
	return stage.grip or stage.right * Sword.gripOf(stage.length)
end

-- Paths ------------------------------------------------------------------------------

--[[
	Each gets the act, the ring, the stage and the time since it began, and returns the
	ring's frame, how far it has grown (0 fits the arm, 1 is full size, more is
	bigger), how much it glows, and how fast it spins. A size after that takes the place
	of how far it has grown. No frame at all means the ring itself is not to be seen.
]]
local paths = {}

function paths.rest(_, ring, stage, now)
	return worn(stage, ring.side, ring.place, now, ring.index), 0, 0, 0.6
end

-- Wound up, before they are let go: still on the arm, drawn together at the wrist and
-- spinning faster and faster.
local function wound(act, ring, stage, now, time)
	local ready = smooth(time / act.hitAt)
	return worn(stage, ring.side, ring.place + (2.2 - ring.place) * 0.5 * ready, now, ring.index), 0.05 * ready, 0.3 + 0.7 * ready, 6 + 50 * ready
end

-- Part of the longsword.
function paths.blade(_, ring, stage)
	local slot, size = Longsword.slot(ring.index, gripOf(stage), stage.blade)
	return slot * FACING, 0, 0.45, 2.4, size
end

--[[
	Anything that is thrown: as good as straight there, a moment where it got to, and then
	home. from is where it starts, after how many seconds later than the first it leaves,
	and size how big it gets.
]]
local function flight(act, ring, now, from, after, size)
	local since = now - act.released - after
	local to = act.origin + act.direction * act.reach
	local seconds = act.reach / act.speed
	if since > seconds + HANG then
		sendHome(ring, act, to, act.reach / act.home)
		return nil
	end
	local flown = math.clamp(since / seconds, 0, 1)
	return hoop(from:Lerp(to, flown), act.direction), size * math.clamp(0.3 + flown * act.reach / 12, 0, 1), 1, 50
end

-- A line of white light, straight to wherever the ring belongs. The ring is put away until
-- the light gets there.
function paths.home(act, ring, stage, now, time)
	local goal = if ring.isBlade then (Longsword.slot(ring.index, gripOf(stage), stage.blade)).Position else handOf(stage, ring.side)
	local come = time / act.seconds
	if come >= 1 then
		ring.act, ring.path, ring.from = nil, nil, nil
		if act.onHome then
			act.onHome(ring.index, goal)
		end
		return nil
	end
	local head = act.from:Lerp(goal, come * (0.6 + 0.4 * come))
	local behind = act.from - head
	ring.head.Position = head
	ring.tail.Position = head + (if behind.Magnitude > 0.01 then behind.Unit * math.min(behind.Magnitude, TAIL) else Vector3.zero)
	return nil
end

-- One ring goes out with the palm.
function paths.shot(act, ring, stage, now, time)
	if not act.released then
		return wound(act, ring, stage, now, time)
	end
	act.from = act.from or handOf(stage, act.side)
	return flight(act, ring, now, act.from, 0, 1.45)
end

-- Held back for a heavy throw: all six on one arm, humming. They take a moment to get
-- there, so that a click hardly moves them.
function paths.gather(act, ring, stage, now, time)
	local order = ring.index - 1
	local ready = math.clamp(time / act.full, 0, 1)
	local joined = smooth((time - 0.05) / 0.2)
	local shake = ready * 0.025 * stage.length
	local frame = stage.right
		* CFrame.new((math.random() - 0.5) * shake, (0.42 - 0.3 * order) * stage.length, (math.random() - 0.5) * shake)
		* CFrame.Angles(math.sin(now * 9 + order) * 0.06, 0, math.cos(now * 8 + order) * 0.06)
		* AXIS
	if joined < 1 then
		frame = worn(stage, ring.side, ring.place, now, ring.index):Lerp(frame, joined)
	end
	return frame, 0.06 * ready, 0.35 + 0.65 * ready, 6 + 34 * ready
end

-- And let go: one after another through the same point, each bigger than the last.
function paths.sixfold(act, ring, stage, now, time)
	local order = COUNT - ring.index
	if not act.released then
		local ready = smooth(time / act.hitAt)
		local muzzle = handOf(stage, 1) + stage.look * (0.4 + order * 0.5) * stage.length
		local held = stage.right * CFrame.new(0, (0.42 - 0.3 * (ring.index - 1)) * stage.length, 0) * AXIS
		return held:Lerp(hoop(muzzle, stage.look), ready), 0.06 + 0.3 * ready, 1, 40 + 20 * ready
	end
	act.from = act.from or handOf(stage, 1)
	return flight(act, ring, now, act.from, order * 0.011, 2 + order * 0.34)
end

-- Circling their owner, for as long as the shield lasts. Low, to leave the view clear.
function paths.orbit(_, ring, stage, now)
	local turn = ring.index * TAU / COUNT + now * 6.4
	local isOuter = ring.index % 2 == 0
	local way = CFrame.Angles(0, if isOuter then turn else -turn * 0.8, 0).LookVector
	local height = math.sin(turn * 2 + ring.index) * 0.5 + (if stage.isFirst then -1.7 else 0)
	local radius = if isOuter then 6.4 else 4.6
	return hoop(stage.chest.Position + way * radius + Vector3.yAxis * height, way + way:Cross(Vector3.yAxis) * 0.7), if isOuter then 0.95 else 0.75, 0.5, 20
end

-- Under the feet, to jump off, and away behind them.
function paths.step(act, ring, stage, now, time)
	local order = ring.index - 1
	local gone = out((time - 0.07) / 0.3)
	local home = into((time - 0.34 - order * 0.02) / 0.22)
	local below = act.from - Vector3.yAxis * (0.3 + order * 0.55 * out(time / 0.07) + gone * (1.5 + order * 0.8))
	return CFrame.new(below:Lerp(handOf(stage, ring.side), home)) * AXIS, (0.7 + 1.1 * gone) * (1 - home), 1 - 0.6 * home, 22
end

--[[
	The ultimate. They circle and rise with their owner, line up below as one tall
	column, are dived through, and end up stuck in the crater until they are called back.
]]
function paths.fall(act, ring, stage, now, time)
	local tuning, order = Config.RingFall, ring.index - 1
	local ground, top = act.ground, act.lift + 3
	local slot = CFrame.new(ground.Position + Vector3.yAxis * (top * (0.8 - 0.125 * order))) * AXIS
	if time < tuning.LeapAt then
		local up = smooth(time / tuning.LeapAt)
		local leaves = smooth((time - order * 0.05) / 0.3)
		local turn = order * TAU / COUNT + time * (4 + 9 * up)
		local way = CFrame.Angles(0, turn, 0).LookVector
		local centre = ground.Position + Vector3.yAxis * (1 + 3.4 * up + math.sin(turn + order) * 0.6)
		local circling = hoop(centre + way * (4.6 - 1.2 * up), way + way:Cross(Vector3.yAxis) * 0.4)
		return worn(stage, ring.side, ring.place, now, ring.index):Lerp(circling, leaves), leaves * 1.1, 0.4 + 0.6 * up, 16
	elseif time < tuning.DiveAt then
		local lined = smooth((time - tuning.LeapAt - order * 0.07) / 0.6)
		local turn = order * TAU / COUNT + time * 8
		local way = CFrame.Angles(0, turn, 0).LookVector
		local rising = hoop(stage.chest.Position + way * 3.6 - Vector3.yAxis * 2, way)
		local held = smooth((time - tuning.StillAt) / (tuning.DiveAt - tuning.StillAt))
		local tilt = CFrame.Angles(math.sin(now * 3 + order) * 0.08 * (1 - held), 0, math.cos(now * 2.6 + order) * 0.08 * (1 - held))
		local frame = CFrame.new(slot.Position) * tilt * AXIS
		return rising:Lerp(frame, lined), 1.1 + (2.6 + order * 0.35) * lined - 0.7 * held, 0.7 + 0.3 * held, 10 + 40 * held
	elseif time < tuning.ImpactAt then
		-- Each is swept along as they come through it.
		local fallen = into((time - tuning.DiveAt) / (tuning.ImpactAt - tuning.DiveAt))
		local height = math.min(slot.Position.Y, ground.Position.Y + top * (1 - fallen) + 2)
		return CFrame.new(slot.X, height, slot.Z) * AXIS, 3 + order * 0.35, 1, 50
	end
	-- Thrown out by the blow, and left leaning in the broken ground.
	local thrownOut = out((time - tuning.ImpactAt) / 0.35)
	local way = ground.Rotation * CFrame.Angles(0, order * TAU / COUNT + 0.5, 0).LookVector
	local lying = CFrame.lookAlong(ground.Position + way * (2 + 9 * thrownOut) + Vector3.yAxis * (0.7 + math.sin(thrownOut * math.pi) * 3), way + Vector3.yAxis * 0.75) * FACING
	local home = smooth((time - tuning.ReturnAt - order * tuning.ReturnEvery) / 0.3)
	if home >= 1 and not act.done[order] then
		act.done[order] = true
		act.onHome(order + 1, handOf(stage, ring.side))
	end
	local rest = worn(stage, ring.side, ring.place, now, ring.index)
	return lying:Lerp(rest, home) + Vector3.yAxis * math.sin(home * math.pi) * 3, 2 * (1 - home), 0.55 * (1 - home) + 0.3, if home > 0 then 24 else 0
end

-- Drawing -----------------------------------------------------------------------------

-- Changes something only when it is not that already.
local function set(thing, property, value)
	if thing[property] ~= value then
		thing[property] = value
	end
end

local function drawRing(rig, ring, frame, scale, glow, element, body)
	set(ring.streak, "Enabled", frame == nil and ring.act ~= nil)
	if not frame then
		if not ring.isAway then -- once is enough
			ring.isAway, ring.frame = true, nil
			ring.trail.Enabled = false
			ring.band.CFrame, ring.line.CFrame = AWAY, AWAY
		end
		return
	end
	if ring.isAway then
		ring.isAway = false
		ring.caughtAt = os.clock()
	end
	ring.frame, ring.scale = frame, scale
	local turned = frame * CFrame.Angles(ring.spin, 0, 0)
	scale = math.round(scale * SIZES) / SIZES
	if ring.drawn ~= scale then
		ring.drawn = scale
		-- A big ring stays slim, or it would look like a pipe.
		local along = if scale > 1 then scale ^ 0.6 else scale
		local size = vec(ring.size.X * along, ring.size.Y * scale, ring.size.Z * scale)
		ring.band.Size = size
		ring.line.Size = vec(ring.lineSize.X * along, ring.lineSize.Y * scale, ring.lineSize.Z * scale)
		ring.top.Position, ring.bottom.Position = vec(0, size.Y * TRAIL, 0), vec(0, -size.Y * TRAIL, 0)
	end
	table.insert(rig.parts, ring.band)
	table.insert(rig.frames, turned)
	table.insert(rig.parts, ring.line)
	table.insert(rig.frames, turned)
	-- It flares up for a moment as it is caught.
	local caught = os.clock() - (ring.caughtAt or 0)
	local shine = math.floor(math.clamp(if caught < 0.16 then 1 else glow, 0, 1) * 4) / 4 -- in steps, to leave the colours alone most of the time
	if ring.shine ~= shine or ring.element ~= element or ring.body ~= body or ring.isWhite ~= (caught < 0.08) then
		ring.shine, ring.element, ring.body, ring.isWhite = shine, element, body, caught < 0.08
		ring.band.Color = body
		ring.line.Color = if ring.isWhite then WHITE else element.dark:Lerp(element.neon, 0.25 + 0.75 * shine)
		ring.trail.Color = ColorSequence.new(element.glow)
	end
	-- Around a first-person arm the trails would be right in front of the eyes.
	set(ring.trail, "Enabled", glow > 0.3 and scale > 0.3 and not ring.isBlade and Quality.now.particles > 0)
end

-- The rings turn into the longsword, or back. Whatever is still out there comes at once.
local function reform(rig, isBlade, now)
	rig.isBlade, rig.formedAt = isBlade, now
	rig.held = nil
	for _, ring in rig.rings do
		ring.isBlade = isBlade
		local act = ring.act
		if act and act.path == "home" then
			act.seconds = math.min(act.seconds, now - act.started + 0.1)
		elseif act and act.released and ring.frame then
			sendHome(ring, act, ring.frame.Position, 0.14)
		elseif act and not act.released and act.path ~= "fall" then
			ring.act = nil
		end
	end
	if isBlade and not rig.blade then
		rig.blade = Longsword.new(rig.folder)
	end
	RingRig.onFormed(rig.player, isBlade)
end

local function drawBlade(rig, stage, element, now)
	local since = now - rig.formedAt
	local grown = if rig.isBlade then out((since - 0.06) / GROWS) else 1 - since / SHRINKS
	if grown <= 0 and not rig.isBlade then
		rig.blade:destroy()
		rig.blade = nil
		return
	end
	-- The ultimate needs every ring, and leaves nothing to hold.
	local first = rig.rings[1].act
	if stage.actor or (first and first.path == "fall") then
		grown = 0
	end
	rig.blade:dress(element, rig.player:GetAttribute("Stone") ~= nil, stage.blade)
	rig.blade:place(if grown > 0 then gripOf(stage) else AWAY, stage.blade, math.clamp(math.round(grown * 24) / 24, 0.02, 1), rig.parts, rig.frames)
end

local function stepRig(rig, now, dt)
	local stage = stageOf(rig)
	local isShown = stage ~= nil and (Workspace.CurrentCamera.CFrame.Position - stage.chest.Position).Magnitude < Quality.now.bodies
	if rig.isShown ~= isShown then
		rig.isShown = isShown
		rig.folder.Parent = if isShown then Glow.folder else nil
	end
	local isBlade = rig.model:GetAttribute("Form") == "Blade"
	if rig.isBlade ~= isBlade then
		reform(rig, isBlade, now)
	end
	if not isShown then
		return
	end

	local orbit = rig.player:GetAttribute("Orbit")
	local base = if rig.held then "gather" elseif orbit and orbit > Workspace:GetServerTimeNow() then "orbit" elseif isBlade then "blade" else "rest"
	local element = Elements.of(rig.player:GetAttribute("Element"))
	local body = if (rig.player:GetAttribute("RingsRank") or 0) >= Catalog.EVOLVED then OLD_IRON else IRON
	rig.parts, rig.frames = {}, {}
	for _, ring in rig.rings do
		if ring.act and (now - ring.act.started) * ring.act.pace > ring.act.lasts then
			ring.act = nil
		end
		local act = ring.act or rig.held
		local time = if act then (now - act.started) * act.pace else 0
		local frame, grown, glow, turning, size = paths[if act then act.path else base](act, ring, stage, now, time)
		local scale = 0
		if frame then
			scale = size or stage.scale + (1 - stage.scale) * math.min(grown, 1) + math.max(grown - 1, 0)
			local key = act or base
			if ring.path ~= key then
				ring.path, ring.from, ring.fromScale, ring.slidAt = key, ring.frame, ring.scale, now
			end
			local slid = (now - ring.slidAt) / SLIDE
			if ring.from and slid < 1 then
				frame, scale = ring.from:Lerp(frame, smooth(slid)), ring.fromScale + (scale - ring.fromScale) * smooth(slid)
			end
			ring.spin = (ring.spin + (turning or 0) * dt) % TAU
		end
		drawRing(rig, ring, frame, scale, glow, element, body)
	end
	if rig.blade then
		drawBlade(rig, stage, element, now)
	end
	Workspace:BulkMoveTo(rig.parts, rig.frames, Enum.BulkMoveMode.FireCFrameChanged)
end

-- Light behind the longsword, if that is what they are.
function RingRig.swish(model, duration)
	local rig = RingRig.of(model)
	if rig and rig.blade then
		rig.blade:swish(duration)
	end
end

local function isWearing(model)
	return model:GetAttribute("Weapon") == "Rings" and not model:GetAttribute("Down")
		and Limbs.mount(model, "Right Arm") ~= nil and Limbs.mount(model, "Left Arm") ~= nil
		and Limbs.mount(model, "Torso") ~= nil and model:FindFirstChild("HumanoidRootPart") ~= nil
end

local function step(dt)
	if not lineShape then
		return
	end
	local now = os.clock()
	for _, player in Players:GetPlayers() do
		local model = player.Character
		if model and not rigs[model] and model.Parent and isWearing(model) then
			rigs[model] = newRig(model, player)
			Sfx.playAt("ringHome", Limbs.mount(model, "Torso").Position, 0.8)
		end
	end
	for model, rig in rigs do
		if model.Parent and rig.player.Parent and isWearing(model) then
			stepRig(rig, now, dt)
		else
			dropRig(model)
		end
	end
end

function RingRig.start()
	task.spawn(function()
		Shapes.load()
		makeShapes()
	end)
	-- Once the arms are where they will be drawn.
	RunService:BindToRenderStep("Rings", Enum.RenderPriority.Camera.Value + 3, step)
end

-- Six rings in a circle that nobody wears. Returns { [part] = where it is from the middle }.
function RingRig.display(parent, element)
	while not lineShape do
		task.wait(0.1)
	end
	local pieces = {}
	for index = 1, COUNT do
		local place = CFrame.Angles(0, 0, index / COUNT * TAU) * CFrame.new(0, 1.42, 0) * FACING
		for _, shape in { bandShape, lineShape } do
			local part = shape:Clone()
			part.Size *= 0.78
			part.Color = if shape == bandShape then IRON else element.color
			part.Parent = parent
			pieces[part] = place
		end
	end
	return pieces
end

-- What is thrown is let go long before this, which then says how long is left.
RingRig.LASTS = { shot = 1, sixfold = 1, step = 0.68 }

return RingRig
