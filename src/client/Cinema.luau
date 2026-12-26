--[[
	The camera director. It never takes the real camera away: CameraFx asks it
	each frame what to show instead, and the normal camera keeps running
	underneath. So aiming, dying and skipping all just fall back to normal.

	A shot is plain data:

		start, finish    seconds since the sequence began
		after            takes over at this time instead of at its start, to come
		                 back to a movement that is already going
		on               what it is placed around: a CFrame, or a function giving
		                 one to follow something that moves. The start of the
		                 sequence if left out
		from, to         where the camera is: right, up and back from there
		orbit            instead of from and to: { fromAngle, toAngle } in
		                 degrees, 0 behind and 180 in front, with radius and height
		lookAt, lookTo   what it points at, as an offset or a function, and at
		                 the finish if that is another offset
		subject          who the shot is about, as an offset, if it points past them:
		                 they stay in the picture, and walls make it turn around them
		fov, roll        { at the start, at the finish }
		ease             "even", "out", "both", "rush" (faster and faster) or "whip"
		                 (there at once, a little too far, and back)
		shake            how much it trembles, as if held by hand; 1 is a lot
		smear            true, or the direction in degrees: the cut to this shot is
		                 hidden behind a stroke of paint (client/Smear), which
		                 whoever plays the sequence has to start in time
		isBusy           left out for people who asked for less motion
		seesThrough      walls in between do not matter

	Shots follow each other as hard cuts.
]]

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local Bodies = require(script.Parent.Bodies)
local create = require(script.Parent.Create)

local vec = Vector3.new

local ENTER, LEAVE = 0.16, 0.35 -- seconds to move in from the normal camera, and back
local BAR = 0.105 -- of the screen's height, at the top and the bottom
local TOO_FAR = 220 -- studs; from further away the way back is a cut
local MARGIN = 0.8 -- kept between the camera and a wall
-- Other angles to try when a wall is in the way.
local TURNS = { 0, 28, -28, 55, -55, 90, -90, 130, -130, 170 }
local TOO_CLOSE = 3 -- studs from the subject at which a shot shows nothing but its back
local FRAME = 0.36 -- of the field of view: how far from the middle of the picture the subject may get
local OUTLINE = { vec(0, 1.2, 0), vec(-1.4, 0.2, 0), vec(1.4, 0.2, 0) } -- head and shoulders, seen from the camera
local LENS = 1.8 -- studs of rubble cleared away around the line from the camera to the subject

local Cinema = { LEAVE = LEAVE }

local show -- the sequence playing now
local weight = 0 -- 0 is the normal camera, 1 the shot
local most = 1 -- how far this sequence goes; less than 1 for a nudge
local shown -- { cframe, fov } of the latest shot
local isQuiet = false
local wasPlaying = false
local listeners = {}
local walls = RaycastParams.new()
local rubble = OverlapParams.new()
local cleared = {} -- [piece of rubble] = how see-through it was
local bars, hint = {}, nil

local EASES = {
	even = function(progress)
		return progress
	end,
	out = function(progress)
		return 1 - (1 - progress) ^ 3
	end,
	both = function(progress)
		return progress * progress * (3 - 2 * progress)
	end,
	rush = function(progress)
		return progress ^ 3
	end,
	whip = function(progress)
		local left = progress - 1
		return 1 + 2.5 * left ^ 3 + 1.5 * left ^ 2 + math.sin(progress * 16) * 0.02 * (1 - progress)
	end,
}

local function mix(pair, progress, default)
	if not pair then
		return default
	end
	return pair[1] + (pair[2] - pair[1]) * progress
end

local function basisOf(shot)
	local on = shot.on or show.on
	return if type(on) == "function" then on() else on
end

-- Where the camera wants to be, what has to stay in view, and what it points at.
local function place(shot, progress)
	local basis = basisOf(shot)
	local at
	if shot.orbit then
		local angle = math.rad(mix(shot.orbit, progress))
		local radius = mix(shot.radius, progress)
		at = basis * vec(math.sin(angle) * radius, mix(shot.height, progress), math.cos(angle) * radius)
	else
		at = basis * shot.from:Lerp(shot.to or shot.from, progress)
	end
	if type(shot.lookAt) == "function" then
		local subject = shot.lookAt()
		return at, subject, subject
	end
	local aim = basis * shot.lookAt
	return at, if shot.subject then basis * shot.subject else aim, if shot.lookTo then aim:Lerp(basis * shot.lookTo, progress) else aim
end

local function turned(at, subject, degrees)
	return subject + CFrame.Angles(0, math.rad(degrees), 0) * (at - subject)
end

-- Degrees between the subject and the middle of the picture.
local function astray(at, subject, aim)
	return math.deg((aim - at):Angle(subject - at))
end

-- How much of the subject the camera sees, from 0 to 1. A ray from the subject alone is not
-- enough: they may be leaning against the very post that hides them.
local function seen(at, subject)
	local view, count = CFrame.lookAt(at, subject).Rotation, 0
	for _, point in OUTLINE do
		if not Workspace:Raycast(at, subject + view * point - at, walls) then
			count += 1
		end
	end
	return count / #OUTLINE
end

-- How good a place for the camera is, from 0 to 1: how much of the way out to it is free of
-- walls, and less if it ends up in the subject's back, looks past them or sees only a part.
local function worth(at, subject, aim, fov)
	local far = (at - subject).Magnitude
	local hit = Workspace:Raycast(subject, at - subject, walls)
	local free = if hit then hit.Distance / far else 1
	if hit and hit.Distance - MARGIN < math.min(TOO_CLOSE, far) then
		free *= 0.4
	end
	-- From where the camera will really be, just in front of that wall.
	local from = if hit then subject + (at - subject).Unit * math.max(hit.Distance - MARGIN, 0.8) else at
	free *= 0.3 + 0.7 * seen(from, subject)
	return if astray(at, subject, aim) > fov * FRAME then free * 0.88 else free
end

local function bestTurn(shot)
	local best, most = 0, -1
	for _, degrees in TURNS do
		local least = 1
		for _, progress in { 0, 0.5, 1 } do
			local at, subject, aim = place(shot, progress)
			least = math.min(least, worth(turned(at, subject, degrees), subject, aim, mix(shot.fov, progress, 70)))
		end
		if least > 0.92 then
			return degrees
		elseif least > most + 0.05 then
			best, most = degrees, least
		end
	end
	return best
end

-- Turns the camera back towards a subject that would leave the picture. Shots that look at
-- something beyond it do that once a wall has made them come from another side.
local function keepIn(at, subject, aim, fov)
	local off, most = astray(at, subject, aim), fov * FRAME
	if off <= most or off ~= off then
		return aim
	end
	local toSubject, toAim = CFrame.lookAt(at, subject), CFrame.lookAt(at, aim)
	return at + toSubject:Lerp(toAim, most / off).LookVector * 10
end

-- Falling rubble would fill the whole picture. What gets between the camera and the subject
-- is out of sight until the next shot. Without places, brings everything back.
local function clearRubble(from, to)
	if not from then
		for piece, was in cleared do
			piece.LocalTransparencyModifier = was
		end
		table.clear(cleared)
		return
	end
	local long = (to - from).Magnitude - 1.5
	if long < 1 then
		return
	end
	for _, piece in Workspace:GetPartBoundsInBox(CFrame.lookAt(from, to) * CFrame.new(0, 0, -long / 2), vec(LENS, LENS, long), rubble) do
		if not cleared[piece] then
			cleared[piece] = piece.LocalTransparencyModifier
			piece.LocalTransparencyModifier = 1
		end
	end
end

local function film(shot, now)
	local calm = GuiService.ReducedMotionEnabled
	local progress = EASES[shot.ease or "both"](math.clamp((now - shot.start) / (shot.finish - shot.start), 0, 1))
	if calm then
		progress = 0.5 + (progress - 0.5) * 0.25
	end
	if show.shot ~= shot then
		show.shot = shot
		show.turn = if shot.seesThrough then 0 else bestTurn(shot)
		clearRubble()
	end
	local at, subject, aim = place(shot, progress)
	at = turned(at, subject, show.turn)
	local fov = mix(shot.fov, progress, 70)
	if not shot.seesThrough then
		local hit = Workspace:Raycast(subject, at - subject, walls)
		if hit then
			at = subject + (at - subject).Unit * math.max(hit.Distance - MARGIN, 0.8)
		end
		aim = keepIn(at, subject, aim, fov)
	end
	if not show.quiet then
		Bodies.clearView(at, subject)
		if not shot.seesThrough then
			clearRubble(at, subject)
		end
	end
	local roll = if calm then 0 else mix(shot.roll, progress, 0)
	local cframe = CFrame.lookAt(at, aim) * CFrame.Angles(0, 0, math.rad(roll))
	if shot.shake and not calm then
		local beat = now * 13
		cframe *= CFrame.new(math.noise(beat, 1.7) * 0.16 * shot.shake, math.noise(beat, 9.2) * 0.16 * shot.shake, 0)
			* CFrame.Angles(math.noise(beat, 21.4) * 0.05 * shot.shake, math.noise(beat, 33.8) * 0.05 * shot.shake, math.noise(beat, 47.1) * 0.07 * shot.shake)
	end
	return cframe, fov
end

local function shotAt(now)
	local found, latest = nil, -1
	for _, shot in show.shots do
		local from = shot.after or shot.start
		if now >= from and from > latest and not (shot.isBusy and GuiService.ReducedMotionEnabled) then
			found, latest = shot, from
		end
	end
	return found
end

local function tell()
	local isPlaying = Cinema.isPlaying()
	if isPlaying ~= wasPlaying then
		wasPlaying = isPlaying
		if not isPlaying then
			Bodies.clearView()
			clearRubble()
		end
		for _, fn in listeners do
			task.spawn(fn, isPlaying)
		end
	end
end

-- Calls fn(isPlaying) when a sequence takes over the screen, and when it ends.
function Cinema.onChange(fn)
	table.insert(listeners, fn)
end

-- True while shots have the screen. A nudge does not count.
function Cinema.isPlaying()
	return show ~= nil and not show.quiet
end

-- True while the picture is far enough from the normal camera that things
-- placed in front of that camera, like the arms, make no sense.
function Cinema.covers()
	return weight > 0.12 and not isQuiet
end

--[[
	Starts a sequence. on is the CFrame its shots are placed around.
	options: quiet (a small nudge, without bars, that leaves the player in
	control), weight (how far to go from the normal camera, 1 if left out) and
	hint (a line of text on the lower bar).
	Returns the sequence, to stop only this one later. A nudge never interrupts
	real shots.
]]
function Cinema.play(shots, on, options)
	options = options or {}
	if options.quiet and Cinema.isPlaying() then
		return nil
	end
	show = {
		shots = shots, on = on, started = os.clock(), quiet = options.quiet,
		weight = options.weight or 1, enter = options.enter or ENTER, ends = 0,
	}
	for _, shot in shots do
		show.ends = math.max(show.ends, shot.finish)
	end
	isQuiet, most = options.quiet == true, show.weight
	hint.Text = options.hint or ""
	tell()
	return show
end

-- Goes back to the normal camera. With a sequence, only if that one is playing.
function Cinema.stop(sequence)
	if sequence == nil or sequence == show then
		show = nil
		tell()
	end
end

--[[
	Called by CameraFx with the normal camera. Returns what to show, its field
	of view, and how much of it is a shot.
]]
function Cinema.apply(normal, fov, dt)
	if show then
		local now = os.clock() - show.started
		local shot = shotAt(now)
		if now >= show.ends or not shot then
			Cinema.stop()
		else
			local ok, cframe, angle = pcall(film, shot, now)
			if ok and cframe == cframe then
				shown = { cframe = cframe, fov = angle }
			else -- never leave anyone stuck behind a broken shot
				warn("[Cinema] " .. tostring(cframe))
				Cinema.stop()
			end
		end
	end
	if not shown then
		return normal, fov, 0
	end
	if show then
		weight = math.min(weight + dt / show.enter * show.weight, show.weight)
	elseif (shown.cframe.Position - normal.Position).Magnitude > TOO_FAR then
		weight = 0
	else
		weight = math.max(weight - dt / LEAVE * most, 0)
	end
	local eased = EASES.both(math.min(weight / most, 1)) * most
	local size = if isQuiet then 0 else BAR * eased
	for _, bar in bars do
		bar.Size = UDim2.fromScale(1, size)
	end
	hint.TextTransparency = 1 - 0.55 * eased
	if weight <= 0 then
		shown = nil
		hint.Text = ""
		return normal, fov, 0
	end
	return normal:Lerp(shown.cframe, eased), fov + (shown.fov - fov) * eased, eased
end

function Cinema.start()
	walls.FilterType = Enum.RaycastFilterType.Include
	walls.FilterDescendantsInstances = { Workspace.Map, Workspace.Terrain }
	walls.RespectCanCollide = true
	rubble.FilterType = Enum.RaycastFilterType.Include
	rubble.FilterDescendantsInstances = { Workspace:WaitForChild("Debris") }
	local gui = create("ScreenGui", { Name = "Cinema", IgnoreGuiInset = true, ResetOnSpawn = false, DisplayOrder = 8 }, Players.LocalPlayer:WaitForChild("PlayerGui"))
	for edge = 0, 1 do
		bars[edge + 1] = create("Frame", {
			AnchorPoint = Vector2.new(0, edge), Position = UDim2.fromScale(0, edge), Size = UDim2.fromScale(1, 0),
			BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0,
		}, gui)
	end
	hint = create("TextLabel", {
		AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -28, 1, -14), Size = UDim2.fromOffset(300, 20),
		BackgroundTransparency = 1, Font = Enum.Font.BuilderSansMedium, TextSize = 14, TextColor3 = Color3.new(1, 1, 1),
		TextXAlignment = Enum.TextXAlignment.Right, TextTransparency = 1, Text = "",
	}, gui)
end

return Cinema
