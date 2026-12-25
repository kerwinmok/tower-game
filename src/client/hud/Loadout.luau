--[[
	The one weapon in hand and the one element in it, and above them a small key for each
	weapon there is. The plate and every line on it take the colour of the element.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Client = script.Parent.Parent
local Catalog = require(ReplicatedStorage.Shared.Catalog)
local Elements = require(ReplicatedStorage.Shared.Elements)
local Loadout = require(ReplicatedStorage.Shared.Loadout)
local Data = require(Client.Data)
local Icons = require(Client.Icons)
local Keybinds = require(Client.Keybinds)
local Ui = require(Client.Ui)
local create = require(Client.Create)

local LEFT = Enum.TextXAlignment.Left
local WIDTH, HEIGHT, SPOT = 262, 84, 34

local Badge = { WIDTH = WIDTH, HEIGHT = HEIGHT + SPOT + 8 }

local plate, line, strip, weaponName, stance, elementName, elementKey, weaponAt, elementAt
local weaponIcon, elementIcon
local spots = {}
local shown = ""

-- buttons gets the button of each action this makes.
function Badge.build(parent, buttons)
	local frame = Ui.frame({ Name = "Loadout", LayoutOrder = 100, Size = UDim2.fromOffset(WIDTH, Badge.HEIGHT), BackgroundTransparency = 1 }, parent)
	Badge.frame = frame
	local row = Ui.frame({ Name = "Weapons", Size = UDim2.new(1, 0, 0, SPOT), BackgroundTransparency = 1 }, frame)
	local gap = 6
	local wide = (WIDTH - gap * (#Loadout.ORDER - 1)) / #Loadout.ORDER
	for index, name in Loadout.ORDER do
		local button, edge = Ui.plate({ Name = name, Position = UDim2.fromOffset((index - 1) * (wide + gap), 0), Size = UDim2.fromOffset(wide, SPOT) }, 8, row, "TextButton")
		spots[name] = {
			line = edge, button = button,
			icon = Icons.draw(Loadout.weapons[name].slots.Attack.icon, 19, Ui.frame({ Position = UDim2.new(1, -30, 0.5, -11), Size = UDim2.fromOffset(22, 22), BackgroundTransparency = 1 }, button)),
			lock = Icons.draw("Lock", 14, Ui.frame({ Position = UDim2.new(1, -30, 0.5, -11), Size = UDim2.fromOffset(22, 22), BackgroundTransparency = 1 }, button)),
			key = Ui.label({ Position = UDim2.fromOffset(9, 0), Size = UDim2.new(0, 20, 1, 0), Font = Ui.HEAVY, TextSize = 14, TextXAlignment = LEFT }, button),
			base = Ui.frame({ AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, -9, 0, 3), Visible = false }, button),
		}
		buttons[name] = button
	end

	plate, line = Ui.plate({ Name = "NextElement", AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.fromOffset(WIDTH, HEIGHT) }, 20, frame, "TextButton")
	buttons.NextElement = plate
	strip = create("UIGradient", { Rotation = 90 }, Ui.frame({ Size = UDim2.new(0, 4, 1, 0), BackgroundColor3 = Color3.new(1, 1, 1) }, plate))
	weaponAt = Ui.frame({ Position = UDim2.fromOffset(18, 16), Size = UDim2.fromOffset(52, 52), BackgroundTransparency = 1 }, plate)
	weaponName = Ui.label({ Position = UDim2.fromOffset(84, 10), Size = UDim2.new(1, -90, 0, 20), Font = Ui.HEAD, TextSize = 14, TextXAlignment = LEFT, TextTruncate = Enum.TextTruncate.AtEnd }, plate)
	stance = Ui.label({ Position = UDim2.fromOffset(84, 31), Size = UDim2.new(1, -90, 0, 16), Font = Ui.HEAVY, TextSize = 14, TextXAlignment = LEFT }, plate)
	elementAt = Ui.frame({ Position = UDim2.fromOffset(84, 54), Size = UDim2.fromOffset(20, 20), BackgroundTransparency = 1 }, plate)
	elementName = Ui.label({ Position = UDim2.fromOffset(110, 54), Size = UDim2.fromOffset(80, 20), Font = Ui.HEAVY, TextSize = 17, TextXAlignment = LEFT }, plate)
	elementKey = Ui.keyCap({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -26, 0, 54), BackgroundColor3 = Ui.SOFT }, plate)
end

local function redraw(old, name, size, parent)
	if old then
		old.canvas:Destroy()
	end
	return Icons.draw(name, size, parent)
end

-- After a swap, and when keys or purchases change.
function Badge.refresh(weapon, form)
	local element, info = Elements.of(Data.element), Loadout.of(weapon, form)
	local now = weapon .. (form or "") .. Data.element
	if shown ~= now then
		shown = now
		weaponIcon = redraw(weaponIcon, info.slots.Attack.icon, 46, weaponAt)
		elementIcon = redraw(elementIcon, Data.element, 18, elementAt)
		Icons.paint(weaponIcon, Ui.WHITE, 0)
		Icons.paint(elementIcon, element.color, 0)
		strip.Color = ColorSequence.new(element.color, element.accent)
		line(element.color:Lerp(Ui.GREY, 0.45))
		elementName.TextColor3 = element.color
		elementName.Text = string.upper(element.name)
		plate.BackgroundColor3 = Ui.PANEL:Lerp(element.color, 0.5)
		TweenService:Create(plate, TweenInfo.new(0.45), { BackgroundColor3 = Ui.PANEL }):Play()
	end
	weaponName.Text = string.upper(Catalog.nameOf(Data.owned, weapon))
	-- Which form it is in, for the ones that have two.
	stance.Text = string.upper(if form then info.title else info.usual or "")
	stance.TextColor3 = if form then element.color else Ui.SOFT
	elementKey.Text = Keybinds.label("NextElement")
	elementKey.Visible = elementKey.Text ~= ""
	for name, spot in spots do
		local isHeld, isOwned = name == weapon, Data.has(name)
		spot.key.Text = Keybinds.label(name)
		spot.key.TextColor3 = if isHeld then element.color else Ui.SOFT
		spot.key.Visible = isOwned
		spot.lock.canvas.Visible, spot.icon.canvas.Visible = not isOwned, isOwned
		Icons.paint(spot.icon, if isHeld then Ui.WHITE else Ui.SOFT, if isHeld then 0 else 0.35)
		Icons.paint(spot.lock, Ui.SOFT, 0.5)
		spot.line(if isHeld then element.color:Lerp(Ui.GREY, 0.45) else Ui.GREY, if isHeld then 0 else 0.45)
		spot.button.BackgroundTransparency = if isHeld then 0.08 else 0.4
		spot.base.Visible, spot.base.BackgroundColor3 = isHeld, element.color
	end
end

return Badge
