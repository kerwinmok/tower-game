-- Changes the light and air to suit wherever the player is.

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local Floors = require(game:GetService("ReplicatedStorage").Shared.Floors)
local create = require(script.Parent.Create)

local Mood = {}

local tint

local function apply(duration)
	local floor = Floors.list[Players.LocalPlayer:GetAttribute("Area") or 0]
	local mood = if floor then floor.mood else Floors.cityMood
	local info = TweenInfo.new(duration)
	TweenService:Create(Lighting, info, {
		ClockTime = mood.clock,
		Brightness = mood.brightness,
		Ambient = mood.ambient,
		OutdoorAmbient = mood.outdoor,
		EnvironmentDiffuseScale = mood.bounce,
		EnvironmentSpecularScale = mood.shine,
	}):Play()
	TweenService:Create(Lighting.Atmosphere, info, { Density = mood.density, Haze = mood.haze, Color = mood.air, Decay = mood.air }):Play()
	TweenService:Create(tint, info, { TintColor = mood.tint, Contrast = mood.contrast, Saturation = mood.saturation }):Play()
end

function Mood.start()
	tint = create("ColorCorrectionEffect", { Name = "Mood" }, Lighting)
	apply(0)
	Players.LocalPlayer:GetAttributeChangedSignal("Area"):Connect(function()
		apply(0.6)
	end)
end

return Mood
