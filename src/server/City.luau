-- The city streets and the lobby plaza at the foot of the Spire.

local Players = game:GetService("Players")

local BuildingStyles = require(game:GetService("ReplicatedStorage").Shared.BuildingStyles)
local Buildings = require(script.Parent.Buildings)
local Mobs = require(script.Parent.Mobs)
local Safe = require(script.Parent.Safe)

local GRID_X, GRID_Z = 70, 70
local KERB = 0.4
local GROUND = Vector3.new(340, 4, 270)
local PLAZA_DEPTH = 100 -- from the city's edge to the Spire
local WALL_HEIGHT = 140
local GANG_SIZE = 6

-- Rows run away from the Spire. Each entry is style and floors.
local LAYOUT = {
	{ { "Office", 4 }, { "Apartment", 3 }, { "Office", 3 }, { "Apartment", 4 } },
	{ { "Apartment", 3 }, { "Shop", 2 }, { "Apartment", 4 }, { "Shop", 2 } },
	{ { "Shop", 2 }, { "Office", 4 }, { "Shop", 2 }, { "Office", 3 } },
}

local newPart = Buildings.newPart
local rgb, vec = Color3.fromRGB, Vector3.new
local random = Random.new()

local City = {}

local folder, board

local function buildStreets()
	newPart("Road", GROUND, CFrame.new(0, -GROUND.Y / 2, 0), rgb(92, 94, 102), Enum.Material.Asphalt, folder)

	local function dashes(from, to)
		local direction = (to - from).Unit
		for distance = 6, (to - from).Magnitude, 14 do
			newPart("Dash", vec(0.8, 0.1, 6), CFrame.lookAlong(from + direction * distance, direction), rgb(230, 220, 160), Enum.Material.SmoothPlastic, folder).CanCollide = false
		end
	end
	for x = -1, 1 do
		dashes(vec(x * GRID_X, 0, -GROUND.Z / 2), vec(x * GRID_X, 0, GROUND.Z / 2))
	end
	for _, z in { -GRID_Z / 2, GRID_Z / 2 } do
		dashes(vec(-GROUND.X / 2, 0, z), vec(GROUND.X / 2, 0, z))
	end

	local depth = GROUND.Z + PLAZA_DEPTH
	local walls = {
		{ size = vec(GROUND.X, 0, 2), at = vec(0, 0, GROUND.Z / 2) },
		{ size = vec(2, 0, depth), at = vec(-GROUND.X / 2, 0, -PLAZA_DEPTH / 2) },
		{ size = vec(2, 0, depth), at = vec(GROUND.X / 2, 0, -PLAZA_DEPTH / 2) },
	}
	for _, wall in walls do
		newPart("Barrier", wall.size + vec(0, 6, 0), CFrame.new(wall.at + vec(0, 3, 0)), rgb(120, 122, 128), Enum.Material.Concrete, folder)
		Buildings.addBarrier(wall.size + vec(0, WALL_HEIGHT, 0), CFrame.new(wall.at + vec(0, WALL_HEIGHT / 2, 0)))
	end
end

local function addText(part, face, text, size, color)
	local gui = Instance.new("SurfaceGui")
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 24
	gui.Parent = part
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBlack
	label.TextColor3 = color
	label.TextSize = size
	label.Text = text
	label.TextWrapped = true
	label.Parent = gui
	return label
end

local function buildPlaza()
	local edge = -GROUND.Z / 2
	local stone, dark = rgb(186, 180, 178), rgb(92, 92, 108)
	newPart("Plaza", vec(GROUND.X, 4, PLAZA_DEPTH), CFrame.new(0, -2, edge - PLAZA_DEPTH / 2), stone, Enum.Material.Pavement, folder)
	newPart("Carpet", vec(26, 0.12, PLAZA_DEPTH), CFrame.new(0, 0.04, edge - PLAZA_DEPTH / 2), rgb(128, 48, 74), Enum.Material.Fabric, folder).CanCollide = false

	for _, side in { -1, 1 } do
		for index = 0, 3 do -- lamp pillars along the way to the gate
			local at = CFrame.new(side * 20, 0, edge - 14 - index * 24)
			newPart("Pillar", vec(3, 12, 3), at * CFrame.new(0, 6, 0), dark, Enum.Material.Slate, folder)
			local lamp = newPart("Lamp", vec(2, 2, 2), at * CFrame.new(0, 13.2, 0), rgb(70, 130, 200), Enum.Material.Neon, folder)
			local light = Instance.new("PointLight")
			light.Color = lamp.Color
			light.Range = 26
			light.Parent = lamp
		end
	end

	board = newPart("Board", vec(26, 15, 1), CFrame.new(-60, 9.5, edge - 60) * CFrame.Angles(0, math.rad(35) + math.pi, 0), rgb(28, 30, 40), Enum.Material.SmoothPlastic, folder)
	for _, x in { -10, 10 } do
		newPart("Leg", vec(1.4, 3, 1), board.CFrame * CFrame.new(x, -8.5, 0), dark, Enum.Material.Slate, folder)
	end
	City.boardText = addText(board, Enum.NormalId.Front, "TOP CLIMBERS", 40, rgb(255, 226, 150))

	local help = newPart("Help", vec(26, 15, 1), CFrame.new(60, 9.5, edge - 60) * CFrame.Angles(0, math.rad(-35) + math.pi, 0), rgb(28, 30, 40), Enum.Material.SmoothPlastic, folder)
	for _, x in { -10, 10 } do
		newPart("Leg", vec(1.4, 3, 1), help.CFrame * CFrame.new(x, -8.5, 0), dark, Enum.Material.Slate, folder)
	end
	addText(help, Enum.NormalId.Front, "THE SPIRE\nSmash the city for Shards.\nSpend them in the menu (M).\nThen beat each floor's boss.", 38, rgb(220, 230, 255))
end

-- On the plaza, facing the Spire.
function City.spawnPoint()
	return CFrame.new(random:NextNumber(-8, 8), 3.2, -GROUND.Z / 2 - 8)
end

local function updateBoard()
	local players = Players:GetPlayers()
	table.sort(players, function(a, b)
		local floorA, floorB = a:GetAttribute("Highest") or 1, b:GetAttribute("Highest") or 1
		if floorA ~= floorB then
			return floorA > floorB
		end
		return (a:GetAttribute("Level") or 1) > (b:GetAttribute("Level") or 1)
	end)
	local lines = { "TOP CLIMBERS" }
	for place = 1, math.min(#players, 5) do
		local player = players[place]
		table.insert(lines, string.format("%d. %s   Floor %d   Lv %d", place, player.DisplayName, player:GetAttribute("Highest") or 1, player:GetAttribute("Level") or 1))
	end
	City.boardText.Text = table.concat(lines, "\n")
end

function City.start()
	folder = Instance.new("Folder")
	folder.Name = "City"
	folder.Parent = Buildings.map
	buildStreets()
	buildPlaza()

	for row, entries in LAYOUT do
		for column, entry in entries do
			local style = BuildingStyles.styles[entry[1]]
			local position = vec((column - 2.5) * GRID_X, KERB, (row - 2) * GRID_Z)
			local size = BuildingStyles.size(style, entry[2])
			newPart("Pavement", vec(size.X + 12, KERB, size.Z + 14), CFrame.new(position - vec(0, KERB / 2, 0)), rgb(160, 160, 164), Enum.Material.Pavement, folder)
			Buildings.add({
				style = style, floors = entry[2], scale = 1, folder = folder,
				cframe = CFrame.new(position) * CFrame.Angles(0, if row == 1 then math.pi else 0, 0),
			})
		end
	end

	-- A few thugs always hang around the streets.
	local gang = 0
	Safe.loop("City", 2, function()
		updateBoard()
		if gang < GANG_SIZE then
			local spot = vec(random:NextInteger(-1, 1) * GRID_X, 0, random:NextNumber(-60, 125))
			local mob = Mobs.spawn("Thug", random:NextInteger(1, 3), spot, {
				onDeath = function()
					task.wait(6)
					gang -= 1
				end,
			})
			if mob then
				gang += 1
			end
		end
	end)
end

return City
