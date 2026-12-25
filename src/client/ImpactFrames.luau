--[[
	The anime-style hit: a white frame with black silhouettes, a black frame with
	a white slash across it, then a quick fade back to normal.

	Flash safety: each use is a single white-to-black change. Within 1.5 seconds
	of the last one, with Reduced Motion on, or with flashes turned off in the
	settings, only the line is shown.
]]

local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Shared = game:GetService("ReplicatedStorage").Shared
local Config = require(Shared.Config)
local Elements = require(Shared.Elements)
local Settings = require(script.Parent.Settings)
local create = require(script.Parent.Create)

local WHITE_UNTIL, BLACK_UNTIL, END = 0.065, 0.145, 0.34
local FLASH_GAP = 1.5

local ImpactFrames = {}

local color, gui, line, core, dimmer
local pace = 1 -- ultimates hold each frame a little longer
local silhouettes = {}
local startTime
local calm = false -- this one plays without its flashes
local lastFlash = -math.huge
local dimFrom, dimUntil = 0, 0

local function newLine(thickness, tint, order)
	local frame = create("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(1.6, 0, 0, thickness),
		BackgroundColor3 = tint,
		BorderSizePixel = 0,
		ZIndex = order,
	}, gui)
	create("UIGradient", { -- pointed at both ends
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.3, 0.1),
			NumberSequenceKeypoint.new(0.5, 0),
			NumberSequenceKeypoint.new(0.7, 0.1),
			NumberSequenceKeypoint.new(1, 1),
		}),
	}, frame)
	return frame
end

local function finish()
	startTime = nil
	color.Enabled = false
	gui.Enabled = false
	for _, highlight in silhouettes do
		highlight.Enabled = false
		highlight.Adornee = nil
	end
end

local function update()
	local now = os.clock()
	local dim = math.clamp(math.min((now - dimFrom) / 0.25, (dimUntil - now) / 0.12), 0, 1)
	dimmer.Enabled = dim > 0
	dimmer.Brightness, dimmer.Saturation, dimmer.Contrast = -0.05 * dim, -0.7 * dim, 0.14 * dim

	if not startTime then
		return
	end
	local elapsed = (now - startTime) / pace
	if elapsed >= END then
		finish()
		return
	end

	local fade = math.clamp((elapsed - BLACK_UNTIL) / (END - BLACK_UNTIL), 0, 1)
	local white, black = elapsed < WHITE_UNTIL, elapsed >= WHITE_UNTIL and elapsed < BLACK_UNTIL

	color.Enabled = not calm
	if white then
		color.Saturation, color.Contrast, color.Brightness = -1, 1.5, 0.55
	elseif black then
		color.Saturation, color.Contrast, color.Brightness = -1, 1, -0.75
	else
		color.Saturation, color.Contrast, color.Brightness = -(1 - fade), 0.6 * (1 - fade), 0.12 * (1 - fade)
	end
	for _, highlight in silhouettes do
		highlight.Enabled = highlight.Adornee ~= nil and (white or black) and not calm
		highlight.OutlineColor = if black then Color3.new(1, 1, 1) else Color3.new(0, 0, 0)
	end

	line.Visible = black or fade > 0 or calm
	core.Visible = line.Visible
	local width = if black then 1 else (1 - fade) ^ 2
	line.Size = UDim2.new(1.6, 0, 0, 26 * width)
	core.Size = UDim2.new(1.6, 0, 0, 9 * width)
	line.BackgroundTransparency = if calm then 0.6 else 0.35 + fade * 0.6
end

-- Drains the colour from the world while an ultimate builds up.
function ImpactFrames.dim(duration)
	dimFrom, dimUntil = os.clock(), os.clock() + duration
end

-- Brings the colour back at once, when an ultimate is cut short.
function ImpactFrames.clear()
	dimUntil = 0
end

-- models are the buildings to turn into silhouettes.
function ImpactFrames.play(side, models, slowness)
	pace = slowness or 1
	calm = GuiService.ReducedMotionEnabled or not Settings.get("flashes") or os.clock() - lastFlash < FLASH_GAP
	if not calm then
		lastFlash = os.clock()
	end
	for index, highlight in silhouettes do
		highlight.Adornee = models[index]
	end
	-- Lines up with the cut, because the cut passes through the camera.
	line.Rotation = side * Config.Slash.Roll
	core.Rotation = line.Rotation
	line.BackgroundColor3 = Elements.of(Players.LocalPlayer:GetAttribute("Element")).color
	gui.Enabled = true
	startTime = os.clock()
	update()
end

function ImpactFrames.start()
	dimmer = create("ColorCorrectionEffect", { Name = "UltimateDim", Enabled = false }, Lighting)
	color = create("ColorCorrectionEffect", { Name = "ImpactFrame", Enabled = false }, Lighting)
	gui = create("ScreenGui", {
		Name = "ImpactFrame",
		IgnoreGuiInset = true,
		ResetOnSpawn = false,
		DisplayOrder = 10,
		Enabled = false,
	}, Players.LocalPlayer:WaitForChild("PlayerGui"))
	line = newLine(26, Color3.fromRGB(150, 235, 255), 1)
	core = newLine(9, Color3.new(1, 1, 1), 2)
	for index = 1, 2 do
		silhouettes[index] = create("Highlight", {
			Name = "Silhouette" .. index,
			FillColor = Color3.new(0, 0, 0),
			FillTransparency = 0,
			OutlineTransparency = 0,
			DepthMode = Enum.HighlightDepthMode.Occluded,
			Enabled = false,
		}, gui)
	end
	RunService:BindToRenderStep("ImpactFrames", Enum.RenderPriority.Last.Value, update)
end

return ImpactFrames
