--[[
	What makes attacks and abilities flow into each other.

	Keys pressed a little early are kept, in order, and used as soon as they can be:
	three quick clicks and an ability give three punches and then the ability. A
	punch or a cut always lands before an ability takes over from it, and what is
	left of its animation is cut short. A dash waits for nothing.

	Hits that land build a chain, which the next ability spends for more damage.
	The server counts it too; this copy is only for showing it without a delay.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Chain = require(ReplicatedStorage.Shared.Weapons).Chain
local ActionState = require(script.Parent.ActionState)

local PATIENCE = { attack = 0.7, weave = 0.4, dash = 0.25, skill = 0.4 } -- seconds a key is kept for
local MOST_ATTACKS = 2 -- clicks kept at once
local AGREES = 0.35 -- seconds the server may take to hear that a chain was spent
local FLAT = Vector3.new(1, 0, 1)

local player = Players.LocalPlayer

local Combo = {
	hits = 0, -- in the chain
}

local waiting = {} -- { rank, use, left, till }
local spentAt, landedAt = 0, 0

local function isReady(key)
	return ActionState.isFree(key.rank) and (not key.left or key.left() <= 0)
end

--[[
	A key was pressed. use() does the thing. left() gives the seconds until it has
	recharged, for the ones worth waiting for; when that is too long, use() is
	called anyway, to say so on screen.
]]
function Combo.press(rank, use, left)
	local key = { rank = rank, use = use, left = left }
	if rank == "dash" then
		table.clear(waiting) -- getting away comes first
	end
	if #waiting == 0 and (isReady(key) or (left and left() > PATIENCE[rank])) then
		task.spawn(use)
		return
	end
	local same = 0
	for _, other in waiting do
		same += if other.use == use then 1 else 0
	end
	if same < (if rank == "attack" then MOST_ATTACKS else 1) then
		table.insert(waiting, key)
	end
end

-- Is there a key left to be used?
function Combo.isWaiting()
	return #waiting > 0
end

function Combo.clear()
	table.clear(waiting)
end

local function step()
	local key = waiting[1]
	if not key then
		return
	end
	key.till = key.till or os.clock() + PATIENCE[key.rank]
	if isReady(key) then
		table.remove(waiting, 1)
		task.spawn(key.use)
	elseif os.clock() > key.till then
		table.remove(waiting, 1)
	end
end

-- A basic attack of ours touched an enemy.
function Combo.landed()
	Combo.hits = math.min(Combo.hits + 1, Chain.most)
	landedAt = os.clock()
end

-- An ability was used. Returns how many hits came before it.
function Combo.spend()
	local hits = Combo.hits
	Combo.hits, spentAt = 0, os.clock()
	return hits
end

-- The enemy nearest to the middle of the view, within reach. Returns its root and
-- how far away it is.
function Combo.target(origin, direction, reach, angle)
	local best, bestDistance
	local closest = math.cos(math.rad(angle))
	for _, model in Workspace.Mobs:GetChildren() do
		local root = model:FindFirstChild("HumanoidRootPart")
		local humanoid = root and model:FindFirstChildOfClass("Humanoid")
		if humanoid and humanoid.Health > 0 then
			local offset = (root.Position - origin) * FLAT
			local distance = offset.Magnitude
			local facing = if distance > 0.1 then offset.Unit:Dot((direction * FLAT).Unit) else 1
			if distance < reach and math.abs(root.Position.Y - origin.Y) < 8 and facing > closest then
				best, bestDistance, closest = root, distance, facing
			end
		end
	end
	return best, bestDistance
end

local function mapRay(origin, reach)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { Workspace.Map, Workspace.Terrain, Workspace.Debris }
	return Workspace:Raycast(origin, reach, params)
end

-- Every enemy ahead that is not behind a wall, nearest first: their roots.
function Combo.targets(origin, direction, reach, angle)
	local found = {}
	for _, model in Workspace.Mobs:GetChildren() do
		local root = model:FindFirstChild("HumanoidRootPart")
		local humanoid = root and model:FindFirstChildOfClass("Humanoid")
		if humanoid and humanoid.Health > 0 then
			local offset = root.Position - origin
			local distance = offset.Magnitude
			if distance < reach and (distance < 4 or offset.Unit:Dot(direction) > math.cos(math.rad(angle))) and not mapRay(origin, offset) then
				table.insert(found, { root = root, distance = distance })
			end
		end
	end
	table.sort(found, function(a, b)
		return a.distance < b.distance
	end)
	for index, near in found do
		found[index] = near.root
	end
	return found
end

-- Enemies close enough to a line to be hit by it: { position, distance }, nearest first.
function Combo.onLine(origin, direction, reach, width)
	local found = {}
	for _, model in Workspace.Mobs:GetChildren() do
		local root = model:FindFirstChild("HumanoidRootPart")
		local humanoid = root and model:FindFirstChildOfClass("Humanoid")
		if humanoid and humanoid.Health > 0 then
			local offset = root.Position - origin
			local along = offset:Dot(direction)
			if along > -1 and along < reach and (offset - direction * along).Magnitude < width + 1 then
				table.insert(found, { position = root.Position, distance = along })
			end
		end
	end
	table.sort(found, function(a, b)
		return a.distance < b.distance
	end)
	return found
end

-- Where the enemies around a point are.
function Combo.near(position, radius)
	local found = {}
	for _, model in Workspace.Mobs:GetChildren() do
		local root = model:FindFirstChild("HumanoidRootPart")
		if root and (root.Position - position).Magnitude < radius then
			table.insert(found, root.Position)
		end
	end
	return found
end

-- What an attack touches, by the rules of the server: any enemy close enough and
-- roughly ahead, or else whatever the aim is on. Returns where, and whether it is
-- an enemy.
function Combo.touch(origin, direction, reach, angle, hit)
	if hit and hit.Instance:IsDescendantOf(Workspace.Mobs) then
		return hit.Position, true
	end
	local target, distance = Combo.target(origin, direction, reach + 1.2, angle)
	if target and not (hit and hit.Distance < distance - 1) then
		return target.Position + Vector3.yAxis * 0.6 - (direction * FLAT).Unit * 0.7, true
	end
	return hit and hit.Position, false
end

function Combo.start()
	player:GetAttributeChangedSignal("Chain"):Connect(function()
		local hits = player:GetAttribute("Chain") or 0
		local now = os.clock()
		if hits == 0 and now - landedAt > AGREES or hits > 0 and now - spentAt > AGREES then
			Combo.hits = hits
		end
	end)
	ActionState.onReset(function()
		Combo.clear()
		Combo.hits = 0
	end)
	RunService.PreSimulation:Connect(step)
end

return Combo
