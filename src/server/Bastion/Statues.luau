-- Two giants on either side of the gate, in the armor of the Iron Warden, leaning on their
-- swords. They are made from the same models as the gear, only five times as large.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Gear = require(ReplicatedStorage.Shared.Gear)
local GearModel = require(ReplicatedStorage.Shared.GearModel)
local R6Animator = require(ReplicatedStorage.Shared.R6Animator)
local R6Poses = require(ReplicatedStorage.Shared.R6Poses)
local Shapes = require(ReplicatedStorage.Shared.Shapes)
local Buildings = require(script.Parent.Parent.Buildings)

local at, vec, rgb = CFrame.new, Vector3.new, Color3.fromRGB
local SCALE = 5
local FOOT = 5 -- how high the block is that they stand on
local X, Z = 38, -219
local SET, RARITY = 3, 4
local METAL, SLATE = Enum.Material.Metal, Enum.Material.Slate
local SUIT, DARK, STONE, BLADE = rgb(38, 40, 46), rgb(52, 56, 64), rgb(86, 91, 100), rgb(140, 147, 158)
local LIMBS = { Torso = vec(2, 2, 1), Head = vec(1.2, 1.2, 1.2), ["Left Arm"] = vec(1, 2, 1), ["Right Arm"] = vec(1, 2, 1), ["Left Leg"] = vec(1, 2, 1), ["Right Leg"] = vec(1, 2, 1) }
local STILL = { Cape = true, Scarf = true } -- cloth has bones, which do not grow with it

local Statues = {}

local function buildOne(folder, side)
	local base = at(side * X, 0, Z) * CFrame.Angles(0, math.pi, 0) -- facing the city
	Buildings.newPart("Plinth", vec(17, 2, 13), base * at(0, 1, 0), DARK, SLATE, folder)
	Buildings.newPart("Plinth", vec(14.6, FOOT, 11), base * at(0, FOOT / 2, 0), STONE, SLATE, folder)
	local function trim(shape, size, offset, color, material)
		return Shapes.part(shape, size, { Name = "Trim", CFrame = base * offset, Color = color, Material = material, CastShadow = true, Parent = folder })
	end
	trim("block", vec(15.4, 0.7, 11.8), at(0, FOOT - 0.3, 0), DARK, SLATE)

	local places = R6Animator.placed(R6Poses.statue, CFrame.identity)
	local function big(limb, offset)
		local place = places[limb]
		return base * at(place.Position * SCALE + vec(0, FOOT + 3 * SCALE, 0)) * place.Rotation * at(offset * SCALE)
	end
	for limb, size in LIMBS do
		local part = Buildings.newPart("Statue", size * SCALE, big(limb, Vector3.zero), SUIT, SLATE, folder)
		part.CanCollide = limb ~= "Head"
	end
	for _, slot in Gear.SLOTS do
		local item = { set = SET, slot = slot, rarity = RARITY, subs = {} }
		for _, piece in GearModel.list(item) do
			local part = piece.limb and not STILL[piece.kind] and GearModel.make(piece, item, "Light")
			if part then
				-- Carved, not lit, apart from the visor.
				if part.Material ~= Enum.Material.Neon then
					part.Color = part.Color:Lerp(STONE, 0.5)
				elseif slot ~= "Hat" then
					part.Material, part.Color = METAL, DARK
				end
				part.Anchored = true
				part.Size *= SCALE
				part.CFrame = big(piece.limb, piece.at)
				part.Parent = folder
			end
		end
	end

	-- The sword stands on its point in front of them.
	local sword = at(0, FOOT, -8.4)
	trim("octo", vec(2.6, 15, 0.8), sword * at(0, 8.6, 0), BLADE, METAL)
	trim("spike", vec(2.6, 2.4, 0.8), sword * at(0, 0.9, 0) * CFrame.Angles(math.pi, 0, 0), BLADE, METAL)
	trim("block", vec(0.5, 13, 1), sword * at(0, 8.6, 0), DARK, METAL)
	trim("octo", vec(8, 1.4, 1.8), sword * at(0, 16.6, 0), DARK, METAL)
	trim("octo", vec(1.1, 5, 1.1), sword * at(0, 19.6, 0), SUIT, METAL)
	trim("octo", vec(2, 1.6, 2), sword * at(0, 22.6, 0), DARK, METAL)
end

function Statues.build(folder)
	buildOne(folder, -1)
	buildOne(folder, 1)
end

return Statues
