--!strict
local storage = game:GetService("ServerStorage")
local workspace = game:GetService("Workspace")
local scene = require(storage:WaitForChild("OceanGateScene"))
local candidate = require(storage:WaitForChild("OceanCandidateScene"))
if not workspace:FindFirstChild("OceanMeshGate") then
	scene.build()
end
if not workspace.OceanMeshGate:FindFirstChild("ContinuousCandidate") then
	candidate.build()
end
workspace:SetAttribute("OceanGateReady", true)
