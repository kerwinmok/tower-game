-- Severing Slash: the swing and flashes play at once on this machine, while the
-- server works out the real cut.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Catalog = require(ReplicatedStorage.Shared.Catalog)
local Config = require(ReplicatedStorage.Shared.Config).Slash
local Elements = require(ReplicatedStorage.Shared.Elements)
local Katana = require(ReplicatedStorage.Shared.Weapons).Katana
local Skills = require(ReplicatedStorage.Shared.Skills)
local Abilities = require(script.Parent.Abilities)
local ActionState = require(script.Parent.ActionState)
local Bodies = require(script.Parent.Bodies)
local CameraFx = require(script.Parent.CameraFx)
local Data = require(script.Parent.Data)
local ElementFx = require(script.Parent.ElementFx)
local ImpactFrames = require(script.Parent.ImpactFrames)
local Sfx = require(script.Parent.Sfx)
local View = require(script.Parent.View)
local WorldFx = require(script.Parent.WorldFx)

local LAST = #Katana.swings

local Slash = {
	side = -1, -- which way the next swing leans: -1 cuts "/", 1 cuts "\"
}

local swing = 1 -- which of the swings comes next
local lastSwing = 0
local pendingModels -- the two halves, once the server has cut them

-- The building this hit would cut in half, if Severing Slash is good enough.
function Slash.cuttable(hit)
	local model = hit and hit.Instance:FindFirstAncestorOfClass("Model")
	if not model or not model:GetAttribute("Cuttable") then
		return nil
	end
	return if (model:GetAttribute("Floors") or 1) <= Catalog.cutsFloors(Data.owned) then model else nil
end

function Slash.use()
	local body = Bodies.mine()
	if not body or not ActionState.canBegin("attack") or Abilities.readiness("Slash") < 1 then
		return
	end
	local element, stats = Elements.of(Data.element), Data.stats()
	local pace, weight = stats.pace, element.weight
	if swing > 2 and os.clock() - lastSwing > Katana.reset + Skills.Slash.cooldown / pace then
		swing -= 2 -- too late to go on, so back to the start, leaning the same way
	end
	local number = swing
	local side = if number % 2 == 1 then -1 else 1
	local origin, direction, hit = View.aim(Config.Range)
	pendingModels = nil
	if not Abilities.use("Slash", { cooldown = Skills.Slash.cooldown / pace }, origin, direction, number) then
		return
	end
	lastSwing = os.clock()
	swing = number % LAST + 1
	Slash.side = -side
	local model = Slash.cuttable(hit)
	local isLast = number == LAST

	body:play(Katana.swings[number], pace)
	CameraFx.kick(0.5, side * -0.8, side * 1.5)

	task.delay((Config.SwingAt - 0.03) / pace, function()
		Sfx.play("slash", if isLast then 1 else 0.85, (0.94 + number * 0.04) * (0.6 + 0.4 * pace))
		Sfx.play("swing" .. element.name, 0.8)
		View.swish(0.16 / pace)
	end)
	task.delay(Config.SwingAt / pace, function()
		WorldFx.arc(origin, direction, side, if hit then hit.Distance else Config.Range, element, isLast)
	end)

	task.delay(Config.ImpactAt / pace, function()
		CameraFx.kick(-0.8, side * 2.2 * weight, side * -3 * weight)
		local isMob = hit and hit.Instance:IsDescendantOf(Workspace.Mobs) and hit.Distance < Config.MobRange * stats.reach
		if isMob then
			ElementFx.hit(hit.Position, element, true, direction)
			Sfx.play("hit" .. element.name, 1)
		end
		if model or isMob then
			body:freeze((if isLast then 0.15 else 0.11) * weight)
			CameraFx.punchZoom((if isLast then -11 else -8) * weight)
			CameraFx.shake(0.42 * weight)
			Sfx.play("slice")
		end
		if model then
			ImpactFrames.play(side, pendingModels or { model })
		end
	end)
end

-- Everyone's slashes arrive here, including our own.
function Slash.confirmed(slash)
	local cut = slash.cut
	if slash.player == Players.LocalPlayer then
		pendingModels = cut and cut.models
	else
		local element = ElementFx.of(slash.player)
		Bodies.play(slash.player.Character, Katana.swings[slash.swing], slash.pace)
		task.delay(Config.SwingAt / slash.pace, function()
			local distance = if slash.point then (slash.point - slash.origin).Magnitude else Config.Range
			if slash.player.Character then
				Bodies.swish(slash.player.Character, 0.16 / slash.pace)
			end
			WorldFx.arc(slash.origin, slash.direction, slash.side, distance, element, slash.swing == LAST)
			Sfx.playAt("slash", slash.origin, 1)
			Sfx.playAt("swing" .. element.name, slash.origin, 0.8)
		end)
	end
	if cut then
		task.delay(Config.SeamAt, WorldFx.seam, cut)
		task.delay(Config.ReleaseAt, WorldFx.seamDust, cut)
	end
end

return Slash
