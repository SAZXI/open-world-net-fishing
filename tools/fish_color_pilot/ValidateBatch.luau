--!strict
-- Read-only Studio Edit preflight for Option D (Refined Kit vertex-colored FBXs).
-- Validates ServerStorage.Fishnett_Refined_Color_Batch.<Tier>.<Fish_Name>
-- against live ReplicatedStorage.Assets.FishModels.<Tier>.<Fish_Name>.
-- Also audits ServerStorage.Fishnett_Refined_Color_Stage for native visual QA availability.
-- Never modifies any active or staged instances.

local AssetService = game:GetService("AssetService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local liveRoot = ReplicatedStorage:WaitForChild("Assets"):WaitForChild("FishModels")

type MappingEntry = { tier: string, name: string, mesh: string, texture: string, flat: boolean? }

local MAPPING: { MappingEntry } = {
	{ tier = "Common", name = "Fish_Anchovy", mesh = "rbxassetid://137745738230352", texture = "rbxassetid://124796133427181" },
	{ tier = "Common", name = "Fish_Bluegill", mesh = "rbxassetid://96577160638526", texture = "rbxassetid://124796133427181" },
	{ tier = "Common", name = "Fish_Carp", mesh = "rbxassetid://99326196451642", texture = "rbxassetid://124796133427181" },
	{ tier = "Common", name = "Fish_Goby", mesh = "rbxassetid://103391515379016", texture = "rbxassetid://124796133427181" },
	{ tier = "Common", name = "Fish_Herring", mesh = "rbxassetid://116048403604056", texture = "rbxassetid://124796133427181" },
	{ tier = "Common", name = "Fish_Minnow", mesh = "rbxassetid://75162057698807", texture = "rbxassetid://124796133427181" },
	{ tier = "Common", name = "Fish_Perch", mesh = "rbxassetid://113789560681324", texture = "rbxassetid://124796133427181" },
	{ tier = "Common", name = "Fish_Sardine", mesh = "rbxassetid://110713672197089", texture = "rbxassetid://124796133427181" },
	{ tier = "Common", name = "Fish_Smelt", mesh = "rbxassetid://105453755001981", texture = "rbxassetid://124796133427181" },
	{ tier = "Common", name = "Fish_Sunfish", mesh = "rbxassetid://132379274096941", texture = "rbxassetid://124796133427181" },
	{ tier = "Uncommon", name = "Fish_Mullet", mesh = "rbxassetid://115093545031913", texture = "rbxassetid://92681502944653" },
	{ tier = "Uncommon", name = "Fish_Trout", mesh = "rbxassetid://139026825686153", texture = "rbxassetid://92681502944653" },
	{ tier = "Uncommon", name = "Fish_Mackerel", mesh = "rbxassetid://98904392479701", texture = "rbxassetid://92681502944653" },
	{ tier = "Uncommon", name = "Fish_Bass", mesh = "rbxassetid://80698205834485", texture = "rbxassetid://92681502944653" },
	{ tier = "Uncommon", name = "Fish_Snapper", mesh = "rbxassetid://135774556307401", texture = "rbxassetid://92681502944653" },
	{ tier = "Uncommon", name = "Fish_Butterfish", mesh = "rbxassetid://90844972843171", texture = "rbxassetid://92681502944653" },
	{ tier = "Uncommon", name = "Fish_SunCarp", mesh = "rbxassetid://106550594048885", texture = "rbxassetid://92681502944653" },
	{ tier = "Uncommon", name = "Fish_Catfish", mesh = "rbxassetid://79899650370779", texture = "rbxassetid://92681502944653" },
	{ tier = "Uncommon", name = "Fish_Garfish", mesh = "rbxassetid://137448961485856", texture = "rbxassetid://92681502944653" },
	{ tier = "Uncommon", name = "Fish_LanternFish", mesh = "rbxassetid://89981787430318", texture = "rbxassetid://92681502944653" },
	{ tier = "Unusual", name = "Fish_Tilapia", mesh = "rbxassetid://81830886672509", texture = "rbxassetid://122626301704957" },
	{ tier = "Unusual", name = "Fish_Crappie", mesh = "rbxassetid://124798007745480", texture = "rbxassetid://122626301704957" },
	{ tier = "Unusual", name = "Fish_Whitefish", mesh = "rbxassetid://77211392153414", texture = "rbxassetid://122626301704957" },
	{ tier = "Unusual", name = "Fish_Grayling", mesh = "rbxassetid://71639121569885", texture = "rbxassetid://122626301704957" },
	{ tier = "Unusual", name = "Fish_Pickerel", mesh = "rbxassetid://132906178920451", texture = "rbxassetid://122626301704957" },
	{ tier = "Unusual", name = "Fish_Shad", mesh = "rbxassetid://77110422379593", texture = "rbxassetid://122626301704957" },
	{ tier = "Unusual", name = "Fish_Flounder", mesh = "rbxassetid://101195463118848", texture = "rbxassetid://122626301704957", flat = true },
	{ tier = "Unusual", name = "Fish_Cod", mesh = "rbxassetid://91462294756605", texture = "rbxassetid://122626301704957" },
	{ tier = "Unusual", name = "Fish_Sole", mesh = "rbxassetid://98105623707196", texture = "rbxassetid://122626301704957", flat = true },
}

local function findSingleMeshPart(model: Instance?): MeshPart?
	if not model then
		return nil
	end
	if model:IsA("MeshPart") then
		return model
	end
	local found: MeshPart? = nil
	for _, child in ipairs(model:GetDescendants()) do
		if child:IsA("MeshPart") then
			if found then
				return nil
			end
			found = child
		end
	end
	return found
end

local function getBoneChain(part: MeshPart): { [string]: Bone }?
	local head = part:FindFirstChild("Spine_Head")
	local mid = if head then head:FindFirstChild("Spine_Mid") else nil
	local tail = if mid then mid:FindFirstChild("Spine_Tail") else nil
	local fin = if tail then tail:FindFirstChild("Tail_Fin") else nil
	if not (head and head:IsA("Bone") and mid and mid:IsA("Bone") and tail and tail:IsA("Bone") and fin and fin:IsA("Bone")) then
		return nil
	end
	return { Spine_Head = head, Spine_Mid = mid, Spine_Tail = tail, Tail_Fin = fin }
end

local function inspectMeshContent(part: MeshPart)
	local e = AssetService:CreateEditableMeshAsync(part.MeshContent, { FixedSize = true })
	assert(e, "EditableMesh unavailable for " .. part.Name)
	local ok, result = pcall(function()
		local bones: { [string]: string } = {}
		local bindMaxAbsX = 0
		local headZ, tailZ = 0, 0
		for _, id in ipairs(e:GetBones()) do
			local bName = e:GetBoneName(id)
			local parent = e:GetBoneParent(id)
			bones[bName] = if parent == 0 then "" else e:GetBoneName(parent)
			local cf = e:GetBoneCFrame(id)
			bindMaxAbsX = math.max(bindMaxAbsX, math.abs(cf.Position.X))
			if bName == "Spine_Head" then
				headZ = cf.Position.Z
			elseif bName == "Tail_Fin" then
				tailZ = cf.Position.Z
			end
		end
		local verts = e:GetVertices()
		local weighted = 0
		for _, v in ipairs(verts) do
			if #e:GetVertexBones(v) > 0 and #e:GetVertexBoneWeights(v) > 0 then
				weighted += 1
			end
		end
		local uniqueColors: { [string]: boolean } = {}
		local colorCount = 0
		for _, cid in ipairs(e:GetColors()) do
			colorCount += 1
			local c = e:GetColor(cid)
			if c then
				local key = string.format("%d,%d,%d", math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5))
				uniqueColors[key] = true
			end
		end
		local distinctPalette = 0
		for _ in pairs(uniqueColors) do
			distinctPalette += 1
		end
		return {
			vertices = #verts,
			faces = #e:GetFaces(),
			colors = colorCount,
			distinctColors = distinctPalette,
			weighted = weighted,
			bones = bones,
			bindMaxAbsX = math.floor(bindMaxAbsX * 10000 + 0.5) / 10000,
			noseForward = headZ < tailZ,
		}
	end)
	e:Destroy()
	if not ok then
		error(result)
	end
	return result
end

local function verifyNonDestructiveBend(model: Model, isFlat: boolean?): boolean
	local clone = model:Clone()
	local ok, passed = pcall(function()
		local mp = assert(findSingleMeshPart(clone), "Clone missing MeshPart")
		local chain = assert(getBoneChain(mp), "Clone missing 4-bone chain")
		local bend = math.rad(14)
		if isFlat then
			chain.Spine_Mid.Transform = CFrame.Angles(bend * 0.14, 0, 0)
			chain.Spine_Tail.Transform = CFrame.Angles(bend * 0.42, 0, 0)
			chain.Tail_Fin.Transform = CFrame.Angles(bend * 0.44, 0, 0)
		else
			chain.Spine_Mid.Transform = CFrame.Angles(0, 0, bend * 0.22)
			chain.Spine_Tail.Transform = CFrame.Angles(0, 0, bend * 0.42)
			chain.Tail_Fin.Transform = CFrame.Angles(0, 0, bend * 0.36)
		end
		return chain.Spine_Head.Transform == CFrame.identity
	end)
	clone:Destroy()
	return ok and passed == true
end

local batch = ServerStorage:FindFirstChild("Fishnett_Refined_Color_Batch")
local visualStage = ServerStorage:FindFirstChild("Fishnett_Refined_Color_Stage")

local summary = {
	passed = 0,
	missing = 0,
	failed = 0,
	nativeVisualStagePresent = 0,
	species = {} :: { any },
}

for index, item in ipairs(MAPPING) do
	local row: any = {
		name = item.name,
		tier = item.tier,
		status = "PENDING",
		issues = {} :: { string },
	}
	local stageMesh = if visualStage then visualStage:FindFirstChild(item.name) else nil
	row.hasNativeVisualStage = stageMesh ~= nil and stageMesh:IsA("MeshPart") and stageMesh.TextureID == ""
	if row.hasNativeVisualStage then
		summary.nativeVisualStagePresent += 1
	end

	local ok, err = pcall(function()
		local liveTier = liveRoot:FindFirstChild(item.tier)
		local liveModel = if liveTier then liveTier:FindFirstChild(item.name) else nil
		local live = findSingleMeshPart(liveModel)
		assert(live, "Missing or ambiguous live mesh")
		assert(live.MeshId == item.mesh and live.TextureID == item.texture, "Live identity changed")
		local liveChain = assert(getBoneChain(live), "Live mesh missing 4-bone chain")
		local liveInfo = inspectMeshContent(live)

		local stagedTier = if batch then batch:FindFirstChild(item.tier) else nil
		local stagedModel = if stagedTier then stagedTier:FindFirstChild(item.name) else nil
		if not (stagedModel and stagedModel:IsA("Model")) then
			row.status = "MISSING_INDIVIDUAL_IMPORT"
			summary.missing += 1
			return
		end

		local ref = findSingleMeshPart(stagedModel)
		assert(ref, "Staged model missing single MeshPart")
		local refChain = getBoneChain(ref)
		local refInfo = inspectMeshContent(ref)

		local function check(cond: boolean, msg: string)
			if not cond then
				table.insert(row.issues, msg)
			end
		end

		check(stagedModel.ModelStreamingMode == Enum.ModelStreamingMode.Atomic, "ModelStreamingMode ~= Atomic")
		check(stagedModel.PrimaryPart == ref, "PrimaryPart ~= MeshPart")
		local _, rotAngle = ref.CFrame.Rotation:ToAxisAngle()
		check(rotAngle < 1e-4, "MeshPart rotation not identity")
		check(ref.TextureID == "", "TextureID not empty: " .. ref.TextureID)
		check((ref.Color.R > 0.999 and ref.Color.G > 0.999 and ref.Color.B > 0.999), "Color ~= white (1,1,1)")
		check(ref.Material == Enum.Material.SmoothPlastic, "Material ~= SmoothPlastic")
		check(ref.Anchored == true, "Anchored ~= true")
		check(ref.CanCollide == false, "CanCollide ~= false")
		check(ref.CanQuery == false, "CanQuery ~= false")
		check(ref.CanTouch == false, "CanTouch ~= false")
		check(ref.Massless == true, "Massless ~= true")
		check(stagedModel:FindFirstChildOfClass("AnimationController") ~= nil, "Missing AnimationController")
		check(refInfo.colors > 0 and refInfo.distinctColors >= 4, "Insufficient embedded vertex colors")
		check(refInfo.weighted == refInfo.vertices, "Not all vertices weighted")
		check(refInfo.bindMaxAbsX < 0.05, string.format("Bind pose off-center X=%.4f", refInfo.bindMaxAbsX))
		check(refInfo.noseForward, "Bind pose not nose-forward -Z")
		check(refChain ~= nil, "Missing nested 4-bone chain under MeshPart")

		for bName, expectedParent in pairs(liveInfo.bones) do
			check(refInfo.bones[bName] == expectedParent, "Bind bone mismatch for " .. bName)
		end
		if refChain then
			for _, bName in ipairs({ "Spine_Mid", "Spine_Tail", "Tail_Fin" }) do
				local liveLen = liveChain[bName].CFrame.Position.Magnitude
				local refLen = refChain[bName].CFrame.Position.Magnitude
				check(math.abs(liveLen - refLen) <= 0.01, string.format("Bone %s length delta %.4f", bName, math.abs(liveLen - refLen)))
			end
		end
		check(verifyNonDestructiveBend(stagedModel, item.flat), "Bone bend verification failed")

		row.staged = {
			meshId = ref.MeshId,
			size = tostring(ref.Size),
			vertices = refInfo.vertices,
			faces = refInfo.faces,
			colors = refInfo.colors,
			distinctColors = refInfo.distinctColors,
			weighted = refInfo.weighted,
			bindMaxAbsX = refInfo.bindMaxAbsX,
			noseForward = refInfo.noseForward,
		}
		if #row.issues == 0 then
			row.status = "PASS"
			summary.passed += 1
		else
			row.status = "FAIL"
			summary.failed += 1
		end
	end)
	if not ok then
		row.status = "ERROR"
		table.insert(row.issues, tostring(err))
		summary.failed += 1
	end
	table.insert(summary.species, row)
	if index % 4 == 0 then
		task.wait()
	end
end

return summary
