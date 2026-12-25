-- Level, health, energy, experience and Shards, on one plate.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Client = script.Parent.Parent
local Elements = require(ReplicatedStorage.Shared.Elements)
local Levels = require(ReplicatedStorage.Shared.Levels)
local Stats = require(ReplicatedStorage.Shared.Stats)
local Abilities = require(Client.Abilities)
local Data = require(Client.Data)
local Keybinds = require(Client.Keybinds)
local Ui = require(Client.Ui)

local LEFT, RIGHT = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right
local WEAK = 0.35 -- the share of health below which the bar turns red
local label, set = Ui.label, Ui.set

local player = Players.LocalPlayer

local Vitals = {}

local level, health, healthText, healthMost, plated, energy, energyText, energyGlow, xpBar, xpText, pointsText, shards, gained
local shownHealth, trailHealth, trailFrom = 1, 1, 0
local lastShards, gain, gainedAt = 0, 0, 0

function Vitals.build(gui)
	local plate = Ui.plate({ Name = "Vitals", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 24, 1, -22), Size = UDim2.fromOffset(440, 100) }, 20, gui)
	Vitals.frame = plate

	local badge = Ui.frame({ Name = "Level", Position = UDim2.fromOffset(12, 12), Size = UDim2.fromOffset(62, 70), BackgroundColor3 = Ui.RAISED }, plate)
	label({ Position = UDim2.fromOffset(0, 9), Size = UDim2.new(1, 0, 0, 12), TextSize = 12, TextColor3 = Ui.SOFT, Text = "LEVEL" }, badge)
	level = label({ Position = UDim2.fromOffset(0, 22), Size = UDim2.new(1, 0, 0, 40), Font = Ui.HEAVY, TextSize = 36 }, badge)

	local numbers = Ui.frame({ Position = UDim2.fromOffset(88, 8), Size = UDim2.fromOffset(200, 26), BackgroundTransparency = 1 }, plate)
	Ui.list(numbers, 6, { FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Bottom })
	healthText = label({ AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.new(0, 0, 1, 0), Font = Ui.HEAVY, TextSize = 25 }, numbers)
	healthMost = label({ AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.new(0, 0, 0, 20), LayoutOrder = 1, Font = Ui.TEXT, TextSize = 14, TextColor3 = Ui.SOFT }, numbers)
	-- While the stone of a heavy Rock hit makes them harder to hurt.
	plated = label({ AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.new(0, 0, 0, 20), LayoutOrder = 2, Font = Ui.HEAVY, TextSize = 13, TextColor3 = Elements.list.Rock.color, Text = "STONE PLATED", Visible = false }, numbers)

	health = Ui.slantedBar({ Position = UDim2.fromOffset(88, 36), Size = UDim2.fromOffset(334, 16) }, Color3.fromRGB(214, 220, 228), Color3.new(1, 1, 1), plate)
	for index = 1, 9 do -- tenths
		Ui.frame({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.1 * index, 0), Size = UDim2.new(0, 2, 1, 0), BackgroundColor3 = Ui.PANEL, ZIndex = 2 }, health.holder)
	end
	energy = Ui.slantedBar({ Position = UDim2.fromOffset(88, 59), Size = UDim2.fromOffset(256, 8) }, Color3.fromRGB(196, 204, 212), Color3.new(1, 1, 1), plate)
	energyText = label({ Position = UDim2.fromOffset(350, 54), Size = UDim2.fromOffset(72, 18), TextSize = 15, TextXAlignment = RIGHT }, plate)
	energyGlow = Ui.frame({ Size = UDim2.new(1, -4, 1, 0), BackgroundColor3 = Ui.RED, BackgroundTransparency = 1, ZIndex = 4 }, energy.holder)

	xpText = label({ Position = UDim2.fromOffset(88, 74), Size = UDim2.fromOffset(150, 14), Font = Ui.TEXT, TextSize = 13, TextColor3 = Ui.SOFT, TextXAlignment = LEFT }, plate)
	pointsText = label({ Position = UDim2.fromOffset(200, 74), Size = UDim2.fromOffset(212, 14), TextSize = 13, TextColor3 = Ui.GOLD, TextXAlignment = RIGHT }, plate)
	xpBar = Ui.frame({ AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, -21, 0, 3), BackgroundColor3 = Ui.RAISED }, plate)
	xpBar = Ui.frame({ Size = UDim2.fromScale(0, 1), BackgroundColor3 = Ui.GOLD }, xpBar)

	local purse = Ui.frame({ Name = "Shards", AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromOffset(424, 8), Size = UDim2.fromOffset(200, 24), BackgroundTransparency = 1 }, plate)
	Ui.list(purse, 7, { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Right, VerticalAlignment = Enum.VerticalAlignment.Center })
	gained = label({ AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.new(0, 0, 1, 0), TextSize = 15, TextColor3 = Ui.BLUE, TextTransparency = 1 }, purse)
	local spot = Ui.frame({ LayoutOrder = 1, Size = UDim2.fromOffset(18, 24), BackgroundTransparency = 1 }, purse)
	Ui.shard(spot, 11).Position = UDim2.fromScale(0.5, 0.5)
	shards = label({ AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.new(0, 0, 1, 0), LayoutOrder = 2, Font = Ui.HEAVY, TextSize = 18 }, purse)
end

function Vitals.refresh()
	local mine, xp = Data.level(), player:GetAttribute("XP") or 0
	local isMost = mine == Levels.MAX
	level.Text = tostring(mine)
	xpBar.Size = UDim2.fromScale(if isMost then 1 else math.clamp(xp / Levels.xpNeeded(mine), 0, 1), 1)
	xpText.Text = if isMost then "MAX LEVEL" else string.format("%s / %s XP", Ui.number(xp), Ui.number(Levels.xpNeeded(mine)))
	local left, key = Stats.left(mine, Data.points), Keybinds.label("Menu")
	pointsText.Text = if left > 0 then string.format("%d POINT%s TO SPEND%s", left, if left == 1 then "" else "S", if key ~= "" then "  [" .. key .. "]" else "") else ""
	energy.tint(Elements.of(Data.element).color)
	energyText.TextColor3 = Elements.of(Data.element).color
end

function Vitals.refreshShards()
	local now = Data.shards()
	shards.Text = Ui.number(now)
	if now > lastShards and Data.settings then -- gains close together are added up
		gain = (if os.clock() - gainedAt < 1.5 then gain else 0) + now - lastShards
		gainedAt = os.clock()
		gained.Text = "+" .. Ui.number(gain)
		gained.TextTransparency = 0
		TweenService:Create(gained, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, 1.2), { TextTransparency = 1 }):Play()
	end
	lastShards = now
end

function Vitals.shortOfEnergy()
	energyGlow.BackgroundTransparency = 0.1
	TweenService:Create(energyGlow, TweenInfo.new(0.5), { BackgroundTransparency = 1 }):Play()
end

-- Returns how badly hurt the player is, from 0 to 1.
function Vitals.update(dt, humanoid)
	set(plated, "Visible", (player:GetAttribute("Plated") or 0) > Workspace:GetServerTimeNow())
	local now = Abilities.energy()
	energy.show(math.round(now / Abilities.maxEnergy() * 250) / 250)
	set(energyText, "Text", tostring(math.floor(now)))
	if not humanoid then
		return 0
	end

	local share = math.clamp(humanoid.Health / humanoid.MaxHealth, 0, 1)
	shownHealth += (share - shownHealth) * math.min(dt * 14, 1)
	health.show(math.round(shownHealth * 400) / 400)
	-- What was just lost stays behind for a moment, then drains.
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
	health.tint(if share < WEAK then Ui.RED else Ui.WHITE)
	set(healthText, "Text", tostring(math.ceil(humanoid.Health)))
	set(healthText, "TextColor3", if share < WEAK then Ui.RED else Ui.WHITE)
	set(healthMost, "Text", string.format("/ %d", humanoid.MaxHealth))
	return if humanoid.Health > 0 then math.clamp(1 - share / WEAK, 0, 1) else 0
end

return Vitals
