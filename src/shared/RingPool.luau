--[[
	Keeps track of six rings: three on each hand. A ring that is thrown is gone until it
	has flown back, and throws take turns between the hands.

	Both sides use this. The player's screen keeps one to know at once what can be thrown,
	and the server keeps the one that counts. Every ring that leaves has a time by which it
	is back, whatever happens to it, so none can ever be lost.
]]

local RingPool = {}
RingPool.__index = RingPool

RingPool.COUNT = 6
RingPool.LONGEST = 3.5 -- seconds; no ring stays away for longer than this
RingPool.HANG = 0.07 -- it stays this long where it got to
local EACH = RingPool.COUNT / 2

function RingPool.new()
	return setmetatable({ back = table.create(RingPool.COUNT, 0), side = 1 }, RingPool)
end

-- Rings 1 to 3 live on the right hand (1), and 4 to 6 on the left (-1).
function RingPool.sideOf(ring)
	return if ring <= EACH then 1 else -1
end

function RingPool:isHome(ring, now)
	return now >= self.back[ring]
end

-- 0 when it has just left and 1 when it is back.
function RingPool:progress(ring, now)
	local left = self.back[ring] - now
	return if left <= 0 then 1 else math.clamp(1 - left / math.max(self.away and self.away[ring] or 1, 0.01), 0, 0.99)
end

-- Every ring that is home, on one hand or on both.
function RingPool:home(now, side)
	local found = {}
	for ring = 1, RingPool.COUNT do
		if self:isHome(ring, now) and (not side or RingPool.sideOf(ring) == side) then
			table.insert(found, ring)
		end
	end
	return found
end

-- The next ring to throw: from the hand whose turn it is, or else from the other one.
function RingPool:next(now)
	for _, side in { -self.side, self.side } do
		local rings = self:home(now, side)
		if #rings > 0 then
			return rings[#rings], side -- the one at the wrist goes first
		end
	end
	return nil
end

-- Seconds until something can be thrown again.
function RingPool:wait(now)
	local soonest = math.huge
	for _, back in self.back do
		soonest = math.min(soonest, back - now)
	end
	return math.max(soonest, 0)
end

function RingPool:send(ring, now, seconds)
	seconds = math.clamp(seconds, 0, RingPool.LONGEST)
	self.away = self.away or table.create(RingPool.COUNT, 1)
	self.away[ring] = seconds
	self.back[ring] = now + seconds
	self.side = RingPool.sideOf(ring)
end

-- Calls every ring home at once.
function RingPool:recall()
	for ring = 1, RingPool.COUNT do
		self.back[ring] = 0
	end
end

-- How long a ring that gets this far is gone. home is how fast it comes back.
function RingPool.flight(distance, speed, home)
	return math.min(distance / speed + RingPool.HANG + distance / home, RingPool.LONGEST)
end

return RingPool
