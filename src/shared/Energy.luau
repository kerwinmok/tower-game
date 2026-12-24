--[[
	Energy changes at a steady rate from a known moment, so nobody has to send it
	every frame: the server shares value, rate and start time, and both sides work
	out the rest.
]]

local Energy = {}

Energy.DELAY = 0.6 -- pause after spending before it starts to return
Energy.RUN_DRAIN = 9 -- per second of Blitz Run
Energy.RUN_START = 8 -- least needed to break into Blitz Run

function Energy.at(value, rate, from, most, now)
	return math.clamp(value + rate * math.max(now - from, 0), 0, most)
end

return Energy
