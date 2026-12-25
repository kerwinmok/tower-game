--[[
	Small pictures for the HUD, drawn from plain frames so they stay sharp at any
	size and take any colour. Each is laid out on a square of 100 by 100.

		line   { x1, y1, x2, y2, thickness }   taper = true fades both ends
		box    { left, top, right, bottom }    round = corner size
		ring   { left, top, right, bottom }    thickness
		gap    like a line, but in the dark colour of what is behind the picture

	fade makes a shape fainter than the rest.
]]

local Ui = require(script.Parent.Ui)
local create = require(script.Parent.Create)

local Icons = {}

local SHAPES = {
	Fists = {
		{ box = { 14, 22, 30, 48 }, round = 6 }, { box = { 33, 18, 49, 48 }, round = 6 },
		{ box = { 52, 18, 68, 48 }, round = 6 }, { box = { 71, 22, 87, 48 }, round = 6 },
		{ box = { 14, 52, 60, 66 }, round = 7 }, { box = { 64, 52, 87, 66 }, round = 4 },
		{ box = { 20, 70, 82, 86 }, round = 6 },
	},
	Katana = {
		{ line = { 37, 63, 92, 8, 9 } }, { line = { 24, 57, 43, 76, 7 } }, { line = { 30, 70, 9, 91, 9 } },
	},
	Dash = {
		{ line = { 10, 22, 34, 51, 9 }, fade = 0.65 }, { line = { 10, 78, 34, 49, 9 }, fade = 0.65 },
		{ line = { 34, 20, 60, 51, 10 }, fade = 0.35 }, { line = { 34, 80, 60, 49, 10 }, fade = 0.35 },
		{ line = { 60, 18, 88, 51, 12 } }, { line = { 60, 82, 88, 49, 12 } },
	},
	Run = {
		{ line = { 64, 5, 31, 53, 12 } }, { line = { 30, 49, 70, 49, 11 } }, { line = { 69, 45, 36, 95, 12 } },
	},
	Slam = {
		{ line = { 50, 4, 50, 56, 13 } }, { line = { 25, 34, 53, 63, 12 } }, { line = { 75, 34, 47, 63, 12 } },
		{ line = { 12, 86, 88, 86, 9 } }, { line = { 10, 60, 23, 74, 6 }, fade = 0.3 }, { line = { 90, 60, 77, 74, 6 }, fade = 0.3 },
	},
	ThousandCuts = {
		{ line = { 2, 26, 98, 66, 6 }, taper = true }, { line = { 10, 88, 90, 10, 7 }, taper = true },
		{ line = { 36, 0, 62, 100, 5 }, taper = true, fade = 0.2 }, { line = { 0, 60, 100, 40, 5 }, taper = true, fade = 0.2 },
		{ line = { 18, 8, 84, 94, 6 }, taper = true },
	},
	WorldEnder = {
		{ ring = { 17, 17, 83, 83, 8 } }, { gap = { 23, 77, 77, 23, 20 } }, { line = { -2, 102, 102, -2, 8 }, taper = true },
	},
	Rings = {
		{ ring = { 31, 9, 69, 47, 9 } }, { ring = { 9, 48, 47, 86, 9 } }, { ring = { 53, 48, 91, 86, 9 } },
	},
	RingBlade = {
		{ line = { 44, 56, 94, 6, 11 } }, { line = { 5, 95, 26, 74, 9 } }, { gap = { 38, 62, 48, 52, 22 } }, { ring = { 18, 42, 58, 82, 8 } }, { line = { 34, 66, 48, 52, 9 } },
	},
	WorldCut = {
		{ line = { -2, 84, 102, 16, 13 }, taper = true }, { line = { 8, 50, 62, 16, 6 }, taper = true, fade = 0.3 }, { line = { 38, 84, 92, 50, 6 }, taper = true, fade = 0.3 },
	},
	RingOrbit = {
		{ ring = { 14, 14, 86, 86, 6 }, fade = 0.35 }, { box = { 38, 38, 62, 62 }, round = 12 },
		{ box = { 39, 2, 61, 24 }, round = 11 }, { box = { 70, 58, 92, 80 }, round = 11 }, { box = { 8, 58, 30, 80 }, round = 11 },
	},
	RingFall = {
		{ line = { 50, 2, 50, 88, 11 } }, { line = { 31, 70, 52, 92, 11 } }, { line = { 69, 70, 48, 92, 11 } },
		{ ring = { 26, 12, 74, 26, 6 }, fade = 0.2 }, { ring = { 16, 38, 84, 54, 6 }, fade = 0.2 },
	},
	Bow = {
		{ line = { 30, 8, 58, 26, 9 } }, { line = { 58, 26, 66, 50, 10 } }, { line = { 66, 50, 58, 74, 10 } }, { line = { 58, 74, 30, 92, 9 } },
		{ line = { 30, 8, 30, 92, 4 }, fade = 0.35 }, { line = { 14, 50, 94, 50, 7 } }, { line = { 82, 38, 95, 50, 7 } }, { line = { 82, 62, 95, 50, 7 } },
	},
	BowVolley = {
		{ line = { 10, 50, 92, 50, 9 } }, { line = { 14, 38, 82, 14, 8 } }, { line = { 14, 62, 82, 86, 8 } },
		{ line = { 78, 38, 92, 50, 8 } }, { line = { 78, 62, 92, 50, 8 } },
	},
	BowRain = {
		{ line = { 24, 8, 24, 58, 8 }, fade = 0.2 }, { line = { 50, 2, 50, 70, 9 } }, { line = { 76, 8, 76, 58, 8 }, fade = 0.2 },
		{ line = { 38, 58, 50, 72, 8 } }, { line = { 62, 58, 50, 72, 8 } }, { ring = { 12, 74, 88, 94, 6 } },
	},
	BowHorizon = {
		{ line = { 0, 50, 100, 50, 12 }, taper = true }, { line = { 70, 26, 96, 50, 10 } }, { line = { 70, 74, 96, 50, 10 } },
		{ ring = { 30, 22, 48, 78, 6 }, fade = 0.2 }, { ring = { 8, 30, 22, 70, 5 }, fade = 0.45 },
	},
	Light = {
		{ line = { 50, 0, 50, 100, 15 }, taper = true }, { line = { 0, 50, 100, 50, 15 }, taper = true },
		{ line = { 22, 22, 78, 78, 8 }, taper = true }, { line = { 78, 22, 22, 78, 8 }, taper = true }, { box = { 37, 37, 63, 63 }, round = 13 },
	},
	Fire = {
		{ line = { 56, 5, 33, 50, 17 } }, { line = { 56, 5, 64, 52, 17 } }, { line = { 83, 34, 73, 66, 13 } }, { line = { 17, 40, 28, 66, 13 } },
		{ box = { 20, 38, 80, 97 }, round = 29 }, { gap = { 52, 60, 41, 78, 13 } }, { gap = { 52, 60, 60, 78, 13 } }, { gap = { 46, 80, 55, 80, 20 } },
	},
	Rock = {
		{ box = { 4, 56, 52, 92 }, round = 9 }, { box = { 57, 48, 96, 92 }, round = 9 }, { box = { 20, 12, 66, 50 }, round = 9 },
		{ gap = { 38, 14, 46, 36, 5 } }, { gap = { 74, 90, 80, 68, 5 } },
	},
	Blast = {
		{ box = { 4, 32, 40, 68 }, round = 18 }, { line = { 50, 50, 98, 50, 14 } },
		{ line = { 44, 26, 82, 6, 10 }, fade = 0.2 }, { line = { 44, 74, 82, 94, 10 }, fade = 0.2 },
	},
	Lock = {
		{ ring = { 32, 14, 68, 60, 9 } }, { box = { 22, 44, 78, 88 }, round = 8 },
	},
}

-- Draws one into the middle of parent. size is in the parent's pixels.
function Icons.draw(name, size, parent)
	local canvas = Ui.frame({
		Name = "Icon", AnchorPoint = Ui.CENTRE, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(size, size), BackgroundTransparency = 1,
	}, parent)
	local parts = {}
	for index, shape in SHAPES[name] do
		local line, area = shape.line or shape.gap, shape.box or shape.ring
		local part = Ui.frame({ ZIndex = index, AnchorPoint = Ui.CENTRE }, canvas)
		if line then
			local across, down = line[3] - line[1], line[4] - line[2]
			part.Position = UDim2.fromScale((line[1] + line[3]) / 200, (line[2] + line[4]) / 200)
			part.Size = UDim2.fromScale(math.sqrt(across ^ 2 + down ^ 2) / 100, line[5] / 100)
			part.Rotation = math.deg(math.atan2(down, across))
			Ui.rounded(part, 1) -- also smooths the edges of a turned frame
			if shape.taper then
				create("UIGradient", { Transparency = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0), NumberSequenceKeypoint.new(0.7, 0), NumberSequenceKeypoint.new(1, 1),
				}) }, part)
			end
		else
			part.Position = UDim2.fromScale((area[1] + area[3]) / 200, (area[2] + area[4]) / 200)
			part.Size = UDim2.fromScale((area[3] - area[1]) / 100, (area[4] - area[2]) / 100)
			create("UICorner", { CornerRadius = if shape.ring then UDim.new(0.5, 0) else UDim.new(0, math.max(shape.round * size / 100, 1)) }, part)
		end
		local stroke
		if shape.ring then
			part.BackgroundTransparency = 1
			stroke = Ui.stroke(part, Ui.WHITE, shape.ring[5] * size / 100)
		elseif shape.gap then
			part.BackgroundColor3 = Ui.DARK
		end
		table.insert(parts, { part = part, stroke = stroke, isGap = shape.gap ~= nil, fade = shape.fade or 0 })
	end
	return { canvas = canvas, parts = parts }
end

function Icons.paint(icon, color, transparency)
	for _, piece in icon.parts do
		local shown = 1 - (1 - piece.fade) * (1 - transparency)
		if piece.stroke then
			piece.stroke.Color, piece.stroke.Transparency = color, shown
		elseif not piece.isGap then
			piece.part.BackgroundColor3, piece.part.BackgroundTransparency = color, shown
		end
	end
end

return Icons
