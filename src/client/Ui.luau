-- The look shared by the HUD and every menu, and which menu is open.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local create = require(script.Parent.Create)

local rgb = Color3.fromRGB

local Ui = {
	BLUE = rgb(130, 230, 255), WHITE = rgb(255, 255, 255), DARK = rgb(16, 18, 26), PANEL = rgb(26, 29, 41), RAISED = rgb(42, 47, 64),
	GREY = rgb(74, 80, 98), SOFT = rgb(186, 194, 212), GREEN = rgb(120, 235, 130), ORANGE = rgb(255, 180, 70), RED = rgb(255, 84, 74),
	GOLD = rgb(255, 220, 110),
	CENTRE = Vector2.new(0.5, 0.5),
}

local TALLEST = 900 -- the screen height everything is drawn for

function Ui.label(properties, parent)
	local text = create("TextLabel", {
		BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextColor3 = Ui.WHITE, TextSize = 14, Text = "",
	}, nil)
	for name, value in properties do
		text[name] = value
	end
	text.Parent = parent
	return text
end

function Ui.rounded(instance, radius)
	create("UICorner", { CornerRadius = UDim.new(0, radius) }, instance)
	return instance
end

function Ui.frame(properties, parent)
	properties.BorderSizePixel = 0
	return create("Frame", properties, parent)
end

function Ui.stroke(instance, color, thickness)
	return create("UIStroke", { Color = color, Thickness = thickness or 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, instance)
end

function Ui.button(properties, parent)
	local button = create("TextButton", {
		BackgroundColor3 = Ui.RAISED, BorderSizePixel = 0, Font = Enum.Font.GothamBold, TextSize = 15, TextColor3 = Ui.WHITE, Text = "",
	}, nil)
	for name, value in properties do
		button[name] = value
	end
	Ui.rounded(button, 8)
	button.Parent = parent
	return button
end

-- A bar that fills from the left. Returns the filled part; its parent is the back.
function Ui.bar(properties, color, parent)
	properties.BackgroundColor3 = rgb(38, 42, 56)
	local back = Ui.rounded(Ui.frame(properties, parent), 5)
	local fill = Ui.rounded(Ui.frame({ Size = UDim2.fromScale(1, 1), BackgroundColor3 = color }, back), 5)
	create("UIGradient", { Rotation = 90, Color = ColorSequence.new(rgb(255, 255, 255), rgb(190, 190, 200)) }, fill)
	return fill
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
	create("UIGradient", { Rotation = 45, Color = ColorSequence.new(rgb(150, 245, 255), rgb(150, 110, 255)) }, icon)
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
