-- Fixes a piece of clothing or armor, made from a part, to one limb of a body.

local function attach(model, limb, size, offset, color, material)
	local anchor = model[limb]
	local part = Instance.new("Part")
	part.Name = "Gear"
	part.Size = size
	part.Color = color
	part.Material = material or Enum.Material.SmoothPlastic
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Massless = true
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.CFrame = anchor.CFrame * offset
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = anchor
	weld.Part1 = part
	weld.Parent = part
	part.Parent = model
	return part
end

return attach
