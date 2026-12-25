-- Spending stat points, with the finished numbers next to them.

local Client = script.Parent.Parent
local Stats = require(game:GetService("ReplicatedStorage").Shared.Stats)
local Data = require(Client.Data)
local Ui = require(Client.Ui)

local COLORS = { Vitality = Ui.RED, Strength = Ui.ORANGE, Agility = Ui.GREEN, Focus = Ui.GOLD, Spirit = Ui.BLUE }

local function percent(value)
	return string.format("%d%%", math.round(value * 100))
end

-- What the right-hand side lists.
local SUMMARY = {
	{ "Max health", function(stats) return tostring(stats.maxHealth) end },
	{ "Defense", function(stats) return tostring(stats.defense) end },
	{ "Max energy", function(stats) return tostring(math.round(stats.maxEnergy)) end },
	{ "Energy per second", function(stats) return string.format("%.1f", stats.energyRate) end },
	{ "Ultimate charge", function(stats) return percent(stats.chargeRate) end },
	{ "Fist damage", function(stats) return percent(stats.Fists) end },
	{ "Katana damage", function(stats) return percent(stats.Katana) end },
	{ "Bow damage", function(stats) return percent(stats.Bow) end },
	{ "Building damage", function(stats) return percent(stats.building) end },
	{ "Critical chance", function(stats) return percent(stats.critChance) end },
	{ "Critical damage", function(stats) return percent(stats.critDamage) end },
	{ "Cooldowns", function(stats) return percent(stats.cooldown) end },
	{ "Attack speed", function(stats) return percent(stats.pace) end },
	{ "Move speed", function(stats) return percent(stats.speed) end },
}

return function(frame)
	local heading = Ui.label({ Position = UDim2.fromOffset(20, 16), Size = UDim2.fromOffset(400, 26), Font = Enum.Font.GothamBlack, TextSize = 21, TextXAlignment = Enum.TextXAlignment.Left }, frame)
	local rows = Ui.frame({ Position = UDim2.fromOffset(20, 56), Size = UDim2.new(0, 420, 1, -120), BackgroundTransparency = 1 }, frame)
	Ui.list(rows, 8)

	local shown = {}
	for index, name in Stats.ORDER do
		local row = Ui.rounded(Ui.frame({ Name = name, LayoutOrder = index, Size = UDim2.new(1, 0, 0, 76), BackgroundColor3 = Ui.DARK }, rows), 10)
		Ui.label({ Position = UDim2.fromOffset(14, 9), Size = UDim2.fromOffset(200, 20), TextSize = 17, TextColor3 = COLORS[name], TextXAlignment = Enum.TextXAlignment.Left, Text = name }, row)
		Ui.label({ Position = UDim2.fromOffset(14, 30), Size = UDim2.fromOffset(290, 16), Font = Enum.Font.GothamMedium, TextSize = 12, TextColor3 = Ui.SOFT, TextXAlignment = Enum.TextXAlignment.Left, Text = Stats.ABOUT[name] }, row)
		local bar = Ui.bar({ Position = UDim2.fromOffset(14, 55), Size = UDim2.fromOffset(250, 8) }, COLORS[name], row)
		local count = Ui.label({ Position = UDim2.fromOffset(272, 50), Size = UDim2.fromOffset(50, 18), TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left }, row)
		local buttons = {}
		for place, amount in { 1, 5 } do
			local button = Ui.button({
				Name = "Add" .. amount, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, if place == 1 then -60 else -10, 0.5, 0), Size = UDim2.fromOffset(44, 44), Text = "+" .. amount,
			}, row)
			button.Activated:Connect(function()
				Data.ask("spend", name, amount)
			end)
			table.insert(buttons, button)
		end
		shown[name] = { bar = bar, count = count, buttons = buttons }
	end

	local side = Ui.rounded(Ui.frame({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -20, 0, 56), Size = UDim2.new(0, 222, 1, -120), BackgroundColor3 = Ui.DARK }, frame), 10)
	local rating = Ui.label({ Position = UDim2.fromOffset(0, 12), Size = UDim2.new(1, 0, 0, 34), Font = Enum.Font.GothamBlack, TextSize = 26, TextColor3 = Ui.GOLD }, side)
	Ui.label({ Position = UDim2.fromOffset(0, 44), Size = UDim2.new(1, 0, 0, 14), TextSize = 11, TextColor3 = Ui.SOFT, Text = "POWER" }, side)
	local values = {}
	for index, entry in SUMMARY do
		local y = 70 + (index - 1) * 26
		Ui.label({ Position = UDim2.fromOffset(14, y), Size = UDim2.new(1, -28, 0, 20), Font = Enum.Font.GothamMedium, TextSize = 13, TextColor3 = Ui.SOFT, TextXAlignment = Enum.TextXAlignment.Left, Text = entry[1] }, side)
		values[index] = Ui.label({ Position = UDim2.fromOffset(14, y), Size = UDim2.new(1, -28, 0, 20), TextSize = 13, TextXAlignment = Enum.TextXAlignment.Right }, side)
	end

	local reset = Ui.button({ Name = "Reset", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 20, 1, -16), Size = UDim2.fromOffset(200, 38), Text = "Reset all points" }, frame)
	Ui.label({ AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 232, 1, -16), Size = UDim2.fromOffset(300, 38), Font = Enum.Font.GothamMedium, TextSize = 13, TextColor3 = Ui.SOFT, TextXAlignment = Enum.TextXAlignment.Left, Text = "Free, in the city" }, frame)
	reset.Activated:Connect(function()
		Data.ask("respec")
	end)

	return {
		refresh = function()
			local level, points, stats = Data.level(), Data.points, Data.stats()
			local left = Stats.left(level, points)
			heading.Text = if left == 1 then "1 point to spend" else left .. " points to spend"
			for name, row in shown do
				row.bar.Size = UDim2.fromScale(points[name] / Stats.MOST, 1)
				row.count.Text = points[name] .. " / " .. Stats.MOST
				for _, button in row.buttons do
					local isUsable = left > 0 and points[name] < Stats.MOST
					button.TextTransparency = if isUsable then 0 else 0.6
					button.AutoButtonColor = isUsable
				end
			end
			rating.Text = tostring(Stats.rating(level, stats))
			for index, entry in SUMMARY do
				values[index].Text = entry[2](stats)
			end
		end,
	}
end
