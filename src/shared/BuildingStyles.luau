--[[
	What the buildings are made of. BuildingStyles.pieces turns a style into a list of
	blocks, measured from the centre of the building's base.

	Most are modules: a frame of four columns, wide bands between the floors, and glass or
	armored panels in between. The options of a style decide what goes on them:
		ribs    fins on every band
		strip   the colour of a line of light under each band
		shut    sides with panels instead of glass (2 right, 3 back, 4 left)
		roof    what stands on top: "Vents", "Mast", "Stack" or "Tank"
		mullions   posts between the panes of a wide window
		balcony    a ledge with a railing in front of every other floor
	A style with its own build function (cargo, racks) skips all that.

	Each floor is four chunks (one per wall, each with a corner column). A crash breaks a
	building between chunks, so fewer chunks means less physics work.
]]

local FLOOR = 12
local COLUMN = 3

local rgb, vec = Color3.fromRGB, Vector3.new
local METAL, PLATE, CONCRETE, GLASS, NEON, MATT = Enum.Material.Metal, Enum.Material.DiamondPlate, Enum.Material.Concrete, Enum.Material.Glass, Enum.Material.Neon, Enum.Material.SmoothPlastic
local CORNERS = { vec(1, 0, 1), vec(1, 0, -1), vec(-1, 0, -1), vec(-1, 0, 1) } -- one for each side

local BuildingStyles = {}

-- Cargo modules stacked on each other, in turns of colour, with their doors to the front.
local function buildCargo(add, style, floors)
	local width, depth = style.width, style.depth
	for floor = 0, floors - 1 do
		local y = floor * FLOOR
		local paint = style.paints[(floor + style.shift) % #style.paints + 1]
		local shade = paint:Lerp(Color3.new(), 0.35)
		for side, corner in CORNERS do
			add(floor, side, vec(1.6, FLOOR, 1.6), vec(corner.X * (width - 1.6) / 2, y + FLOOR / 2, corner.Z * (depth - 1.6) / 2), style.trim, METAL, false, true)
		end
		add(floor, 3, vec(width - 3.2, 1, depth - 1), vec(0, y + 0.5, 0), style.trim, PLATE)
		add(floor, 1, vec(width - 1, 1, depth / 2 - 0.5), vec(0, y + FLOOR - 0.5, depth / 4 - 0.25), paint, METAL)
		add(floor, 3, vec(width - 1, 1, depth / 2 - 0.5), vec(0, y + FLOOR - 0.5, 0.25 - depth / 4), paint, METAL)
		for _, side in { 2, 4 } do
			local x = (if side == 2 then 1 else -1) * (width - 1) / 2
			add(floor, side, vec(0.6, FLOOR - 2, depth - 3.2), vec(x, y + FLOOR / 2, 0), paint, METAL)
			for rib = -1, 1 do
				add(floor, side, vec(0.4, FLOOR - 2.4, 0.9), vec(x + math.sign(x) * 0.45, y + FLOOR / 2, rib * depth / 4), shade, METAL)
			end
		end
		add(floor, 3, vec(width - 3.2, FLOOR - 2, 0.6), vec(0, y + FLOOR / 2, (1 - depth) / 2), paint, METAL)
		for rib = -2, 2 do
			add(floor, 3, vec(0.9, FLOOR - 2.4, 0.4), vec(rib * width / 5.6, y + FLOOR / 2, -depth / 2), shade, METAL)
		end
		for _, sign in { -1, 1 } do -- doors, with their locking bars
			add(floor, 1, vec(width / 2 - 1.8, FLOOR - 2, 0.6), vec(sign * (width / 4 - 0.8), y + FLOOR / 2, (depth - 1) / 2), shade, METAL)
			add(floor, 1, vec(0.35, FLOOR - 2.6, 0.35), vec(sign * 1.6, y + FLOOR / 2, depth / 2), style.trim, METAL)
		end
		add(floor, 1, vec(width * 0.3, 0.5, 0.3), vec(-width * 0.24, y + FLOOR - 2.2, depth / 2 - 0.05), style.strip, NEON)
	end
end

-- A long bank of machines behind glass, with rows of lights.
local function buildRack(add, style, floors)
	local width, depth = style.width, style.depth
	for floor = 0, floors - 1 do
		local y = floor * FLOOR
		for side, corner in CORNERS do
			add(floor, side, vec(2, FLOOR, 2), vec(corner.X * (width - 2) / 2, y + FLOOR / 2, corner.Z * (depth - 2) / 2), style.trim, METAL, false, true)
		end
		add(floor, 3, vec(width - 4, 1.4, depth - 1), vec(0, y + 0.7, 0), style.dark, METAL)
		add(floor, 1, vec(width - 1, 1.6, depth), vec(0, y + FLOOR - 0.8, 0), style.wall, MATT)
		for section = -1, 1 do
			local x = section * (width - 4) / 3
			local wide = (width - 4) / 3 - 0.6
			add(floor, if section < 0 then 4 elseif section > 0 then 2 else 3, vec(wide, FLOOR - 3, depth - 4), vec(x, y + FLOOR / 2 - 0.1, 0), style.dark, METAL)
			for _, face in { -1, 1 } do
				local side = if face > 0 then 1 else 3
				add(floor, side, vec(wide, FLOOR - 3, 0.3), vec(x, y + FLOOR / 2 - 0.1, face * (depth / 2 - 0.5)), style.glass, GLASS, true)
				add(floor, side, vec(wide * 0.8, 0.35, 0.3), vec(x, y + 3.4 + (section + 1) * 1.1, face * (depth / 2 - 1.8)), style.strip, NEON)
				add(floor, side, vec(wide * 0.5, 0.35, 0.3), vec(x - wide * 0.15, y + 8.4 - (section + 1) * 0.8, face * (depth / 2 - 1.8)), style.strip, NEON)
			end
		end
	end
end

BuildingStyles.styles = {
	-- The city: pale armored housing around the Spire.
	Habitat = {
		width = 24, depth = 24, wall = rgb(158, 148, 138), wallMaterial = Enum.Material.Limestone, trim = rgb(74, 78, 88), trimMaterial = METAL,
		glass = rgb(92, 116, 130), strip = rgb(214, 170, 112), ribs = 3, roof = "Vents",
	},
	Command = {
		width = 28, depth = 22, wall = rgb(96, 106, 120), wallMaterial = METAL, trim = rgb(168, 172, 180), trimMaterial = Enum.Material.Slate,
		glass = rgb(66, 94, 122), strip = rgb(140, 178, 206), ribs = 5, roof = "Mast",
	},
	Exchange = {
		width = 30, depth = 24, wall = rgb(172, 148, 122), wallMaterial = Enum.Material.Plaster, trim = rgb(88, 74, 62), trimMaterial = METAL,
		glass = rgb(104, 126, 122), strip = rgb(206, 128, 58), ribs = 2, awning = rgb(122, 58, 46), sign = rgb(214, 132, 62), roof = "Tank",
	},

	-- The Sprawl, where everything is bigger
	Tenement = {
		width = 46, depth = 42, wall = rgb(166, 146, 124), wallMaterial = Enum.Material.Limestone, trim = rgb(86, 78, 74), trimMaterial = CONCRETE,
		glass = rgb(104, 118, 126), strip = rgb(138, 98, 54), ribs = 6, mullions = 3, balcony = true, roof = "Vents", shades = { rgb(178, 128, 98), rgb(148, 146, 138), rgb(190, 168, 132) },
	},
	Market = {
		width = 50, depth = 40, wall = rgb(156, 122, 96), wallMaterial = Enum.Material.Plaster, trim = rgb(78, 70, 66), trimMaterial = METAL,
		glass = rgb(116, 128, 118), strip = rgb(142, 88, 40), ribs = 4, mullions = 4, awning = rgb(126, 62, 48), sign = rgb(164, 98, 46), roof = "Tank", shades = { rgb(128, 134, 118), rgb(172, 144, 104), rgb(118, 122, 134) },
	},
	Works = {
		width = 48, depth = 44, wall = rgb(112, 88, 76), wallMaterial = METAL, trim = rgb(60, 56, 56), trimMaterial = METAL,
		glass = rgb(222, 146, 82), strip = rgb(150, 76, 32), ribs = 5, mullions = 4, shut = { [2] = true, [4] = true }, roof = "Stack", shades = { rgb(96, 92, 92), rgb(126, 96, 72), rgb(88, 78, 78) },
	},
	Silo = {
		width = 42, depth = 40, wall = rgb(126, 116, 108), wallMaterial = CONCRETE, trim = rgb(70, 66, 66), trimMaterial = METAL,
		glass = rgb(150, 126, 100), strip = rgb(140, 88, 44), ribs = 3, mullions = 2, shut = { [3] = true }, roof = "Tank", shades = { rgb(142, 122, 100), rgb(104, 104, 108), rgb(116, 98, 88) },
	},
	Depot = {
		width = 48, depth = 30, build = buildCargo, shift = 0, trim = rgb(62, 60, 64), strip = rgb(146, 90, 44),
		paints = { rgb(126, 82, 60), rgb(98, 104, 112), rgb(142, 122, 88) },
	},
	Husk = {
		width = 46, depth = 42, wall = rgb(92, 82, 78), wallMaterial = CONCRETE, trim = rgb(52, 48, 50), trimMaterial = METAL,
		glass = rgb(50, 46, 48), strip = rgb(58, 34, 28), ribs = 4, mullions = 2, shut = { [4] = true }, roof = "Torn", shades = { rgb(78, 74, 76), rgb(104, 88, 78), rgb(68, 62, 64) },
	},
	Citadel = {
		width = 46, depth = 46, wall = rgb(214, 216, 218), wallMaterial = Enum.Material.Marble, trim = rgb(122, 128, 138), trimMaterial = METAL,
		glass = rgb(96, 122, 142), strip = rgb(138, 124, 92), ribs = 5, mullions = 4, roof = "Mast", shades = { rgb(198, 202, 208), rgb(224, 216, 202), rgb(186, 194, 204) },
	},
	Gallery = {
		width = 50, depth = 44, wall = rgb(202, 198, 190), wallMaterial = Enum.Material.Limestone, trim = rgb(150, 134, 104), trimMaterial = METAL,
		glass = rgb(118, 138, 146), strip = rgb(138, 122, 88), ribs = 5, mullions = 3, balcony = true, roof = "Vents", shades = { rgb(214, 214, 214), rgb(188, 184, 180), rgb(210, 200, 184) },
	},

	-- Floor 4, the forest: what is left of the gardeners' houses
	Overgrown = {
		width = 26, depth = 24, wall = rgb(118, 124, 108), wallMaterial = CONCRETE, trim = rgb(74, 82, 66), trimMaterial = METAL,
		glass = rgb(96, 128, 112), strip = rgb(86, 104, 66), ribs = 3, mullions = 2, shut = { [3] = true }, roof = "Torn", shades = { rgb(104, 118, 92), rgb(134, 130, 112) },
	},

	-- Floor 1, the hangar
	Cargo = {
		width = 26, depth = 14, build = buildCargo, shift = 0, trim = rgb(58, 64, 74), strip = rgb(170, 214, 255),
		paints = { rgb(84, 104, 124), rgb(138, 146, 154), rgb(142, 84, 58) },
	},
	Barracks = {
		width = 26, depth = 22, wall = rgb(74, 88, 106), wallMaterial = METAL, trim = rgb(124, 134, 146), trimMaterial = METAL,
		glass = rgb(150, 200, 235), strip = rgb(170, 214, 255), ribs = 4, shut = { [2] = true, [4] = true }, roof = "Mast",
	},

	-- Floor 2, the foundry
	Smelter = {
		width = 28, depth = 22, wall = rgb(98, 80, 72), wallMaterial = METAL, trim = rgb(58, 52, 52), trimMaterial = METAL,
		glass = rgb(255, 150, 70), strip = rgb(255, 128, 44), ribs = 3, shut = { [3] = true }, roof = "Stack",
	},
	Mill = {
		width = 22, depth = 20, wall = rgb(120, 96, 78), wallMaterial = CONCRETE, trim = rgb(78, 66, 60), trimMaterial = METAL,
		glass = rgb(255, 188, 112), strip = rgb(255, 150, 64), ribs = 2, shut = { [2] = true, [4] = true }, roof = "Tank",
	},

	-- Floor 3, the reactor
	Rack = {
		width = 34, depth = 10, build = buildRack, wall = rgb(206, 216, 218), trim = rgb(150, 166, 172), dark = rgb(38, 48, 54),
		glass = rgb(150, 226, 224), strip = rgb(120, 240, 220),
	},
	Archive = {
		width = 26, depth = 22, wall = rgb(198, 208, 212), wallMaterial = MATT, trim = rgb(94, 112, 120), trimMaterial = METAL,
		glass = rgb(150, 226, 224), strip = rgb(120, 240, 220), ribs = 4, shut = { [3] = true }, roof = "Vents",
	},
}

for name, style in BuildingStyles.styles do
	style.name = name
end

-- A style with another colour of wall, out of the few it has. shade 1 is its usual one.
local shaded = {}

function BuildingStyles.shaded(style, shade)
	local color = style.shades and style.shades[shade - 1]
	if not color then
		return style
	end
	local key = style.name .. shade
	if not shaded[key] then
		shaded[key] = table.clone(style)
		shaded[key].wall = color
	end
	return shaded[key]
end

function BuildingStyles.size(style, floors)
	return vec(style.width, floors * FLOOR, style.depth)
end

local roofs = {}

function roofs.Vents(add, floor, y, width, depth, style)
	add(floor, 3, vec(6, 2.6, 5), vec(-width / 5, y + 1.3, -depth / 6), style.trim, METAL)
	add(floor, 1, vec(4, 1.8, 4), vec(width / 5, y + 0.9, depth / 5), style.trim, METAL)
	add(floor, 1, vec(3, 0.3, 3), vec(width / 5, y + 1.95, depth / 5), rgb(36, 40, 46), PLATE)
end

function roofs.Mast(add, floor, y, width, depth, style)
	add(floor, 3, vec(5, 2, 5), vec(width / 5, y + 1, -depth / 6), style.trim, METAL)
	add(floor, 3, vec(0.7, 9, 0.7), vec(width / 5, y + 6.5, -depth / 6), rgb(60, 64, 72), METAL)
	add(floor, 3, vec(1, 0.6, 1), vec(width / 5, y + 11.2, -depth / 6), style.strip, NEON)
end

function roofs.Stack(add, floor, y, width, depth, style)
	for _, sign in { -1, 1 } do
		add(floor, 3, vec(4, 9, 4), vec(sign * width / 5, y + 4.5, -depth / 5), style.trim, METAL)
		add(floor, 3, vec(4.5, 0.8, 4.5), vec(sign * width / 5, y + 9.2, -depth / 5), style.strip, NEON)
	end
end

-- What is left of the floor above, where the top came off.
function roofs.Torn(add, floor, y, width, depth, style)
	for index, spot in { { -0.42, -0.4, 9 }, { 0.4, -0.42, 6 }, { 0.42, 0.36, 3.5 }, { -0.1, -0.44, 4.5 } } do
		add(floor, if index == 3 then 2 else 3, vec(2.4, spot[3], 2.4), vec(spot[1] * width, y + spot[3] / 2, spot[2] * depth), style.trim, METAL)
	end
	add(floor, 3, vec(width * 0.4, 5, 0.9), vec(-width * 0.2, y + 2.5, -depth * 0.46), style.wall:Lerp(Color3.new(), 0.3), CONCRETE)
end

function roofs.Tank(add, floor, y, width, depth, style)
	add(floor, 3, vec(9, 4, 5), vec(0, y + 2, -depth / 6), style.trim, METAL)
	add(floor, 3, vec(9.4, 0.7, 5.4), vec(0, y + 2, -depth / 6), rgb(48, 50, 56), METAL)
end

function BuildingStyles.pieces(style, floors)
	local width, depth = style.width, style.depth
	local spanX, spanZ = width - COLUMN * 2, depth - COLUMN * 2 -- wall between columns
	local shut = style.shut or {}
	local pieces = {}

	local function add(floor, side, size, offset, color, material, isGlass, isColumn)
		table.insert(pieces, {
			chunk = floor * 4 + side, -- side: 1 front, 2 right, 3 back, 4 left
			size = size,
			offset = offset,
			color = color,
			material = material,
			glass = isGlass or false,
			column = isColumn or false,
		})
	end

	if style.build then
		style.build(add, style, floors)
		return pieces
	end

	local columnX, columnZ = (width - COLUMN) / 2, (depth - COLUMN) / 2
	local glassZ, glassX = (depth - 1) / 2, (width - 1) / 2
	local dark = style.wall:Lerp(Color3.new(), 0.45)

	-- A window, or an armored panel where the style is shut.
	local function fill(floor, side, y, high)
		local isWide = side % 2 == 1
		local at = if side == 1 then vec(0, y, glassZ) elseif side == 2 then vec(glassX, y, 0) elseif side == 3 then vec(0, y, -glassZ) else vec(-glassX, y, 0)
		if shut[side] then
			add(floor, side, if isWide then vec(spanX, high, 0.8) else vec(0.8, high, spanZ), at, dark, METAL)
			for _, share in { -0.25, 0.25 } do
				add(floor, side, if isWide then vec(1, high, 1.4) else vec(1.4, high, 1), at + (if isWide then vec(share * spanX, 0, 0) else vec(0, 0, share * spanZ)), style.trim, METAL)
			end
		else
			add(floor, side, if isWide then vec(spanX, high, 0.4) else vec(0.4, high, spanZ), at, style.glass, GLASS, true)
			for index = 1, style.mullions or 0 do
				local share = index / (style.mullions + 1) - 0.5
				add(floor, side, if isWide then vec(0.7, high, 1) else vec(1, high, 0.7), at + (if isWide then vec(share * spanX, 0, 0) else vec(0, 0, share * spanZ)), style.trim, METAL)
			end
		end
	end

	for floor = 0, floors - 1 do
		local y = floor * FLOOR
		local isTop = floor == floors - 1
		for side, corner in CORNERS do
			add(floor, side, vec(COLUMN, FLOOR, COLUMN), vec(corner.X * columnX, y + FLOOR / 2, corner.Z * columnZ), style.trim, style.trimMaterial, false, true)
		end

		-- The band covers the join between two floors, or the roof edge.
		local bandHeight = if isTop then 4.5 else 6
		local bandY = y + 9 + bandHeight / 2
		add(floor, 1, vec(spanX, bandHeight, COLUMN), vec(0, bandY, columnZ), style.wall, style.wallMaterial)
		add(floor, 3, vec(spanX, bandHeight, COLUMN), vec(0, bandY, -columnZ), style.wall, style.wallMaterial)
		add(floor, 2, vec(1, bandHeight, spanZ), vec(glassX, bandY, 0), style.wall, style.wallMaterial)
		add(floor, 4, vec(1, bandHeight, spanZ), vec(-glassX, bandY, 0), style.wall, style.wallMaterial)
		for rib = 1, style.ribs do
			local x = ((rib - 0.5) / style.ribs - 0.5) * spanX
			add(floor, 1, vec(0.8, bandHeight + 0.6, 0.6), vec(x, bandY, depth / 2 + 0.3), style.trim, METAL)
			add(floor, 3, vec(0.8, bandHeight + 0.6, 0.6), vec(x, bandY, -depth / 2 - 0.3), style.trim, METAL)
		end
		add(floor, 1, vec(spanX, 0.35, 0.5), vec(0, y + 9.3, depth / 2 + 0.2), style.strip, NEON)
		add(floor, 3, vec(spanX, 0.35, 0.5), vec(0, y + 9.3, -depth / 2 - 0.2), style.strip, NEON)

		-- Two slab halves, inside the walls so loose chunks do not overlap.
		local slab = vec(width - 2, 1, spanZ / 2)
		add(floor, 1, slab, vec(0, y + 11.5, spanZ / 4), rgb(112, 116, 122), PLATE)
		add(floor, 3, slab, vec(0, y + 11.5, -spanZ / 4), rgb(112, 116, 122), PLATE)

		for side = 2, 4 do
			fill(floor, side, y + 6, 6)
		end
		if floor > 0 then
			fill(floor, 1, y + 6, 6)
			if style.balcony and floor % 2 == 1 then
				add(floor, 1, vec(spanX * 0.62, 0.6, 3.4), vec(0, y + 2.6, depth / 2 + 1.7), style.trim, CONCRETE)
				add(floor, 1, vec(spanX * 0.62, 2.4, 0.3), vec(0, y + 4.1, depth / 2 + 3.2), dark, METAL)
			end
		else
			-- Ground floor: low walls, and a doorway in the front.
			add(floor, 3, vec(spanX, 3, 1), vec(0, 1.5, -glassZ), style.wall, style.wallMaterial)
			add(floor, 2, vec(1, 3, spanZ), vec(glassX, 1.5, 0), style.wall, style.wallMaterial)
			add(floor, 4, vec(1, 3, spanZ), vec(-glassX, 1.5, 0), style.wall, style.wallMaterial)
			local panel = (spanX - 6) / 2
			for _, sign in { -1, 1 } do
				local x = sign * (3 + panel / 2)
				add(floor, 1, vec(panel, 3, 1), vec(x, 1.5, glassZ), style.wall, style.wallMaterial)
				add(floor, 1, vec(panel, 6, 0.4), vec(x, 6, glassZ), style.glass, GLASS, true)
			end
		end
	end

	roofs[style.roof](add, floors - 1, floors * FLOOR, width, depth, style)
	if style.awning then
		add(0, 1, vec(spanX, 0.6, 5), vec(0, 8.9, depth / 2 + 2.5), style.awning, METAL)
	end
	if style.sign then
		add(0, 1, vec(spanX * 0.5, 1.6, 0.5), vec(0, 12.2, depth / 2 + 0.8), style.sign, NEON)
	end
	return pieces
end

return BuildingStyles
