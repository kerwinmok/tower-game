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

return ForgePage
