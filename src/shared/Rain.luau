-- Where and when the arrows of a Skyfall come down. The server and every screen work it
-- out from the same seed, so what is seen is what hits.

local Rain = {}

-- A list of { at, offset }: seconds after it starts, and how far from the middle.
function Rain.drops(seed, tuning, across, more)
	local random = Random.new(seed)
	local count = math.round(tuning.count * (more or 1))
	local drops = {}
	for index = 1, count do
		-- Spread evenly round a spiral, so that no part of it is left out.
		local angle = index * 2.399963 + random:NextNumber(-0.3, 0.3)
		local distance = across * math.sqrt((index - 0.5) / count)
		drops[index] = { at = (index - 1) * tuning.every, offset = Vector3.new(math.cos(angle) * distance, 0, math.sin(angle) * distance), index = index }
	end
	-- They do not fall from the middle outwards, though.
	for index = count, 2, -1 do
		local other = random:NextInteger(1, index)
		drops[index].offset, drops[other].offset = drops[other].offset, drops[index].offset
	end
	return drops
end

return Rain
