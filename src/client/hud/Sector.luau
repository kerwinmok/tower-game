--[[
	Where the player is and what there is to do: the floor, how far its waves have come, and
	below them the Seal and the boss. The kills a floor asks for are split into three waves.
	A boss that is near gets a bar of its own at the top of the screen.
]]

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Client = script.Parent.Parent
local Bastion = require(ReplicatedStorage.Shared.Bastion)
local Floors = require(ReplicatedStorage.Shared.Floors)
local Levels = require(ReplicatedStorage.Shared.Levels)
local Data = require(Client.Data)
local Ui = require(Client.Ui)

local LEFT, RIGHT = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right
local WIDTH, WAVES = 340, 3
local BOSS_NEAR = 260
local ARRIVED = 46 -- studs from what the mark points to at which it goes away
local MIDDLE, OVAL = Vector2.new(0.5, 0.5), Vector2.new(0.4, 0.33) -- shares of the screen the mark stays within
local STAGES = { hunt = 0, seal = 1, boss = 2, clear = 3 }
local CITY, BASTION = Color3.fromRGB(214, 202, 190), Color3.fromRGB(150, 210, 255)
local label, set = Ui.label, Ui.set

local player = Players.LocalPlayer

local Sector = {}

local plate, line, strip, number, wave, place, objective, goal
local steps = {} -- the waves, then the Seal, then the boss
local bossFrame, bossName, bossLevel, bossBar, bossGuard, bossGuardBack
local mark, markText, markIcon, markAt
local hasArrived, lastWay = false, nil

function Sector.build(gui, column)
	plate, line = Ui.plate({ Name = "Sector", Size = UDim2.fromOffset(WIDTH, 78) }, 18, column)
	strip = Ui.frame({ Size = UDim2.new(0, 4, 1, 0) }, plate)
	number = label({ Position = UDim2.fromOffset(18, 9), Size = UDim2.fromOffset(150, 16), TextSize = 14, TextColor3 = Ui.SOFT, TextXAlignment = LEFT }, plate)
	wave = label({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 9), Size = UDim2.fromOffset(150, 16), TextSize = 14, TextXAlignment = RIGHT }, plate)
	place = label({ Position = UDim2.fromOffset(18, 27), Size = UDim2.new(1, -30, 0, 24), Font = Ui.HEAD, TextSize = 18, TextXAlignment = LEFT }, plate)
	local x = 18
	for index = 1, WAVES + 2 do
		local wide = if index <= WAVES then 70 else 32
		local back = Ui.frame({ Position = UDim2.fromOffset(x, 60), Size = UDim2.fromOffset(wide, 5), BackgroundColor3 = Ui.GREY }, plate)
		steps[index] = { back = back, fill = Ui.frame({ Size = UDim2.fromScale(0, 1) }, back) }
		x += wide + 5
	end
	local function line2(order, size, color)
		return label({ LayoutOrder = order, Size = UDim2.fromOffset(WIDTH, 0), AutomaticSize = Enum.AutomaticSize.Y, TextSize = size, TextColor3 = color, TextWrapped = true, TextXAlignment = LEFT, TextStrokeTransparency = 0.5 }, column)
	end
	plate.LayoutOrder = 1
	objective, goal = line2(2, 15, Ui.WHITE), line2(3, 14, Ui.GOLD)

	mark = Ui.frame({ Name = "WayMark", AnchorPoint = Vector2.new(0.5, 0.3), Size = UDim2.fromOffset(90, 54), BackgroundTransparency = 1, Visible = false }, gui)
	markIcon = Ui.frame({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 16), Size = UDim2.fromOffset(15, 15), Rotation = 45, BackgroundTransparency = 0.1 }, mark)
	Ui.stroke(markIcon, Ui.PANEL)
	markText = label({ Position = UDim2.fromOffset(0, 32), Size = UDim2.new(1, 0, 0, 18), Font = Ui.HEAVY, TextSize = 15, TextStrokeTransparency = 0.4 }, mark)

	bossFrame = Ui.frame({ Name = "Boss", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 70), Size = UDim2.fromOffset(600, 46), BackgroundTransparency = 1, Visible = false }, gui)
	bossName = label({ Size = UDim2.new(1, -80, 0, 22), Font = Ui.HEAD, TextSize = 16, TextXAlignment = LEFT, TextStrokeTransparency = 0.5 }, bossFrame)
	bossLevel = label({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.fromOffset(80, 22), Font = Ui.HEAVY, TextSize = 16, TextColor3 = Ui.SOFT, TextXAlignment = RIGHT, TextStrokeTransparency = 0.5 }, bossFrame)
	local function bar(y, height, color)
		local back = Ui.frame({ Position = UDim2.fromOffset(0, y), Size = UDim2.new(1, 0, 0, height), BackgroundColor3 = Ui.PANEL, BackgroundTransparency = 0.15 }, bossFrame)
		Ui.stroke(back, Ui.GREY)
		return Ui.frame({ Size = UDim2.fromScale(1, 1), BackgroundColor3 = color }, back), back
	end
	bossGuard, bossGuardBack = bar(25, 5, Color3.fromRGB(255, 190, 90))
	bossBar = bar(33, 11, Ui.RED)
	for index = 1, 3 do -- quarters
		Ui.frame({ Position = UDim2.fromScale(0.25 * index, 0), Size = UDim2.new(0, 2, 1, 0), BackgroundColor3 = Ui.PANEL, ZIndex = 2 }, bossBar.Parent)
	end
end

function Sector.arrange(isTouch, top)
	for _, text in { objective, goal } do
		text.TextXAlignment = if isTouch then Enum.TextXAlignment.Center else LEFT
	end
	bossFrame.Position = UDim2.new(0.5, 0, 0, top + (if isTouch then 118 else 0))
end

local function showPlate(color, title, name, isFloor)
	set(strip, "BackgroundColor3", color)
	line(color:Lerp(Ui.GREY, 0.6))
	set(number, "Text", title)
	set(place, "Text", string.upper(name))
	set(plate, "Size", UDim2.fromOffset(WIDTH, if isFloor then 78 else 60))
	for _, step in steps do
		set(step.back, "Visible", isFloor)
	end
end

-- The first kill that counts for a section, out of all that a floor asks for.
local function firstOf(section, needed)
	return math.ceil((section - 1) * needed / SECTIONS)
end

local function updateMark(way, color)
	if way ~= lastWay then
		lastWay, hasArrived = way, false
	end
	local away = if way then (way - Workspace.CurrentCamera.CFrame.Position).Magnitude else 0
	hasArrived = hasArrived or away < ARRIVED
	set(mark, "Visible", way ~= nil and not hasArrived)
	if mark.Visible then
		markAt = way + Vector3.yAxis * 10
		set(markIcon, "BackgroundColor3", color)
		set(markText, "Text", string.format("%d m", away * 0.28 // 5 * 5))
	end
end

-- Moves the mark every frame. What is out of sight is shown on an oval around the crosshair,
-- on the side to turn to.
function Sector.step()
	if not mark.Visible or not markAt then
		return
	end
	local camera = Workspace.CurrentCamera
	local spot = camera:WorldToViewportPoint(markAt)
	local off = Vector2.new(spot.X, spot.Y) / camera.ViewportSize - MIDDLE
	local isBehind = spot.Z < 0
	if isBehind then
		off = -off
	end
	local out = (off / OVAL).Magnitude
	if out > 1 or (isBehind and out > 0) then
		off /= out
	end
	mark.Position = UDim2.fromScale(MIDDLE.X + off.X, MIDDLE.Y + off.Y)
end

local function updateFloor(area, info)
	local folder = Workspace.Map:FindFirstChild("Floor" .. area)
	local stage = folder and folder:GetAttribute("Stage") or "hunt"
	local kills, needed = folder and folder:GetAttribute("Kills") or 0, folder and folder:GetAttribute("Needed") or 1
	local reached, share = STAGES[stage] or 0, math.clamp(kills / needed, 0, 1)
	showPlate(info.glow, "FLOOR " .. area, info.name, true)
	for index, step in steps do
		local fill = if index <= WAVES then (if reached > 0 then 1 else math.clamp(share * WAVES - index + 1, 0, 1)) elseif reached > index - WAVES then 1 else 0
		local isNow = index > WAVES and reached == index - WAVES
		set(step.fill, "Size", UDim2.fromScale(fill, 1))
		set(step.fill, "BackgroundColor3", info.glow)
		set(step.back, "BackgroundColor3", if isNow then Ui.GOLD else Ui.GREY)
	end
	set(wave, "Text", if stage == "hunt" then string.format("WAVE %d / %d", math.min(share * WAVES // 1 + 1, WAVES), WAVES) elseif stage == "seal" then "THE SEAL" elseif stage == "boss" then "BOSS" else "CLEARED")
	set(wave, "TextColor3", if stage == "hunt" then info.glow else Ui.GOLD)
	set(objective, "Text", if stage == "hunt" then string.format("Beat enemies to weaken the Seal  %d / %d", kills, needed)
		elseif stage == "boss" then "Beat the boss"
		elseif stage == "clear" then "Take the golden doorway"
		elseif Data.wallPower() > Levels.power(info.sealLevel) * 0.95 then "Break the glowing Seal at the far wall"
		else "The Seal is tough. Use heavy attacks, or come back stronger")
	local wanted, most = folder and folder:GetAttribute("Goal"), folder and folder:GetAttribute("GoalNeeded")
	local done = player:GetAttribute("Goal") or 0
	set(goal, "Text", if not wanted then "" elseif done >= most then "Bonus done" else string.format("Bonus: %s  %d / %d", wanted, done, most))
end

local function updateBoss()
	local best
	for _, model in CollectionService:GetTagged("Mob") do
		local root = model:GetAttribute("Boss") and model:FindFirstChild("HumanoidRootPart")
		if root and (root.Position - Workspace.CurrentCamera.CFrame.Position).Magnitude < BOSS_NEAR then
			best = model
		end
	end
	local humanoid = best and best:FindFirstChildOfClass("Humanoid")
	set(bossFrame, "Visible", humanoid ~= nil and humanoid.Health > 0)
	if bossFrame.Visible then
		local guard = best:GetAttribute("Plates") or best:GetAttribute("Shield")
		set(bossName, "Text", string.upper(best:GetAttribute("Title")))
		set(bossLevel, "Text", "LV " .. best:GetAttribute("Level"))
		set(bossBar, "Size", UDim2.fromScale(humanoid.Health / humanoid.MaxHealth, 1))
		set(bossGuardBack, "Visible", guard ~= nil and guard > 0)
		set(bossGuard, "Size", UDim2.fromScale(math.clamp(guard or 0, 0, 1), 1))
	end
end

function Sector.update()
	local area = player:GetAttribute("Area") or 0
	local info = Floors.list[area]
	if info then
		updateFloor(area, info)
	else
		local isSafe = Bastion.contains(Workspace.CurrentCamera.CFrame.Position)
		showPlate(if isSafe then BASTION else CITY, if isSafe then "SAFE GROUND" else "OPEN DISTRICT", if isSafe then "The Bastion" else "The City", false)
		set(wave, "Text", "")
		updateMark(nil)
		set(objective, "Text", if isSafe then "Get ready, then walk up to the gate of the Spire" else "Smash and fight for Shards, then enter the Spire")
		set(goal, "Text", "")
	end
	updateBoss()
end

return Sector
