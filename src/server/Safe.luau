-- Keeps one mistake from taking the whole server down with it.

local REPEAT_AFTER = 5 -- seconds before the same problem is reported again

local Safe = {}

local lastReported = {}

-- Runs fn. If it fails, the problem goes to the console and the game carries on.
function Safe.call(name, fn, ...)
	local ok, result = xpcall(fn, debug.traceback, ...)
	if ok then
		return true, result
	end
	local now = os.clock()
	if now - (lastReported[name] or -math.huge) > REPEAT_AFTER then
		lastReported[name] = now
		warn(string.format("[%s] %s", name, tostring(result)))
	end
	return false, nil
end

-- Runs fn(dt) over and over, for as long as the server is up.
function Safe.loop(name, interval, fn)
	return task.spawn(function()
		while true do
			local dt = task.wait(interval)
			Safe.call(name, fn, dt)
		end
	end)
end

return Safe
