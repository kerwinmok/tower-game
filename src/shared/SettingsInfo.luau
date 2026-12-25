-- Every setting a player can change: its default and what counts as valid. The
-- server cleans whatever it is sent with this before saving it.

local SettingsInfo = {}

SettingsInfo.list = {
	{ key = "quality", title = "Graphics", kind = "choice", choices = { "High", "Medium", "Low" }, default = "High" },
	{ key = "cutscenes", title = "Ultimate cutscenes", kind = "toggle", default = true },
	{ key = "flashes", title = "Screen flashes", kind = "toggle", default = true },
	{ key = "shake", title = "Camera shake", kind = "slider", default = 1 },
	{ key = "sfx", title = "Sound effects", kind = "slider", default = 0.8 },
	{ key = "music", title = "Music", kind = "slider", default = 0.5 },
	{ key = "run", title = "Blitz Run key", kind = "choice", choices = { "Hold", "Toggle" }, default = "Hold" },
}

-- Every action that can be moved to another key: keyboard first, then gamepad.
SettingsInfo.keys = {
	{ key = "Attack", title = "Attack", defaults = { "MouseLeftButton", "ButtonR2" } },
	{ key = "Dash", title = "Dash", defaults = { "Q", "ButtonL1" } },
	{ key = "NextDash", title = "Change dash", defaults = { "Z", "DPadLeft" } },
	{ key = "Run", title = "Blitz Run", defaults = { "LeftShift", "ButtonL2" } },
	{ key = "Element", title = "Element move", defaults = { "C", "ButtonL3" } },
	{ key = "NextElement", title = "Change element", defaults = { "X", "Unknown" } }, -- no gamepad button is left for it
	{ key = "Skill1", title = "Skill 1", defaults = { "E", "ButtonB" } },
	{ key = "Skill2", title = "Skill 2", defaults = { "R", "ButtonY" } },
	{ key = "Ultimate", title = "Ultimate", defaults = { "T", "ButtonR1" } },
	{ key = "Fists", title = "Fists", defaults = { "One", "DPadUp" } },
	{ key = "Katana", title = "Katana", defaults = { "Two", "DPadRight" } },
	{ key = "View", title = "Change view", defaults = { "V", "ButtonR3" } },
	{ key = "Menu", title = "Menu", defaults = { "M", "DPadDown" } },
}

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
			values[info.key] = math.clamp(math.round(value * 20) / 20, 0, 1)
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
