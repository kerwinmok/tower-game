-- Geometry for the slash: where the cut goes and which parts it touches.
-- A plane is a point on it plus its normal, and the normal always points up.

local Config = require(script.Parent.Config)

local CutPlane = {}

local function flatten(vector)
	local flat = Vector3.new(vector.X, 0, vector.Z)
	return if flat.Magnitude > 1e-3 then flat.Unit else Vector3.xAxis
end

-- The direction a piece resting on the plane slides.
function CutPlane.downhill(normal)
	return flatten(normal)
end

-- The plane contains the line of sight, so on screen the cut is exactly the
-- straight line of the slash. side is 1 for "\" and -1 for "/".
function CutPlane.normalFromAim(direction, side)
	local right = direction:Cross(Vector3.yAxis)
	right = if right.Magnitude > 1e-3 then right.Unit else Vector3.xAxis
	local up = right:Cross(direction).Unit
	local roll = math.rad(Config.Slash.Roll) * side
	return up * math.cos(roll) + right * math.sin(roll)
end

local function clampTilt(normal)
	local tilt = math.acos(math.clamp(normal.Y, -1, 1))
	local clamped = math.clamp(tilt, math.rad(Config.Slash.MinTilt), math.rad(Config.Slash.MaxTilt))
	return flatten(normal) * math.sin(clamped) + Vector3.yAxis * math.cos(clamped)
end

-- Adjusts a cut so the top of a standing building always slides off: not too
-- flat, not too steep, and not through the ground.
function CutPlane.fitToBuilding(point, normal, footprint, size)
	normal = clampTilt(normal)

	local lowest = math.huge
	for _, x in { -0.5, 0.5 } do
		for _, z in { -0.5, 0.5 } do
			local corner = footprint * Vector3.new(x * size.X, 0, z * size.Z)
			local offset = corner - point
			lowest = math.min(lowest, point.Y - (normal.X * offset.X + normal.Z * offset.Z) / normal.Y)
		end
	end

	local floor = footprint.Y + Config.Slash.StumpHeight
	local ceiling = footprint.Y + size.Y - Config.Slash.MinTopHeight
	return point + Vector3.yAxis * (math.clamp(lowest, floor, ceiling) - lowest), normal
end

-- 1 when the part is fully above the plane, -1 when below, 0 when crossed.
function CutPlane.sideOf(part, point, normal)
	-- Extents rather than Size, because cut parts are not centred on their CFrame.
	local cframe, half = part.ExtentsCFrame, part.ExtentsSize / 2
	local reach = math.abs(cframe.RightVector:Dot(normal)) * half.X
		+ math.abs(cframe.UpVector:Dot(normal)) * half.Y
		+ math.abs(cframe.LookVector:Dot(normal)) * half.Z
	local distance = (cframe.Position - point):Dot(normal)
	if distance >= reach - 0.05 then
		return 1
	elseif distance <= 0.05 - reach then
		return -1
	end
	return 0
end

-- Corner points, in order, of the plane's cross-section through a box.
function CutPlane.outline(boxCFrame, boxSize, point, normal)
	local corners = {}
	for x = -1, 1, 2 do
		for y = -1, 1, 2 do
			for z = -1, 1, 2 do
				table.insert(corners, Vector3.new(x, y, z))
			end
		end
	end

	local points = {}
	for i, a in corners do
		for j = i + 1, #corners do
			local b = corners[j]
			if (a - b).Magnitude < 2.1 then -- the two corners share an edge
				local from = boxCFrame * (a * boxSize / 2)
				local to = boxCFrame * (b * boxSize / 2)
				local fromSide = (from - point):Dot(normal)
				local toSide = (to - point):Dot(normal)
				if (fromSide < 0) ~= (toSide < 0) then
					table.insert(points, from:Lerp(to, fromSide / (fromSide - toSide)))
				end
			end
		end
	end
	if #points < 3 then
		return {}
	end

	local centre = Vector3.zero
	for _, position in points do
		centre += position / #points
	end
	local axisX = (points[1] - centre).Unit
	local axisY = normal:Cross(axisX)
	table.sort(points, function(a, b)
		local fromA, fromB = a - centre, b - centre
		return math.atan2(fromA:Dot(axisY), fromA:Dot(axisX)) < math.atan2(fromB:Dot(axisY), fromB:Dot(axisX))
	end)
	return points
end

return CutPlane
