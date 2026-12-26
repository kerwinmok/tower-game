--[[
	Trees coming down. The server says which one was cut and where; the part that falls is
	made here. It slides off along the cut for a moment, tips over, and lands in dust and
	leaves. Only this screen has it, so it never gets in anyone's way.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shapes = require(ReplicatedStorage.Shared.Shapes)
local TreeKit = require(ReplicatedStorage.Shared.TreeKit)
local CameraFx = require(script.Parent.CameraFx)
local Glow = require(script.Parent.Glow)
local Quality = require(script.Parent.Quality)
local Sfx = require(script.Parent.Sfx)
local WorldFx = require(script.Parent.WorldFx)
local create = require(script.Parent.Create)

local vec, at = Vector3.new, CFrame.new
local MOST = 18 -- falling or lying around at once
local SEEN = 420 -- studs from which it is not worth it
local SLIDES = 0.24 -- share of the fall in which it only slides along the cut
local LIES, FADES = 2.4, 0.9 -- seconds
local LEAF = "rbxasset://textures/particles/SquareParticle.png"
local SPARK = Color3.fromRGB(255, 246, 224)

local Timber = {}

local falling = {}
local leaves, leafSpot

local function shed(position, color, count, reach)
	leafSpot.WorldPosition = position
	leaves.Color = ColorSequence.new(color:Lerp(Color3.new(1, 1, 1), 0.12), color)
	leaves.Speed = NumberRange.new(reach * 0.3, reach)
	leaves:Emit(math.ceil(count * Quality.now.particles))
end

-- How far it turns until it lies on the ground, which may go up or down from here.
local function restOf(middle, long)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { Workspace.Terrain }
	local far = middle.Position + middle.LookVector * long * 0.62
	local hit = Workspace:Raycast(far + vec(0, 60, 0), vec(0, -140, 0), params)
	local drop = if hit then hit.Position.Y - middle.Y else -3
	return math.pi / 2 - math.atan2(drop + 1.6, long * 0.62)
end

local function land(tree)
	tree.hasLanded = true
	local size = tree.scale * (if tree.kind == "Giant" then 1.9 else 1)
	local lying = tree.middle * CFrame.Angles(-tree.rest, 0, 0)
	for index = 1, 3 do
		Glow.dust((lying * at(0, tree.long * index / 3.4, 0)).Position, 5, 7 * size, 15, Vector2.new(80, 80))
	end
	local crown = (lying * at(0, tree.long * 0.62, 0)).Position
	if tree.kind ~= "Dead" then
		shed(crown, tree.color, 26 * size, 20)
	end
	Sfx.playAt("treeFall", crown, math.min(0.7 + 0.3 * size, 1.3), 1 / (0.8 + 0.2 * size))
	CameraFx.shakeFrom(crown, 0.22 * size + 0.12, 90)
end

local function step(dt)
	for index = #falling, 1, -1 do
		local tree = falling[index]
		tree.age += dt
		local share = tree.age / tree.lasts
		local slide = math.min(share / SLIDES, 1)
		local tip = math.clamp((share - SLIDES * 0.6) / (1 - SLIDES * 0.6), 0, 1)
		local angle = tree.rest * tip ^ 2.7
		if share >= 1 then
			if not tree.hasLanded then
				land(tree)
			end
			local after = tree.age - tree.lasts
			angle = tree.rest - 0.09 * math.exp(-after * 5) * math.abs(math.sin(after * 11)) -- it bounces a little
			if after > LIES then
				local gone = math.min((after - LIES) / FADES, 1)
				for _, part in tree.parts do
					part.Transparency = gone
				end
				if gone >= 1 then
					tree.model:Destroy()
					table.remove(falling, index)
					continue
				end
			end
		end
		-- Down along the cut first, and then over its edge.
		local down = (CFrame.Angles(-TreeKit.CUT, 0, 0) * at(0, 0, -tree.thick * 0.42 * slide * slide)).Position
		local frame = tree.middle * at(down) * CFrame.Angles(-angle, 0, 0)
		for number, place in tree.places do
			tree.frames[number] = frame * place
		end
		Workspace:BulkMoveTo(tree.parts, tree.frames, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

-- middle is where it was cut, looking the way it falls, and lasts how long that takes.
function Timber.fall(kind, foot, scale, color, middle, lasts)
	local away = (Workspace.CurrentCamera.CFrame.Position - middle.Position).Magnitude
	if #falling >= MOST or away > SEEN then
		return
	end
	Shapes.load()
	local info = TreeKit.kinds[kind]
	local model = create("Model", { Name = "Timber" }, nil)
	local trunk, pieces = TreeKit.make(kind, foot, scale, color, model)
	local thick, top = trunk.Size.X, info.trunk.Y * scale
	local from = middle.Y - foot.Y + thick * TreeKit.UNDER
	trunk.Size = vec(thick, math.max(top - from, 0.2), thick)
	trunk.CFrame = foot * at(0, (from + top) / 2, 0)
	local tree = {
		kind = kind, model = model, middle = middle, scale = scale, color = color, thick = thick, age = 0, lasts = lasts,
		parts = { trunk, TreeKit.cutEnd(kind, middle, scale, true, model), table.unpack(pieces) }, places = {}, frames = {},
	}
	tree.long = info.tall * scale - (middle.Y - foot.Y)
	tree.rest = restOf(middle, tree.long)
	for index, part in tree.parts do
		tree.places[index] = middle:ToObjectSpace(part.CFrame)
	end
	model.Parent = Glow.folder
	table.insert(falling, tree)

	Glow.sparks(middle.Position, SPARK, 8)
	WorldFx.chips(at(middle.Position), Vector3.one * thick, info.bark, Enum.Material.Wood, middle.LookVector, 4)
	Sfx.playAt("treeCut", middle.Position, 0.9)
	if kind ~= "Dead" then
		shed((foot * at(0, info.tall * scale * 0.7, 0)).Position, color, 7, 9)
	end
end

-- A cut that did not go all the way through.
function Timber.chop(trunk, origin, wear)
	if trunk and trunk.Parent then
		local side = (origin - trunk.Position) * vec(1, 0, 1)
		local spot = vec(trunk.Position.X, origin.Y, trunk.Position.Z) + (if side.Magnitude > 0.1 then side.Unit else Vector3.xAxis) * trunk.Size.X / 2
		WorldFx.chips(at(spot), Vector3.one * trunk.Size.X * 0.6, trunk.Color, Enum.Material.Wood, side.Unit, 5)
		Sfx.playAt("treeCut", spot, 0.5 + 0.3 * wear, 1.2)
	end
end

function Timber.start()
	leafSpot = create("Attachment", {}, Workspace.Terrain)
	leaves = create("ParticleEmitter", {
		Texture = LEAF, Enabled = false, Rate = 0, Lifetime = NumberRange.new(1.2, 2.6), SpreadAngle = Vector2.new(180, 180), Drag = 2.4, Acceleration = vec(0, -14, 0),
		Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-260, 260), LightInfluence = 1,
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55, 0.2), NumberSequenceKeypoint.new(0.7, 0.45, 0.15), NumberSequenceKeypoint.new(1, 0) }),
	}, leafSpot)
	RunService.PreRender:Connect(step)
end

return Timber
