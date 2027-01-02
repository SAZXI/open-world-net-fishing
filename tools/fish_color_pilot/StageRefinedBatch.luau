--!strict
-- Studio Edit only. Normalizes individually-imported Refined Kit hero fish into
-- ServerStorage.Fishnett_Refined_Color_Batch.<Tier>.<Fish_Name>.
-- Rejects combined-stage meshes with off-center/corrupted bind poses so broken rigs
-- can never be staged. Never modifies ReplicatedStorage.Assets.FishModels.

local AssetService = game:GetService("AssetService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local SOURCE_ROOT = "C:\\Users\\Felix\\Documents\\Fishnett Fish Asset Refinement\\Refined Kit"
local BATCH_NAME = "Fishnett_Refined_Color_Batch"
local IMPORT_INBOX_NAME = "Fishnett_Refined_Color_Imports"

type SpeciesSpec = { tier: string, name: string, source: string }

local MAPPING: { SpeciesSpec } = {
	{ tier = "Common", name = "Fish_Anchovy", source = "common_fish\\fbx\\hero\\Fish_Anchovy.fbx" },
	{ tier = "Common", name = "Fish_Bluegill", source = "common_fish\\fbx\\hero\\Fish_Bluegill.fbx" },
	{ tier = "Common", name = "Fish_Carp", source = "common_fish\\fbx\\hero\\Fish_Carp.fbx" },
	{ tier = "Common", name = "Fish_Goby", source = "common_fish\\fbx\\hero\\Fish_Goby.fbx" },
	{ tier = "Common", name = "Fish_Herring", source = "common_fish\\fbx\\hero\\Fish_Herring.fbx" },
	{ tier = "Common", name = "Fish_Minnow", source = "common_fish\\fbx\\hero\\Fish_Minnow.fbx" },
	{ tier = "Common", name = "Fish_Perch", source = "common_fish\\fbx\\hero\\Fish_Perch.fbx" },
	{ tier = "Common", name = "Fish_Sardine", source = "common_fish\\fbx\\hero\\Fish_Sardine.fbx" },
	{ tier = "Common", name = "Fish_Smelt", source = "common_fish\\fbx\\hero\\Fish_Smelt.fbx" },
	{ tier = "Common", name = "Fish_Sunfish", source = "common_fish\\fbx\\hero\\Fish_Sunfish.fbx" },
	{ tier = "Uncommon", name = "Fish_Mullet", source = "uncommon_fish\\fbx\\hero\\Fish_Mullet.fbx" },
	{ tier = "Uncommon", name = "Fish_Trout", source = "uncommon_fish\\fbx\\hero\\Fish_Trout.fbx" },
	{ tier = "Uncommon", name = "Fish_Mackerel", source = "uncommon_fish\\fbx\\hero\\Fish_Mackerel.fbx" },
	{ tier = "Uncommon", name = "Fish_Bass", source = "uncommon_fish\\fbx\\hero\\Fish_Bass.fbx" },
	{ tier = "Uncommon", name = "Fish_Snapper", source = "uncommon_fish\\fbx\\hero\\Fish_Snapper.fbx" },
	{ tier = "Uncommon", name = "Fish_Butterfish", source = "uncommon_fish\\fbx\\hero\\Fish_Butterfish.fbx" },
	{ tier = "Uncommon", name = "Fish_SunCarp", source = "uncommon_fish\\fbx\\hero\\Fish_SunCarp.fbx" },
	{ tier = "Uncommon", name = "Fish_Catfish", source = "uncommon_fish\\fbx\\hero\\Fish_Catfish.fbx" },
	{ tier = "Uncommon", name = "Fish_Garfish", source = "uncommon_fish\\fbx\\hero\\Fish_Garfish.fbx" },
	{ tier = "Uncommon", name = "Fish_LanternFish", source = "uncommon_fish\\fbx\\hero\\Fish_LanternFish.fbx" },
	{ tier = "Unusual", name = "Fish_Tilapia", source = "unusual_fish\\fbx\\hero\\Fish_Tilapia.fbx" },
	{ tier = "Unusual", name = "Fish_Crappie", source = "unusual_fish\\fbx\\hero\\Fish_Crappie.fbx" },
	{ tier = "Unusual", name = "Fish_Whitefish", source = "unusual_fish\\fbx\\hero\\Fish_Whitefish.fbx" },
	{ tier = "Unusual", name = "Fish_Grayling", source = "unusual_fish\\fbx\\hero\\Fish_Grayling.fbx" },
	{ tier = "Unusual", name = "Fish_Pickerel", source = "unusual_fish\\fbx\\hero\\Fish_Pickerel.fbx" },
	{ tier = "Unusual", name = "Fish_Shad", source = "unusual_fish\\fbx\\hero\\Fish_Shad.fbx" },
	{ tier = "Unusual", name = "Fish_Flounder", source = "unusual_fish\\fbx\\hero\\Fish_Flounder.fbx" },
	{ tier = "Unusual", name = "Fish_Cod", source = "unusual_fish\\fbx\\hero\\Fish_Cod.fbx" },
	{ tier = "Unusual", name = "Fish_Sole", source = "unusual_fish\\fbx\\hero\\Fish_Sole.fbx" },
}

local EXPECTED_BONES: { [string]: string } = {
	Spine_Head = "",
	Spine_Mid = "Spine_Head",
	Spine_Tail = "Spine_Mid",
	Tail_Fin = "Spine_Tail",
}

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

local function findSingleMeshPart(model: Instance?): MeshPart?
	if not model then
		return nil
	end
	if model:IsA("MeshPart") then
		return model
	end
	local found: MeshPart? = nil
	for _, desc in ipairs(model:GetDescendants()) do
		if desc:IsA("MeshPart") then
			if found then
				return nil
			end
			found = desc
		end
	end
	return found
end

local function getBoneChainLengths(meshPart: MeshPart): { [string]: number }?
	local head = meshPart:FindFirstChild("Spine_Head")
	local mid = if head then head:FindFirstChild("Spine_Mid") else nil
	local tail = if mid then mid:FindFirstChild("Spine_Tail") else nil
	local fin = if tail then tail:FindFirstChild("Tail_Fin") else nil
	if not (head and head:IsA("Bone") and mid and mid:IsA("Bone") and tail and tail:IsA("Bone") and fin and fin:IsA("Bone")) then
		return nil
	end
	return {
		Spine_Mid = mid.CFrame.Position.Magnitude,
		Spine_Tail = tail.CFrame.Position.Magnitude,
		Tail_Fin = fin.CFrame.Position.Magnitude,
	}
end

local function verifyBindPoseAndWeights(candidate: MeshPart, live: MeshPart): (boolean, string?)
	if candidate.TextureID ~= "" then
		return false, "Candidate still has TextureID=" .. candidate.TextureID
	end
	local liveLengths = getBoneChainLengths(live)
	local candLengths = getBoneChainLengths(candidate)
	if not liveLengths then
		return false, "Live template missing 4-bone chain"
	end
	if not candLengths then
		return false, "Candidate missing nested Spine_Head->Spine_Mid->Spine_Tail->Tail_Fin chain"
	end
	for boneName, expectedLen in pairs(liveLengths) do
		local delta = math.abs((candLengths[boneName] or 0) - expectedLen)
		if delta > 0.01 then
			return false, string.format("Bone %s length delta %.4f > 0.01 (corrupted/combined rig)", boneName, delta)
		end
	end

	local e = AssetService:CreateEditableMeshAsync(candidate.MeshContent, { FixedSize = true })
	if not e then
		return false, "EditableMesh unavailable"
	end
	local ok, err = pcall(function()
		local bonesFound: { [string]: string } = {}
		local headZ, tailZ = 0, 0
		for _, bid in ipairs(e:GetBones()) do
			local bName = e:GetBoneName(bid)
			local parentId = e:GetBoneParent(bid)
			bonesFound[bName] = if parentId == 0 then "" else e:GetBoneName(parentId)
			local cf = e:GetBoneCFrame(bid)
			if math.abs(cf.Position.X) > 0.05 then
				error(string.format("Bind pose %s off-center X=%.4f (combined stage import)", bName, cf.Position.X))
			end
			if bName == "Spine_Head" then
				headZ = cf.Position.Z
			elseif bName == "Tail_Fin" then
				tailZ = cf.Position.Z
			end
		end
		for bName, expectedParent in pairs(EXPECTED_BONES) do
			if bonesFound[bName] ~= expectedParent then
				error("Unexpected bind bone parent for " .. bName)
			end
		end
		if headZ >= tailZ then
			error(string.format("Fish not nose-forward -Z (headZ=%.3f tailZ=%.3f)", headZ, tailZ))
		end
		local verts = e:GetVertices()
		if #e:GetColors() == 0 then
			error("No embedded vertex colors (re-import with Ignore Vertex Colors = Off)")
		end
		for _, v in ipairs(verts) do
			if #e:GetVertexBones(v) == 0 or #e:GetVertexBoneWeights(v) == 0 then
				error("Unweighted vertex detected")
			end
		end
	end)
	e:Destroy()
	if not ok then
		return false, tostring(err)
	end
	return true, nil
end

local function normalizeClone(sourceModel: Model, spec: SpeciesSpec): Model
	local clone = sourceModel:Clone()
	clone.Name = spec.name
	clone.ModelStreamingMode = Enum.ModelStreamingMode.Atomic

	local mp = assert(findSingleMeshPart(clone), "Missing single MeshPart in " .. sourceModel:GetFullName())
	mp.Name = spec.name
	mp.CFrame = CFrame.identity
	mp.TextureID = ""
	mp.Color = Color3.new(1, 1, 1)
	mp.Material = Enum.Material.SmoothPlastic
	mp.Reflectance = 0
	mp.Transparency = 0
	mp.DoubleSided = false
	mp.Anchored = true
	mp.CanCollide = false
	mp.CanQuery = false
	mp.CanTouch = false
	mp.Massless = true
	mp.CastShadow = true

	-- Strip studio import clutter that runtime does not need, keep AnimationController/Animator clean
	local animController = clone:FindFirstChildOfClass("AnimationController")
	if not animController then
		animController = Instance.new("AnimationController")
		animController.Parent = clone
	end
	if not animController:FindFirstChildOfClass("Animator") then
		local animator = Instance.new("Animator")
		animator.Parent = animController
	end

	clone.PrimaryPart = mp
	clone.WorldPivot = CFrame.identity
	clone:SetAttribute("RefinedKitSource", spec.source)
	clone:SetAttribute("RefinedKitTier", spec.tier)
	return clone
end

local function locateCandidate(spec: SpeciesSpec, batchRoot: Folder, inbox: Folder?): Model?
	-- 1. Check dedicated import inbox first (e.g. ServerStorage.Fishnett_Refined_Color_Imports.<Tier>.<Fish_Name> or flat)
	if inbox then
		local inboxTier = inbox:FindFirstChild(spec.tier)
		local inTier = if inboxTier then inboxTier:FindFirstChild(spec.name) else nil
		if inTier and inTier:IsA("Model") then
			return inTier
		end
		local flat = inbox:FindFirstChild(spec.name)
		if flat and flat:IsA("Model") then
			return flat
		end
	end
	-- 2. Check existing staged model (idempotent re-normalization)
	local existingTier = batchRoot:FindFirstChild(spec.tier)
	local existing = if existingTier then existingTier:FindFirstChild(spec.name) else nil
	if existing and existing:IsA("Model") then
		return existing
	end
	-- 3. Check known individual Goby pilot in ServerStorage
	if spec.name == "Fish_Goby" then
		local pilot = ServerStorage:FindFirstChild("Fishnett_Refined_Goby_Pilot")
		if pilot and pilot:IsA("Model") then
			return pilot
		end
	end
	return nil
end

local liveFishRoot = ReplicatedStorage:WaitForChild("Assets"):WaitForChild("FishModels")
local batchRoot = ensureFolder(ServerStorage, BATCH_NAME)
local inbox = ServerStorage:FindFirstChild(IMPORT_INBOX_NAME)
local inboxFolder: Folder? = if inbox and inbox:IsA("Folder") then inbox else nil

local stagedCount = 0
local missingImports: { { tier: string, name: string, fbxPath: string } } = {}
local rejected: { { tier: string, name: string, reason: string } } = {}
local stagedNames: { string } = {}

for index, spec in ipairs(MAPPING) do
	local tierFolder = ensureFolder(batchRoot, spec.tier)
	local liveTier = liveFishRoot:FindFirstChild(spec.tier)
	local liveModel = if liveTier then liveTier:FindFirstChild(spec.name) else nil
	local liveMesh = findSingleMeshPart(liveModel)

	local candidate = locateCandidate(spec, batchRoot, inboxFolder)
	if not candidate then
		table.insert(missingImports, {
			tier = spec.tier,
			name = spec.name,
			fbxPath = SOURCE_ROOT .. "\\" .. spec.source,
		})
	elseif not liveMesh then
		table.insert(rejected, { tier = spec.tier, name = spec.name, reason = "Missing live reference MeshPart" })
	else
		local candMesh = findSingleMeshPart(candidate)
		if not candMesh then
			table.insert(rejected, { tier = spec.tier, name = spec.name, reason = "Candidate missing single MeshPart" })
		else
			local ok, reason = verifyBindPoseAndWeights(candMesh, liveMesh)
			if not ok then
				table.insert(rejected, { tier = spec.tier, name = spec.name, reason = reason or "Validation failed" })
			else
				local normalized = normalizeClone(candidate, spec)
				local old = tierFolder:FindFirstChild(spec.name)
				if old then
					old:Destroy()
				end
				normalized.Parent = tierFolder
				stagedCount += 1
				table.insert(stagedNames, spec.tier .. "/" .. spec.name)
			end
		end
	end
	if index % 5 == 0 then
		task.wait()
	end
end

return {
	batchPath = batchRoot:GetFullName(),
	stagedCount = stagedCount,
	staged = stagedNames,
	missingCount = #missingImports,
	missingImports = missingImports,
	rejectedCount = #rejected,
	rejected = rejected,
}
