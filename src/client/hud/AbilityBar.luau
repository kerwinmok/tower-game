--[[
	The ability tiles and the loadout next to them. What each tile shows comes from the
	weapon in hand (shared/Loadout) and the element in it.

	With a keyboard or a gamepad it is one row: three small tiles for getting around, four
	big ones, and the loadout. Touch screens have the thumbstick and the jump button in those
	corners, so there the tiles go around the jump button instead.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Client = script.Parent.Parent
local Catalog = require(ReplicatedStorage.Shared.Catalog)
local Elements = require(ReplicatedStorage.Shared.Elements)
local Loadout = require(ReplicatedStorage.Shared.Loadout)
local Skills = require(ReplicatedStorage.Shared.Skills)
local Abilities = require(Client.Abilities)
local Dash = require(Client.Dash)
local Data = require(Client.Data)
local Element = require(Client.Element)
local Keybinds = require(Client.Keybinds)
local Ui = require(Client.Ui)
local Weave = require(Client.Weave)
local create = require(Client.Create)
local Badge = require(script.Parent.Loadout)
local Tile = require(script.Parent.Tile)

local BIG, SMALL = 78, 54
local GAP = 9
local MOVES = { "Attack", "Weave", "Dash", "Run" } -- the small ones; Attack only on touch screens
local MAIN = { "Element", "Skill1", "Skill2", "Ultimate" }

local player = Players.LocalPlayer

local AbilityBar = {}

local moves, main
local tiles = {}
local held, form = "", nil

-- buttons gets the button of each action.
function AbilityBar.build(gui, buttons)
	local function row(name, height)
		local frame = Ui.frame({ Name = name, AnchorPoint = Vector2.new(1, 1), Size = UDim2.fromOffset(600, height), BackgroundTransparency = 1 }, gui)
		Ui.list(frame, GAP, { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Right, VerticalAlignment = Enum.VerticalAlignment.Bottom })
		create("UIScale", {}, frame)
		return frame
	end
	moves, main = row("Moves", SMALL), row("Abilities", BIG)
	for index, name in MOVES do
		tiles[name] = Tile.new(name, SMALL, index, moves)
	end
	for index, name in MAIN do
		tiles[name] = Tile.new(name, BIG, index, main)
	end
	tiles.Weave.isColored, tiles.Element.isColored = true, true
	for name, tile in tiles do
		buttons[name] = tile.button
	end
	Badge.build(gui, buttons)
	create("UIScale", {}, Badge.frame)
	Badge.frame.AnchorPoint = Vector2.one
end

function AbilityBar.arrange(scale)
	local isTouch = UserInputService.PreferredInput == Enum.PreferredInput.Touch
	tiles.Attack.button.Visible = isTouch
	if not isTouch then
		for _, frame in { moves, main, Badge.frame } do
			frame.UIScale.Scale = 1
		end
		local across = 24 + Badge.WIDTH + 18
		Badge.frame.Position = UDim2.new(1, -24, 1, -22)
		main.Position = UDim2.new(1, -across, 1, -22)
		moves.Position = UDim2.new(1, -across - (BIG + GAP) * #MAIN - 10, 1, -22)
		return
	end
	-- Roblox's own jump button is 70 pixels wide on phones and 120 on tablets.
	local screen = Workspace.CurrentCamera.ViewportSize
	local isPhone = math.min(screen.X, screen.Y) <= 500
	local jumpLeft, jumpTop = if isPhone then 95 else 170, if isPhone then 90 else 210
	local bigger = math.clamp(0.6 / scale, 1, 1.2)
	moves.UIScale.Scale, main.UIScale.Scale, Badge.frame.UIScale.Scale = bigger * 1.25, bigger, bigger
	local above = jumpTop / scale + 8
	moves.Position = UDim2.new(1, -(jumpLeft / scale + 8), 1, -16)
	main.Position = UDim2.new(1, -20, 1, -above)
	Badge.frame.Position = UDim2.new(1, -20, 1, -above - (BIG + 38) * bigger) -- clear of the names
end

-- What the skill keys cost is what they are for: a key that only switches something on
-- shows the price of that.
local function costOf(name, tile)
	return if name == "Dash" then Dash.cost()
		elseif name == "Element" then Element.move().energy
		elseif name == "Weave" then Weave.info().energy
		elseif tile.info.cast then Skills[tile.info.cast].energy
		elseif tile.info.skill then Skills[tile.info.skill].energy
		else 0
end

local function titleOf(name, tile)
	return if name == "Dash" then Catalog.nameOf(Data.owned, Dash.id())
		elseif name == "Element" then Catalog.nameOf(Data.owned, Element.moveId())
		elseif name == "Weave" then Weave.info().name
		elseif name == "Run" then "Blitz Run"
		elseif tile.info.title then tile.info.title
		elseif tile.info.unlock then Catalog.nameOf(Data.owned, tile.info.unlock)
		else ""
end

-- Everything that depends on the weapon, element, keys or purchases, and nothing else.
function AbilityBar.refresh()
	local weapon = if held == "" then Loadout.START else held
	for _, name in Loadout.SLOTS do
		local slot, tile = Loadout.slot(weapon, name, form), tiles[name]
		local skill = if name == "Attack" then nil else slot.skill
		tile.info = {
			title = slot.title, icon = slot.icon, skill = skill, unlock = skill and Skills[skill].unlock,
			isUltimate = skill ~= nil and Skills[skill].isUltimate == true, cast = slot.cast, isOn = slot.isOn == true,
		}
		tile.tag.Text = if slot.isOn then "ON" else ""
	end
	tiles.Run.info.unlock = "Run"
	local color = Elements.of(Data.element).color
	for name, tile in tiles do
		local wasLocked = tile.isLocked
		tile.isLocked = tile.info.unlock ~= nil and not Data.has(tile.info.unlock)
		tile.isColored = tile.info.isUltimate or name == "Weave" or name == "Element"
		tile:tint(if tile.info.isUltimate then Ui.GOLD else color)
		tile.key.Text = Keybinds.label(name)
		tile.key.Visible = tile.key.Text ~= "" and not tile.isLocked
		tile.costOf = costOf(name, tile)
		tile.corner.Text = if tile.costOf > 0 and not tile.isLocked then tostring(math.round(tile.costOf)) else ""
		local title = titleOf(name, tile)
		if Data.settings and not tile.isLocked and (wasLocked or tile.title.Text ~= title) then
			tile:announce()
		end
		tile.title.Text = title
	end
	Badge.refresh(weapon, form)
end

local function countdown(seconds)
	return if seconds >= 1 then tostring(math.ceil(seconds)) elseif seconds > 0 then string.format("%.1f", seconds) else ""
end

local function show(name, icon, progress, centre, isActive)
	local tile = tiles[name]
	tile:show(icon, progress, centre, Abilities.energy() < tile.costOf, isActive)
end

-- While a stance is on, its key counts down whatever it switched on.
local function showSkill(name)
	local info = tiles[name].info
	local progress, seconds = Abilities.readiness(if info.isOn and info.cast then info.cast else info.skill)
	show(name, info.icon, progress, countdown(seconds), info.isOn)
end

function AbilityBar.update(character, weapon, newForm)
	if held ~= weapon or form ~= newForm then
		held, form = weapon, newForm
		AbilityBar.refresh()
	end
	show("Attack", tiles.Attack.info.icon, if weapon == "Katana" then (Abilities.readiness("Slash")) else 1, "")
	show("Weave", "Blast", (Abilities.readiness(Weave.id())), "")
	show("Run", "Run", 1, "", character ~= nil and character:GetAttribute("Running") == true)

	local key = "Dash " .. Dash.id()
	local ready, seconds = Abilities.readiness(key)
	if ready < 1 and Dash.current().charges == 2 then
		ready, seconds = Abilities.readiness(key .. " 2")
	end
	show("Dash", "Dash", ready, countdown(seconds))

	-- While stone coats the weapon, how long it lasts takes the place of the cost.
	ready, seconds = Abilities.readiness(Element.moveId())
	local stone = (player:GetAttribute("Stone") or 0) - Workspace:GetServerTimeNow()
	show("Element", Data.element, ready, countdown(seconds), stone > 0)
	Ui.set(tiles.Element.corner, "Text", if stone > 0 then math.ceil(stone) .. "s" else tostring(math.round(tiles.Element.costOf)))

	for _, name in { "Skill1", "Skill2", "Ultimate" } do
		showSkill(name)
	end
end

return AbilityBar
