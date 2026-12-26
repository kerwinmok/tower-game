--[[
	The trees. Any attack can bring one down, and a blade goes straight through: what was
	above the cut falls away from whoever cut it, onto whatever stands there. The stump stays
	until nobody is near, and then the tree is back.

	Only the stump is real once a tree is cut. The part that falls is made by every screen
	for itself (client/Timber), and the server only knows when and where it lands.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Levels = require(ReplicatedStorage.Shared.Levels)
local Shapes = require(ReplicatedStorage.Shared.Shapes)
local TreeKit = require(ReplicatedStorage.Shared.TreeKit)
local Server = script.Parent
local Broadcast = require(Server.Broadcast)
local Characters = require(Server.Characters)
local Mobs = require(Server.Mobs)
local Progression = require(Server.Progression)
local Safe = require(Server.Safe)
local Structure = require(Server.Structure)

local CELL = 40
local BACK_AFTER, BACK_AWAY = 70, 90 -- seconds until it is back, and studs from the nearest player
local LANDS = 1.15 -- seconds from the cut until it lies on the ground
local CRUSH, CRUSH_PUSH = 2.2, 26 -- what that does to enemies, in plain punches
local MOST_ROW = 3 -- trees in a row that can bring each other down
local LOW, HIGH = 1.4, 5.2 -- studs above its foot a tree can be cut at

local vec, FLAT = Vector3.new, Vector3.new(1, 0, 1)

local Grove = {}

local folder
local cells = {} -- [key] = trees
local fallen = {}

local function keyOf(x, z)
	return math.floor(x / CELL) * 1000 + math.floor(z / CELL)
end

local function each(position, reach, visit)
	for x = math.floor((position.X - reach) / CELL), math.floor((position.X + reach) / CELL) do
		for z = math.floor((position.Z - reach) / CELL), math.floor((position.Z + reach) / CELL) do
			for _, tree in cells[x * 1000 + z] or {} do
				local offset = (tree.foot.Position - position) * FLAT
				if offset.Magnitude <= reach then
					visit(tree, offset)
				end
			end
		end
	end
end

local function stand(tree)
	local kind = TreeKit.kinds[tree.kind]
	local model = Instance.new("Model")
	model.Name = "Tree"
	local trunk, pieces = TreeKit.make(tree.kind, tree.foot, tree.scale, tree.leaves, model)
	trunk.CanCollide, trunk.CanQuery, trunk.CastShadow = true, true, true
	pieces[1].CastShadow = true
	trunk:SetAttribute("HitPoints", kind.tough * tree.scale * Levels.power(tree.level))
	model.PrimaryPart = trunk
	model.Parent = folder
	tree.model, tree.trunk, tree.isDown, tree.wear = model, trunk, false, 0
	Structure.onBreak(trunk, function(player, direction, position)
		Grove.fell(tree, player, direction, position.Y)
		return true
	end)
end

-- What lies under a tree that came down.
local function crush(tree, way, player, row)
	if not folder then
		return
	end
	local foot, long = tree.foot.Position, TreeKit.kinds[tree.kind].tall * tree.scale
	local power = Levels.power(if player and player.Parent then Progression.level(player) else tree.level)
	for _, near in Mobs.near(foot + way * long / 2, long / 2 + 4, player) do
		local offset = (near.mob.root.Position - foot) * FLAT
		local along = offset:Dot(way)
		if along > 0 and along < long + 2 and (offset - way * along).Magnitude < 4.5 * tree.scale + near.mob.scale then
			Mobs.hurt(near.mob, power * CRUSH * tree.scale, way * CRUSH_PUSH + Vector3.yAxis * 10, player, { heavy = true, isPlain = true })
		end
	end
	if row >= MOST_ROW then
		return
	end
	each(foot + way * long * 0.5, long * 0.5, function(other, _)
		local offset = (other.foot.Position - foot) * FLAT
		local along = offset:Dot(way)
		if not other.isDown and other.scale <= tree.scale * 1.05 and other.kind ~= "Giant" and along > 3 and (offset - way * along).Magnitude < 2.2 then
			Grove.fell(other, player, way, foot.Y + 3, row + 1)
		end
	end)
end

-- Brings a tree down, cut through at this height. row is for one that another one hit.
function Grove.fell(tree, player, direction, height, row)
	if tree.isDown or not folder then
		return
	end
	tree.isDown, tree.fellAt = true, os.clock()
	table.insert(fallen, tree)
	local foot, scale = tree.foot.Position, tree.scale
	local cut = math.clamp(height - foot.Y, LOW, math.min(HIGH * scale, TreeKit.kinds[tree.kind].trunk.Y * scale * 0.6))
	local way = (direction or Vector3.zero) * FLAT
	way = if way.Magnitude > 0.05 then way.Unit else Vector3.zAxis
	local middle = CFrame.lookAlong(foot + Vector3.yAxis * cut, way)

	local thick = tree.trunk.Size.X
	local long = cut - thick * TreeKit.UNDER
	for _, piece in tree.model:GetChildren() do
		if piece ~= tree.trunk then
			piece:Destroy()
		end
	end
	Structure.onBreak(tree.trunk, nil)
	tree.trunk:SetAttribute("HitPoints", nil)
	tree.trunk.Size = vec(thick, long, thick)
	tree.trunk.CFrame = tree.foot * CFrame.new(0, long / 2, 0)
	TreeKit.cutEnd(tree.kind, middle, scale, false, tree.model)
	Broadcast.at(foot, "timber", tree.kind, tree.foot, scale, tree.leaves, middle, LANDS)
	task.delay(LANDS, Safe.call, "Falling tree", crush, tree, way, player, row or 1)
end

--[[
	A blade going through the trees ahead: every one within reach and angle takes this many
	plain punches, up to most of them, nearest first. Returns how many came down.
]]

return Grove
