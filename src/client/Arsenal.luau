--[[
	What the keys do with the weapon that is held. Every weapon says here how it is used,
	by name, and nothing else has to know which weapons there are. What each one's keys are
	for is in shared/Loadout.

	Only one weapon and one element are ever in use. onChange tells anything that shows
	them, such as the HUD, the first-person arms and the trim on armor, about a swap.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Loadout = require(ReplicatedStorage.Shared.Loadout)
local Skills = require(ReplicatedStorage.Shared.Skills)
local Abilities = require(script.Parent.Abilities)
local Combo = require(script.Parent.Combo)
local Data = require(script.Parent.Data)

local player = Players.LocalPlayer

local Arsenal = {}

local attacks = {} -- [weapon, or its other form] = { press, release, cancel }
local skills = {} -- [skill] = what it does
local listeners = {}
local shown = {}

-- What the attack key does while this weapon is held: press(), release() and cancel(). For
-- another form of a weapon, the name of the form takes the place of the weapon's.
function Arsenal.attack(weapon, attack)
	attacks[weapon] = attack
end

-- What a skill from shared/Skills does.
function Arsenal.skill(name, use)
	skills[name] = use
end

function Arsenal.weapon()
	return player.Character and player.Character:GetAttribute("Weapon") or Loadout.START
end

-- The other form it is in, or nil.
function Arsenal.form()
	return player.Character and player.Character:GetAttribute("Form")
end

-- What one of the keys does right now: an entry from Loadout.
function Arsenal.slot(slot)
	return Loadout.slot(Arsenal.weapon(), slot, Arsenal.form())
end

-- Calls fn(weapon, element, form) now, and after every swap of any of them.
function Arsenal.onChange(fn)
	table.insert(listeners, fn)
	fn(Arsenal.weapon(), Data.element, Arsenal.form())
end

local function check()
	local weapon, form, element = Arsenal.weapon(), Arsenal.form(), player:GetAttribute("Element") or Data.element
	if weapon ~= shown.weapon or form ~= shown.form or element ~= shown.element then
		shown.weapon, shown.form, shown.element = weapon, form, element
		for _, fn in listeners do
			task.spawn(fn, weapon, element, form)
		end
	end
end

-- Lets go of whatever is being charged or held down.
function Arsenal.cancel()
	for _, attack in attacks do
		attack.cancel()
	end
end

function Arsenal.hold(name)
	if not Data.has(name) then
		Abilities.onBlocked("locked", name)
	elseif player.Character and Arsenal.weapon() ~= name then
		Arsenal.cancel()
		player.Character:SetAttribute("Form", nil)
		player.Character:SetAttribute("Weapon", name) -- shows at once here; the server tells everyone else
		Data.ask("hold", name)
	end
end

-- Changes the weapon in hand to its other form, or back again. Returns whether it did.
function Arsenal.toggle()
	local character, before = player.Character, Arsenal.form()
	local name, form = next(Loadout.of(Arsenal.weapon()).forms)
	local wanted = if before == name then nil else name
	local isUsed = Abilities.use(form.skill, {
		undo = function()
			if player.Character == character then
				character:SetAttribute("Form", before)
			end
		end,
	}, wanted ~= nil)
	if isUsed then
		Arsenal.cancel()
		character:SetAttribute("Form", wanted)
	end
	return isUsed
end

function Arsenal.press()
	(attacks[Arsenal.form()] or attacks[Arsenal.weapon()]).press()
end

function Arsenal.release()
	for _, attack in attacks do
		attack.release()
	end
end

function Arsenal.use(slot)
	local name = Arsenal.slot(slot).skill
	local use = skills[name]
	if Skills[name].isUltimate then
		use()
	else
		Combo.press("skill", use)
	end
end

function Arsenal.start()
	local function watch(character)
		character:GetAttributeChangedSignal("Weapon"):Connect(check)
		character:GetAttributeChangedSignal("Form"):Connect(check)
		check()
	end
	player.CharacterAdded:Connect(watch)
	if player.Character then
		watch(player.Character)
	end
	player:GetAttributeChangedSignal("Element"):Connect(check)
	Data.onChange(function()
		check()
		if not Data.has(Arsenal.weapon()) then -- only the testing keys can take one away
			Arsenal.hold(Loadout.START)
		end
	end)
end

return Arsenal
