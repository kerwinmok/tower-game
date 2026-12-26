--[[
	Dresses an enemy as a rogue knight. Everything is put together from a small kit of
	chamfered plates, so each kind has its own outline but they all belong together.

	Three things always mean the same: red light is an enemy's eyes, amber light is a weak
	point, and pieces named Shield or Plate go away once they are broken.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shapes = require(ReplicatedStorage.Shared.Shapes)

local at, vec = CFrame.new, Vector3.new
local METAL, MATT, NEON, CLOTH = Enum.Material.Metal, Enum.Material.SmoothPlastic, Enum.Material.Neon, Enum.Material.Fabric
local EYES, WEAK = Color3.fromRGB(255, 62, 44), Color3.fromRGB(255, 178, 58)

local function turn(x, y, z)
	return CFrame.Angles(math.rad(x), math.rad(y or 0), math.rad(z or 0))
end

-- add(limb, shape, size, offset, paint, name) puts one piece on a body. both() puts it on
-- the right limb, and its mirror image on the left one.
local function kit(model, look)
	local paints = {
		plate = { look.plate:Lerp(Color3.new(1, 1, 1), 0.12), MATT }, dark = { look.dark, MATT }, accent = { look.accent, METAL }, cloth = { look.accent:Lerp(Color3.new(), 0.35), CLOTH },
		eyes = { EYES, NEON }, weak = { WEAK, NEON },
	}
	local function add(limb, shape, size, offset, paint, name)
		local anchor = model[limb]
		local part = Shapes.part(shape, size, { Name = name or "Gear", Color = paints[paint][1], Material = paints[paint][2], Anchored = false, Massless = true })
		part.CastShadow = name == "Shield" -- the body under the plates casts nearly the same one
		part.CFrame = anchor.CFrame * offset
		local weld = Instance.new("WeldConstraint")
		weld.Part0, weld.Part1, weld.Parent = anchor, part, part
		part.Parent = model
		return part
	end
	local function both(limb, shape, size, offset, paint, name)
		add("Right " .. limb, shape, size, offset, paint, name)
		local x, y, z = offset:ToOrientation()
		add("Left " .. limb, shape, size, CFrame.new(offset.Position * vec(-1, 1, 1)) * CFrame.fromOrientation(x, -y, -z), paint, name)
	end
	return add, both
end

local helms = {}

function helms.Fin(add)
	add("Head", "octo", vec(1.34, 1.24, 1.38), at(0, 0.1, 0.02), "plate")
	add("Head", "block", vec(0.16, 0.5, 1.2), at(0, 0.82, 0.12) * turn(-8), "accent")
	add("Head", "block", vec(1, 0.16, 0.12), at(0, 0.16, -0.69), "eyes")
	add("Head", "taper", vec(0.8, 0.62, 0.4), at(0, -0.34, -0.6), "dark")
end

function helms.Swept(add)
	add("Head", "octo", vec(1.24, 1.2, 1.34), at(0, 0.1, 0.02), "dark")
	add("Head", "wedge", vec(0.9, 0.72, 1), at(0, 0.36, -0.42) * turn(0, 180), "plate")
	for side = -1, 1, 2 do
		add("Head", "block", vec(0.1, 0.34, 1.3), at(side * 0.66, 0.42, 0.34) * turn(22, side * 6), "plate")
		add("Head", "block", vec(0.42, 0.1, 0.1), at(side * 0.27, 0.06, -0.68) * turn(0, 0, side * 22), "eyes")
	end
end

function helms.Scope(add)
	add("Head", "octo", vec(1.28, 1.2, 1.34), at(0, 0.1, 0.02), "plate")
	add("Head", "block", vec(1.34, 0.42, 0.5), at(0, 0.14, -0.5), "dark")
	add("Head", "rod", vec(0.4, 0.62, 0.62), at(0, 0.14, -0.76) * turn(0, 90), "dark")
	add("Head", "rod", vec(0.14, 0.44, 0.44), at(0, 0.14, -0.95) * turn(0, 90), "weak")
	add("Head", "block", vec(0.08, 1, 0.08), at(0.62, 0.9, 0.3) * turn(8), "accent")
end

function helms.Bucket(add)
	add("Head", "octo", vec(1.46, 1.4, 1.5), at(0, 0.08, 0), "plate")
	add("Head", "block", vec(1.16, 0.13, 0.12), at(0, 0.2, -0.75), "eyes")
	add("Head", "block", vec(0.2, 0.95, 0.14), at(0, -0.02, -0.76), "dark")
	add("Head", "octo", vec(1.56, 0.24, 1.6), at(0, 0.62, 0), "accent")
end

function helms.Crest(add)
	add("Head", "octo", vec(1.36, 1.28, 1.42), at(0, 0.1, 0.02), "plate")
	add("Head", "block", vec(0.98, 0.14, 0.12), at(0, 0.18, -0.71), "eyes")
	add("Head", "taper", vec(0.86, 0.7, 0.42), at(0, -0.36, -0.6), "accent")
	for index = 0, 3 do -- a tall crest from front to back
		add("Head", "block", vec(0.2, 0.62 - index * 0.06, 0.42), at(0, 1.02 - index * 0.13, -0.26 + index * 0.36) * turn(-14 - index * 14), "accent")
	end
end

function helms.Crown(add)
	helms.Bucket(add)
	for index = 0, 6 do
		local angle = math.rad(-108 + index * 36)
		local isTall = index % 2 == 1
		add("Head", "wedge", vec(0.16, if isTall then 0.9 else 0.6, 0.26), at(math.sin(angle) * 0.74, if isTall then 1.14 else 1, -math.cos(angle) * 0.76) * CFrame.Angles(0, -angle, 0) * turn(-10), "accent")
	end
end

-- A plain mask under a hood of plates, with a ring behind it.
function helms.Halo(add)
	add("Head", "octo", vec(1.4, 1.4, 1.46), at(0, 0.12, 0.06), "plate")
	add("Head", "taper", vec(1, 1.06, 0.4), at(0, -0.06, -0.62), "dark")
	add("Head", "block", vec(0.12, 0.72, 0.12), at(0, 0.04, -0.83), "eyes")
	for index = 1, 12 do
		local spot = at(0, 0.5, 0.86) * CFrame.Angles(0, 0, index / 12 * math.pi * 2) * at(0, 1.35, 0)
		add("Head", "octo", vec(0.74, 0.2, 0.26), spot, "accent")
	end
end

local arms = {}

-- Three iron rings around each forearm.
function arms.Rings(_, both)
	for ring = 0, 2 do
		for index = 1, 8 do
			local spot = at(0, -0.15 - ring * 0.46, 0) * CFrame.Angles(0, index / 8 * math.pi * 2, 0) * at(0, 0, 0.92)
			both("Arm", "block", vec(0.76, 0.24, 0.22), spot, "accent")
		end
	end
end

function arms.Baton(add)
	add("Right Arm", "rod", vec(2.7, 0.26, 0.26), at(0, -1.05, -0.95) * turn(0, 90), "dark")
	add("Right Arm", "rod", vec(1.1, 0.34, 0.34), at(0, -1.05, -1.75) * turn(0, 90), "eyes")
end

function arms.Blades(add, both)
	both("Arm", "block", vec(0.1, 0.46, 2), at(0.42, -0.85, -0.75) * turn(-8), "plate")
	both("Arm", "block", vec(0.12, 0.08, 2), at(0.42, -1.08, -0.76) * turn(-8), "eyes")
end

-- Along the arm, so it points where the arm does.
function arms.Rifle(add)
	add("Right Arm", "block", vec(0.34, 2.5, 0.52), at(0, -1.45, -0.42), "dark")
	add("Right Arm", "rod", vec(1.5, 0.22, 0.22), at(0, -3.3, -0.5) * turn(0, 0, 90), "plate")
	add("Right Arm", "block", vec(0.18, 0.9, 0.22), at(0, -1.5, -0.78), "accent")
	add("Right Arm", "rod", vec(0.14, 0.3, 0.3), at(0, -4.05, -0.5) * turn(0, 0, 90), "eyes")
end

-- Across the hand, so it faces ahead while the arm is up.
function arms.Shield(add)
	local face = at(0.6, -1.3, -0.1)
	add("Left Arm", "octo", vec(3.1, 0.32, 4.1), face, "plate", "Shield")
	add("Left Arm", "octo", vec(2.4, 0.3, 3.3), face * at(0, -0.12, 0), "dark", "Shield")
	add("Left Arm", "block", vec(0.4, 0.3, 3.7), face * at(0, -0.2, 0), "accent", "Shield")
	for _, z in { -0.95, 0.95 } do
		add("Left Arm", "block", vec(1.9, 0.12, 0.14), face * at(0, -0.32, z), "eyes", "Shield")
	end
	add("Right Arm", "octo", vec(1.3, 0.6, 1.3), at(0, -0.92, 0), "accent")
end

function arms.Hammer(add)
	add("Right Arm", "rod", vec(3.9, 0.24, 0.24), at(0, -1.05, -0.9) * turn(0, 90), "dark")
	add("Right Arm", "octo", vec(0.95, 1.7, 0.95), at(0, -1.05, -2.6) * turn(0, 0, 0), "plate")
	add("Right Arm", "block", vec(1, 0.16, 1), at(0, -0.4, -2.6), "accent")
	add("Right Arm", "block", vec(1, 0.16, 1), at(0, -1.7, -2.6), "accent")
end

local shells = {}

-- No knight at all: an eye between two plates, on four thrusters. The body is still in
-- there, but nobody sees it.
function shells.Drone(add, model, look)
	for _, part in model:GetChildren() do
		if part:IsA("BasePart") then
			part.Transparency = 1
		end
	end
	add("Torso", "octo", vec(2, 1.5, 2), at(0, 0.1, 0) * turn(90), "dark")
	add("Torso", "octo", vec(2.5, 0.5, 2.5), at(0, 0.86, 0.1), "plate", if look.isHeavy then "Plate" else nil)
	add("Torso", "octo", vec(1.9, 0.4, 1.9), at(0, -0.72, 0.1), "plate", if look.isHeavy then "Plate" else nil)
	add("Torso", "rod", vec(0.24, 1.24, 1.24), at(0, 0.1, -1.02) * turn(0, 90), "accent")
	add("Torso", "rod", vec(0.2, 0.86, 0.86), at(0, 0.1, -1.1) * turn(0, 90), "weak")
	add("Torso", "block", vec(1.5, 0.12, 0.12), at(0, 0.72, -1.12), "eyes")
	add("Torso", "spike", vec(0.4, 1.5, 0.5), at(0, 1.7, 0.7) * turn(24), "accent")
	for x = -1, 1, 2 do
		for z = -1, 1, 2 do
			local arm = at(x * 1.45, 0.2, z * 1.1 + 0.1) * turn(0, x * z * -38)
			add("Torso", "block", vec(1.3, 0.24, 0.4), arm, "dark")
			add("Torso", "octo", vec(0.86, 0.6, 0.86), at(x * 2.1, 0.2, z * 1.55 + 0.1), "plate")
			add("Torso", "octo", vec(0.56, 0.2, 0.56), at(x * 2.1, -0.16, z * 1.55 + 0.1), "accent")
		end
	end
	if look.isHeavy then -- a gun on each side, and fins
		for x = -1, 1, 2 do
			add("Torso", "rod", vec(1.9, 0.44, 0.44), at(x * 1.35, -0.5, -0.9) * turn(0, 90), "dark")
			add("Torso", "rod", vec(0.16, 0.5, 0.5), at(x * 1.35, -0.5, -1.86) * turn(0, 90), "eyes")
			add("Torso", "wedge", vec(0.2, 1.5, 1.2), at(x * 1.1, 1.5, 0.6) * turn(0, 0, x * -24), "plate")
		end
	end
end

return function(model, kind)
	Shapes.load()
	local look = kind.look
	local add, both = kit(model, look)
	if look.shell then
		shells[look.shell](add, model, look)
		return
	end
	local bulk = if look.isHeavy then 1.14 elseif look.isLight then 0.95 else 1
	local plate = if kind.plates then "Plate" else nil

	helms[look.helm](add, both)

	-- Chest: a broad breastplate over a narrow waist.
	add("Torso", "taper", vec(2.18 * bulk, 1.3, 1.26 * bulk), at(0, 0.42, 0), "plate", plate)
	add("Torso", "octo", vec(1.72, 0.8, 1.12), at(0, -0.5, 0), "dark")
	add("Torso", "block", vec(1.96, 0.26, 1.2), at(0, -0.9, 0), "accent")
	add("Torso", "octo", vec(1.3, 0.36, 1.2), at(0, 1.04, 0.04), "dark")
	add("Torso", "wedge", vec(1.5, 0.6, 0.24), at(0, 0.62, -0.7 * bulk) * turn(0, 180), "accent", plate)

	-- Shoulders and forearms.
	local wide = 1.24 * bulk
	both("Arm", "octo", vec(wide, 0.72, wide + 0.1), at(0.14, 0.7, 0) * turn(0, 0, -14), "plate", plate)
	if not look.isLight then
		both("Arm", "octo", vec(wide * 0.94, 0.3, wide), at(0.16, 0.28, 0) * turn(0, 0, -10), "accent", plate)
	end
	both("Arm", "octo", vec(1.14, 0.94, 1.16), at(0, -0.5, 0), "plate")

	-- Legs.
	both("Leg", "octo", vec(1.1, 0.7, 1.12), at(0.02, 0.36, 0), "dark")
	both("Leg", "taper", vec(1.16, 0.96, 1.22), at(0, -0.44, 0), "plate")
	both("Leg", "wedge", vec(0.7, 0.4, 0.32), at(0, 0.02, -0.62) * turn(0, 180), "accent")
	both("Leg", "block", vec(1.12, 0.26, 1.42), at(0, -0.9, -0.14), "dark")

	if look.arms then
		arms[look.arms](add, both)
	end

	if look.pack then -- a reactor on its back, which is where it hurts
		add("Torso", "octo", vec(1.4, 1.5, 0.5), at(0, 0.3, 0.8), "dark")
		add("Torso", "rod", vec(0.3, 0.82, 0.82), at(0, 0.3, 1.02) * turn(0, 90), "weak")
	elseif kind.weak.limb == "Torso" then
		add("Torso", "rod", vec(0.3, 0.6, 0.6), at(0, 0.32, -0.76 * bulk) * turn(0, 90), "weak")
	end
	if look.cape then
		add("Torso", "block", vec(1.9, 2.4, 0.1), at(0, -0.5, if look.pack then 1.12 else 0.86) * turn(-9), "cloth")
	end
	if look.scarf then
		add("Torso", "octo", vec(1.5, 0.42, 1.36), at(0, 1.05, 0), "cloth")
		add("Torso", "block", vec(0.44, 1.7, 0.08), at(0.4, 0.2, 0.86) * turn(-16, 0, 6), "cloth")
	end
end
