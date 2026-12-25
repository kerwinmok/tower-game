-- The city streets, and the gang that hangs around in them.

local BuildingStyles = require(game:GetService("ReplicatedStorage").Shared.BuildingStyles)
local Buildings = require(script.Parent.Buildings)
local Mobs = require(script.Parent.Mobs)
local Safe = require(script.Parent.Safe)

local GRID_X, GRID_Z = 70, 70
local KERB = 0.4
local GROUND = Vector3.new(340, 4, 270)
local LOBBY_DEPTH = 100 -- from the city's edge to the Spire; the Bastion stands there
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

local folder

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

	local depth = GROUND.Z + LOBBY_DEPTH
	local walls = {
		{ size = vec(GROUND.X, 0, 2), at = vec(0, 0, GROUND.Z / 2) },
		{ size = vec(2, 0, depth), at = vec(-GROUND.X / 2, 0, -LOBBY_DEPTH / 2) },
		{ size = vec(2, 0, depth), at = vec(GROUND.X / 2, 0, -LOBBY_DEPTH / 2) },
	}
	for _, wall in walls do
		newPart("Barrier", wall.size + vec(0, 6, 0), CFrame.new(wall.at + vec(0, 3, 0)), rgb(120, 122, 128), Enum.Material.Concrete, folder)
		Buildings.addBarrier(wall.size + vec(0, WALL_HEIGHT, 0), CFrame.new(wall.at + vec(0, WALL_HEIGHT / 2, 0)))
	end
end

function City.start()
	folder = Instance.new("Folder")
	folder.Name = "City"
	folder.Parent = Buildings.map
	buildStreets()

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
