--[[
	The open world from above, the Spire on the left and the far end of the city on the right.
	It is drawn from the same layout the city is built from. Click anywhere to be led there;
	the beacons you have lit can take you straight to them.
]]

local Client = script.Parent.Parent
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Bastion = require(ReplicatedStorage.Shared.Bastion)
local Sprawl = require(ReplicatedStorage.Shared.Sprawl)
local Data = require(Client.Data)
local Ui = require(Client.Ui)
local Zone = require(Client.Zone)
local Duel = require(Client.hud.Duel)

local LEFT, MIDDLE = Enum.TextXAlignment.Left, Vector2.new(0.5, 0.5)
local rgb = Color3.fromRGB
local SCALE = 0.625 -- pixels to a stud
local FROM, REACH = -236, 332 -- the near end of the map, and how far it goes to each side
local WIDTH, HEIGHT = (Sprawl.TO - FROM) * SCALE, REACH * 2 * SCALE
local TOP, GAP, TILE = 44, 10, 88
local CITY = { long = 270, wide = 340 } -- the old one, around the middle of the world
local STEEL, STEEL_LIGHT = rgb(38, 44, 52), rgb(74, 84, 98)

local me = Players.LocalPlayer

-- Places worth being led to that are not beacons.
local PLACES = {
	{ name = "Armory", at = Bastion.STATIONS.Weapons }, { name = "Trainer", at = Bastion.STATIONS.Skills }, { name = "Forge", at = Bastion.STATIONS.Forge },
	{ name = "Enchanter", at = Bastion.STATIONS.Enchant }, { name = "The Spire", at = Vector3.new(0, 1, -230) }, { name = "The Six Rings", at = Sprawl.TEMPLE },
}

-- +Z of the world is to the right of the map, so +X is up.
local function toMap(position)
	return UDim2.fromOffset((position.Z - FROM) * SCALE, (REACH - position.X) * SCALE)
end

return function(frame)
	local refresh
	Ui.heading("MAP", UDim2.fromOffset(16, 12), frame)
	local hint = Ui.label({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -26, 0, 14), Size = UDim2.fromOffset(620, 18), Font = Ui.TEXT, TextSize = 15, TextColor3 = Ui.SOFT, TextXAlignment = Enum.TextXAlignment.Right }, frame)

	local map = Ui.frame({ Name = "Map", Position = UDim2.fromOffset(16, TOP), Size = UDim2.fromOffset(WIDTH, HEIGHT), BackgroundColor3 = rgb(16, 19, 24), ClipsDescendants = true }, frame)
	Ui.stroke(map, Ui.GREY)
	local function block(z, x, long, wide, color, order)
		return Ui.frame({ AnchorPoint = MIDDLE, Position = toMap(Vector3.new(x, 0, z)), Size = UDim2.fromOffset(long * SCALE, wide * SCALE), BackgroundColor3 = color, ZIndex = order or 2 }, map)
	end
	local function words(position, text, color, size, order)
		return Ui.label({ AnchorPoint = MIDDLE, Position = position, Size = UDim2.fromOffset(170, 18), Font = Ui.HEAD, TextSize = size or 13, TextColor3 = color, TextStrokeTransparency = 0.35, ZIndex = order or 6, Text = text }, map)
	end

	-- The Bastion and the old city look the same on every server.
	block((Bastion.FRONT + Bastion.BACK) / 2, 0, Bastion.FRONT - Bastion.BACK, Bastion.HALF * 2, STEEL)
	Ui.stroke(block((Bastion.FRONT + Bastion.BACK) / 2, 0, Bastion.FRONT - Bastion.BACK - 6, Bastion.HALF * 2 - 6, STEEL), Ui.BLUE:Lerp(Ui.GREY, 0.4))
	words(toMap(Vector3.new(0, 0, (Bastion.FRONT + Bastion.BACK) / 2)), "BASTION", Ui.WHITE, 12)
	block(0, 0, CITY.long - 8, CITY.wide, rgb(28, 32, 39))
	for row = -1, 1 do
		for column = -2, 2 do
			block(row * 78, column * 62, 44, 40, STEEL_LIGHT:Lerp(STEEL, 0.4), 3)
		end
	end
	words(toMap(Vector3.zero), "OLD CITY", Ui.WHITE, 12)

	local deep = Sprawl.CELL * Sprawl.DISTRICT
	local drawn -- the seed of the city on it now
	local city = Ui.frame({ Name = "City", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, map)
	local beacons = {}
	local function drawCity()
		local layout = Sprawl.layout()
		if not layout or drawn == layout.seed then
			return
		end
		drawn = layout.seed
		city:ClearAllChildren()
		table.clear(beacons)
		local function add(at, size, color, order, turn)
			return Ui.frame({ AnchorPoint = MIDDLE, Position = toMap(at), Size = UDim2.fromOffset(size * SCALE, size * SCALE), BackgroundColor3 = color, Rotation = turn or 0, ZIndex = order }, city)
		end
		for number, zone in Sprawl.zones do
			local start = Sprawl.NEAR + (number - 1) * deep
			local band = Ui.frame({ Position = toMap(Vector3.new(REACH, 0, start)), Size = UDim2.new(0, deep * SCALE - 2, 1, 0), BackgroundColor3 = zone.color:Lerp(rgb(16, 19, 24), 0.86), ZIndex = 1 }, city)
			band.Name = zone.id
		end
		for _, lot in layout.lots do
			local zone = Sprawl.zones[lot.zone]
			if lot.kind == "Building" then
				add(lot.at, Sprawl.LOT * 0.82, zone.color:Lerp(rgb(20, 24, 30), 0.74 - math.min(lot.floors, 11) * 0.035), 2)
			elseif lot.kind == "Square" then
				Ui.stroke(add(lot.at, Sprawl.LOT, zone.color:Lerp(rgb(20, 24, 30), 0.8), 2), zone.color:Lerp(Ui.GREY, 0.5))
			end
		end
		add(Sprawl.TEMPLE + Vector3.new(0, 0, 26), 74, rgb(52, 54, 58), 3)
		for _, boss in layout.bosses do
			add(boss.at, 22, Ui.RED:Lerp(Ui.DARK, 0.25), 5, 45)
			Ui.label({ AnchorPoint = MIDDLE, Position = toMap(boss.at) + UDim2.fromOffset(0, 18), Size = UDim2.fromOffset(170, 16), TextSize = 13, TextStrokeTransparency = 0.35, ZIndex = 6, Text = string.format("%s  %d", string.split(boss.title, ",")[1], boss.level) }, city)
		end
		for _, beacon in layout.beacons do
			local mark = add(beacon.at, 24, Ui.GREY, 5, 45)
			beacons[beacon.zone] = { mark = mark, line = Ui.stroke(mark, Ui.PANEL, 2) }
		end
		for number, zone in Sprawl.zones do
			local name = words(toMap(Vector3.new(REACH - 24, 0, Sprawl.NEAR + (number - 0.5) * deep)), string.upper(zone.name), zone.color, 14)
			name.Parent = city
		end
	end

	local function dot(size, color, order)
		local mark = Ui.rounded(Ui.frame({ AnchorPoint = MIDDLE, Size = UDim2.fromOffset(size, size), BackgroundColor3 = color, ZIndex = order, Visible = false }, map), size / 2)
		Ui.stroke(mark, Ui.PANEL, 2)
		return mark
	end
	local way = Ui.frame({ AnchorPoint = MIDDLE, Size = UDim2.fromOffset(13, 13), Rotation = 45, BackgroundColor3 = Ui.GOLD, ZIndex = 7, Visible = false }, map)
	Ui.stroke(way, Ui.PANEL, 2)
	local you = dot(14, Ui.WHITE, 9)
	local nose = Ui.frame({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(4, 15), BackgroundColor3 = Ui.WHITE, ZIndex = 8 }, you)
	nose.Name = "Nose"
	local others = {} -- [player] = dot

	local sheet = Ui.button({ Name = "Sheet", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 10, AutoButtonColor = false }, map)
	sheet.Activated:Connect(function(input)
		local spot = (Vector2.new(input.Position.X, input.Position.Y) - map.AbsolutePosition) / map.AbsoluteSize
		Zone.way = { name = "Your mark", at = Vector3.new(REACH - spot.Y * REACH * 2, 2, FROM + spot.X * (Sprawl.TO - FROM)) }
		refresh()
	end)

	-- Below the map: the Bastion and the four districts, each with its way there.
	local tiles = {}
	local wide = (WIDTH - GAP * #Sprawl.zones) / (#Sprawl.zones + 1)
	for number = 0, #Sprawl.zones do
		local zone = Sprawl.zones[number]
		local tile, line = Ui.plate({ Name = "Tile" .. number, Position = UDim2.fromOffset(16 + number * (wide + GAP), TOP + HEIGHT + 12), Size = UDim2.fromOffset(wide, TILE) }, 14, frame)
		Ui.label({ Position = UDim2.fromOffset(14, 8), Size = UDim2.new(1, -20, 0, 18), Font = Ui.HEAD, TextSize = 13, TextColor3 = if zone then zone.color else Ui.BLUE, TextXAlignment = LEFT, Text = string.upper(if zone then zone.name else "The Bastion") }, tile)
		Ui.label({ Position = UDim2.fromOffset(14, 27), Size = UDim2.new(1, -20, 0, 16), Font = Ui.TEXT, TextSize = 14, TextColor3 = Ui.SOFT, TextXAlignment = LEFT, Text = if zone then string.format("Enemies level %d to %d", zone.level[1], zone.level[2]) else "Shops, and nobody can fight" }, tile)
		local go = Ui.button({ Name = "Go", Position = UDim2.fromOffset(12, 50), Size = UDim2.new(1, -34, 0, 28), TextSize = 15 }, tile)
		go.Activated:Connect(function()
			if number == 0 or Data.beacons[zone.id] then
				Ui.closeAll()
				Data.ask("beacon", number)
			else
				for _, beacon in (Sprawl.layout() or { beacons = {} }).beacons do
					if beacon.zone == number then
						Zone.way = { name = zone.name .. " beacon", at = beacon.at }
					end
				end
				refresh()
			end
		end)
		tiles[number] = { go = go, line = line }
	end
	local row = Ui.frame({ Position = UDim2.fromOffset(16, TOP + HEIGHT + TILE + 20), Size = UDim2.fromOffset(WIDTH, 28), BackgroundTransparency = 1 }, frame)
	Ui.list(row, 8, { FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center })
	Ui.label({ Size = UDim2.new(0, 96, 1, 0), Font = Ui.TEXT, TextSize = 15, TextColor3 = Ui.SOFT, TextXAlignment = LEFT, Text = "Lead me to" }, row)
	local guides = {}
	for index, place in PLACES do
		local button = Ui.button({ Name = place.name, LayoutOrder = index, Size = UDim2.fromOffset(124, 28), TextSize = 14, Text = place.name }, row)
		button.Activated:Connect(function()
			Zone.way = if Zone.way and Zone.way.name == place.name then nil else { name = place.name, at = place.at }
			refresh()
		end)
		guides[place.name] = button
	end

	local function updateDots()
		local isOut = (me:GetAttribute("Area") or 0) == 0
		local position = Zone.position()
		you.Visible = isOut and position ~= nil
		if you.Visible then
			you.Position = toMap(position)
			local look = workspace.CurrentCamera.CFrame.LookVector
			you.Rotation = math.deg(math.atan2(look.Z, look.X))
		end
		for _, player in Players:GetPlayers() do
			local root = player ~= me and player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if player ~= me then
				others[player] = others[player] or dot(10, Ui.BLUE, 8)
				others[player].Visible = root ~= nil and (player:GetAttribute("Area") or 0) == 0
				if root then
					others[player].Position = toMap(root.Position)
					others[player].BackgroundColor3 = if Duel.isRival(player) then Ui.RED else Ui.BLUE
				end
			end
		end
		for player, mark in others do
			if not player.Parent then
				mark:Destroy()
				others[player] = nil
			end
		end
		way.Visible = Zone.way ~= nil
		if Zone.way then
			way.Position = toMap(Zone.way.at)
		end
	end
	RunService.Heartbeat:Connect(function()
		if frame.Visible and Ui.isMenuOpen() then
			updateDots()
		end
	end)

	function refresh()
		drawCity()
		updateDots()
		local isOut = (me:GetAttribute("Area") or 0) == 0
		hint.Text = if isOut then "The city is built anew on every server. Click the map to be led there." else "You are inside the Spire"
		for number, tile in tiles do
			local zone = Sprawl.zones[number]
			local isLit = number == 0 or Data.beacons[zone.id] ~= nil
			tile.go.Text = if not isOut then "Not from here" elseif isLit then "Travel" else "Find its beacon"
			tile.go.BackgroundColor3 = if isLit and isOut then Ui.BUY else Ui.RAISED
			tile.go.TextTransparency = if isOut then 0 else 0.45
			tile.line(if isLit then (if zone then zone.color else Ui.BLUE):Lerp(Ui.GREY, 0.5) else Ui.GREY)
			if beacons[number] then
				beacons[number].mark.BackgroundColor3 = if isLit then zone.color else Ui.GREY
			end
		end
		for name, button in guides do
			button.BackgroundColor3 = if Zone.way and Zone.way.name == name then Ui.USED else Ui.RAISED
		end
	end
	return { refresh = refresh }
end
