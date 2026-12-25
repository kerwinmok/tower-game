--[[
	The Bastion: the walled lobby at the foot of the Spire. This file builds the ground, the
	walls and the gatehouse; Halls has the shops, Yard the things to play with, Keepers the
	people and Statues the two giants at the gate. shared/Bastion says where it all is.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Layout = require(ReplicatedStorage.Shared.Bastion)
local Shapes = require(ReplicatedStorage.Shared.Shapes)
local Buildings = require(script.Parent.Buildings)
local Fixtures = require(script.Parent.Fixtures)
local FloorKit = require(script.Parent.FloorKit)
local Safe = require(script.Parent.Safe)
local Halls = require(script.Halls)
local Keepers = require(script.Keepers)
local Statues = require(script.Statues)
local Yard = require(script.Yard)

local at, vec, rgb = CFrame.new, Vector3.new, Color3.fromRGB
local METAL, PLATE, CONCRETE, CLOTH, SLATE = Enum.Material.Metal, Enum.Material.DiamondPlate, Enum.Material.Concrete, Enum.Material.Fabric, Enum.Material.Slate
local INFO = { wall = rgb(126, 128, 132), glow = rgb(92, 134, 164) }
local PALE, STEEL, BANNER, BRASS = rgb(236, 240, 244), rgb(92, 99, 109), rgb(34, 52, 78), rgb(168, 138, 84)
local FRONT, BACK, HALF = Layout.FRONT, Layout.BACK, Layout.HALF
local WALL, THICK = 22, 8 -- how high the front wall is, and how thick
local GATE = 12 -- half of the way through it
local DEPTH = FRONT - BACK
local MIDDLE = (FRONT + BACK) / 2

local random = Random.new()

local Bastion = {}

local folder, kit, board

local function buildGround()
	kit.solid(vec(HALF * 2, 4, DEPTH + 2), at(0, -2, MIDDLE - 1), rgb(112, 116, 123), CONCRETE)
	-- Big slabs with dark seams between them, some of them replaced by steel.
	for column = -8, 8 do
		kit.trim("block", vec(0.35, 0.08, DEPTH), at(column * 20 + 10, 0.03, MIDDLE), kit.darker)
	end
	for row = 0, 5 do
		kit.trim("block", vec(HALF * 2, 0.08, 0.35), at(0, 0.03, FRONT - 9 - row * 18), kit.darker)
	end
	for _, slab in { { -40, -162 }, { 40, -180 }, { -100, -180 }, { 80, -180 }, { -140, -144 }, { 140, -216 }, { -60, -198 }, { 60, -198 }, { 120, -162 }, { -120, -216 } } do
		kit.trim("block", vec(19.4, 0.1, 17.4), at(slab[1], 0.04, slab[2]), rgb(86, 91, 99), PLATE)
	end

	-- The way to the Spire, and one across it from the yard to the sanctum.
	for index = 0, 9 do
		kit.trim("block", vec(24, 0.16, 9.4), at(0, 0.06, FRONT - 5 - index * 10), if index % 2 == 0 then STEEL else STEEL:Lerp(kit.darker, 0.3), PLATE)
	end
	for side = -1, 1, 2 do
		kit.trim("block", vec(1.2, 0.3, DEPTH), at(side * 12.8, 0.12, MIDDLE), kit.darker, METAL)
		kit.glow(vec(0.22, 0.34, DEPTH), at(side * 12.8, 0.14, MIDDLE))
		kit.trim("block", vec(118, 0.14, 9), at(side * 72.4, 0.05, -190), STEEL:Lerp(kit.darker, 0.35), PLATE)
		for _, z in { -185, -195 } do
			kit.trim("block", vec(118, 0.24, 0.7), at(side * 72.4, 0.1, z), kit.darker, METAL)
		end
	end
end

return Bastion
