-- The Enchanter: three enchants for whichever item is chosen, each of them in three ranks.
-- An item holds one at a time. Only works while you stand by the Archivist.

local Client = script.Parent.Parent
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Enchants = require(ReplicatedStorage.Shared.Enchants)
local Gear = require(ReplicatedStorage.Shared.Gear)
local Data = require(Client.Data)
local Showcase = require(Client.Showcase)
local Ui = require(Client.Ui)
local BagGrid = require(script.Parent.BagGrid)
local Workshop = require(script.Parent.Workshop)

local LEFT = Enum.TextXAlignment.Left
local SIDE_LEFT = BagGrid.WIDE + 38
local PALE = Color3.fromRGB(253, 226, 150)
local CARD = 94

return function(frame)
	Ui.heading("ENCHANT", UDim2.fromOffset(20, 14), frame, PALE)
	local count = Ui.label({ Position = UDim2.fromOffset(170, 20), Size = UDim2.fromOffset(180, 20), Font = Ui.TEXT, TextSize = 15, TextColor3 = Ui.SOFT, TextXAlignment = Enum.TextXAlignment.Right }, frame)
	Ui.label({ Position = UDim2.fromOffset(SIDE_LEFT, 20), Size = UDim2.new(1, -SIDE_LEFT - 20, 0, 20), Font = Ui.TEXT, TextSize = 15, TextColor3 = Ui.SOFT, TextXAlignment = LEFT, Text = "One enchant on each item. Buy it again to raise its rank" }, frame)

	local selected -- item id
	local sure -- the enchant that one more click puts over another one
	local refresh
	local show = BagGrid.build({ Name = "Bag", Position = UDim2.fromOffset(20, 56), Size = UDim2.new(0, BagGrid.WIDE, 1, -76) }, frame, function(id)
		selected, sure = id, nil
		refresh()
	end)

	local side = Ui.rounded(Ui.frame({ Position = UDim2.fromOffset(SIDE_LEFT, 56), Size = UDim2.new(1, -SIDE_LEFT - 20, 1, -76), BackgroundColor3 = Ui.PANEL }, frame), 10)
	local inside = Ui.frame({ Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, side)
	local stage = Ui.rounded(Ui.frame({ Position = UDim2.fromOffset(18, 18), Size = UDim2.fromOffset(150, 118), BackgroundColor3 = Ui.DARK }, inside), 8)
	local stroke = Ui.stroke(stage, Ui.GREY)
	local icon = Showcase.icon({ Position = UDim2.fromOffset(6, 6), Size = UDim2.new(1, -12, 1, -12) }, 138 / 106, stage)
	local title = Ui.label({ Position = UDim2.fromOffset(188, 18), Size = UDim2.new(1, -206, 0, 46), Font = Ui.HEAD, TextSize = 17, TextXAlignment = LEFT, TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true }, inside)
	local now = Ui.label({ Position = UDim2.fromOffset(188, 70), Size = UDim2.new(1, -206, 0, 22), TextSize = 18, TextColor3 = PALE, TextXAlignment = LEFT }, inside)
	local does = Ui.label({ Position = UDim2.fromOffset(188, 94), Size = UDim2.new(1, -206, 0, 38), Font = Ui.TEXT, TextSize = 15, TextColor3 = Ui.SOFT, TextXAlignment = LEFT, TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true }, inside)

	local cards = {}
	for index = 1, 3 do
		local card, line = Ui.plate({ Name = "Enchant" .. index, Position = UDim2.fromOffset(18, 152 + (index - 1) * (CARD + 8)), Size = UDim2.new(1, -36, 0, CARD), BackgroundColor3 = Ui.DARK }, 14, inside)
		local shown = {
			line = line,
			name = Ui.label({ Position = UDim2.fromOffset(16, 12), Size = UDim2.fromOffset(200, 20), Font = Ui.HEAD, TextSize = 15, TextXAlignment = LEFT }, card),
			about = Ui.label({ Position = UDim2.fromOffset(16, 38), Size = UDim2.new(1, -220, 0, 40), Font = Ui.TEXT, TextSize = 15, TextColor3 = Ui.SOFT, TextXAlignment = LEFT, TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true }, card),
			buy = Ui.button({ Name = "Buy", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -18, 0.5, 0), Size = UDim2.fromOffset(170, 44), TextSize = 16 }, card),
			pips = {},
		}
		for rank = 1, Enchants.MOST do
			shown.pips[rank] = Ui.frame({ Position = UDim2.fromOffset(190 + (rank - 1) * 18, 17), Size = UDim2.fromOffset(9, 9), Rotation = 45 }, card)
		end
		shown.shard = Ui.shard(shown.buy, 11)
		shown.buy.Activated:Connect(function()
			local item = selected and Gear.find(Data.bag, selected)
			if not item or not shown.isOpen then
				return
			elseif item.enchant and item.enchant[1] ~= shown.id and sure ~= shown.id then
				sure = shown.id
				refresh()
				return
			end
			sure = nil
			Data.ask("enchant", item.id, shown.id, Enchants.nextRank(item, shown.id))
		end)
		cards[index] = shown
	end
	local checkHere = Workshop.notice("Enchant", "The Archivist is in the Bastion, by the crystal on the far right", UDim2.new(0, 18, 1, -52), UDim2.new(1, -36, 0, 38), side)

	function refresh()
		local isHere = checkHere()
		local sorted = BagGrid.sorted()
		count.Text = string.format("Bag %d / %d", #sorted, Gear.BAG)
		local item = selected and Gear.find(Data.bag, selected)
		if not item then
			item, sure = sorted[1], nil
			selected = item and item.id
		end
		show(sorted, function(other)
			return other.id == selected
		end)
		inside.Visible = item ~= nil
		if not item then
			return
		end
		local rarity = Gear.rarityOf(item)
		icon(item)
		stroke.Color = rarity.color
		title.Text, title.TextColor3 = Gear.nameOf(item), rarity.color
		local held = item.enchant
		now.Text = Enchants.nameOf(item) or "Not enchanted"
		now.TextColor3 = if held then PALE else Ui.SOFT
		does.Text = if held then Enchants.describe(Enchants.find(item.slot, held[1]), held[2]) else "Pick one of these three"
		for index, enchant in Enchants.slots[item.slot] do
			local shown = cards[index]
			local rank = if held and held[1] == enchant.id then held[2] else 0
			local nextRank = Enchants.nextRank(item, enchant.id)
			shown.id = enchant.id
			shown.name.Text = string.upper(enchant.id)
			shown.name.TextColor3 = if rank > 0 then PALE else Ui.WHITE
			shown.line(if rank > 0 then PALE else Ui.GREY)
			shown.about.Text = Enchants.describe(enchant, nextRank or rank)
			for place, pip in shown.pips do
				pip.BackgroundColor3 = if place <= rank then PALE else Ui.GREY
			end
			local price = nextRank and Enchants.price(nextRank, Gear.SETS[item.set].tier)
			local label = if not nextRank then "Complete" elseif sure == enchant.id then "Replace?" else "Rank " .. Enchants.NUMERALS[nextRank]
			shown.isOpen = Workshop.price(shown.buy, shown.shard, label, price, isHere)
			if sure == enchant.id and shown.isOpen then
				shown.buy.BackgroundColor3 = Color3.fromRGB(140, 50, 44)
			end
		end
	end
	return {
		refresh = refresh,
		hidden = function()
			sure = nil
		end,
	}
end
