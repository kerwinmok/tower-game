--[[
	A cut in a cutscene, hidden behind a few broad strokes of paint that are swept across the
	picture. They cover everything for a moment, and the shot changes behind them.

	It is a big bright flash, so people with Reduced Motion on, or with flashes turned off in
	the settings, get a plain cut instead.
]]

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")

local Frames = require(script.Parent.Frames)
local Settings = require(script.Parent.Settings)
local create = require(script.Parent.Create)

local LASTS = 0.24
local STROKES = 26
local INK = Color3.fromRGB(12, 14, 20)
local WHITE = Color3.new(1, 1, 1)

-- LEAD is how long before the cut it has to start.
local Smear = { LEAD = 0.09 }

local gui
local strokes = {}

--[[
	color is the element's. turn is the way it goes, in degrees: 0 sweeps to the right, and
	90 down.
]]
function Smear.play(color, turn)
	if not gui or GuiService.ReducedMotionEnabled or not Settings.get("flashes") then
		return
	end
	gui.Enabled = true
	local sweep = gui.Sweep
	sweep.Rotation = turn or -14
	local paints = { WHITE, color, WHITE, color:Lerp(WHITE, 0.55), INK }
	for index, stroke in strokes do
		stroke.wait = math.random() * 0.2
		stroke.y = (index - 0.5) / STROKES + (math.random() - 0.5) * 0.05
		local isThin = index % 3 == 0 -- stray bristles, over the broad ones
		stroke.frame.Size = UDim2.fromScale(1.35 + math.random() * 0.6, if isThin then 0.004 + math.random() * 0.012 else (2 + math.random() * 2.4) / STROKES)
		stroke.frame.Rotation = (math.random() - 0.5) * 4
		stroke.frame.BackgroundColor3 = paints[if index % 6 == 0 then 5 else math.random(1, 4)]
		stroke.frame.ZIndex = if isThin then 7 else math.random(1, 6)
	end
	Frames.run(LASTS, function(progress)
		for _, stroke in strokes do
			local share = math.clamp((progress - stroke.wait) / (1 - 0.2), 0, 1)
			-- Quick at both ends and slow in the middle, where it covers everything.
			local along = share * 2 - 1
			stroke.frame.Position = UDim2.fromScale(0.5 + 1.75 * (0.3 * along + 0.7 * along ^ 3), stroke.y)
		end
	end, function()
		gui.Enabled = false
	end)
end

function Smear.start()
	gui = create("ScreenGui", { Name = "Smear", IgnoreGuiInset = true, ResetOnSpawn = false, DisplayOrder = 9, Enabled = false }, Players.LocalPlayer:WaitForChild("PlayerGui"))
	local sweep = create("Frame", { Name = "Sweep", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1.3, 1.3), SizeConstraint = Enum.SizeConstraint.RelativeXX, BackgroundTransparency = 1 }, gui)
	for index = 1, STROKES do
		local frame = create("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(-2, 0), BorderSizePixel = 0 }, sweep)
		create("UIGradient", { -- dry at the ends, like a brush
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.07, 0.5), NumberSequenceKeypoint.new(0.16, 0), NumberSequenceKeypoint.new(0.86, 0),
				NumberSequenceKeypoint.new(0.94, 0.6), NumberSequenceKeypoint.new(1, 1),
			}),
		}, frame)
		strokes[index] = { frame = frame, wait = 0, y = 0 }
	end
end

return Smear
