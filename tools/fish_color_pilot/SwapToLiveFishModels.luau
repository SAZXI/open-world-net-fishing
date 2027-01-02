--!strict
-- Gated, reversible live promotion script for Option D (Refined Kit vertex-colored fish).
-- DO NOT RUN until all 29 staged models in ServerStorage.Fishnett_Refined_Color_Batch
-- pass ValidateBatch.luau with 0 errors and the user approves promoting them live.
-- Never calls save_place. Leaves ShadowModels and Animations untouched.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local BATCH_NAME = "Fishnett_Refined_Color_Batch"
local BACKUP_NAME = "FishModels_PreRefined_Backup"

local TIERS: { [string]: { string } } = {
	Common = {
		"Fish_Anchovy", "Fish_Bluegill", "Fish_Carp", "Fish_Goby", "Fish_Herring",
		"Fish_Minnow", "Fish_Perch", "Fish_Sardine", "Fish_Smelt", "Fish_Sunfish",
	},
	Uncommon = {
		"Fish_Mullet", "Fish_Trout", "Fish_Mackerel", "Fish_Bass", "Fish_Snapper",
		"Fish_Butterfish", "Fish_SunCarp", "Fish_Catfish", "Fish_Garfish", "Fish_LanternFish",
	},
	Unusual = {
		"Fish_Tilapia", "Fish_Crappie", "Fish_Whitefish", "Fish_Grayling", "Fish_Pickerel",
		"Fish_Shad", "Fish_Flounder", "Fish_Cod", "Fish_Sole",
	},
}

local Swap = {}

local function verifyStagedModel(model: Instance?, name: string): Model
	assert(model and model:IsA("Model"), "Missing staged model: " .. name)
	assert(model.ModelStreamingMode == Enum.ModelStreamingMode.Atomic, "Not Atomic: " .. name)
	local mp = model.PrimaryPart
	assert(mp and mp:IsA("MeshPart"), "Missing PrimaryPart MeshPart: " .. name)
	assert(mp.TextureID == "", "TextureID not blank: " .. name)
	assert(mp.Color.R > 0.999 and mp.Color.G > 0.999 and mp.Color.B > 0.999, "Color not white: " .. name)
	assert(mp.Material == Enum.Material.SmoothPlastic, "Material not SmoothPlastic: " .. name)
	assert(mp:FindFirstChild("Spine_Head") ~= nil and mp:FindFirstChild("Tail_Fin", true) ~= nil, "Missing 4-bone chain: " .. name)
	return model
end

local function verifyStagedReady(batch: Folder)
	local total = 0
	for tier, names in pairs(TIERS) do
		local tierFolder = batch:FindFirstChild(tier)
		assert(tierFolder and tierFolder:IsA("Folder"), "Missing staged tier folder: " .. tier)
		for _, name in ipairs(names) do
			verifyStagedModel(tierFolder:FindFirstChild(name), tier .. "/" .. name)
			total += 1
		end
	end
	assert(total == 29, "Expected 29 staged fish, got " .. tostring(total))
end

local function ensureFolder(parent: Instance, name: string): Folder
	local existing = parent:FindFirstChild(name)
	if existing and existing:IsA("Folder") then
		return existing
	end
	local folder = Instance.new("Folder")
	folder.Name = name
	folder.Parent = parent
	return folder
end

function Swap.PromoteSpecies(tier: string, name: string)
	local liveRoot = ReplicatedStorage:WaitForChild("Assets"):WaitForChild("FishModels")
	local batch = ServerStorage:FindFirstChild(BATCH_NAME)
	assert(batch and batch:IsA("Folder"), "Missing ServerStorage." .. BATCH_NAME)
	local stagedTier = batch:FindFirstChild(tier)
	local stagedModel = verifyStagedModel(if stagedTier then stagedTier:FindFirstChild(name) else nil, tier .. "/" .. name)

	local liveTier = liveRoot:FindFirstChild(tier)
	assert(liveTier and liveTier:IsA("Folder"), "Missing live tier folder: " .. tier)
	local existing = liveTier:FindFirstChild(name)
	assert(existing, "Missing live model: " .. tier .. "/" .. name)

	local backupRoot = ensureFolder(ServerStorage, BACKUP_NAME)
	local backupTier = ensureFolder(backupRoot, tier)
	if not backupTier:FindFirstChild(name) then
		existing:Clone().Parent = backupTier
	end

	local replacement = stagedModel:Clone()
	existing:Destroy()
	replacement.Parent = liveTier
	return { swapped = tier .. "/" .. name, backupPath = backupTier:GetFullName() .. "." .. name }
end

function Swap.RollbackSpecies(tier: string, name: string)
	local liveRoot = ReplicatedStorage:WaitForChild("Assets"):WaitForChild("FishModels")
	local backupRoot = ServerStorage:FindFirstChild(BACKUP_NAME)
	local backupTier = if backupRoot then backupRoot:FindFirstChild(tier) else nil
	local orig = if backupTier then backupTier:FindFirstChild(name) else nil
	assert(orig, "Backup missing " .. tier .. "/" .. name)
	local liveTier = liveRoot:FindFirstChild(tier) :: Folder
	local current = liveTier:FindFirstChild(name)
	if current then
		current:Destroy()
	end
	orig:Clone().Parent = liveTier
	return { restored = tier .. "/" .. name }
end

function Swap.Promote()
	local liveRoot = ReplicatedStorage:WaitForChild("Assets"):WaitForChild("FishModels")
	local batch = ServerStorage:FindFirstChild(BATCH_NAME)
	assert(batch and batch:IsA("Folder"), "Missing ServerStorage." .. BATCH_NAME)
	verifyStagedReady(batch)

	-- Create one-time backup of pre-refined live models (never overwrite an existing backup)
	if not ServerStorage:FindFirstChild(BACKUP_NAME) then
		local backup = Instance.new("Folder")
		backup.Name = BACKUP_NAME
		for tier, names in pairs(TIERS) do
			local backupTier = Instance.new("Folder")
			backupTier.Name = tier
			backupTier.Parent = backup
			local liveTier = liveRoot:FindFirstChild(tier)
			assert(liveTier, "Missing live tier folder: " .. tier)
			for _, name in ipairs(names) do
				local existing = liveTier:FindFirstChild(name)
				assert(existing, "Missing live model to back up: " .. tier .. "/" .. name)
				existing:Clone().Parent = backupTier
			end
		end
		backup.Parent = ServerStorage
	end

	local swapped = 0
	for tier, names in pairs(TIERS) do
		local liveTier = liveRoot:FindFirstChild(tier) :: Folder
		local stagedTier = batch:FindFirstChild(tier) :: Folder
		for _, name in ipairs(names) do
			local replacement = (stagedTier:FindFirstChild(name) :: Model):Clone()
			local existing = liveTier:FindFirstChild(name)
			if existing then
				existing:Destroy()
			end
			replacement.Parent = liveTier
			swapped += 1
		end
		task.wait()
	end

	return { swapped = swapped, backupPath = "ServerStorage." .. BACKUP_NAME }
end

function Swap.Rollback()
	local liveRoot = ReplicatedStorage:WaitForChild("Assets"):WaitForChild("FishModels")
	local backup = ServerStorage:FindFirstChild(BACKUP_NAME)
	assert(backup and backup:IsA("Folder"), "No backup found at ServerStorage." .. BACKUP_NAME)

	local restored = 0
	for tier, names in pairs(TIERS) do
		local liveTier = liveRoot:FindFirstChild(tier) :: Folder
		local backupTier = backup:FindFirstChild(tier) :: Folder
		for _, name in ipairs(names) do
			local orig = backupTier:FindFirstChild(name)
			assert(orig, "Backup missing " .. tier .. "/" .. name)
			local current = liveTier:FindFirstChild(name)
			if current then
				current:Destroy()
			end
			orig:Clone().Parent = liveTier
			restored += 1
		end
		task.wait()
	end
	return { restored = restored }
end

return Swap
