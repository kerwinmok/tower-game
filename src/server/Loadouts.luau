--[[
	Holds every player to one weapon and one element. This is the only thing that
	changes either, so whatever depends on them hears about it from here.

	The weapon in hand is an attribute of the body and the element one of the player,
	which every screen can see. So is the form of the weapon, for those that have more
	than one: it is lost with every swap and every knock-out.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Loadout = require(ReplicatedStorage.Shared.Loadout)
local Broadcast = require(script.Parent.Broadcast)
local Progression = require(script.Parent.Progression)

local Loadouts = {}

local listeners = {}
local loans = {} -- [player] = a weapon in hand only for the length of one ability

-- Calls fn(player) whenever a weapon, its form or an element has been swapped.
function Loadouts.onChange(fn)
	table.insert(listeners, fn)
end

local function tell(player)
	for _, fn in listeners do
		task.spawn(fn, player)
	end
end

function Loadouts.weapon(player)
	return player.Character and player.Character:GetAttribute("Weapon") or Loadout.START
end

-- The other form their weapon is in, or nil.
function Loadouts.form(player)
	return player.Character and player.Character:GetAttribute("Form")
end

function Loadouts.setForm(player, form)
	if player.Character and Loadouts.form(player) ~= form then
		player.Character:SetAttribute("Form", form)
		tell(player)
	end
end

-- For a knock-out.
function Loadouts.reset(player)
	if player.Character then
		player.Character:SetAttribute("Form", nil)
		tell(player)
	end
end

-- What the element in use does to the weapon in hand.
function Loadouts.pair(player)
	return Loadout.pair(Loadouts.weapon(player), Progression.element(player))
end

local function take(player, name)
	if Loadouts.weapon(player) == name then
		return
	end
	player.Character:SetAttribute("Form", nil)
	player.Character:SetAttribute("Weapon", name)
	tell(player)
end

-- Puts another weapon in hand, in place of the one before. Refuses what they do not own.
function Loadouts.hold(player, name)
	if type(name) ~= "string" or not Loadout.weapons[name] or not player.Character or not Progression.has(player, name) then
		return false
	end
	loans[player] = nil
	Progression.setWeapon(player, name)
	take(player, name)
	return true
end

-- Takes a weapon in hand for one ability, and gives back the one before.
function Loadouts.borrow(player, name, seconds)
	local before, loan = Loadouts.weapon(player), {}
	if before == name then
		return
	end
	loans[player] = loan
	take(player, name)
	task.delay(seconds, function()
		if loans[player] == loan then
			loans[player] = nil
			if player.Character then
				take(player, before)
			end
		end
	end)
end

function Loadouts.imbue(player, name)
	if Progression.imbue(player, name) then
		tell(player)
	end
end

-- Rolls for another element, if they have a roll left.
function Loadouts.roll(player)
	local name = Progression.roll(player)
	if name then
		Loadouts.imbue(player, name)
		Broadcast.to(player, "rolled", name)
	end
end

Players.PlayerRemoving:Connect(function(player)
	loans[player] = nil
end)

return Loadouts
