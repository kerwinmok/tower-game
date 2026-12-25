-- Chunks of stone around a forearm, for as long as Rock has reinforced it.

local Elements = require(game:GetService("ReplicatedStorage").Shared.Elements)
local create = require(script.Parent.Create)

local vec = Vector3.new
local ROCK = Elements.list.Rock

-- Laid out around an arm of 1 by 2 by 1, with the fist at the bottom.
local CHUNKS = {
	{ at = vec(0.34, -0.42, 0.1), size = vec(0.55, 0.85, 0.8), turn = vec(8, 14, -7) },
	{ at = vec(-0.34, -0.5, -0.06), size = vec(0.52, 0.8, 0.86), turn = vec(-10, -9, 8) },
	{ at = vec(0.04, -0.36, 0.42), size = vec(0.86, 0.62, 0.42), turn = vec(12, 5, 10) },
	{ at = vec(-0.03, -0.66, -0.4), size = vec(0.8, 0.6, 0.46), turn = vec(-9, 8, -12) },
	{ at = vec(0.05, 0.06, 0), size = vec(1.06, 0.26, 1.04), turn = vec(5, 22, 4), glows = true },
}

local StoneCoat = {}
StoneCoat.__index = StoneCoat

-- scale is how big the arm is, compared with the one above.
function StoneCoat.new(parent, anchored, scale)
	local coat = setmetatable({ pieces = {} }, StoneCoat)
	for index, chunk in CHUNKS do
		local part = create("Part", {
			Name = "Stone", Anchored = anchored, CanCollide = false, CanQuery = false, CanTouch = false, Massless = true, CastShadow = not anchored,
			Material = if chunk.glows then Enum.Material.Neon else Enum.Material.Slate,
			Color = if chunk.glows then ROCK.neon else ROCK.dark:Lerp(ROCK.color, 0.16 + index * 0.05),
			Size = chunk.size * scale,
		}, parent)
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
