--[[
	What moves in the Bastion: the pads that throw you, the fire in the forge and the Smith at
	work, the Enchanter's crystal, the three elements, how hard you hit the training dummies
	and when the supply cache opens again.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Bastion = require(ReplicatedStorage.Shared.Bastion)
local Elements = require(ReplicatedStorage.Shared.Elements)
local MobTypes = require(ReplicatedStorage.Shared.MobTypes)
local Shapes = require(ReplicatedStorage.Shared.Shapes)
local ActionState = require(script.Parent.ActionState)
local Bodies = require(script.Parent.Bodies)
local CameraFx = require(script.Parent.CameraFx)
local Data = require(script.Parent.Data)
local Exhibits = require(script.Parent.Exhibits)
local Glow = require(script.Parent.Glow)
local Quality = require(script.Parent.Quality)
local Sfx = require(script.Parent.Sfx)
local Ui = require(script.Parent.Ui)
local create = require(script.Parent.Create)

local vec, rgb = Vector3.new, Color3.fromRGB
local FLAME, EMBER, SMOKE = "rbxasset://textures/particles/fire_main.dds", "rbxasset://textures/particles/SquareParticle.png", "rbxasset://textures/particles/smoke_main.dds"
local SEEN = 190 -- studs from which any of this is worth moving
local PAD_WAIT = 0.6 -- seconds after landing before a pad works again
local HAMMER, STRIKES = 2.6, 0.56 -- seconds between swings, and into one before it lands
local FORGET = 4 -- seconds without a hit before the dummies count from nothing again

local player = Players.LocalPlayer

local Lobby = {}

local folder -- everything in here is under Map.Bastion

-- Pads -----------------------------------------------------------------------------------

local paddedAt = 0

local function throw(index, pad, root, humanoid)
	local up, along, seconds = Bastion.throw(pad, Workspace.Gravity)
	local action = ActionState.begin("dash", { duration = seconds, frees = 0.3 })
	if not action then
		return
	end
	paddedAt = os.clock() + seconds
	Data.ask("pad", index)
	humanoid:ChangeState(Enum.HumanoidStateType.Freefall)
	root.CFrame = CFrame.new(pad.at + vec(0, 3.2, 0)) * root.CFrame.Rotation
	root.AssemblyLinearVelocity = along + vec(0, up, 0)
	local body = Bodies.of(player.Character)
	if body then
		body:play("Leap")
	end
	CameraFx.punchZoom(10)
	CameraFx.kick(-3, 0, 0)
	Sfx.play("leap", 1)
	Glow.ring(pad.at + vec(0, 0.6, 0), 11, 0.6, 0.45, Ui.BLUE)
	Glow.dust(pad.at + vec(0, 0.6, 0), 14, 2, 12)
	local started = os.clock()
	while action.alive and root.Parent and os.clock() - started < seconds do
		-- Walking in the air would slow the flight down.
		root.AssemblyLinearVelocity = vec(along.X, root.AssemblyLinearVelocity.Y, along.Z)
		RunService.PreSimulation:Wait()
	end
end

local function checkPads()
	if os.clock() - paddedAt < PAD_WAIT or player:GetAttribute("Area") ~= 0 then
		return
	end
	local character = player.Character
	local root, humanoid = character and character:FindFirstChild("HumanoidRootPart"), character and character:FindFirstChildOfClass("Humanoid")
	if not root or not humanoid then
		return
	end
	for index, pad in Bastion.PADS do
		local away = root.Position - pad.at
		if away.Y > 1 and away.Y < 4.4 and (away * vec(1, 0, 1)).Magnitude < Bastion.PAD * 0.8 and ActionState.canBegin("dash") then
			throw(index, pad, root, humanoid)
			return
		end
	end
end

-- Training -------------------------------------------------------------------------------

local tally = { from = 0, last = 0, total = 0, best = 0 }
local board

-- Called with every hit of your own.
function Lobby.hit(model, damage)
	local kind = MobTypes[model.Name]
	if not (kind and kind.dummy and board) then
		return
	end
	local now = os.clock()
	if now - tally.last > FORGET then
		tally.from, tally.total = now, 0
	end
	tally.last = now
	tally.total += damage
	local rate = tally.total / math.max(now - tally.from, 1)
	tally.best = math.max(tally.best, rate)
	board.Text = string.format("%s PER SECOND\nBest %s\nTotal %s", Ui.number(rate), Ui.number(tally.best), Ui.number(tally.total))
end

-- Supplies ---------------------------------------------------------------------------------

local function showCache(lamp, text)
	local left = (player:GetAttribute("CacheAt") or 0) - Workspace:GetServerTimeNow()
	local isOpen = left <= 0
	Ui.set(text, "Text", if isOpen then "SUPPLIES" else string.format("%d:%02d", left // 60, left % 60))
	Ui.set(text, "TextColor3", if isOpen then Ui.GREEN else Ui.SOFT)
	Ui.set(lamp, "Color", if isOpen then rgb(134, 214, 150) else rgb(120, 58, 48))
end

-- Things that move -------------------------------------------------------------------------

local function emitter(properties, parent)
	local emits = create("ParticleEmitter", properties, parent)
	emits:SetAttribute("Rate", emits.Rate)
	return emits
end

local emitters = {}

local function flames(parent, size, rate)
	table.insert(emitters, emitter({
		Texture = FLAME, Color = ColorSequence.new(rgb(255, 208, 116), rgb(236, 78, 22)), LightEmission = 0.9, LightInfluence = 0, Brightness = 2, Rate = rate,
		Size = NumberSequence.new(size, size * 0.2), Transparency = NumberSequence.new(0.3, 1), Lifetime = NumberRange.new(0.4, 0.9), Speed = NumberRange.new(size, size * 2.4),
		Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-90, 90), SpreadAngle = Vector2.new(14, 14), Acceleration = vec(0, 5, 0),
	}, parent))
	table.insert(emitters, emitter({
		Texture = EMBER, Color = ColorSequence.new(rgb(255, 214, 128), rgb(255, 110, 40)), LightEmission = 1, LightInfluence = 0, Brightness = 3, Rate = rate * 0.35,
		Size = NumberSequence.new(size * 0.06, 0), Lifetime = NumberRange.new(0.8, 1.8), Speed = NumberRange.new(size * 1.5, size * 3), SpreadAngle = Vector2.new(40, 40), Acceleration = vec(0, 4, 0),
	}, parent))
end

local function glint(parent, color, rate)
	table.insert(emitters, emitter({
		Texture = "rbxasset://textures/particles/sparkles_main.dds", Color = ColorSequence.new(color), LightEmission = 1, LightInfluence = 0, Brightness = 2, Rate = rate,
		Size = NumberSequence.new(0.34, 0), Lifetime = NumberRange.new(0.8, 1.7), Speed = NumberRange.new(0.6, 2), SpreadAngle = Vector2.new(180, 180),
	}, parent))
end

local movers = {} -- { part, frame(now) }

local function floats(shape, size, color, material, frame, parent)
	local part = Shapes.part(shape, size, { Name = "Floating", Color = color, Material = material, Parent = parent })
	table.insert(movers, { part = part, frame = frame })
	return part
end

local function buildCrystal(spot, parent)
	local middle, pale = spot.Position, rgb(246, 226, 172)
	local function core(now)
		return CFrame.new(middle + vec(0, 0.35 * math.sin(now * 1.1), 0)) * CFrame.Angles(0, now * 0.6, 0)
	end
	for side = -1, 1, 2 do
		floats("spike", vec(2.4, if side > 0 then 4 else 2.6, 2.4), pale, Enum.Material.Glass, function(now)
			return core(now) * CFrame.new(0, side * (if side > 0 then 2 else 1.3), 0) * CFrame.Angles(if side > 0 then 0 else math.pi, 0, 0)
		end, parent).Transparency = 0.15
	end
	local heart = floats("octo", vec(1, 1.8, 1), rgb(255, 214, 120), Enum.Material.Neon, core, parent)
	glint(heart, pale, 9)
	for index = 0, 4 do
		floats("spike", vec(0.5, 1.3, 0.5), pale, Enum.Material.Glass, function(now)
			local angle = now * 0.8 + index / 5 * math.pi * 2
			return CFrame.new(middle + vec(math.cos(angle) * 3.1, 0.6 * math.sin(now * 1.7 + index), math.sin(angle) * 3.1)) * CFrame.Angles(0.3, -angle, 0)
		end, parent)
	end
end

local ORBS = {
	Light = function(part, element)
		glint(part, element.color, 12)
	end,
	Fire = function(part)
		flames(part, 1.5, 22)
	end,
}

local function buildOrb(spot, parent)
	local name, middle = spot:GetAttribute("Element"), spot.Position
	local element = Elements.list[name]
	local isRock = name == "Rock"
	local heart = floats(if isRock then "octo" else "ball", vec(1.5, 1.5, 1.5) * (if isRock then 1.25 else 1), if isRock then rgb(64, 58, 56) else element.color, if isRock then Enum.Material.Basalt else Enum.Material.Neon, function(now)
		return CFrame.new(middle + vec(0, 0.25 * math.sin(now * 1.5 + middle.X), 0)) * CFrame.Angles(now * 0.3, now * 0.7, 0)
	end, parent)
	if ORBS[name] then
		ORBS[name](heart, element)
	end
	if isRock then
		for index = 0, 5 do
			floats("spike", vec(0.7, 1.4, 0.7), rgb(74, 66, 62), Enum.Material.Basalt, function(now)
				local angle = now * 0.9 + index / 6 * math.pi * 2
				return CFrame.new(middle + vec(math.cos(angle) * 1.9, 0.4 * math.sin(now + index * 2), math.sin(angle) * 1.9)) * CFrame.Angles(index, angle, 0.6)
			end, parent)
		end
	end
end

local function move()
	local camera = Workspace.CurrentCamera.CFrame.Position
	local isSeen = Bastion.contains(camera) or (camera - vec(0, 10, -184)).Magnitude < SEEN
	for _, emits in emitters do
		Ui.set(emits, "Enabled", isSeen)
	end
	if not isSeen then
		return false
	end
	local now = os.clock()
	for _, mover in movers do
		mover.part.CFrame = mover.frame(now)
	end
	return true
end

-- The Smith at work, as long as someone is near enough to hear it.
local function hammer(ingot)
	while true do
		task.wait(HAMMER)
		local smith = folder:FindFirstChild("Smith")
		if smith and (Workspace.CurrentCamera.CFrame.Position - ingot.Position).Magnitude < 70 then
			Bodies.play(smith, "Hammer")
			task.delay(STRIKES, function()
				Glow.sparks(ingot.Position + vec(0, 0.2, 0), rgb(255, 190, 96), 10)
				Sfx.playAt("shieldHit", ingot.Position, 0.3, 1.35)
			end)
		end
	end
end

function Lobby.start()
	folder = Workspace.Map:WaitForChild("Bastion")
	board = folder:WaitForChild("DamageBoard"):WaitForChild("SurfaceGui"):WaitForChild("TextLabel")
	local lamp, sign = folder:WaitForChild("CacheLamp"), folder:WaitForChild("CacheSign"):WaitForChild("SurfaceGui"):WaitForChild("TextLabel")
	Exhibits.start()
	RunService.PreSimulation:Connect(checkPads)

	Shapes.load()
	local moving = create("Folder", { Name = "Lobby" }, Glow.folder)
	flames(folder:WaitForChild("ForgeMouth"), 3, 26)
	table.insert(emitters, emitter({
		Texture = SMOKE, Color = ColorSequence.new(rgb(84, 80, 80), rgb(120, 118, 120)), LightInfluence = 0.8, Rate = 5, Size = NumberSequence.new(4, 12),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.2, 0.72), NumberSequenceKeypoint.new(1, 1) }),
		Lifetime = NumberRange.new(4, 7), Speed = NumberRange.new(4, 6), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-12, 12), SpreadAngle = Vector2.new(8, 8),
	}, create("Attachment", { WorldPosition = vec(Bastion.STATIONS.Forge.X, 43.4, -229) }, Workspace.Terrain)))
	buildCrystal(folder:WaitForChild("Crystal"), moving)
	for _, part in folder:GetChildren() do
		if part.Name == "Orb" then
			buildOrb(part, moving)
		end
	end
	for _, emits in emitters do
		emits.Rate = emits:GetAttribute("Rate") * Quality.now.particles
	end
	RunService.PreRender:Connect(move)
	task.spawn(hammer, folder:WaitForChild("Ingot"))
	while true do
		showCache(lamp, sign)
		task.wait(0.5)
	end
end

return Lobby
