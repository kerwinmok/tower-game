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
local create = require(script.Parent.Create)

local rgb = Color3.fromRGB
local UP = Vector3.yAxis
local MOST = 104 -- tongues at once, on High
local MOST_FLECKS = 44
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

return Tongues
