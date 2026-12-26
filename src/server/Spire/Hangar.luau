--[[
	Floor 1: the Hangar Bay. One wide hall whose whole front is open, high above the Bastion
	and the city. The way leads around it: down the landing bay on the left, through the cargo
	hold at the back, up the engine shop on the right, and out onto the launch pad in front.

	Low walls divide it, so the sky and the launch pad are in sight from everywhere. Enemies
	can be knocked out of the open side; players cannot fall.

	A plan has, all measured from the middle of the floor:
		starts         where players stand in each section, and in front of the boss
		back, exit     the doorways to the lobby, and onwards
		arena, seal    where the boss appears, and the gate before it
		spots          where enemies appear, for each section and around the boss
		landings       where someone who fell ends up, if the floor has anything to fall into
		plots          its breakable buildings: { style, floors, position, turn }
		build(floor, kit, pause, when)   puts up everything else
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BuildingStyles = require(ReplicatedStorage.Shared.BuildingStyles)
local Floors = require(ReplicatedStorage.Shared.Floors)
local Buildings = require(script.Parent.Parent.Buildings)
local Devices = require(script.Parent.Parent.Devices)
local Fixtures = require(script.Parent.Parent.Fixtures)

local styles = BuildingStyles.styles
local at, vec, rgb = CFrame.new, Vector3.new, Color3.fromRGB
local METAL, NEON, CONCRETE = Enum.Material.Metal, Enum.Material.Neon, Enum.Material.Concrete
local PAINT = Enum.Material.SmoothPlastic
local LYING = CFrame.Angles(math.pi / 2, 0, 0) -- a shape's long side along Z

local HALF, HIGH = Floors.SIZE / 2, 120
local BACK, LIP = -100, 219 -- the wall at the back, and the edge at the front
local LEFT, RIGHT, MIDDLE = -76, 100, 40 -- where the low walls stand
local LOW = 16 -- and how high they are
local MOUTH = { wide = 392, high = 100 } -- the opening in front
local HAZARD, WHITE = rgb(214, 164, 70), rgb(214, 222, 230)

local function turn(x, y, z)
	return CFrame.Angles(math.rad(x), math.rad(y or 0), math.rad(z or 0))
end

local function facing(x, z, wayX, wayZ)
	return CFrame.lookAlong(vec(x, 0, z), vec(wayX, 0, wayZ))
end

local Hangar = {
	starts = { facing(-146, -74, 0, 1), facing(-60, -30, 1, 0), facing(114, -30, 1, 0.4), facing(82, 135, -1, 0) },
	back = at(-146, 0, -92),
	exit = at(12, 0, 52),
	arena = vec(4, 0, 140),
	seal = { place = at(RIGHT, 0, 135) * turn(0, 90), wide = 36, high = 22 },
	spots = {
		{ vec(-174, 0, 30), vec(-108, 0, 34), vec(-186, 0, 104), vec(-100, 0, 118), vec(-146, 0, 176), vec(-192, 0, 176), vec(-106, 0, 186), vec(-150, 0, 66) },
		{ vec(-36, 0, -30), vec(4, 0, -30), vec(40, 0, -30), vec(80, 0, -34), vec(22, 0, 2), vec(-22, 0, -56), vec(62, 0, -54), vec(84, 0, 8) },
		{ vec(128, 0, 44), vec(184, 0, -4), vec(186, 0, 62), vec(130, 0, 112), vec(168, 0, 112), vec(190, 0, 178), vec(128, 0, 194), vec(158, 0, 84) },
		{ vec(-52, 0, 64), vec(80, 0, 62), vec(-52, 0, 200), vec(78, 0, 200) },
	},
	plots = {},
}

-- Cargo in a few different orders of colour, and quarters along the walls.
local function stack(index, x, z, turned, floors)
	local style = table.clone(styles.Cargo)
	style.shift = index % 3
	table.insert(Hangar.plots, { style, floors, vec(x, 0, z), turned })
end
for index, info in {
	{ -98, 72, 90, 2 }, { -190, 138, 0, 1 }, { -188, -18, 90, 1 }, { -108, 156, 0, 1 }, -- landing bay
	{ -46, -78, 0, 3 }, { -10, -80, 0, 2 }, { 28, -78, 0, 3 }, { 66, -80, 0, 2 }, { -44, 22, 0, 2 }, { -8, 20, 0, 3 }, { 42, 22, 0, 2 }, { 0, -56, 90, 1 }, { 50, -6, 90, 1 }, -- cargo hold
	{ 126, 78, 0, 2 }, { 196, 24, 90, 2 }, { 126, 166, 90, 1 }, { 192, 206, 0, 2 }, -- engine shop
} do
	stack(index, info[1], info[2], info[3], info[4])
end
for _, info in { { -200, 66, 90 }, { -200, 196, 90 }, { 200, 112, -90 }, { 200, 146, -90 } } do
	table.insert(Hangar.plots, { styles.Barracks, 2, vec(info[1], 0, info[2]), info[3] })
end

return Hangar
