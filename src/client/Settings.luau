-- The player's settings. Changes apply at once and are saved shortly after.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local SettingsInfo = require(ReplicatedStorage.Shared.SettingsInfo)
local Data = require(script.Parent.Data)

local SAVE_AFTER = 1.2

local Settings = { values = SettingsInfo.defaults() }

local listeners = {} -- [key] = functions
local changes = 0
local loaded = false

function Settings.get(key)
	return Settings.values[key]
end

-- Calls fn(value) now and whenever the setting changes.
function Settings.watch(key, fn)
	listeners[key] = listeners[key] or {}
	table.insert(listeners[key], fn)
	fn(Settings.values[key])
end

local function tell(key)
	for _, fn in listeners[key] or {} do
		task.spawn(fn, Settings.values[key])
	end
end

function Settings.set(key, value)
	Settings.values[key] = value
	tell(key)
	changes += 1
	local mine = changes
	task.delay(SAVE_AFTER, function()
		if mine == changes then -- nothing newer is waiting
			Data.ask("settings", Settings.values)
		end
	end)
end

function Settings.start()
	Data.onChange(function()
		if Data.settings and not loaded then
			loaded = true
			Settings.values = SettingsInfo.clean(Data.settings)
			for key in listeners do
				tell(key)
			end
		end
	end)
end

return Settings
