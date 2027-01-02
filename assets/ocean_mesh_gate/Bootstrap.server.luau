--!strict
-- Offline lab file only. The Studio-authored scene already exists in Edit.
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")
if not Workspace:FindFirstChild("OceanMeshGate") then
	local scene = require(ServerStorage:WaitForChild("OceanGateScene"))
	scene.build()
end
Workspace:SetAttribute("OceanGateReady", true)
