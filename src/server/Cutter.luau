-- Splits a set of parts along a plane. Only parts the plane passes through are
-- actually cut; the rest are just sorted onto one side.

local GeometryService = game:GetService("GeometryService")

local CutPlane = require(game:GetService("ReplicatedStorage").Shared.CutPlane)

local HALF_SPACE = 200 -- bigger than any building
local SLIVER = 0.08
local CUT_FACE_COLOR = Color3.fromRGB(205, 196, 184)

local OPTIONS = {
	CollisionFidelity = Enum.CollisionFidelity.Hull, -- every block is convex, so this is exact
	RenderFidelity = Enum.RenderFidelity.Precise,
	SplitApart = false,
}

local Cutter = {}

-- A huge block with one face on the plane, used to cut away one side.
local function halfSpace(centre, normal, side)
	local block = Instance.new("Part")
	block.Size = Vector3.one * HALF_SPACE
	local across = normal:Cross(Vector3.xAxis)
	across = if across.Magnitude > 1e-3 then across.Unit else Vector3.zAxis
	block.CFrame = CFrame.fromMatrix(centre, across, normal) * CFrame.new(0, side * HALF_SPACE / 2, 0)
	block.Color = CUT_FACE_COLOR -- becomes the colour of the fresh cut
	return block
end

local function subtract(part, block)
	local results = GeometryService:SubtractAsync(part, { block }, OPTIONS)
	local piece = results[1]
	if not piece then
		return nil
	end
	local size = piece.ExtentsSize
	if math.min(size.X, size.Y, size.Z) < SLIVER then
		piece:Destroy()
		return nil
	end
	piece.Name = part.Name
	piece:SetAttribute("Chunk", part:GetAttribute("Chunk"))
	piece:SetAttribute("Seam", true)
	return piece
end

-- Returns the parts above and below the plane. New pieces have no parent yet;
-- the replaced originals are returned third, for the caller to swap out.
function Cutter.cut(parts, point, normal)
	local above, below, crossed = {}, {}, {}
	local centre = Vector3.zero
	for _, part in parts do
		centre += part.ExtentsCFrame.Position / #parts
		local side = CutPlane.sideOf(part, point, normal)
		table.insert(if side == 1 then above elseif side == -1 then below else crossed, part)
	end
	if #crossed == 0 then
		return above, below, crossed
	end

	-- Slide the reference point along the plane to sit beside the building.
	centre -= normal * (centre - point):Dot(normal)
	local upperHalf, lowerHalf = halfSpace(centre, normal, 1), halfSpace(centre, normal, -1)

	local waiting = #crossed
	local replaced = {}
	for _, part in crossed do
		task.spawn(function()
			local ok, top, bottom = pcall(function()
				return subtract(part, lowerHalf), subtract(part, upperHalf)
			end)
			if ok and (top or bottom) then
				if top then
					table.insert(above, top)
				end
				if bottom then
					table.insert(below, bottom)
				end
				table.insert(replaced, part)
			else
				-- Keep the block whole rather than lose it.
				local isAbove = (part.ExtentsCFrame.Position - point):Dot(normal) > 0
				table.insert(if isAbove then above else below, part)
				if not ok then
					warn("Could not cut a block: " .. tostring(top))
				end
			end
			waiting -= 1
		end)
	end
	while waiting > 0 do
		task.wait()
	end

	upperHalf:Destroy()
	lowerHalf:Destroy()
	return above, below, replaced
end

return Cutter
