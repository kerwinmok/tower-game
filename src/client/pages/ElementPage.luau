-- Elements: a card for each one to choose from, and below them everything that
-- can be improved about the card that is selected.

local Client = script.Parent.Parent
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Catalog = require(ReplicatedStorage.Shared.Catalog)
local Elements = require(ReplicatedStorage.Shared.Elements)
local Mastery = require(ReplicatedStorage.Shared.Mastery)
local Data = require(Client.Data)
local Element = require(Client.Element)
local Icons = require(Client.Icons)
local Keybinds = require(Client.Keybinds)
local Ui = require(Client.Ui)
local create = require(Client.Create)
local UpgradeRow = require(script.Parent.UpgradeRow)

local LEFT = Enum.TextXAlignment.Left
local CARD = Vector2.new(220, 192)

local function buildCard(name, index, parent)
	local element = Elements.list[name]
	local card = Ui.button({ Name = name, LayoutOrder = index, Size = UDim2.fromOffset(CARD.X, CARD.Y), BackgroundColor3 = Ui.WHITE, AutoButtonColor = false }, parent)
	create("UIGradient", { Rotation = 65, Color = ColorSequence.new(element.dark, Ui.DARK) }, card)
	local badge = Ui.frame({ Position = UDim2.fromOffset(12, 12), Size = UDim2.fromOffset(52, 52), BackgroundTransparency = 1 }, card)
	Ui.stroke(Ui.diamond({ BackgroundColor3 = Ui.DARK }, 52, badge), element.color, 2)
	Icons.paint(Icons.draw(name, 24, badge), element.color, 0)
	Ui.label({ Position = UDim2.fromOffset(74, 16), Size = UDim2.fromOffset(136, 24), Font = Enum.Font.GothamBlack, TextSize = 21, TextColor3 = element.color, TextXAlignment = LEFT, Text = string.upper(name) }, card)
	local shown = {
		card = card,
		stroke = Ui.stroke(card, element.color, 2),
		state = Ui.label({ Position = UDim2.fromOffset(74, 41), Size = UDim2.fromOffset(136, 16), TextSize = 11, TextColor3 = Ui.SOFT, TextXAlignment = LEFT }, card),
		button = Ui.button({ Name = "Choose", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -10), Size = UDim2.new(1, -20, 0, 34) }, card),
	}
	shown.price = Ui.shard(shown.button, 11)
	for line, trait in element.traits do
		Ui.label({ Position = UDim2.fromOffset(14, 70 + (line - 1) * 18), Size = UDim2.new(1, -24, 0, 18), Font = Enum.Font.GothamMedium, TextSize = 13, TextXAlignment = LEFT, Text = trait }, card)
	end
	return shown
end

return function(frame)
	Ui.label({ Position = UDim2.fromOffset(20, 16), Size = UDim2.fromOffset(200, 26), Font = Enum.Font.GothamBlack, TextSize = 21, TextXAlignment = LEFT, Text = "Elements" }, frame)
	local balance = Ui.balance({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -20, 0, 16) }, frame)
	local level = Ui.label({ Position = UDim2.fromOffset(150, 20), Size = UDim2.fromOffset(300, 20), TextSize = 14, TextColor3 = Ui.SOFT, TextXAlignment = LEFT }, frame)
	local bar = Ui.bar({ Position = UDim2.fromOffset(20, 54), Size = UDim2.new(1, -40, 0, 6) }, Ui.WHITE, frame)

	local selected -- the card whose upgrades are shown; the element in use until one is clicked
	local refresh
	local cards, lists = {}, {}
	local row = Ui.frame({ Position = UDim2.fromOffset(20, 72), Size = UDim2.new(1, -40, 0, CARD.Y), BackgroundTransparency = 1 }, frame)
	Ui.list(row, 11, { FillDirection = Enum.FillDirection.Horizontal })
	for index, name in Elements.ORDER do
		local shown = buildCard(name, index, row)
		shown.card.Activated:Connect(function()
			selected = name
			refresh()
		end)
		shown.button.Activated:Connect(function()
			selected = name
			if Data.has(name) then
				Element.imbue(name)
			else
				UpgradeRow.buy(name)
			end
			refresh()
		end)
		cards[name] = shown

		local list = create("ScrollingFrame", {
			Name = name .. "Upgrades", Position = UDim2.fromOffset(20, 296), Size = UDim2.new(1, -30, 1, -306), BackgroundTransparency = 1, BorderSizePixel = 0,
			ScrollBarThickness = 6, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, Visible = false,
		}, frame)
		Ui.list(list, 8)
		create("UIPadding", { PaddingLeft = UDim.new(0, 2), PaddingTop = UDim.new(0, 2) }, list) -- room for the outlines
		lists[name] = { frame = list, rows = {} }
		for place, id in Elements.items(name) do
			lists[name].rows[place] = UpgradeRow.build(id, place, list)
		end
	end
	local hint = Ui.label({ Position = UDim2.fromOffset(20, 272), Size = UDim2.new(1, -40, 0, 18), Font = Enum.Font.GothamMedium, TextSize = 12, TextColor3 = Ui.SOFT, TextXAlignment = LEFT }, frame)

	function refresh()
		balance()
		local viewed = selected or Data.element
		local mastery, done = Data.mastery("Element")
		local isMost = mastery == Mastery.MAX
		level.Text = string.format("Element mastery %d   %s", mastery, if isMost then "Mastered" else string.format("%d / %d", done, Mastery.needed(mastery)))
		bar.Size = UDim2.fromScale(if isMost then 1 else done / Mastery.needed(mastery), 1)
		bar.BackgroundColor3 = Elements.of(Data.element).color
		local move, swap = Keybinds.label("Element"), Keybinds.label("NextElement")
		hint.Text = "Grows with every hit you land."
			.. (if move ~= "" then "  " .. move .. " uses its move" else "")
			.. (if swap ~= "" then ", " .. swap .. " changes element" else "")
		for name, shown in cards do
			local isOwned, isUsed = Data.has(name), Data.element == name
			local step = Catalog.nextStep(Data.owned, name)
			local problem = Catalog.problem(Data.owned, name, mastery, Data.shards())
			shown.state.Text = if Data.innate == name then "BORN WITH IT  +8%" elseif isOwned then "AWAKENED" else "NOT AWAKENED"
			shown.stroke.Transparency = if viewed == name then 0 else 0.75
			shown.price.Visible = not isOwned and problem ~= "mastery"
			shown.button.Text = if isUsed then "In use"
				elseif isOwned then "Imbue"
				elseif problem == "mastery" then "Needs mastery " .. step.mastery
				else "    " .. Ui.number(step.price)
			local isUsable = if isOwned then not isUsed else problem == nil
			shown.button.BackgroundColor3 = if isUsed then Elements.list[name].dark:Lerp(Elements.list[name].color, 0.35)
				elseif isUsable then Color3.fromRGB(38, 110, 66)
				else Ui.RAISED
			shown.button.TextTransparency = if isUsable or isUsed then 0 else 0.45
			shown.button.AutoButtonColor = isUsable
			lists[name].frame.Visible = viewed == name
			if viewed == name then
				for _, upgrade in lists[name].rows do
					UpgradeRow.refresh(upgrade)
				end
			end
		end
	end

	return {
		refresh = refresh,
		hidden = function()
			selected = nil
		end,
	}
end
