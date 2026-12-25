-- Upgrades: a tab for each mastery track, with everything it opens. Elements have
-- a page of their own.

local Client = script.Parent.Parent
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Catalog = require(ReplicatedStorage.Shared.Catalog)
local Mastery = require(ReplicatedStorage.Shared.Mastery)
local Data = require(Client.Data)
local Keybinds = require(Client.Keybinds)
local Ui = require(Client.Ui)
local create = require(Client.Create)
local UpgradeRow = require(script.Parent.UpgradeRow)

local LEFT = Enum.TextXAlignment.Left
local TEACHES = {
	Movement = "Grows when you dodge attacks, and hit enemies during or just after a dash or Blitz Run",
	Fist = "Grows when your punches and slams land",
	Katana = "Grows when your slashes land",
	Rings = "Grows when your rings land",
	Bow = "Grows when your arrows land. A full draw teaches the most",
}

return function(frame)
	local tabs = Ui.frame({ Position = UDim2.fromOffset(16, 12), Size = UDim2.new(1, -36, 0, 42), BackgroundTransparency = 1 }, frame)
	Ui.list(tabs, 6, { FillDirection = Enum.FillDirection.Horizontal })
	local level = Ui.label({ Position = UDim2.fromOffset(16, 70), Size = UDim2.fromOffset(400, 20), TextSize = 15, TextXAlignment = LEFT }, frame)
	local work = Ui.label({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -20, 0, 70), Size = UDim2.fromOffset(200, 20), Font = Ui.TEXT, TextSize = 13, TextColor3 = Ui.SOFT, TextXAlignment = Enum.TextXAlignment.Right }, frame)
	local bar = Ui.bar({ Position = UDim2.fromOffset(16, 94), Size = UDim2.new(1, -40, 0, 8) }, Ui.BLUE, frame)
	local hint = Ui.label({ Position = UDim2.fromOffset(16, 106), Size = UDim2.new(1, -40, 0, 18), Font = Ui.TEXT, TextSize = 12, TextColor3 = Ui.SOFT, TextXAlignment = LEFT }, frame)

	local showing = Mastery.ORDER[1]
	local tracks = {}
	local refresh
	for index, track in Mastery.ORDER do
		if not Catalog.ORDER[track] then
			continue
		end
		local list = create("ScrollingFrame", {
			Name = track, Position = UDim2.fromOffset(16, 134), Size = UDim2.new(1, -30, 1, -146), BackgroundTransparency = 1, BorderSizePixel = 0,
			ScrollBarThickness = 6, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, Visible = false,
		}, frame)
		Ui.list(list, 8)
		local rows = {}
		for place, id in Catalog.ORDER[track] do
			rows[place] = UpgradeRow.build(id, place, list)
		end
		local tab = Ui.button({ Name = track, LayoutOrder = index, Size = UDim2.fromOffset(140, 42), TextSize = 17, Text = track }, tabs)
		tab.Activated:Connect(function()
			showing = track
			refresh()
		end)
		tracks[track] = { list = list, rows = rows, tab = tab }
	end

	function refresh()
		for track, shown in tracks do
			shown.list.Visible = track == showing
			shown.tab.BackgroundColor3 = if track == showing then Ui.USED else Ui.PANEL
			shown.tab.TextColor3 = if track == showing then Ui.WHITE else Ui.SOFT
		end
		local mastery, done = Data.mastery(showing)
		local isMost = mastery == Mastery.MAX
		level.Text = string.format("%s mastery %d", showing, mastery)
		level.TextColor3 = UpgradeRow.colorOf(showing)
		work.Text = if isMost then "Mastered" else string.format("%d / %d", done, Mastery.needed(mastery))
		bar.Size = UDim2.fromScale(if isMost then 1 else done / Mastery.needed(mastery), 1)
		bar.BackgroundColor3 = UpgradeRow.colorOf(showing)
		local key = Keybinds.label("NextDash")
		hint.Text = TEACHES[showing] .. (if showing == "Movement" and key ~= "" then ".  " .. key .. " changes dash" else "")
		for _, row in tracks[showing].rows do
			UpgradeRow.refresh(row)
		end
	end
	return {
		refresh = refresh,
		focus = function(track)
			showing = if tracks[track] then track else Catalog.list[track].track
		end,
	}
end
