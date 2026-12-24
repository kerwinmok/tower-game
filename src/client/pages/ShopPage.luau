-- The shop: a tab for each mastery track, with everything it opens.

local Client = script.Parent.Parent
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Catalog = require(ReplicatedStorage.Shared.Catalog)
local Dashes = require(ReplicatedStorage.Shared.Dashes)
local Mastery = require(ReplicatedStorage.Shared.Mastery)
local Data = require(Client.Data)
local Keybinds = require(Client.Keybinds)
local Ui = require(Client.Ui)
local create = require(Client.Create)

local LEFT = Enum.TextXAlignment.Left
local USED = Color3.fromRGB(40, 92, 116)
local COLORS = { Movement = Ui.GREEN, Fist = Ui.ORANGE, Katana = Ui.BLUE }
local TEACHES = {
	Movement = "Grows when you dodge attacks, and hit enemies during or just after a dash or Blitz Run",
	Fist = "Grows when your punches and slams land",
	Katana = "Grows when your slashes land",
}

local function buildRow(id, index, parent)
	local item = Catalog.list[id]
	local row = Ui.rounded(Ui.frame({ Name = id, LayoutOrder = index, Size = UDim2.new(1, -10, 0, 104), BackgroundColor3 = Ui.DARK }, parent), 10)
	local shown = {
		item = item,
		row = row,
		stroke = Ui.stroke(row, Ui.BLUE),
		name = Ui.label({ Position = UDim2.fromOffset(16, 10), Size = UDim2.fromOffset(300, 22), TextSize = 18, TextXAlignment = LEFT, AutomaticSize = Enum.AutomaticSize.X }, row),
		about = Ui.label({ Position = UDim2.fromOffset(16, 33), Size = UDim2.fromOffset(480, 18), Font = Enum.Font.GothamMedium, TextSize = 13, TextColor3 = Ui.SOFT, TextXAlignment = LEFT }, row),
		nextText = Ui.label({ Position = UDim2.fromOffset(16, 74), Size = UDim2.fromOffset(480, 20), TextSize = 13, TextXAlignment = LEFT }, row),
		buy = Ui.button({ Name = "Buy", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 12), Size = UDim2.fromOffset(160, 38) }, row),
		pips = {},
	}
	shown.price = Ui.shard(shown.buy, 11)
	for pip = 1, Catalog.most(id) do
		shown.pips[pip] = Ui.rounded(Ui.frame({ Position = UDim2.fromOffset(16 + (pip - 1) * 34, 58), Size = UDim2.fromOffset(30, 6) }, row), 3)
	end
	shown.buy.Activated:Connect(function()
		local step = Catalog.nextStep(Data.owned, id)
		if step and not Catalog.problem(Data.owned, id, Data.mastery(item.track), Data.shards()) then
			Data.ask("buy", id, step.rank)
		end
	end)
	if item.dash then
		shown.use = Ui.button({ Name = "Use", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -14, 1, -12), Size = UDim2.fromOffset(160, 34), TextSize = 14 }, row)
		shown.use.Activated:Connect(function()
			if Data.has(id) then
				Data.ask("dash", id)
			end
		end)
	end
	return shown
end

local function refreshRow(id, shown)
	local item, owned, rank = shown.item, Data.owned, Data.rank(id)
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
		frame.BackgroundColor3 = if pip <= rank then (if isLast then Ui.GOLD else COLORS[item.track]) else Ui.RAISED
	end

	shown.nextText.Text = if not step then "Nothing left to improve"
		elseif step.rank == 1 and not item.steps then ""
		elseif step.evolves then "Evolves into " .. step.text
		else "Next: " .. step.text
	shown.nextText.TextColor3 = if step and step.evolves then Ui.GOLD else Ui.SOFT

	local canBuy = problem == nil
	shown.price.Visible = problem == nil or problem == "shards"
	shown.buy.Text = if problem == "max" then "Complete"
		elseif problem == "after" then "Needs " .. Catalog.list[item.after].name
		elseif problem == "mastery" then "Needs mastery " .. step.mastery
		else "    " .. Ui.number(step.price)
	shown.buy.TextSize = if problem == "after" or problem == "mastery" then 13 else 16
	shown.buy.BackgroundColor3 = if canBuy then (if step.evolves then Color3.fromRGB(150, 110, 30) else Color3.fromRGB(38, 110, 66)) else Ui.RAISED
	shown.buy.TextTransparency = if canBuy then 0 else 0.45
	shown.buy.AutoButtonColor = canBuy

	if shown.use then
		local isUsed = Data.dash == id
		shown.use.Visible = rank > 0
		shown.use.Text = if isUsed then "In use" else "Use"
		shown.use.BackgroundColor3 = if isUsed then USED else Ui.RAISED
	end
	shown.stroke.Enabled = shown.use ~= nil and Data.dash == id
end

return function(frame)
	local tabs = Ui.frame({ Position = UDim2.fromOffset(20, 16), Size = UDim2.fromOffset(500, 44), BackgroundTransparency = 1 }, frame)
	Ui.list(tabs, 8, { FillDirection = Enum.FillDirection.Horizontal })
	local balance = Ui.balance({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -20, 0, 20) }, frame)
	local level = Ui.label({ Position = UDim2.fromOffset(20, 70), Size = UDim2.fromOffset(400, 20), TextSize = 15, TextXAlignment = LEFT }, frame)
	local work = Ui.label({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -20, 0, 70), Size = UDim2.fromOffset(200, 20), Font = Enum.Font.GothamMedium, TextSize = 13, TextColor3 = Ui.SOFT, TextXAlignment = Enum.TextXAlignment.Right }, frame)
	local bar = Ui.bar({ Position = UDim2.fromOffset(20, 94), Size = UDim2.new(1, -40, 0, 8) }, Ui.BLUE, frame)
	local hint = Ui.label({ Position = UDim2.fromOffset(20, 106), Size = UDim2.new(1, -40, 0, 18), Font = Enum.Font.GothamMedium, TextSize = 12, TextColor3 = Ui.SOFT, TextXAlignment = LEFT }, frame)

	local showing = Mastery.ORDER[1]
	local tracks = {}
	local refresh
	for index, track in Mastery.ORDER do
		local list = create("ScrollingFrame", {
			Name = track, Position = UDim2.fromOffset(20, 134), Size = UDim2.new(1, -30, 1, -146), BackgroundTransparency = 1, BorderSizePixel = 0,
			ScrollBarThickness = 6, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, Visible = false,
		}, frame)
		Ui.list(list, 8)
		local rows = {}
		for place, id in Catalog.ORDER[track] do
			rows[id] = buildRow(id, place, list)
		end
		local tab = Ui.button({ Name = track, LayoutOrder = index, Size = UDim2.fromOffset(150, 42), TextSize = 16, Text = track }, tabs)
		tab.Activated:Connect(function()
			showing = track
			refresh()
		end)
		tracks[track] = { list = list, rows = rows, tab = tab }
	end

	function refresh()
		balance()
		for track, shown in tracks do
			shown.list.Visible = track == showing
			shown.tab.BackgroundColor3 = if track == showing then Ui.RAISED else Ui.DARK
			shown.tab.TextColor3 = if track == showing then COLORS[track] else Ui.SOFT
		end
		local mastery, done = Data.mastery(showing)
		local isMost = mastery == Mastery.MAX
		level.Text = string.format("%s mastery %d", showing, mastery)
		level.TextColor3 = COLORS[showing]
		work.Text = if isMost then "Mastered" else string.format("%d / %d", done, Mastery.needed(mastery))
		bar.Size = UDim2.fromScale(if isMost then 1 else done / Mastery.needed(mastery), 1)
		bar.BackgroundColor3 = COLORS[showing]
		local key = Keybinds.label("NextDash")
		hint.Text = TEACHES[showing] .. (if showing == "Movement" and key ~= "" then ".  " .. key .. " changes dash" else "")
		for id, row in tracks[showing].rows do
			refreshRow(id, row)
		end
	end
	return { refresh = refresh }
end
