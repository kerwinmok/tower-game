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

return Tongues
