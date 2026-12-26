--[[
	Gives every player a body wearing their own avatar. Its fifteen parts have the square
	shape and the size of the classic body with six, whatever the avatar looks like: that is
	this game's style, and it keeps everybody just as easy to hit.

	The body is kept after a knock-out: it goes limp, then stands up again at the
	start. A new body would freeze that player's screen for a moment.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Bastion = require(ReplicatedStorage.Shared.Bastion)
local Catalog = require(ReplicatedStorage.Shared.Catalog)
local Limbs = require(ReplicatedStorage.Shared.Limbs)
local Broadcast = require(script.Parent.Broadcast)
local Guard = require(script.Parent.Guard)
local Loadouts = require(script.Parent.Loadouts)
local Outfit = require(script.Parent.Outfit)
local Profile = require(script.Parent.Profile)
local Progression = require(script.Parent.Progression)
local Ragdoll = require(script.Parent.Ragdoll)
local Safe = require(script.Parent.Safe)
local SquareBody = require(script.Parent.SquareBody)
local Style = require(script.Parent.Style)
local Training = require(script.Parent.Training)
local Vitals = require(script.Parent.Vitals)
local Wallet = require(script.Parent.Wallet)

local REGEN_DELAY = 6 -- seconds without being hurt
local REGEN_PER_SECOND = 0.02 -- of full health
local WIND_EVERY = 120 -- seconds between uses of the Second Wind armor
local WIND_HEALTH = 0.25
local LOST_FOR = 4 -- seconds without a usable body before getting a new one
local RIG = Enum.HumanoidRigType.R15
-- Everyone has these limbs, in the proportions of the classic body.
local SQUARE = { Torso = 0, LeftArm = 0, RightArm = 0, LeftLeg = 0, RightLeg = 0, BodyTypeScale = 0, ProportionScale = 0, HeightScale = 0.95, WidthScale = 1, DepthScale = 1, HeadScale = 1 }

local Characters = {}

-- Set by Main: where a player should come back, given where they were knocked out, if they were.
Characters.spawnPoint = nil
-- Set by Combat: called when an attack is dodged.
Characters.onDodged = nil
-- Set by Abilities: called with every new life, and whether they gave up the last one.
Characters.onStood = nil
-- Set by Travel: called once, when someone who just joined is standing.
Characters.onJoined = nil

local lastHurt = {}
local immuneUntil = {}
local windAt = {} -- when Second Wind can save them again
local missingSince = {}
local spawning = {}
local fellAt = {} -- where they were knocked out
local gaveUp = {} -- those who went down by choice, with the reset button

local function attempt(times, fn, ...)
	for try = 1, times do
		local ok, result = pcall(fn, ...)
		if ok then
			return result
		elseif try < times then
			task.wait(0.5 * try)
		end
	end
	return nil
end

local function buildBody(player)
	local description = attempt(3, Players.GetHumanoidDescriptionFromUserIdAsync, Players, player.UserId)
		or Instance.new("HumanoidDescription") -- test players have no avatar
	for name, value in SQUARE do
		description[name] = value
	end
	local body = attempt(3, Players.CreateHumanoidModelFromDescriptionAsync, Players, description, RIG)
	local humanoid = body and body:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.RigType ~= RIG or not body:FindFirstChild("UpperTorso") then
		body = SquareBody()
		humanoid = body:FindFirstChildOfClass("Humanoid")
	end
	local animate = body:FindFirstChild("Animate")
	if animate then
		animate:Destroy() -- bodies are animated by the client's Bodies module
	end
	humanoid.BreakJointsOnDeath = false
	humanoid.UseJumpPower = false
	humanoid.JumpHeight = 9
	humanoid.WalkSpeed = Catalog.runSpeed({})
	humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	body.PrimaryPart = body.HumanoidRootPart -- it starts as the head, which would put the feet underground
	body.Name = player.Name
	Limbs.addMounts(body)
	Ragdoll.rig(body)
	Safe.call("Outfit", Outfit.dress, player, body)
	return body
end

-- The root and humanoid of a player who is up and able to act.
-- Seconds since anything last hurt them.
function Characters.sinceHurt(player)
	return os.clock() - (lastHurt[player] or -math.huge)
end

function Characters.rootOf(player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid and humanoid.Health > 0 and not character:GetAttribute("Down") then
		return character:FindFirstChild("HumanoidRootPart"), humanoid
	end
	return nil
end

-- Every server-side move goes through here, so the movement check expects it.
function Characters.place(player, cframe)
	if player.Character then
		Guard.moved(player, cframe)
		player.Character:PivotTo(cframe)
	end
end

-- The same, for arriving somewhere new: the camera turns to face the right way.
function Characters.arrive(player, cframe)
	Characters.place(player, cframe)
	Broadcast.to(player, "arrived", cframe.LookVector)
end

local function standUp(player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return
	end
	Ragdoll.set(character, false)
	humanoid.MaxHealth = Progression.stats(player).maxHealth
	humanoid.Health = humanoid.MaxHealth
	for _, part in character:GetChildren() do
		if part:IsA("BasePart") then
			part.AssemblyLinearVelocity, part.AssemblyAngularVelocity = Vector3.zero, Vector3.zero
		end
	end
	character:SetAttribute("Running", nil)
	lastHurt[player] = nil
	Vitals.fill(player)
	Characters.arrive(player, Characters.spawnPoint(player, fellAt[player]))
	fellAt[player] = nil
	Characters.makeImmune(player, 1.5)
	Characters.onStood(player, gaveUp[player] == true)
	gaveUp[player] = nil
end

function Characters.knockOut(player, knock, byChoice)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not humanoid or not root or character:GetAttribute("Down") then
		return
	end
	Vitals.setRunning(player, false)
	gaveUp[player] = byChoice
	Loadouts.reset(player)
	Ragdoll.set(character, true) -- first, or the empty health bar would knock them out once more
	humanoid.Health = 0
	fellAt[player] = root.Position
	Broadcast.at(root.Position, "down", character, knock or Vector3.zero)
	task.delay(Players.RespawnTime, function()
		if player.Character == character and player.Parent == Players then
			Safe.call("Stand up", standUp, player)
		end
	end)
end

-- Builds a body from nothing. Only needed on joining, or if the old one is lost.
function Characters.spawn(player)
	if spawning[player] then
		return
	end
	spawning[player] = true
	local ok, body = Safe.call("Build body", buildBody, player)
	spawning[player] = nil
	if not ok or player.Parent ~= Players then
		return
	end
	local old = player.Character
	local humanoid = body:FindFirstChildOfClass("Humanoid")
	humanoid:SetStateEnabled(Enum.HumanoidStateType.Dead, false)
	body:SetAttribute("Weapon", Progression.weapon(player))
	body:PivotTo(Characters.spawnPoint(player))
	player.Character = body
	body.Parent = Workspace
	if old then
		old:Destroy()
	end
	standUp(player)
	-- Catches anything that empties the health bar without going through hurt.
	humanoid.HealthChanged:Connect(function(health)
		if health <= 0 then
			Characters.knockOut(player)
		end
	end)
end

function Characters.makeImmune(player, duration)
	immuneUntil[player] = math.max(immuneUntil[player] or 0, os.clock() + duration)
end

function Characters.isImmune(player)
	return os.clock() < (immuneUntil[player] or 0)
end

function Characters.heal(player, share)
	local root, humanoid = Characters.rootOf(player)
	if root then
		humanoid.Health = math.min(humanoid.Health + humanoid.MaxHealth * share, humanoid.MaxHealth)
	end
end

-- Returns false if the player dodged it.
function Characters.hurt(player, damage, knock, by, isCrit)
	local root, humanoid = Characters.rootOf(player)
	if not root or (player:GetAttribute("Area") == 0 and Bastion.contains(root.Position)) then
		return false
	end
	if Characters.isImmune(player) then
		Broadcast.at(root.Position, "dodged", player.Character)
		Characters.onDodged(player)
		return false
	end
	damage *= 100 / (100 + Progression.stats(player).defense)
	lastHurt[player] = os.clock()
	Style.hurt(player)
	Guard.expect(player, knock.Magnitude)
	Broadcast.at(root.Position, "hurt", player.Character, damage, knock, isCrit, by)
	if damage >= humanoid.Health and os.clock() > (windAt[player] or 0) and Progression.special(player, "Body") then
		windAt[player] = os.clock() + WIND_EVERY
		humanoid.Health = humanoid.MaxHealth * WIND_HEALTH
		Characters.makeImmune(player, 1.5)
		Broadcast.at(root.Position, "secondWind", player.Character)
	elseif damage >= humanoid.Health then
		Characters.knockOut(player, knock)
	else
		humanoid.Health -= damage
	end
	return true
end

local function onStats(player, heal)
	local root, humanoid = Characters.rootOf(player)
	if root then
		local share = humanoid.Health / humanoid.MaxHealth
		humanoid.MaxHealth = Progression.stats(player).maxHealth
		humanoid.Health = humanoid.MaxHealth * (if heal then 1 else share)
	end
	if heal then
		Vitals.fill(player)
	else
		Vitals.refresh(player)
	end
end

local function onPlayer(player)
	if Progression.setUp(player) then
		Wallet.setUp(player)
		Training.setUp(player)
		Vitals.setUp(player)
		player:GetAttributeChangedSignal("Element"):Connect(function()
			Outfit.retint(player)
		end)
		Characters.spawn(player)
		if player.Parent == Players then
			Characters.onJoined(player)
		end
	end
end

local function onLeaving(player)
	if player.Character then
		player.Character:Destroy()
	end
	lastHurt[player], immuneUntil[player], missingSince[player], spawning[player], windAt[player], gaveUp[player] = nil, nil, nil, nil, nil, nil
	Safe.call("Leaving save", Profile.release, player)
	Progression.forget(player)
end

local function upkeep(dt)
	local now = os.clock()
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local isWhole = character and character.Parent and character:FindFirstChild("HumanoidRootPart")
			and character:FindFirstChildOfClass("Humanoid")
		if isWhole then
			missingSince[player] = nil
			local root, humanoid = Characters.rootOf(player)
			if root and humanoid.Health < humanoid.MaxHealth and now - (lastHurt[player] or 0) > REGEN_DELAY then
				humanoid.Health = math.min(humanoid.Health + humanoid.MaxHealth * REGEN_PER_SECOND * (1 + Progression.stats(player).mending) * dt, humanoid.MaxHealth)
			end
		elseif Profile.get(player) then
			-- Fell out of the world, or something deleted the body.
			missingSince[player] = missingSince[player] or now
			if now - missingSince[player] > LOST_FOR then
				missingSince[player] = nil
				task.spawn(Characters.spawn, player)
			end
		end
	end
end

function Characters.start()
	Progression.onStats = onStats
	Players.CharacterAutoLoads = false
	Players.PlayerAdded:Connect(onPlayer)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayer, player)
	end
	Players.PlayerRemoving:Connect(onLeaving)
	Safe.loop("Characters", 0.25, upkeep)
end

return Characters
