-- The look shared by the HUD and every menu, and which menu is open.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local create = require(script.Parent.Create)

local rgb = Color3.fromRGB

-- Matt obsidian: near-black plates with one corner cut off, thin steel lines, and colour
-- only where it means something. BLUE is for what is chosen or in use.
local Ui = {
	BLUE = rgb(125, 211, 252), WHITE = rgb(236, 240, 244), DARK = rgb(11, 13, 16), PANEL = rgb(18, 21, 25), RAISED = rgb(33, 38, 45),
	GREY = rgb(66, 74, 85), SOFT = rgb(158, 168, 181), GREEN = rgb(134, 214, 150), ORANGE = rgb(251, 146, 60), RED = rgb(239, 84, 74),
	GOLD = rgb(253, 224, 128), BUY = rgb(38, 92, 66), USED = rgb(36, 74, 94),
	HEAD = Enum.Font.Michroma, HEAVY = Enum.Font.BuilderSansExtraBold, BOLD = Enum.Font.BuilderSansBold, TEXT = Enum.Font.BuilderSansMedium,
	CENTRE = Vector2.new(0.5, 0.5),
	scale = 1, -- of everything on screen
}

local TALLEST = 900 -- the screen height everything is drawn for
local SLANT = 30 -- degrees that the end of a slanted bar leans

function Ui.label(properties, parent)
	local text = create("TextLabel", {
		BackgroundTransparency = 1, Font = Ui.BOLD, TextColor3 = Ui.WHITE, TextSize = 14, Text = "",
	}, nil)
	for name, value in properties do
		text[name] = value
	end
	text.Parent = parent
	return text
end

local MOST_ROUND = 3 -- corners are sharp in this style

function Ui.rounded(instance, radius)
	create("UICorner", { CornerRadius = UDim.new(0, math.min(radius, MOST_ROUND)) }, instance)
	return instance
end

function Ui.frame(properties, parent)
	properties.BorderSizePixel = 0
	return create("Frame", properties, parent)
end

function Ui.stroke(instance, color, thickness)
	return create("UIStroke", { Color = color, Thickness = thickness or 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, instance)
end

function Ui.button(properties, parent)
	local button = create("TextButton", {
		BackgroundColor3 = Ui.RAISED, BorderSizePixel = 0, Font = Ui.BOLD, TextSize = 16, TextColor3 = Ui.WHITE, Text = "",
	}, nil)
	for name, value in properties do
		button[name] = value
	end
	Ui.rounded(button, 8)
	button.Parent = parent
	return button
end

-- See-through past the middle. How far along a gradient the middle is does not depend on
-- the shape of what it is on, so that is where the step has to be.
local STEP = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(0.504, 1), NumberSequenceKeypoint.new(1, 1),
})

--[[
	Cuts the bottom right corner off something, cut pixels along each side. A gradient with
	a hard step is moved until the step is where the cut has to be, so it works for any size
	and for an outline.
]]
function Ui.cut(instance, cut, stroke)
	local gradients = { create("UIGradient", { Rotation = 45, Transparency = STEP }, instance) }
	if stroke then
		gradients[2] = create("UIGradient", { Rotation = 45, Transparency = STEP }, stroke)
	end
	local function fit()
		local size = instance.AbsoluteSize / Ui.scale
		if size.X > 0 then
			for _, gradient in gradients do
				Ui.set(gradient, "Offset", Vector2.new(((size.X + size.Y) / 2 - cut) / size.X, 0))
			end
		end
	end
	instance:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	fit()
end

-- Colours a plate from one colour on the left to another at the cut corner.
function Ui.shade(plate, from, to)
	plate.BackgroundColor3 = Color3.new(1, 1, 1)
	plate:FindFirstChildOfClass("UIGradient").Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, from), ColorSequenceKeypoint.new(0.5, to), ColorSequenceKeypoint.new(1, to) })
end

-- A plate with that corner cut off and a thin line all around. Returns it and a function
-- that colours the line. class can be "TextButton".
function Ui.plate(properties, cut, parent, class)
	local plate = create(class or "Frame", { BorderSizePixel = 0, BackgroundColor3 = Ui.PANEL, BackgroundTransparency = 0.08 }, nil)
	if class then
		plate.Text, plate.AutoButtonColor = "", false
	end
	for name, value in properties do
		plate[name] = value
	end
	local stroke = Ui.stroke(plate, Ui.GREY, 1)
	local slope = Ui.frame({
		Name = "Slope", AnchorPoint = Ui.CENTRE, Position = UDim2.new(1, -cut / 2, 1, -cut / 2), Size = UDim2.fromOffset(cut * math.sqrt(2) + 1, 1.5), Rotation = -45, BackgroundColor3 = Ui.GREY,
	}, plate)
	plate.Parent = parent
	Ui.cut(plate, cut, stroke)
	return plate, function(color, transparency)
		Ui.set(stroke, "Color", color)
		Ui.set(slope, "BackgroundColor3", color)
		Ui.set(stroke, "Transparency", transparency or 0)
		Ui.set(slope, "BackgroundTransparency", transparency or 0)
	end
end

-- A heading in wide letters, with a short bright line in front of it.
function Ui.heading(text, position, parent, color)
	Ui.frame({ Position = position + UDim2.fromOffset(0, 5), Size = UDim2.fromOffset(3, 14), BackgroundColor3 = color or Ui.BLUE }, parent)
	return Ui.label({ Position = position + UDim2.fromOffset(13, 0), Size = UDim2.fromOffset(400, 24), Font = Ui.HEAD, TextSize = 16, TextXAlignment = Enum.TextXAlignment.Left, Text = text }, parent)
end

-- A bar that fills from the left. Returns the filled part; its parent is the back.
function Ui.bar(properties, color, parent)
	properties.BackgroundColor3 = rgb(40, 45, 53)
	local back = Ui.rounded(Ui.frame(properties, parent), 5)
	local fill = Ui.rounded(Ui.frame({ Size = UDim2.fromScale(1, 1), BackgroundColor3 = color }, back), 5)
	create("UIGradient", { Rotation = 90, Color = ColorSequence.new(rgb(255, 255, 255), rgb(205, 208, 214)) }, fill)
	return fill
end

--[[
	A bar whose right end is slanted. Its size has to be in pixels. show(share)
	fills it from 0 to 1, trail(share) sets a pale layer behind that, and tint(color)
	colours the filled part.
]]
function Ui.slantedBar(properties, from, to, parent)
	local width, height = properties.Size.X.Offset, properties.Size.Y.Offset
	local lean = height * math.tan(math.rad(SLANT))
	properties.BackgroundTransparency = 1
	local holder = Ui.frame(properties, parent)

	-- A hard step in a turned gradient cuts the end off at an angle. Moving the
	-- gradient moves the cut.
	local function layer(grow, left, right, transparency)
		local frame = Ui.frame({ Position = UDim2.fromOffset(-grow, -grow), Size = UDim2.new(1, grow * 2, 1, grow * 2), BackgroundColor3 = Ui.WHITE }, holder)
		local gradient = create("UIGradient", {
			Rotation = SLANT,
			Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, left), ColorSequenceKeypoint.new(0.5, right), ColorSequenceKeypoint.new(1, right) }),
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, transparency), NumberSequenceKeypoint.new(0.5, transparency),
				NumberSequenceKeypoint.new(0.502, 1), NumberSequenceKeypoint.new(1, 1),
			}),
		}, frame)
		return function(share)
			Ui.set(frame, "Visible", share > 0)
			Ui.set(gradient, "Offset", Vector2.new((lean / 2 + (width - lean) * share) / width - 0.5, 0))
		end, frame
	end
	layer(2, Ui.DARK, Ui.DARK, 0.3)(1)
	layer(0, rgb(58, 65, 75), rgb(44, 50, 59), 0.3)(1)
	local trail = layer(0, rgb(255, 150, 120), rgb(255, 150, 120), 0.15)
	local show, filled = layer(0, from, to, 0)
	local bar = { holder = holder, trail = trail, show = show }
	function bar.tint(color)
		Ui.set(filled, "BackgroundColor3", color)
	end
	bar.trail(0)
	bar.show(0)
	return bar
end

-- A square standing on its corner, size pixels from tip to tip.
function Ui.diamond(properties, size, parent)
	local side = math.round(size / math.sqrt(2))
	properties.AnchorPoint = Ui.CENTRE
	properties.Position = properties.Position or UDim2.fromScale(0.5, 0.5)
	properties.Size = UDim2.fromOffset(side, side)
	properties.Rotation = 45
	return Ui.rounded(Ui.frame(properties, parent), 4)
end

-- A key to press, drawn as a small key cap.
function Ui.keyCap(properties, parent)
	local cap = Ui.label({
		AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(10, 18), BackgroundTransparency = 0, BackgroundColor3 = Ui.WHITE,
		Font = Ui.HEAVY, TextSize = 13, TextColor3 = Ui.DARK,
	}, nil)
	for name, value in properties do
		cap[name] = value
	end
	create("UIPadding", { PaddingLeft = UDim.new(0, 5), PaddingRight = UDim.new(0, 5) }, cap)
	Ui.rounded(cap, 5)
	cap.Parent = parent
	return cap
end

-- Darkens a corner of the screen, so what is drawn there can be read over
-- anything. There is no edge to see, because it is clear by the line between its
-- two other corners. side is 0 for the left and 1 for the right.
function Ui.cornerShade(side, width, height, parent)
	local shade = Ui.frame({
		Name = "Shade", AnchorPoint = Vector2.new(side, 1), Position = UDim2.fromScale(side, 1), Size = UDim2.fromOffset(width, height), BackgroundColor3 = rgb(6, 7, 9), ZIndex = 0,
	}, parent)
	local steep = math.deg(math.atan2(width, height))
	create("UIGradient", {
		Rotation = if side == 0 then -steep else steep - 180,
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.25), NumberSequenceKeypoint.new(0.25, 0.55), NumberSequenceKeypoint.new(0.5, 1), NumberSequenceKeypoint.new(1, 1) }),
	}, shade)
	return shade
end

function Ui.list(parent, padding, properties)
	local layout = create("UIListLayout", { Padding = UDim.new(0, padding), SortOrder = Enum.SortOrder.LayoutOrder }, parent)
	for name, value in properties or {} do
		layout[name] = value
	end
	return layout
end

-- 12345 as "12,345".
function Ui.number(value)
	local text = tostring(math.floor(value))
	local grouped = string.reverse(string.gsub(string.reverse(text), "(%d%d%d)", "%1,"))
	return (string.gsub(grouped, "^,", ""))
end

-- The Shards symbol, at the left of whatever it is put in.
function Ui.shard(parent, size)
	local icon = Ui.frame({
		Name = "Shard", AnchorPoint = Ui.CENTRE, Position = UDim2.new(0, size + 8, 0.5, 0), Size = UDim2.fromOffset(size, size), Rotation = 45, BackgroundColor3 = Ui.WHITE,
	}, parent)
	create("UIGradient", { Rotation = 45, Color = ColorSequence.new(rgb(206, 240, 255), rgb(84, 150, 196)) }, icon)
	return icon
end

-- The player's Shards, for the corner of a menu. Returns a function to update it.
function Ui.balance(properties, parent)
	properties.Size = UDim2.fromOffset(140, 32)
	properties.BackgroundColor3 = Ui.DARK
	local pill = Ui.rounded(Ui.frame(properties, parent), 8)
	Ui.shard(pill, 12)
	local text = Ui.label({ Position = UDim2.fromOffset(38, 0), Size = UDim2.new(1, -50, 1, 0), TextSize = 16, TextXAlignment = Enum.TextXAlignment.Right }, pill)
	return function()
		text.Text = Ui.number(Players.LocalPlayer:GetAttribute("Shards") or 0)
	end
end

-- A layer of the screen that grows and shrinks with it.
function Ui.screen(name, order)
	local gui = create("ScreenGui", { Name = name, IgnoreGuiInset = true, ResetOnSpawn = false, DisplayOrder = order },
		Players.LocalPlayer:WaitForChild("PlayerGui"))
	local scale = create("UIScale", {}, gui)
	local function resize()
		local size = Workspace.CurrentCamera.ViewportSize
		scale.Scale = math.clamp(math.min(size.Y / TALLEST, size.X / 1280), 0.5, 1.6)
		Ui.scale = scale.Scale
	end
	Workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(resize)
	resize()
	return gui
end

-- Only changes what is different, because every change makes the screen redraw.
function Ui.set(instance, property, value)
	if instance[property] ~= value then
		instance[property] = value
	end
end

-- Menus ------------------------------------------------------------------------

local open = {} -- [name] = function that closes it
local listeners = {}

function Ui.isMenuOpen()
	return next(open) ~= nil
end

function Ui.onMenus(fn)
	table.insert(listeners, fn)
end

-- close is called if something else needs the menu gone. first is what a gamepad
-- starts on.
function Ui.opened(name, close, first)
	open[name] = close
	if first and UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
		GuiService.SelectedObject = first
	end
	for _, fn in listeners do
		fn(true)
	end
end

function Ui.closed(name)
	open[name] = nil
	GuiService.SelectedObject = nil
	for _, fn in listeners do
		fn(Ui.isMenuOpen())
	end
end

function Ui.closeAll()
	for _, close in table.clone(open) do
		close()
	end
end

return Ui
