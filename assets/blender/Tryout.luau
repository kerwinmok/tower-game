--[[
	Shows gear in Studio that has not been uploaded yet. For testing only, never in the game.

	Put this in src/shared/Tryout/init.luau, next to the modules tryout.py writes. Take the
	sizes in its .json files into GearMeshes, and let GearModel's newTemplate return a clone
	of Tryout.part(name, info). Meshes made this way do not travel from the server to the
	client, so the client has to call ApplyMesh with its own copy on everything worn.
]]

local AssetService = game:GetService("AssetService")
local EncodingService = game:GetService("EncodingService")

local Tryout = {}
local source, made = {}, {}
for _, module in script:GetChildren() do
	for name, text in require(module) do
		source[name] = text
	end
end

function Tryout.has(name)
	return source[name] ~= nil
end

function Tryout.part(name, info)
	if made[name] then
		return made[name]
	end
	local data = EncodingService:Base64Decode(buffer.fromstring(source[name]))
	local mesh = AssetService:CreateEditableMesh()
	local count, faces = buffer.readu16(data, 0), buffer.readu16(data, 2)
	local at, points, colors = 4, {}, {}
	local known = {}
	for i = 1, count do
		local x, y, z = buffer.readu16(data, at) / 65535 - 0.5, buffer.readu16(data, at + 2) / 65535 - 0.5, buffer.readu16(data, at + 4) / 65535 - 0.5
		points[i] = mesh:AddVertex(Vector3.new(x, y, z) * info.size)
		local r, g, b = buffer.readu8(data, at + 6), buffer.readu8(data, at + 7), buffer.readu8(data, at + 8)
		local key = r * 65536 + g * 256 + b
		known[key] = known[key] or mesh:AddColor(Color3.fromRGB(r, g, b), 1)
		colors[i] = known[key]
		at += 9
	end
	for _ = 1, faces do
		local a, b, c = buffer.readu16(data, at) + 1, buffer.readu16(data, at + 2) + 1, buffer.readu16(data, at + 4) + 1
		local face = mesh:AddTriangle(points[a], points[b], points[c])
		mesh:SetFaceColors(face, { colors[a], colors[b], colors[c] })
		at += 6
	end
	local _, frozen = AssetService:CreateDataModelContentAsync(Content.fromObject(mesh))
	mesh:Destroy()
	made[name] = AssetService:CreateMeshPartAsync(frozen, { CollisionFidelity = Enum.CollisionFidelity.Box })
	return made[name]
end

return Tryout
