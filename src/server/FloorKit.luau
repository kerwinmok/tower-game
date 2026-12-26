--[[
	The trim kit every floor is put together from: ribbed pillars, grated floors, skylights,
	catwalks, ramps and glowing conduits, all in the colours of the floor.

	Only what you can stand on or hide behind is solid. Everything else is trim: it casts no
	shadow, blocks nothing and is skipped by every ray, so it costs next to nothing.

	Positions are measured from the middle of the floor, on the ground. kit.raised(y) is the
	same kit for something that stands higher up, kit.perches the posts of marksmen, and
	kit.barriers the unseen walls, which are kept somewhere else and have to be cleared away.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shapes = require(ReplicatedStorage.Shared.Shapes)
local Buildings = require(script.Parent.Buildings)
local Weathering = require(script.Parent.Weathering)

local at, vec = CFrame.new, Vector3.new
local METAL, PLATE, NEON, GLASS = Enum.Material.Metal, Enum.Material.DiamondPlate, Enum.Material.Neon, Enum.Material.Glass
local PAINT = Enum.Material.SmoothPlastic
local BLACK, WHITE = Color3.new(), Color3.new(1, 1, 1)
local DECK = 0.9 -- how thick a walkway is
local WORN = 0.13 -- how far shades may be apart
local DIMMED = 0.3 -- how much darker than its colour a lamp is, since the bloom adds to it
local BAY, ROW = 54, 46 -- about how wide and how high a panel of a wall is
local OPENS = 2.4 -- seconds a gate or a bridge takes
local SHUT, OPEN = Color3.fromRGB(214, 74, 56), Color3.fromRGB(122, 214, 142)

local FloorKit = {}

-- info has the colours wall and glow, and a skin: what the ground, the walls and everything
-- painted are made of.
function FloorKit.new(folder, origin, info, height, shared)
	local base = CFrame.new(origin)
	local paint = if info.skin then info.skin.paint else PAINT
	local dark, darker = info.wall:Lerp(BLACK, 0.36), info.wall:Lerp(BLACK, 0.58)
	shared = shared or { perches = {}, barriers = {} }
	local kit = { perches = shared.perches, barriers = shared.barriers, dark = dark, darker = darker, glowColor = info.glow:Lerp(BLACK, DIMMED), info = info, folder = folder, origin = origin, height = height }

	function kit.raised(y)
		return FloorKit.new(folder, origin + vec(0, y, 0), info, height - y, shared)
	end

	local function worn(color, material, offset)
		return if material == NEON then color else Weathering.shade(color, offset.Position, WORN)
	end

	-- Something solid. material and color fall back to dark paint.
	function kit.solid(size, offset, color, material)
		return Buildings.newPart("Solid", size, base * offset, worn(color or dark, material, offset), material or paint, folder)
	end

	function kit.trim(shape, size, offset, color, material)
		return Shapes.part(shape, size, { Name = "Trim", CFrame = base * offset, Color = worn(color or dark, material, offset), Material = material or paint, Parent = folder })
	end

	function kit.glow(size, offset, color)
		return kit.trim("block", size, offset, (color or info.glow):Lerp(BLACK, DIMMED), NEON)
	end

	-- Something unseen, for lights and beams to hang on.
	function kit.holder(offset)
		local holder = kit.trim("block", Vector3.one, at(offset))
		holder.Transparency = 1
		return holder
	end

	function kit.light(offset, range, brightness, color)
		local holder = kit.holder(offset)
		local light = Instance.new("PointLight")
		light.Color, light.Range, light.Brightness, light.Parent = color or info.glow, range, brightness, holder
	end

	-- A lamp under the ceiling that lights the ground below it.
	function kit.lamp(offset, range, brightness, color)
		local light = Instance.new("SpotLight")
		light.Face, light.Angle, light.Range, light.Brightness = Enum.NormalId.Bottom, 110, range, brightness
		light.Color, light.Parent = color or info.glow, kit.holder(offset)
	end

	-- Wears down a piece of ground, as much for its size as the whole floor would be.
	function kit.wear(x, z, wide, deep, seed, isFree)
		local look, share = table.clone(info.skin.wear), wide * deep / 432 ^ 2 * 1.3
		for _, name in { "slabs", "cracks", "stains", "puddles" } do
			look[name] = math.ceil((look[name] or 0) * share)
		end
		look.cell = math.min(24, wide / 3, deep / 3)
		Weathering.ground(kit, x, z, wide, deep, look, seed, isFree)
	end

	-- A slab of ground with nothing around it, its top at the height of the kit.
	function kit.deck(x, z, wide, deep, thick, seed)
		kit.solid(vec(wide, thick, deep), at(x, -thick / 2, z), info.ground, info.skin.ground)
		for side = -1, 1, 2 do
			for _, edge in { { vec(1.6, 1.2, deep), vec(side * (wide / 2 - 0.4), -0.45, 0) }, { vec(wide, 1.2, 1.6), vec(0, -0.45, side * (deep / 2 - 0.4)) } } do
				kit.trim("block", edge[1], at(vec(x, 0, z) + edge[2]), darker, METAL)
				kit.glow(edge[1] * vec(1, 0.2, 1) + vec(0.3, 0, 0.3), at(vec(x, -1.6, z) + edge[2]))
			end
		end
		kit.wear(x, z, wide - 4, deep - 4, seed or 1)
	end

	--[[
		A wall of the hall. face stands in the middle of its foot, with the room on its +Z side.
	]]
	function kit.wall(face, wide, high)
		local wall = Buildings.newPart("Wall", vec(wide, high, 4), base * face * at(0, high / 2, -2), info.wall, info.skin.wall, folder)
		wall.CastShadow = false
		kit.solid(vec(wide, 9, 3), face * at(0, 4.5, 1.5)).CastShadow = false
		kit.glow(vec(wide, 0.5, 0.3), face * at(0, 9.4, 2.6))
		local bays, rows = math.max(math.round(wide / BAY), 1), math.max(math.round((high - 14) / ROW), 1)
		local across, tall = wide / bays, (high - 14) / rows
		for bay = 1, bays do
			local x = (bay - 0.5) * across - wide / 2
			for row = 1, rows do
				kit.trim("block", vec(across - 16, tall - 8, 0.8), face * at(x, 14 + (row - 0.5) * tall, 0.4), dark, if (bay + row) % 2 == 0 then info.skin.wall else nil)
			end
			if bay > 1 then
				local rib = face * at((bay - 1) * across - wide / 2, 0, 0)
				kit.trim("block", vec(6, 44, 5), rib * at(0, 22, 2.5), darker)
				kit.trim("block", vec(4, high, 3.4), rib * at(0, high / 2, 1.7), darker)
				kit.glow(vec(0.5, 26, 0.3), rib * at(0, 26, 5.1))
			end
		end
		for row = 1, rows - 1 do
			kit.trim("rod", vec(wide, 3, 3), face * at(0, 14 + row * tall, 2), darker)
		end
		return wall
	end

	-- A wall nobody can see. group lets some things through (see Mobs).
	function kit.barrier(size, offset, group)
		local wall = Buildings.addBarrier(size, base * offset, group)
		table.insert(shared.barriers, wall)
		return wall
	end

	-- Moves parts that belong together, and clears them away afterwards if they are done with.
	local function slide(parts, way, isDone)
		for _, part in parts do
			local move = TweenService:Create(part, TweenInfo.new(OPENS, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), { CFrame = part.CFrame + way })
			if isDone then
				move.Completed:Once(function()
					part:Destroy()
				end)
			end
			move:Play()
		end
	end

	--[[
		A blast door in a frame. place is the middle of its foot, and the way through is along Z.
		Returns what opens it: the door sinks into the ground and its lamps turn green.
	]]
	function kit.gate(place, wide, high)
		local lamps, door = {}, {}
		for side = -1, 1, 2 do
			kit.solid(vec(5, high + 5, 9), place * at(side * (wide / 2 + 2.5), (high + 5) / 2, 0), dark, METAL)
			kit.trim("block", vec(6.4, 3, 10.4), place * at(side * (wide / 2 + 2.5), 1.5, 0), darker)
			for face = -1, 1, 2 do
				table.insert(lamps, kit.trim("block", vec(0.8, high - 3, 0.4), place * at(side * (wide / 2 + 1.4), high / 2, face * 4.6), SHUT, NEON))
			end
		end
		kit.solid(vec(wide + 10, 5, 8), place * at(0, high + 2.5, 0), darker, METAL)
		for face = -1, 1, 2 do
			table.insert(lamps, kit.trim("block", vec(wide * 0.5, 0.9, 0.4), place * at(0, high + 2.5, face * 4.2), SHUT, NEON))
		end
		table.insert(door, kit.solid(vec(wide, high, 3), place * at(0, high / 2, 0), info.wall, METAL))
		for index = 1, 3 do
			table.insert(door, kit.trim("block", vec(wide, 1.6, 4), place * at(0, high * (index - 0.5) / 3, 0), darker))
		end
		for side = -1, 1, 2 do
			table.insert(door, kit.trim("block", vec(2, high, 4.2), place * at(side * wide / 4, high / 2, 0), dark))
		end
		return function()
			slide(door, vec(0, -high - 3, 0), true)
			for _, lamp in lamps do
				lamp.Color = OPEN
			end
		end
	end

	--[[
		A bridge from one edge to another, its top at the height of the points. Returns what
		slides it out, unless it isOut from the start.
	]]
	function kit.bridge(from, to, width, isOut)
		local along = to - from
		local long = along.Magnitude + 3
		local frame = CFrame.lookAlong((from + to) / 2, along.Unit)
		local parts = { kit.solid(vec(width, 1.6, long), frame * at(0, -0.8, 0), dark, PLATE) }
		for side = -1, 1, 2 do
			local edge = frame * at(side * width / 2, 0, 0)
			table.insert(parts, kit.solid(vec(1, 2.4, long), edge * at(0, -0.4, 0), darker, METAL))
			table.insert(parts, kit.glow(vec(0.3, 0.3, long), edge * at(side * 0.5, -0.4, 0)))
			table.insert(parts, kit.trim("block", vec(1.6, 1.4, long), frame * at(side * width / 4, -2, 0), darker, METAL))
		end
		if isOut then
			return nil
		end
		local back = along.Unit * -(long + 2) - vec(0, 3.4, 0) -- it waits inside the slab it comes from
		for _, part in parts do
			part.CFrame += back
		end
		return function()
			slide(parts, -back)
		end
	end

	-- A square column with fins on its corners, collars, and a line of light on each side.
	function kit.pillar(x, z, wide, high)
		high = high or height
		local middle = at(x, high / 2, z)
		kit.solid(vec(wide, high, wide), middle, info.wall, METAL)
		kit.solid(vec(wide + 3, 5, wide + 3), at(x, 2.5, z), dark)
		for side = 0, 3 do
			local turned = middle * CFrame.Angles(0, side * math.pi / 2, 0)
			kit.trim("block", vec(1.4, high, 1.4), turned * at(wide / 2, 0, wide / 2), darker)
			kit.glow(vec(0.5, 22, 0.3), turned * at(0, 18 - high / 2, wide / 2 + 0.1))
		end
		for _, y in { 7, 32, high - 12 } do
			kit.trim("octo", vec(wide + 3.4, 2, wide + 3.4), at(x, y, z), dark)
		end
		kit.block(x, z, wide)
	end

	-- A sunken-looking grate in the ground, lit from below when isLit.
	function kit.grate(x, z, width, depth, isLit)
		kit.trim("block", vec(width, 0.1, depth), at(x, 0.05, z), darker, PLATE)
		for side = -1, 1, 2 do
			kit.trim("block", vec(0.8, 0.3, depth), at(x + side * width / 2, 0.1, z), dark)
			kit.trim("block", vec(width, 0.3, 0.8), at(x, 0.1, z + side * depth / 2), dark)
		end
		if isLit then
			local isWide = width > depth
			for line = -1, 1 do
				local offset = line * (if isWide then depth else width) / 3.4
				kit.glow(if isWide then vec(width - 3, 0.1, 0.35) else vec(0.35, 0.1, depth - 3), at(x + (if isWide then 0 else offset), 0.08, z + (if isWide then offset else 0)))
			end
		end
	end

	-- A long window in the ceiling, with light falling through it.
	function kit.skylight(x, z, width, depth, color)
		color = color or info.glow:Lerp(WHITE, 0.6)
		kit.glow(vec(width, 0.5, depth), at(x, height - 0.6, z), color)
		for side = -1, 1, 2 do
			kit.trim("block", vec(3, 5, depth + 6), at(x + side * (width / 2 + 1.5), height - 2.5, z), darker)
			kit.trim("block", vec(width + 6, 5, 3), at(x, height - 2.5, z + side * (depth / 2 + 1.5)), darker)
		end
		for bar = -1, 1 do
			kit.trim("block", vec(width, 2, 1.2), at(x, height - 1.6, z + bar * depth / 3.4), darker)
		end
		local holder = kit.trim("block", Vector3.one, at(x, height - 2, z))
		holder.Transparency = 1
		local top, bottom = Instance.new("Attachment"), Instance.new("Attachment")
		top.Parent, bottom.Parent = holder, holder
		bottom.Position = vec(0, -height * 0.8, 0)
		local pool = Instance.new("SpotLight") -- and a bright patch on the ground
		pool.Face, pool.Angle, pool.Range, pool.Brightness, pool.Color, pool.Shadows = Enum.NormalId.Bottom, 46, 120, 5, color, true
		pool.Parent = holder
		local shaft = Instance.new("Beam")
		shaft.Attachment0, shaft.Attachment1 = top, bottom
		shaft.Width0, shaft.Width1 = math.min(width, depth) * 0.9, math.min(width, depth) * 1.5
		shaft.FaceCamera, shaft.Segments, shaft.LightEmission, shaft.LightInfluence = true, 1, 0.7, 0
		shaft.Color = ColorSequence.new(color)
		shaft.Transparency = NumberSequence.new(0.78, 1)
		shaft.Parent = holder
	end

	-- A walkway between two points at the height of its deck. It hangs from the ceiling when
	-- hangs is set, and stands on posts otherwise.
	function kit.catwalk(from, to, width, hangs)
		local along = to - from
		local long = along.Magnitude
		local frame = CFrame.lookAlong((from + to) / 2, along.Unit)
		kit.solid(vec(width, DECK, long), frame * at(0, -DECK / 2, 0), dark, PLATE)
		for side = -1, 1, 2 do
			local edge = frame * at(side * width / 2, 0, 0)
			kit.trim("block", vec(0.5, 1.6, long), edge * at(0, -0.6, 0), darker)
			kit.trim("block", vec(0.25, 0.25, long), edge * at(0, 3.2, 0), darker)
			kit.glow(vec(0.16, 0.2, long), edge * at(side * 0.3, -0.6, 0))
		end
		local posts = math.max(math.round(long / 26), 1)
		for index = 0, posts do
			local spot = frame * at(0, 0, (index / posts - 0.5) * (long - 2))
			for side = -1, 1, 2 do
				kit.trim("block", vec(0.3, 3.2, 0.3), spot * at(side * width / 2, 1.6, 0), darker)
				if not hangs then
					kit.trim("block", vec(0.7, from.Y, 0.7), spot * at(side * (width / 2 - 0.4), -from.Y / 2, 0), darker)
				end
			end
		end
		if hangs then
			kit.trim("block", vec(1.2, height - from.Y, 1.2), frame * at(width / 2 - 0.4, (height - from.Y) / 2, 0), darker)
		end
	end

	-- A slope from the ground up to a walkway.
	function kit.ramp(bottom, top, width)
		local along = top - bottom
		local frame = CFrame.lookAt((bottom + top) / 2, top)
		local long = along.Magnitude + 1
		kit.solid(vec(width, DECK, long), frame * at(0, -DECK / 2, 0), dark, PLATE)
		for side = -1, 1, 2 do
			kit.trim("block", vec(0.5, 1.6, long), frame * at(side * width / 2, -0.5, 0), darker)
			kit.glow(vec(0.16, 0.2, long), frame * at(side * (width / 2 + 0.3), -0.4, 0))
		end
		for share = 0, 1, 0.25 do
			local spot = bottom:Lerp(top, share)
			kit.block(spot.X, spot.Z, width * 0.8)
		end
	end

	-- A glowing cable that runs along the ground, or anywhere else, from point to point.
	function kit.conduit(points, width)
		for index = 1, #points - 1 do
			local from, to = points[index], points[index + 1]
			local frame = CFrame.lookAt((from + to) / 2, to)
			local long = (to - from).Magnitude + width
			kit.trim("block", vec(width * 3, 0.16, long), frame * at(0, 0.02, 0), darker)
			kit.glow(vec(width, 0.24, long), frame * at(0, 0.02, 0))
		end
	end

	-- A thin ring painted on the ground. It is drawn, so it is round and sharp at any size.
	function kit.ring(x, z, radius, color)
		local sheet = kit.trim("block", vec(radius * 2 + 4, 0.1, radius * 2 + 4), at(x, 0.09, z))
		sheet.Transparency = 1
		local gui = Instance.new("SurfaceGui")
		gui.Face, gui.LightInfluence, gui.Brightness, gui.MaxDistance = Enum.NormalId.Top, 0, 1.6, 400
		gui.SizingMode, gui.PixelsPerStud = Enum.SurfaceGuiSizingMode.PixelsPerStud, 5
		local disc, corner, line = Instance.new("Frame"), Instance.new("UICorner"), Instance.new("UIStroke")
		disc.AnchorPoint, disc.Position = Vector2.one / 2, UDim2.fromScale(0.5, 0.5)
		disc.Size, disc.BackgroundTransparency = UDim2.fromOffset(radius * 10, radius * 10), 1
		corner.CornerRadius = UDim.new(0.5, 0)
		line.Color, line.Thickness = color or info.glow, 4
		corner.Parent, line.Parent, disc.Parent, gui.Parent = disc, disc, gui, sheet
	end

	-- An upright cylinder.
	function kit.drum(x, y, z, across, high, color, material, isSolid)
		local offset = at(x, y, z) * CFrame.Angles(0, 0, math.pi / 2)
		if isSolid then
			local part = kit.solid(vec(high, across, across), offset, color, material)
			part.Shape = Enum.PartType.Cylinder
			return part
		end
		return kit.trim("rod", vec(high, across, across), offset, color, material)
	end

	-- A window that cannot be broken.
	function kit.pane(size, offset, color)
		local part = kit.trim("block", size, offset, color, GLASS)
		part.Transparency = 0.4
		return part
	end

	function kit.perch(x, y, z)
		table.insert(kit.perches, { position = origin + vec(x, y, z) })
	end

	return kit
end

return FloorKit
