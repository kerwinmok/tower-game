--[[
	The aim point: what it is on, how hard that is to break, a mark whenever one of your
	hits lands, and below it the chain that makes your next ability stronger.

	Around it is something for the weapon that is held, picked by its reticle in
	shared/Loadout: a line that leans the way the next cut goes, six pips that say which
	rings are home, or brackets that close as the bow is drawn.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local Elements = require(ReplicatedStorage.Shared.Elements)
local Loadout = require(ReplicatedStorage.Shared.Loadout)
local RingPool = require(ReplicatedStorage.Shared.RingPool)
local Skills = require(ReplicatedStorage.Shared.Skills)
local Toughness = require(ReplicatedStorage.Shared.Toughness)
local Weapons = require(ReplicatedStorage.Shared.Weapons)
local Abilities = require(script.Parent.Abilities)
local Blade = require(script.Parent.Blade)
local Bow = require(script.Parent.Bow)
local Combo = require(script.Parent.Combo)
local Data = require(script.Parent.Data)
local Frames = require(script.Parent.Frames)
local Keybinds = require(script.Parent.Keybinds)
local Rings = require(script.Parent.Rings)
local Sfx = require(script.Parent.Sfx)
local Slash = require(script.Parent.Slash)
local Ui = require(script.Parent.Ui)
local View = require(script.Parent.View)
local create = require(script.Parent.Create)

local LOOK_EVERY = 1 / 30
local RING_RANGE = 200

local Crosshair = {}

local home, dot
local reticles = {} -- [name] = { frame, show }
local ticks = {}
local nextLook = 0
local marks = 0
local pips, cue = {}, nil -- one for each hit in the chain, and the key to press when it is full
local hint, hints = nil, 0 -- why an attack was not the one that was asked for
local shownHits = 0

-- For each kind: builds it in a frame, and returns what keeps it up to date. That one may
-- also return the colour of the aim point.
local builders = {}

function builders.Dot()
	return function()
		local _, _, hit = View.aim(Weapons.Fists.range + 1)
		return Crosshair.colorOf(hit)
	end
end

-- A line that leans the way the next slash will cut. The World Cutting Slash has a second,
-- far wider one, that grows back out as it recharges.
function builders.Blade(frame)
	local blade = Ui.frame({ AnchorPoint = Ui.CENTRE, Size = UDim2.fromOffset(34, 2), BackgroundColor3 = Ui.WHITE }, frame)
	local sides = {}
	for index, side in { -1, 1 } do
		sides[index] = Ui.frame({ AnchorPoint = Vector2.new(if side < 0 then 1 else 0, 0.5), Position = UDim2.new(0.5, side * 34, 0.5, 0), BackgroundColor3 = Ui.WHITE }, blade)
	end
	function Slash.onNotReady(reason)
		if reason == "energy" then
			Crosshair.hint("World Cut needs " .. Skills.WorldCut.energy .. " energy")
		else
			local _, seconds = Abilities.readiness("WorldCut")
			Crosshair.hint(string.format("World Cut in %.1fs", seconds))
		end
	end
	return function()
		local _, _, hit = View.aim(Config.Slash.Range)
		local element, isWorld = Elements.of(Data.element), Slash.isWorld()
		local isTarget = Slash.cuttable(hit) ~= nil
		Ui.set(blade, "Rotation", Slash.side * Config.Slash.Roll)
		Ui.set(blade, "BackgroundTransparency", if Abilities.readiness("Slash") < 1 then 0.8 elseif isTarget then 0 else 0.5)
		Ui.set(blade, "Size", UDim2.fromOffset(if isTarget then 54 else 34, 2))
		local progress, isReady = Abilities.readiness("WorldCut"), isWorld and Slash.problem() == nil
		for _, wing in sides do
			Ui.set(wing, "Visible", isWorld)
			Ui.set(wing, "Size", UDim2.fromOffset(math.round(38 * progress), if isReady then 3 else 2))
			Ui.set(wing, "BackgroundColor3", if isReady then element.color elseif progress >= 1 then Ui.ORANGE else Ui.SOFT)
			Ui.set(wing, "BackgroundTransparency", if isReady then 0 else 0.4)
		end
		return if isTarget then element.color elseif isWorld then nil else Crosshair.colorOf(hit and hit.Distance < Config.Slash.MobRange and hit)
	end
end

-- The longsword: a line that leans the way the next cut goes, and gets longer while the
-- lunge is held back.
function builders.Longsword(frame)
	local line = Ui.frame({ AnchorPoint = Ui.CENTRE, Size = UDim2.fromOffset(40, 2), BackgroundColor3 = Ui.WHITE }, frame)
	local ends = {}
	for index = 0, 1 do
		ends[index] = Ui.frame({ AnchorPoint = Ui.CENTRE, Position = UDim2.fromScale(index, 0.5), Size = UDim2.fromOffset(3, 10), BackgroundColor3 = Ui.WHITE }, line)
	end
	return function()
		local charge = Blade.striker:charged()
		local color = Elements.of(Data.element).color
		Ui.set(line, "Rotation", if charge then 0 else -Weapons.RingBlade.combo[Blade.striker:upcoming()].cut)
		Ui.set(line, "Size", UDim2.fromOffset(math.round(40 + 44 * (charge or 0)), if charge then 3 else 2))
		Ui.set(line, "BackgroundColor3", if charge and charge >= 1 then color else Ui.WHITE)
		Ui.set(line, "BackgroundTransparency", if charge then 0.1 else 0.45)
		for _, mark in ends do
			Ui.set(mark, "BackgroundColor3", color)
		end
		local _, _, hit = View.aim(Weapons.RingBlade.combo[1].reach + 1)
		return Crosshair.colorOf(hit)
	end
end

-- Three on each side, for the hand each ring lives on. They fill as the ring flies home,
-- and close in while all of them are held back for one throw.
function builders.Rings(frame)
	local shown = {}
	for ring = 1, RingPool.COUNT do
		local side, place = RingPool.sideOf(ring), (ring - 1) % 3 - 1
		local angle = math.rad(place * 27)
		local back = Ui.frame({
			Name = "Ring" .. ring, AnchorPoint = Ui.CENTRE, Position = UDim2.fromOffset(side * math.cos(angle) * 35, math.sin(angle) * 35),
			Size = UDim2.fromOffset(5, 14), Rotation = side * math.deg(angle), BackgroundColor3 = Ui.DARK, BackgroundTransparency = 0.35,
		}, frame)
		Ui.rounded(back, 3)
		Ui.stroke(back, Color3.new(0, 0, 0), 1).Transparency = 0.5
		local fill = Ui.rounded(Ui.frame({ AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.fromScale(1, 1), BackgroundColor3 = Ui.WHITE }, back), 3)
		shown[ring] = { back = back, fill = fill, scale = create("UIScale", {}, back), isHome = true }
	end
	function Rings.onEmpty() -- nothing to throw
		for _, pip in shown do
			pip.back.BackgroundColor3 = Ui.RED
			TweenService:Create(pip.back, TweenInfo.new(0.35), { BackgroundColor3 = Ui.DARK }):Play()
		end
	end
	local squeeze = create("UIScale", {}, frame)
	return function()
		local now, element = os.clock(), Elements.of(Data.element)
		local charge = Rings.striker:charged()
		local color = if charge and charge >= 1 then element.accent else element.color
		Ui.set(squeeze, "Scale", if not charge then 1 elseif charge >= 1 then 0.78 else 1 - 0.3 * charge)
		for ring, pip in shown do
			local progress = Rings.pool:progress(ring, now)
			Ui.set(pip.fill, "Size", UDim2.fromScale(1, math.round(progress * 14) / 14))
			Ui.set(pip.fill, "BackgroundColor3", if progress >= 1 then color else Ui.SOFT)
			Ui.set(pip.fill, "BackgroundTransparency", if progress >= 1 then 0 else 0.4)
			if progress >= 1 and not pip.isHome then -- it is back
				pip.scale.Scale = 1.6
				TweenService:Create(pip.scale, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
			end
			pip.isHome = progress >= 1
		end
		local _, _, hit = View.aim(RING_RANGE)
		return Crosshair.colorOf(hit)
	end
end

-- Two brackets that close and fill as the bow is drawn, and lock with a pop when it is full.
function builders.Bow(frame)
	local wide, tight = 34, 17
	local sides = {}
	for index, side in { -1, 1 } do
		local arm = Ui.frame({ AnchorPoint = Ui.CENTRE, Size = UDim2.fromOffset(3, 26), BackgroundColor3 = Ui.DARK, BackgroundTransparency = 0.35 }, frame)
		Ui.stroke(arm, Color3.new(0, 0, 0), 1).Transparency = 0.5
		local fill = Ui.frame({ AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.fromScale(1, 0), BackgroundColor3 = Ui.WHITE }, arm)
		local feet = {}
		for place, y in { 0, 1 } do
			feet[place] = Ui.frame({ AnchorPoint = Vector2.new(if side < 0 then 0 else 1, 0.5), Position = UDim2.fromScale(if side < 0 then 0 else 1, y), Size = UDim2.fromOffset(8, 3), BackgroundColor3 = Ui.WHITE }, arm)
		end
		sides[index] = { side = side, arm = arm, fill = fill, feet = feet }
	end
	local scale = create("UIScale", {}, frame)
	local wasReady = false
	return function()
		local charge, isReady = Bow.drawn()
		local element = Elements.of(Data.element)
		local color = if isReady then element.accent elseif charge then element.color else Ui.WHITE
		local gap = wide - (wide - tight) * (1 - (1 - (charge or 0)) ^ 2)
		for _, shown in sides do
			Ui.set(shown.arm, "Position", UDim2.fromOffset(shown.side * gap, 0))
			Ui.set(shown.fill, "Size", UDim2.fromScale(1, charge or 0))
			Ui.set(shown.fill, "BackgroundColor3", color)
			for _, foot in shown.feet do
				Ui.set(foot, "BackgroundColor3", color)
				Ui.set(foot, "BackgroundTransparency", if charge then 0 else 0.35)
			end
		end
		if isReady and not wasReady then
			scale.Scale = 1.45
			TweenService:Create(scale, TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		end
		wasReady = isReady
		return if charge then color else Ui.WHITE
	end
end

function Crosshair.build(gui)
	home = Ui.frame({ AnchorPoint = Ui.CENTRE, Position = UDim2.fromScale(0.5, 0.5), BackgroundTransparency = 1 }, gui)
	dot = Ui.rounded(Ui.frame({ AnchorPoint = Ui.CENTRE, Size = UDim2.fromOffset(5, 5), BackgroundColor3 = Ui.WHITE }, home), 9)
	Ui.stroke(dot, Color3.new(0, 0, 0), 1).Transparency = 0.6
	for name, build in builders do
		local frame = Ui.frame({ Name = name, BackgroundTransparency = 1, Visible = false }, home)
		reticles[name] = { frame = frame, show = build(frame) }
	end
	for index = 1, 4 do -- the hit mark: four short lines in an X
		ticks[index] = Ui.frame({ AnchorPoint = Ui.CENTRE, Size = UDim2.fromOffset(11, 2.5), Rotation = 45 + index * 90, BackgroundColor3 = Ui.WHITE, Visible = false }, home)
	end
	for index = 1, Weapons.Chain.most do
		local spot = Ui.frame({ AnchorPoint = Ui.CENTRE, Position = UDim2.fromOffset((index - (Weapons.Chain.most + 1) / 2) * 19, 38), Size = UDim2.fromOffset(16, 16), BackgroundTransparency = 1, Visible = false }, home)
		local plate = Ui.diamond({ BackgroundColor3 = Ui.DARK, BackgroundTransparency = 0.5 }, 16, spot)
		plate:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(0, 1) -- sharp, being this small
		pips[index] = { spot = spot, plate = plate, stroke = Ui.stroke(plate, Ui.WHITE, 1.5), scale = create("UIScale", {}, spot) }
	end
	hint = Ui.label({ AnchorPoint = Ui.CENTRE, Position = UDim2.fromOffset(0, 80), Size = UDim2.fromOffset(260, 18), Font = Ui.HEAVY, TextSize = 14, TextColor3 = Ui.ORANGE, TextStrokeTransparency = 1, TextTransparency = 1 }, home)
	cue = Ui.label({ AnchorPoint = Ui.CENTRE, Position = UDim2.fromOffset(0, 59), Size = UDim2.fromOffset(200, 16), Font = Ui.HEAVY, TextSize = 13, TextStrokeTransparency = 0.5, Visible = false }, home)
end

-- A few words under the aim point, gone again in a second.
function Crosshair.hint(text)
	hints += 1
	local mine = hints
	hint.Text, hint.TextTransparency, hint.TextStrokeTransparency = text, 0, 0.5
	task.delay(0.8, function()
		if hints == mine then
			TweenService:Create(hint, TweenInfo.new(0.25), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
		end
	end)
end

local function showChain()
	local hits = Combo.hits
	if hits == shownHits then
		return
	end
	local color = Elements.of(Data.element).color
	local isFull = hits == Weapons.Chain.most
	for index, pip in pips do
		pip.spot.Visible = hits > 0
		pip.plate.BackgroundColor3 = if index <= hits then color else Ui.DARK
		pip.plate.BackgroundTransparency = if index <= hits then 0 else 0.5
		pip.stroke.Color = if isFull then Ui.WHITE else color
		if hits > shownHits and (index == hits or isFull) then
			pip.scale.Scale = 2
			TweenService:Create(pip.scale, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = if isFull then 1.2 else 1 }):Play()
		elseif not isFull then
			pip.scale.Scale = 1
		end
	end
	local key = Keybinds.label("Weave")
	cue.Visible, cue.TextColor3 = isFull, color
	cue.Text = string.format("%s+%d%%", if key ~= "" then key .. "  " else "", math.round(Weapons.Chain.perHit * hits * 100))
	if hits > shownHits then
		Sfx.play("link", 0.7 + 0.1 * hits, 0.85 + 0.15 * hits)
	end
	shownHits = hits
end

-- Green breaks quickly, orange slowly, red not at all.
local function breakColor(hit)
	local part = hit.Instance
	local model = part:FindFirstAncestorOfClass("Model")
	local scale = model and model:GetAttribute("Toughness")
	if not scale and not part:GetAttribute("HitPoints") then
		return nil
	end
	local hp, armor = Toughness.of(part, scale or 1)
	local power = Data.wallPower()
	if power * Weapons.Fists.heavy.damage <= armor then
		return Ui.RED
	end
	return if power > armor and hp / power <= 6 then Ui.GREEN else Ui.ORANGE
end

-- The colour of the aim point for what is under it.
function Crosshair.colorOf(hit)
	if not hit then
		return Ui.WHITE
	end
	return if hit.Instance:IsDescendantOf(Workspace.Mobs) then Ui.RED else breakColor(hit) or Ui.WHITE
end

function Crosshair.update(weapon, form)
	local isHidden = Ui.isMenuOpen()
	Ui.set(home, "Visible", not isHidden)
	showChain()
	if isHidden then
		return
	end
	local wanted = Loadout.of(weapon, form).reticle
	for name, reticle in reticles do
		Ui.set(reticle.frame, "Visible", name == wanted)
	end
	if os.clock() < nextLook and wanted ~= "Bow" then
		return
	end
	nextLook = os.clock() + LOOK_EVERY
	local color = reticles[wanted].show() or Ui.WHITE
	local size = if color == Ui.WHITE then 5 else 8
	Ui.set(dot, "BackgroundColor3", color)
	Ui.set(dot, "Size", UDim2.fromOffset(size, size))
end

-- kind: "hit", "crit" or "kill".
function Crosshair.mark(kind)
	marks += 1
	local mine = marks
	local color = if kind == "kill" then Ui.RED elseif kind == "crit" then Ui.GOLD elseif kind == "armor" then Color3.fromRGB(150, 164, 182) else Ui.WHITE
	local size = if kind == "hit" then 1 else 1.5
	Frames.run(if kind == "hit" then 0.16 else 0.3, function(progress)
		if mine ~= marks then
			return -- a newer hit took over
		end
		for index, tick in ticks do
			local angle = math.rad(45 + index * 90)
			local distance = (11 + 7 * progress) * size
			tick.Visible = true
			tick.BackgroundColor3 = color
			tick.BackgroundTransparency = progress ^ 2
			tick.Position = UDim2.fromOffset(math.cos(angle) * distance, math.sin(angle) * distance)
		end
	end, function()
		if mine == marks then
			for _, tick in ticks do
				tick.Visible = false
			end
		end
	end)
end

return Crosshair
