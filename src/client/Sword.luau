-- The katana. Held by an R6 right arm, either welded to a body in the world or
-- placed by hand for the first-person arms.

local create = require(script.Parent.Create)

local rgb, vec = Color3.fromRGB, Vector3.new
local BLADE = 4.2

-- Where the grip is on an arm: in the fist, with the blade pointing forward.
local GRIP = CFrame.new(0, -1, -0.1) * CFrame.Angles(math.rad(-14), 0, 0)

local PIECES = {
	{ "Handle", vec(0.24, 0.3, 1.5), CFrame.new(0, 0, 0.1), rgb(40, 24, 28), Enum.Material.Fabric },
	{ "Guard", vec(0.55, 0.7, 0.12), CFrame.new(0, 0, -0.7), rgb(196, 160, 84), Enum.Material.Metal },
	{ "Blade", vec(0.09, 0.34, BLADE), CFrame.new(0, 0, -0.75 - BLADE / 2), rgb(214, 222, 232), Enum.Material.Metal },
	{ "Edge", vec(0.1, 0.08, BLADE), CFrame.new(0, -0.19, -0.75 - BLADE / 2), rgb(90, 220, 255), Enum.Material.Neon },
}

local Sword = {}
Sword.__index = Sword

function Sword.new(parent, anchored)
	local sword = setmetatable({ pieces = {} }, Sword)
	for _, info in PIECES do
		local part = create("Part", {
			Name = info[1], Size = info[2], Color = info[4], Material = info[5],
			Anchored = anchored, CanCollide = false, CanQuery = false, CanTouch = false,
			CastShadow = not anchored, Massless = true,
		}, parent)
		sword.pieces[part] = GRIP * info[3]
		if info[1] == "Edge" then
			sword.trail = create("Trail", {
				Attachment0 = create("Attachment", { Position = vec(0, 0, BLADE / 2 - 0.8) }, part),
				Attachment1 = create("Attachment", { Position = vec(0, 0, -BLADE / 2) }, part),
				Lifetime = 0.13,
				LightEmission = 1,
				LightInfluence = 0,
				Color = ColorSequence.new(rgb(255, 255, 255), rgb(90, 220, 255)),
				Transparency = NumberSequence.new(0.15, 1),
				Enabled = false,
			}, part)
		end
	end
	return sword
end

function Sword:weldTo(arm)
	for part, offset in self.pieces do
		part.CFrame = arm.CFrame * offset
		create("Weld", { Part0 = arm, Part1 = part, C0 = offset }, part)
	end
end

function Sword:place(armFrame)
	for part, offset in self.pieces do
		part.CFrame = armFrame * offset
	end
end

function Sword:swish(duration)
	self.trail.Enabled = true
	task.delay(duration, function()
		self.trail.Enabled = false
	end)
end

function Sword:destroy()
	for part in self.pieces do
		part:Destroy()
	end
end

return Sword
