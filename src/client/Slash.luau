-- Severing Slash: the swing and flashes play at once on this machine, while the
-- server works out the real cut.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Catalog = require(ReplicatedStorage.Shared.Catalog)
local Config = require(ReplicatedStorage.Shared.Config).Slash
local Abilities = require(script.Parent.Abilities)
local ActionState = require(script.Parent.ActionState)
local Bodies = require(script.Parent.Bodies)
local CameraFx = require(script.Parent.CameraFx)
local Data = require(script.Parent.Data)
local ImpactFrames = require(script.Parent.ImpactFrames)
local Sfx = require(script.Parent.Sfx)
local View = require(script.Parent.View)
local WorldFx = require(script.Parent.WorldFx)

local SWINGS = { [-1] = "SlashLeft", [1] = "SlashRight" } -- -1 cuts "/", 1 cuts "\"

local Slash = {
	side = -1, -- which way the next swing goes
}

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
	local side = Slash.side
	local origin, direction, hit = View.aim(Config.Range)
	pendingModels = nil
	if not Abilities.use("Slash", nil, origin, direction, side) then
		return
	end
	Slash.side = -side
	local model = Slash.cuttable(hit)

	body:play(SWINGS[side])
	CameraFx.kick(0.5, side * -0.8, side * 1.5)

	task.delay(Config.SwingAt, function()
		Sfx.play("swing")
		View.swish(0.14)
		WorldFx.arc(origin, direction, side, if hit then hit.Distance else Config.Range)
	end)

	task.delay(Config.ImpactAt, function()
		CameraFx.kick(-0.8, side * 2.2, side * -3)
		if model or (hit and hit.Instance:IsDescendantOf(Workspace.Mobs) and hit.Distance < Config.MobRange) then
			body:freeze(0.13)
			CameraFx.punchZoom(-9)
			CameraFx.shake(0.45)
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
		Bodies.play(slash.player.Character, SWINGS[slash.side])
		task.delay(Config.SwingAt, function()
			local distance = if slash.point then (slash.point - slash.origin).Magnitude else Config.Range
			WorldFx.arc(slash.origin, slash.direction, slash.side, distance)
			Sfx.playAt("swing", slash.origin, 1)
		end)
	end
	if cut then
		task.delay(Config.SeamAt, WorldFx.seam, cut)
		task.delay(Config.ReleaseAt, WorldFx.seamDust, cut)
	end
end

return Slash
