--[[
	What the buildings are made of. BuildingStyles.pieces turns a style into a
	list of blocks, measured from the centre of the building's base. Styles with
	their own build function (stalls, train carriages) skip the usual layout.

	Each floor is four chunks (one per wall, each with a corner column). A crash
	breaks a building between chunks, so fewer chunks means less physics work.
]]

local FLOOR = 12
local COLUMN = 3

local rgb = Color3.fromRGB

local BuildingStyles = {}

-- A market stall: four posts, a counter and a cloth roof.
local function buildStall(add, style)
	local wood, planks = Enum.Material.Wood, Enum.Material.WoodPlanks
	for side, corner in { Vector3.new(1, 0, 1), Vector3.new(1, 0, -1), Vector3.new(-1, 0, -1), Vector3.new(-1, 0, 1) } do
		add(0, side, Vector3.new(0.9, 9, 0.9), Vector3.new(corner.X * 6.5, 4.5, corner.Z * 4.5), rgb(112, 78, 50), wood, false, true)
	end
	add(0, 1, Vector3.new(12, 3.2, 2), Vector3.new(0, 1.6, 4), rgb(150, 104, 66), planks)
	add(0, 3, Vector3.new(12, 6, 0.8), Vector3.new(0, 3, -4.5), rgb(130, 90, 58), planks)
	for index = 1, 3 do
		add(0, if index == 2 then 1 else index, Vector3.new(2, 1.5, 1.5), Vector3.new((index - 2) * 3.6, 3.95, 4), style.goods[index], planks)
	end
	for index = 0, 3 do -- striped roof
		local color = if index % 2 == 0 then style.cloth else rgb(238, 230, 214)
		add(0, index + 1, Vector3.new(4, 0.7, 12), Vector3.new((index - 1.5) * 4, 9.35, 0), color, Enum.Material.Fabric)
	end
end

-- A train carriage, in three sections along its length.
local function buildCarriage(add, style)
	local metal, glass = Enum.Material.Metal, Enum.Material.Glass
	for section = -1, 1 do
		local floor = section + 1 -- only used to give each section its own chunks
		local x = section * 15
		add(floor, 3, Vector3.new(15, 1.4, 10), Vector3.new(x, 1.7, 0), rgb(70, 74, 82), metal)
		add(floor, 1, Vector3.new(15, 3.4, 0.7), Vector3.new(x, 4.1, 4.65), style.wall, metal)
		add(floor, 3, Vector3.new(15, 3.4, 0.7), Vector3.new(x, 4.1, -4.65), style.wall, metal)
		add(floor, 1, Vector3.new(13, 3.2, 0.3), Vector3.new(x, 7.4, 4.65), style.glass, glass, true)
		add(floor, 3, Vector3.new(13, 3.2, 0.3), Vector3.new(x, 7.4, -4.65), style.glass, glass, true)
		add(floor, 2, Vector3.new(15, 1, 10), Vector3.new(x, 9.5, 0), style.trim, metal)
		add(floor, 4, Vector3.new(9, 0.8, 2.6), Vector3.new(x, 0.6, 0), rgb(40, 42, 48), metal)
	end
	for side, corner in { Vector3.new(1, 0, 1), Vector3.new(1, 0, -1), Vector3.new(-1, 0, -1), Vector3.new(-1, 0, 1) } do
		add(0, side, Vector3.new(1, 3.2, 0.9), Vector3.new(corner.X * 22, 7.4, corner.Z * 4.5), style.trim, metal, false, true)
	end
	for _, x in { -22.25, 22.25 } do
		add(if x < 0 then 0 else 2, 4, Vector3.new(0.6, 3.4, 8.6), Vector3.new(x, 4.1, 0), style.wall, metal)
	end
end

BuildingStyles.styles = {
	Apartment = {
		width = 24, depth = 24,
		wall = rgb(168, 92, 74), wallMaterial = Enum.Material.Brick,
		trim = rgb(214, 204, 188), trimMaterial = Enum.Material.Concrete,
		glass = rgb(150, 190, 210),
	},
	Office = {
		width = 28, depth = 22,
		wall = rgb(92, 104, 120), wallMaterial = Enum.Material.Concrete,
		trim = rgb(198, 202, 208), trimMaterial = Enum.Material.Concrete,
		glass = rgb(110, 170, 220),
	},
	Shop = {
		width = 30, depth = 24,
		wall = rgb(224, 190, 130), wallMaterial = Enum.Material.Sandstone,
		trim = rgb(120, 84, 60), trimMaterial = Enum.Material.WoodPlanks,
		glass = rgb(180, 210, 200),
		awning = rgb(200, 60, 60), sign = rgb(255, 196, 80),
	},
	Tenement = {
		width = 22, depth = 20,
		wall = rgb(104, 62, 58), wallMaterial = Enum.Material.Brick,
		trim = rgb(92, 90, 96), trimMaterial = Enum.Material.Concrete,
		glass = rgb(255, 214, 140),
		awning = rgb(70, 60, 110),
	},
	Teahouse = {
		width = 28, depth = 22,
		wall = rgb(196, 84, 62), wallMaterial = Enum.Material.WoodPlanks,
		trim = rgb(74, 48, 40), trimMaterial = Enum.Material.Sandstone,
		glass = rgb(255, 226, 160),
		awning = rgb(230, 170, 70), sign = rgb(255, 120, 90),
	},
	Depot = {
		width = 30, depth = 22,
		wall = rgb(86, 110, 112), wallMaterial = Enum.Material.Concrete,
		trim = rgb(210, 160, 60), trimMaterial = Enum.Material.Concrete,
		glass = rgb(150, 220, 220),
		sign = rgb(120, 230, 210),
	},
	RedStall = {
		width = 14, depth = 10, height = 10, deck = 8.8, build = buildStall,
		cloth = rgb(206, 62, 58), goods = { rgb(240, 150, 60), rgb(120, 180, 80), rgb(230, 210, 90) },
	},
	BlueStall = {
		width = 14, depth = 10, height = 10, deck = 8.8, build = buildStall,
		cloth = rgb(56, 110, 190), goods = { rgb(200, 90, 110), rgb(240, 230, 200), rgb(130, 90, 170) },
	},
	Carriage = {
		width = 46, depth = 10, height = 10, deck = 8.8, build = buildCarriage,
		wall = rgb(180, 60, 54), trim = rgb(214, 216, 220), glass = rgb(150, 210, 230),
	},
}

for name, style in BuildingStyles.styles do
	style.name = name
end

function BuildingStyles.size(style, floors)
	return Vector3.new(style.width, style.height or floors * FLOOR, style.depth)
end

function BuildingStyles.pieces(style, floors)
	local width, depth = style.width, style.depth
	local spanX, spanZ = width - COLUMN * 2, depth - COLUMN * 2 -- wall between columns
	local concrete = Enum.Material.Concrete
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
		style.build(add, style)
		return pieces
	end

	for floor = 0, floors - 1 do
		local y = floor * FLOOR
		local isTop = floor == floors - 1

		local columnX, columnZ = (width - COLUMN) / 2, (depth - COLUMN) / 2
		for side, corner in { Vector3.new(1, 0, 1), Vector3.new(1, 0, -1), Vector3.new(-1, 0, -1), Vector3.new(-1, 0, 1) } do
			add(floor, side, Vector3.new(COLUMN, FLOOR, COLUMN), Vector3.new(corner.X * columnX, y + FLOOR / 2, corner.Z * columnZ), style.trim, style.trimMaterial, false, true)
		end

		-- The band covers the join between two floors, or the roof edge.
		local bandHeight = if isTop then 4.5 else 6
		local bandY = y + 9 + bandHeight / 2
		add(floor, 1, Vector3.new(spanX, bandHeight, COLUMN), Vector3.new(0, bandY, columnZ), style.wall, style.wallMaterial)
		add(floor, 3, Vector3.new(spanX, bandHeight, COLUMN), Vector3.new(0, bandY, -columnZ), style.wall, style.wallMaterial)
		add(floor, 2, Vector3.new(1, bandHeight, spanZ), Vector3.new((width - 1) / 2, bandY, 0), style.wall, style.wallMaterial)
		add(floor, 4, Vector3.new(1, bandHeight, spanZ), Vector3.new((1 - width) / 2, bandY, 0), style.wall, style.wallMaterial)

		-- Two slab halves, inside the walls so loose chunks do not overlap.
		local slab = Vector3.new(width - 2, 1, spanZ / 2)
		add(floor, 1, slab, Vector3.new(0, y + 11.5, spanZ / 4), rgb(150, 150, 150), concrete)
		add(floor, 3, slab, Vector3.new(0, y + 11.5, -spanZ / 4), rgb(150, 150, 150), concrete)

		local glassZ, glassX = (depth - 1) / 2, (width - 1) / 2
		add(floor, 3, Vector3.new(spanX, 6, 0.4), Vector3.new(0, y + 6, -glassZ), style.glass, Enum.Material.Glass, true)
		add(floor, 2, Vector3.new(0.4, 6, spanZ), Vector3.new(glassX, y + 6, 0), style.glass, Enum.Material.Glass, true)
		add(floor, 4, Vector3.new(0.4, 6, spanZ), Vector3.new(-glassX, y + 6, 0), style.glass, Enum.Material.Glass, true)

		if floor > 0 then
			add(floor, 1, Vector3.new(spanX, 6, 0.4), Vector3.new(0, y + 6, glassZ), style.glass, Enum.Material.Glass, true)
		else
			-- Ground floor: low walls, and a doorway in the front.
			add(floor, 3, Vector3.new(spanX, 3, 1), Vector3.new(0, 1.5, -glassZ), style.wall, style.wallMaterial)
			add(floor, 2, Vector3.new(1, 3, spanZ), Vector3.new(glassX, 1.5, 0), style.wall, style.wallMaterial)
			add(floor, 4, Vector3.new(1, 3, spanZ), Vector3.new(-glassX, 1.5, 0), style.wall, style.wallMaterial)
			local panel = (spanX - 6) / 2
			for _, sign in { -1, 1 } do
				local x = sign * (3 + panel / 2)
				add(floor, 1, Vector3.new(panel, 3, 1), Vector3.new(x, 1.5, glassZ), style.wall, style.wallMaterial)
				add(floor, 1, Vector3.new(panel, 6, 0.4), Vector3.new(x, 6, glassZ), style.glass, Enum.Material.Glass, true)
			end
		end
	end

	local roof = floors * FLOOR
	add(floors - 1, 3, Vector3.new(6, 3, 4), Vector3.new(-width / 5, roof + 1.5, -depth / 6), rgb(170, 175, 180), Enum.Material.Metal)

	if style.awning then
		add(0, 1, Vector3.new(spanX, 0.6, 5), Vector3.new(0, 9.4, depth / 2 + 2.5), style.awning, Enum.Material.Fabric)
	end
	if style.sign then
		add(0, 1, Vector3.new(spanX * 0.6, 2.4, 0.5), Vector3.new(0, 11.4, depth / 2 + 0.25), style.sign, Enum.Material.Neon)
	end

	return pieces
end

return BuildingStyles
