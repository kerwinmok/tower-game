--[[
	The items in the bag as a grid of 3D pictures, rarest first. Used by every page that asks
	you to pick an item.
]]

local Client = script.Parent.Parent
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Gear = require(ReplicatedStorage.Shared.Gear)
local Data = require(Client.Data)
local Showcase = require(Client.Showcase)
local Ui = require(Client.Ui)
local create = require(Client.Create)

local COLUMNS = 3
local CELL, GAP = Vector2.new(104, 92), 7

local BagGrid = { WIDE = 342 }

-- The whole bag in the order it is shown in.
function BagGrid.sorted()
	local sorted = table.clone(Data.bag)
	table.sort(sorted, function(a, b)
		if a.rarity ~= b.rarity then
			return a.rarity > b.rarity
		elseif a.set ~= b.set then
			return a.set > b.set
		end
		return a.id > b.id
	end)
	return sorted
end

--[[
	choose(id) is called when an item is clicked. Returns show(items, isChosen, isOff), where
	the last two are functions that take an item; isOff can be left out.
]]
function BagGrid.build(properties, parent, choose)
	properties.BackgroundTransparency, properties.BorderSizePixel = 1, 0
	properties.ScrollBarThickness, properties.CanvasSize, properties.AutomaticCanvasSize = 6, UDim2.new(), Enum.AutomaticSize.Y
	local bag = create("ScrollingFrame", properties, parent)
	create("UIPadding", { PaddingLeft = UDim.new(0, 3), PaddingTop = UDim.new(0, 3) }, bag)
	create("UIGridLayout", { CellSize = UDim2.fromOffset(CELL.X, CELL.Y), CellPadding = UDim2.fromOffset(GAP, GAP), FillDirectionMaxCells = COLUMNS, SortOrder = Enum.SortOrder.LayoutOrder }, bag)
	local empty = Ui.label({
		Position = properties.Position + UDim2.fromOffset(0, 24), Size = UDim2.fromOffset(BagGrid.WIDE - 20, 60), Font = Ui.TEXT, TextSize = 14, TextColor3 = Ui.SOFT, TextWrapped = true,
		Text = "Enemies in the Spire drop gear, and every boss does.",
	}, parent)
	local cells = {} -- made as they are needed, then used again
	local shown = {}

	local function cellAt(index)
		local cell = cells[index]
		if not cell then
			local button = Ui.button({ Name = "Item" .. index, LayoutOrder = index, BackgroundColor3 = Ui.DARK }, bag)
			cell = {
				button = button,
				stroke = Ui.stroke(button, Ui.GREY),
				icon = Showcase.icon({ Position = UDim2.fromOffset(4, 3), Size = UDim2.new(1, -8, 1, -21) }, 1.32, button),
				set = Ui.label({ AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, -4), Size = UDim2.new(1, 0, 0, 13), Font = Ui.TEXT, TextSize = 13, TextColor3 = Ui.SOFT }, button),
				worn = Ui.rounded(Ui.label({ Position = UDim2.fromOffset(5, 5), Size = UDim2.fromOffset(38, 14), BackgroundTransparency = 0, BackgroundColor3 = Ui.BUY, TextSize = 11, Text = "WORN" }, button), 4),
				level = Ui.label({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -6, 0, 4), Size = UDim2.fromOffset(40, 16), Font = Ui.HEAVY, TextSize = 15, TextXAlignment = Enum.TextXAlignment.Right }, button),
				enchant = Ui.frame({ Position = UDim2.new(1, -14, 0, 24), Size = UDim2.fromOffset(7, 7), Rotation = 45, BackgroundColor3 = Ui.GOLD }, button),
			}
			button.Activated:Connect(function()
				choose(shown[index].id)
			end)
			cells[index] = cell
		end
		return cell
	end

	-- Pictures are only made for the items that can be seen.
	local function showIcons()
		local scale = math.max(bag.AbsoluteSize.X / BagGrid.WIDE, 0.1)
		local row = CELL.Y + GAP
		local first = math.floor(bag.CanvasPosition.Y / scale / row) - 1
		local last = first + math.ceil(bag.AbsoluteSize.Y / scale / row) + 2
		for index = math.max(first * COLUMNS + 1, 1), math.min((last + 1) * COLUMNS, #shown) do
			cells[index].icon(shown[index])
		end
	end
	bag:GetPropertyChangedSignal("CanvasPosition"):Connect(showIcons)
	bag:GetPropertyChangedSignal("AbsoluteSize"):Connect(showIcons)

	return function(items, isChosen, isOff)
		shown = items
		for index, item in items do
			local cell, rarity = cellAt(index), Gear.rarityOf(item)
			local isDim = isOff ~= nil and isOff(item)
			cell.button.Visible = true
			cell.button.BackgroundColor3 = (if isChosen(item) then Ui.GREY else Ui.DARK):Lerp(rarity.color, if isDim then 0.04 else 0.14)
			cell.stroke.Color = if isDim then Ui.GREY else rarity.color
			cell.stroke.Thickness = if isChosen(item) then 2 else 1
			cell.set.Text = Gear.SETS[item.set].title
			cell.set.TextTransparency = if isDim then 0.5 else 0
			cell.worn.Visible = Data.worn[item.slot] == item.id
			cell.level.Text = if item.level then "+" .. item.level else ""
			cell.enchant.Visible = item.enchant ~= nil
		end
		for index = #items + 1, #cells do
			cells[index].button.Visible = false
		end
		empty.Visible = #items == 0
		showIcons()
	end
end

return BagGrid
