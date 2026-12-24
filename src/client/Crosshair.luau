-- The aim point: what it is on, how hard that is to break, and a mark whenever
-- one of your hits lands.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local Toughness = require(ReplicatedStorage.Shared.Toughness)
local Weapons = require(ReplicatedStorage.Shared.Weapons)
local Abilities = require(script.Parent.Abilities)
local Data = require(script.Parent.Data)
local Frames = require(script.Parent.Frames)
local Slash = require(script.Parent.Slash)
local Ui = require(script.Parent.Ui)
local View = require(script.Parent.View)

local LOOK_EVERY = 1 / 30

local Crosshair = {}

local home, dot, blade
local ticks = {}
local nextLook = 0
local marks = 0

function Crosshair.build(gui)
	home = Ui.frame({ AnchorPoint = Ui.CENTRE, Position = UDim2.fromScale(0.5, 0.5), BackgroundTransparency = 1 }, gui)
	dot = Ui.rounded(Ui.frame({ AnchorPoint = Ui.CENTRE, Size = UDim2.fromOffset(5, 5), BackgroundColor3 = Ui.WHITE }, home), 9)
	Ui.stroke(dot, Color3.new(0, 0, 0), 1).Transparency = 0.6
	blade = Ui.frame({ AnchorPoint = Ui.CENTRE, Size = UDim2.fromOffset(34, 2), BackgroundColor3 = Ui.WHITE }, home)
	for index = 1, 4 do -- the hit mark: four short lines in an X
		ticks[index] = Ui.frame({ AnchorPoint = Ui.CENTRE, Size = UDim2.fromOffset(11, 2.5), Rotation = 45 + index * 90, BackgroundColor3 = Ui.WHITE, Visible = false }, home)
	end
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

function Crosshair.update(isKatana)
	local isHidden = Ui.isMenuOpen()
	Ui.set(home, "Visible", not isHidden)
	if isHidden or os.clock() < nextLook then
		return
	end
	nextLook = os.clock() + LOOK_EVERY

	local color = Ui.WHITE
	if isKatana then
		local _, _, hit = View.aim(Config.Slash.Range)
		local isTarget = Slash.cuttable(hit) ~= nil
		color = if isTarget then Ui.BLUE else Ui.WHITE
		-- The line leans the way the next slash will cut.
		Ui.set(blade, "Rotation", Slash.side * Config.Slash.Roll)
		Ui.set(blade, "BackgroundTransparency", if Abilities.readiness("Slash") < 1 then 0.8 elseif isTarget then 0 else 0.5)
		Ui.set(blade, "Size", UDim2.fromOffset(if isTarget then 54 else 34, 2))
	else
		local _, _, hit = View.aim(Weapons.Fists.range + 1)
		if hit then
			color = if hit.Instance:IsDescendantOf(Workspace.Mobs) then Ui.RED else breakColor(hit) or Ui.WHITE
		end
	end
	Ui.set(blade, "Visible", isKatana)
	Ui.set(blade, "BackgroundColor3", color)
	Ui.set(dot, "BackgroundColor3", color)
	Ui.set(dot, "Size", UDim2.fromOffset(if color == Ui.WHITE then 5 else 9, if color == Ui.WHITE then 5 else 9))
end

-- kind: "hit", "crit" or "kill".
function Crosshair.mark(kind)
	marks += 1
	local mine = marks
	local color = if kind == "kill" then Ui.RED elseif kind == "crit" then Ui.GOLD else Ui.WHITE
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
