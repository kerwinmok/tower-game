--[[
	The screen that covers a trip between the Bastion and a floor. It goes along to the next
	server, where first/Arrive puts it back up at once, and stays until there is somewhere
	to stand.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TeleportService = game:GetService("TeleportService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local create = require(script.Parent.Create)
local Ui = require(script.Parent.Ui)
local Floors = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Floors"))

local rgb, kp = Color3.fromRGB, NumberSequenceKeypoint.new
local WHITE, LOBBY_GLOW, TALLEST = Color3.new(1, 1, 1), rgb(150, 210, 255), 900
local LONGEST = 30 -- seconds; whatever goes wrong, nobody is left looking at this for good

-- Tall slanted panels behind the card, different per area: { x, width, angle, transparency, accented }.
local MOTIFS = {
	[0] = { { 0.14, 210, -14, 0.74 }, { 0.25, 48, -14, 0.9, true }, { 0.75, 48, 14, 0.9, true }, { 0.86, 210, 14, 0.74 } },
	[1] = { { 0.12, 120, 18, 0.76 }, { 0.64, 190, 18, 0.72 }, { 0.76, 36, 18, 0.89, true }, { 0.89, 130, 18, 0.78 } },
	[2] = { { 0.18, 230, -22, 0.72 }, { 0.34, 58, -22, 0.9, true }, { 0.78, 170, 12, 0.76 }, { 0.88, 44, -22, 0.8 } },
	[3] = { { 0.11, 88, -8, 0.74 }, { 0.21, 28, -8, 0.89, true }, { 0.5, 160, -8, 0.82 }, { 0.79, 28, 8, 0.89, true }, { 0.89, 88, 8, 0.74 } },
}

local FADE_ENDS = NumberSequence.new({ kp(0, 1), kp(0.25, 0), kp(0.75, 0), kp(1, 1) })
local LIGHT_FADE = NumberSequence.new({ kp(0, 1), kp(0.28, 0.1), kp(0.5, 0), kp(0.72, 0.1), kp(1, 1) })

local TravelScreen = {}
local active = nil -- the one that is up

-- Fits both a phone (800x360) and a 1920x1080 screen to the same layout.
local function fitScale()
	local camera = Workspace.CurrentCamera
	local size = if camera then camera.ViewportSize else Vector2.zero
	if size.X <= 1 or size.Y <= 1 then return Ui.scale end
	return math.clamp(math.min(size.Y / TALLEST, size.X / 1280), 0.5, 1.6)
end

local function addMotif(parent, area, accent)
	for _, panel in MOTIFS[area] or MOTIFS[0] do
		local tint = panel[5]
		local slab = Ui.frame({
			AnchorPoint = Ui.CENTRE, Position = UDim2.fromScale(panel[1], 0.5), Size = UDim2.new(0, panel[2], 1.7, 0),
			Rotation = panel[3], BackgroundColor3 = if tint then accent else Ui.RAISED, BackgroundTransparency = panel[4], ZIndex = 1,
		}, parent)
		create("UIGradient", { Rotation = 90, Transparency = FADE_ENDS }, slab)
		local stroke = Ui.stroke(slab, if tint then accent else Ui.GREY, 1)
		stroke.Transparency = if tint then 0.76 else 0.86
		create("UIGradient", { Rotation = 90, Transparency = FADE_ENDS }, stroke)
	end
end

local function addSteps(parent, sections, accent)
	local count = #sections
	local row = Ui.frame({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 198), Size = UDim2.fromOffset(820, 78), BackgroundTransparency = 1, ZIndex = 3 }, parent)
	Ui.frame({ Position = UDim2.new(0.5 / count, 0, 0, 14), Size = UDim2.new(1 - 1 / count, 0, 0, 1), BackgroundColor3 = Ui.GREY, ZIndex = 1 }, row)
	for index, name in sections do
		local x, first = (index - 0.5) / count, index == 1
		local badge = Ui.frame({ AnchorPoint = Ui.CENTRE, Position = UDim2.new(x, 0, 0, 14), Size = UDim2.fromOffset(28, 28), BackgroundColor3 = Ui.DARK, ZIndex = 2 }, row)
		Ui.stroke(badge, if first then accent else Ui.GREY, 1)
		Ui.label({ Size = UDim2.fromScale(1, 1), Font = Ui.HEAD, TextSize = 11, TextColor3 = if first then accent else Ui.SOFT, Text = string.format("%02d", index) }, badge)
		Ui.label({
			AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(x, 0, 0, 38), Size = UDim2.fromOffset(188, 36),
			Font = Ui.BOLD, TextSize = 14, TextColor3 = if first then Ui.WHITE else Ui.SOFT,
			TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, Text = name,
		}, row)
	end
end

local function stop(state)
	if state.fade then state.fade:Cancel() end
	if state.slide then state.slide:Cancel() end
	if state.resize then state.resize:Disconnect() end
	state.gui:Destroy()
end

-- Returns an unparented ScreenGui that looks finished with no script running,
-- because TeleportService:SetTeleportGui copies it and scripts inside do not run.
function TravelScreen.build(area)
	local info = Floors.list[area]
	local accent = if info then info.glow else LOBBY_GLOW
	local gui = create("ScreenGui", { Name = "TravelScreen", IgnoreGuiInset = true, ResetOnSpawn = false, DisplayOrder = 50, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, nil)
	create("UIScale", { Scale = fitScale() }, gui)

	-- CanvasGroup fades the whole screen as one layer without seams.
	local canvas = create("CanvasGroup", { Name = "Root", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0 }, gui)
	local backdrop = Ui.frame({ Name = "Backdrop", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, ClipsDescendants = true }, canvas)
	create("UIGradient", { Rotation = 90, Color = ColorSequence.new(rgb(16, 19, 24), rgb(8, 10, 12)) }, backdrop)
	addMotif(backdrop, area, accent)

	local border = Ui.frame({ Position = UDim2.fromOffset(24, 24), Size = UDim2.new(1, -48, 1, -48), BackgroundTransparency = 1, ZIndex = 2 }, backdrop)
	Ui.stroke(border, Ui.GREY, 1).Transparency = 0.72

	local content = Ui.frame({
		AnchorPoint = Ui.CENTRE, Position = UDim2.fromScale(0.5, 0.47),
		Size = UDim2.fromOffset(1040, if info then 280 else 170), BackgroundTransparency = 1, ZIndex = 3,
	}, backdrop)
	Ui.frame({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromOffset(36, 2), BackgroundColor3 = accent }, content)
	Ui.label({
		Position = UDim2.fromOffset(0, 14), Size = UDim2.new(1, 0, 0, 22), Font = Ui.HEAD, TextSize = 15,
		TextColor3 = accent, Text = if info then "FLOOR " .. area else "THE BASTION",
	}, content)
	Ui.label({
		Position = UDim2.fromOffset(0, 44), Size = UDim2.new(1, 0, 0, 60), Font = Ui.HEAD,
		TextSize = if info then 48 else 36, TextColor3 = Ui.WHITE,
		Text = if info then string.upper(info.name) else "RETURNING TO THE LOBBY",
	}, content)
	local rule = Ui.frame({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 114), Size = UDim2.fromOffset(240, 1), BackgroundColor3 = Ui.GREY }, content)
	create("UIGradient", { Transparency = FADE_ENDS }, rule)
	Ui.label({
		AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 128), Size = UDim2.fromOffset(760, 40),
		Font = Ui.TEXT, TextSize = 18, TextColor3 = Ui.SOFT, TextWrapped = true,
		Text = if info then info.about else "Your progress is saved.",
	}, content)
	if info and info.sections then addSteps(content, info.sections, accent) end

	local track = Ui.frame({
		Name = "Track", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -54),
		Size = UDim2.fromOffset(640, 3), BackgroundColor3 = Ui.RAISED, ClipsDescendants = true, ZIndex = 3,
	}, backdrop)
	-- Place the light visibly on the track so a static TeleportGui copy looks active.
	local light = Ui.frame({ Name = "Light", Position = UDim2.fromScale(0.35, 0), Size = UDim2.fromScale(0.3, 1), BackgroundColor3 = WHITE }, track)
	create("UIGradient", {
		Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, accent), ColorSequenceKeypoint.new(0.5, accent:Lerp(Ui.WHITE, 0.55)), ColorSequenceKeypoint.new(1, accent) }),
		Transparency = LIGHT_FADE,
	}, light)
	return gui
end

-- Keeps one going: the light slides, and it fits the window.
local function run(gui, area)
	local canvas, scale = gui.Root, gui:FindFirstChildOfClass("UIScale")
	local light = canvas.Backdrop.Track.Light
	local fade = TweenService:Create(canvas, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { GroupTransparency = 0 })
	light.Position = UDim2.fromScale(-0.32, 0)
	local slide = TweenService:Create(light, TweenInfo.new(1.5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1), { Position = UDim2.fromScale(1.02, 0) })
	local camera = Workspace.CurrentCamera
	local resize = if camera then camera:GetPropertyChangedSignal("ViewportSize"):Connect(function() scale.Scale = fitScale() end) else nil
	local state = { area = area, gui = gui, canvas = canvas, fade = fade, slide = slide, resize = resize, hiding = false }
	active = state
	fade:Play()
	slide:Play()
	task.delay(LONGEST, function()
		if active == state then TravelScreen.hide() end
	end)
end

function TravelScreen.show(area)
	if active and active.area == area and not active.hiding then return end
	if active then stop(active) end
	local gui = TravelScreen.build(area)
	gui.Root.GroupTransparency = 1
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	run(gui, area)
end

-- For a trip that starts now: the next server gets a copy.
function TravelScreen.leave(area)
	TravelScreen.show(area)
	TeleportService:SetTeleportGui(TravelScreen.build(area))
end

-- Takes over the copy that the last server sent along, if there is one.
function TravelScreen.arrive()
	-- first/Arrive may not have got to it yet, so this looks in both places.
	local screens = Players.LocalPlayer:WaitForChild("PlayerGui")
	local gui = screens:FindFirstChild("TravelScreen") or TeleportService:GetArrivingTeleportGui()
	if gui then
		gui.Parent = screens
		run(gui, nil)
	end
end

function TravelScreen.hide()
	if not active or active.hiding then return end
	local state = active
	state.hiding = true
	if state.fade then state.fade:Cancel() end
	local fade = TweenService:Create(state.canvas, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { GroupTransparency = 1 })
	state.fade = fade
	fade.Completed:Once(function(playback)
		if playback == Enum.PlaybackState.Completed then
			stop(state)
			if active == state then active = nil end
		end
	end)
	fade:Play()
end

return TravelScreen
