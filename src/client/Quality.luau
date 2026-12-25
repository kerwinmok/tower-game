--[[
	Graphics quality. High is everything, Medium drops the costliest lighting, and
	Low is for phones and older computers: no extra effects, no shadows, still cloth
	and far fewer particles.
]]

local Lighting = game:GetService("Lighting")

local Settings = require(script.Parent.Settings)

local LEVELS = {
	High = { particles = 1, chips = 90, lights = 6, bodies = 280, cloth = true, shadows = true, bloom = true, rays = true },
	Medium = { particles = 0.7, chips = 50, lights = 3, bodies = 200, cloth = true, shadows = true, bloom = true, rays = false },
	Low = { particles = 0.35, chips = 18, lights = 0, bodies = 130, cloth = false, shadows = false, bloom = false, rays = false },
}

local Quality = { now = LEVELS.High }

local function apply()
	local level = table.clone(LEVELS[Settings.get("quality")])
	level.particles *= Settings.get("effects")
	level.lights = if Settings.get("lights") then level.lights else 0
	Quality.now = level
end

function Quality.start()
	Settings.watch("effects", apply)
	Settings.watch("lights", apply)
	Settings.watch("quality", function()
		apply()
		local level = Quality.now
		Lighting.GlobalShadows = level.shadows
		Lighting.Bloom.Enabled = level.bloom
		Lighting.SunRays.Enabled = level.rays
	end)
end

return Quality
