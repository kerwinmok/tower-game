-- The katana: four cuts, one after another, by clicking or holding. The swing and
-- flashes play at once on this machine, while the server works out the real cut.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Catalog = require(ReplicatedStorage.Shared.Catalog)
local Config = require(ReplicatedStorage.Shared.Config).Slash
local Elements = require(ReplicatedStorage.Shared.Elements)
local Katana = require(ReplicatedStorage.Shared.Weapons).Katana
local Abilities = require(script.Parent.Abilities)
local ActionState = require(script.Parent.ActionState)
local Bodies = require(script.Parent.Bodies)
local CameraFx = require(script.Parent.CameraFx)
local Combo = require(script.Parent.Combo)
local Data = require(script.Parent.Data)
local ElementFx = require(script.Parent.ElementFx)
local ImpactFrames = require(script.Parent.ImpactFrames)
local Sfx = require(script.Parent.Sfx)
local View = require(script.Parent.View)
local WorldFx = require(script.Parent.WorldFx)

local LAST = #Katana.swings
local HOLD_AFTER = 0.3 -- holding the button this long keeps cutting

local CLOSE = 6 -- studs from an enemy that a cut steps up to
local STEP_REACH = 18
local FLAT = Vector3.new(1, 0, 1)

local Slash = {
	side = -1, -- which way the next swing leans: -1 cuts "/", 1 cuts "\"
}

local swing = 1 -- which of the swings comes next
local lastSwing = 0
local cutsAt = 0 -- when the next cut through a building is possible
local held -- the press that is still held down
local pendingModels -- the two halves, once the server has cut them

-- The building this hit would cut in half, if Severing Slash is good enough.
function Slash.cuttable(hit)
	local model = hit and hit.Instance:FindFirstAncestorOfClass("Model")
	if not model or not model:GetAttribute("Cuttable") or os.clock() < cutsAt then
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
	if swing > 2 and os.clock() - lastSwing > Katana.reset + Katana.swings[swing - 1].rest / pace then
		swing -= 2 -- too late to go on, so back to the start, leaning the same way
	end
	local number = swing
	local cut = Katana.swings[number]
	local side = if number % 2 == 1 then -1 else 1
	local origin, direction, hit = View.aim(Config.Range)
	pendingModels = nil
	if not Abilities.use("Slash", { cooldown = cut.rest / pace }, origin, direction, number) then
		return
	end
	lastSwing = os.clock()
	swing = number % LAST + 1
	Slash.side = -side
	local model = Slash.cuttable(hit)
	local isLast = number == LAST
	local size = if isLast then 1 elseif model then 0.9 else 0.6
	if model then
		cutsAt = os.clock() + Katana.cutEvery / pace
	end
	local action = ActionState.begin("attack", { strikes = true })

	body:play(cut.anim, pace)
	CameraFx.kick(0.5 * size, side * -0.8 * size, side * 1.5 * size)
	if CameraFx.grounded then -- steps up to the enemy in view
		local target, distance = Combo.target(origin, direction, STEP_REACH, 40)
		if target then
			local way = ((target.Position - body.root.Position) * FLAT).Unit
			body.root.AssemblyLinearVelocity += way * math.clamp((distance - CLOSE) * 6, 0, 38)
		end
	end

	task.delay((Config.SwingAt - 0.03) / pace, function()
		Sfx.play("slash", if isLast then 1 else 0.85, (0.94 + number * 0.04) * (0.6 + 0.4 * pace))
		Sfx.play("swing" .. element.name, 0.8)
		View.swish(0.16 / pace)
	end)
	task.delay(Config.SwingAt / pace, function()
		WorldFx.arc(origin, direction, side, if hit then hit.Distance else Config.Range, element, isLast)
	end)

	task.delay(Config.ImpactAt / pace, function()
		ActionState.finish(action)
		CameraFx.kick(-0.8 * size, side * 2.2 * weight * size, side * -3 * weight * size)
		local position, isMob = Combo.touch(origin, direction, Config.MobRange * stats.reach, 55, hit)
		if isMob then
			Combo.landed()
			ElementFx.hit(position, element, isLast, direction)
			Sfx.play("hit" .. element.name, size)
		end
		if model or isMob then
			body:freeze((if isLast then 0.12 elseif model then 0.11 else 0.05) * weight)
			CameraFx.punchZoom(-10 * size * weight)
			CameraFx.shake(0.42 * weight * size)
			Sfx.play("slice", size, 0.96 + number * 0.03)
		end
		if model then
			ImpactFrames.play(side, pendingModels or { model })
		end
	end)
end

-- Seconds until the next cut.
function Slash.left()
	local _, left = Abilities.readiness("Slash")
	return left
end

function Slash.press()
	local press = {}
	held = press
	Combo.press("attack", Slash.use, Slash.left)
	task.wait(HOLD_AFTER)
	while held == press do
		if Slash.left() <= 0 and ActionState.isFree("attack") then
			Slash.use()
		end
		task.wait()
	end
end

function Slash.release()
	held = nil
end

-- An ability is about to take this long. The next cut comes right after it, and
-- after three of them that is the first one again. The last has to be waited out.
function Slash.flow(seconds)
	if swing == 1 then
		return
	end
	Abilities.hasten("Slash", seconds)
	lastSwing = os.clock()
	if swing == LAST then
		swing = 2 -- leans the same way as the last one would have
	end
end

-- Everyone's slashes arrive here, including our own.
function Slash.confirmed(slash)
	local cut = slash.cut
	if slash.player == Players.LocalPlayer then
		pendingModels = cut and cut.models
	else
		local element = ElementFx.of(slash.player)
		Bodies.play(slash.player.Character, Katana.swings[slash.swing].anim, slash.pace)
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
