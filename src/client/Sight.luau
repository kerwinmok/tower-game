-- Whether something could be on screen right now. What is not there does not have to move.

local Workspace = game:GetService("Workspace")

local Sight = {}

-- radius is how far it reaches from its middle, in studs.
function Sight.sees(position, radius)
	local camera = Workspace.CurrentCamera
	local frame = camera.CFrame
	local offset = position - frame.Position
	local distance = offset.Magnitude
	if distance <= radius then
		return true
	end
	-- A cone around the corners of the screen, a little wider for quick turns.
	local size = camera.ViewportSize
	local high = math.tan(math.rad(camera.FieldOfView) / 2)
	local corner = math.atan(high * math.sqrt(1 + (size.X / math.max(size.Y, 1)) ^ 2))
	local angle = math.acos(math.clamp(offset:Dot(frame.LookVector) / distance, -1, 1))
	return angle < corner + math.asin(radius / distance) + 0.1
end

return Sight
