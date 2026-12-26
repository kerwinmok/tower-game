--[[
	The city as seen from high up in the Spire, for a floor that is a server of its own: plain
	blocks far below that nobody can reach, instead of the real streets. Nothing on it moves,
	blocks anything or throws a shadow.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Bastion = require(ReplicatedStorage.Shared.Bastion)
local Buildings = require(script.Parent.Parent.Buildings)

local vec, rgb = Vector3.new, Color3.fromRGB
local CONCRETE, PLASTIC, GLASS = Enum.Material.Concrete, Enum.Material.SmoothPlastic, Enum.Material.Glass
local WALLS = { rgb(138, 134, 134), rgb(120, 122, 130), rgb(152, 142, 130), rgb(104, 108, 118), rgb(130, 118, 112) }
local LIT = rgb(255, 214, 158)
local STREET, REACH = 70, 6 -- how far apart the blocks are, and how many there are to each side
local ROWS = 11

local Skyline = {}

function Skyline.build(parent)
	local folder = Instance.new("Folder")
	folder.Name = "Skyline"
	local random = Random.new(11)
	local function add(size, position, color, material)
		local part = Buildings.newPart("Far", size, CFrame.new(position), color, material, folder)
		part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = false, false, false, false
		return part
	end
	add(vec(1900, 4, 1500), vec(0, -2.4, 500), rgb(84, 84, 90), CONCRETE)
	-- The Bastion, right below: its yard, and the wall around it.
	local deep = Bastion.FRONT - Bastion.BACK
	add(vec(Bastion.HALF * 2, 1, deep), vec(0, 0, Bastion.BACK + deep / 2), rgb(118, 122, 130), CONCRETE)
	for side = -1, 1, 2 do
		add(vec(Bastion.HALF - 20, 22, 9), vec(side * (Bastion.HALF + 20) / 2, 11, Bastion.FRONT), rgb(98, 104, 114), CONCRETE)
		add(vec(9, 22, deep), vec(side * Bastion.HALF, 11, Bastion.BACK + deep / 2), rgb(98, 104, 114), CONCRETE)
	end
	for row = 0, ROWS - 1 do
		for column = -REACH, REACH do
			local far = row / ROWS + math.abs(column) / REACH * 0.6
			local size = vec(random:NextInteger(30, 46), random:NextInteger(26, 44) + far * random:NextInteger(20, 130), random:NextInteger(30, 46))
			local position = vec(column * STREET + random:NextInteger(-6, 6), size.Y / 2, -72 + row * STREET)
			add(size, position, WALLS[random:NextInteger(1, #WALLS)], CONCRETE)
			if row < 5 then
				add(vec(size.X * 0.5, 5, size.Z * 0.5), position + vec(0, size.Y / 2 + 2, 0), rgb(78, 82, 90), PLASTIC)
			end
			-- Rows of windows on the side that faces the Spire, a few of them lit.
			for index = 1, if row < 3 then 3 elseif row < 6 then 1 else 0 do
				local band = add(vec(size.X * 0.84, 3.4, 0.6), position + vec(0, size.Y * (index / 4 - 0.5), -size.Z / 2 - 0.1), if random:NextNumber() < 0.3 then LIT else rgb(58, 70, 86), GLASS)
				band.Reflectance = 0.08
			end
		end
	end
	folder.Parent = parent
	return folder
end

return Skyline
