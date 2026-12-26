-- One thing in the shop: what it does, how far it has been improved, and a button
-- to buy the next step.

local Client = script.Parent.Parent
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Catalog = require(ReplicatedStorage.Shared.Catalog)
local Dashes = require(ReplicatedStorage.Shared.Dashes)
local Elements = require(ReplicatedStorage.Shared.Elements)
local Data = require(Client.Data)
local Ui = require(Client.Ui)

local LEFT = Enum.TextXAlignment.Left
local USED = Ui.USED
local TRACKS = { Movement = Ui.BLUE, Fist = Ui.BLUE, Katana = Ui.BLUE, Rings = Ui.BLUE, Bow = Ui.BLUE }

local UpgradeRow = {}

function UpgradeRow.colorOf(track)
	return TRACKS[track]
end

-- What to call this dash when asking the server to use it.
local function choiceOf(id)
	return if Catalog.list[id].element then "Element" else id
end

local function isInUse(id)
	local element = Catalog.list[id].element
	return Dashes.idOf(Data.dash, Data.element, Data.owned) == id and (not element or Data.element == element)
end

function UpgradeRow.build(id, index, parent)
	local item = Catalog.list[id]
	local row = Ui.rounded(Ui.frame({ Name = id, LayoutOrder = index, Size = UDim2.new(1, -10, 0, 104), BackgroundColor3 = Ui.PANEL }, parent), 10)
	local shown = {
		id = id,
		item = item,
		stroke = Ui.stroke(row, Ui.BLUE),
		name = Ui.label({ Position = UDim2.fromOffset(16, 10), Size = UDim2.fromOffset(300, 22), TextSize = 19, TextXAlignment = LEFT, AutomaticSize = Enum.AutomaticSize.X }, row),
		about = Ui.label({ Position = UDim2.fromOffset(16, 33), Size = UDim2.new(1, -210, 0, 18), Font = Ui.TEXT, TextSize = 15, TextColor3 = Ui.SOFT, TextXAlignment = LEFT }, row),
		nextText = Ui.label({ Position = UDim2.fromOffset(16, 74), Size = UDim2.new(1, -210, 0, 20), TextSize = 15, TextXAlignment = LEFT }, row),
		buy = Ui.button({ Name = "Buy", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 12), Size = UDim2.fromOffset(160, 38) }, row),
		pips = {},
	}
	shown.price = Ui.shard(shown.buy, 11)
	for pip = 1, Catalog.most(id) do
		shown.pips[pip] = Ui.rounded(Ui.frame({ Position = UDim2.fromOffset(16 + (pip - 1) * 38, 59), Size = UDim2.fromOffset(34, 5) }, row), 3)
	end
	shown.buy.Activated:Connect(function()
		UpgradeRow.buy(id)
	end)
	if item.dash then
		shown.use = Ui.button({ Name = "Use", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -14, 1, -12), Size = UDim2.fromOffset(160, 34), TextSize = 14 }, row)
		shown.use.Activated:Connect(function()
			if Data.has(id) then
				Data.ask("dash", choiceOf(id))
			end
		end)
	end
	return shown
end

-- What it still takes to own something, or nil when it is owned.
function UpgradeRow.missing(id)
	if Data.has(id) then
		return nil
	end
	local item, step = Catalog.list[id], Catalog.nextStep(Data.owned, id)
	local problem = Catalog.problem(Data.owned, id, Data.mastery(item.track), Data.shards())
	return if problem == "found" then item.found
		elseif problem == "after" then "Needs " .. Catalog.list[item.after].name
		elseif problem == "mastery" then string.format("Needs mastery %d", step.mastery)
		else Ui.number(step.price) .. " Shards"
end

-- Asks for the next step of something, if it can be bought.
function UpgradeRow.buy(id)
	local step = Catalog.nextStep(Data.owned, id)
	if step and not Catalog.problem(Data.owned, id, Data.mastery(Catalog.list[id].track), Data.shards()) then
		Data.ask("buy", id, step.rank)
	end
end

function UpgradeRow.refresh(shown)
	local id, item, owned = shown.id, shown.item, Data.owned
	local rank = Data.rank(id)
	local color = if item.element then Elements.list[item.element].color else TRACKS[item.track]
	local step = Catalog.nextStep(owned, id)
	local problem = Catalog.problem(owned, id, Data.mastery(item.track), Data.shards())
	shown.name.Text = Catalog.nameOf(owned, id)
	shown.name.TextColor3 = if Catalog.isEvolved(owned, id) then Ui.GOLD else Ui.WHITE
	shown.about.Text = item.about
	if item.dash then
		local dash = Dashes.list[id]
		shown.about.Text = string.format("%s   %d energy, %d studs, %.1f s", item.about, math.round(dash.energy * Catalog.dashCost(rank)), dash.distance, dash.cooldown)
	end
	for pip, frame in shown.pips do
		local isLast = item.evolved ~= nil and pip == Catalog.EVOLVED
		frame.BackgroundColor3 = if pip <= rank then (if isLast then Ui.GOLD else color) else Ui.RAISED
	end

	shown.nextText.Text = if not step then "Nothing left to improve"
		elseif step.rank == 1 and not item.steps then ""
		elseif step.evolves then "Evolves into " .. step.text
		else "Next: " .. step.text
	shown.nextText.TextColor3 = if step and step.evolves then Ui.GOLD else Ui.SOFT

	local canBuy = problem == nil
	shown.price.Visible = problem == nil or problem == "shards"
	shown.buy.Text = if problem == "max" then "Complete"
		elseif problem == "found" then item.found
		elseif problem == "after" then "Needs " .. Catalog.list[item.after].name
		elseif problem == "mastery" then "Needs mastery " .. step.mastery
		else "    " .. Ui.number(step.price)
	shown.buy.TextSize = if problem == "found" then 12 elseif problem == "after" or problem == "mastery" then 15 else 18
	shown.buy.BackgroundColor3 = if canBuy then (if step.evolves then Color3.fromRGB(122, 94, 36) else Ui.BUY) else Ui.RAISED
	shown.buy.TextTransparency = if canBuy then 0 else 0.45
	shown.buy.AutoButtonColor = canBuy

	if shown.use then
		local isUsed = isInUse(id)
		-- The dash of an element only comes out while that element is in use.
		shown.use.Visible = rank > 0 and (not item.element or Data.element == item.element)
		shown.use.Text = if isUsed then "In use" else "Use"
		shown.use.BackgroundColor3 = if isUsed then USED else Ui.RAISED
		shown.stroke.Enabled = isUsed
	else
		shown.stroke.Enabled = false
	end
end

return UpgradeRow
