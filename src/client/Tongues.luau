--[[
	Tongues of flame, drawn flat like a cartoon: three solid colours with hard edges between
	them, red around orange around yellow, and a tip that hooks over like a claw.

	Tongues.lick makes one that dies out by itself. Tongues.burn keeps something burning:
	it hands out new ones for as long as it is Enabled. Tongues.fleck is a loose sliver of
	flame that flies off.
]]

local Workspace = game:GetService("Workspace")

local Frames = require(script.Parent.Frames)
local Glow = require(script.Parent.Glow)
local Pool = require(script.Parent.Pool)
local Quality = require(script.Parent.Quality)
local Sight = require(script.Parent.Sight)
local create = require(script.Parent.Create)

local rgb = Color3.fromRGB
local UP = Vector3.yAxis
local MOST = 72 -- tongues at once, on High
local MOST_FLECKS = 28
local FAR, GONE = 80, 220 -- studs; from FAR on they have no core, and past GONE there are none
local DRAG = 0.045 -- how far a tip trails behind, for each stud a second its base moves
local HELD = 6 -- studs from the camera within which something is in the player's own hands
local MAX_DRAG = 1.2 -- and the most, as a share of its length
local APART = 0.12 -- how far one colour is drawn in front of the last, as a share of the length

-- Every red is drawn behind every orange, and that behind every yellow, so that tongues
-- next to each other run together into one flame with clean bands of colour.
--
-- From the outside in. wide and long are shares of the whole tongue.
local LAYERS = {
	{ wide = 1, long = 1, base = rgb(240, 76, 24), tip = rgb(222, 42, 18), brightness = 1.15 },
	{ wide = 0.7, long = 0.79, base = rgb(255, 156, 38), tip = rgb(255, 118, 28), brightness = 1.25 },
	{ wide = 0.4, long = 0.55, base = rgb(255, 238, 158), tip = rgb(255, 204, 76), brightness = 1.45 },
}
local FLECKS = { rgb(240, 76, 24), rgb(255, 132, 32), rgb(255, 176, 54) }

local Tongues = {}

local holder = create("Part", { Name = "Tongues", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Transparency = 1, Size = Vector3.one }, Glow.folder)

local pool = Pool.new(MOST, function()
	local base = create("Attachment", {}, holder)
	local tongue = { base = base, tips = {}, beams = {}, heels = {}, roots = {} }
	for index, look in LAYERS do
		local function strip(from, to, more)
			local beam = create("Beam", {
				Attachment0 = from, Attachment1 = to, FaceCamera = false, Segments = 9, Width0 = 0, Width1 = 0, LightInfluence = 0,
				LightEmission = 0, Brightness = look.brightness, Transparency = NumberSequence.new(0), Enabled = false,
			}, holder)
			for name, value in more do
				beam[name] = value
			end
			return beam
		end
		tongue.tips[index], tongue.heels[index] = create("Attachment", {}, holder), create("Attachment", {}, holder)
		tongue.beams[index] = strip(base, tongue.tips[index], { Color = ColorSequence.new(look.base, look.tip) })
		-- The point at the other end of one that hangs in the air.
		tongue.roots[index] = strip(tongue.heels[index], base, { Color = ColorSequence.new(look.base), Segments = 1 })
	end
	return tongue
end)

-- Two halves that are widest where they meet, so it comes to a point at both ends.
local fleckPool = Pool.new(MOST_FLECKS, function()
	local fleck = { ends = { create("Attachment", {}, holder), create("Attachment", {}, holder), create("Attachment", {}, holder) }, halves = {} }
	for half = 1, 2 do
		fleck.halves[half] = create("Beam", {
			Attachment0 = fleck.ends[half], Attachment1 = fleck.ends[half + 1], FaceCamera = false, Segments = 9, Width0 = 0, Width1 = 0,
			LightInfluence = 0, LightEmission = 0, Brightness = 1.3, Transparency = NumberSequence.new(0), Enabled = false,
		}, holder)
	end
	return fleck
end)

local alive = {}
local flecks = {}
local burners = {}
local eyes = Vector3.zero -- where the camera is this frame

local function between(range)
	return range[1] + (range[2] - range[1]) * math.random()
end

-- Two directions at right angles to a way and to each other. The first lies flat in the
-- picture, so that a hook to that side can be seen.
local function sides(way, position)
	local side = way:Cross(Workspace.CurrentCamera.CFrame.Position - position)
	if side.Magnitude < 0.1 then
		side = way:Cross(if math.abs(way.Y) > 0.95 then Vector3.xAxis else UP)
	end
	side = side.Unit
	return side, side:Cross(way)
end

--[[
	How an attachment has to be turned for a strip that leaves it along tangent to lie flat in
	the picture. FaceCamera does nearly the same, but cuts the ends off at an angle, and then
	two strips that meet do not fit together.
]]
local function facing(position, tangent)
	tangent = tangent.Unit
	local across = tangent:Cross(eyes - position)
	if across.Magnitude < 1e-3 then
		across = tangent:Cross(if math.abs(tangent.Y) > 0.95 then Vector3.xAxis else UP)
	end
	return CFrame.fromMatrix(position, tangent, across.Unit)
end
Tongues.facing = facing

local function born(position, way, long, wide, seconds, drift, isLoose)
	local distance = (Workspace.CurrentCamera.CFrame.Position - position).Magnitude
	if distance > GONE or #alive >= MOST * Quality.now.particles then
		return nil
	end
	local tongue = pool:take()
	if not tongue then
		return nil
	end
	local near = math.clamp(distance / (long * 3.4), 0.16, 1) -- one right in front of the eyes would hide everything
	long, wide = long * near, wide * near
	tongue.position, tongue.way, tongue.long, tongue.wide = position, way.Unit, long, wide
	tongue.seconds, tongue.drift, tongue.began, tongue.seed = seconds, drift or Vector3.zero, os.clock(), math.random() * 100
	tongue.side, tongue.up = sides(tongue.way, position)
	tongue.hook = (0.4 + math.random() * 0.8) * (if math.random() < 0.5 then -1 else 1)
	tongue.burner, tongue.spot, tongue.isLoose = nil, nil, isLoose
	for index, beam in tongue.beams do
		beam.Enabled = index < 3 or distance < FAR
		beam.Width0 = 0
		beam.ZOffset = (index - 2) * long * APART
		tongue.roots[index].Enabled, tongue.roots[index].Width1, tongue.roots[index].ZOffset = isLoose and beam.Enabled, 0, beam.ZOffset
	end
	table.insert(alive, tongue)
	return tongue
end

--[[
	One tongue from a point, along way. It lives for so many seconds, and its base moves
	with drift, in studs a second.
]]
function Tongues.lick(position, way, long, wide, seconds, drift)
	born(position, way, long, wide, seconds, drift, true)
end

--[[
	Something that burns. info has:
		count             how many tongues at once
		long, wide        how big they are: { from, to } in studs
		seconds           how long one lives: { from, to }
		part, spot()      each starts at a random point of this part's space...
		position()        ...or anywhere in the world, if there is no part
		way()             where they point; up if left out, or whatever spot() returns after it
		isLoose           whether they come to a point at the bottom too, or are cut off there
		flecks            how likely each is to throw off a loose sliver, from 0 to 1
	Returns it. Set Enabled to false to let it die down, or give it to Tongues.stop.
]]
function Tongues.burn(info)
	info.Enabled, info.now, info.wait, info.velocity, info.last = if info.Enabled == nil then true else info.Enabled, info.now or 0, 0, Vector3.zero, nil
	if info.part and not info.isWatched then
		info.isWatched = true
		info.part.Destroying:Once(function()
			Tongues.stop(info)
		end)
	end
	burners[info] = true
	return info
end

function Tongues.stop(burner)
	burner.Enabled = false
	burners[burner] = nil
end

local function feed(burner, dt)
	local part = burner.part
	if part then
		if not part:IsDescendantOf(Workspace) then
			return
		end
		-- What is held in first person flies along with the camera, so only its swing counts.
		local camera = Workspace.CurrentCamera.CFrame.Position
		local position = if part.Anchored and (part.Position - camera).Magnitude < HELD then part.Position - camera else part.Position
		if burner.last and dt > 0 then
			burner.velocity = burner.velocity:Lerp((position - burner.last) / dt, math.min(dt * 14, 1))
		end
		burner.last = position
		if part.LocalTransparencyModifier > 0.9 or not Sight.sees(part.Position, part.Size.Magnitude + burner.long[2] * 2) then
			return
		end
	end
	burner.wait -= dt
	if not burner.Enabled or burner.wait > 0 or burner.now >= burner.count * math.max(Quality.now.particles, 0.4) then
		return
	end
	burner.wait = between(burner.seconds) / burner.count
	local spot, way
	if part then
		spot, way = burner.spot()
	end
	local position = if part then part.CFrame * spot else burner.position()
	way = way or (if burner.way then burner.way() else UP)
	local tongue = born(position, way, between(burner.long), between(burner.wide), between(burner.seconds), nil, burner.isLoose)
	if burner.flecks and math.random() < burner.flecks then
		local long = between(burner.long)
		Tongues.fleck(position + way.Unit * long * 0.8, way.Unit * long * 4, long * 0.34, 0.45)
	end
	if tongue then
		tongue.burner, tongue.spot = burner, spot
		burner.now += 1
	end
end

local function finish(index)
	local tongue = alive[index]
	alive[index] = alive[#alive]
	alive[#alive] = nil
	for index, beam in tongue.beams do
		beam.Enabled, tongue.roots[index].Enabled = false, false
	end
	if tongue.burner then
		tongue.burner.now -= 1
	end
	pool:give(tongue)
end

local function draw(tongue, now)
	if not Sight.sees(tongue.spot and tongue.burner.part.Position or tongue.position, tongue.long * 2 + 4) then
		return
	end
	local life = (now - tongue.began) / tongue.seconds
	local burner = tongue.burner
	local position, trailing = tongue.position + tongue.drift * (now - tongue.began), Vector3.zero
	if tongue.spot then
		position = burner.part.CFrame * tongue.spot
		local most = tongue.long * MAX_DRAG
		trailing = -burner.velocity * DRAG
		trailing = if trailing.Magnitude > most then trailing.Unit * most else trailing
	end
	local rise = 1 - (1 - math.min(life / 0.32, 1)) ^ 2
	local fade = math.max((life - 0.45) / 0.55, 0)
	local long = tongue.long * (0.25 + 0.75 * rise) * (1 - 0.4 * fade)
	local wide = tongue.wide * rise * (1 - fade) ^ 0.75
	local way, seed = tongue.way, tongue.seed
	local sway = tongue.side * math.noise(now * 2.6, seed) * 0.8 + tongue.up * math.noise(now * 2.6, seed + 40) * 0.5
	local hook = tongue.side * tongue.hook
	position += way * tongue.long * 0.6 * fade * fade -- it breaks off and floats up
	-- One curve for the whole tongue, by its four points. The colours inside follow it for a
	-- part of the way, so that they stay in the middle.
	local leaves = (way - hook * 0.75 - sway * 0.5).Unit
	local tip = position + way * long + hook * long * 0.2 + (sway * long + trailing) * (0.45 + 0.55 * life)
	local second = position + leaves * long * 0.52
	local third = tip - (way * 0.5 + hook * 1.35 + sway + trailing / tongue.long).Unit * long * 0.44
	tongue.base.WorldCFrame = facing(position, leaves)
	for index, look in LAYERS do
		local beam, share = tongue.beams[index], look.long
		if beam.Enabled then
			local first, middle = position:Lerp(second, share), second:Lerp(third, share)
			local before = first:Lerp(middle, share)
			local finish = before:Lerp(middle:Lerp(third:Lerp(tip, share), share), share)
			local arrives = finish - before
			tongue.tips[index].WorldCFrame = facing(finish, if arrives.Magnitude > 1e-3 then arrives else way)
			beam.CurveSize0, beam.CurveSize1 = long * 0.52 * share, arrives.Magnitude
			beam.Width0 = wide * look.wide
			if tongue.isLoose then
				tongue.heels[index].WorldCFrame = tongue.base.WorldCFrame.Rotation + position - leaves * wide * look.wide * 0.9
				tongue.roots[index].Width1 = beam.Width0
			end
		end
	end
end

-- A loose sliver, bent like a new moon, that flies off, slows down and shrinks to nothing.
function Tongues.fleck(position, velocity, long, seconds)
	if #flecks >= MOST_FLECKS * Quality.now.particles or velocity.Magnitude < 0.1 or (Workspace.CurrentCamera.CFrame.Position - position).Magnitude > GONE / 2 then
		return
	end
	local fleck = fleckPool:take()
	if not fleck then
		return
	end
	fleck.position, fleck.velocity, fleck.long, fleck.seconds, fleck.began = position, velocity, long, seconds, os.clock()
	fleck.bend = (0.3 + math.random() * 0.45) * (if math.random() < 0.5 then -1 else 1)
	fleck.color = ColorSequence.new(FLECKS[math.random(#FLECKS)])
	for _, half in fleck.halves do
		half.Color, half.Enabled = fleck.color, true
	end
	table.insert(flecks, fleck)
end

local function drawFleck(fleck, now)
	local age = now - fleck.began
	local life = age / fleck.seconds
	local slowed = math.exp(-3 * age)
	local position = fleck.position + fleck.velocity * (1 - slowed) / 3 + UP * 5 * age * age
	local way = (fleck.velocity * slowed + UP * 10 * age).Unit
	local side = sides(way, position)
	local long = fleck.long * math.min(life / 0.12, 1) * (1 - life ^ 3)
	local bend = side * fleck.bend
	fleck.ends[1].WorldCFrame = facing(position - way * long / 2, way + bend * 1.7)
	fleck.ends[2].WorldCFrame = facing(position + bend * long * 0.4, way)
	fleck.ends[3].WorldCFrame = facing(position + way * long / 2, way - bend * 1.7)
	for _, half in fleck.halves do
		half.CurveSize0, half.CurveSize1 = long * 0.2, long * 0.2
	end
	fleck.halves[1].Width1, fleck.halves[2].Width0 = long * 0.3, long * 0.3
end

function Tongues.start()
	-- After everything that moves, so that flames stay on what they burn.
	Frames.always(function(dt)
		eyes = Workspace.CurrentCamera.CFrame.Position
		for burner in burners do
			feed(burner, dt)
		end
		local now = os.clock()
		for index = #alive, 1, -1 do
			local tongue = alive[index]
			local burner = tongue.burner
			local isLost = burner and burner.part and (not burner.part:IsDescendantOf(Workspace) or burner.part.LocalTransparencyModifier > 0.9)
			if isLost or now - tongue.began >= tongue.seconds then
				finish(index)
			else
				draw(tongue, now)
			end
		end
		for index = #flecks, 1, -1 do
			local fleck = flecks[index]
			if now - fleck.began < fleck.seconds then
				drawFleck(fleck, now)
			else
				flecks[index] = flecks[#flecks]
				flecks[#flecks] = nil
				for _, half in fleck.halves do
					half.Enabled = false
				end
				fleckPool:give(fleck)
			end
		end
	end)
end

return Tongues
