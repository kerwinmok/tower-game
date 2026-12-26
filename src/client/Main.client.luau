-- Starts every client system and passes server messages to the right one.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local Workspace = game:GetService("Workspace")

ReplicatedStorage:WaitForChild("Shared")
local remotes = ReplicatedStorage:WaitForChild("Remotes")
for _, name in { "Map", "Debris", "Mobs", "Barriers" } do
	Workspace:WaitForChild(name)
end

local Catalog = require(ReplicatedStorage.Shared.Catalog)
local Elements = require(ReplicatedStorage.Shared.Elements)
local Enchants = require(ReplicatedStorage.Shared.Enchants)
local Floors = require(ReplicatedStorage.Shared.Floors)
local Gear = require(ReplicatedStorage.Shared.Gear)
local GearModel = require(ReplicatedStorage.Shared.GearModel)
local Loadout = require(ReplicatedStorage.Shared.Loadout)
local Mastery = require(ReplicatedStorage.Shared.Mastery)
local SettingsInfo = require(ReplicatedStorage.Shared.SettingsInfo)
local Sprawl = require(ReplicatedStorage.Shared.Sprawl)
local TestStages = require(ReplicatedStorage.Shared.TestStages)
local Client = script.Parent
local Abilities = require(Client.Abilities)
local ActionState = require(Client.ActionState)
local Actor = require(Client.Actor)
local Arsenal = require(Client.Arsenal)
local Blade = require(Client.Blade)
local Bodies = require(Client.Bodies)
local Bow = require(Client.Bow)
local BowRig = require(Client.BowRig)
local CameraFx = require(Client.CameraFx)
local Carry = require(Client.Carry)
local CharacterFx = require(Client.CharacterFx)
local Cinema = require(Client.Cinema)
local Combo = require(Client.Combo)
local Crosshair = require(Client.Crosshair)
local Dash = require(Client.Dash)
local Data = require(Client.Data)
local Duel = require(Client.hud.Duel)
local Drops = require(Client.Drops)
local Element = require(Client.Element)
local ElementFx = require(Client.ElementFx)
local FireFx = require(Client.FireFx)
local FarCity = require(Client.FarCity)
local Fists = require(Client.Fists)
local Frames = require(Client.Frames)
local GadgetFx = require(Client.GadgetFx)
local GearFx = require(Client.GearFx)
local Glow = require(Client.Glow)
local Hud = require(Client.Hud)
local ImpactFrames = require(Client.ImpactFrames)
local Keybinds = require(Client.Keybinds)
local Lobby = require(Client.Lobby)
local Menu = require(Client.Menu)
local MobFx = require(Client.MobFx)
local Mood = require(Client.Mood)
local Music = require(Client.Music)
local Nameplates = require(Client.Nameplates)
local Pool = require(Client.Pool)
local Quality = require(Client.Quality)
local RingRig = require(Client.RingRig)
local Rings = require(Client.Rings)
local Run = require(Client.Run)
local Settings = require(Client.Settings)
local Sfx = require(Client.Sfx)
local Smear = require(Client.Smear)
local Slam = require(Client.Slam)
local Slash = require(Client.Slash)
local Striker = require(Client.Striker)
local Ui = require(Client.Ui)
local Ultimate = require(Client.Ultimate)
local Throw = require(Client.Throw)
local Timber = require(Client.Timber)
local TravelScreen = require(Client.TravelScreen)
local View = require(Client.View)
local ViewModel = require(Client.ViewModel)
local Weave = require(Client.Weave)
local WorldFx = require(Client.WorldFx)
local Zone = require(Client.Zone)

local player = Players.LocalPlayer
local rgb = Color3.fromRGB

TravelScreen.arrive()
Settings.start()
Data.start()
Frames.start()
Quality.start()
Sfx.start()
Abilities.start()
ActionState.start()
Bodies.start()
CharacterFx.start()
Cinema.start()
CameraFx.start()
View.start()
Carry.start()
ViewModel.start()
Actor.start()
GearFx.start()
ElementFx.start()
RingRig.start()
BowRig.start()
ImpactFrames.start()
Smear.start()
Mood.start()
Zone.start()
Hud.build()
Keybinds.start(Hud.buttons)
Nameplates.start(player:WaitForChild("PlayerGui"))
Run.start()
Combo.start()
Striker.start()
Rings.start()
Blade.start()
Bow.start()
Hud.start()
Menu.start()
Menu.addPage("World", "Map", "Map", require(Client.pages.MapPage))
Menu.addPage("Tower Hub", "Floors", "Floors", require(Client.pages.FloorsPage))
Menu.addPage("Armory", "Loadout", "Loadout", require(Client.pages.LoadoutPage))
Menu.addPage("Armory", "Upgrades", "Upgrades", require(Client.pages.ShopPage))
Menu.addPage("Armory", "Elements", "Elements", require(Client.pages.ElementPage))
Menu.addPage("Armory", "Gear", "Gear", require(Client.pages.GearPage))
Menu.addPage("Armory", "Forge", "Forge", require(Client.pages.ForgePage))
Menu.addPage("Armory", "Enchant", "Enchant", require(Client.pages.EnchantPage))
Menu.addPage("Armory", "Stats", "Stats", require(Client.pages.StatsPage))
for _, tab in SettingsInfo.TABS do
	Menu.addPage("Settings", tab.key, tab.title, require(Client.pages.SettingsPage)(tab))
end
Data.onChange(Menu.refresh)
player:GetAttributeChangedSignal("Shards"):Connect(Menu.refresh)
for _, track in Mastery.ORDER do
	player:GetAttributeChangedSignal("Mastery" .. track):Connect(Menu.refresh)
end
Music.start()
Timber.start()
FarCity.start()
task.spawn(Lobby.start)
task.spawn(GadgetFx.start)
task.spawn(Pool.fill)

-- Controls -----------------------------------------------------------------------

local actions = Keybinds.actions

-- The three that are clicked for a combo and held for a heavy hit.
for name, striker in { Fists = Fists, Rings = Rings.striker, Blade = Blade.striker } do
	Arsenal.attack(name, {
		press = function()
			striker:press()
		end,
		release = function()
			striker:release()
		end,
		cancel = function()
			striker:cancel()
		end,
	})
end
Arsenal.attack("Katana", { press = Slash.press, release = Slash.release, cancel = Slash.release })
Arsenal.attack("Bow", { press = Bow.press, release = Bow.release, cancel = Bow.cancel })
Arsenal.skill("Slam", Slam.use)
Arsenal.skill("WorldStance", Slash.toggle)
Arsenal.skill("RingBlade", Blade.toggle)
Arsenal.skill("RingOrbit", Rings.orbit)
Arsenal.skill("BowVolley", Bow.volley)
Arsenal.skill("BowRain", Bow.rain)
Arsenal.skill("BowHorizon", Bow.horizon)
for _, name in { "ThousandCuts", "WorldEnder", "RingFall" } do
	Arsenal.skill(name, function()
		Ultimate.use(name)
	end)
end
Arsenal.start()

actions.Attack.Pressed:Connect(Arsenal.press)
actions.Attack.Released:Connect(Arsenal.release)
actions.Weave.Pressed:Connect(function()
	Combo.press("weave", Weave.use, Weave.left)
end)
actions.Dash.Pressed:Connect(function()
	Combo.press("dash", Dash.use)
end)
actions.NextDash.Pressed:Connect(function()
	local dash = Dash.next()
	if dash then
		Hud.toast("Dash: " .. dash, Ui.BLUE)
	end
end)
actions.Element.Pressed:Connect(function()
	Combo.press("skill", Element.use)
end)
actions.PvP.Pressed:Connect(Duel.toggle)
for _, slot in { "Skill1", "Skill2", "Ultimate" } do
	actions[slot].Pressed:Connect(function()
		Arsenal.use(slot)
	end)
end
for _, name in Loadout.ORDER do
	actions[name].Pressed:Connect(function()
		Arsenal.hold(name)
	end)
end
actions.View.Pressed:Connect(View.toggle)

Ui.onMenus(function(isOpen)
	Keybinds.setEnabled(not isOpen)
	if isOpen then
		Arsenal.cancel()
	end
end)

-- [ and ] swap between ready-made players and X between elements, only while testing in Studio.
if RunService:IsStudio() then
	local function step(direction)
		local index = math.clamp((player:GetAttribute("TestStage") or 1) + direction, 1, #TestStages)
		Data.ask("testStage", index)
		Abilities.clearCooldowns()
		Hud.banner("TEST: " .. string.upper(TestStages[index].name), "Level " .. TestStages[index].level)
	end
	actions.LevelUp.Pressed:Connect(function()
		step(1)
	end)
	actions.LevelDown.Pressed:Connect(function()
		step(-1)
	end)
	actions.NextElement.Pressed:Connect(Element.next)
end

-- The Roblox menu's reset button. The server keeps the body, so it does the work.
local reset = Instance.new("BindableEvent")
reset.Event:Connect(function()
	Data.ask("reset")
end)
task.spawn(function()
	for _ = 1, 10 do -- Roblox's own scripts may not be ready yet
		if pcall(StarterGui.SetCore, StarterGui, "ResetButtonCallback", reset) then
			break
		end
		task.wait(1)
	end
end)

-- A new player finds out which element they were born with.
task.spawn(function()
	while not Data.settings do
		task.wait(0.1)
	end
	if player:GetAttribute("JustBorn") then
		task.wait(1.2)
		local element = Elements.of(Data.innate)
		Hud.banner("BORN WITH " .. string.upper(element.name), string.format("%s   Press %s to use it", element.traits[1], Keybinds.label("Element")), element.color, true)
		Sfx.play("imbue" .. element.name, 1)
	end
end)

-- Says where you are the first time you walk into a district of the Sprawl.
local visited = {}
Zone.onChange(function(zone)
	if zone and not visited[zone] then
		visited[zone] = true
		Hud.banner(string.upper(zone.name), string.format("Enemies level %d to %d", zone.level[1], zone.level[2]), zone.color)
		Sfx.play("gate", 0.6)
	end
end)

-- Messages from the server ----------------------------------------------------------

local function isMine(model)
	return model ~= nil and model == player.Character
end

local function rootOf(model)
	return model and model:FindFirstChild("HumanoidRootPart")
end

-- One slow turn around a boss as it goes down.
local function filmKnockout(position)
	local camera = Workspace.CurrentCamera.CFrame
	if not Settings.get("cutscenes") or Cinema.isPlaying() or ActionState.isDown() or (camera.Position - position).Magnitude > 120 then
		return
	end
	local ahead = camera.LookVector * Vector3.new(1, 0, 1)
	Cinema.play({
		{ start = 0, finish = 1.2, ease = "both", fov = { 58, 46 }, roll = { -5, 3 }, orbit = { 15, 105 }, radius = { 17, 13 }, height = { 2, 5 }, lookAt = Vector3.zero },
	}, CFrame.lookAlong(position, if ahead.Magnitude > 0.05 then ahead.Unit else Vector3.zAxis))
end

local handlers = {
	-- Buildings
	slash = Slash.confirmed,
	worldCut = Slash.worldSeen,
	refreshed = Abilities.clearCooldowns,
	waiting = Abilities.waitFor,
	crash = WorldFx.crash,
	glass = WorldFx.glass,
	fade = WorldFx.fade,
	rebuilt = WorldFx.rebuilt,
	["break"] = WorldFx.breakBlocks,
	crack = WorldFx.crack,
	buckle = WorldFx.buckle,
	bounce = function(position, who)
		WorldFx.bounce(position)
		if who == player then
			Glow.number(position, "TOO TOUGH", rgb(255, 180, 70), 18)
		end
	end,
	timber = Timber.fall,
	chop = Timber.chop,
	seam = function(cut, delay)
		task.delay(delay, WorldFx.seam, cut)
	end,

	-- Abilities
	punch = function(who, name, pace)
		local root = rootOf(who.Character)
		if who ~= player and root then -- our own already played when we pressed the key
			Bodies.play(who.Character, name, pace)
			ElementFx.swing(who, 0.2 / pace)
			ElementFx.punch(root.Position + Vector3.yAxis, root.CFrame.LookVector, 8, ElementFx.of(who), name == "Haymaker")
			Sfx.playAt("swing", root.Position, 0.7)
		end
	end,
	ringStrike = Rings.struck,
	bladeStrike = Blade.struck,
	ringOrbit = Rings.orbitSeen,
	ringBurst = Rings.burst,
	ringStep = Rings.stepSeen,
	arrow = Bow.arrowSeen,
	bowVolley = Bow.volleySeen,
	bowRain = Bow.rainSeen,
	bowHorizon = Bow.horizonSeen,
	zone = FireFx.zone,
	zoneOut = FireFx.zoneOut,
	element = Element.seen,
	weave = Weave.seen,
	burst = function(name, position, radius, who, shot)
		if who == player then
			return -- our own fireball already burst on this screen
		elseif who then
			ElementFx.landed(who, shot)
		end
		ElementFx.burst(name, position, radius)
	end,
	dash = Dash.seen,
	leap = function(who, position)
		WorldFx.leap(position, ElementFx.of(who).glow)
		if who ~= player then
			Bodies.play(who.Character, "Leap")
		end
	end,
	slam = function(who, position, radius)
		if who ~= player then -- false for the second shockwave of an evolved slam
			ElementFx.slam(position, radius, ElementFx.of(who or player))
			if who then
				Bodies.play(who.Character, "Land")
			end
		end
	end,
	ultimate = Ultimate.started,

	-- Fighting
	animate = function(model, name, speed)
		Bodies.play(model, name, speed)
		if name == nil or name == "Stunned" then -- it was hit in the middle of something
			WorldFx.unwarn(model)
			MobFx.unaim(model)
		end
	end,
	warn = WorldFx.warn,
	aim = MobFx.aim,
	bolt = MobFx.bolt,
	broken = MobFx.broken,
	smash = function(position, radius)
		WorldFx.slam(position, radius, rgb(255, 90, 60))
	end,
	hurt = function(model, damage, knock, isCrit, by, isBurn, note)
		local body, root = Bodies.of(model), rootOf(model)
		if not root then
			return
		elseif isBurn then
			Glow.number(root.Position + Vector3.yAxis * 1.5, tostring(math.ceil(damage)), Elements.list.Fire.color, if by == player then 15 else 11)
			if by == player then
				Lobby.hit(model, damage)
			end
			return
		end
		if body and knock and knock.Magnitude > 1 then
			body:flinch(knock.Unit)
			if by == player and not isMine(model) then
				body:freeze(if knock.Magnitude > 25 then 0.08 else 0.045) -- it stops for a moment too, not only the fist
			end
		end
		if isMine(model) then
			Hud.flashHurt()
			CameraFx.shake(0.5)
			CameraFx.kick(2, math.random(-3, 3), math.random(-4, 4))
			Sfx.play("thump", 0.9)
			root.AssemblyLinearVelocity = knock
			return
		end
		local size = if by == player then 22 else 15
		local noteColor, word = MobFx.note(model, note, by == player)
		Glow.number(
			root.Position + Vector3.yAxis * 2.5,
			tostring(math.ceil(damage)) .. (if isCrit then "!" else "") .. word,
			noteColor or (if isCrit then Ui.GOLD else rgb(255, 240, 200)),
			if isCrit then size * 1.45 elseif note == "weak" then size * 1.25 elseif note == "blocked" then size * 0.8 else size
		)
		if by == player then
			Lobby.hit(model, damage)
			Crosshair.mark(if note == "weak" or isCrit then "crit" elseif note == "blocked" or note == "armor" then "armor" else "hit")
		end
	end,
	dodged = function(model)
		local root = rootOf(model)
		if root then
			Glow.number(root.Position + Vector3.yAxis * 2, "DODGED", Ui.BLUE, 20)
		end
	end,
	knockout = function(model, position, limpFor)
		Bodies.fadeOut(model, limpFor)
		if model and model:GetAttribute("Boss") then
			filmKnockout(position)
		end
		WorldFx.hitSpark(position, true)
		Sfx.playAt("thump", position, 1.2)
	end,
	down = function(model, knock)
		local root = rootOf(model)
		if root and isMine(model) then
			root.AssemblyLinearVelocity = knock * 1.2 + Vector3.yAxis * 16
			CameraFx.shake(0.8)
		end
		if root then
			WorldFx.hitSpark(root.Position, true)
			Sfx.playAt("thump", root.Position, 1.3)
		end
	end,
	orb = WorldFx.orb,
	orbTaken = WorldFx.orbTaken,

	-- The floors of the Spire
	gadget = GadgetFx.seen,
	thrown = Throw.back,
	section = function(number, section)
		local info = Floors.list[number]
		Hud.banner(string.upper(info.sections[section]), "The way is open", info.glow)
		Sfx.play("gate", 1)
		CameraFx.shake(0.35)
	end,

	-- Turns the view to face the way the body was put.
	travel = function(area)
		Ui.closeAll()
		TravelScreen.leave(area)
	end,
	stayed = TravelScreen.hide,
	arrived = function(look)
		TravelScreen.hide()
		local camera = Workspace.CurrentCamera
		camera.CFrame = CFrame.lookAlong(camera.CFrame.Position, look)
	end,

	-- Progress
	levelUp = function(who, before, level)
		local root = rootOf(who.Character)
		if root then
			WorldFx.levelUp(root)
		end
		if who == player then
			Hud.leveledUp(before, level)
		end
	end,
	mastery = Hud.mastered,
	bought = function(id, rank)
		Data.owned[id] = rank -- the full list may arrive a moment later
		Hud.bought(id, rank)
		Sfx.play("bought", 0.8)
		if id == Catalog.list[id].element and rank == 1 then
			Element.imbue(id)
		elseif rank == 1 and Catalog.list[id].dash then
			Data.ask("dash", if Catalog.list[id].element then "Element" else id)
		elseif rank == 1 and Loadout.weapons[id] then
			Arsenal.hold(id)
		end
	end,
	shards = function(position, amount)
		if amount > 0 then
			Glow.number(position + Vector3.yAxis * 4, "+" .. amount, Ui.BLUE, 17)
		end
	end,
	goal = function(text, paid)
		Hud.toast(string.format("Bonus done: %s  +%d", text, paid), Ui.GOLD)
	end,

	-- Gear
	gear = function(item, position)
		while Cinema.isPlaying() do -- it would not be seen during an ultimate
			task.wait(0.2)
		end
		local rarity = Gear.rarityOf(item)
		Hud.toast(string.format("%s %s", rarity.name, Gear.nameOf(item)), rarity.color)
		if position then
			Drops.show(item, position)
		end
	end,
	gearSold = function(item, paid)
		Hud.toast(string.format("Bag full: %s became %d Shards", Gear.nameOf(item), paid), Ui.ORANGE)
	end,
	salvaged = function(paid)
		Hud.toast(string.format("Salvaged for %d Shards", paid), Ui.GREEN)
	end,
	secondWind = function(model)
		local root = rootOf(model)
		if root then
			Glow.ring(root.Position - Vector3.yAxis * 2, 16, 1.4, 0.5, Ui.GOLD)
			Glow.number(root.Position + Vector3.yAxis * 2, "SECOND WIND", Ui.GOLD, 24)
		end
	end,
	gate = function()
		Menu.open("Floors")
	end,

	-- The Bastion
	station = Menu.open,
	tempered = function(item)
		Hud.toast("Tempered: " .. Gear.nameOf(item), rgb(255, 158, 74))
		Sfx.play("shieldHit", 0.8, 1.15)
	end,
	fused = function(item)
		Data.set("fused", item)
		Sfx.play("ignite", 0.8)
		Sfx.play("bought", 0.8)
	end,
	enchanted = function(item)
		Hud.toast(string.format("%s: %s", Gear.nameOf(item), Enchants.nameOf(item)), rgb(253, 226, 150))
		Sfx.play("imbueLight", 0.9)
	end,
	supplies = function(paid)
		Hud.toast(string.format("Supplies: +%d Shards", paid), Ui.GREEN)
		Sfx.play("bought", 0.8)
	end,
	notice = Hud.toast,

	-- The Sprawl
	beacon = function(number)
		local zone = Sprawl.zones[number]
		Hud.banner("BEACON LIT", string.format("You can travel to %s from the map now", zone.name), zone.color)
		Sfx.play("gate", 0.9)
	end,
	bossBeaten = function(title)
		Hud.banner("BEATEN", title, Ui.GOLD)
	end,
	rolls = function(count)
		Hud.toast(string.format("Rare drop: %d element roll%s", count, if count == 1 then "" else "s"), Ui.GOLD)
		Sfx.play("imbueLight", 1)
	end,
	rolled = function(name)
		local element = Elements.of(name)
		Hud.banner("YOUR ELEMENT IS NOW " .. string.upper(name), element.traits[1], element.color, true)
		Sfx.play("imbue" .. name, 1)
	end,
	found = function(id)
		Data.owned[id] = math.max(Data.owned[id] or 0, 1)
		Hud.banner(string.upper(Catalog.nameOf(Data.owned, id)), if Loadout.weapons[id] then string.format("They are yours now. Press %s to hold them", Keybinds.label(id)) else "Yours now", Ui.GOLD, true)
		Sfx.play("bought", 1)
	end,
	duel = function(name, won)
		Hud.toast(if won then "You beat " .. name else name .. " beat you", if won then Ui.GOLD else Ui.RED)
	end,
	sealBroken = function(_, position)
		WorldFx.slam(position - Vector3.yAxis * 11, 34, rgb(200, 150, 255))
		Hud.banner("THE SEAL IS BROKEN", "Something is waiting inside")
	end,
	cleared = function(_, paid, isFirst)
		Hud.banner("FLOOR CLEARED", string.format("%s+%d Shards. The golden doorway is open", if isFirst then "First clear! " else "", paid), Ui.GOLD)
	end,
}

-- These are about one body or part. It may be too far away for this screen to have it.
local ABOUT = {}
for _, kind in { "animate", "warn", "aim", "bolt", "broken", "hurt", "dodged", "down", "fade", "crack", "chop", "secondWind" } do
	ABOUT[kind] = true
end

remotes:WaitForChild("Fx").OnClientEvent:Connect(function(kind, first, ...)
	if first == nil and ABOUT[kind] then
		return
	elseif first ~= player and typeof(first) == "Instance" and first:IsA("Player") and not rootOf(first.Character) then
		return
	end
	handlers[kind](first, ...)
end)
