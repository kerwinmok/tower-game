--[[
	Everything on screen while playing: health, energy, abilities, the objective,
	the boss bar and messages. Labels are only touched when they change.
]]

local CollectionService = game:GetService("CollectionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Catalog = require(ReplicatedStorage.Shared.Catalog)
local Elements = require(ReplicatedStorage.Shared.Elements)
local Floors = require(ReplicatedStorage.Shared.Floors)
local Levels = require(ReplicatedStorage.Shared.Levels)
local Skills = require(ReplicatedStorage.Shared.Skills)
local Stats = require(ReplicatedStorage.Shared.Stats)
local Abilities = require(script.Parent.Abilities)
local Cinema = require(script.Parent.Cinema)
local Crosshair = require(script.Parent.Crosshair)
local Dash = require(script.Parent.Dash)
local Data = require(script.Parent.Data)
local Element = require(script.Parent.Element)
local Icons = require(script.Parent.Icons)
local Keybinds = require(script.Parent.Keybinds)
local Ui = require(script.Parent.Ui)
local create = require(script.Parent.Create)

local label, rounded, set = Ui.label, Ui.rounded, Ui.set
local TILE, BIG_TILE = 86, 114 -- from tip to tip
local NAMED_FOR = 6 -- seconds an ability's name stays up after it is new or changes

-- name is the action it is bound to.
local TILES = {
	{ name = "Attack", title = "Punch, hold for heavy", icon = "Fists" },
	{ name = "Dash", title = "Dash", icon = "Dash" },
	{ name = "Run", title = "Blitz Run", icon = "Run", unlock = "Run" },
	{ name = "Element", title = "", icon = "Light" }, -- takes the look of the element in use
	{ name = "Skill1", title = "Meteor Slam", icon = "Slam", skill = "Slam", unlock = "Slam" },
	{ name = "Skill2", title = "Thousand Cuts", icon = "ThousandCuts", skill = "ThousandCuts", unlock = "ThousandCuts" },
	{ name = "Ultimate", title = "World Ender", icon = "WorldEnder", skill = "WorldEnder", unlock = "WorldEnder" },
}

local player = Players.LocalPlayer

local Hud = { buttons = {} }

local gui, backdrop
local vitals, abilityRow, touchRow, rack
local shades = {}
local tiles, weapons = {}, {}
local level, health, healthText, energy, energyText, energyGlow, xpBar, xpText, pointsText
local shards, gained, combo, comboBonus, goal
local place, objective, bossFrame, bossName, bossBar, saveText
local banner, bannerSub, toasts
local bannerEnds = 0
local hurtEdges, hurtAmount = {}, 0
local lastToast = {}
local shownHealth, trailHealth, trailFrom = 1, 1, 0
local lastShards, gain, gainedAt = 0, 0, 0
local offered = {} -- things in the shop the player has been told about

-- Building ----------------------------------------------------------------------

local function buildTile(info, index, parent)
	local isUltimate = info.skill ~= nil and Skills[info.skill].charge ~= nil
	local size = if isUltimate then BIG_TILE else TILE
	local color = if isUltimate then Ui.GOLD else Ui.BLUE
	local button = Ui.button({
		Name = info.name, LayoutOrder = index, Size = UDim2.fromOffset(size, size), BackgroundTransparency = 1, AutoButtonColor = false,
	}, parent)
	local art = Ui.frame({ AnchorPoint = Ui.CENTRE, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, button)

	local halo
	if isUltimate then -- breathes while it is ready
		halo = Ui.diamond({ BackgroundColor3 = color, BackgroundTransparency = 0.6, Visible = false }, size, art)
		TweenService:Create(halo, TweenInfo.new(0.8, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { BackgroundTransparency = 0.92 }):Play()
	end
	local inner = if isUltimate then size - 18 else size - 8
	local plate = Ui.diamond({ BackgroundColor3 = Ui.WHITE }, inner, art)
	create("UIGradient", {
		Rotation = 45, Color = if isUltimate then ColorSequence.new(Color3.fromRGB(74, 58, 30), Color3.fromRGB(16, 13, 14)) else ColorSequence.new(Color3.fromRGB(44, 49, 70), Color3.fromRGB(12, 13, 20)),
	}, plate)

	-- Rises as it gets ready: an upright window onto a second diamond.
	local window = Ui.frame({
		AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.fromScale(1, 0), BackgroundTransparency = 1, ClipsDescendants = true, ZIndex = 2,
	}, art)
	local filling = Ui.diamond({ Position = UDim2.new(0.5, 0, 1, -size / 2), BackgroundColor3 = color, BackgroundTransparency = 0.5 }, inner, window)

	local front = Ui.frame({ Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 3 }, art)
	local rim = Ui.diamond({ BackgroundTransparency = 1 }, inner, front)
	tiles[info.name] = {
		info = info, color = color, isUltimate = isUltimate, size = size, button = button, front = front, halo = halo, plate = plate, window = window, filling = filling,
		stroke = Ui.stroke(rim, color, if isUltimate then 3 else 2.5),
		scale = create("UIScale", {}, art),
		key = Ui.keyCap({ AnchorPoint = Ui.CENTRE, Position = UDim2.new(0.5, 0, 1, if isUltimate then -11 else -7), ZIndex = 4 }, button),
		corner = label({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(1, -13, 0, 6), Size = UDim2.fromOffset(40, 16), TextSize = 13, Font = Enum.Font.GothamBlack, TextColor3 = color, TextStrokeTransparency = 0.55 }, button),
		big = label({ Size = UDim2.fromScale(1, 1), Font = Enum.Font.GothamBlack, TextSize = if isUltimate then 34 else 28, TextStrokeTransparency = 0.5, ZIndex = 5 }, front),
		title = label({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0, 2), Size = UDim2.fromOffset(size + 2, 30), TextSize = 12, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Bottom, TextTransparency = 1, TextStrokeTransparency = 1 }, button),
		looks = "",
	}
	Hud.buttons[info.name] = button
end

-- Shows an ability's name above it for a while.
local function announce(tile)
	tile.title.TextTransparency, tile.title.TextStrokeTransparency = 0, 0.5
	TweenService:Create(tile.title, TweenInfo.new(0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, NAMED_FOR), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
end

local function pop(tile, from)
	tile.scale.Scale = from
	TweenService:Create(tile.scale, TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
end

local function setIcon(tile, name)
	if tile.iconName ~= name then
		tile.iconName, tile.looks = name, ""
		if tile.icon then
			tile.icon.canvas:Destroy()
		end
		tile.icon = Icons.draw(name, tile.size * (if name == "Lock" then 0.3 else 0.44), tile.front)
	end
end

local function buildWeapon(name, index, parent)
	local button = Ui.button({ Name = name, LayoutOrder = index, Size = UDim2.fromOffset(136, 32), BackgroundTransparency = 1, AutoButtonColor = false }, parent)
	local right = Ui.frame({ AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0), Size = UDim2.fromOffset(24, 24), BackgroundTransparency = 1 }, button)
	weapons[name] = {
		button = button,
		text = label({ Size = UDim2.new(1, -34, 1, 0), Font = Enum.Font.GothamBlack, TextSize = 17, TextXAlignment = Enum.TextXAlignment.Right, TextStrokeTransparency = 0.6, Text = string.upper(name) }, button),
		key = Ui.keyCap({ AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.fromScale(1, 0.5) }, right),
		lock = Icons.draw("Lock", 18, right),
	}
	Icons.paint(weapons[name].lock, Ui.SOFT, 0.3)
	Hud.buttons[name] = button
end

-- "F  Enter" for doorways. Holding the button works too, for touch screens.
local function buildPrompt()
	local button = Ui.button({
		Name = "Prompt", AnchorPoint = Ui.CENTRE, Position = UDim2.fromScale(0.5, 0.62), Size = UDim2.fromOffset(320, 48),
		BackgroundColor3 = Ui.DARK, BackgroundTransparency = 0.15, AutoButtonColor = false, Visible = false, ClipsDescendants = true,
	}, gui)
	Ui.stroke(button, Ui.GOLD)
	local fill = rounded(Ui.frame({ Size = UDim2.fromScale(0, 1), BackgroundColor3 = Ui.GOLD, BackgroundTransparency = 0.6 }, button), 8)
	local text = label({ Size = UDim2.fromScale(1, 1), TextSize = 17, ZIndex = 2 }, button)

	local current, filling
	local function refreshPrompt()
		button.Visible = current ~= nil and not Ui.isMenuOpen()
	end
	Ui.onMenus(refreshPrompt)
	local function stopFilling()
		if filling then
			filling:Cancel()
		end
		fill.Size = UDim2.fromScale(0, 1)
	end
	ProximityPromptService.PromptShown:Connect(function(prompt, inputType)
		current = prompt
		local key = if inputType == Enum.ProximityPromptInputType.Gamepad then "X"
			elseif inputType == Enum.ProximityPromptInputType.Touch then "Hold here"
			else "Hold F"
		text.Text = key .. ":  " .. prompt.ActionText
		stopFilling()
		refreshPrompt()
	end)
	ProximityPromptService.PromptHidden:Connect(function(prompt)
		if prompt == current then
			current = nil
			refreshPrompt()
		end
	end)
	ProximityPromptService.PromptButtonHoldBegan:Connect(function(prompt)
		filling = TweenService:Create(fill, TweenInfo.new(prompt.HoldDuration, Enum.EasingStyle.Linear), { Size = UDim2.fromScale(1, 1) })
		filling:Play()
	end)
	ProximityPromptService.PromptButtonHoldEnded:Connect(stopFilling)
	button.InputBegan:Connect(function(input)
		if current and (input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1) then
			current:InputHoldBegin()
		end
	end)
	button.InputEnded:Connect(function()
		if current then
			current:InputHoldEnd()
		end
	end)
end

local function buildVitals()
	table.insert(shades, Ui.cornerShade(0, 860, 340, backdrop))
	vitals = Ui.frame({
		Name = "Vitals", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 24, 1, -20), Size = UDim2.fromOffset(480, 118), BackgroundTransparency = 1,
	}, gui)

	-- The bars start behind the level badge.
	health = Ui.slantedBar({ Position = UDim2.fromOffset(50, 34), Size = UDim2.fromOffset(410, 28) }, Color3.fromRGB(214, 32, 62), Color3.fromRGB(255, 104, 92), vitals)
	energy = Ui.slantedBar({ Position = UDim2.fromOffset(50, 70), Size = UDim2.fromOffset(330, 13) }, Color3.fromRGB(40, 130, 255), Ui.BLUE, vitals)
	xpBar = Ui.slantedBar({ Position = UDim2.fromOffset(50, 91), Size = UDim2.fromOffset(270, 5) }, Color3.fromRGB(255, 160, 50), Ui.GOLD, vitals)
	for index = 1, 3 do -- quarters
		Ui.frame({
			AnchorPoint = Ui.CENTRE, Position = UDim2.new(0.25 * index, 0, 0.5, 0), Size = UDim2.fromOffset(2, 32), Rotation = 30, BackgroundColor3 = Ui.DARK, BackgroundTransparency = 0.55, ZIndex = 2,
		}, health.holder)
	end
	healthText = label({
		Position = UDim2.fromOffset(46, 0), Size = UDim2.new(1, -60, 1, 0), Font = Enum.Font.GothamBlack, TextSize = 19, RichText = true,
		TextXAlignment = Enum.TextXAlignment.Left, TextStrokeTransparency = 0.6, ZIndex = 3,
	}, health.holder)
	energyText = label({
		Position = UDim2.new(1, 4, 0.5, -10), Size = UDim2.fromOffset(60, 20), Font = Enum.Font.GothamBlack, TextSize = 15, TextColor3 = Ui.BLUE,
		TextXAlignment = Enum.TextXAlignment.Left, TextStrokeTransparency = 0.6,
	}, energy.holder)
	energyGlow = Ui.frame({ Size = UDim2.new(1, -8, 1, 0), BackgroundColor3 = Ui.RED, BackgroundTransparency = 1, ZIndex = 4 }, energy.holder)

	local badge = Ui.frame({ Name = "Level", Position = UDim2.fromOffset(0, 20), Size = UDim2.fromOffset(94, 94), BackgroundTransparency = 1, ZIndex = 5 }, vitals)
	Ui.diamond({ BackgroundColor3 = Ui.DARK, BackgroundTransparency = 0.25 }, 96, badge)
	local plate = Ui.diamond({ BackgroundColor3 = Ui.WHITE }, 80, badge)
	create("UIGradient", { Rotation = 45, Color = ColorSequence.new(Color3.fromRGB(58, 50, 40), Color3.fromRGB(16, 15, 20)) }, plate)
	Ui.stroke(plate, Ui.GOLD, 2.5)
	label({ Position = UDim2.new(0, 0, 0.5, -29), Size = UDim2.new(1, 0, 0, 12), TextSize = 11, Font = Enum.Font.GothamBlack, TextColor3 = Ui.SOFT, Text = "LV", ZIndex = 2 }, badge)
	level = label({ Position = UDim2.new(0, 0, 0.5, -18), Size = UDim2.new(1, 0, 0, 34), Font = Enum.Font.GothamBlack, TextSize = 31, TextColor3 = Ui.GOLD, ZIndex = 2 }, badge)

	local line = Ui.frame({ Position = UDim2.fromOffset(82, 101), Size = UDim2.fromOffset(400, 16), BackgroundTransparency = 1 }, vitals)
	Ui.list(line, 14, { FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center })
	xpText = label({ AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 16), TextSize = 13, TextColor3 = Ui.SOFT, TextStrokeTransparency = 0.7 }, line)
	pointsText = label({ AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 16), LayoutOrder = 1, TextSize = 13, TextColor3 = Ui.GOLD, TextStrokeTransparency = 0.7 }, line)

	-- Shards above the health bar.
	local purse = Ui.frame({ Name = "Shards", Position = UDim2.fromOffset(74, 0), Size = UDim2.fromOffset(300, 28), BackgroundTransparency = 1 }, vitals)
	Ui.shard(purse, 15)
	Ui.list(Ui.frame({ Position = UDim2.fromOffset(42, 0), Size = UDim2.new(1, -42, 1, 0), BackgroundTransparency = 1, Name = "Line" }, purse), 10, { FillDirection = Enum.FillDirection.Horizontal })
	shards = label({ AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.new(0, 0, 1, 0), Font = Enum.Font.GothamBlack, TextSize = 20, TextStrokeTransparency = 0.6 }, purse.Line)
	gained = label({ AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.new(0, 0, 1, 0), LayoutOrder = 1, TextSize = 16, TextColor3 = Ui.BLUE, TextStrokeTransparency = 0.6, TextTransparency = 1 }, purse.Line)
end

-- The combo, to the right of the aim point.
local function buildCombo()
	combo = label({ AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0.5, 230, 0.5, -20), Size = UDim2.fromOffset(200, 32), Font = Enum.Font.GothamBlack, TextSize = 26, TextXAlignment = Enum.TextXAlignment.Left, TextStrokeTransparency = 0.6 }, gui)
	comboBonus = label({ AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0.5, 230, 0.5, 6), Size = UDim2.fromOffset(200, 18), TextSize = 14, TextColor3 = Ui.GOLD, TextXAlignment = Enum.TextXAlignment.Left, TextStrokeTransparency = 0.6 }, gui)
end

local function buildAbilities()
	table.insert(shades, Ui.cornerShade(1, 1100, 340, backdrop))
	local function row(name, height)
		local frame = Ui.frame({ Name = name, AnchorPoint = Vector2.new(1, 1), Size = UDim2.fromOffset(820, height), BackgroundTransparency = 1 }, gui)
		Ui.list(frame, 0, { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Right, VerticalAlignment = Enum.VerticalAlignment.Center })
		create("UIScale", {}, frame)
		return frame
	end
	abilityRow, touchRow = row("Abilities", BIG_TILE), row("TouchAbilities", BIG_TILE)
	rack = Ui.frame({ Name = "Weapons", LayoutOrder = 0, BackgroundTransparency = 1 }, abilityRow)
	Ui.list(rack, 4)
	for index, name in { "Fists", "Katana" } do
		buildWeapon(name, index, rack)
	end
	for index, info in TILES do
		buildTile(info, index, abilityRow)
	end
end

--[[
	With a keyboard or gamepad everything is along the bottom. Touch screens keep
	the thumbstick and the jump button there, so the bars go to the top left and
	the abilities go around the jump button, in two rows.
]]
local function arrange()
	local isTouch = UserInputService.PreferredInput == Enum.PreferredInput.Touch
	local screen, scale = Workspace.CurrentCamera.ViewportSize, gui.UIScale.Scale
	for _, shade in shades do
		shade.Visible = not isTouch
	end
	for name, weapon in weapons do
		weapon.button.Size = UDim2.fromOffset(136, if isTouch then 50 else 32)
		weapon.button.BackgroundTransparency = if isTouch then 0.55 else 1
	end
	rack.Size = UDim2.fromOffset(142, if isTouch then 104 else 68)
	rack.Parent = if isTouch then touchRow else abilityRow
	for _, name in { "Attack", "Dash", "Run" } do
		tiles[name].button.Parent = rack.Parent
	end

	-- Roblox's own jump button is 70 pixels wide on phones and 120 on tablets.
	local isPhone = math.min(screen.X, screen.Y) <= 500
	local jumpLeft, jumpTop = if isPhone then 95 else 170, if isPhone then 90 else 210
	local bigger = if isTouch then math.clamp(0.6 / scale, 1, 1.2) else 1
	abilityRow.UIScale.Scale, touchRow.UIScale.Scale = bigger, bigger
	abilityRow.Position = UDim2.new(1, -20, 1, if isTouch then -(jumpTop / scale + 8) else -20)
	touchRow.Position = UDim2.new(1, -(jumpLeft / scale + 8), 1, -16)

	vitals.AnchorPoint = Vector2.new(0, if isTouch then 0 else 1)
	vitals.Position = if isTouch then UDim2.fromOffset(24, GuiService:GetGuiInset().Y / scale + 6) else UDim2.new(0, 24, 1, -20)
end

function Hud.build()
	-- Reaches past the notch and the rounded corners of a phone.
	backdrop = Ui.screen("HudBackdrop", 4)
	backdrop.ScreenInsets = Enum.ScreenInsets.None
	gui = Ui.screen("Hud", 5)
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	for index = 0, 3 do -- red edges when hurt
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
	Crosshair.build(gui)
	buildVitals()
	buildCombo()
	buildAbilities()

	place = label({ Position = UDim2.new(0, 0, 0, 16), Size = UDim2.new(1, 0, 0, 24), Font = Enum.Font.GothamBlack, TextSize = 21, TextStrokeTransparency = 0.6 }, gui)
	objective = label({ Position = UDim2.new(0, 0, 0, 42), Size = UDim2.new(1, 0, 0, 20), TextSize = 15, TextColor3 = Ui.SOFT, TextStrokeTransparency = 0.6 }, gui)
	goal = label({ Position = UDim2.new(0, 0, 0, 63), Size = UDim2.new(1, 0, 0, 18), TextSize = 13, TextColor3 = Ui.GOLD, TextStrokeTransparency = 0.6 }, gui)
	bossFrame = Ui.frame({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 90), Size = UDim2.fromOffset(560, 44), BackgroundTransparency = 1, Visible = false }, gui)
	bossName = label({ Size = UDim2.new(1, 0, 0, 22), Font = Enum.Font.GothamBlack, TextSize = 17, TextColor3 = Ui.GOLD, TextStrokeTransparency = 0.5 }, bossFrame)
	bossBar = Ui.bar({ Position = UDim2.fromOffset(0, 26), Size = UDim2.new(1, 0, 0, 14) }, Ui.RED, bossFrame)

	banner = label({ Position = UDim2.fromScale(0, 0.22), Size = UDim2.new(1, 0, 0, 60), Font = Enum.Font.GothamBlack, TextTransparency = 1, TextStrokeTransparency = 1 }, gui)
	bannerSub = label({ Position = UDim2.new(0, 0, 0.22, 58), Size = UDim2.new(1, 0, 0, 26), TextSize = 19, TextTransparency = 1 }, gui)
	toasts = Ui.frame({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -22, 0, 120), Size = UDim2.fromOffset(300, 300), BackgroundTransparency = 1 }, gui)
	Ui.list(toasts, 6)

	Hud.buttons.Menu = Ui.button({
		Name = "Menu", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -22, 0, 16), Size = UDim2.fromOffset(120, 34),
		BackgroundColor3 = Ui.DARK, BackgroundTransparency = 0.25, TextSize = 14,
	}, gui)
	Ui.stroke(Hud.buttons.Menu, Ui.GREY)
	saveText = label({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -22, 0, 56), Size = UDim2.fromOffset(360, 34), TextSize = 12, TextColor3 = Ui.ORANGE, TextXAlignment = Enum.TextXAlignment.Right, TextYAlignment = Enum.TextYAlignment.Top, TextStrokeTransparency = 0.7 }, gui)
	buildPrompt()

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
	local mine = Data.level()
	local element = Elements.of(Data.element)
	local tile = tiles.Element
	if tile.color ~= element.color then
		tile.color, tile.looks = element.color, ""
		tile.filling.BackgroundColor3, tile.corner.TextColor3 = element.color, element.color
	end
	tile.button.Visible = Data.settings ~= nil -- not known before that
	for name, tile in tiles do
		local info = tile.info
		local wasLocked = tile.isLocked
		tile.isLocked = info.unlock ~= nil and not Data.has(info.unlock)
		tile.key.Text = Keybinds.label(name)
		tile.key.Visible = tile.key.Text ~= "" and not tile.isLocked
		local cost = if name == "Dash" then Dash.cost()
			elseif name == "Element" then Element.move().energy
			elseif info.skill then Skills[info.skill].energy
			else 0
		tile.costOf = cost
		if not tile.isUltimate then
			tile.corner.Text = if cost > 0 and not tile.isLocked then tostring(math.round(cost)) else ""
		end
		local title = if name == "Dash" then Catalog.nameOf(Data.owned, Dash.id())
			elseif name == "Element" then Catalog.nameOf(Data.owned, Element.moveId())
			elseif name == "Attack" and tile.isKatana then "Slash"
			elseif info.unlock then Catalog.nameOf(Data.owned, info.unlock)
			else info.title
		if name ~= "Attack" and not tile.isLocked and (wasLocked ~= false or tile.title.Text ~= title) then
			announce(tile)
		end
		tile.title.Text = title
	end
	for name, weapon in weapons do
		weapon.isLocked = not Data.has(name)
		weapon.key.Text = Keybinds.label(name)
		weapon.key.Visible = weapon.key.Text ~= "" and not weapon.isLocked
		weapon.lock.canvas.Visible = weapon.isLocked
	end
	local key = Keybinds.label("Menu")
	Hud.buttons.Menu.Text = if key ~= "" then "MENU  " .. key else "MENU"
	level.Text = tostring(mine)
	local left = Stats.left(mine, Data.points)
	pointsText.Text = if left > 0 then string.format("%d point%s to spend%s", left, if left == 1 then "" else "s", if key ~= "" then "  (" .. key .. ")" else "") else ""
	saveText.Text = if Data.saving == "off" then "Your progress could not be loaded, so it is not being saved."
		elseif Data.saving == "temporary" and RunService:IsStudio() then "Test session: progress resets when you stop.\n[ and ] change your test player."
		else ""
end

local function refreshXp()
	local mine, xp = Data.level(), player:GetAttribute("XP") or 0
	local isMost = mine == Levels.MAX
	xpBar.show(if isMost then 1 else math.clamp(xp / Levels.xpNeeded(mine), 0, 1))
	xpText.Text = if isMost then "MAX LEVEL" else string.format("%d / %d XP", xp, Levels.xpNeeded(mine))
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
		Hud.toast("You can buy " .. table.concat(names, ", ") .. (if key ~= "" then "  (" .. key .. ")" else ""), Ui.GREEN)
	end
end

local function refreshShards()
	local now = Data.shards()
	shards.Text = Ui.number(now)
	if now > lastShards then -- gains close together are added up
		gain = (if os.clock() - gainedAt < 1.5 then gain else 0) + now - lastShards
		gainedAt = os.clock()
		gained.Text = "+" .. Ui.number(gain)
		gained.TextTransparency = 0
		TweenService:Create(gained, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, 1.2), { TextTransparency = 1 }):Play()
	end
	lastShards = now
	checkOffers()
end

local function refreshCombo()
	local hits, bonus = player:GetAttribute("Combo") or 0, player:GetAttribute("Bonus") or 0
	combo.Text = if hits >= 3 then hits .. " HITS" else ""
	comboBonus.Text = if hits >= 3 and bonus > 0 then string.format("+%d%% Shards", bonus) else ""
end

-- progress runs from 0 (just used) to 1 (ready). centre is the text in the middle.
local function showTile(name, progress, centre, isActive)
	local tile = tiles[name]
	local info = tile.info
	local looks = if tile.isLocked then "locked"
		elseif progress < 1 then "waiting"
		elseif Abilities.energy() < tile.costOf then "short"
		else "ready"
	local fill = if tile.isLocked then 0 elseif looks == "waiting" then math.round(progress * 60) / 60 elseif isActive then 1 else 0
	set(tile.window, "Size", UDim2.fromScale(1, fill))
	set(tile.big, "Text", if tile.isLocked then "" else centre)
	setIcon(tile, if tile.isLocked then "Lock" elseif name == "Attack" then (if tile.isKatana then "Katana" else "Fists")
		elseif name == "Element" then Data.element
		else info.icon)
	local hasText = centre ~= ""
	local look = looks .. tostring(hasText)
	if tile.looks == look then
		return
	end
	local before = tile.shown
	tile.looks, tile.shown = look, looks
	Icons.paint(tile.icon, if looks ~= "ready" then Ui.SOFT elseif tile.isUltimate then Ui.GOLD elseif name == "Element" then tile.color else Ui.WHITE,
		if hasText then 0.8 elseif looks == "ready" then 0 elseif looks == "locked" then 0.45 else 0.5)
	tile.stroke.Color = if looks == "ready" then tile.color elseif looks == "short" then Ui.ORANGE else Ui.GREY
	tile.stroke.Transparency = if looks == "locked" then 0.5 else 0
	tile.plate.BackgroundTransparency = if looks == "locked" then 0.5 else 0.08
	if tile.halo then
		tile.halo.Visible = looks == "ready"
	end
	if before == "ready" and looks == "waiting" then
		pop(tile, 0.86)
	elseif before == "waiting" and looks == "ready" then
		pop(tile, 1.18)
	end
end

local function countdown(seconds)
	return if seconds >= 1 then tostring(math.ceil(seconds)) elseif seconds > 0 then string.format("%.1f", seconds) else ""
end

local function showUltimate(name, skill)
	local info = Skills[skill]
	local progress, seconds = Abilities.readiness(skill)
	local charge = math.floor(Abilities.charge() / info.charge * 100)
	showTile(name, math.min(progress, charge / 100), countdown(seconds))
	local tile = tiles[name]
	set(tile.corner, "Text", if tile.isLocked or charge >= 100 then "" else charge .. "%")
end

-- While stone coats the weapon, how long it lasts takes the place of the cost.
local function showElement()
	local progress, seconds = Abilities.readiness(Element.moveId())
	local stone = (player:GetAttribute("Stone") or 0) - Workspace:GetServerTimeNow()
	showTile("Element", progress, countdown(seconds), stone > 0)
	local tile = tiles.Element
	set(tile.corner, "Text", if stone > 0 then math.ceil(stone) .. "s" else tostring(tile.costOf))
end

local function update(dt)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local held = character and character:GetAttribute("Weapon") or "Fists"
	local isKatana = held == "Katana"

	Crosshair.update(isKatana)
	local attack = tiles.Attack
	if attack.isKatana ~= isKatana then
		attack.isKatana = isKatana
		attack.title.Text = if isKatana then "Slash" else "Punch, hold for heavy"
		announce(attack)
	end
	showTile("Attack", if isKatana then (Abilities.readiness("Slash")) else 1, "")
	local key = "Dash " .. Dash.id()
	local ready, seconds = Abilities.readiness(key)
	if ready < 1 and Dash.current().charges == 2 then
		ready, seconds = Abilities.readiness(key .. " 2")
	end
	showTile("Dash", ready, countdown(seconds))
	showTile("Run", 1, "", character ~= nil and character:GetAttribute("Running") == true)
	showElement()
	ready, seconds = Abilities.readiness("Slam")
	showTile("Skill1", ready, countdown(seconds))
	showUltimate("Skill2", "ThousandCuts")
	showUltimate("Ultimate", "WorldEnder")
	for name, weapon in weapons do
		local isHeld = name == held
		set(weapon.text, "TextTransparency", if isHeld then 0 elseif weapon.isLocked then 0.6 else 0.35)
		set(weapon.key, "BackgroundColor3", if isHeld then Ui.BLUE else Ui.SOFT)
		set(weapon.key, "BackgroundTransparency", if isHeld then 0 else 0.35)
	end

	local most = Abilities.maxEnergy()
	local now = Abilities.energy()
	energy.show(math.round(now / most * 250) / 250)
	set(energyText, "Text", tostring(math.floor(now)))

	if humanoid then
		local share = math.clamp(humanoid.Health / humanoid.MaxHealth, 0, 1)
		shownHealth += (share - shownHealth) * math.min(dt * 14, 1)
		health.show(math.round(shownHealth * 400) / 400)
		-- What was just lost stays pale for a moment, then drains.
		if share < trailHealth - 0.001 then
			if trailFrom == 0 then
				trailFrom = os.clock() + 0.45
			elseif os.clock() > trailFrom then
				trailHealth = math.max(trailHealth - dt * 0.7, share)
			end
		else
			trailHealth, trailFrom = share, 0
		end
		health.trail(if trailHealth > shownHealth + 0.002 then math.round(trailHealth * 400) / 400 else 0)
		set(healthText, "Text", string.format('%d <font size="13" transparency="0.25">/ %d</font>', math.ceil(humanoid.Health), humanoid.MaxHealth))
		local weak = if humanoid.Health > 0 then math.clamp(1 - share / 0.35, 0, 1) else 0
		hurtAmount = math.max(hurtAmount - dt * 1.8, weak * 0.5)
		for _, edge in hurtEdges do
			set(edge, "BackgroundTransparency", 1 - math.round(hurtAmount * 50) / 50)
		end
	end
end

local function updateObjective()
	local number = player:GetAttribute("Area") or 0
	local info = Floors.list[number]
	if not info then
		set(place, "Text", "THE CITY")
		set(objective, "Text", "Smash and fight for Shards, spend them in the menu, then enter the Spire")
		set(goal, "Text", "")
		return
	end
	set(place, "Text", string.format("FLOOR %d: %s", number, string.upper(info.name)))
	local folder = Workspace.Map:FindFirstChild("Floor" .. number)
	local stage = folder and folder:GetAttribute("Stage")
	local text = ""
	if stage == "hunt" then
		text = string.format("Beat enemies to weaken the Seal   %d / %d", folder:GetAttribute("Kills"), folder:GetAttribute("Needed"))
	elseif stage == "seal" then
		text = if Data.wallPower() > Levels.power(info.sealLevel) * 0.95
			then "Break the glowing Seal at the far wall"
			else "The Seal is tough. Use heavy punches, or come back stronger"
	elseif stage == "boss" then
		text = "Beat the boss"
	elseif stage == "clear" then
		text = "Floor cleared! Take the golden doorway"
	end
	set(objective, "Text", text)
	local wanted, needed = folder and folder:GetAttribute("Goal"), folder and folder:GetAttribute("GoalNeeded")
	local done = player:GetAttribute("Goal") or 0
	set(goal, "Text", if not wanted then ""
		elseif done >= needed then "Bonus done"
		else string.format("Bonus: %s   %d / %d", wanted, done, needed))
end

local function updateBoss()
	local best
	for _, model in CollectionService:GetTagged("Mob") do
		local root = model:GetAttribute("Boss") and model:FindFirstChild("HumanoidRootPart")
		if root and (root.Position - Workspace.CurrentCamera.CFrame.Position).Magnitude < 260 then
			best = model
		end
	end
	local humanoid = best and best:FindFirstChildOfClass("Humanoid")
	set(bossFrame, "Visible", humanoid ~= nil and humanoid.Health > 0)
	if bossFrame.Visible then
		set(bossName, "Text", string.format("%s   LV %d", string.upper(best:GetAttribute("Title")), best:GetAttribute("Level")))
		set(bossBar, "Size", UDim2.fromScale(humanoid.Health / humanoid.MaxHealth, 1))
	end
end

-- Messages --------------------------------------------------------------------------

-- A short message on the right that fades away.
function Hud.toast(text, color)
	local line = rounded(label({
		Size = UDim2.new(1, 0, 0, 30), BackgroundTransparency = 0.25, BackgroundColor3 = Ui.DARK,
		TextColor3 = color or Ui.WHITE, TextSize = 14, TextWrapped = true, Text = text, LayoutOrder = -math.floor(os.clock() * 100),
	}, toasts), 8)
	TweenService:Create(line, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, 2.6), {
		TextTransparency = 1, BackgroundTransparency = 1,
	}):Play()
	task.delay(3.2, line.Destroy, line)
end

-- A big message in the middle of the screen. One that waits comes after the
-- message that is there, instead of taking its place.
function Hud.banner(title, subtitle, color, waits)
	local left = bannerEnds - os.clock()
	if waits and left > 0 then
		task.delay(left, Hud.banner, title, subtitle, color, true)
		return
	end
	bannerEnds = os.clock() + 2.6
	banner.Text, bannerSub.Text = title, subtitle or ""
	banner.TextColor3 = color or Ui.WHITE
	banner.TextSize = 70
	banner.TextTransparency, bannerSub.TextTransparency = 0, 0
	banner.TextStrokeTransparency, bannerSub.TextStrokeTransparency = 0.55, 0.55
	TweenService:Create(banner, TweenInfo.new(0.25, Enum.EasingStyle.Back), { TextSize = 46 }):Play()
	local fade = TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, 2)
	TweenService:Create(banner, fade, { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	TweenService:Create(bannerSub, fade, { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
end

function Hud.flashHurt()
	hurtAmount = 0.7
end

function Hud.leveledUp(before, now)
	Hud.banner("LEVEL " .. now, string.format("+%d stat points", (now - before) * Stats.PER_LEVEL), Ui.GOLD)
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
	Hud.toast(string.format("%s mastery %d", track, reached), Ui.GOLD)
	if #names > 0 then
		Hud.toast("Now in the shop: " .. table.concat(names, ", "), Ui.GOLD)
	end
end

function Hud.bought(id, rank)
	local item = Catalog.list[id]
	if rank == 1 then
		Hud.banner(string.upper(item.name), item.about, if item.element then Elements.list[item.element].color else Ui.BLUE)
	elseif item.evolved and rank == Catalog.EVOLVED then
		Hud.banner(string.upper(item.evolved[1]), item.evolved[2], Ui.GOLD)
	elseif item.steps then
		Hud.banner(string.upper(item.name), item.steps[rank][3], Ui.BLUE)
	else
		Hud.toast(string.format("%s is now rank %d", item.name, rank), Ui.GREEN)
	end
end

local BLOCKED = {
	energy = "Not enough energy",
	charge = "Fight to charge your ultimate",
	room = "No room to go that way",
}

local function onBlocked(reason, name)
	local text = BLOCKED[reason]
	if reason == "locked" then
		local item = Catalog.list[if Skills[name] then Skills[name].unlock else name]
		text = "Buy " .. item.name .. " in the shop first"
	end
	if reason == "energy" then
		energyGlow.BackgroundTransparency = 0.1
		TweenService:Create(energyGlow, TweenInfo.new(0.5), { BackgroundTransparency = 1 }):Play()
	end
	if text and os.clock() - (lastToast[text] or 0) > 1.5 then
		lastToast[text] = os.clock()
		Hud.toast(text, Ui.ORANGE)
	end
end

function Hud.start()
	Cinema.onChange(function(isPlaying)
		gui.Enabled, backdrop.Enabled = not isPlaying, not isPlaying
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, not isPlaying)
	end)
	Abilities.onBlocked = onBlocked
	Data.onChange(refresh)
	Data.onChange(refreshXp)
	player:GetAttributeChangedSignal("XP"):Connect(refreshXp)
	player:GetAttributeChangedSignal("Shards"):Connect(refreshShards)
	player:GetAttributeChangedSignal("Combo"):Connect(refreshCombo)
	player:GetAttributeChangedSignal("Bonus"):Connect(refreshCombo)
	lastShards = Data.shards()
	refreshShards()
	Keybinds.onChange(refresh)
	refreshXp()
	RunService.PreRender:Connect(update)
	task.spawn(function()
		while true do
			updateObjective()
			updateBoss()
			task.wait(0.1)
		end
	end)
end

return Hud
