-- Keeps finished objects to use again, which is much cheaper than making new
-- ones. take returns nil once the limit is reached, so effects thin out under
-- load instead of piling up.

local Pool = {}
Pool.__index = Pool

function Pool.new(most, make)
	return setmetatable({ most = most, make = make, made = 0, free = {} }, Pool)
end

function Pool:take()
	local item = table.remove(self.free)
	if not item and self.made < self.most then
		self.made += 1
		item = self.make()
	end
	return item
end

function Pool:give(item)
	table.insert(self.free, item)
end

return Pool
