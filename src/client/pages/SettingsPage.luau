-- Graphics, sound and comfort settings, and moving actions to other keys.

local UserInputService = game:GetService("UserInputService")

local Client = script.Parent.Parent
local SettingsInfo = require(game:GetService("ReplicatedStorage").Shared.SettingsInfo)
local Keybinds = require(Client.Keybinds)
local Settings = require(Client.Settings)
local Ui = require(Client.Ui)
local create = require(Client.Create)

local LEFT = Enum.TextXAlignment.Left
local ON = Color3.fromRGB(40, 92, 116)

local function newRow(parent, order, title)
	local row = Ui.rounded(Ui.frame({ LayoutOrder = order, Size = UDim2.new(1, -14, 0, 46), BackgroundColor3 = Ui.DARK }, parent), 8)
	Ui.label({ Position = UDim2.fromOffset(16, 0), Size = UDim2.new(0.5, 0, 1, 0), TextSize = 15, TextXAlignment = LEFT, Text = title }, row)
	return row
end

local controls = {}

function controls.toggle(row, info)
	local button = Ui.button({ Name = "Toggle", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0), Size = UDim2.fromOffset(90, 32) }, row)
	button.Activated:Connect(function()
		Settings.set(info.key, not Settings.get(info.key))
	end)
	Settings.watch(info.key, function(value)
		button.Text = if value then "On" else "Off"
		button.BackgroundColor3 = if value then ON else Ui.RAISED
	end)
end

function controls.choice(row, info)
	local count = #info.choices
	for index, choice in info.choices do
		local button = Ui.button({
			Name = choice, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12 - (count - index) * 98, 0.5, 0), Size = UDim2.fromOffset(92, 32), Text = choice, TextSize = 14,
		}, row)
		button.Activated:Connect(function()
			Settings.set(info.key, choice)
		end)
		Settings.watch(info.key, function(value)
			button.BackgroundColor3 = if value == choice then ON else Ui.RAISED
		end)
	end
end

function controls.slider(row, info)
	local track = Ui.button({ Name = "Track", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -112, 0.5, 0), Size = UDim2.fromOffset(200, 16), AutoButtonColor = false, Selectable = false }, row)
	local fill = Ui.rounded(Ui.frame({ Size = UDim2.fromScale(1, 1), BackgroundColor3 = Ui.BLUE }, track), 8)
	local text = Ui.label({ AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -324, 0.5, 0), Size = UDim2.fromOffset(50, 20), TextSize = 13, TextColor3 = Ui.SOFT, TextXAlignment = Enum.TextXAlignment.Right }, row)
	for index, step in { -0.1, 0.1 } do -- for gamepads, and small corrections
		local button = Ui.button({
			Name = if step < 0 then "Less" else "More", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, if index == 1 then -58 else -12, 0.5, 0), Size = UDim2.fromOffset(40, 32), Text = if step < 0 then "-" else "+",
		}, row)
		button.Activated:Connect(function()
			Settings.set(info.key, math.clamp(math.round((Settings.get(info.key) + step) * 20) / 20, 0, 1))
		end)
	end
	local function follow(input)
		local along = (input.Position.X - track.AbsolutePosition.X) / track.AbsoluteSize.X
		Settings.set(info.key, math.clamp(math.round(along * 20) / 20, 0, 1))
	end
	local dragging
	track.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = input
			follow(input)
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		local isSame = dragging and (input == dragging or input.UserInputType == Enum.UserInputType.MouseMovement)
		if isSame then
			follow(input)
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input == dragging or (dragging and input.UserInputType == dragging.UserInputType) then
			dragging = nil
		end
	end)
	Settings.watch(info.key, function(value)
		fill.Size = UDim2.fromScale(value, 1)
		text.Text = math.round(value * 100) .. "%"
	end)
end

return function(frame)
	local scroll = create("ScrollingFrame", {
		Name = "Scroll", Position = UDim2.fromOffset(20, 16), Size = UDim2.new(1, -34, 1, -86), BackgroundTransparency = 1, BorderSizePixel = 0,
		ScrollBarThickness = 6, ScrollBarImageColor3 = Ui.GREY, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
	}, frame)
	Ui.list(scroll, 6)
	for index, info in SettingsInfo.list do
		local row = newRow(scroll, index, info.title)
		row.Name = info.key
		controls[info.kind](row, info)
	end

	Ui.label({ LayoutOrder = 100, Size = UDim2.new(1, -14, 0, 44), Font = Enum.Font.GothamBlack, TextSize = 18, TextXAlignment = LEFT, TextYAlignment = Enum.TextYAlignment.Bottom, Text = "Keys" }, scroll)
	local columns = Ui.frame({ LayoutOrder = 101, Size = UDim2.new(1, -14, 0, 18), BackgroundTransparency = 1 }, scroll)
	for index, title in { "Keyboard", "Gamepad" } do
		Ui.label({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, if index == 1 then -140 else -12, 0, 0), Size = UDim2.fromOffset(120, 18), TextSize = 12, TextColor3 = Ui.SOFT, Text = title }, columns)
	end

	-- The strip along the bottom, for questions and what went wrong.
	local strip = Ui.rounded(Ui.frame({ AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 20, 1, -14), Size = UDim2.new(1, -40, 0, 46), BackgroundColor3 = Ui.DARK }, frame), 8)
	local message = Ui.label({ Name = "Message", Position = UDim2.fromOffset(14, 0), Size = UDim2.new(1, -230, 1, 0), Font = Enum.Font.GothamMedium, TextSize = 14, TextXAlignment = LEFT, TextWrapped = true }, strip)
	local yes = Ui.button({ Name = "Yes", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -108, 0.5, 0), Size = UDim2.fromOffset(92, 32), Text = "Swap", BackgroundColor3 = ON, Visible = false }, strip)
	local no = Ui.button({ Name = "No", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.fromOffset(92, 32), Text = "Cancel", Visible = false }, strip)
	local resetKeys = Ui.button({ Name = "ResetKeys", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.fromOffset(150, 32), Text = "Reset all keys", TextSize = 14 }, strip)

	local buttons = {} -- [action] = { keyboard, gamepad }
	local pending

	local function say(text, isQuestion)
		message.Text = text or "Click a key to change it."
		yes.Visible, no.Visible = isQuestion == true, isQuestion == true
		resetKeys.Visible = not isQuestion
		if not isQuestion then
			pending = nil
		end
	end

	local function refreshKeys()
		for action, pair in buttons do
			for device, button in pair do
				local name = Keybinds.nameOf(Keybinds.keyOf(action, device))
				button.Text = if name == "" then "None" else name
				button.BackgroundColor3 = Ui.RAISED
			end
		end
	end

	for index, info in SettingsInfo.keys do
		local row = newRow(scroll, 101 + index, info.title)
		row.Name = "Key" .. info.key
		buttons[info.key] = {}
		for device = 1, 2 do
			local button = Ui.button({
				Name = if device == 1 then "Keyboard" else "Gamepad", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, if device == 1 then -140 else -12, 0.5, 0), Size = UDim2.fromOffset(120, 32), TextSize = 14,
			}, row)
			buttons[info.key][device] = button
			button.Activated:Connect(function()
				if Keybinds.isListening() then
					return
				end
				say(string.format("Press the new %s for %s. Esc cancels.", if device == 1 then "key" else "gamepad button", info.title))
				button.Text, button.BackgroundColor3 = "...", ON
				Keybinds.listen(device, function(key, reservedFor)
					refreshKeys()
					local other = key and Keybinds.userOf(key, device, info.key)
					if not key or key == Keybinds.keyOf(info.key, device) then
						say()
					elseif reservedFor then
						say(string.format("%s is needed for %s.", Keybinds.nameOf(key), reservedFor))
					elseif other then
						say(string.format("%s is already used for %s. Swap the two?", Keybinds.nameOf(key), other.title), true)
						pending = function()
							Keybinds.set(info.key, device, key)
						end
					else
						Keybinds.set(info.key, device, key)
						say(string.format("%s is now %s.", info.title, Keybinds.nameOf(key)))
					end
				end)
			end)
		end
	end
	yes.Activated:Connect(function()
		if pending then
			pending()
		end
		say("Swapped.")
	end)
	no.Activated:Connect(function()
		say()
	end)
	resetKeys.Activated:Connect(function()
		Keybinds.resetAll()
		say("All keys are back to normal.")
	end)
	Keybinds.onChange(refreshKeys)

	return {
		refresh = say,
		hidden = function()
			Keybinds.cancelListening()
			refreshKeys()
		end,
	}
end
