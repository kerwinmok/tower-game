-- Trails, dust and afterimages on players' bodies, for you and everyone else.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Shared = game:GetService("ReplicatedStorage").Shared
local Dashes = require(Shared.Dashes)
local Elements = require(Shared.Elements)
local Glow = require(script.Parent.Glow)
local Quality = require(script.Parent.Quality)
local create = require(script.Parent.Create)

local rgb, vec = Color3.fromRGB, Vector3.new
local FLAT = vec(1, 0, 1)

-- The colour and number of afterimages of each dash. Those of the elements bring effects of
-- their own (see ElementFx), so they get no dust or ring here.
local LOOKS = {
	LightDash = { color = Elements.list.Light.color, ghosts = 2, isElement = true },
	FireDash = { color = Elements.list.Fire.color, ghosts = 1, isElement = true },
	RockDash = { color = Elements.list.Rock.color, ghosts = 0, isElement = true },
	Evade = { color = rgb(170, 255, 220), ghosts = 3 },
	Burst = { color = rgb(255, 150, 80), ghosts = 3 },
	Long = { color = rgb(150, 150, 255), ghosts = 5 },
}

local CharacterFx = {}

local rigs = {} -- [character] = its trails and dust

local function newTrail(root, x, top, bottom)
	return create("Trail", {
		Attachment0 = create("Attachment", { Position = vec(x, top, 0.5) }, root),
		Attachment1 = create("Attachment", { Position = vec(x, bottom, 0.5) }, root),
		Lifetime = 0.35,
		LightEmission = 1,
		LightInfluence = 0,
		Color = ColorSequence.new(LOOKS.LightDash.color),
		Transparency = NumberSequence.new(0.65, 1),
		WidthScale = NumberSequence.new(1, 0.2),
		Enabled = false,
	}, root)
end

local function setUp(character)
	local root = character:WaitForChild("HumanoidRootPart", 10)
	if not root then
		return
	end
	local feet = create("Attachment", {}, root)
	local rig = {
		root = root,
		isMine = character == Players.LocalPlayer.Character,
		feet = feet,
		dust = create("ParticleEmitter", {
			Texture = "rbxasset://textures/particles/smoke_main.dds",
			Color = ColorSequence.new(rgb(190, 180, 168)),
			Size = NumberSequence.new(0.8, 3.5),
			Transparency = NumberSequence.new(0.5, 1),
			Lifetime = NumberRange.new(0.3, 0.8),
			Rate = 40,
			Speed = NumberRange.new(5, 12),
			SpreadAngle = Vector2.new(24, 24),
			EmissionDirection = Enum.NormalId.Front,
			Enabled = false,
		}, feet),
		trails = { newTrail(root, -0.7, 1, 0.2), newTrail(root, 0.7, 1, 0.2), newTrail(root, 0, -1.6, -2.4) },
		dashUntil = 0,
	}
	rigs[character] = rig
end

local function watchPlayer(player)
	player.CharacterAdded:Connect(setUp)
	player.CharacterRemoving:Connect(function(character)
		rigs[character] = nil
	end)
	if player.Character then
		task.spawn(setUp, player.Character)
	end
end

local function update()
	local now = os.clock()
	for character, rig in rigs do
		local velocity = rig.root.AssemblyLinearVelocity * FLAT
		local isRunning = character:GetAttribute("Running") == true and velocity.Magnitude > 8
		if rig.dust.Enabled ~= isRunning then
			rig.dust.Enabled = isRunning
			rig.dust.Rate = 40 * Quality.now.particles
		end
		if isRunning then -- kicked up behind them, whichever way they are going
			rig.feet.WorldCFrame = CFrame.lookAlong(rig.root.Position - Vector3.yAxis * 2.8, -velocity.Unit + Vector3.yAxis * 0.45)
		end
		-- Your own running trail would cover the view, but a dash's is worth it.
		local isTrailing = now < rig.dashUntil or (isRunning and not rig.isMine)
		if rig.isTrailing ~= isTrailing then
			rig.isTrailing = isTrailing
			for _, trail in rig.trails do
				trail.Enabled = isTrailing
			end
		end
	end
end

function CharacterFx.dash(character, name)
	local rig, look, dash = rigs[character], LOOKS[name], Dashes.list[name]
	if not rig or not look then
		return
	end
	rig.dashUntil = os.clock() + dash.duration + 0.05
	for _, trail in rig.trails do
		trail.Color = ColorSequence.new(look.color)
	end
	local feet = rig.root.Position - Vector3.yAxis * 2.7
	if not look.isElement then
		Glow.dust(feet, 5 + 2 * look.ghosts, 3, 14, Vector2.new(70, 70))
		Glow.ring(feet + Vector3.yAxis * 0.3, 5 + look.ghosts, 0.7, 0.25, look.color)
	end
	for index = 0, math.ceil(look.ghosts * math.max(Quality.now.particles, 0.4)) - 1 do
		task.delay(index * dash.duration / look.ghosts, function()
			if rigs[character] then
				Glow.ghost(character, look.color, 0.28)
			end
		end)
	end
	if name == "Burst" or name == "Long" then
		Glow.flash(rig.root.Position, look.color, 18, 3, 0.25)
	end
end

function CharacterFx.start()
	Players.PlayerAdded:Connect(watchPlayer)
	for _, player in Players:GetPlayers() do
		watchPlayer(player)
	end
	RunService.PreRender:Connect(update)
end

return CharacterFx
