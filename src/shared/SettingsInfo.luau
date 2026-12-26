-- Every setting a player can change: its default and what counts as valid. The
-- server cleans whatever it is sent with this before saving it.

local Loadout = require(script.Parent.Loadout)

local SettingsInfo = {}

-- The tabs of the settings page, in order. Controls lists the keys below.
SettingsInfo.TABS = {
	{ key = "Gameplay", title = "Gameplay" },
	{ key = "Controls", title = "Controls" },
	{ key = "Camera", title = "Camera & Viewmodel" },
	{ key = "Graphics", title = "Graphics & VFX" },
	{ key = "Audio", title = "Audio" },
}

--[[
	kind is a toggle, a choice, or a slider from 0 to 1. A slider can have its own from, to
	and step; it shows percent unless it has a unit.
]]
SettingsInfo.list = {
	{ key = "cutscenes", tab = "Gameplay", title = "Ultimate cutscenes", about = "Camera shots while an ultimate plays", kind = "toggle", default = true },
	{ key = "run", tab = "Gameplay", title = "Blitz Run", about = "Hold the key to run, or press it once", kind = "choice", choices = { "Hold", "Toggle" }, default = "Hold" },
	{ key = "numbers", tab = "Gameplay", title = "Damage numbers", about = "Pop up over whatever you hit", kind = "toggle", default = true },
	{ key = "squad", tab = "Gameplay", title = "Squad list", about = "Health and loadout of everyone in the server", kind = "toggle", default = true },

	{ key = "fov", tab = "Camera", title = "Field of view", about = "How wide you see", kind = "slider", from = 65, to = 100, step = 1, unit = "°", default = 75 },
	{ key = "hands", tab = "Camera", title = "Viewmodel distance", about = "How far your gauntlets and weapon are held out", kind = "slider", default = 0.5 },
	{ key = "bob", tab = "Camera", title = "Walk bob", about = "The view and your hands move with each step", kind = "slider", default = 0.7 },
	{ key = "sway", tab = "Camera", title = "Hand sway", about = "Your hands trail behind when you turn", kind = "slider", default = 0.7 },
	{ key = "shake", tab = "Camera", title = "Camera shake", about = "Kicks, shakes and zooms from hits", kind = "slider", default = 1 },

	{ key = "quality", tab = "Graphics", title = "Quality", about = "Auto turns effects down when the game slows", kind = "choice", choices = { "Auto", "High", "Medium", "Low" }, default = "Auto" },
	{ key = "effects", tab = "Graphics", title = "Effect density", about = "How many particles attacks throw out", kind = "slider", from = 0.2, default = 1 },
	{ key = "lights", tab = "Graphics", title = "Effect lights", about = "Flames and blasts light up the room", kind = "toggle", default = true },
	{ key = "flashes", tab = "Graphics", title = "Screen flashes", about = "Black and white frames on big impacts", kind = "toggle", default = true },

	{ key = "sfx", tab = "Audio", title = "Sound effects", kind = "slider", default = 0.8 },
	{ key = "music", tab = "Audio", title = "Music", kind = "slider", default = 0.5 },
}

-- Every action that can be moved to another key: keyboard first, then gamepad.
SettingsInfo.keys = {
	{ key = "Attack", title = "Attack", defaults = { "MouseLeftButton", "ButtonR2" } },
	{ key = "Weave", title = "Element blast", defaults = { "MouseRightButton", "ButtonR1" } },
	{ key = "Dash", title = "Dash", defaults = { "Q", "ButtonL1" } },
	{ key = "NextDash", title = "Change dash", defaults = { "Z", "DPadLeft" } },
	{ key = "Run", title = "Blitz Run", defaults = { "LeftShift", "ButtonL2" } },
	{ key = "Element", title = "Element move", defaults = { "C", "ButtonL3" } },
	{ key = "Skill1", title = "Skill 1", defaults = { "E", "ButtonB" } },
	{ key = "Skill2", title = "Skill 2", defaults = { "R", "ButtonY" } },
	{ key = "Ultimate", title = "Ultimate", defaults = { "T", "ButtonR3" } },
	{ key = "PvP", title = "Fight players on or off", defaults = { "P", "Unknown" } }, -- no gamepad button is left for this one, the rings or the view
	{ key = "View", title = "Change view", defaults = { "V", "Unknown" } },
	{ key = "Menu", title = "Menu", defaults = { "M", "DPadDown" } },
}

for index, name in Loadout.ORDER do -- just before the last two
	local weapon = Loadout.weapons[name]
	table.insert(SettingsInfo.keys, #SettingsInfo.keys - 1, { key = name, title = weapon.name, defaults = weapon.keys, isWeapon = true, index = index })
end

-- Keys the game or Roblox needs for something else.
SettingsInfo.reserved = {
	W = "moving", A = "moving", S = "moving", D = "moving", Up = "moving", Down = "moving", Left = "moving", Right = "moving",
	Space = "jumping", ButtonA = "jumping", F = "doorways", ButtonX = "doorways", Slash = "chat",
	Escape = "the Roblox menu", ButtonStart = "the Roblox menu", Tab = "the player list", ButtonSelect = "the Roblox menu",
	F9 = "the console", F11 = "full screen", F12 = "screenshots", Thumbstick1 = "moving", Thumbstick2 = "looking",
	LeftBracket = "testing", RightBracket = "testing",
}

function SettingsInfo.defaults()
	local values = { keys = {} }
	for _, info in SettingsInfo.list do
		values[info.key] = info.default
	end
	return values
end

local function isKey(name)
	if type(name) ~= "string" or #name > 30 or SettingsInfo.reserved[name] then
		return false
	end
	for _, item in Enum.KeyCode:GetEnumItems() do
		if item.Name == name then
			return true
		end
	end
	return false
end

-- Returns a safe copy holding only known settings with valid values.
function SettingsInfo.clean(raw)
	local values = SettingsInfo.defaults()
	if type(raw) ~= "table" then
		return values
	end
	for _, info in SettingsInfo.list do
		local value = raw[info.key]
		if info.kind == "toggle" and type(value) == "boolean" then
			values[info.key] = value
		elseif info.kind == "slider" and type(value) == "number" and value == value then
			local step = info.step or 0.05
			values[info.key] = math.clamp(math.round(value / step) * step, info.from or 0, info.to or 1)
		elseif info.kind == "choice" and table.find(info.choices, value) then
			values[info.key] = value
		end
	end
	if type(raw.keys) == "table" then
		for _, info in SettingsInfo.keys do
			local pair = raw.keys[info.key]
			if type(pair) == "table" and isKey(pair[1]) and isKey(pair[2]) then
				values.keys[info.key] = { pair[1], pair[2] }
			end
		end
	end
	return values
end

return SettingsInfo
