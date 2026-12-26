-- Elements: a card for each one, the button that rolls for another, and below that everything
-- that can be improved about the card that is selected. Nobody can choose: it is up to luck.

local Client = script.Parent.Parent
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Catalog = require(ReplicatedStorage.Shared.Catalog)
local Elements = require(ReplicatedStorage.Shared.Elements)
local Mastery = require(ReplicatedStorage.Shared.Mastery)
local Data = require(Client.Data)
local Icons = require(Client.Icons)
local Keybinds = require(Client.Keybinds)
local Ui = require(Client.Ui)
local create = require(Client.Create)
local UpgradeRow = require(script.Parent.UpgradeRow)

local LEFT = Enum.TextXAlignment.Left
local CARD = Vector2.new(297, 168)
local SURE_FOR = 4 -- seconds the button waits for a second click

local function buildCard(name, index, parent)
	local element = Elements.list[name]
	local card = Ui.button({ Name = name, LayoutOrder = index, Size = UDim2.fromOffset(CARD.X, CARD.Y), BackgroundColor3 = Ui.WHITE, AutoButtonColor = false }, parent)
	create("UIGradient", { Rotation = 65, Color = ColorSequence.new(Ui.PANEL:Lerp(element.dark, 0.8), Ui.PANEL) }, card)
	local badge = Ui.frame({ Position = UDim2.fromOffset(12, 12), Size = UDim2.fromOffset(52, 52), BackgroundTransparency = 1 }, card)
	Ui.stroke(Ui.diamond({ BackgroundColor3 = Ui.DARK }, 52, badge), element.color, 2)
	Icons.paint(Icons.draw(name, 24, badge), element.color, 0)
	Ui.label({ Position = UDim2.fromOffset(74, 16), Size = UDim2.fromOffset(136, 24), Font = Ui.HEAD, TextSize = 17, TextColor3 = element.color, TextXAlignment = LEFT, Text = string.upper(name) }, card)
	local shown = {
		card = card,
		stroke = Ui.stroke(card, element.color, 2),
		blast = Ui.label({ Position = UDim2.fromOffset(14, 144), Size = UDim2.new(1, -20, 0, 18), TextSize = 15, TextColor3 = element.color, TextXAlignment = LEFT }, card),
		state = Ui.label({ Position = UDim2.fromOffset(74, 41), Size = UDim2.fromOffset(136, 16), TextSize = 13, TextColor3 = Ui.SOFT, TextXAlignment = LEFT }, card),
	}
	for line, trait in element.traits do
		Ui.label({ Position = UDim2.fromOffset(14, 70 + (line - 1) * 18), Size = UDim2.new(1, -24, 0, 18), Font = Ui.TEXT, TextSize = 15, TextXAlignment = LEFT, Text = trait }, card)
	end
	return shown
end

return function(frame)
	Ui.heading("ELEMENTS", UDim2.fromOffset(20, 14), frame)
	local level = Ui.label({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -20, 0, 20), Size = UDim2.fromOffset(300, 20), TextSize = 15, TextColor3 = Ui.SOFT, TextXAlignment = Enum.TextXAlignment.Right }, frame)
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
		cards[name] = shown

		local list = create("ScrollingFrame", {
			Name = name .. "Upgrades", Position = UDim2.fromOffset(20, 316), Size = UDim2.new(1, -30, 1, -326), BackgroundTransparency = 1, BorderSizePixel = 0,
			ScrollBarThickness = 6, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, Visible = false,
		}, frame)
		Ui.list(list, 8)
		create("UIPadding", { PaddingLeft = UDim.new(0, 2), PaddingTop = UDim.new(0, 2) }, list) -- room for the outlines
		lists[name] = { frame = list, rows = {} }
		for place, id in Elements.items(name) do
			lists[name].rows[place] = UpgradeRow.build(id, place, list)
		end
	end
	-- Rolling: click once, and again to be sure.
	local strip, stripLine = Ui.plate({ Name = "Roll", Position = UDim2.fromOffset(20, 72 + CARD.Y + 8), Size = UDim2.new(1, -40, 0, 40) }, 12, frame)
	stripLine(Ui.GREY)
	local about = Ui.label({ Position = UDim2.fromOffset(16, 0), Size = UDim2.new(1, -240, 1, 0), Font = Ui.TEXT, TextSize = 15, TextXAlignment = LEFT }, strip)
	local rollButton = Ui.button({ Name = "RollButton", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -20, 0.5, 0), Size = UDim2.fromOffset(190, 30), TextSize = 16 }, strip)
	local askedAt = -math.huge
	rollButton.Activated:Connect(function()
		if Data.rolls < 1 then
			return
		elseif os.clock() - askedAt < SURE_FOR then
			askedAt, selected = -math.huge, nil
			Data.ask("roll")
		else
			askedAt = os.clock()
			task.delay(SURE_FOR + 0.05, function()
				refresh()
			end)
		end
		refresh()
	end)
	local hint = Ui.label({ Position = UDim2.fromOffset(20, 292), Size = UDim2.new(1, -40, 0, 18), Font = Ui.TEXT, TextSize = 14, TextColor3 = Ui.SOFT, TextXAlignment = LEFT }, frame)

	function refresh()
		local viewed = selected or Data.element
		local mastery, done = Data.mastery("Element")
		local isMost = mastery == Mastery.MAX
		level.Text = string.format("Element mastery %d   %s", mastery, if isMost then "Mastered" else string.format("%d / %d", done, Mastery.needed(mastery)))
		bar.Size = UDim2.fromScale(if isMost then 1 else done / Mastery.needed(mastery), 1)
		bar.BackgroundColor3 = Elements.of(Data.element).color
		local move = Keybinds.label("Element")
		local isAsking = os.clock() - askedAt < SURE_FOR
		about.Text = if isAsking then string.format("You will lose %s. If it ever comes back, so does everything you bought for it.", Data.element) else "Bosses rarely drop a roll. It gives you one of the other two elements."
		rollButton.Text = if isAsking then "Click again to roll" elseif Data.rolls > 0 then string.format("Roll  (%d left)", Data.rolls) else "No rolls yet"
		rollButton.BackgroundColor3 = if isAsking then Ui.ORANGE:Lerp(Ui.DARK, 0.4) elseif Data.rolls > 0 then Ui.BUY else Ui.RAISED
		rollButton.TextTransparency = if Data.rolls > 0 then 0 else 0.45
		hint.Text = "Grows with every hit you land."
			.. (if move ~= "" then "  " .. move .. " uses its move" else "")
		for name, shown in cards do
			local isUsed = Data.element == name
			local blast, key = Elements.list[name].weave, Keybinds.label("Weave")
			shown.blast.Text = string.format("%s%s: %s", if key ~= "" then key .. "  " else "", blast.name, blast.about)
			shown.state.Text = if isUsed then "YOURS" else Catalog.list[name].found
			shown.stroke.Transparency = if viewed == name then 0 else 0.75
			shown.card.BackgroundTransparency = if isUsed then 0 else 0.45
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
		focus = function(name)
			selected = name
		end,
		hidden = function()
			selected = nil
		end,
	}
end
