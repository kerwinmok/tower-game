-- Changes the light and air to suit wherever the player is.

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local Floors = require(game:GetService("ReplicatedStorage").Shared.Floors)
local Air = require(script.Parent.Air)
local Zone = require(script.Parent.Zone)
local create = require(script.Parent.Create)

local Mood = {}

local LATITUDE, SOFTNESS = 38, 0.15 -- where the sun passes, and how soft its shadows are
local NO_WARMTH = Color3.new()
local BETWEEN_ZONES = 3 -- seconds the light takes to change on the way through the Sprawl

local tint

local function apply(duration)
	local floor = Floors.list[Players.LocalPlayer:GetAttribute("Area") or 0]
	local mood = if floor then floor.mood elseif Zone.now then Zone.now.mood else Floors.cityMood
	local info = TweenInfo.new(duration)
	TweenService:Create(Lighting, info, {
		ClockTime = mood.clock,
		Brightness = mood.brightness,
		Ambient = mood.ambient,
		OutdoorAmbient = mood.outdoor,
		EnvironmentDiffuseScale = mood.bounce,
		EnvironmentSpecularScale = mood.shine,
		ColorShift_Top = mood.warmth or NO_WARMTH,
	}):Play()
	TweenService:Create(Lighting.Atmosphere, info, {
		Density = mood.density,
		Offset = mood.offset or 0,
		Haze = mood.haze,
		Glare = mood.glare or 0,
		Color = mood.air,
		Decay = mood.decay or mood.air,
	}):Play()
	TweenService:Create(Lighting.Bloom, info, { Intensity = mood.bloom }):Play()
	Lighting.SunRays.Intensity = mood.rays or 0
	Lighting.GeographicLatitude = mood.latitude or LATITUDE
	Air.show(mood, floor == nil)
	TweenService:Create(tint, info, { TintColor = mood.tint, Contrast = mood.contrast, Saturation = mood.saturation }):Play()
end

function Mood.start()
	tint = create("ColorCorrectionEffect", { Name = "Mood" }, Lighting)
	Lighting.ShadowSoftness = SOFTNESS
	Lighting.Bloom.Size, Lighting.Bloom.Threshold = 34, 1.3
	Lighting.SunRays.Spread = 0.85
	Air.start()
	apply(0)
	Players.LocalPlayer:GetAttributeChangedSignal("Area"):Connect(function()
		apply(0.6)
	end)
	Zone.onChange(function()
		apply(BETWEEN_ZONES)
	end)
end

return Mood
