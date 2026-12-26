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

return Landmarks
