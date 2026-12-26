--[[
	The places in the Sprawl that nobody can miss: the ship that crashed in the Scar, the
	beacons, and the court at the far end with its six stone rings.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shapes = require(ReplicatedStorage.Shared.Shapes)
local Sprawl = require(ReplicatedStorage.Shared.Sprawl)
local Weathering = require(script.Parent.Parent.Weathering)

local vec, rgb, at = Vector3.new, Color3.fromRGB, CFrame.new
local METAL, NEON, STONE, MARBLE = Enum.Material.Metal, Enum.Material.Neon, Enum.Material.Slate, Enum.Material.Limestone
local UPRIGHT = CFrame.Angles(0, 0, math.pi / 2) -- a rod, standing up

local Landmarks = {}

local function turn(x, y, z)
	return CFrame.Angles(math.rad(x), math.rad(y), math.rad(z))
end

local function trim(folder, shape, size, frame, color, material)
	return Shapes.part(shape, size, { Name = "Trim", CFrame = frame, Color = Weathering.shade(color, frame.Position, 0.12), Material = material, Parent = folder })
end

-- Something you can stand on and hide behind.
local function solid(folder, shape, size, frame, color, material)
	local part = trim(folder, shape, size, frame, color, material)
	part.Name, part.CanCollide, part.CanQuery, part.CastShadow = "Solid", true, true, true
	return part
end

-- A ship that broke in two: ribs, plates and an engine that still smokes.
local function buildWreck(folder, base)
	local hull, dark, burnt, hot = rgb(96, 100, 108), rgb(46, 46, 52), rgb(74, 58, 52), rgb(226, 118, 54)
	local nose = base * at(0, 9, 30) * turn(-9, 0, 14)
	solid(folder, "octo", vec(22, 46, 18), nose * turn(90, 0, 0), hull, METAL)
	solid(folder, "taper", vec(20, 22, 16), nose * at(0, -1, 33) * turn(-90, 0, 0), hull, METAL)
	trim(folder, "octo", vec(23, 5, 19), nose * at(0, 0, 8) * turn(90, 0, 0), dark, METAL)
	trim(folder, "octo", vec(23, 3, 19), nose * at(0, 0, -14) * turn(90, 0, 0), burnt, METAL)
	trim(folder, "block", vec(9, 4, 6), nose * at(0, 6.5, 30) * turn(24, 0, 0), rgb(38, 46, 54), Enum.Material.Glass)
	for side = -1, 1, 2 do
		trim(folder, "block", vec(0.6, 1, 26), nose * at(side * 11.1, 1.5, 2), hot:Lerp(Color3.new(), 0.3), NEON)
		solid(folder, "wedge", vec(3, 14, 30), nose * at(side * 17, -2, -4) * turn(0, 0, side * -64), dark, METAL)
	end
	local tail = base * at(-9, 6, -30) * turn(6, 26, -20)
	solid(folder, "octo", vec(20, 30, 17), tail * turn(90, 0, 0), hull, METAL)
	for index = 0, 3 do -- bare ribs where it tore
		local rib = tail * at(0, 0, 18 + index * 4.4) * turn(0, 0, index * 7)
		for side = -1, 1, 2 do
			trim(folder, "block", vec(1.4, 15 - index, 1.4), rib * at(side * (9 - index * 0.6), 0, 0) * turn(0, 0, side * -9), burnt, METAL)
		end
		trim(folder, "block", vec(17 - index, 1.4, 1.4), rib * at(0, 8 - index * 0.5, 0), burnt, METAL)
	end
	for side = -1, 1, 2 do
		local engine = tail * at(side * 7, 1, -19)
		solid(folder, "octo", vec(9, 12, 9), engine * turn(90, 0, 0), dark, METAL)
		trim(folder, "rod", vec(0.6, 6.4, 6.4), engine * at(0, 0, -6) * turn(0, 90, 0), hot:Lerp(Color3.new(), 0.25), NEON)
	end
	local random = Random.new(8)
	for _ = 1, 26 do -- plates all over the place
		local angle, away = random:NextNumber(0, 6.28), random:NextNumber(26, 66)
		local x, z = base.X + math.cos(angle) * away, base.Z + math.sin(angle) * away
		local size = vec(random:NextNumber(3, 9), random:NextNumber(0.5, 1.4), random:NextNumber(3, 8))
		solid(folder, "block", size, at(x, size.Y * 0.6, z) * CFrame.Angles(random:NextNumber(-0.5, 0.5), angle, random:NextNumber(-0.5, 0.5)), if random:NextNumber() < 0.5 then burnt else hull, METAL)
	end
	local smoke = trim(folder, "block", Vector3.one, tail * at(0, 8, -12), dark, METAL)
	smoke.Name, smoke.Transparency = "WreckSmoke", 1
end

-- A ring of blocks standing upright, with the way through it along Z.
local function ring(folder, frame, radius, thick, pieces, color, light)
	local long = 2 * math.pi * radius / pieces * 1.03
	for index = 1, pieces do
		local spot = frame * CFrame.Angles(0, 0, index / pieces * math.pi * 2) * at(0, radius, 0)
		if spot.Y > -thick then
			solid(folder, "octo", vec(thick, long, thick * 1.2), spot * turn(0, 0, 90), color:Lerp(rgb(120, 118, 112), 0.24 * (index % 2)), MARBLE)
			if light and index % 2 == 0 then
				trim(folder, "block", vec(long * 0.6, 0.3, 0.5), spot * at(0, -thick * 0.52, 0), light, NEON)
			end
		end
	end
end

local function buildCourt(folder)
	local middle = Sprawl.TEMPLE
	local pale, shade, metal = rgb(196, 192, 180), rgb(150, 148, 140), rgb(96, 100, 106)
	local gold = rgb(150, 122, 70)
	-- Six rings over the way up, each a little bigger than the one before.
	for index = 1, 6 do
		local z = 1020 + index * 14
		local radius = 11 + index * 1.1
		ring(folder, at(0, radius * 0.62, z) * turn(0, 0, index * 9), radius, 2.4, 18, pale, gold)
		task.wait()
	end
	-- The court: slabs, and columns around it, some of them broken.
	local floor = solid(folder, "octo", vec(86, 3, 86), at(middle + vec(0, 0.8, 20)), pale:Lerp(shade, 0.5), Enum.Material.Pavement)
	floor.CastShadow = false
	trim(folder, "octo", vec(60, 0.4, 60), at(middle + vec(0, 2.22, 20)) * turn(0, 45, 0), pale, MARBLE)
	trim(folder, "octo", vec(34, 0.4, 34), at(middle + vec(0, 2.4, 20)), metal, Enum.Material.Slate)
	local random = Random.new(6)
	for index = 1, 14 do
		local angle = (index - 0.5) / 14 * math.pi * 2
		local spot = middle + vec(math.sin(angle) * 40, 2.2, 20 + math.cos(angle) * 40)
		if math.abs(spot.X) > 12 or spot.Z > middle.Z + 20 then
			local high = if index % 4 == 1 then random:NextNumber(7, 12) else 26
			solid(folder, "octo", vec(6.4, 2.4, 6.4), at(spot + vec(0, 1.2, 0)), shade, MARBLE)
			solid(folder, "octo", vec(4.2, high, 4.2), at(spot + vec(0, 2 + high / 2, 0)) * CFrame.Angles(0, -angle, 0), pale, MARBLE)
			if high == 26 then
				trim(folder, "taper", vec(7, 3.4, 7), at(spot + vec(0, 29, 0)), shade, MARBLE)
			else -- what fell off it
				solid(folder, "octo", vec(4.2, 11, 4.2), at(spot + vec(math.sin(angle) * 9, 1.6, math.cos(angle) * 9)) * CFrame.Angles(math.rad(84), -angle + 0.6, 0), pale, MARBLE)
			end
		end
	end
	-- The great ring behind it, and the stand in front with a likeness of the six.
	local back = middle + vec(0, 0, 66)
	ring(folder, at(back.X, middle.Y + 17, back.Z), 27, 5, 26, pale, gold)
	solid(folder, "octo", vec(16, 5, 12), at(back + vec(0, 1.8, -14)), shade, MARBLE)
	solid(folder, "octo", vec(8, 4, 6), at(back + vec(0, 6, -14)), metal, STONE)
	for index = 1, 6 do
		local spot = at(back + vec((index - 3.5) * 1.1, 12.4, -14)) * turn(0, 90 + (index - 3.5) * 7, 0)
		local pieces = 12
		for piece = 1, pieces do
			local bit = trim(folder, "octo", vec(0.55, 1.72, 0.8), spot * CFrame.Angles(0, 0, piece / pieces * math.pi * 2) * at(0, 3, 0) * turn(0, 0, 90), rgb(206, 176, 112), METAL)
			bit.Reflectance = 0.06
		end
	end
	trim(folder, "rod", vec(0.3, 7, 7), at(back + vec(0, 8.2, -14)) * UPRIGHT, gold, NEON)
end

local function buildBeacons(folder, beacons)
	for index, beacon in beacons do
		local foot = beacon.at + vec(0, 0.4, 0)
		local color = Sprawl.zones[beacon.zone].color
		local model = Instance.new("Model")
		model.Name = "Beacon" .. index
		solid(model, "octo", vec(8, 1.6, 8), at(foot + vec(0, 0.3, 0)), rgb(70, 74, 84), METAL)
		solid(model, "octo", vec(5, 1.4, 5), at(foot + vec(0, 1.7, 0)) * turn(0, 45, 0), rgb(98, 104, 114), METAL)
		solid(model, "taper", vec(2.2, 9, 2.2), at(foot + vec(0, 6.4, 0)) * turn(180, 0, 0), rgb(70, 74, 84), METAL)
		local lamp = trim(model, "octo", vec(1.5, 2.6, 1.5), at(foot + vec(0, 12.2, 0)), color:Lerp(Color3.new(), 0.3), NEON)
		lamp.Name = "Lamp"
		model.Parent = folder
	end
end

function Landmarks.build(folder, layout)
	buildWreck(folder, layout.wreck)
	buildCourt(folder)
	buildBeacons(folder, layout.beacons)
end

return Landmarks
