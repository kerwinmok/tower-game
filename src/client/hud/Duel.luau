-- The switch for fighting other players, under the list of who is here. Only the open world
-- has it, and the server decides whether it may change.

local Players = game:GetService("Players")

local Client = script.Parent.Parent
local Data = require(Client.Data)
local Keybinds = require(Client.Keybinds)
local Ui = require(Client.Ui)

local WIDTH = 236
local LEFT = Enum.TextXAlignment.Left
local set = Ui.set
local me = Players.LocalPlayer

local Duel = {}

local chip, line, strip, state, key

function Duel.toggle()
	if (me:GetAttribute("Area") or 0) == 0 then
		Data.ask("pvp", not me:GetAttribute("PvP"))
	end
end

-- Whether this player and you can hurt each other right now, as far as the switches go.
function Duel.isRival(player)
	return player ~= me and me:GetAttribute("PvP") == true and player:GetAttribute("PvP") == true and player:GetAttribute("Area") == 0 and me:GetAttribute("Area") == 0
end

function Duel.build(parent, buttons)
	chip, line = Ui.plate({ Name = "PvP", LayoutOrder = 11, Size = UDim2.fromOffset(WIDTH, 30) }, 8, parent, "TextButton")
	Duel.frame = chip
	buttons.PvP = chip
	strip = Ui.frame({ Size = UDim2.new(0, 3, 1, 0) }, chip)
	Ui.label({ Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -90, 1, 0), TextSize = 14, TextXAlignment = LEFT, Text = "Fight players" }, chip)
	state = Ui.label({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -44, 0, 0), Size = UDim2.new(0, 40, 1, 0), Font = Ui.HEAVY, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Right }, chip)
	key = Ui.keyCap({ AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0), BackgroundColor3 = Ui.SOFT }, chip)
end

function Duel.update()
	local isOn = me:GetAttribute("PvP") == true
	set(chip, "Visible", (me:GetAttribute("Area") or 0) == 0)
	set(state, "Text", if isOn then "ON" else "OFF")
	set(state, "TextColor3", if isOn then Ui.RED else Ui.SOFT)
	set(strip, "BackgroundColor3", if isOn then Ui.RED else Ui.GREY)
	set(chip, "BackgroundTransparency", if isOn then 0.08 else 0.35)
	line(if isOn then Ui.RED:Lerp(Ui.GREY, 0.5) else Ui.GREY, if isOn then 0 else 0.45)
	set(key, "Text", Keybinds.label("PvP"))
	set(key, "Visible", key.Text ~= "")
end

return Duel
