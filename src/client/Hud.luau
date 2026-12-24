--[[
	Everything on screen while playing: health, energy, abilities, the objective,
	the boss bar and messages. Labels are only touched when they change.
]]

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Catalog = require(ReplicatedStorage.Shared.Catalog)
local Floors = require(ReplicatedStorage.Shared.Floors)
local Levels = require(ReplicatedStorage.Shared.Levels)
local Skills = require(ReplicatedStorage.Shared.Skills)
local Stats = require(ReplicatedStorage.Shared.Stats)
local Abilities = require(script.Parent.Abilities)
local Crosshair = require(script.Parent.Crosshair)
local Dash = require(script.Parent.Dash)
local Data = require(script.Parent.Data)
local Keybinds = require(script.Parent.Keybinds)
local Ui = require(script.Parent.Ui)
local create = require(script.Parent.Create)

local label, rounded, set = Ui.label, Ui.rounded, Ui.set
local TILE = 72

-- name is the action it is bound to.
local TILES = {
	{ name = "Attack", title = "Punch" },
	{ name = "Dash", title = "Dash" },
	{ name = "Run", title = "Blitz Run", unlock = "Run" },
	{ name = "Skill1", title = "Meteor Slam", skill = "Slam", unlock = "Slam" },
	{ name = "Skill2", title = "Thousand Cuts", skill = "ThousandCuts", unlock = "ThousandCuts" },
	{ name = "Ultimate", title = "World Ender", skill = "WorldEnder", unlock = "WorldEnder" },
}

local player = Players.LocalPlayer

local Hud = { buttons = {} }

local gui
local tiles, weapons = {}, {}
local level, health, healthText, energy, energyText, energyBack, xpBar, xpText, pointsText
local shards, gained, combo, comboBonus, goal
local place, objective, bossFrame, bossName, bossBar, saveText
local banner, bannerSub, toasts
local hurtEdges, hurtAmount = {}, 0
local lastToast = {}
local shownHealth = 1
local lastShards, gain, gainedAt = 0, 0, 0
local offered = {} -- things in the shop the player has been told about

-- Building ----------------------------------------------------------------------

local function buildTile(info, index, parent)
	local isUltimate = info.skill ~= nil and Skills[info.skill].charge ~= nil
	local color = if isUltimate then Ui.GOLD else Ui.BLUE
	local button = Ui.button({
		Name = info.name, LayoutOrder = index, Size = UDim2.fromOffset(TILE, TILE),
		BackgroundColor3 = Ui.DARK, BackgroundTransparency = 0.25, AutoButtonColor = false, ClipsDescendants = true,
	}, parent)
	local stroke = Ui.stroke(button, color)
	local fill = Ui.frame({
		AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.fromScale(1, 0),
		BackgroundColor3 = color, BackgroundTransparency = 0.72,
	}, button)
	rounded(fill, 8)
	tiles[info.name] = {
		info = info, color = color, isUltimate = isUltimate, button = button, stroke = stroke, fill = fill,
		key = label({ Position = UDim2.fromOffset(6, 4), Size = UDim2.new(1, -12, 0, 16), Font = Enum.Font.GothamBlack, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left }, button),
		cost = label({ Position = UDim2.fromOffset(6, 4), Size = UDim2.new(1, -12, 0, 16), TextSize = 12, TextColor3 = Ui.BLUE, TextXAlignment = Enum.TextXAlignment.Right }, button),
		big = label({ Position = UDim2.fromOffset(0, 18), Size = UDim2.new(1, 0, 0, 30), Font = Enum.Font.GothamBlack, TextSize = 22 }, button),
		title = label({ Position = UDim2.new(0, 2, 1, -24), Size = UDim2.new(1, -4, 0, 22), TextSize = 10, TextColor3 = Ui.SOFT, TextWrapped = true, Text = info.title }, button),
	}
	Hud.buttons[info.name] = button
end

local function buildWeapon(name, index, parent)
	local button = Ui.button({
		Name = name, LayoutOrder = index, Size = UDim2.fromOffset(112, 30), BackgroundColor3 = Ui.DARK, BackgroundTransparency = 0.25, AutoButtonColor = false, TextSize = 13,
	}, parent)
	weapons[name] = { button = button, stroke = Ui.stroke(button, Ui.GREY) }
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
	local panel = rounded(Ui.frame({
		Name = "Vitals", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 22, 1, -22), Size = UDim2.fromOffset(400, 92),
		BackgroundColor3 = Ui.DARK, BackgroundTransparency = 0.28,
	}, gui), 14)
	local badge = rounded(Ui.frame({ Position = UDim2.fromOffset(12, 12), Size = UDim2.fromOffset(68, 68), BackgroundColor3 = Ui.PANEL }, panel), 34)
	Ui.stroke(badge, Ui.GOLD)
	label({ Position = UDim2.fromOffset(0, 11), Size = UDim2.new(1, 0, 0, 12), TextSize = 10, TextColor3 = Ui.SOFT, Text = "LEVEL" }, badge)
	level = label({ Position = UDim2.fromOffset(0, 20), Size = UDim2.new(1, 0, 0, 34), Font = Enum.Font.GothamBlack, TextSize = 28, TextColor3 = Ui.GOLD }, badge)

	health = Ui.bar({ Position = UDim2.fromOffset(94, 13), Size = UDim2.new(1, -108, 0, 22) }, Ui.RED, panel)
	healthText = label({ Size = UDim2.fromScale(1, 1), TextSize = 13, ZIndex = 3, TextStrokeTransparency = 0.7 }, health.Parent)
	energy = Ui.bar({ Position = UDim2.fromOffset(94, 41), Size = UDim2.new(1, -108, 0, 16) }, Ui.BLUE, panel)
	energyBack = energy.Parent
	energyText = label({ Size = UDim2.fromScale(1, 1), TextSize = 11, ZIndex = 3, TextStrokeTransparency = 0.7 }, energyBack)
	xpBar = Ui.bar({ Position = UDim2.fromOffset(94, 63), Size = UDim2.new(1, -108, 0, 6) }, Ui.GOLD, panel)
	xpText = label({ Position = UDim2.fromOffset(94, 71), Size = UDim2.new(1, -108, 0, 13), TextSize = 11, TextColor3 = Ui.SOFT, TextXAlignment = Enum.TextXAlignment.Left }, panel)
	pointsText = label({ Position = UDim2.fromOffset(94, 71), Size = UDim2.new(1, -108, 0, 13), TextSize = 11, TextColor3 = Ui.GOLD, TextXAlignment = Enum.TextXAlignment.Right }, panel)
end

-- Shards above the health bar, and the combo to the right of the aim point.
local function buildEarnings()
	local pill = rounded(Ui.frame({
		Name = "Shards", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 22, 1, -122), Size = UDim2.fromOffset(150, 34),
		BackgroundColor3 = Ui.DARK, BackgroundTransparency = 0.28,
	}, gui), 10)
	Ui.shard(pill, 12)
	shards = label({ Position = UDim2.fromOffset(38, 0), Size = UDim2.new(1, -50, 1, 0), TextSize = 17, TextXAlignment = Enum.TextXAlignment.Left }, pill)
	gained = label({ Position = UDim2.new(1, 10, 0, 0), Size = UDim2.fromOffset(120, 34), TextSize = 15, TextColor3 = Ui.BLUE, TextXAlignment = Enum.TextXAlignment.Left, TextStrokeTransparency = 0.6 }, pill)
	combo = label({ AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0.5, 230, 0.5, -20), Size = UDim2.fromOffset(200, 32), Font = Enum.Font.GothamBlack, TextSize = 26, TextXAlignment = Enum.TextXAlignment.Left, TextStrokeTransparency = 0.6 }, gui)
	comboBonus = label({ AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0.5, 230, 0.5, 6), Size = UDim2.fromOffset(200, 18), TextSize = 14, TextColor3 = Ui.GOLD, TextXAlignment = Enum.TextXAlignment.Left, TextStrokeTransparency = 0.6 }, gui)
end

local function buildAbilities()
	local corner = Ui.frame({
		Name = "Abilities", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -22, 1, -22), Size = UDim2.fromOffset(560, 112), BackgroundTransparency = 1,
	}, gui)
	local row = Ui.frame({ AnchorPoint = Vector2.new(1, 1), Position = UDim2.fromScale(1, 1), Size = UDim2.new(1, 0, 0, TILE), BackgroundTransparency = 1 }, corner)
	Ui.list(row, 8, { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Right, VerticalAlignment = Enum.VerticalAlignment.Bottom })
	for index, info in TILES do
		buildTile(info, index, row)
	end
	local weaponRow = Ui.frame({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(1, 0, 0, 30), BackgroundTransparency = 1 }, corner)
	Ui.list(weaponRow, 8, { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Right })
	for index, name in { "Fists", "Katana" } do
		buildWeapon(name, index, weaponRow)
	end
	-- Phones keep the jump button in this corner.
	local function moveForTouch()
		local isTouch = UserInputService.PreferredInput == Enum.PreferredInput.Touch
		corner.Position = UDim2.new(1, -22, 1, if isTouch then -190 else -22)
	end
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(moveForTouch)
	moveForTouch()
end

function Hud.build()
	gui = Ui.screen("Hud", 5)
	for index = 0, 3 do -- red edges when hurt
		local isSide = index % 2 == 1
		local edge = Ui.frame({
			AnchorPoint = Vector2.new(if index == 1 then 1 else 0, if index == 2 then 1 else 0),
			Position = UDim2.fromScale(if index == 1 then 1 else 0, if index == 2 then 1 else 0),
			Size = if isSide then UDim2.fromScale(0.16, 1) else UDim2.fromScale(1, 0.2),
			BackgroundColor3 = Color3.fromRGB(200, 20, 20), BackgroundTransparency = 1,
		}, gui)
		create("UIGradient", { Rotation = 90 + index * 90, Transparency = NumberSequence.new(0, 1) }, edge)
		table.insert(hurtEdges, edge)
	end
	Crosshair.build(gui)
	buildVitals()
	buildEarnings()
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
end

-- Updating ------------------------------------------------------------------------

-- Everything that depends on keys, level, stats or purchases, and nothing else.
local function refresh()
	local mine = Data.level()
	for name, tile in tiles do
		local info = tile.info
		tile.isLocked = info.unlock ~= nil and not Data.has(info.unlock)
		tile.key.Text = Keybinds.label(name)
		local cost = if name == "Dash" then Dash.cost()
			elseif info.skill then Skills[info.skill].energy
			else 0
		tile.costOf = cost
		tile.cost.Text = if cost > 0 and not tile.isLocked then tostring(math.round(cost)) else ""
		tile.title.TextTransparency = if tile.isLocked then 0.5 else 0
		tile.title.Text = if info.unlock then Catalog.nameOf(Data.owned, info.unlock) else info.title
	end
	tiles.Dash.title.Text = Catalog.nameOf(Data.owned, Data.dash)
	for name, weapon in weapons do
		local isLocked = not Data.has(name)
		local key = Keybinds.label(name)
		weapon.button.Text = if isLocked then name .. "  SHOP" else (if key ~= "" then key .. "  " else "") .. name
		weapon.button.TextTransparency = if isLocked then 0.5 else 0
	end
	local key = Keybinds.label("Menu")
	Hud.buttons.Menu.Text = if key ~= "" then "MENU  " .. key else "MENU"
	level.Text = tostring(mine)
	local left = Stats.left(mine, Data.points)
	pointsText.Text = if left > 0 then left .. " points to spend" else ""
	saveText.Text = if Data.saving == "off" then "Your progress could not be loaded, so it is not being saved."
		elseif Data.saving == "temporary" and RunService:IsStudio() then "Test session: progress resets when you stop.\n[ and ] change your test player."
		else ""
end

local function refreshXp()
	local mine, xp = Data.level(), player:GetAttribute("XP") or 0
	local isMost = mine == Levels.MAX
	xpBar.Size = UDim2.fromScale(if isMost then 1 else math.clamp(xp / Levels.xpNeeded(mine), 0, 1), 1)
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

-- progress runs from 0 (just used) to 1 (ready).
local function showTile(name, progress, seconds)
	local tile = tiles[name]
	local isReady = progress >= 1 and not tile.isLocked
	local isShort = isReady and Abilities.energy() < tile.costOf
	set(tile.fill, "Size", UDim2.fromScale(1, if tile.isLocked or isReady then 0 else math.round(progress * 60) / 60))
	set(tile.stroke, "Color", if not isReady then Ui.GREY elseif isShort then Ui.ORANGE else tile.color)
	set(tile.big, "Text", if tile.isLocked then "SHOP"
		elseif seconds > 0 then (if seconds >= 1 then tostring(math.ceil(seconds)) else string.format("%.1f", seconds))
		else "")
	set(tile.big, "TextTransparency", if tile.isLocked then 0.4 else 0)
	if not tile.isUltimate then
		set(tile.big, "TextSize", if tile.isLocked then 16 else 22)
	end
end

local function showUltimate(name, skill)
	local info = Skills[skill]
	local progress, seconds = Abilities.readiness(skill)
	local charge = math.floor(Abilities.charge() / info.charge * 100)
	showTile(name, math.min(progress, charge / 100), seconds)
	local tile = tiles[name]
	if not tile.isLocked and seconds <= 0 then
		set(tile.big, "Text", if charge >= 100 then "READY" else charge .. "%")
	end
	set(tile.big, "TextSize", if tile.isLocked or (charge >= 100 and seconds <= 0) then 16 else 22)
end

local function update(dt)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local held = character and character:GetAttribute("Weapon") or "Fists"
	local isKatana = held == "Katana"

	Crosshair.update(isKatana)
	set(tiles.Attack.title, "Text", if isKatana then "Slash" else "Punch / hold: heavy")
	showTile("Attack", if isKatana then Abilities.readiness("Slash") else 1, 0)
	local ready, seconds = Abilities.readiness("Dash " .. Data.dash)
	if ready < 1 and Dash.current().charges == 2 then
		ready, seconds = Abilities.readiness("Dash " .. Data.dash .. " 2")
	end
	showTile("Dash", ready, seconds)
	showTile("Run", 1, 0)
	set(tiles.Run.fill, "Size", UDim2.fromScale(1, if character and character:GetAttribute("Running") then 1 else 0))
	showTile("Skill1", Abilities.readiness("Slam"))
	showUltimate("Skill2", "ThousandCuts")
	showUltimate("Ultimate", "WorldEnder")
	for name, weapon in weapons do
		set(weapon.stroke, "Color", if name == held then Ui.BLUE else Ui.GREY)
	end

	local most = Abilities.maxEnergy()
	local now = Abilities.energy()
	set(energy, "Size", UDim2.fromScale(math.round(now / most * 250) / 250, 1))
	set(energyText, "Text", string.format("%d / %d", now, most))

	if humanoid then
		local share = math.clamp(humanoid.Health / humanoid.MaxHealth, 0, 1)
		shownHealth += (share - shownHealth) * math.min(dt * 14, 1)
		set(health, "Size", UDim2.fromScale(math.round(shownHealth * 300) / 300, 1))
		set(healthText, "Text", string.format("%d / %d", math.ceil(humanoid.Health), humanoid.MaxHealth))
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

-- A big message in the middle of the screen.
function Hud.banner(title, subtitle, color)
	banner.Text, bannerSub.Text = title, subtitle or ""
	banner.TextColor3 = color or Ui.WHITE
	banner.TextSize = 70
	banner.TextTransparency, bannerSub.TextTransparency = 0, 0
	TweenService:Create(banner, TweenInfo.new(0.25, Enum.EasingStyle.Back), { TextSize = 46 }):Play()
	local fade = TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, 2)
	TweenService:Create(banner, fade, { TextTransparency = 1 }):Play()
	TweenService:Create(bannerSub, fade, { TextTransparency = 1 }):Play()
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
		Hud.banner(string.upper(item.name), item.about, Ui.BLUE)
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
		energyBack.BackgroundColor3 = Ui.RED
		TweenService:Create(energyBack, TweenInfo.new(0.5), { BackgroundColor3 = Color3.fromRGB(38, 42, 56) }):Play()
	end
	if text and os.clock() - (lastToast[text] or 0) > 1.5 then
		lastToast[text] = os.clock()
		Hud.toast(text, Ui.ORANGE)
	end
end

function Hud.start()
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
