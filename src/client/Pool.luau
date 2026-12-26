-- Keeps finished objects to use again, which is much cheaper than making new
-- ones. take returns nil once the limit is reached, so effects thin out under
-- load instead of piling up.
--
-- Making them is the slow part, and in the middle of a fight it would be felt. So Pool.fill
-- makes part of each pool while the game is still loading, a few at a time.

local Pool = {}
Pool.__index = Pool

local FILL = 0.4 -- of the most a pool may hold
local BUDGET = 0.0015 -- seconds of each frame

local all = {}

function Pool.new(most, make)
	local pool = setmetatable({ most = most, make = make, made = 0, free = {} }, Pool)
	table.insert(all, pool)
	return pool
end

function Pool.fill()
	for _, pool in all do
		local began = os.clock()
		while pool.made < pool.most * FILL do
			pool.made += 1
			table.insert(pool.free, pool.make())
			if os.clock() - began > BUDGET then
				task.wait()
				began = os.clock()
			end
		end
	end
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
