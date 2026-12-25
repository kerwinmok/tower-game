-- Short messages that slide in on the right, and big ones across the middle.

local TweenService = game:GetService("TweenService")

local Client = script.Parent.Parent
local Ui = require(Client.Ui)

local OUT, IN = Enum.EasingDirection.Out, Enum.EasingDirection.In
local QUAD, QUINT = Enum.EasingStyle.Quad, Enum.EasingStyle.Quint
local STAYS, BANNER_STAYS = 2.6, 2.6

local Messages = {}

local toasts, banner, bannerSub, wings
local bannerEnds = 0

local function tween(instance, seconds, style, direction, goal, delay)
	TweenService:Create(instance, TweenInfo.new(seconds, style, direction, 0, false, delay or 0), goal):Play()
end

-- They have a layer of their own, so they also show over a menu.
function Messages.build()
	local gui = Ui.screen("Messages", 25)
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	Messages.gui = gui
	toasts = Ui.frame({ Name = "Toasts", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 150), Size = UDim2.fromOffset(340, 300), BackgroundTransparency = 1 }, gui)
	Ui.list(toasts, 6)

	banner = Ui.label({ Name = "Banner", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.2), Size = UDim2.new(1, 0, 0, 56), Font = Ui.HEAD, TextTransparency = 1 }, gui)
	bannerSub = Ui.label({ Name = "BannerSub", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.2, 72), Size = UDim2.new(1, 0, 0, 26), TextSize = 20, TextTransparency = 1, TextStrokeTransparency = 1 }, gui)
	wings = {}
	for index = 1, 2 do
		wings[index] = Ui.frame({ Name = "Wing", AnchorPoint = Vector2.new(if index == 1 then 1 else 0, 0), Position = UDim2.new(0.5, 0, 0.2, 63), Size = UDim2.fromOffset(0, 2), BackgroundTransparency = 1 }, gui)
	end
end

function Messages.toast(text, color)
	local holder = Ui.frame({ Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = -math.floor(os.clock() * 100) }, toasts)
	local plate = Ui.frame({ Position = UDim2.fromOffset(340, 0), Size = UDim2.fromOffset(316, 34), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = Ui.PANEL, BackgroundTransparency = 0.12 }, holder)
	local strip = Ui.frame({ Size = UDim2.new(0, 4, 1, 0), BackgroundColor3 = color or Ui.WHITE }, plate)
	local words = Ui.label({ Position = UDim2.fromOffset(16, 8), Size = UDim2.new(1, -26, 0, 18), AutomaticSize = Enum.AutomaticSize.Y, TextSize = 15, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, Text = text }, plate)
	tween(plate, 0.22, QUINT, OUT, { Position = UDim2.fromOffset(0, 0) })
	tween(plate, 0.4, QUAD, IN, { BackgroundTransparency = 1 }, STAYS)
	tween(strip, 0.4, QUAD, IN, { BackgroundTransparency = 1 }, STAYS)
	tween(words, 0.4, QUAD, IN, { TextTransparency = 1 }, STAYS)
	task.delay(STAYS + 0.5, holder.Destroy, holder)
end

-- One that waits comes after the message that is there, instead of taking its place.
function Messages.banner(title, subtitle, color, waits)
	local left = bannerEnds - os.clock()
	if waits and left > 0 then
		task.delay(left, Messages.banner, title, subtitle, color, true)
		return
	end
	bannerEnds = os.clock() + BANNER_STAYS
	color = color or Ui.WHITE
	banner.Text, bannerSub.Text = title, subtitle or ""
	banner.TextColor3 = color
	banner.TextSize, banner.TextTransparency, banner.TextStrokeTransparency = 58, 0, 0.6
	bannerSub.TextTransparency, bannerSub.TextStrokeTransparency = 0, 0.6
	tween(banner, 0.28, QUINT, OUT, { TextSize = 38 })
	for _, text in { banner, bannerSub } do
		tween(text, 0.5, QUAD, IN, { TextTransparency = 1, TextStrokeTransparency = 1 }, BANNER_STAYS - 0.6)
	end
	for _, wing in wings do
		wing.BackgroundColor3, wing.BackgroundTransparency, wing.Size = color, 0, UDim2.fromOffset(0, 2)
		tween(wing, 0.5, QUINT, OUT, { Size = UDim2.fromOffset(240, 2) })
		tween(wing, 0.5, QUAD, IN, { BackgroundTransparency = 1 }, BANNER_STAYS - 0.6)
	end
end

return Messages
