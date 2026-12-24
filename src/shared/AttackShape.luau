--[[
	The area an enemy attack covers. The server uses it to decide who is hit and
	the client uses the same shape to draw the warning, so what you see is
	exactly what hits you.
]]

local FLAT = Vector3.new(1, 0, 1)
local HEIGHT = 8

local AttackShape = {}

-- grow is how much bigger this enemy is than usual. travel is how far it will
-- rush first, which only matters for the warning.
function AttackShape.of(attack, grow, travel)
	if attack.radius then
		return { kind = "circle", reach = attack.radius * grow }
	elseif attack.width then
		return { kind = "box", reach = attack.reach * grow + (travel or 0), width = attack.width * grow }
	end
	return { kind = "fan", reach = attack.reach * grow, arc = attack.arc }
end

-- frame is where the attacker stands and which way it faces.
function AttackShape.contains(shape, frame, position, grow)
	local offset = position - frame.Position
	if math.abs(offset.Y) > HEIGHT * math.max(grow or 1, 1) then
		return false
	end
	local flat = offset * FLAT
	local distance = flat.Magnitude
	if shape.kind == "circle" then
		return distance <= shape.reach
	end
	local look, right = frame.LookVector, frame.RightVector
	if shape.kind == "box" then
		local along = flat:Dot(look)
		return along >= -1.5 and along <= shape.reach and math.abs(flat:Dot(right)) <= shape.width / 2
	end
	return distance <= shape.reach and (distance < 2 or flat.Unit:Dot(look) >= math.cos(math.rad(shape.arc / 2)))
end

return AttackShape
