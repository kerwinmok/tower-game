--[[
	Connects keys, gamepad buttons and on-screen buttons to actions, and lets the
	player move them. Each action has one keyboard and one gamepad key.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local SettingsInfo = require(ReplicatedStorage.Shared.SettingsInfo)
local Settings = require(script.Parent.Settings)
local create = require(script.Parent.Create)

local NAMES = {
	MouseLeftButton = "LMB", MouseRightButton = "RMB", MouseMiddleButton = "MMB",
	LeftShift = "SHIFT", RightShift = "R SHIFT", LeftControl = "CTRL", RightControl = "R CTRL", LeftAlt = "ALT", RightAlt = "R ALT",
	CapsLock = "CAPS", Return = "ENTER", Backspace = "BACK", PageUp = "PG UP", PageDown = "PG DN",
	One = "1", Two = "2", Three = "3", Four = "4", Five = "5", Six = "6", Seven = "7", Eight = "8", Nine = "9", Zero = "0",
	ButtonL1 = "LB", ButtonR1 = "RB", ButtonL2 = "LT", ButtonR2 = "RT", ButtonL3 = "LS", ButtonR3 = "RS",
	ButtonB = "B", ButtonY = "Y", ButtonX = "X", ButtonA = "A",
	DPadUp = "D-UP", DPadDown = "D-DOWN", DPadLeft = "D-LEFT", DPadRight = "D-RIGHT",
}
local KEYBOARD, GAMEPAD = 1, 2

local Keybinds = { actions = {} }

local context, menuContext
local bindings = {} -- [action] = { keyboard, gamepad }
local listeners = {}
local capture
local heardAt = 0

-- Calls fn whenever a key moves, or the player picks up another kind of device.
function Keybinds.onChange(fn)
	table.insert(listeners, fn)
	fn()
end

local function tell()
	for _, fn in listeners do
		task.spawn(fn)
	end
end

function Keybinds.keyOf(action, device)
	local own = Settings.values.keys[action]
	if own then
		return own[device]
	end
	for _, info in SettingsInfo.keys do
		if info.key == action then
			return info.defaults[device]
		end
	end
	return nil
end

-- Empty for an action that has no key.
function Keybinds.nameOf(key)
	if key == "Unknown" then
		return ""
	elseif NAMES[key] then
		return NAMES[key]
	end
	local typed = UserInputService:GetStringForKeyCode(Enum.KeyCode[key]) -- respects the keyboard's language
	return if typed ~= "" and typed ~= " " then string.upper(typed) else string.upper(key)
end

-- What to show on a button, for whatever the player is using right now.
function Keybinds.label(action)
	local input = UserInputService.PreferredInput
	if input == Enum.PreferredInput.Touch then
		return ""
	end
	return Keybinds.nameOf(Keybinds.keyOf(action, if input == Enum.PreferredInput.Gamepad then GAMEPAD else KEYBOARD))
end

local function apply()
	for action, pair in bindings do
		for device, binding in pair do
			binding.KeyCode = Enum.KeyCode[Keybinds.keyOf(action, device)]
		end
	end
	tell()
end

-- Which other action already uses this key.
function Keybinds.userOf(key, device, except)
	for _, info in SettingsInfo.keys do
		if info.key ~= except and Keybinds.keyOf(info.key, device) == key then
			return info
		end
	end
	return nil
end

local function put(keys, action, device, key)
	keys[action] = { Keybinds.keyOf(action, KEYBOARD), Keybinds.keyOf(action, GAMEPAD) }
	keys[action][device] = key
end

-- Moves an action to a key. Whatever used that key gets the old one.
function Keybinds.set(action, device, key)
	local keys = table.clone(Settings.values.keys)
	local old = Keybinds.keyOf(action, device)
	local other = Keybinds.userOf(key, device, action)
	put(keys, action, device, key)
	if other then
		put(keys, other.key, device, old)
	end
	Settings.set("keys", keys)
end

function Keybinds.resetAll()
	Settings.set("keys", {})
end

local function keyFrom(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 then
		return "MouseLeftButton", KEYBOARD
	elseif input.UserInputType == Enum.UserInputType.MouseButton2 then
		return "MouseRightButton", KEYBOARD
	elseif input.UserInputType == Enum.UserInputType.MouseButton3 then
		return "MouseMiddleButton", KEYBOARD
	elseif input.UserInputType == Enum.UserInputType.Keyboard then
		return input.KeyCode.Name, KEYBOARD
	elseif string.find(input.UserInputType.Name, "Gamepad") then
		return input.KeyCode.Name, GAMEPAD
	end
	return nil
end

--[[
	Waits for the next key on a device, then calls done(key, reservedFor).
	Escape, or B on a gamepad, gives done(nil).
]]
function Keybinds.listen(device, done)
	if capture then
		capture:Disconnect()
	end
	local opened = os.clock()
	capture = UserInputService.InputBegan:Connect(function(input)
		local key, from = keyFrom(input)
		if not key or key == "Unknown" or os.clock() - opened < 0.15 then
			return
		end
		if key == "Escape" or from ~= device then
			key = nil
		end
		capture:Disconnect()
		capture = nil
		heardAt = os.clock()
		done(key, key and SettingsInfo.reserved[key])
	end)
end

-- Also true for a moment afterwards, so the key just chosen does nothing else.
function Keybinds.isListening()
	return capture ~= nil or os.clock() - heardAt < 0.15
end

function Keybinds.cancelListening()
	if capture then
		capture:Disconnect()
		capture = nil
	end
end

-- Menus switch off everything except the key that closes them.
function Keybinds.setEnabled(isEnabled)
	context.Enabled = isEnabled
end

-- buttons maps some of the actions to their on-screen buttons.
function Keybinds.start(buttons)
	context = create("InputContext", { Name = "Abilities", Priority = 2000 }, ReplicatedStorage)
	menuContext = create("InputContext", { Name = "Menus", Priority = 2100 }, ReplicatedStorage)
	for _, info in SettingsInfo.keys do
		local action = create("InputAction", { Name = info.key }, if info.key == "Menu" then menuContext else context)
		bindings[info.key] = { create("InputBinding", {}, action), create("InputBinding", {}, action) }
		if buttons[info.key] then
			create("InputBinding", { UIButton = buttons[info.key] }, action)
		end
		Keybinds.actions[info.key] = action
	end
	for name, key in { LevelDown = Enum.KeyCode.LeftBracket, LevelUp = Enum.KeyCode.RightBracket, NextElement = Enum.KeyCode.X } do
		local action = create("InputAction", { Name = name }, context)
		create("InputBinding", { KeyCode = key }, action)
		Keybinds.actions[name] = action
	end
	Settings.watch("keys", apply)
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(tell)
end

return Keybinds
