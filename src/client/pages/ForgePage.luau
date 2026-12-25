-- The Forge: temper an item to raise its main stats, or fuse three of one rarity into a
-- single better one. Only works while you stand by the Smith.

local Client = script.Parent.Parent
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Forging = require(ReplicatedStorage.Shared.Forging)
local Gear = require(ReplicatedStorage.Shared.Gear)
local Stats = require(ReplicatedStorage.Shared.Stats)
local Data = require(Client.Data)
local Showcase = require(Client.Showcase)
local Ui = require(Client.Ui)
local BagGrid = require(script.Parent.BagGrid)
local Workshop = require(script.Parent.Workshop)

local LEFT = Enum.TextXAlignment.Left
local SIDE_LEFT = BagGrid.WIDE + 38
local HOT = Color3.fromRGB(255, 158, 74)
local FIRE = Color3.fromRGB(122, 66, 30)
local PROBLEMS = {
	rarity = "All three have to be of the same rarity",
	most = "Legendary is as good as it gets",
	worn = "Take it off before you melt it down",
}

-- How much Power this item would give at another level, compared with now.
local function powerGain(item, level)
	if Data.worn[item.slot] ~= item.id then
		return nil
	end
	local before = Stats.rating(Data.level(), Data.stats())
	local was = item.level
	item.level = level
	local after = Stats.rating(Data.level(), Data.statsWith(Data.worn))
	item.level = was
	return after - before
end

local function buildTemper(parent)
	local panel = Ui.frame({ Name = "Temper", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, parent)
	local stage = Ui.rounded(Ui.frame({ Position = UDim2.fromOffset(18, 18), Size = UDim2.fromOffset(200, 176), BackgroundColor3 = Ui.DARK }, panel), 8)
	local stroke = Ui.stroke(stage, Ui.GREY)
	local icon = Showcase.icon({ Position = UDim2.fromOffset(6, 6), Size = UDim2.new(1, -12, 1, -12) }, 188 / 164, stage)
	local title = Ui.label({ Position = UDim2.fromOffset(238, 18), Size = UDim2.new(1, -256, 0, 48), Font = Ui.HEAD, TextSize = 17, TextXAlignment = LEFT, TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true }, panel)
	local kind = Ui.label({ Position = UDim2.fromOffset(238, 70), Size = UDim2.new(1, -256, 0, 18), Font = Ui.TEXT, TextSize = 15, TextColor3 = Ui.SOFT, TextXAlignment = LEFT }, panel)
	local step = Ui.label({ Position = UDim2.fromOffset(238, 104), Size = UDim2.new(1, -256, 0, 40), Font = Ui.HEAD, TextSize = 30, TextColor3 = HOT, TextXAlignment = LEFT }, panel)
	local power = Ui.label({ Position = UDim2.fromOffset(238, 154), Size = UDim2.new(1, -256, 0, 20), TextSize = 16, TextColor3 = Ui.GREEN, TextXAlignment = LEFT }, panel)
	local pips = {}
	for index = 1, Gear.MOST_LEVEL do
		pips[index] = Ui.frame({ Position = UDim2.new((index - 1) / Gear.MOST_LEVEL, 18 - (index - 1) * 3, 0, 214), Size = UDim2.new(1 / Gear.MOST_LEVEL, -9, 0, 8) }, panel)
	end
	local rows = {}
	for index = 1, 3 do
		local y = 244 + (index - 1) * 34
		local row = Ui.frame({ Position = UDim2.fromOffset(18, y), Size = UDim2.new(1, -36, 0, 30), BackgroundColor3 = Ui.DARK, BackgroundTransparency = 0.4 }, panel)
		rows[index] = {
			row = row,
			now = Ui.label({ Position = UDim2.fromOffset(12, 0), Size = UDim2.new(0.5, -30, 1, 0), Font = Ui.TEXT, TextSize = 16, TextXAlignment = LEFT }, row),
			arrow = Ui.label({ Position = UDim2.new(0.5, -16, 0, 0), Size = UDim2.fromOffset(30, 30), TextSize = 17, TextColor3 = Ui.GREY, Text = ">" }, row),
			later = Ui.label({ Position = UDim2.new(0.5, 26, 0, 0), Size = UDim2.new(0.5, -30, 1, 0), TextSize = 16, TextColor3 = HOT, TextXAlignment = LEFT }, row),
		}
	end
	local buy = Ui.button({ Name = "Temper", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 18, 1, -64), Size = UDim2.new(1, -36, 0, 50), TextSize = 19 }, panel)
	local shard = Ui.shard(buy, 12)

	local item, isOpen
	buy.Activated:Connect(function()
		if item and isOpen then
			Data.ask("temper", item.id, (item.level or 0) + 1)
		end
	end)

	return panel, function(chosen, isHere)
		item = chosen
		for _, child in panel:GetChildren() do
			child.Visible = item ~= nil
		end
		if not item then
			return
		end
		local rarity, level = Gear.rarityOf(item), item.level or 0
		local isMost = level >= Gear.MOST_LEVEL
		icon(item)
		stroke.Color = rarity.color
		title.Text, title.TextColor3 = Gear.nameOf(item), rarity.color
		kind.Text = string.format("%s, %s", rarity.name, item.slot)
		step.Text = if isMost then "PERFECT" else string.format("+%d  >  +%d", level, level + 1)
		for index, pip in pips do
			pip.BackgroundColor3 = if index <= level then HOT elseif index == level + 1 then Ui.GREY else Ui.RAISED
		end
		local lines, mains = Gear.lines(item)
		local raised = table.clone(item)
		raised.level = math.min(level + 1, Gear.MOST_LEVEL)
		local later = Gear.lines(raised)
		for index, row in rows do
			row.row.Visible = index <= mains
			if index <= mains then
				row.now.Text = Gear.describe(lines[index][1], lines[index][2])
				row.arrow.Visible, row.later.Visible = not isMost, not isMost
				row.later.Text = Gear.describe(later[index][1], later[index][2])
			end
		end
		local gain = not isMost and powerGain(item, level + 1)
		power.Text = if gain then string.format("+%d Power", gain) elseif isMost then "" else "Not worn"
		power.TextColor3 = if gain then Ui.GREEN else Ui.SOFT
		isOpen = Workshop.price(buy, shard, if isMost then "As good as it gets" else "TEMPER", Forging.temperPrice(item), isHere)
	end
end

local function buildFuse(parent, drop, fill)
	local panel = Ui.frame({ Name = "Fuse", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false }, parent)
	Ui.label({ Position = UDim2.fromOffset(18, 16), Size = UDim2.new(1, -36, 0, 20), Font = Ui.TEXT, TextSize = 16, TextColor3 = Ui.SOFT, TextXAlignment = LEFT, Text = "Melt three items of one rarity into one of the next" }, panel)
	local slots = {}
	for index = 1, Forging.FUSES do
		local button = Ui.button({ Name = "Slot" .. index, Position = UDim2.new((index - 1) / 3, 18 - (index - 1) * 8, 0, 50), Size = UDim2.new(1 / 3, -20, 0, 132), BackgroundColor3 = Ui.DARK }, panel)
		slots[index] = {
			stroke = Ui.stroke(button, Ui.GREY),
			icon = Showcase.icon({ Position = UDim2.fromOffset(6, 6), Size = UDim2.new(1, -12, 1, -32) }, 154 / 100, button),
			name = Ui.label({ AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 4, 1, -6), Size = UDim2.new(1, -8, 0, 16), Font = Ui.TEXT, TextSize = 13, TextTruncate = Enum.TextTruncate.AtEnd }, button),
			empty = Ui.label({ Size = UDim2.new(1, 0, 1, -10), Font = Ui.HEAD, TextSize = 24, TextColor3 = Ui.GREY, Text = "+" }, button),
		}
		button.Activated:Connect(function()
			drop(index)
		end)
	end
	-- Where the three run together.
	Ui.frame({ Position = UDim2.fromOffset(100, 192), Size = UDim2.new(1, -200, 0, 2), BackgroundColor3 = Ui.GREY }, panel)
	Ui.frame({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 192), Size = UDim2.fromOffset(2, 16), BackgroundColor3 = Ui.GREY }, panel)
	local result = Ui.rounded(Ui.frame({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 208), Size = UDim2.fromOffset(220, 124), BackgroundColor3 = Ui.DARK }, panel), 8)
	local stroke = Ui.stroke(result, Ui.GREY, 2)
	local icon = Showcase.icon({ Position = UDim2.fromOffset(6, 6), Size = UDim2.new(1, -12, 1, -12) }, 208 / 112, result)
	local unknown = Ui.label({ Size = UDim2.fromScale(1, 1), Font = Ui.HEAD, TextSize = 40, TextColor3 = Ui.GREY, Text = "?" }, result)
	local words = Ui.label({ Position = UDim2.fromOffset(18, 340), Size = UDim2.new(1, -36, 0, 22), TextSize = 17 }, panel)
	local random = Ui.button({ Name = "Pick", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 18, 1, -64), Size = UDim2.fromOffset(150, 50), TextSize = 15, Text = "Pick for me" }, panel)
	random.Activated:Connect(fill)
	local buy = Ui.button({ Name = "Fuse", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -18, 1, -64), Size = UDim2.new(1, -196, 0, 50), TextSize = 19 }, panel)
	local shard = Ui.shard(buy, 12)

	local items, isOpen = {}, false
	buy.Activated:Connect(function()
		if isOpen then
			local ids = {}
			for index, item in items do
				ids[index] = item.id
			end
			Data.ask("fuse", ids)
		end
	end)

	return panel, function(chosen, isHere)
		items = chosen
		for index, slot in slots do
			local item = items[index]
			slot.icon(item)
			slot.empty.Visible = item == nil
			slot.name.Text = if item then Gear.nameOf(item) else ""
			slot.stroke.Color = if item then Gear.rarityOf(item).color else Ui.GREY
		end
		local made = if #items == 0 then Data.fused else nil
		local problem = Forging.fuseProblem(items, Data.worn)
		local nextRarity = if items[1] then Gear.RARITIES[items[1].rarity + 1] else nil
		icon(made)
		unknown.Visible = made == nil
		unknown.TextColor3 = if nextRarity then nextRarity.color else Ui.GREY
		stroke.Color = if made then Gear.rarityOf(made).color elseif nextRarity then nextRarity.color else Ui.GREY
		words.Text = if made then "You made " .. Gear.nameOf(made)
			elseif problem == "count" then (if nextRarity then string.format("%d more %s to go", Forging.FUSES - #items, Gear.rarityOf(items[1]).name) else "Click items in your bag to add them")
			elseif problem then PROBLEMS[problem]
			else string.format("One %s item, with a slot and set from these three", nextRarity.name)
		words.TextColor3 = if made then Gear.rarityOf(made).color elseif problem and problem ~= "count" then Ui.ORANGE elseif problem then Ui.SOFT else nextRarity.color
		isOpen = Workshop.price(buy, shard, "FUSE", if problem then nil else Forging.fusePrice(items), isHere)
	end
end

return function(frame)
	Ui.heading("FORGE", UDim2.fromOffset(20, 14), frame, HOT)
	local count = Ui.label({ Position = UDim2.fromOffset(170, 20), Size = UDim2.fromOffset(180, 20), Font = Ui.TEXT, TextSize = 15, TextColor3 = Ui.SOFT, TextXAlignment = Enum.TextXAlignment.Right }, frame)
	local selected -- item id, to temper
	local fusing = {} -- item ids
	local mode = "Temper"
	local refresh

	local show = BagGrid.build({ Name = "Bag", Position = UDim2.fromOffset(20, 56), Size = UDim2.new(0, BagGrid.WIDE, 1, -76) }, frame, function(id)
		if mode == "Temper" then
			selected = id
		else
			local place = table.find(fusing, id)
			if place then
				table.remove(fusing, place)
			elseif #fusing < Forging.FUSES then
				table.insert(fusing, id)
			end
		end
		refresh()
	end)

	local side = Ui.rounded(Ui.frame({ Position = UDim2.fromOffset(SIDE_LEFT, 56), Size = UDim2.new(1, -SIDE_LEFT - 20, 1, -76), BackgroundColor3 = Ui.PANEL }, frame), 10)
	local tabs = {}
	for index, name in { "Temper", "Fuse" } do
		tabs[name] = Ui.button({ Name = name, Position = UDim2.fromOffset(SIDE_LEFT + (index - 1) * 146, 10), Size = UDim2.fromOffset(140, 38), TextSize = 17, Text = name }, frame)
		tabs[name].Activated:Connect(function()
			mode = name
			refresh()
		end)
	end
	local panels, update = {}, {}
	panels.Temper, update.Temper = buildTemper(side)
	panels.Fuse, update.Fuse = buildFuse(side, function(index)
		table.remove(fusing, index)
		refresh()
	end, function()
		-- The three least useful items of the lowest rarity there are three of.
		local piles = {}
		for _, item in BagGrid.sorted() do
			if Data.worn[item.slot] ~= item.id and item.rarity < #Gear.RARITIES and not item.level and not item.enchant then
				piles[item.rarity] = piles[item.rarity] or {}
				table.insert(piles[item.rarity], 1, item.id)
			end
		end
		fusing = {}
		for rarity = 1, #Gear.RARITIES do
			if piles[rarity] and #piles[rarity] >= Forging.FUSES then
				fusing = table.move(piles[rarity], 1, Forging.FUSES, 1, {})
				break
			end
		end
		refresh()
	end)
	local checkHere = Workshop.notice("Forge", "The Smith is in the Bastion, to the right of the way to the Spire", UDim2.new(0, 18, 1, -52), UDim2.new(1, -36, 0, 38), side)

	function refresh()
		local isHere = checkHere()
		local sorted = BagGrid.sorted()
		count.Text = string.format("Bag %d / %d", #sorted, Gear.BAG)
		if not (selected and Gear.find(Data.bag, selected)) then
			selected = sorted[1] and sorted[1].id
		end
		for index = #fusing, 1, -1 do
			if not Gear.find(Data.bag, fusing[index]) then
				table.remove(fusing, index)
			end
		end
		for name, tab in tabs do
			tab.BackgroundColor3 = if name == mode then FIRE else Ui.PANEL
			tab.TextColor3 = if name == mode then Ui.WHITE else Ui.SOFT
			panels[name].Visible = name == mode
		end
		if mode == "Temper" then
			show(sorted, function(item)
				return item.id == selected
			end)
			update.Temper(selected and Gear.find(Data.bag, selected), isHere)
		else
			local items = {}
			for index, id in fusing do
				items[index] = Gear.find(Data.bag, id)
			end
			show(sorted, function(item)
				return table.find(fusing, item.id) ~= nil
			end, function(item)
				return Data.worn[item.slot] == item.id or item.rarity == #Gear.RARITIES or (items[1] ~= nil and item.rarity ~= items[1].rarity)
			end)
			update.Fuse(items, isHere)
		end
	end
	return {
		refresh = refresh,
		hidden = function()
			fusing, Data.fused = {}, nil
		end,
	}
end
