--[[
	Wear and tear, so that nothing big looks like one flat colour: slabs of another material,
	cracks, stains and puddles on the ground, and a slightly different shade for each block.

	It is all trim, which blocks nothing and costs next to nothing.
]]

local at, vec, rgb = CFrame.new, Vector3.new, Color3.fromRGB
local SMOOTH = Enum.Material.SmoothPlastic
local BLACK, WHITE = Color3.new(), Color3.new(1, 1, 1)
local UPRIGHT = CFrame.Angles(0, 0, math.pi / 2) -- a rod, standing up
local PLAIN = vec(0.137, 0.171, 0.129) -- how quickly the shade changes along each axis

local Weathering = {}

-- The same colour, a little lighter or darker depending on where it is.
function Weathering.shade(color, position, amount)
	local spot = position * PLAIN
	local change = math.clamp(math.noise(spot.X + 0.37, spot.Y + 0.71, spot.Z + 0.53) * 2, -1, 1) * amount
	return color:Lerp(if change > 0 then WHITE else BLACK, math.abs(change))
end

local function disc(kit, x, y, z, across, color, transparency, material)
	local part = kit.trim("rod", vec(0.05, across, across), at(x, y, z) * UPRIGHT, color, material or SMOOTH)
	part.Transparency = transparency
end

--[[
	Wears down a rectangle of ground around x and z. look has:
		slabs     how many squares of ground are replaced, out of materials
		cell      how wide a square is
		tone      the colour they are made in
		cracks, stains, puddles   how many of each
		wet       the colour of the puddles
	isFree(x, z) can keep a spot as it is.
]]
function Weathering.ground(kit, x, z, wide, deep, look, seed, isFree)
	local random = Random.new(seed)
	local function spot(margin)
		for _ = 1, 8 do
			local spotX, spotZ = x + random:NextNumber(-0.5, 0.5) * (wide - margin), z + random:NextNumber(-0.5, 0.5) * (deep - margin)
			if not isFree or isFree(spotX, spotZ) then
				return spotX, spotZ
			end
		end
		return nil
	end

	local cell, taken = look.cell or 24, {}
	local columns, rows = wide // cell, deep // cell
	for _ = 1, look.slabs or 0 do
		local column, row = random:NextInteger(0, columns - 1), random:NextInteger(0, rows - 1)
		local slabX, slabZ = x + (column + 0.5 - columns / 2) * cell, z + (row + 0.5 - rows / 2) * cell
		local key = column * 1000 + row
		if not taken[key] and (not isFree or isFree(slabX, slabZ)) then
			taken[key] = true
			local change = random:NextNumber(-0.22, 0.14)
			local size = cell - 0.5
			kit.trim("block", vec(size, 0.06, size), at(slabX, 0.02, slabZ), look.tone:Lerp(if change > 0 then WHITE else BLACK, math.abs(change)), look.materials[random:NextInteger(1, #look.materials)])
		end
	end

	for _ = 1, look.cracks or 0 do
		local crackX, crackZ = spot(20)
		if crackX then
			local frame = at(crackX, 0.058, crackZ) * CFrame.Angles(0, random:NextNumber(0, 6), 0)
			for piece = 1, random:NextInteger(3, 5) do
				local long = random:NextNumber(1.6, 4.6)
				kit.trim("block", vec(0.26 - 0.035 * piece, 0.05, long), frame * at(0, 0, -long / 2), look.tone:Lerp(BLACK, 0.72), SMOOTH)
				frame *= at(0, 0, -long * 0.97) * CFrame.Angles(0, random:NextNumber(-0.8, 0.8), 0)
			end
		end
	end
	for index = 1, look.stains or 0 do
		local stainX, stainZ = spot(16)
		if stainX then
			local across = random:NextNumber(3, 9)
			disc(kit, stainX, 0.06 + index * 0.0008, stainZ, across, look.tone:Lerp(BLACK, 0.8), 0.7)
			disc(kit, stainX + across * 0.3, 0.062 + index * 0.0008, stainZ + across * 0.14, across * 0.62, look.tone:Lerp(BLACK, 0.8), 0.64)
		end
	end
	for index = 1, look.puddles or 0 do -- a few round pools that run into each other
		local poolX, poolZ = spot(24)
		if poolX then
			local across = random:NextNumber(5, 10)
			for part = 0, 3 do
				local angle, away = random:NextNumber(0, 6), if part == 0 then 0 else across * random:NextNumber(0.3, 0.52)
				disc(kit, poolX + math.cos(angle) * away, 0.1 + index * 0.0008 + part * 0.0002, poolZ + math.sin(angle) * away, across * (if part == 0 then 1 else random:NextNumber(0.4, 0.7)), look.wet or rgb(34, 40, 50), 0.22, Enum.Material.Glass)
			end
		end
	end
end

return Weathering
