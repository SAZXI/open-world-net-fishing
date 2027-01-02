--!strict
-- Run in Studio Edit. Only tagged decorative grass is affected.
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")
assert(not RunService:IsRunning(), "Run in Edit mode")
assert(not ServerStorage:FindFirstChild("GrassShadowSettingsBackup"), "Backup already exists")
local backup = Instance.new("Folder")
backup.Name = "GrassShadowSettingsBackup"
backup.Parent = ServerStorage
local changed = 0
for _, instance in CollectionService:GetTagged("HorizonWindGrass") do
	if instance:IsDescendantOf(workspace) and instance:IsA("BasePart") and instance.CastShadow then
		instance:SetAttribute("OriginalGrassCastShadow", true)
		instance.CastShadow = false
		changed += 1
	end
end
return changed
