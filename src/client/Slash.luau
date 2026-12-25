--[[
	The katana: four cuts, one after another, by clicking or holding. A key switches the
	World Cutting Slash on and off. While it is on, the attack key uses that whenever it has
	recharged and there is the energy for it, and the usual cuts the rest of the time.

	The swing and flashes play at once on this machine, while the server works out the cut.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Catalog = require(ReplicatedStorage.Shared.Catalog)
local Config = require(ReplicatedStorage.Shared.Config).Slash
local Elements = require(ReplicatedStorage.Shared.Elements)
local Katana = require(ReplicatedStorage.Shared.Weapons).Katana
local Skills = require(ReplicatedStorage.Shared.Skills)
local Abilities = require(script.Parent.Abilities)
local ActionState = require(script.Parent.ActionState)
local Arsenal = require(script.Parent.Arsenal)
local Bodies = require(script.Parent.Bodies)
local CameraFx = require(script.Parent.CameraFx)
local Combo = require(script.Parent.Combo)
local Data = require(script.Parent.Data)
local ElementFx = require(script.Parent.ElementFx)
local Glow = require(script.Parent.Glow)
local ImpactFrames = require(script.Parent.ImpactFrames)
local Recoil = require(script.Parent.Recoil)
local Sfx = require(script.Parent.Sfx)
local Striker = require(script.Parent.Striker)
local View = require(script.Parent.View)
local ViewModel = require(script.Parent.ViewModel)
local WorldFx = require(script.Parent.WorldFx)

local LAST = #Katana.swings
local HOLD_AFTER = 0.3 -- holding the button this long keeps cutting

local CLOSE = 6 -- studs from an enemy that a cut steps up to
local STEP_REACH = 18
local FLAT = Vector3.new(1, 0, 1)

local Slash = {
	side = -1, -- which way the next swing leans: -1 cuts "/", 1 cuts "\"
	-- Set by the reticle: the World Cutting Slash was wanted, but "cooldown" or "energy" is
	-- in the way, so this is a usual cut.
	onNotReady = function(_reason) end,
}

local swing = 1 -- which of the swings comes next
local lastSwing = 0
local held -- the press that is still held down
local pendingModels -- the two halves, once the server has cut them

-- Is the World Cutting Slash switched on?
function Slash.isWorld()
	return Arsenal.weapon() == "Katana" and Arsenal.form() == "World"
end

-- What keeps it from being used right now: "cooldown", "energy" or nothing.
function Slash.problem()
	if Abilities.readiness("WorldCut") < 1 then
		return "cooldown"
	end
	return if Abilities.energy() < Skills.WorldCut.energy then "energy" else nil
end

-- The building this hit would cut in half, if the next cut is that strong.
function Slash.cuttable(hit)
	local model = hit and hit.Instance:FindFirstAncestorOfClass("Model")
	if not model or not model:GetAttribute("Cuttable") or not Slash.isWorld() or Slash.problem() then
		return nil
	end
	return if (model:GetAttribute("Floors") or 1) <= Catalog.cutsFloors(Data.owned) then model else nil
end

-- The light of it: a blade as wide as a street that goes on ahead, and a thin white line
-- where it passed.
local function worldArc(origin, direction, side, element, pace)
	WorldFx.arc(origin, direction, side, Config.Range, element, true)
	local lean = CFrame.lookAlong(origin, direction) * CFrame.Angles(0, 0, math.rad(Config.Roll * side))
	for index, ahead in { 14, 34, 62 } do
		task.delay((index - 1) * 0.045 / pace, function()
			local frame = lean * CFrame.new(0, 0, -ahead)
			Glow.streak(frame.Position, frame.RightVector, 22 + ahead * 0.9, 0.55, 0.08, element.pale)
			Glow.arc(lean, math.rad(56), ahead * 0.7, ahead * 1.5, 2.2, 0.22 / pace, element.neon)
		end)
	end
	Glow.flash(origin + direction * 8, element.color, 40, 5, 0.2)
end

local function worldCut(body)
	local move, element, pace = Katana.world, Elements.of(Data.element), Data.stats().pace
	local origin, direction, hit = View.aim(Config.Range)
	local side, model = Slash.side, Slash.cuttable(hit)
	pendingModels = nil
	if not Abilities.use("WorldCut", nil, origin, direction, side) then
		return
	end
	Slash.side = -side
	local chained = Combo.spend()
	ActionState.begin("skill", { duration = move.duration / pace, frees = move.frees / pace })
	Striker.flow(move.frees / pace)
	Slash.flow(move.frees / pace)
	body:play(move.anim, pace)
	CameraFx.kick(0.8, side * -1.4, side * 2)
	CameraFx.punchZoom(6)
	Sfx.play("worldReady", 0.8, 0.6 + 0.4 * pace)
	ElementFx.chained(origin + direction * 3, element, chained)
	task.wait((move.hitAt - 0.05) / pace)
	Sfx.play("worldCut", 1, 0.6 + 0.4 * pace)
	Sfx.play("swing" .. element.name, 1)
	View.swish(0.24 / pace)
	task.wait(0.05 / pace)
	if ActionState.isDown() then
		return
	end
	worldArc(origin, direction, side, element, pace)
	CameraFx.kick(-0.6 * move.kick, side * 0.9 * move.kick, side * -1.2 * move.kick)
	CameraFx.shake(0.7 * element.weight)
	CameraFx.punchZoom(-14)
	ViewModel.recoil(6, side * 3, 1.2)
	body:freeze(0.12 * element.weight)
	Recoil.shove(body.root, direction, move.recoil)
	local reach = move.reach * Data.stats().reach
	local position, isMob = Combo.touch(origin, direction, reach, move.angle, hit)
	if isMob then
		ElementFx.hit(position, element, true, direction)
		Sfx.play("hit" .. element.name, 1)
	end
	if model or isMob then
		Sfx.play("slice", 1.1, 0.92)
	end
	if model then
		ImpactFrames.play(side, pendingModels or { model })
	end
end

-- The key that switches it on and off.
function Slash.toggle()
	local body = Bodies.mine()
	if not body or not ActionState.canBegin("skill") or not Arsenal.toggle() then
		return
	end
	local isOn = Slash.isWorld()
	ActionState.begin("skill", { duration = if isOn then 0.38 else 0.3, frees = 0.2 })
	body:play(if isOn then "WorldReady" else "WorldRest")
	Sfx.play(if isOn then "worldOn" else "worldOff", 0.8)
	View.swish(0.2)
	if isOn then
		CameraFx.punchZoom(4)
	end
end

-- isRepeat is for a held button, which does not need to be told again why the usual cut
-- took the place of the other.
function Slash.use(isRepeat)
	local body = Bodies.mine()
	if not body or not ActionState.canBegin("attack") or Abilities.readiness("Slash") < 1 then
		return
	end
	if Slash.isWorld() then
		local problem = Slash.problem()
		if not problem then
			worldCut(body)
			return
		elseif not isRepeat then
			Slash.onNotReady(problem)
		end
	end
	local element, stats = Elements.of(Data.element), Data.stats()
	local pace, weight = stats.pace, element.weight
	if swing > 2 and os.clock() - lastSwing > Katana.reset + Katana.swings[swing - 1].rest / pace then
		swing -= 2 -- too late to go on, so back to the start, leaning the same way
	end
	local number = swing
	local cut = Katana.swings[number]
	local side = if number % 2 == 1 then -1 else 1
	local reach = Config.MobRange * stats.reach * (if Catalog.isEvolved(Data.owned, "Katana") then 1.5 else 1)
	local origin, direction, hit = View.aim(reach)
	if not Abilities.use("Slash", { cooldown = cut.rest / pace }, origin, direction, number) then
		return
	end
	lastSwing = os.clock()
	swing = number % LAST + 1
	Slash.side = -side
	local isLast = number == LAST
	local size = if isLast then 1 else 0.6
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
		WorldFx.arc(origin, direction, side, if hit then hit.Distance else reach + 4, element, isLast)
	end)

	task.delay(Config.ImpactAt / pace, function()
		ActionState.finish(action)
		CameraFx.kick(-0.8 * size, side * 2.2 * weight * size, side * -3 * weight * size)
		local position, isMob = Combo.touch(origin, direction, reach, 55, hit)
		if isMob then
			Combo.landed()
			ElementFx.hit(position, element, isLast, direction)
			Sfx.play("hit" .. element.name, size)
		end
		if isMob then
			body:freeze((if isLast then 0.12 else 0.05) * weight)
			CameraFx.punchZoom(-10 * size * weight)
			CameraFx.shake(0.42 * weight * size)
			Sfx.play("slice", size, 0.96 + number * 0.03)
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
			Slash.use(true)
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

-- Somebody else's cuts.
function Slash.confirmed(slash)
	local character = slash.player.Character
	if slash.player == Players.LocalPlayer or not character then
		return
	end
	local element = ElementFx.of(slash.player)
	Bodies.play(character, Katana.swings[slash.swing].anim, slash.pace)
	task.wait(Config.SwingAt / slash.pace)
	Bodies.swish(character, 0.16 / slash.pace)
	WorldFx.arc(slash.origin, slash.direction, slash.side, slash.reach, element, slash.swing == LAST)
	Sfx.playAt("slash", slash.origin, 1)
	Sfx.playAt("swing" .. element.name, slash.origin, 0.8)
end

-- Everyone's World Cutting Slashes arrive here, including our own: only the server knows
-- what was cut in two.
function Slash.worldSeen(report)
	local cut = report.cut
	if cut then
		task.delay(Config.SeamAt, WorldFx.seam, cut)
		task.delay(Config.ReleaseAt, WorldFx.seamDust, cut)
	end
	if report.player == Players.LocalPlayer then
		pendingModels = cut and cut.models
	elseif report.player.Character then
		local element = ElementFx.of(report.player)
		Bodies.play(report.player.Character, Katana.world.anim, report.pace)
		task.wait(Katana.world.hitAt / report.pace)
		if report.player.Character then
			Bodies.swish(report.player.Character, 0.24 / report.pace)
		end
		worldArc(report.origin, report.direction, report.side, element, report.pace)
		Sfx.playAt("worldCut", report.origin, 1)
		CameraFx.shakeFrom(report.origin, 0.5, 90)
	end
end

return Slash
