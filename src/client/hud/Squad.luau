-- Everyone in the server: their level, weapon, element and health, you first. It can be
-- switched off in the settings.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Client = script.Parent.Parent
local Elements = require(ReplicatedStorage.Shared.Elements)
local Loadout = require(ReplicatedStorage.Shared.Loadout)
local Icons = require(Client.Icons)
local Settings = require(Client.Settings)
local Ui = require(Client.Ui)
local Duel = require(script.Parent.Duel)

local LEFT, RIGHT = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right
local WIDTH, MOST = 236, 6
local label, set = Ui.label, Ui.set

local me = Players.LocalPlayer

local Squad = {}

local title
local rows = {}

function Squad.build(parent)
	local frame = Ui.frame({ Name = "Squad", LayoutOrder = 10, AutomaticSize = Enum.AutomaticSize.Y, Size = UDim2.fromOffset(WIDTH, 0), BackgroundTransparency = 1 }, parent)
	Squad.frame = frame
	Ui.list(frame, 4)
	title = label({ Size = UDim2.new(1, 0, 0, 26), TextSize = 13, TextColor3 = Ui.SOFT, TextXAlignment = LEFT, TextYAlignment = Enum.TextYAlignment.Bottom, TextStrokeTransparency = 0.6 }, frame)
	for index = 1, MOST do
		local row = Ui.frame({ Name = "Row" .. index, LayoutOrder = index, Size = UDim2.new(1, 0, 0, 32), BackgroundColor3 = Ui.PANEL, BackgroundTransparency = 0.25, Visible = false }, frame)
		local health = Ui.frame({ AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 3, 1, 0), Size = UDim2.new(1, -3, 0, 3), BackgroundColor3 = Ui.RAISED }, row)
		rows[index] = {
			frame = row,
			strip = Ui.frame({ Size = UDim2.new(0, 3, 1, 0) }, row),
			fill = Ui.frame({ Size = UDim2.fromScale(1, 1), BackgroundColor3 = Ui.WHITE }, health),
			name = label({ Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -96, 1, -3), TextSize = 15, TextXAlignment = LEFT, TextTruncate = Enum.TextTruncate.AtEnd }, row),
			about = label({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -34, 0, 0), Size = UDim2.new(0, 60, 1, -3), Font = Ui.TEXT, TextSize = 13, TextColor3 = Ui.SOFT, TextXAlignment = RIGHT }, row),
			spot = Ui.frame({ AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, -1), Size = UDim2.fromOffset(18, 18), BackgroundTransparency = 1 }, row),
		}
	end
	Settings.watch("squad", function(isShown)
		frame.Visible = isShown
	end)
end

local function show(row, player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local color = Elements.of(player:GetAttribute("Element")).color
	local weapon = character and character:GetAttribute("Weapon") or Loadout.START
	local share = if humanoid then math.clamp(humanoid.Health / math.max(humanoid.MaxHealth, 1), 0, 1) else 0
	local isDown = share <= 0
	set(row.strip, "BackgroundColor3", color)
	set(row.name, "Text", player.DisplayName)
	set(row.name, "TextColor3", if isDown then Ui.SOFT elseif Duel.isRival(player) then Ui.RED else Ui.WHITE)
	local area = player:GetAttribute("Area") or 0
	set(row.about, "Text", if isDown then "DOWN" elseif area == (me:GetAttribute("Area") or 0) then "LV " .. (player:GetAttribute("Level") or 1) elseif area == 0 then "CITY" else "FLOOR " .. area)
	set(row.about, "TextColor3", if isDown then Ui.RED else Ui.SOFT)
	set(row.fill, "Size", UDim2.fromScale(math.round(share * 100) / 100, 1))
	set(row.fill, "BackgroundColor3", if share < 0.35 then Ui.RED else Ui.WHITE)
	local look = weapon .. tostring(color)
	if row.look ~= look then
		row.look = look
		if row.icon then
			row.icon.canvas:Destroy()
		end
		row.icon = Icons.draw(Loadout.of(weapon).slots.Attack.icon, 17, row.spot)
		Icons.paint(row.icon, color, 0)
	end
end

function Squad.update()
	if not Squad.frame.Visible then
		return
	end
	local everyone = Players:GetPlayers()
	table.sort(everyone, function(a, b)
		if (a == me) ~= (b == me) then
			return a == me
		end
		return a.UserId < b.UserId
	end)
	set(title, "Text", string.format("SQUAD   %d ONLINE", #everyone))
	for index, row in rows do
		local player = everyone[index]
		set(row.frame, "Visible", player ~= nil)
		if player then
			show(row, player)
		end
	end
end

return Squad
