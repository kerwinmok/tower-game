--[[
	The Tower Hub: every floor with its enemies and boss, and next to it your own record and
	who else is here. Floors are entered from the Bastion: at the Spire's gate or at the table
	with the Spire on it. Both open this page.
]]

local Client = script.Parent.Parent
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Bastion = require(ReplicatedStorage.Shared.Bastion)
local Elements = require(ReplicatedStorage.Shared.Elements)
local Floors = require(ReplicatedStorage.Shared.Floors)
local Loadout = require(ReplicatedStorage.Shared.Loadout)
local MobTypes = require(ReplicatedStorage.Shared.MobTypes)
local Stats = require(ReplicatedStorage.Shared.Stats)
local Catalog = require(ReplicatedStorage.Shared.Catalog)
local Data = require(Client.Data)
local Messages = require(Client.hud.Messages)
local Ui = require(Client.Ui)
local create = require(Client.Create)

local LEFT, RIGHT = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right
local CARD, GAP = 172, 12
local GATE_REACH = 55 -- the server lets you in from a little further away
local MOST = 6

local me = Players.LocalPlayer

-- At the gate, or at the table with the Spire on it.
local function canTravel()
	local gate = Workspace:FindFirstChild("Map") and Workspace.Map:FindFirstChild("Gate", true)
	local root = me.Character and me.Character:FindFirstChild("HumanoidRootPart")
	return gate ~= nil and root ~= nil and ((gate.Position - root.Position).Magnitude < GATE_REACH or Bastion.isAt(root.Position, "Floors"))
end

-- The kinds of enemies on a floor, the most common first.
local function rolesOf(info)
	local names = {}
	for name in info.mobs do
		table.insert(names, name)
	end
	table.sort(names, function(a, b)
		return if info.mobs[a] ~= info.mobs[b] then info.mobs[a] > info.mobs[b] else a < b
	end)
	for index, name in names do
		names[index] = MobTypes[name].role
	end
	return table.concat(names, "   ")
end

local function buildCard(number, info, parent)
	local card, line = Ui.plate({ Name = "Floor" .. number, LayoutOrder = number, Size = UDim2.new(1, -12, 0, CARD) }, 22, parent)
	Ui.shade(card, Ui.PANEL:Lerp(info.wall, 0.42), Ui.PANEL)
	Ui.frame({ Size = UDim2.new(0, 5, 1, 0), BackgroundColor3 = info.glow }, card)
	Ui.label({ Position = UDim2.fromOffset(26, 24), Size = UDim2.fromOffset(110, 120), Font = Ui.HEAD, TextSize = 74, TextColor3 = info.glow, TextTransparency = 0.15, Text = tostring(number) }, card)
	Ui.label({ Position = UDim2.fromOffset(152, 16), Size = UDim2.fromOffset(330, 26), Font = Ui.HEAD, TextSize = 20, TextXAlignment = LEFT, Text = string.upper(info.name) }, card)
	local function row(y, title, text)
		Ui.label({ Position = UDim2.fromOffset(152, y), Size = UDim2.fromOffset(76, 18), Font = Ui.TEXT, TextSize = 14, TextColor3 = Ui.SOFT, TextXAlignment = LEFT, Text = title }, card)
		Ui.label({ Position = UDim2.fromOffset(228, y), Size = UDim2.fromOffset(290, 18), TextSize = 15, TextXAlignment = LEFT, TextTruncate = Enum.TextTruncate.AtEnd, Text = text }, card)
	end
	Ui.label({ Position = UDim2.fromOffset(152, 44), Size = UDim2.fromOffset(420, 18), TextSize = 15, TextColor3 = info.glow:Lerp(Ui.WHITE, 0.5), TextXAlignment = LEFT, Text = info.about }, card)
	row(70, "Enemies", "Level " .. info.level)
	row(90, "Roles", rolesOf(info))
	row(110, "Boss", string.format("%s, level %d", info.bossTitle or MobTypes[info.boss].name, info.bossLevel))
	row(130, "First clear", string.format("%s XP and %s Shards", Ui.number(info.reward), Ui.number(info.shards)))
	return {
		line = line,
		state = Ui.label({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -18, 0, 22), Size = UDim2.fromOffset(150, 20), Font = Ui.HEAVY, TextSize = 15, TextXAlignment = RIGHT }, card),
		enter = Ui.button({ Name = "Enter", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -30, 1, -24), Size = UDim2.fromOffset(128, 42) }, card),
	}
end

return function(frame)
	Ui.heading("CHOOSE A FLOOR", UDim2.fromOffset(16, 12), frame)
	local hint = Ui.label({ Position = UDim2.fromOffset(16, 40), Size = UDim2.fromOffset(600, 18), Font = Ui.TEXT, TextSize = 15, TextColor3 = Ui.SOFT, TextXAlignment = LEFT }, frame)
	local list = create("ScrollingFrame", {
		Name = "Floors", Position = UDim2.fromOffset(16, 70), Size = UDim2.new(1, -302, 1, -78), BackgroundTransparency = 1, BorderSizePixel = 0,
		ScrollBarThickness = 5, ScrollBarImageColor3 = Ui.GREY, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
	}, frame)
	Ui.list(list, GAP)
	create("UIPadding", { PaddingLeft = UDim.new(0, 1), PaddingTop = UDim.new(0, 1), PaddingBottom = UDim.new(0, 2) }, list) -- room for the outlines
	local cards = {}
	for number, info in Floors.list do
		local card = buildCard(number, info, list)
		card.enter.Activated:Connect(function()
			if number <= (me:GetAttribute("Highest") or 1) and canTravel() then
				Ui.closeAll()
				Messages.banner("FLOOR " .. number, info.name, info.glow)
				Data.ask("travel", number)
			end
		end)
		cards[number] = card
	end

	local side = Ui.frame({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -4, 0, 12), Size = UDim2.new(0, 262, 1, -20), BackgroundTransparency = 1 }, frame)
	Ui.heading("YOUR RECORD", UDim2.fromOffset(0, 0), side)
	local record = Ui.plate({ Position = UDim2.fromOffset(0, 34), Size = UDim2.new(1, 0, 0, 176) }, 16, side)
	local values = {}
	for index, title in { "Level", "Power", "Highest floor", "Weapon", "Element" } do
		local y = 14 + (index - 1) * 30
		Ui.label({ Position = UDim2.fromOffset(16, y), Size = UDim2.new(1, -32, 0, 22), Font = Ui.TEXT, TextSize = 15, TextColor3 = Ui.SOFT, TextXAlignment = LEFT, Text = title }, record)
		values[title] = Ui.label({ Position = UDim2.fromOffset(16, y), Size = UDim2.new(1, -32, 0, 22), Font = Ui.HEAVY, TextSize = 16, TextXAlignment = RIGHT }, record)
	end
	Ui.heading("ONLINE", UDim2.fromOffset(0, 232), side)
	local rows = {}
	for index = 1, MOST do
		local row = Ui.frame({ Position = UDim2.fromOffset(0, 266 + (index - 1) * 42), Size = UDim2.new(1, 0, 0, 38), BackgroundColor3 = Ui.PANEL, Visible = false }, side)
		rows[index] = {
			frame = row,
			strip = Ui.frame({ Size = UDim2.new(0, 3, 1, 0) }, row),
			name = Ui.label({ Position = UDim2.fromOffset(14, 0), Size = UDim2.new(1, -120, 1, 0), TextSize = 16, TextXAlignment = LEFT, TextTruncate = Enum.TextTruncate.AtEnd }, row),
			where = Ui.label({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 0), Size = UDim2.new(0, 110, 1, 0), Font = Ui.TEXT, TextSize = 14, TextColor3 = Ui.SOFT, TextXAlignment = RIGHT }, row),
		}
	end

	return {
		refresh = function()
			local highest, canEnter = me:GetAttribute("Highest") or 1, canTravel()
			hint.Text = if canEnter then "Pick a floor to go in." else "Floors are entered from the Bastion, at the gate of the Spire."
			for number, card in cards do
				local isOpen = number <= highest
				local info = Floors.list[number]
				card.state.Text = if not isOpen then "LOCKED" elseif number < highest then "CLEARED" else "OPEN"
				card.state.TextColor3 = if not isOpen then Ui.SOFT elseif number < highest then Ui.GREEN else info.glow
				card.line(if isOpen then info.glow:Lerp(Ui.GREY, 0.5) else Ui.GREY)
				card.enter.Text = if not isOpen then "Clear floor " .. number - 1 elseif canEnter then "Enter" else "In the Bastion"
				card.enter.TextSize = if isOpen and canEnter then 18 else 14
				card.enter.BackgroundColor3 = if isOpen and canEnter then Ui.BUY else Ui.RAISED
				card.enter.TextTransparency = if isOpen and canEnter then 0 else 0.45
				card.enter.AutoButtonColor = isOpen and canEnter
			end
			local weapon = me.Character and me.Character:GetAttribute("Weapon") or Loadout.START
			local element = Elements.of(Data.element)
			values.Level.Text = tostring(Data.level())
			values.Power.Text = Ui.number(Stats.rating(Data.level(), Data.stats()))
			values["Highest floor"].Text = tostring(math.min(highest, #Floors.list))
			values.Weapon.Text = Catalog.nameOf(Data.owned, weapon)
			values.Element.Text, values.Element.TextColor3 = element.name, element.color
			local everyone = Players:GetPlayers()
			for index, row in rows do
				local player = everyone[index]
				row.frame.Visible = player ~= nil
				if player then
					local area = player:GetAttribute("Area") or 0
					row.strip.BackgroundColor3 = Elements.of(player:GetAttribute("Element")).color
					row.name.Text = player.DisplayName
					row.where.Text = string.format("LV %d   %s", player:GetAttribute("Level") or 1, if area == 0 then "City" else "Floor " .. area)
				end
			end
		end,
	}
end
