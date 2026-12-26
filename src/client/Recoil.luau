-- Being thrown back by your own attack, or carried forward by it.

local ActionState = require(script.Parent.ActionState)
local Frames = require(script.Parent.Frames)

local FLAT = Vector3.new(1, 0, 1)
local SLOWS = 0.75 -- share of its speed that a lunge loses on the way

local Recoil = {}

-- Slides our own body back for a moment, away from a direction. A single push would be
-- gone at once, since the legs brake against it.
function Recoil.shove(root, direction, speed)
	local back = direction * FLAT
	if back.Magnitude < 0.05 or speed <= 0 then
		return
	end
	back = -back.Unit
	Frames.run(0.06 + speed * 0.0032, function(progress)
		if root.Parent and not ActionState.isDown() then
			root.AssemblyLinearVelocity = back * speed * (1 - progress * 0.7) + Vector3.yAxis * root.AssemblyLinearVelocity.Y
		end
	end)
end

-- Carries our own body into a heavy blow, this many studs, fast at first.
function Recoil.lunge(root, direction, distance, seconds)
	local ahead = direction * FLAT
	if ahead.Magnitude < 0.05 or distance <= 0 then
		return
	end
	local speed = distance / seconds / (1 - SLOWS / 2)
	ahead = ahead.Unit
	Frames.run(seconds, function(progress)
		if root.Parent and not ActionState.isDown() then
			root.AssemblyLinearVelocity = ahead * speed * (1 - progress * SLOWS) + Vector3.yAxis * root.AssemblyLinearVelocity.Y
		end
	end)
end

return Recoil
