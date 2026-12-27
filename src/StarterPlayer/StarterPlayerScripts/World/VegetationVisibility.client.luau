--!strict
-- Optional local distance reduction. Never changes server geometry or collision.
local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local player = Players.LocalPlayer
local tag = "HorizonWindGrass"
local grass: {[BasePart]: number} = {}
local hidden: {[BasePart]: boolean} = {}
local connections: {RBXScriptConnection} = {}

local function add(instance: Instance)
	if instance:IsA("BasePart") and instance:IsDescendantOf(workspace) then
		grass[instance] = instance.LocalTransparencyModifier
	end
end
local function restore(p: BasePart)
	local original = grass[p]
	if hidden[p] and original ~= nil and p.Parent then p.LocalTransparencyModifier = original end
	hidden[p] = nil
end
local function remove(instance: Instance)
	if instance:IsA("BasePart") then
		restore(instance)
		grass[instance] = nil
	end
end
table.insert(connections, CollectionService:GetInstanceAddedSignal(tag):Connect(add))
table.insert(connections, CollectionService:GetInstanceRemovedSignal(tag):Connect(remove))
for _, instance in CollectionService:GetTagged(tag) do add(instance) end
local elapsed = 2
local wasEnabled = false
table.insert(connections, RunService.Heartbeat:Connect(function(dt)
	elapsed += dt
	if elapsed < 1.5 then return end
	elapsed = 0
	local enabled = player:GetAttribute("FishnettPerformanceMode") == true
	local camera = workspace.CurrentCamera
	if not enabled or not camera then
		if wasEnabled then for p in hidden do restore(p) end end
		wasEnabled = false
		return
	end
	wasEnabled = true
	local position = camera.CFrame.Position
	debug.profilebegin("Fishnett/VegetationVisibility")
	for p in grass do
		if not p:IsDescendantOf(workspace) then remove(p); continue end
		local distance = (p.Position - position).Magnitude
		-- Hysteresis prevents flicker at the distance boundary.
		if distance > 125 and not hidden[p] then
			p.LocalTransparencyModifier = 1
			hidden[p] = true
		elseif distance < 105 and hidden[p] then
			restore(p)
		end
	end
	debug.profileend()
end))
script.Destroying:Connect(function()
	for _, connection in connections do connection:Disconnect() end
	for p in hidden do restore(p) end
end)
