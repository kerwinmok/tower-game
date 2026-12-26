--[[
	Floor 2: the Foundry. Islands of slag and iron in a lake of molten metal, with a round
	trip between them: over the slag yard in the south, under the presses in the east, along
	the casting line in the north, and back to the middle, where the great crucible hangs.

	The bridges to the next islands come out once a section is done. Players who fall in are
	thrown back to the nearest island; enemies sink. See Hangar for what a plan has.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BuildingStyles = require(ReplicatedStorage.Shared.BuildingStyles)
local Floors = require(ReplicatedStorage.Shared.Floors)
local Devices = require(script.Parent.Parent.Devices)

local styles = BuildingStyles.styles
local at, vec, rgb = CFrame.new, Vector3.new, Color3.fromRGB
local METAL, NEON, CONCRETE = Enum.Material.Metal, Enum.Material.Neon, Enum.Material.Concrete
local BASALT = Enum.Material.Basalt

local HALF, HIGH = Floors.SIZE / 2, 130
local LAVA = -10 -- how high the metal stands
local THICK = 18 -- of an island
local WAY = 16 -- how wide a bridge is
local MOLTEN, HOT = rgb(206, 84, 24), rgb(236, 132, 48)
local HAZARD = rgb(214, 164, 70)

local function turn(x, y, z)
	return CFrame.Angles(math.rad(x), math.rad(y or 0), math.rad(z or 0))
end

local function facing(x, z, wayX, wayZ)
	return CFrame.lookAlong(vec(x, 0, z), vec(wayX, 0, wayZ))
end

local Foundry = {
	starts = { facing(-176, 146, 1, 0), facing(120, 142, 1, -0.4), facing(140, -100, -0.4, -1), facing(-40, 0, 1, 0) },
	back = at(-188, 0, 146) * turn(0, 90),
	exit = at(46, 0, 0) * turn(0, -90),
	arena = vec(14, 0, 0),
	seal = { place = at(-78, 0, 0) * turn(0, 90), wide = 26, high = 24 },
	spots = {
		{ vec(-124, 0, 158), vec(-92, 0, 146), vec(-84, 0, 176), vec(-128, 0, 116), vec(-16, 0, 150), vec(14, 0, 132), vec(34, 0, 156), vec(12, 0, 112) },
		{ vec(110, 0, 112), vec(140, 0, 116), vec(176, 0, 118), vec(136, 0, 150), vec(108, 0, 0), vec(146, 0, -4), vec(184, 0, 6), vec(146, 0, 36), vec(146, 0, -44) },
		{ vec(120, 0, -120), vec(164, 0, -128), vec(136, 0, -160), vec(34, 0, -122), vec(-36, 0, -122), vec(0, 0, -152), vec(-112, 0, -118), vec(-162, 0, -130), vec(-140, 0, -156), vec(-140, 0, 10) },
		{ vec(-40, 0, 40), vec(40, 0, 40), vec(40, 0, -40), vec(-40, 0, -40) },
	},
	landings = {
		{ section = 1, at = vec(-130, 0, 146) }, { section = 1, at = vec(10, 0, 146) },
		{ section = 2, at = vec(136, 0, 126) }, { section = 2, at = vec(186, 0, -4) }, { section = 2, at = vec(106, 0, -4) },
		{ section = 3, at = vec(140, 0, -130) }, { section = 3, at = vec(0, 0, -118) }, { section = 3, at = vec(-140, 0, -124) }, { section = 3, at = vec(-140, 0, 0) },
		{ section = 4, at = vec(0, 0, 34) }, { section = 4, at = vec(0, 0, -34) },
	},
	plots = {
		{ styles.Smelter, 2, vec(-152, 0, 184) }, { styles.Mill, 2, vec(-100, 0, 116) }, { styles.Mill, 3, vec(12, 0, 184) }, -- slag yard
		{ styles.Smelter, 3, vec(174, 0, 182) }, { styles.Mill, 2, vec(104, 0, 182) }, { styles.Mill, 1, vec(180, 0, 96) }, -- rolling mill
		{ styles.Smelter, 3, vec(176, 0, -186), 180 }, { styles.Mill, 2, vec(102, 0, -186), 180 }, -- casting line
		{ styles.Mill, 2, vec(0, 0, -186), 180 }, { styles.Smelter, 3, vec(-170, 0, -182), 180 }, { styles.Mill, 3, vec(-108, 0, -184), 180 },
	},
}

-- Where the islands are: x, z, wide, deep.
local ISLANDS = {
	{ -130, 150, 130, 100 }, { 10, 150, 90, 96 }, { 140, 140, 110, 120 }, { 146, -4, 100, 100 },
	{ 140, -144, 112, 120 }, { 0, -150, 110, 100 }, { -140, -140, 110, 120 }, { -140, 0, 90, 70 }, { 0, 0, 120, 120 },
}

return Foundry
