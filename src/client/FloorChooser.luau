-- The list of floors that opens at the Spire's gate.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local Floors = require(ReplicatedStorage.Shared.Floors)
local Data = require(script.Parent.Data)
local Hud = require(script.Parent.Hud)
local Ui = require(script.Parent.Ui)

local FloorChooser = {}

local frame, rows

local function close()
	if frame.Visible then
		frame.Visible = false
		Ui.closed("floors")
	end
end

function FloorChooser.open()
	for _, row in rows:GetChildren() do
		if row:IsA("GuiButton") then
			row:Destroy()
		end
	end
	local highest = Players.LocalPlayer:GetAttribute("Highest") or 1
	local first
	for number, info in Floors.list do
		local isOpen = number <= highest
		local row = Ui.button({
			Name = "Floor" .. number, LayoutOrder = number, Size = UDim2.new(1, 0, 0, 56),
			BackgroundColor3 = if isOpen then Ui.RAISED else Ui.DARK, AutoButtonColor = isOpen, Selectable = isOpen,
			TextSize = 17, TextColor3 = if isOpen then Ui.WHITE else Ui.GREY,
			Text = if isOpen
				then string.format("Floor %d: %s   (enemies LV %d)", number, info.name, info.level)
				else string.format("Floor %d: locked, clear floor %d first", number, number - 1),
		}, rows)
		if isOpen then
			Ui.stroke(row, info.glow, 1)
			first = first or row
			row.Activated:Connect(function()
				close()
				Hud.banner("FLOOR " .. number, info.name, info.glow)
				Data.ask("travel", number)
			end)
		end
	end
	frame.Visible = true
	Ui.opened("floors", close, first)
end

function FloorChooser.start()
	local gui = Ui.screen("FloorChooser", 20)
	frame = Ui.rounded(Ui.frame({
		Name = "Panel", AnchorPoint = Ui.CENTRE, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(520, 340),
		BackgroundColor3 = Ui.DARK, BackgroundTransparency = 0.05, Visible = false,
	}, gui), 14)
	Ui.stroke(frame, Ui.BLUE)
	Ui.label({ Position = UDim2.fromOffset(0, 18), Size = UDim2.new(1, 0, 0, 30), Font = Enum.Font.GothamBlack, TextSize = 26, Text = "THE SPIRE" }, frame)
	rows = Ui.frame({ Name = "Rows", Position = UDim2.fromOffset(24, 64), Size = UDim2.new(1, -48, 0, 200), BackgroundTransparency = 1 }, frame)
	Ui.list(rows, 10)
	local button = Ui.button({ Name = "Close", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -16), Size = UDim2.fromOffset(140, 36), Text = "Close" }, frame)
	button.Activated:Connect(close)
end

return FloorChooser
