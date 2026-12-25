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
	{ { "Command", 4 }, { "Habitat", 3 }, { "Command", 3 }, { "Habitat", 4 } },
	{ { "Habitat", 3 }, { "Exchange", 2 }, { "Habitat", 4 }, { "Exchange", 2 } },
	{ { "Exchange", 2 }, { "Command", 4 }, { "Exchange", 2 }, { "Command", 3 } },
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
	label.Font = Enum.Font.Michroma
	label.TextColor3 = color
	label.TextSize = size
	label.Text = text
	label.TextWrapped = true
	label.Parent = gui
	return label
end

local function buildPlaza()
	local edge = -GROUND.Z / 2
	local stone, dark, steel, glow = rgb(128, 134, 142), rgb(44, 48, 55), rgb(92, 99, 109), rgb(150, 210, 255)
	local METAL, NEON = Enum.Material.Metal, Enum.Material.Neon
	local function trim(name, size, at, color, material)
		local part = newPart(name, size, at, color, material, folder)
		part.CanCollide, part.CastShadow = false, false
		return part
	end
	newPart("Plaza", vec(GROUND.X, 4, PLAZA_DEPTH), CFrame.new(0, -2, edge - PLAZA_DEPTH / 2), stone, Enum.Material.Concrete, folder)

	-- A steel walkway to the gate, in plates with gaps between them.
	for index = 0, 9 do
		trim("Walkway", vec(24, 0.16, 9.4), CFrame.new(0, 0.06, edge - 5 - index * 10), if index % 2 == 0 then steel else steel:Lerp(dark, 0.3), Enum.Material.DiamondPlate)
	end
	for _, side in { -1, 1 } do
		trim("WalkwayEdge", vec(1.2, 0.3, PLAZA_DEPTH), CFrame.new(side * 12.8, 0.12, edge - PLAZA_DEPTH / 2), dark, METAL)
		trim("WalkwayLight", vec(0.25, 0.34, PLAZA_DEPTH), CFrame.new(side * 12.8, 0.14, edge - PLAZA_DEPTH / 2), glow, NEON)
		for index = 0, 3 do -- pylons along the way
			local at = CFrame.new(side * 20, 0, edge - 14 - index * 24)
			newPart("Pylon", vec(4.4, 1.6, 4.4), at * CFrame.new(0, 0.8, 0), dark, METAL, folder)
			newPart("Pylon", vec(2.6, 15, 2.2), at * CFrame.new(0, 9, 0), steel, METAL, folder)
			for _, height in { 4, 8.5, 13 } do
				trim("PylonRib", vec(3.1, 0.7, 2.7), at * CFrame.new(0, height, 0), dark, METAL)
			end
			newPart("PylonCap", vec(5.6, 0.9, 2.6), at * CFrame.new(-side * 1.2, 16.9, 0), dark, METAL, folder)
			local lamp = trim("Lamp", vec(3, 0.25, 1.4), at * CFrame.new(-side * 2, 16.35, 0), glow, NEON)
			local light = Instance.new("SpotLight")
			light.Face, light.Angle, light.Range, light.Brightness, light.Color = Enum.NormalId.Bottom, 100, 30, 1.4, glow
			light.Parent = lamp
		end
	end

	board = newPart("Board", vec(26, 15, 1), CFrame.new(-60, 9.5, edge - 60) * CFrame.Angles(0, math.rad(35) + math.pi, 0), rgb(18, 21, 25), Enum.Material.SmoothPlastic, folder)
	for _, x in { -10, 10 } do
		newPart("Leg", vec(1.4, 3, 1), board.CFrame * CFrame.new(x, -8.5, 0), dark, METAL, folder)
	end
	City.boardText = addText(board, Enum.NormalId.Front, "TOP CLIMBERS", 34, rgb(236, 240, 244))

	local help = newPart("Help", vec(26, 15, 1), CFrame.new(60, 9.5, edge - 60) * CFrame.Angles(0, math.rad(-35) + math.pi, 0), rgb(18, 21, 25), Enum.Material.SmoothPlastic, folder)
	for _, x in { -10, 10 } do
		newPart("Leg", vec(1.4, 3, 1), help.CFrame * CFrame.new(x, -8.5, 0), dark, METAL, folder)
	end
	addText(help, Enum.NormalId.Front, "THE SPIRE\n\nSmash the city for Shards.\nSpend them in the armory (M).\nThen beat each floor's boss.", 32, rgb(236, 240, 244))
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

	-- A few rogue squires always hang around the streets.
	local gang = 0
	Safe.loop("City", 2, function()
		updateBoard()
		if gang < GANG_SIZE then
			local spot = vec(random:NextInteger(-1, 1) * GRID_X, 0, random:NextNumber(-60, 125))
			local mob = Mobs.spawn("Squire", random:NextInteger(1, 3), spot, {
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
