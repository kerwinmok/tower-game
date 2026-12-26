--[[
	Graphics quality. High is everything, Medium drops the costliest lighting, and
	Low is for phones and older computers: no extra effects, no shadows, still cloth
	and far fewer particles.

	Auto starts just below High and watches how long frames take. When the game cannot
	keep up it goes down a step, and when it has kept up for a while it tries one up again.
]]

local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Settings = require(script.Parent.Settings)

local LEVELS = {
	High = { particles = 1, chips = 90, lights = 6, bodies = 280, cloth = true, shadows = true, bloom = true, rays = true, clouds = true },
	Medium = { particles = 0.7, chips = 50, lights = 3, bodies = 200, cloth = true, shadows = true, bloom = true, rays = false, clouds = false },
	Low = { particles = 0.35, chips = 18, lights = 0, bodies = 130, cloth = false, shadows = false, bloom = false, rays = false, clouds = false },
}
-- What Auto moves through. Clouds cost more than anything else in the picture, so not even
-- the first step has them.
local STEPS = {
	{ particles = 1, chips = 90, lights = 6, bodies = 280, cloth = true, shadows = true, bloom = true, rays = true, clouds = false },
	{ particles = 0.75, chips = 60, lights = 4, bodies = 220, cloth = true, shadows = true, bloom = true, rays = true, clouds = false },
	{ particles = 0.5, chips = 36, lights = 2, bodies = 160, cloth = true, shadows = true, bloom = true, rays = false, clouds = false },
	LEVELS.Low,
}
local LOOK = 1.5 -- seconds of frames that are judged together
local SLOW, SLOWEST = 1 / 50, 1 / 32 -- seconds a frame may take; the last step waits for SLOWEST
local FINE = 1 / 57
local PATIENCE = 30 -- seconds without a slow stretch before it tries a step up...
local LONGER = 2 -- ...and how many times longer after each time that did not work out
local HITCH = 0.25 -- a frame this long is loading or another window, not the picture

local Quality = { now = LEVELS.High }

local step = 1

local function apply()
	local name = Settings.get("quality")
	local level = table.clone(if name == "Auto" then STEPS[step] else LEVELS[name] or LEVELS.High)
	level.particles *= Settings.get("effects")
	level.lights = if Settings.get("lights") then level.lights else 0
	Quality.now = level
	Lighting.GlobalShadows = level.shadows
	Lighting.Bloom.Enabled = level.bloom
	Lighting.SunRays.Enabled = level.rays
end

local function watchFrames()
	local total, count, slowFor, fineFor, patience, triedAt = 0, 0, 0, 0, PATIENCE, -math.huge
	RunService.PreRender:Connect(function(dt)
		if Settings.get("quality") ~= "Auto" or dt > HITCH then
			return
		end
		total += dt
		count += 1
		if total < LOOK then
			return
		end
		local usual = total / count
		total, count = 0, 0
		if usual > (if step == #STEPS - 1 then SLOWEST else SLOW) then
			slowFor, fineFor = slowFor + 1, 0
		else
			slowFor = 0
			fineFor = if usual < FINE then fineFor + LOOK else 0
		end
		if slowFor >= 2 and step < #STEPS then
			if os.clock() - triedAt < PATIENCE then -- the step up was too much
				patience *= LONGER
			end
			step += 1
		elseif fineFor >= patience and step > 1 then
			step -= 1
			triedAt = os.clock()
		else
			return
		end
		slowFor, fineFor = 0, 0
		apply()
		Workspace:SetAttribute("QualityStep", step) -- only to look at while testing
	end)
end

function Quality.start()
	Settings.watch("effects", apply)
	Settings.watch("lights", apply)
	Settings.watch("quality", apply)
	watchFrames()
end

return Quality
