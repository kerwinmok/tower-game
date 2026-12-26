--[[
	The fight screen. Each part of it lives in client/hud:

		Sector      where you are, the waves, the Seal and the boss    top left
		Squad       everyone in the server                             below it
		Vitals      level, health, energy, XP and Shards               bottom left
		AbilityBar  the tiles and the weapon and element in use        bottom right
		Messages    toasts and banners
		Prompt      doorways

	The reticle is in Crosshair. This puts the parts in place and keeps them up to date.
]]

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Catalog = require(ReplicatedStorage.Shared.Catalog)
local Elements = require(ReplicatedStorage.Shared.Elements)
local Skills = require(ReplicatedStorage.Shared.Skills)
local Stats = require(ReplicatedStorage.Shared.Stats)
local Abilities = require(script.Parent.Abilities)
local Cinema = require(script.Parent.Cinema)
local Crosshair = require(script.Parent.Crosshair)
local Data = require(script.Parent.Data)
local Keybinds = require(script.Parent.Keybinds)
local Settings = require(script.Parent.Settings)
local Ui = require(script.Parent.Ui)
local create = require(script.Parent.Create)
local AbilityBar = require(script.Parent.hud.AbilityBar)
local Messages = require(script.Parent.hud.Messages)
local Prompt = require(script.Parent.hud.Prompt)
local Sector = require(script.Parent.hud.Sector)
local Duel = require(script.Parent.hud.Duel)
local Squad = require(script.Parent.hud.Squad)
local Vitals = require(script.Parent.hud.Vitals)

local SLOWLY = 0.12 -- seconds between looks at things that change slowly
local label, set = Ui.label, Ui.set

local player = Players.LocalPlayer

local Hud = { buttons = {}, toast = Messages.toast, banner = Messages.banner }

local gui, backdrop, column
local combo, comboBonus, saveText
local hurtEdges, hurtAmount = {}, 0
local lastToast = {}
local offered = {} -- things in the shop the player has been told about

-- Building ----------------------------------------------------------------------

local function buildHurtEdges()
	for index = 0, 3 do
		local isSide = index % 2 == 1
		local edge = Ui.frame({
			AnchorPoint = Vector2.new(if index == 1 then 1 else 0, if index == 2 then 1 else 0),
			Position = UDim2.fromScale(if index == 1 then 1 else 0, if index == 2 then 1 else 0),
			Size = if isSide then UDim2.fromScale(0.16, 1) else UDim2.fromScale(1, 0.2),
			BackgroundColor3 = Color3.fromRGB(200, 20, 20), BackgroundTransparency = 1,
		}, backdrop)
		create("UIGradient", { Rotation = 90 + index * 90, Transparency = NumberSequence.new(0, 1) }, edge)
		table.insert(hurtEdges, edge)
	end
end

local function buildMenuButton()
	local button = Ui.plate({ Name = "Menu", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -24, 0, 16), Size = UDim2.fromOffset(128, 38) }, 10, gui, "TextButton")
	button.Font, button.TextSize, button.TextColor3 = Ui.BOLD, 16, Ui.WHITE
	Hud.buttons.Menu = button
	saveText = label({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -24, 0, 62), Size = UDim2.fromOffset(330, 34), Font = Ui.TEXT, TextSize = 13, TextColor3 = Ui.SOFT, TextXAlignment = Enum.TextXAlignment.Right, TextYAlignment = Enum.TextYAlignment.Top, TextStrokeTransparency = 0.7 }, gui)
end

local function arrange()
	local isTouch = UserInputService.PreferredInput == Enum.PreferredInput.Touch
	local scale = gui.UIScale.Scale
	local top = GuiService:GetGuiInset().Y / scale + 10 -- below Roblox's own buttons
	column.AnchorPoint = Vector2.new(if isTouch then 0.5 else 0, 0)
	column.Position = UDim2.new(if isTouch then 0.5 else 0, if isTouch then 0 else 24, 0, if isTouch then 12 else top)
	Vitals.frame.AnchorPoint = Vector2.new(0, if isTouch then 0 else 1)
	Vitals.frame.Position = if isTouch then UDim2.fromOffset(24, top) else UDim2.new(0, 24, 1, -22)
	Squad.frame.Parent = if isTouch then gui else column
	Squad.frame.Position = UDim2.fromOffset(24, top + 104)
	Duel.frame.Parent = if isTouch then Squad.frame else column
	Sector.arrange(isTouch, 16)
	AbilityBar.arrange(scale)
end

function Hud.build()
	-- Reaches past the notch and the rounded corners of a phone.
	backdrop = Ui.screen("HudBackdrop", 4)
	backdrop.ScreenInsets = Enum.ScreenInsets.None
	gui = Ui.screen("Hud", 5)
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	buildHurtEdges()
	Crosshair.build(gui)

	column = Ui.frame({ Name = "Left", Size = UDim2.fromOffset(340, 500), BackgroundTransparency = 1 }, gui)
	Ui.list(column, 6)
	Sector.build(gui, column)
	Squad.build(column)
	Duel.build(column, Hud.buttons)
	Vitals.build(gui)
	AbilityBar.build(gui, Hud.buttons)
	combo = label({ AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0.5, 230, 0.5, -20), Size = UDim2.fromOffset(200, 32), Font = Ui.HEAD, TextSize = 21, TextXAlignment = Enum.TextXAlignment.Left, TextStrokeTransparency = 0.6 }, gui)
	comboBonus = label({ AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0.5, 230, 0.5, 6), Size = UDim2.fromOffset(200, 18), TextSize = 15, TextColor3 = Ui.GOLD, TextXAlignment = Enum.TextXAlignment.Left, TextStrokeTransparency = 0.6 }, gui)
	buildMenuButton()
	Messages.build()
	Prompt.build(gui)

	arrange()
	for _, signal in {
		UserInputService:GetPropertyChangedSignal("PreferredInput"), Workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"),
		gui.UIScale:GetPropertyChangedSignal("Scale"), GuiService:GetPropertyChangedSignal("TopbarInset"),
	} do
		signal:Connect(arrange)
	end
end

-- Updating ------------------------------------------------------------------------

-- Everything that depends on keys, level, stats or purchases, and nothing else.
local function refresh()
	AbilityBar.refresh()
	Vitals.refresh()
	local key = Keybinds.label("Menu")
	Hud.buttons.Menu.Text = if key ~= "" then "MENU  [" .. key .. "]" else "MENU"
	saveText.Text = if Data.saving == "off" then "Your progress could not be loaded, so it is not being saved."
		elseif Data.saving == "temporary" and RunService:IsStudio() then "Test session: progress resets when you stop.\n[ and ] change your test player."
		else ""
	saveText.TextColor3 = if Data.saving == "off" then Ui.ORANGE else Ui.SOFT
end

-- Says so, once, when something new in the shop can be bought.
local function checkOffers()
	local names = {}
	for id, item in Catalog.list do
		if not Data.has(id) and not offered[id] and not Catalog.problem(Data.owned, id, Data.mastery(item.track), Data.shards()) then
			offered[id] = true
			table.insert(names, item.name)
		end
	end
	if #names > 0 and Data.settings then
		local key = Keybinds.label("Menu")
		Messages.toast("You can buy " .. table.concat(names, ", ") .. (if key ~= "" then "  [" .. key .. "]" else ""), Ui.GREEN)
	end
end

local function refreshShards()
	Vitals.refreshShards()
	checkOffers()
end

local function refreshCombo()
	local hits, bonus = player:GetAttribute("Combo") or 0, player:GetAttribute("Bonus") or 0
	combo.Text = if hits >= 3 then hits .. " HITS" else ""
	comboBonus.Text = if hits >= 3 and bonus > 0 then string.format("+%d%% Shards", bonus) else ""
end

local function update(dt)
	Sector.step()
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local held = character and character:GetAttribute("Weapon") or "Fists"
	local form = character and character:GetAttribute("Form")
	Crosshair.update(held, form)
	AbilityBar.update(character, held, form)
	local weak = Vitals.update(dt, humanoid)
	hurtAmount = math.max(hurtAmount - dt * 1.8, weak * 0.5)
	for _, edge in hurtEdges do
		set(edge, "BackgroundTransparency", 1 - math.round(hurtAmount * 50) / 50)
	end
end

-- Messages --------------------------------------------------------------------------

function Hud.flashHurt()
	hurtAmount = 0.7
end

function Hud.leveledUp(before, now)
	Messages.banner("LEVEL " .. now, string.format("+%d stat points", (now - before) * Stats.PER_LEVEL), Ui.GOLD)
end

-- A track went up: say what that opens in the shop.
function Hud.mastered(track, reached)
	local names = {}
	for id, item in Catalog.list do
		local step = item.track == track and Catalog.nextStep(Data.owned, id)
		if step and step.mastery == reached and Catalog.problem(Data.owned, id, reached) == nil then
			table.insert(names, if step.evolves then item.evolved[1] else item.name)
		end
	end
	Messages.toast(string.format("%s mastery %d", track, reached), Ui.GOLD)
	if #names > 0 then
		Messages.toast("Now in the armory: " .. table.concat(names, ", "), Ui.GOLD)
	end
end

function Hud.bought(id, rank)
	local item = Catalog.list[id]
	if rank == 1 then
		Messages.banner(string.upper(item.name), item.about, if item.element then Elements.list[item.element].color else Ui.BLUE)
	elseif item.evolved and rank == Catalog.EVOLVED then
		Messages.banner(string.upper(item.evolved[1]), item.evolved[2], Ui.GOLD)
	elseif item.steps then
		Messages.banner(string.upper(item.name), item.steps[rank][3], Ui.BLUE)
	else
		Messages.toast(string.format("%s is now rank %d", item.name, rank), Ui.GREEN)
	end
end

local BLOCKED = {
	energy = "Not enough energy",
	room = "No room to go that way",
}

local function onBlocked(reason, name)
	local text = BLOCKED[reason]
	if reason == "locked" then
		local item = Catalog.list[if Skills[name] then Skills[name].unlock else name]
		text = if item.found then item.name .. ": " .. item.found else "Buy " .. item.name .. " in the armory first"
	elseif reason == "energy" then
		Vitals.shortOfEnergy()
	end
	if text and os.clock() - (lastToast[text] or 0) > 1.5 then
		lastToast[text] = os.clock()
		Messages.toast(text, Ui.ORANGE)
	end
end

function Hud.start()
	local isHidden = false -- by a cutscene
	local function showScreen()
		local isMenu = Ui.isMenuOpen()
		gui.Enabled, backdrop.Enabled, Messages.gui.Enabled = not isHidden and not isMenu, not isHidden, not isHidden
	end
	Ui.onMenus(showScreen)
	-- The squad list takes the place of Roblox's own list of players.
	local function showPlayerList()
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, not isHidden and not Settings.get("squad"))
	end
	Settings.watch("squad", showPlayerList)
	Cinema.onChange(function(isPlaying)
		isHidden = isPlaying
		showScreen()
		showPlayerList()
	end)
	Abilities.onBlocked = onBlocked
	Data.onChange(refresh)
	player:GetAttributeChangedSignal("XP"):Connect(Vitals.refresh)
	player:GetAttributeChangedSignal("Shards"):Connect(refreshShards)
	player:GetAttributeChangedSignal("Combo"):Connect(refreshCombo)
	player:GetAttributeChangedSignal("Bonus"):Connect(refreshCombo)
	refreshShards()
	Keybinds.onChange(refresh)
	RunService.PreRender:Connect(update)
	task.spawn(function()
		while true do
			Sector.update()
			Squad.update()
			Duel.update()
			task.wait(SLOWLY)
		end
	end)
end

return Hud
