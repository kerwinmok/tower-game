--[[
	The bow as everyone sees it: Longwatch, a compound bow taller than most enemies. Matt
	metal and ceramic, two bending limbs with a wheel at each end, and a string and arrow of
	light in the colour of its owner's element.

	It is laid out around its grip, pointing along -Z with +Y up, in studs.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Elements = require(ReplicatedStorage.Shared.Elements)
local Limbs = require(ReplicatedStorage.Shared.Limbs)
local Shapes = require(ReplicatedStorage.Shared.Shapes)
local Actor = require(script.Parent.Actor)
local BowState = require(script.Parent.BowState)
local Glow = require(script.Parent.Glow)
local Quality = require(script.Parent.Quality)
local View = require(script.Parent.View)
local ViewModel = require(script.Parent.ViewModel)
local create = require(script.Parent.Create)

local vec, rgb = Vector3.new, Color3.fromRGB
local METAL, MATT, NEON = Enum.Material.Metal, Enum.Material.SmoothPlastic, Enum.Material.Neon
local DARK, CERAMIC, TITANIUM, PRIME = rgb(30, 32, 37), rgb(54, 58, 66), rgb(122, 128, 138), rgb(168, 160, 142)
local STRING_AT = 0.62 -- how far behind the grip the string rests
local DRAW = 1.55 -- how much further it is pulled at a full draw
local BEND = math.rad(15) -- of each limb, fully drawn
local HINGE = vec(0, 1.3, -0.3)
local TIP = vec(0, 2.62, 0.5) -- where the string meets the upper wheel
local HAND = CFrame.new(0, -1, 0) * CFrame.Angles(-math.pi / 2, 0, 0) -- the grip, seen from the left arm

local function turn(x, y, z)
	return CFrame.Angles(math.rad(x), math.rad(y), math.rad(z))
end

-- shape, size, place, colour, material, and what it moves with: the riser, or a limb. Everything
-- on a limb is mirrored for the lower one, and so is what says both.
local PIECES = {
	{ "octo", vec(0.27, 0.8, 0.36), CFrame.new(0, 0, 0.02), DARK, MATT },
	{ "octo", vec(0.3, 0.12, 0.42), CFrame.new(0, 0.42, 0), TITANIUM, METAL, both = true },
	{ "taper", vec(0.3, 1.02, 0.5), CFrame.new(0, 0.88, -0.17) * turn(8, 0, 180), CERAMIC, MATT, both = true },
	{ "octo", vec(0.36, 0.62, 0.2), CFrame.new(0, 0.86, -0.42) * turn(8, 0, 0), TITANIUM, METAL, both = true },
	{ "block", vec(0.05, 0.5, 0.03), CFrame.new(0, 0.86, -0.535) * turn(8, 0, 0), "trim", NEON, both = true },
	{ "octo", vec(0.42, 0.3, 0.36), CFrame.new(0, 1.32, -0.28) * turn(-14, 0, 0), DARK, METAL, both = true },
	{ "rod", vec(0.4, 0.16, 0.16), CFrame.new(0, 1.32, -0.28), TITANIUM, METAL, both = true },
	{ "rod", vec(1.3, 0.11, 0.11), CFrame.new(0, -0.5, -0.95) * turn(0, 90, 0), DARK, METAL },
	{ "rod", vec(0.3, 0.22, 0.22), CFrame.new(0, -0.5, -1.62) * turn(0, 90, 0), TITANIUM, METAL },
	{ "block", vec(0.05, 0.05, 0.5), CFrame.new(-0.2, 0.52, -0.3), DARK, METAL }, -- the sight
	{ "block", vec(0.03, 0.2, 0.03), CFrame.new(-0.2, 0.64, -0.52), "accent", NEON },
	-- Limbs: two thin blades side by side, a bright edge, and the wheel.
	{ "block", vec(0.08, 1.12, 0.19), CFrame.new(0.11, 1.86, -0.12) * turn(20, 0, 0), CERAMIC, MATT, limb = true },
	{ "block", vec(0.08, 1.12, 0.19), CFrame.new(-0.11, 1.86, -0.12) * turn(20, 0, 0), CERAMIC, MATT, limb = true },
	{ "octo", vec(0.34, 0.24, 0.26), CFrame.new(0, 1.62, -0.2) * turn(20, 0, 0), TITANIUM, METAL, limb = true },
	{ "block", vec(0.05, 0.9, 0.03), CFrame.new(0, 1.92, -0.19) * turn(20, 0, 0), "trim", NEON, limb = true },
	{ "block", vec(0.24, 0.62, 0.13), CFrame.new(0, 2.5, 0.27) * turn(42, 0, 0), DARK, MATT, limb = true },
	{ "rod", vec(0.14, 0.62, 0.62), CFrame.new(0, 2.6, 0.42), TITANIUM, METAL, limb = true },
	{ "rod", vec(0.17, 0.4, 0.4), CFrame.new(0, 2.6, 0.42), DARK, METAL, limb = true },
	{ "rod", vec(0.19, 0.15, 0.15), CFrame.new(0, 2.6, 0.42), "accent", NEON, limb = true },
}
local ARROW = {
	{ "rod", vec(2.5, 0.05, 0.05), CFrame.new(0, 0, -1.25) * turn(0, 90, 0), "trim", NEON },
	{ "taper", vec(0.2, 0.46, 0.2), CFrame.new(0, 0, -2.62) * turn(90, 0, 0), "pale", NEON },
}

local BowRig = {}

local rigs = {} -- [model] = rig

local function mirrored(frame)
	local position, look, up = frame.Position, frame.LookVector, frame.UpVector
	local flip = vec(1, -1, 1)
	return CFrame.lookAlong(position * flip, look * flip, up * flip)
end

local function newRig(model, player)
	local folder = create("Model", { Name = "Bow" }, Glow.folder)
	local rig = { model = model, player = player, folder = folder, pieces = {}, scale = 1, glow = {} }
	local function add(list, piece, frame, side)
		local tint = piece[4]
		local part = Shapes.part(piece[1], piece[2], { Name = "BowPart", Material = piece[5], Color = if type(tint) == "string" then DARK else tint, CastShadow = piece[5] ~= NEON }, nil)
		part.Parent = folder
		table.insert(list, { part = part, size = piece[2], frame = frame, side = side, limb = piece.limb, tint = tint })
	end
	for _, piece in PIECES do
		add(rig.pieces, piece, piece[3], 1)
		if piece.limb or piece.both then
			add(rig.pieces, piece, mirrored(piece[3]), -1)
		end
	end
	rig.arrow = {}
	for _, piece in ARROW do
		add(rig.arrow, piece, piece[3], 1)
	end
	-- The string runs from wheel to wheel through wherever the hand has it.
	rig.spots = create("Part", { Name = "String", Transparency = 1, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Size = Vector3.one * 0.05 }, folder)
	rig.top, rig.nock, rig.bottom = create("Attachment", {}, rig.spots), create("Attachment", {}, rig.spots), create("Attachment", {}, rig.spots)
	rig.strings = {}
	for index, ends in { { rig.top, rig.nock }, { rig.nock, rig.bottom } } do
		rig.strings[index] = create("Beam", {
			Attachment0 = ends[1], Attachment1 = ends[2], FaceCamera = true, Segments = 1, LightEmission = 0.9, LightInfluence = 0, Brightness = 2,
			Width0 = 0.05, Width1 = 0.05, Transparency = NumberSequence.new(0.1),
		}, rig.spots)
	end
	rig.sparks = create("ParticleEmitter", {
		Texture = "rbxasset://textures/particles/sparkles_main.dds", LightEmission = 1, LightInfluence = 0, Brightness = 3, Size = NumberSequence.new(0.22, 0),
		Lifetime = NumberRange.new(0.15, 0.35), Rate = 0, Speed = NumberRange.new(0.6, 2.4), SpreadAngle = Vector2.new(180, 180), LockedToPart = true,
	}, rig.nock)
	return rig
end

local function resize(rig, scale)
	rig.scale = scale
	for _, list in { rig.pieces, rig.arrow } do
		for _, piece in list do
			piece.part.Size = piece.size * scale
			piece.part.CastShadow = scale == 1 and piece.part.Material ~= NEON
		end
	end
	for _, beam in rig.strings do
		beam.Width0, beam.Width1 = 0.055 * scale, 0.055 * scale
	end
	rig.sparks.Size = NumberSequence.new(0.22 * scale, 0)
end

local function paint(rig, element, isPrime)
	rig.element, rig.isPrime = element, isPrime
	for _, list in { rig.pieces, rig.arrow } do
		for _, piece in list do
			if piece.tint == "trim" then
				piece.part.Color = element.trim
			elseif piece.tint == "accent" then
				piece.part.Color = element.accent
			elseif piece.tint == "pale" then
				piece.part.Color = element.pale
			elseif piece.tint == TITANIUM and isPrime then
				piece.part.Color = PRIME
			end
		end
	end
	for _, beam in rig.strings do
		beam.Color = ColorSequence.new(element.color)
	end
	rig.sparks.Color = ColorSequence.new(element.pale, element.color)
end

-- Where the bow is held, and how big it is there.
local function gripOf(rig, state)
	local actor = Actor.of(rig.model)
	if actor then
		return Limbs.mount(actor.model, "Left Arm").CFrame * HAND, 1
	elseif rig.player == Players.LocalPlayer and View.firstPerson then
		return ViewModel.bow, ViewModel.BOW_SCALE
	end
	local grip = Limbs.mount(rig.model, "Left Arm").CFrame * HAND
	return grip * CFrame.Angles(0, 0, -math.rad(78) * state.flat), 1
end

local function step(rig)
	local state = BowState.of(rig.model)
	local grip, scale = gripOf(rig, state)
	local isShown = grip ~= nil and (Workspace.CurrentCamera.CFrame.Position - grip.Position).Magnitude < Quality.now.bodies
	if rig.isShown ~= isShown then
		rig.isShown = isShown
		rig.folder.Parent = if isShown then Glow.folder else nil
	end
	if not isShown then
		return
	end
	local element = Elements.of(rig.player:GetAttribute("Element"))
	local isPrime = (rig.player:GetAttribute("BowRank") or 0) >= 5
	if rig.element ~= element or rig.isPrime ~= isPrime then
		paint(rig, element, isPrime)
	end
	if rig.scale ~= scale then
		resize(rig, scale)
	end

	local parts, frames = {}, {}
	local function place(piece, frame)
		table.insert(parts, piece.part)
		table.insert(frames, grip * (frame.Rotation + frame.Position * scale))
	end
	local bend = CFrame.new(HINGE) * CFrame.Angles(BEND * state.draw, 0, 0) * CFrame.new(-HINGE)
	local lower = CFrame.new(HINGE * vec(1, -1, 1)) * CFrame.Angles(-BEND * state.draw, 0, 0) * CFrame.new(-HINGE * vec(1, -1, 1))
	for _, piece in rig.pieces do
		place(piece, if not piece.limb then piece.frame elseif piece.side > 0 then bend * piece.frame else lower * piece.frame)
	end
	local nock = vec(0, 0, STRING_AT + DRAW * state.draw)
	for _, piece in rig.arrow do
		piece.part.Transparency = if state.nocked then 0 else 1
		place(piece, CFrame.new(nock + vec(0, 0.02, 0)) * piece.frame)
	end
	Workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	rig.spots.CFrame = grip
	rig.top.Position, rig.bottom.Position, rig.nock.Position = (bend * TIP) * scale, (lower * (TIP * vec(1, -1, 1))) * scale, nock * scale
	rig.sparks.Rate = if state.nocked then 40 * state.draw * Quality.now.particles else 0
end

local function isHolding(model)
	return model:GetAttribute("Weapon") == "Bow" and not model:GetAttribute("Down") and Limbs.mount(model, "Left Arm") ~= nil and Limbs.mount(model, "Torso") ~= nil
end

-- A bow that nobody holds. Returns { [part] = where it is from the middle }.
function BowRig.display(parent, element)
	Shapes.load()
	local pieces = {}
	local function add(shape, size, color, material, frame)
		if type(color) == "string" then
			color = if color == "trim" then element.trim else element.accent
		end
		pieces[Shapes.part(shape, size, { Name = "BowPart", Material = material, Color = color, Parent = parent })] = frame
	end
	for _, piece in PIECES do
		add(piece[1], piece[2], piece[4], piece[5], piece[3])
		if piece.limb or piece.both then
			add(piece[1], piece[2], piece[4], piece[5], mirrored(piece[3]))
		end
	end
	local nock = vec(0, 0, STRING_AT)
	local string = CFrame.lookAt((TIP + nock) / 2, TIP)
	for _, frame in { string, mirrored(string) } do
		add("block", vec(0.04, 0.04, (TIP - nock).Magnitude), "trim", NEON, frame)
	end
	return pieces
end

function BowRig.start()
	local isReady = false
	task.spawn(function()
		Shapes.load()
		isReady = true
	end)
	-- Once the arms are where they will be drawn.
	RunService:BindToRenderStep("Bows", Enum.RenderPriority.Camera.Value + 3, function()
		if not isReady then
			return
		end
		for _, player in Players:GetPlayers() do
			local model = player.Character
			if model and model.Parent and not rigs[model] and isHolding(model) then
				rigs[model] = newRig(model, player)
			end
		end
		for model, rig in rigs do
			if model.Parent and rig.player.Parent and isHolding(model) then
				step(rig)
			else
				rig.folder:Destroy()
				rigs[model] = nil
				BowState.stop(model)
			end
		end
	end)
end

return BowRig
