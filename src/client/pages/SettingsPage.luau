--[[
	The settings pages. SettingsPage(tab) builds the page of one tab from the settings that
	SettingsInfo puts in it; Controls is a list of keys that can be moved instead.
]]

local UserInputService = game:GetService("UserInputService")

local Client = script.Parent.Parent
local SettingsInfo = require(game:GetService("ReplicatedStorage").Shared.SettingsInfo)
local Keybinds = require(Client.Keybinds)
local Settings = require(Client.Settings)
local Ui = require(Client.Ui)
local create = require(Client.Create)

local LEFT = Enum.TextXAlignment.Left

local function newScroll(frame, bottom)
	local scroll = create("ScrollingFrame", {
		Name = "Scroll", Position = UDim2.fromOffset(16, 50), Size = UDim2.new(1, -22, 1, -50 - bottom), BackgroundTransparency = 1, BorderSizePixel = 0,
		ScrollBarThickness = 5, ScrollBarImageColor3 = Ui.GREY, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
	}, frame)
	Ui.list(scroll, 6)
	return scroll
end

local function newRow(parent, order, info)
	local row = Ui.frame({ Name = info.key, LayoutOrder = order, Size = UDim2.new(1, -14, 0, if info.about then 66 else 50), BackgroundColor3 = Ui.PANEL }, parent)
	Ui.label({ Position = UDim2.fromOffset(20, if info.about then 12 else 0), Size = if info.about then UDim2.new(0.5, 0, 0, 22) else UDim2.new(0.5, 0, 1, 0), TextSize = 18, TextXAlignment = LEFT, Text = info.title }, row)
	if info.about then
		Ui.label({ Position = UDim2.fromOffset(20, 34), Size = UDim2.new(0.55, 0, 0, 18), Font = Ui.TEXT, TextSize = 15, TextColor3 = Ui.SOFT, TextXAlignment = LEFT, Text = info.about }, row)
	end
	return row
end

-- Colours a button for whether it is the one that is chosen.
local function choose(button, isChosen)
	button.BackgroundColor3 = if isChosen then Ui.USED else Ui.RAISED
	button.TextColor3 = if isChosen then Ui.BLUE else Ui.SOFT
end

local controls = {}

function controls.toggle(row, info)
	for index, value in { true, false } do
		local button = Ui.button({ Name = if value then "On" else "Off", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, if index == 1 then -96 else -16, 0.5, 0), Size = UDim2.fromOffset(76, 36), Text = if value then "On" else "Off" }, row)
		button.Activated:Connect(function()
			Settings.set(info.key, value)
		end)
		Settings.watch(info.key, function(now)
			choose(button, now == value)
		end)
	end
end

function controls.choice(row, info)
	local count = #info.choices
	for index, choice in info.choices do
		local button = Ui.button({
			Name = choice, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -16 - (count - index) * 104, 0.5, 0), Size = UDim2.fromOffset(100, 36), Text = choice,
		}, row)
		button.Activated:Connect(function()
			Settings.set(info.key, choice)
		end)
		Settings.watch(info.key, function(value)
			choose(button, value == choice)
		end)
	end
end

function controls.slider(row, info)
	local from, to, step = info.from or 0, info.to or 1, info.step or 0.05
	local function put(value)
		Settings.set(info.key, math.clamp(math.round(value / step) * step, from, to))
	end
	-- The button is taller than the line, so it is easy to hit.
	local track = Ui.button({ Name = "Track", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -110, 0.5, 0), Size = UDim2.fromOffset(230, 32), AutoButtonColor = false, Selectable = false, BackgroundTransparency = 1 }, row)
	local back = Ui.frame({ AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.new(1, 0, 0, 5), BackgroundColor3 = Ui.GREY }, track)
	local fill = Ui.frame({ Size = UDim2.fromScale(1, 1), BackgroundColor3 = Ui.BLUE }, back)
	local handle = Ui.frame({ AnchorPoint = Ui.CENTRE, Position = UDim2.fromScale(1, 0.5), Size = UDim2.fromOffset(8, 22), BackgroundColor3 = Ui.WHITE }, back)
	local text = Ui.label({ AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -356, 0.5, 0), Size = UDim2.fromOffset(70, 20), Font = Ui.HEAVY, TextSize = 17, TextXAlignment = Enum.TextXAlignment.Right }, row)
	for index, way in { -1, 1 } do -- for gamepads, and small corrections
		local button = Ui.button({
			Name = if way < 0 then "Less" else "More", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, if index == 1 then -58 else -16, 0.5, 0), Size = UDim2.fromOffset(38, 36), TextSize = 20, Text = if way < 0 then "-" else "+",
		}, row)
		button.Activated:Connect(function()
			put(Settings.get(info.key) + way * step)
		end)
	end
	local function follow(input)
		put(from + (input.Position.X - track.AbsolutePosition.X) / track.AbsoluteSize.X * (to - from))
	end
	local dragging
	track.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = input
			follow(input)
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if dragging and (input == dragging or input.UserInputType == Enum.UserInputType.MouseMovement) then
			follow(input)
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if dragging and (input == dragging or input.UserInputType == dragging.UserInputType) then
			dragging = nil
		end
	end)
	Settings.watch(info.key, function(value)
		local along = math.clamp((value - from) / (to - from), 0, 1)
		fill.Size = UDim2.fromScale(along, 1)
		handle.Position = UDim2.fromScale(along, 0.5)
		text.Text = if info.unit then math.round(value) .. info.unit else math.round(value * 100) .. "%"
	end)
end

local function buildKeys(frame)
	local scroll = newScroll(frame, 74)
	for index, title in { "KEYBOARD", "GAMEPAD" } do
		Ui.label({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, if index == 1 then -186 else -36, 0, 24), Size = UDim2.fromOffset(136, 18), TextSize = 14, TextColor3 = Ui.SOFT, Text = title }, frame)
	end

	-- The strip along the bottom, for questions and what went wrong.
	local strip = Ui.frame({ AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 16, 1, -8), Size = UDim2.new(1, -36, 0, 54), BackgroundColor3 = Ui.PANEL }, frame)
	Ui.frame({ Size = UDim2.new(0, 3, 1, 0), BackgroundColor3 = Ui.BLUE }, strip)
	local message = Ui.label({ Name = "Message", Position = UDim2.fromOffset(20, 0), Size = UDim2.new(1, -240, 1, 0), Font = Ui.TEXT, TextSize = 16, TextXAlignment = LEFT, TextWrapped = true }, strip)
	local yes = Ui.button({ Name = "Yes", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -110, 0.5, 0), Size = UDim2.fromOffset(92, 36), Text = "Swap", BackgroundColor3 = Ui.USED, Visible = false }, strip)
	local no = Ui.button({ Name = "No", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.fromOffset(92, 36), Text = "Cancel", Visible = false }, strip)
	local resetKeys = Ui.button({ Name = "ResetKeys", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.fromOffset(150, 36), Text = "Reset all keys" }, strip)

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
				button.TextColor3 = if name == "" then Ui.SOFT else Ui.WHITE
				button.BackgroundColor3 = Ui.RAISED
			end
		end
	end

	-- What the player pressed for an action, on one of the two devices.
	local function heard(info, device, key, reservedFor)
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
	end

	for index, info in SettingsInfo.keys do
		local row = newRow(scroll, index, info)
		buttons[info.key] = {}
		for device = 1, 2 do
			local button = Ui.button({
				Name = if device == 1 then "Keyboard" else "Gamepad", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, if device == 1 then -166 else -16, 0.5, 0), Size = UDim2.fromOffset(136, 36),
			}, row)
			buttons[info.key][device] = button
			button.Activated:Connect(function()
				if not Keybinds.isListening() then
					say(string.format("Press the new %s for %s. Esc cancels.", if device == 1 then "key" else "gamepad button", info.title))
					button.Text, button.BackgroundColor3 = "...", Ui.USED
					Keybinds.listen(device, function(key, reservedFor)
						heard(info, device, key, reservedFor)
					end)
				end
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
		refresh = function()
			say()
		end,
		hidden = function()
			Keybinds.cancelListening()
			refreshKeys()
		end,
	}
end

return function(tab)
	return function(frame)
		Ui.heading(string.upper(tab.title), UDim2.fromOffset(16, 12), frame)
		if tab.key == "Controls" then
			return buildKeys(frame)
		end
		local scroll = newScroll(frame, 8)
		for index, info in SettingsInfo.list do
			if info.tab == tab.key then
				controls[info.kind](newRow(scroll, index, info), info)
			end
		end
		return {}
	end
end
