--!strict
-- Studio Edit visual QA harness for Option D (Refined Kit vertex-colored fish).
-- Builds isolated, temporary sky-stage comparison boards in Workspace.Fishnett_RefinedQA_Temp
-- and provides clean teardown restoring Lighting and removing all temporary parts.
-- Never touches ReplicatedStorage.Assets.FishModels or Workspace.SunnyIsland.Plots.

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local STAGE_NAME = "Fishnett_RefinedQA_Temp"
local STAGE_ORIGIN = Vector3.new(0, 620, 0) -- High clear sky well away from all islands

local MUTATIONS: { { id: string, color: Color3, weight: number } } = {
	{ id = "Base", color = Color3.new(1, 1, 1), weight = 0 },
	{ id = "Gold", color = Color3.fromRGB(255, 206, 52), weight = 0.55 },
	{ id = "Bubble", color = Color3.fromRGB(115, 224, 255), weight = 0.55 },
	{ id = "Moss", color = Color3.fromRGB(78, 198, 92), weight = 0.55 },
	{ id = "Frost", color = Color3.fromRGB(168, 228, 255), weight = 0.55 },
	{ id = "Storm", color = Color3.fromRGB(122, 162, 255), weight = 0.55 },
	{ id = "Shadow", color = Color3.fromRGB(98, 62, 152), weight = 0.55 },
	{ id = "Rainbow", color = Color3.fromRGB(255, 118, 212), weight = 0.20 },
}

local SPECIES_ORDER: { { tier: string, name: string } } = {
	{ tier = "Common", name = "Fish_Anchovy" },
	{ tier = "Common", name = "Fish_Bluegill" },
	{ tier = "Common", name = "Fish_Carp" },
	{ tier = "Common", name = "Fish_Goby" },
	{ tier = "Common", name = "Fish_Herring" },
	{ tier = "Common", name = "Fish_Minnow" },
	{ tier = "Common", name = "Fish_Perch" },
	{ tier = "Common", name = "Fish_Sardine" },
	{ tier = "Common", name = "Fish_Smelt" },
	{ tier = "Common", name = "Fish_Sunfish" },
	{ tier = "Uncommon", name = "Fish_Mullet" },
	{ tier = "Uncommon", name = "Fish_Trout" },
	{ tier = "Uncommon", name = "Fish_Mackerel" },
	{ tier = "Uncommon", name = "Fish_Bass" },
	{ tier = "Uncommon", name = "Fish_Snapper" },
	{ tier = "Uncommon", name = "Fish_Butterfish" },
	{ tier = "Uncommon", name = "Fish_SunCarp" },
	{ tier = "Uncommon", name = "Fish_Catfish" },
	{ tier = "Uncommon", name = "Fish_Garfish" },
	{ tier = "Uncommon", name = "Fish_LanternFish" },
	{ tier = "Unusual", name = "Fish_Tilapia" },
	{ tier = "Unusual", name = "Fish_Crappie" },
	{ tier = "Unusual", name = "Fish_Whitefish" },
	{ tier = "Unusual", name = "Fish_Grayling" },
	{ tier = "Unusual", name = "Fish_Pickerel" },
	{ tier = "Unusual", name = "Fish_Shad" },
	{ tier = "Unusual", name = "Fish_Flounder" },
	{ tier = "Unusual", name = "Fish_Cod" },
	{ tier = "Unusual", name = "Fish_Sole" },
}

local QA = {}

local function getStageFolder(): Folder
	local existing = workspace:FindFirstChild(STAGE_NAME)
	if existing then
		existing:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = STAGE_NAME
	folder.Parent = workspace
	return folder
end

local function makeBackdrop(parent: Instance, center: Vector3, size: Vector3, color: Color3)
	local wall = Instance.new("Part")
	wall.Name = "Backdrop"
	wall.Anchored = true
	wall.CanCollide = false
	wall.CastShadow = false
	wall.Material = Enum.Material.SmoothPlastic
	wall.Color = color
	wall.Size = size
	wall.CFrame = CFrame.new(center)
	wall.Parent = parent
	return wall
end

local function cloneMeshClean(source: Instance, name: string): MeshPart?
	local mp: MeshPart? = if source:IsA("MeshPart") then source else source:FindFirstChildWhichIsA("MeshPart", true)
	if not mp then
		return nil
	end
	local clone = mp:Clone()
	clone.Name = name
	for _, d in ipairs(clone:GetDescendants()) do
		if d:IsA("Motor6D") or d:IsA("Weld") or d:IsA("WeldConstraint") then
			d:Destroy()
		end
	end
	clone.Anchored = true
	clone.CanCollide = false
	clone.CanQuery = false
	clone.CanTouch = false
	clone.CastShadow = false
	clone.Color = Color3.new(1, 1, 1)
	clone.Material = Enum.Material.SmoothPlastic
	clone.Reflectance = 0
	return clone
end

local function normalizeWidthScale(mp: MeshPart, targetLength: number)
	local maxDim = math.max(mp.Size.X, mp.Size.Y, mp.Size.Z)
	if maxDim > 0 then
		mp.Size = mp.Size * (targetLength / maxDim)
	end
end

function QA.SaveLighting(): { ClockTime: number, Brightness: number, Ambient: Color3, OutdoorAmbient: Color3 }
	return {
		ClockTime = Lighting.ClockTime,
		Brightness = Lighting.Brightness,
		Ambient = Lighting.Ambient,
		OutdoorAmbient = Lighting.OutdoorAmbient,
	}
end

function QA.RestoreLighting(saved: { ClockTime: number, Brightness: number, Ambient: Color3, OutdoorAmbient: Color3 })
	Lighting.ClockTime = saved.ClockTime
	Lighting.Brightness = saved.Brightness
	Lighting.Ambient = saved.Ambient
	Lighting.OutdoorAmbient = saved.OutdoorAmbient
end

function QA.BuildGobyDeepDive(): { camera: { number }, lookAt: { number } }
	local folder = getStageFolder()
	local liveGoby = ReplicatedStorage.Assets.FishModels.Common.Fish_Goby
	local batch = ServerStorage:FindFirstChild("Fishnett_Refined_Color_Batch")
	local stagedGoby = if batch and batch:FindFirstChild("Common") then batch.Common:FindFirstChild("Fish_Goby") else nil
	local refGoby = stagedGoby or ServerStorage:WaitForChild("Fishnett_Refined_Goby_Pilot")

	-- Neutral matte slate backdrop so both pale and dark fish markings read accurately
	makeBackdrop(folder, STAGE_ORIGIN + Vector3.new(0, 0, -5), Vector3.new(26, 14, 0.4), Color3.fromRGB(168, 178, 188))

	-- Top row: Live Palette Goby (left) vs Normalized Refined Goby side + 3/4 + dorsal (middle/right)
	local topLeft = assert(cloneMeshClean(liveGoby, "Live_Goby"))
	topLeft.CFrame = CFrame.new(STAGE_ORIGIN + Vector3.new(-6, 2.2, 0)) * CFrame.Angles(0, math.rad(90), 0)
	topLeft.Parent = folder

	local topMid = assert(cloneMeshClean(refGoby, "Refined_Goby_Side"))
	topMid.CFrame = CFrame.new(STAGE_ORIGIN + Vector3.new(-1.5, 2.2, 0)) * CFrame.Angles(0, math.rad(90), 0)
	topMid.Parent = folder

	local topThreeQuarter = assert(cloneMeshClean(refGoby, "Refined_Goby_34"))
	topThreeQuarter.CFrame = CFrame.new(STAGE_ORIGIN + Vector3.new(3.0, 2.2, 0)) * CFrame.Angles(math.rad(-14), math.rad(55), 0)
	topThreeQuarter.Parent = folder

	local topDorsal = assert(cloneMeshClean(refGoby, "Refined_Goby_Dorsal"))
	topDorsal.CFrame = CFrame.new(STAGE_ORIGIN + Vector3.new(7.2, 2.2, 0)) * CFrame.Angles(math.rad(-75), math.rad(90), 0)
	topDorsal.Parent = folder

	-- Bottom row: 8 Mutation tints on Normalized Refined Goby
	for i, mut in ipairs(MUTATIONS) do
		local m = assert(cloneMeshClean(refGoby, "Refined_Goby_" .. mut.id))
		m.Size = m.Size * 0.72
		m.Color = Color3.new(1, 1, 1):Lerp(mut.color, mut.weight)
		local x = -7.8 + (i - 1) * 2.22
		m.CFrame = CFrame.new(STAGE_ORIGIN + Vector3.new(x, -2.0, 0)) * CFrame.Angles(0, math.rad(90), 0)
		m.Parent = folder
		if mut.id ~= "Base" then
			local hl = Instance.new("Highlight")
			hl.Adornee = m
			hl.DepthMode = Enum.HighlightDepthMode.Occluded
			hl.FillColor = mut.color
			hl.FillTransparency = 0.72
			hl.OutlineColor = mut.color
			hl.OutlineTransparency = 0.2
			hl.Parent = m
		end
	end

	return {
		camera = { STAGE_ORIGIN.X, STAGE_ORIGIN.Y + 0.3, STAGE_ORIGIN.Z + 14.5 },
		lookAt = { STAGE_ORIGIN.X, STAGE_ORIGIN.Y + 0.1, STAGE_ORIGIN.Z },
	}
end

function QA.BuildTierSheet(tierName: string): { camera: { number }, lookAt: { number } }
	local folder = getStageFolder()
	local liveRoot = ReplicatedStorage.Assets.FishModels
	local batch = ServerStorage:FindFirstChild("Fishnett_Refined_Color_Batch")
	local stage = ServerStorage:FindFirstChild("Fishnett_Refined_Color_Stage")

	makeBackdrop(folder, STAGE_ORIGIN + Vector3.new(0, 0, -5), Vector3.new(34, 22, 0.4), Color3.fromRGB(168, 178, 188))

	local entries: { { tier: string, name: string } } = {}
	for _, s in ipairs(SPECIES_ORDER) do
		if s.tier == tierName then
			table.insert(entries, s)
		end
	end

	-- 2 columns of pairs (Live left, Refined right) x up to 5 rows
	for i, entry in ipairs(entries) do
		local col = math.floor((i - 1) / 5) -- 0 or 1
		local row = (i - 1) % 5 -- 0..4
		local baseX = if col == 0 then -6.4 else 6.4
		local y = 6.2 - row * 3.1

		local liveModel = liveRoot[entry.tier]:FindFirstChild(entry.name)
		local stagedTier = if batch then batch:FindFirstChild(entry.tier) else nil
		local stagedModel = if stagedTier then stagedTier:FindFirstChild(entry.name) else nil
		local refSource = stagedModel or (if stage then stage:FindFirstChild(entry.name) else nil)

		if liveModel then
			local l = cloneMeshClean(liveModel, "Live_" .. entry.name)
			if l then
				normalizeWidthScale(l, 2.8)
				local isFlat = entry.name == "Fish_Flounder" or entry.name == "Fish_Sole"
				local rot = if isFlat then CFrame.Angles(math.rad(-72), math.rad(90), 0) else CFrame.Angles(0, math.rad(90), 0)
				l.CFrame = CFrame.new(STAGE_ORIGIN + Vector3.new(baseX - 2.3, y, 0)) * rot
				l.Parent = folder
			end
		end
		if refSource then
			local r = cloneMeshClean(refSource, "Refined_" .. entry.name)
			if r then
				normalizeWidthScale(r, 2.8)
				local isFlat = entry.name == "Fish_Flounder" or entry.name == "Fish_Sole"
				local rot = if isFlat then CFrame.Angles(math.rad(-72), math.rad(90), 0) else CFrame.Angles(0, math.rad(90), 0)
				r.CFrame = CFrame.new(STAGE_ORIGIN + Vector3.new(baseX + 2.3, y, 0)) * rot
				r.Parent = folder
			end
		end
	end

	return {
		camera = { STAGE_ORIGIN.X, STAGE_ORIGIN.Y, STAGE_ORIGIN.Z + 22.5 },
		lookAt = { STAGE_ORIGIN.X, STAGE_ORIGIN.Y, STAGE_ORIGIN.Z },
	}
end

function QA.Teardown()
	local existing = workspace:FindFirstChild(STAGE_NAME)
	if existing then
		existing:Destroy()
	end
end

return QA
