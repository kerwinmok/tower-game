-- How hard things are to break. Walls break one block at a time: hp is per cubic
-- stud, and armor is the least damage that does anything at all. Each area
-- multiplies both by its own scale.

local BLOCK = 6 -- roughly how big a block is, in studs

local BY_MATERIAL = {
	[Enum.Material.Glass] = { hp = 0.12, armor = 0 },
	[Enum.Material.Fabric] = { hp = 0.12, armor = 0 },
	[Enum.Material.Neon] = { hp = 0.2, armor = 0 },
	[Enum.Material.WoodPlanks] = { hp = 0.3, armor = 0 },
	[Enum.Material.Wood] = { hp = 0.3, armor = 0 },
	[Enum.Material.Sandstone] = { hp = 0.38, armor = 3 },
	[Enum.Material.Brick] = { hp = 0.42, armor = 4 },
	[Enum.Material.Concrete] = { hp = 0.8, armor = 7 },
	[Enum.Material.Limestone] = { hp = 0.8, armor = 7 },
	[Enum.Material.Slate] = { hp = 0.8, armor = 7 },
	[Enum.Material.Plaster] = { hp = 0.8, armor = 7 },
	[Enum.Material.Metal] = { hp = 1.1, armor = 8 },
}
local DEFAULT = { hp = 0.5, armor = 5 }

local Toughness = {}

-- How many blocks a part is divided into along each axis.
function Toughness.grid(part)
	if not part:IsA("Part") or part:GetAttribute("HitPoints") then
		return Vector3.one -- cut to an odd shape, or meant to break in one go
	end
	local size = part.Size
	return Vector3.new(
		math.max(math.round(size.X / BLOCK), 1),
		math.max(math.round(size.Y / BLOCK), 1),
		math.max(math.round(size.Z / BLOCK), 1)
	)
end

-- Hit points and armor of one block of a part. Some parts have their own.
function Toughness.of(part, scale)
	local ownHp = part:GetAttribute("HitPoints")
	if ownHp then
		return ownHp, part:GetAttribute("Armor") or 0
	end
	local kind = BY_MATERIAL[part.Material] or DEFAULT
	local size, grid = part.ExtentsSize, Toughness.grid(part)
	local volume = size.X * size.Y * size.Z / (grid.X * grid.Y * grid.Z)
	return math.max(kind.hp * volume, 4) * scale, kind.armor * scale
end

return Toughness
