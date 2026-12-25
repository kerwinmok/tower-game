-- Run in Studio's command bar after importing assets/build/Gear.glb, with
-- "Set Pivot to Scene Origin" on. Prints the list that table.py reads.

local scene = workspace.Scene
local pivot = scene:GetPivot()
local lines = {}

local function numbers(...)
	local out = {}
	for _, value in { ... } do
		table.insert(out, string.format("%.4f", value))
	end
	return table.concat(out, " ")
end

for _, item in scene:GetDescendants() do
	if item:IsA("MeshPart") then
		local at = pivot:ToObjectSpace(item.CFrame)
		table.insert(lines, string.format("M %s %s %s %s", item.Name, item.MeshId:match("%d+$"), numbers(item.Size.X, item.Size.Y, item.Size.Z), numbers(at.X, at.Y, at.Z)))
	elseif item:IsA("Bone") then
		local at = pivot:ToObjectSpace(item.WorldCFrame)
		table.insert(lines, string.format("B %s %s %s %s", item.Name, item.Parent.Name, numbers(at.X, at.Y, at.Z), table.concat({ select(4, at:GetComponents()) }, ",")))
	end
end
table.sort(lines)
print(table.concat(lines, "\n"))
