--[[
	What you fight with: one weapon out of the row at the top, one element out of the row
	below it, and what the two do together on each key.
]]

local Client = script.Parent.Parent
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Catalog = require(ReplicatedStorage.Shared.Catalog)
local Elements = require(ReplicatedStorage.Shared.Elements)
local Loadout = require(ReplicatedStorage.Shared.Loadout)
local Skills = require(ReplicatedStorage.Shared.Skills)
local Arsenal = require(Client.Arsenal)
local Data = require(Client.Data)
local Element = require(Client.Element)
local Icons = require(Client.Icons)
local Keybinds = require(Client.Keybinds)
local Ui = require(Client.Ui)

local LEFT = Enum.TextXAlignment.Left
local WIDTH, GAP = 926, 12
local CARD, ELEMENT = 172, 104
local SLOTS = { "Attack", "Weave", "Element", "Skill1", "Skill2", "Ultimate" }

local player = Players.LocalPlayer

local function weaponNow()
	return player.Character and player.Character:GetAttribute("Weapon") or Loadout.START
end

-- What has to happen before something can be used, or nil when it is owned.
local function missing(id)
	if Data.has(id) then
		return nil
	end
	local item = Catalog.list[id]
	local step = Catalog.nextStep(Data.owned, id)
	local problem = Catalog.problem(Data.owned, id, Data.mastery(item.track), Data.shards())
	return if problem == "after" then "Needs " .. Catalog.list[item.after].name
		elseif problem == "mastery" then string.format("Needs mastery %d", step.mastery)
		else string.format("%s Shards in the armory", Ui.number(step.price))
end

return function(frame)
	local refresh
	Ui.heading("WEAPON", UDim2.fromOffset(16, 12), frame)
	Ui.label({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 14), Size = UDim2.fromOffset(500, 18), Font = Ui.TEXT, TextSize = 15, TextColor3 = Ui.SOFT, TextXAlignment = Enum.TextXAlignment.Right, Text = "One weapon and one element at a time" }, frame)

	local weapons, wide = {}, (WIDTH - GAP * (#Loadout.ORDER - 1)) / #Loadout.ORDER
	for index, name in Loadout.ORDER do
		local info = Loadout.weapons[name]
		local card, line = Ui.plate({ Name = name, Position = UDim2.fromOffset(16 + (index - 1) * (wide + GAP), 46), Size = UDim2.fromOffset(wide, CARD) }, 18, frame, "TextButton")
		weapons[name] = {
			card = card, line = line,
			icon = Icons.draw(info.slots.Attack.icon, 66, Ui.frame({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 20), Size = UDim2.fromOffset(70, 70), BackgroundTransparency = 1 }, card)),
			key = Ui.keyCap({ Position = UDim2.fromOffset(12, 12), BackgroundColor3 = Ui.SOFT }, card),
			name = Ui.label({ Position = UDim2.fromOffset(8, 102), Size = UDim2.new(1, -16, 0, 22), Font = Ui.HEAD, TextSize = 14 }, card),
			state = Ui.label({ Position = UDim2.fromOffset(8, 128), Size = UDim2.new(1, -16, 0, 18), TextSize = 14 }, card),
			base = Ui.frame({ AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, -19, 0, 4) }, card),
		}
		card.Activated:Connect(function()
			Arsenal.hold(name)
			refresh()
		end)
	end

	local y = 46 + CARD + 24
	Ui.heading("ELEMENT", UDim2.fromOffset(16, y), frame)
	local elements = {}
	wide = (WIDTH - GAP * (#Elements.ORDER - 1)) / #Elements.ORDER
	for index, name in Elements.ORDER do
		local element = Elements.list[name]
		local card, line = Ui.plate({ Name = name, Position = UDim2.fromOffset(16 + (index - 1) * (wide + GAP), y + 34), Size = UDim2.fromOffset(wide, ELEMENT) }, 18, frame, "TextButton")
		Ui.shade(card, Ui.PANEL:Lerp(element.dark, 0.8), Ui.PANEL)
		local icon = Icons.draw(name, 44, Ui.frame({ Position = UDim2.fromOffset(18, 28), Size = UDim2.fromOffset(48, 48), BackgroundTransparency = 1 }, card))
		Icons.paint(icon, element.color, 0)
		Ui.label({ Position = UDim2.fromOffset(84, 14), Size = UDim2.fromOffset(130, 22), Font = Ui.HEAD, TextSize = 15, TextColor3 = element.color, TextXAlignment = LEFT, Text = string.upper(name) }, card)
		for line2 = 1, 2 do
			Ui.label({ Position = UDim2.fromOffset(84, 38 + (line2 - 1) * 18), Size = UDim2.new(1, -92, 0, 18), Font = Ui.TEXT, TextSize = 14, TextXAlignment = LEFT, Text = element.traits[line2] }, card)
		end
		elements[name] = {
			line = line,
			state = Ui.label({ Position = UDim2.fromOffset(84, 77), Size = UDim2.new(1, -92, 0, 16), TextSize = 13, TextXAlignment = LEFT }, card),
			base = Ui.frame({ AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, -19, 0, 4), BackgroundColor3 = element.color }, card),
		}
		card.Activated:Connect(function()
			Element.imbue(name)
			refresh()
		end)
	end

	y += 34 + ELEMENT + 24
	local together = Ui.heading("", UDim2.fromOffset(16, y), frame)
	local moves = {}
	wide = (WIDTH - GAP) / 2
	for index, slot in SLOTS do
		local row = Ui.frame({ Name = slot, Position = UDim2.fromOffset(16 + (index - 1) % 2 * (wide + GAP), y + 34 + (index - 1) // 2 * 52), Size = UDim2.fromOffset(wide, 46), BackgroundColor3 = Ui.PANEL }, frame)
		moves[slot] = {
			spot = Ui.frame({ Position = UDim2.fromOffset(12, 9), Size = UDim2.fromOffset(28, 28), BackgroundTransparency = 1 }, row),
			name = Ui.label({ Position = UDim2.fromOffset(52, 5), Size = UDim2.new(1, -130, 0, 20), TextSize = 16, TextXAlignment = LEFT }, row),
			about = Ui.label({ Position = UDim2.fromOffset(52, 24), Size = UDim2.new(1, -124, 0, 16), Font = Ui.TEXT, TextSize = 13, TextColor3 = Ui.SOFT, TextXAlignment = LEFT, TextTruncate = Enum.TextTruncate.AtEnd }, row),
			key = Ui.keyCap({ AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0) }, row),
		}
	end

	-- Name, line below it, icon and whether it can be used.
	local function describe(slot, weapon, element)
		if slot == "Weave" then
			return element.weave.name, "Right in between your attacks: " .. element.weave.about, "Blast", true
		elseif slot == "Element" then
			local id = Element.moveId()
			return Catalog.nameOf(Data.owned, id), Catalog.list[id].about, Data.element, true
		end
		local info = Loadout.slot(weapon, slot)
		if slot == "Attack" then
			return info.title, Catalog.list[weapon].about, info.icon, true
		end
		local id = Skills[info.skill].unlock
		return Catalog.nameOf(Data.owned, id), missing(id) or Catalog.list[id].about, info.icon, Data.has(id)
	end

	function refresh()
		local weapon, element = weaponNow(), Elements.of(Data.element)
		for name, shown in weapons do
			local isHeld, needs = name == weapon, missing(name)
			local item = Catalog.list[name]
			shown.name.Text = string.upper(Catalog.nameOf(Data.owned, name))
			shown.name.TextColor3 = if needs then Ui.SOFT else Ui.WHITE
			shown.state.Text = if isHeld then "IN HAND" else needs or string.format("%s mastery %d", item.track, (Data.mastery(item.track)))
			shown.state.TextColor3 = if isHeld then element.color else Ui.SOFT
			shown.key.Text = Keybinds.label(name)
			shown.key.Visible = shown.key.Text ~= "" and not needs
			Icons.paint(shown.icon, if isHeld then element.color elseif needs then Ui.GREY else Ui.WHITE, 0)
			shown.line(if isHeld then element.color else Ui.GREY)
			shown.base.Visible, shown.base.BackgroundColor3 = isHeld, element.color
			shown.card.BackgroundColor3 = if isHeld then Ui.PANEL:Lerp(element.dark, 0.55) else Ui.PANEL
		end
		for name, shown in elements do
			local isUsed = name == Data.element
			shown.state.Text = (if isUsed then "IN USE" else missing(name) or "Click to use") .. (if name == Data.innate then "   BORN WITH IT +8%" else "")
			shown.state.TextColor3 = if isUsed then Elements.list[name].color else Ui.SOFT
			shown.line(if isUsed then Elements.list[name].color else Ui.GREY)
			shown.base.Visible = isUsed
		end
		together.Text = string.upper(element.name .. " " .. Catalog.nameOf(Data.owned, weapon))
		for slot, shown in moves do
			local name, about, icon, isOwned = describe(slot, weapon, element)
			shown.name.Text, shown.about.Text = name, about
			shown.name.TextColor3 = if isOwned then Ui.WHITE else Ui.SOFT
			shown.key.Text = Keybinds.label(slot)
			shown.key.Visible = shown.key.Text ~= "" and isOwned
			if shown.iconName ~= icon then
				shown.iconName = icon
				if shown.icon then
					shown.icon.canvas:Destroy()
				end
				shown.icon = Icons.draw(icon, 27, shown.spot)
			end
			Icons.paint(shown.icon, if isOwned then element.color else Ui.GREY, 0)
		end
	end
	return { refresh = refresh }
end
