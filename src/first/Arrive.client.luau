-- Someone who was sent here from another server keeps looking at the same loading screen
-- until this one is ready for them. TravelScreen takes it away.

local Players = game:GetService("Players")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local TeleportService = game:GetService("TeleportService")

local screen = TeleportService:GetArrivingTeleportGui()
if screen and not screen.Parent then
	screen.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
end
if screen then
	ReplicatedFirst:RemoveDefaultLoadingScreen()
end
