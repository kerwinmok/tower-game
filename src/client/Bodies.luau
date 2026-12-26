-- Animates every R6 body on this screen: you, other players, enemies, and the people who
-- live in the Bastion (tagged Keeper, with how they stand as their Stance attribute).

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Loadout = require(ReplicatedStorage.Shared.Loadout)
local MobTypes = require(ReplicatedStorage.Shared.MobTypes)
local R6Animator = require(ReplicatedStorage.Shared.R6Animator)
local Frames = require(script.Parent.Frames)
local Quality = require(script.Parent.Quality)
local StoneCoat = require(script.Parent.StoneCoat)
local Sword = require(script.Parent.Sword)

local FULL_DETAIL = 90 -- studs; further away, bodies move at half the frame rate
local STONE_SIZE = Vector3.new(1.42, 1.1, 1.42) -- compared with an arm, to fit over gauntlets
local BEHIND = -0.2 -- how far off to the side still counts as in view

local Bodies = {}

local bodies = {} -- [model] = animator
local swords = {} -- [model] = sword
local sheaths = {} -- [model] = the sheath on the hip
local coats = {} -- [model] = stone around each forearm
local drawnUntil = {} -- [model] = time an ultimate's sword goes away
local connections = {} -- [model] = signals to let go of
local limbo = {} -- [model] = how far an enemy's body has faded away, from 0 to 1
local frame = 0

function Bodies.of(model)
	return model and bodies[model]
end

function Bodies.mine()
	return Bodies.of(Players.LocalPlayer.Character)
end

function Bodies.play(model, name, speed)
	local body = Bodies.of(model)
	if body and name then
		body:play(name, speed)
	elseif body then
		body:stop()
	end
end

function Bodies.hasSword(model)
	return model:GetAttribute("Weapon") == "Katana" or (drawnUntil[model] or 0) > os.clock()
end

local function dropSword(model)
	if swords[model] then
		swords[model]:destroy()
		sheaths[model]:Destroy()
		swords[model], sheaths[model] = nil, nil
	end
end

-- Is this player's weapon coated in stone? Without a sword, that is their fists.
local function wearsStone(model)
	local player = Players:GetPlayerFromCharacter(model)
	return player ~= nil and player:GetAttribute("Stone") ~= nil and not Bodies.hasSword(model)
end

local function refreshCoats(model)
	local wants = bodies[model] ~= nil and wearsStone(model)
	if wants and not coats[model] then
		coats[model] = {}
		for _, name in { "Right Arm", "Left Arm" } do
			local arm = model:FindFirstChild(name)
			if arm then
				local coat = StoneCoat.new(model, false, STONE_SIZE)
				coat:weldTo(arm)
				table.insert(coats[model], coat)
			end
		end
	elseif not wants and coats[model] then
		for _, coat in coats[model] do
			coat:destroy()
		end
		coats[model] = nil
	end
end

local function refreshSword(model)
	refreshCoats(model)
	local body = bodies[model]
	local wants = body ~= nil and Bodies.hasSword(model)
	if body then
		local mob = CollectionService:HasTag(model, "Mob") and MobTypes[model.Name]
		local weapon, form = model:GetAttribute("Weapon"), model:GetAttribute("Form")
		local stance = model:GetAttribute("Stance")
		body.stance = if mob then mob.stance or "Fists" elseif stance then stance elseif wants and weapon ~= "Katana" then "Katana" else Loadout.of(weapon, form).stance
		body.isArmed = stance ~= nil or mob and mob.stance ~= nil or false
	end
	if wants and not swords[model] then
		local arm = model:FindFirstChild("Right Arm")
		if arm then
			swords[model] = Sword.new(model, false, 1, model)
			swords[model]:weldTo(arm)
			sheaths[model] = Sword.sheath(model, model.Torso)
		end
	elseif not wants and swords[model] then
		dropSword(model)
	end
end

-- Puts the katana in someone's hand for a moment, whatever they were holding.
function Bodies.drawSword(model, duration)
	drawnUntil[model] = os.clock() + duration
	refreshSword(model)
	task.delay(duration + 0.02, function()
		if (drawnUntil[model] or 0) <= os.clock() then
			drawnUntil[model] = nil
			refreshSword(model)
		end
	end)
end

function Bodies.putAwaySword(model)
	drawnUntil[model] = nil
	refreshSword(model)
end

function Bodies.swish(model, duration)
	if swords[model] then
		swords[model]:swish(duration)
	end
end

function Bodies.remove(model)
	bodies[model] = nil
	drawnUntil[model] = nil
	for _, connection in connections[model] or {} do
		connection:Disconnect()
	end
	connections[model] = nil
	dropSword(model)
	refreshCoats(model)
end

local function setFade(model, amount)
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") or part:IsA("Decal") then
			part.LocalTransparencyModifier = amount
		end
	end
end

--[[
	Hides enemies standing between a camera shot and what it shows, or right
	next to that. Called every frame while a shot plays, and once with nothing to
	bring them all back.
]]
function Bodies.clearView(from, to)
	for model, body in bodies do
		local isBlocking = false
		if from and CollectionService:HasTag(model, "Mob") then
			local line, offset = to - from, body.root.Position - from
			local along = math.clamp(offset:Dot(line) / line:Dot(line), 0, 1)
			isBlocking = (offset - line * along).Magnitude < 6.5 + 2 * body.scale
		end
		if (body.isUnseen or false) ~= isBlocking then
			body.isUnseen = isBlocking
			setFade(model, if isBlocking then 1 else limbo[model] or 0)
		end
	end
end

-- Lets a beaten enemy fade out just before its body is taken away.
function Bodies.fadeOut(model, after)
	limbo[model] = 0
	task.delay(math.max(after - 0.5, 0), function()
		if not limbo[model] then
			return
		end
		Frames.run(0.45, function(progress)
			if limbo[model] then
				limbo[model] = progress
				if not (bodies[model] and bodies[model].isUnseen) then
					setFade(model, progress)
				end
			end
		end)
	end)
end

local function add(model)
	-- The parts of a new body can arrive a moment after the body itself.
	local deadline = os.clock() + 8
	local body
	repeat
		body = R6Animator.new(model)
		if not body then
			task.wait(0.05)
		end
	until body or os.clock() > deadline or not model.Parent
	if not body or not model.Parent then
		return
	end
	Bodies.remove(model)
	if limbo[model] then -- a body being used again
		limbo[model] = nil
		setFade(model, 0)
	end
	bodies[model] = body
	body.isRunning = model:GetAttribute("Running") == true
	body.isDown = model:GetAttribute("Down") == true
	connections[model] = {
		model:GetAttributeChangedSignal("Weapon"):Connect(function()
			refreshSword(model)
		end),
		model:GetAttributeChangedSignal("Form"):Connect(function()
			refreshSword(model)
		end),
		model:GetAttributeChangedSignal("Running"):Connect(function()
			body.isRunning = model:GetAttribute("Running") == true
		end),
		model:GetAttributeChangedSignal("Down"):Connect(function()
			body.isDown = model:GetAttribute("Down") == true
			body:reset()
		end),
	}
	refreshSword(model)
end

local function watchPlayer(player)
	for _, name in Sword.LOOKS do
		player:GetAttributeChangedSignal(name):Connect(function()
			if player.Character then
				dropSword(player.Character)
				refreshSword(player.Character)
			end
		end)
	end
	player.CharacterAdded:Connect(add)
	player.CharacterRemoving:Connect(Bodies.remove)
	if player.Character then
		task.spawn(add, player.Character)
	end
end

local function step(dt)
	frame += 1
	local camera = Workspace.CurrentCamera.CFrame
	local mine = Players.LocalPlayer.Character
	local index = 0
	for model, body in bodies do
		index += 1
		if not body.root.Parent then
			Bodies.remove(model)
			continue
		elseif body.isDown then
			continue
		end
		-- Distant bodies take turns, and those out of view barely move at all.
		local every = 1
		if model ~= mine then
			local offset = body.root.Position - camera.Position
			local distance = offset.Magnitude
			if distance > Quality.now.bodies then
				continue
			elseif distance > 20 and offset.Unit:Dot(camera.LookVector) < BEHIND then
				every = 6
			elseif distance > FULL_DETAIL then
				every = 2
			end
		end
		body.waited = (body.waited or 0) + dt
		if (frame + index) % every == 0 then
			body:step(body.waited)
			body.waited = 0
		end
	end
end

function Bodies.start()
	Players.PlayerAdded:Connect(watchPlayer)
	for _, player in Players:GetPlayers() do
		watchPlayer(player)
	end
	for _, tag in { "Mob", "Keeper" } do
		CollectionService:GetInstanceAddedSignal(tag):Connect(add)
		CollectionService:GetInstanceRemovedSignal(tag):Connect(Bodies.remove)
		for _, model in CollectionService:GetTagged(tag) do
			task.spawn(add, model)
		end
	end
	RunService.PreSimulation:Connect(step)
end

return Bodies
