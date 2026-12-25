-- What there is to play with in the Bastion: the training yard, the pads that throw you
-- over the wall, the supply cache, and a table with the Spire on it.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Floors = require(ReplicatedStorage.Shared.Floors)
local Layout = require(ReplicatedStorage.Shared.Bastion)
local Broadcast = require(script.Parent.Parent.Broadcast)
local Cache = require(script.Parent.Parent.Cache)
local Fixtures = require(script.Parent.Parent.Fixtures)
local FloorKit = require(script.Parent.Parent.FloorKit)
local Mobs = require(script.Parent.Parent.Mobs)

local at, vec, rgb = CFrame.new, Vector3.new, Color3.fromRGB
local METAL, PLATE, NEON = Enum.Material.Metal, Enum.Material.DiamondPlate, Enum.Material.Neon
local WALL, PALE, STEEL, BLACK = rgb(122, 128, 138), rgb(236, 240, 244), rgb(92, 99, 109), rgb(18, 21, 25)
local AMBER = rgb(176, 128, 58)

local Yard = {}

local folder

local function buildTraining()
	local kit = FloorKit.new(folder, Vector3.zero, { wall = WALL, glow = AMBER }, 22)
	local x, z = -152, -188
	kit.trim("block", vec(30, 0.2, 48), at(x, 0.08, z), rgb(70, 66, 60), Enum.Material.Fabric)
	for side = -1, 1, 2 do
		kit.trim("block", vec(0.8, 0.5, 48), at(x + side * 15, 0.2, z), kit.darker)
		kit.trim("block", vec(30, 0.5, 0.8), at(x, 0.2, z + side * 24), kit.darker)
		kit.solid(vec(1.6, 9, 1.6), at(x + 15, 4.5, z + side * 24), STEEL, METAL)
		kit.trim("octo", vec(2.6, 1, 2.6), at(x + 15, 9, z + side * 24), kit.darker)
		kit.glow(vec(0.9, 0.5, 0.9), at(x + 15, 9.8, z + side * 24))
	end
	for _, dummy in Layout.DUMMIES do
		kit.drum(dummy.at.X, 0.2, dummy.at.Z, 7, 0.4, kit.darker, METAL)
		kit.ring(dummy.at.X, dummy.at.Z, 5, AMBER)
	end
	-- A screen that counts how hard you hit. Every player sees their own (client/Lobby).
	local screen = kit.trim("block", vec(0.7, 8, 20), at(-164.6, 12.6, z), BLACK)
	screen.Name = "DamageBoard"
	kit.trim("block", vec(1.4, 1, 21.4), at(-164.8, 17, z), kit.darker)
	kit.trim("block", vec(1.4, 1, 21.4), at(-164.8, 8.2, z), kit.darker)
	Fixtures.text(screen, Enum.NormalId.Right, "TRAINING YARD", 1.7, PALE)
	kit.light(vec(x, 14, z), 40, 1, rgb(255, 226, 180))
	-- Practice swords in a rack.
	kit.solid(vec(1.6, 4.4, 9), at(-139, 2.2, -207), kit.dark)
	for index = -3, 3 do
		kit.trim("block", vec(0.2, 4.6, 0.3), at(-138, 3.4, -207 + index * 1.2) * CFrame.Angles(0, 0, math.rad(-9)), rgb(120, 96, 70), Enum.Material.Wood)
	end
end

return Yard
