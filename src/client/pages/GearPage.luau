-- Gear: you and what you wear on the left, the bag in the middle, one item on the
-- right. The body on the left also tries on the item that is chosen.

local Client = script.Parent.Parent
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Gear = require(ReplicatedStorage.Shared.Gear)
local Stats = require(ReplicatedStorage.Shared.Stats)
local Data = require(Client.Data)
local Showcase = require(Client.Showcase)
local Ui = require(Client.Ui)
local create = require(Client.Create)

local LEFT, RIGHT = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right
local COLUMNS = 3
local CELL, GAP = Vector2.new(86, 80), 6
local FIGURE = Vector2.new(164, 244)
local JUNK = 2 -- the rarest that "Salvage junk" takes

-- How much Power would change with this item worn instead.
local function powerChange(item)
	local worn = table.clone(Data.worn)
	local function rating()
		return Stats.rating(Data.level(), Stats.compute(Data.level(), Data.points, Gear.sum(Data.bag, worn)))
	end
	worn[item.slot] = nil
	local without = rating()
	worn[item.slot] = item.id
	local with = rating()
	worn[item.slot] = Data.worn[item.slot]
	return with - rating(), with - without
end

return function(frame)
	Ui.label({ Position = UDim2.fromOffset(20, 16), Size = UDim2.fromOffset(120, 26), Font = Enum.Font.GothamBlack, TextSize = 21, TextXAlignment = LEFT, Text = "Gear" }, frame)
	local balance = Ui.balance({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -20, 0, 16) }, frame)
	local count = Ui.label({ Position = UDim2.fromOffset(196, 20), Size = UDim2.fromOffset(200, 20), Font = Enum.Font.GothamMedium, TextSize = 13, TextColor3 = Ui.SOFT, TextXAlignment = LEFT }, frame)

	local selected -- item id
	local isSure = false -- one more click salvages something good
	local refresh

	local function choose(id)
		selected, isSure = id, false
		refresh()
	end

	-- Worn
	local stage = Ui.rounded(Ui.frame({ Name = "Stage", Position = UDim2.fromOffset(20, 56), Size = UDim2.fromOffset(FIGURE.X, FIGURE.Y), BackgroundColor3 = Ui.WHITE }, frame), 10)
	create("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(44, 50, 72), Ui.DARK) }, stage)
	local figure = Showcase.figure({ Name = "Figure", Size = UDim2.fromScale(1, 1) }, FIGURE.X / FIGURE.Y, stage, frame)
	local trying = Ui.label({ Name = "Trying", Position = UDim2.fromOffset(0, 8), Size = UDim2.new(1, 0, 0, 14), TextSize = 11, TextColor3 = Ui.SOFT, Text = "TRYING ON" }, stage)
	local wornList = Ui.frame({ Position = UDim2.fromOffset(20, 64 + FIGURE.Y), Size = UDim2.new(0, 164, 1, -84 - FIGURE.Y), BackgroundTransparency = 1 }, frame)
	create("UIGridLayout", { CellSize = UDim2.new(0.5, -4, 0.5, -4), CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder }, wornList)
	local slots = {}
	for index, slot in Gear.SLOTS do
		local button = Ui.button({ Name = slot, LayoutOrder = index, BackgroundColor3 = Ui.DARK }, wornList)
		slots[slot] = {
			button = button,
			stroke = Ui.stroke(button, Ui.GREY),
			icon = Showcase.icon({ Position = UDim2.fromOffset(4, 4), Size = UDim2.new(1, -8, 1, -28) }, 0.85, button),
			empty = Ui.label({ Position = UDim2.fromOffset(0, 0), Size = UDim2.new(1, 0, 1, -22), Font = Enum.Font.GothamMedium, TextSize = 12, TextColor3 = Ui.GREY, Text = "Empty" }, button),
		}
		Ui.label({ AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, -6), Size = UDim2.new(1, 0, 0, 14), TextSize = 11, TextColor3 = Ui.SOFT, Text = string.upper(slot) }, button)
		button.Activated:Connect(function()
			if Data.worn[slot] then
				choose(Data.worn[slot])
			end
		end)
	end

	-- Bag
	local bag = create("ScrollingFrame", {
		Name = "Bag", Position = UDim2.fromOffset(196, 56), Size = UDim2.new(0, 288, 1, -126), BackgroundTransparency = 1, BorderSizePixel = 0,
		ScrollBarThickness = 6, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
	}, frame)
	create("UIPadding", { PaddingLeft = UDim.new(0, 3), PaddingTop = UDim.new(0, 3) }, bag)
	create("UIGridLayout", { CellSize = UDim2.fromOffset(CELL.X, CELL.Y), CellPadding = UDim2.fromOffset(GAP, GAP), FillDirectionMaxCells = COLUMNS, SortOrder = Enum.SortOrder.LayoutOrder }, bag)
	local cells = {} -- made as they are needed, then used again
	local shownIds = {}
	local function cellAt(index)
		local cell = cells[index]
		if not cell then
			local button = Ui.button({ Name = "Item" .. index, LayoutOrder = index, BackgroundColor3 = Ui.DARK }, bag)
			cell = {
				button = button,
				stroke = Ui.stroke(button, Ui.GREY),
				icon = Showcase.icon({ Position = UDim2.fromOffset(4, 3), Size = UDim2.new(1, -8, 1, -21) }, 1.32, button),
				set = Ui.label({ AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, -4), Size = UDim2.new(1, 0, 0, 13), Font = Enum.Font.GothamMedium, TextSize = 11, TextColor3 = Ui.SOFT }, button),
				worn = Ui.rounded(Ui.label({ Position = UDim2.fromOffset(5, 5), Size = UDim2.fromOffset(38, 14), BackgroundTransparency = 0, BackgroundColor3 = Color3.fromRGB(38, 110, 66), TextSize = 9, Text = "WORN" }, button), 4),
			}
			button.Activated:Connect(function()
				choose(shownIds[index])
			end)
			cells[index] = cell
		end
		return cell
	end
	-- Pictures are only made for the items that can be seen.
	local sorted = {}
	local function showIcons()
		local scale = math.max(bag.AbsoluteSize.X / 288, 0.1)
		local row = CELL.Y + GAP
		local first = math.floor(bag.CanvasPosition.Y / scale / row) - 1
		local last = first + math.ceil(bag.AbsoluteSize.Y / scale / row) + 2
		for index = math.max(first * COLUMNS + 1, 1), math.min((last + 1) * COLUMNS, #sorted) do
			cells[index].icon(sorted[index])
		end
	end
	bag:GetPropertyChangedSignal("CanvasPosition"):Connect(showIcons)
	bag:GetPropertyChangedSignal("AbsoluteSize"):Connect(showIcons)
	local empty = Ui.label({ Position = UDim2.fromOffset(196, 80), Size = UDim2.fromOffset(270, 60), Font = Enum.Font.GothamMedium, TextSize = 14, TextColor3 = Ui.SOFT, TextWrapped = true, Text = "Enemies in the Spire drop gear, and every boss does." }, frame)
	local junk = Ui.button({ Name = "Junk", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 196, 1, -20), Size = UDim2.fromOffset(276, 38), TextSize = 13 }, frame)

	-- One item
	local side = Ui.rounded(Ui.frame({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -20, 0, 56), Size = UDim2.new(0, 206, 1, -76), BackgroundColor3 = Ui.DARK }, frame), 10)
	local title = Ui.label({ Position = UDim2.fromOffset(14, 12), Size = UDim2.new(1, -28, 0, 40), TextSize = 17, TextXAlignment = LEFT, TextWrapped = true }, side)
	local kind = Ui.label({ Position = UDim2.fromOffset(14, 54), Size = UDim2.new(1, -28, 0, 16), Font = Enum.Font.GothamMedium, TextSize = 12, TextColor3 = Ui.SOFT, TextXAlignment = LEFT }, side)
	local mains = Ui.label({ Position = UDim2.fromOffset(14, 78), Size = UDim2.new(1, -28, 0, 36), TextSize = 14, TextXAlignment = LEFT, TextYAlignment = Enum.TextYAlignment.Top }, side)
	local subs = {}
	for index = 1, 3 do
		local y = 118 + (index - 1) * 48
		local text = Ui.label({ Position = UDim2.fromOffset(14, y), Size = UDim2.new(1, -28, 0, 18), Font = Enum.Font.GothamMedium, TextSize = 13, TextColor3 = Ui.BLUE, TextXAlignment = LEFT }, side)
		local button = Ui.button({ Name = "Reroll" .. index, Position = UDim2.fromOffset(14, y + 19), Size = UDim2.fromOffset(110, 22), TextSize = 11 }, side)
		Ui.shard(button, 8)
		button.Activated:Connect(function()
			Data.ask("reroll", selected, index)
		end)
		subs[index] = { text = text, button = button }
	end
	local special = Ui.label({ Position = UDim2.fromOffset(14, 264), Size = UDim2.new(1, -28, 0, 50), TextSize = 12, TextColor3 = Ui.GOLD, TextXAlignment = LEFT, TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true }, side)
	local change = Ui.label({ AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 14, 1, -110), Size = UDim2.new(1, -28, 0, 20), TextSize = 15, TextXAlignment = LEFT }, side)
	local wear = Ui.button({ Name = "Wear", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -58), Size = UDim2.new(1, -28, 0, 42) }, side)
	local salvage = Ui.button({ Name = "Salvage", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -14), Size = UDim2.new(1, -28, 0, 36), TextSize = 13 }, side)

	wear.Activated:Connect(function()
		local item = Gear.find(Data.bag, selected)
		if item and Data.worn[item.slot] == selected then
			Data.ask("takeOff", item.slot)
		elseif item then
			Data.ask("wear", selected)
		end
	end)
	salvage.Activated:Connect(function()
		local item = Gear.find(Data.bag, selected)
		if not item or Data.worn[item.slot] == selected then
			return
		elseif item.rarity > JUNK and not isSure then
			isSure = true
			refresh()
			return
		end
		Data.ask("salvage", { selected })
	end)

	local function junkIds()
		local ids, total = {}, 0
		for _, item in Data.bag do
			if item.rarity <= JUNK and Data.worn[item.slot] ~= item.id then
				table.insert(ids, item.id)
				total += Gear.salvage(item)
			end
		end
		return ids, total
	end
	junk.Activated:Connect(function()
		local ids = junkIds()
		if #ids > 0 then
			Data.ask("salvage", ids)
		end
	end)

	local function refreshSide()
		local item = selected and Gear.find(Data.bag, selected)
		side.Visible = item ~= nil
		if not item then
			return
		end
		local rarity, isWorn = Gear.rarityOf(item), Data.worn[item.slot] == item.id
		title.Text, title.TextColor3 = Gear.nameOf(item), rarity.color
		kind.Text = string.format("%s, %s, Floor %d", rarity.name, item.slot, item.set)
		local lines, mainCount = Gear.lines(item)
		local texts = {}
		for index = 1, mainCount do
			table.insert(texts, Gear.describe(lines[index][1], lines[index][2]))
		end
		mains.Text = table.concat(texts, "\n")
		local price = Gear.rerollPrice(item)
		for index, sub in subs do
			local line = lines[mainCount + index]
			sub.text.Visible, sub.button.Visible = line ~= nil, line ~= nil
			if line then
				sub.text.Text = Gear.describe(line[1], line[2])
				sub.button.Text = "   Reroll " .. Ui.number(price)
				sub.button.TextTransparency = if Data.shards() >= price then 0 else 0.55
			end
		end
		local extra = Gear.specialOf(item)
		special.Text = if extra then extra.name .. "\n" .. extra.about else ""

		local difference, own = powerChange(item)
		change.Text = if isWorn then string.format("%d Power", own) else string.format("%+d Power", difference)
		change.TextColor3 = if isWorn then Ui.SOFT elseif difference >= 0 then Ui.GREEN else Ui.RED
		wear.Text = if isWorn then "Take off" else "Wear"
		wear.BackgroundColor3 = if isWorn then Ui.RAISED else Color3.fromRGB(38, 110, 66)
		salvage.Text = if isWorn then "Worn items are safe" elseif isSure then "Sure? Click again" else string.format("Salvage for %s Shards", Ui.number(Gear.salvage(item)))
		salvage.TextTransparency = if isWorn then 0.5 else 0
		salvage.BackgroundColor3 = if isSure then Color3.fromRGB(140, 50, 44) else Ui.RAISED
	end

	function refresh()
		balance()
		if selected and not Gear.find(Data.bag, selected) then
			selected, isSure = nil, false
		end
		for slot, shown in slots do
			local item = Data.worn[slot] and Gear.find(Data.bag, Data.worn[slot])
			shown.icon(item)
			shown.empty.Visible = item == nil
			shown.stroke.Color = if item then Gear.rarityOf(item).color else Ui.GREY
			shown.button.BackgroundColor3 = if item then Ui.DARK:Lerp(Gear.rarityOf(item).color, 0.14) else Ui.DARK
		end

		sorted = table.clone(Data.bag)
		table.sort(sorted, function(a, b)
			if a.rarity ~= b.rarity then
				return a.rarity > b.rarity
			elseif a.set ~= b.set then
				return a.set > b.set
			end
			return a.id > b.id
		end)
		selected = selected or (sorted[1] and sorted[1].id)
		for index, item in sorted do
			local cell = cellAt(index)
			shownIds[index] = item.id
			cell.button.Visible = true
			cell.button.BackgroundColor3 = (if item.id == selected then Ui.GREY else Ui.DARK):Lerp(Gear.rarityOf(item).color, 0.14)
			cell.stroke.Color = Gear.rarityOf(item).color
			cell.set.Text = Gear.SETS[item.set].name
			cell.worn.Visible = Data.worn[item.slot] == item.id
		end
		for index = #sorted + 1, #cells do
			cells[index].button.Visible = false
		end
		count.Text = string.format("Bag %d / %d", #sorted, Gear.BAG)
		empty.Visible = #sorted == 0
		local ids, total = junkIds()
		junk.Text = if #ids > 0 then string.format("Salvage %d Common and Uncommon for %s", #ids, Ui.number(total)) else "No Common or Uncommon to salvage"
		junk.TextTransparency = if #ids > 0 then 0 else 0.5
		refreshSide()
		showIcons()

		local items, key = {}, ""
		local chosen = selected and Gear.find(Data.bag, selected)
		for _, slot in Gear.SLOTS do
			local item = if chosen and chosen.slot == slot then chosen else Data.worn[slot] and Gear.find(Data.bag, Data.worn[slot])
			items[slot] = item
			key ..= if item then string.format("%d-%d ", item.set, item.rarity) else "- "
		end
		trying.Visible = chosen ~= nil and Data.worn[chosen.slot] ~= chosen.id
		figure.show(items, key)
	end
	return { refresh = refresh, hidden = figure.clear }
end
