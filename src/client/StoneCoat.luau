-- Plates and splinters of stone around a forearm, for as long as Rock has reinforced it.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Elements = require(ReplicatedStorage.Shared.Elements)
local Shapes = require(ReplicatedStorage.Shared.Shapes)
local create = require(script.Parent.Create)

local vec, rgb = Vector3.new, Color3.fromRGB
local ROCK = Elements.list.Rock

-- Laid out around an arm of 1 by 2 by 1, with the fist at the bottom: plates with a crack of
-- light in them, and splinters that point back up the arm.
local CHUNKS = {
	{ shape = "octo", at = vec(0.4, -0.42, 0), size = vec(0.36, 1.15, 0.95), turn = vec(0, 0, -6) },
	{ shape = "octo", at = vec(-0.4, -0.42, 0), size = vec(0.36, 1.15, 0.95), turn = vec(0, 0, 6) },
	{ shape = "octo", at = vec(0, -0.94, 0), size = vec(1.06, 0.36, 1.06), turn = vec(0, 0, 0), isGlass = true },
	{ shape = "octo", at = vec(0, -0.4, 0.44), size = vec(0.8, 1, 0.3), turn = vec(5, 0, 0), isGlass = true },
	{ shape = "spike", at = vec(0.5, 0.2, 0.22), size = vec(0.4, 1.05, 0.46), turn = vec(10, 0, -26) },
	{ shape = "spike", at = vec(-0.5, 0.14, 0.26), size = vec(0.38, 0.9, 0.44), turn = vec(12, 0, 28) },
	{ shape = "spike", at = vec(0.02, 0.26, 0.56), size = vec(0.44, 1.15, 0.4), turn = vec(24, 0, 0), isGlass = true },
	{ shape = "block", at = vec(0.4, -0.44, 0), size = vec(0.385, 0.8, 0.07), turn = vec(24, 0, -6), glows = true },
	{ shape = "block", at = vec(-0.4, -0.4, 0.04), size = vec(0.385, 0.7, 0.07), turn = vec(-30, 0, 6), glows = true },
}

local StoneCoat = {}
StoneCoat.__index = StoneCoat

-- scale is how big the arm is, compared with the one above.
function StoneCoat.new(parent, anchored, scale)
	local coat = setmetatable({ pieces = {} }, StoneCoat)
	for _, chunk in CHUNKS do
		local part = Shapes.part(chunk.shape, chunk.size * scale, {
			Name = "Stone", Anchored = anchored, Massless = true, CastShadow = not anchored and not chunk.glows,
			Material = if chunk.glows then Enum.Material.Neon elseif chunk.isGlass then Enum.Material.SmoothPlastic else Enum.Material.Basalt,
			Color = if chunk.glows then ROCK.neon elseif chunk.isGlass then rgb(26, 23, 29) else rgb(64, 57, 58), Reflectance = if chunk.isGlass then 0.03 else 0,
			Parent = parent,
		})
		coat.pieces[part] = CFrame.new(chunk.at * scale) * CFrame.Angles(math.rad(chunk.turn.X), math.rad(chunk.turn.Y), math.rad(chunk.turn.Z))
	end
	return coat
end

function StoneCoat:weldTo(limb)
	for part, offset in self.pieces do
		part.CFrame = limb.CFrame * offset
		create("Weld", { Part0 = limb, Part1 = part, C0 = offset }, part)
	end
end

function StoneCoat:place(frame)
	for part, offset in self.pieces do
		part.CFrame = frame * offset
	end
end

function StoneCoat:destroy()
	for part in self.pieces do
		part:Destroy()
	end
end

return StoneCoat
