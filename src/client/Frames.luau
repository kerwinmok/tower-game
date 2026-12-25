-- One place that runs every short animation, instead of each effect listening to
-- every frame for itself.

local RunService = game:GetService("RunService")

local Frames = {}

local active = {}
local late = {}

--[[
	Calls step(progress) every frame, with progress going from 0 to 1, then
	finish(). Returns a handle: Frames.stop(handle) ends it early.
]]
function Frames.run(duration, step, finish)
	local entry = { started = os.clock(), duration = duration, step = step, finish = finish }
	table.insert(active, entry)
	return entry
end

function Frames.stop(entry)
	entry.duration = 0
end

-- Calls step(dt) every frame, once everything above has moved.
function Frames.always(step)
	table.insert(late, step)
end

function Frames.start()
	RunService.PreRender:Connect(function(dt)
		local now = os.clock()
		for index = #active, 1, -1 do
			local entry = active[index]
			local progress = if entry.duration > 0 then (now - entry.started) / entry.duration else 1
			local isDone = progress >= 1
			local ok, problem = true, nil
			if not isDone then
				ok, problem = pcall(entry.step, math.max(progress, 0))
			end
			if isDone or not ok then
				active[index] = active[#active]
				active[#active] = nil
				if entry.finish then
					task.spawn(entry.finish)
				end
				if not ok then
					warn("[Frames] " .. tostring(problem))
				end
			end
		end
		for _, step in late do
			step(dt)
		end
	end)
end

return Frames
