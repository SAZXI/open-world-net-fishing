--!strict
--[[
	Personal-view Showcase Slot visuals:
	- Renders local player's showcased fish gently floating over Slot1-Slot3 basins.
	- Shows a clean BillboardGui with fish name, size tier, mutations, Coins/sec, and stored coins.
	- Dynamically updates each slot's ProximityPrompt ActionText.
]]

local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local EconomyConstants = require(Shared:WaitForChild("EconomyConstants"))
local FishConfig = require(Shared:WaitForChild("FishConfig"))
local UpgradesConfig = require(Shared:WaitForChild("UpgradesConfig"))

local EconomyStateStore = require(script.Parent:WaitForChild("EconomyStateStore"))
local ShowcasePulse = require(script.Parent:WaitForChild("ShowcasePulse"))
local FishVisualRigUtil = require(
	script.Parent.Parent:WaitForChild("NetCasting"):WaitForChild("FishVisualRigUtil")
)
local MutationVfx = require(script.Parent.Parent:WaitForChild("NetCasting"):WaitForChild("MutationVfx"))

type SlotVisual = {
	slotIndex: number,
	slotModel: Model,
	poolPart: BasePart,
	prompt: ProximityPrompt?,
	statusGui: BillboardGui,
	titleLabel: TextLabel,
	subLabel: TextLabel,
	rigHandle: FishVisualRigUtil.RiggedFishHandle?,
	fishModel: Model?,
	fishBody: Part?,
	fishTail: Part?,
	mutationGlow: Part?,
	mutationEffect: MutationVfx.Effect?,
	isRainbow: boolean,
	sizeSpec: FishConfig.ShadowSizeSpec?,
	visualScale: number,
	currentUid: string?,
}

local VISUALS_FOLDER_NAME = "ShowcaseFishVisuals"

local MUTATION_COLORS: { [string]: Color3 } = {
	Gold = Color3.fromRGB(255, 210, 72),
	Bubble = Color3.fromRGB(115, 232, 255),
	Moss = Color3.fromRGB(108, 224, 132),
	Frost = Color3.fromRGB(172, 232, 255),
	Lantern = Color3.fromRGB(255, 194, 92),
	Coral = Color3.fromRGB(255, 132, 148),
	Storm = Color3.fromRGB(132, 168, 255),
	Star = Color3.fromRGB(255, 242, 152),
	Shadow = Color3.fromRGB(136, 98, 208),
	Rainbow = Color3.fromRGB(255, 168, 236),
}

local ShowcaseVisualController = {}

local visualsFolder: Folder
local slotVisuals: { [number]: SlotVisual } = {}

local function ensureVisualsFolder(): Folder
	if visualsFolder and visualsFolder.Parent then
		return visualsFolder
	end
	local existing = workspace:FindFirstChild(VISUALS_FOLDER_NAME)
	if existing and existing:IsA("Folder") then
		visualsFolder = existing
		return visualsFolder
	end
	local folder = Instance.new("Folder")
	folder.Name = VISUALS_FOLDER_NAME
	folder.Parent = workspace
	visualsFolder = folder
	return folder
end

local RARITY_BASE_COLORS: { [string]: Color3 } = {
	Common = Color3.fromRGB(98, 152, 192),
	Uncommon = Color3.fromRGB(58, 175, 212),
	Unusual = Color3.fromRGB(72, 198, 154),
	Fine = Color3.fromRGB(138, 126, 232),
	Rare = Color3.fromRGB(218, 174, 72),
	DoubleRare = Color3.fromRGB(224, 96, 138),
	SuperRare = Color3.fromRGB(246, 214, 118),
}

local function clearSlotFish(sv: SlotVisual)
	sv.currentUid = nil
	sv.isRainbow = false
	sv.sizeSpec = nil
	sv.visualScale = 0.62
	sv.fishBody = nil
	sv.fishTail = nil
	sv.mutationGlow = nil
	sv.mutationEffect = nil
	if sv.rigHandle then
		FishVisualRigUtil.DestroyHandle(sv.rigHandle)
		sv.rigHandle = nil
	end
	if sv.fishModel and sv.fishModel.Parent then
		sv.fishModel:Destroy()
	end
	sv.fishModel = nil
end

local function buildSlotFish(sv: SlotVisual, fish: EconomyStateStore.FishInstance)
	clearSlotFish(sv)

	local fishSpec = FishConfig.Get(fish.fishId)
	local sizeClass = if fishSpec then fishSpec.SizeClass else "M"
	local sizeSpec = FishConfig.ShadowSizes[sizeClass] or FishConfig.ShadowSizes.M
	local tierSizeSpec = FishConfig.ResolveSizeTier(fish.sizeTier)
	local tierScalar = FishConfig.GetSizeTierScalar(fish.sizeTier)
	local folder = ensureVisualsFolder()

	-- Prefer rigged 3D hero model resolved dynamically via FishConfig; fall back cleanly for unmodeled species
	local rigScale = math.clamp(0.68 * tierSizeSpec.VisualScale, 0.48, 1.25)
	local rigHandle = FishVisualRigUtil.CloneHeroFish(
		fish.fishId,
		rigScale,
		folder,
		"ShowcaseFish_" .. tostring(sv.slotIndex),
		false
	)
	if rigHandle then
		FishVisualRigUtil.ApplyMutationVisuals(rigHandle, fish.mutations)
		FishVisualRigUtil.AttachSoftFillLight(rigHandle, 0.45, 6.5)
		local visualSpec = FishConfig.GetVisualSpec(fish.fishId)
		local baseAnimSpeed = if visualSpec then visualSpec.BaseAnimSpeed else 1.0
		local behavior = FishConfig.GetArchetypeBehavior(if visualSpec then visualSpec.ShadowGroup else nil)
		local orbitLinearSpeed = 1.25 * 0.85
		local showcaseSwimSpeed = FishVisualRigUtil.ComputeSwimSpeed(
			orbitLinearSpeed,
			behavior.CruiseSpeed,
			baseAnimSpeed,
			tierScalar.TurnMultiplier,
			false,
			false
		)
		FishVisualRigUtil.SetSwimSpeed(rigHandle, showcaseSwimSpeed)
		-- Steady right-hand circular pool orbit (angular velocity = -0.85 rad/s)
		FishVisualRigUtil.SetTurnCurvature(rigHandle, -0.85)

		sv.rigHandle = rigHandle
		sv.fishModel = rigHandle.model
		sv.isRainbow = rigHandle.isRainbow
		sv.sizeSpec = sizeSpec
		sv.visualScale = rigScale
		sv.currentUid = fish.uid
		return
	end

	local baseColor = RARITY_BASE_COLORS[fish.rarity] or RARITY_BASE_COLORS.Common
	local mutColor: Color3? = nil
	local secondaryMutColor: Color3? = nil
	local isRainbow = false
	for _, mutId in ipairs(fish.mutations) do
		if mutId == "Rainbow" then
			isRainbow = true
		end
	end
	if #fish.mutations >= 2 then
		local c1 = MUTATION_COLORS[fish.mutations[1]]
		local c2 = MUTATION_COLORS[fish.mutations[2]]
		mutColor = if c1 and c2 then c1:Lerp(c2, 0.5) else (c1 or c2)
		secondaryMutColor = c2
	elseif #fish.mutations > 0 then
		mutColor = MUTATION_COLORS[fish.mutations[1]]
	end
	if mutColor then
		baseColor = baseColor:Lerp(mutColor, 0.55)
	end

	local model = Instance.new("Model")
	model.Name = "ShowcaseFish_" .. tostring(sv.slotIndex)
	model.Parent = folder

	local scale = math.clamp(0.62 * tierSizeSpec.VisualScale, 0.45, 1.15)
	local body = Instance.new("Part")
	body.Name = "Body"
	body.Shape = Enum.PartType.Ball
	body.Anchored = true
	body.CanCollide = false
	body.CanQuery = false
	body.CastShadow = false
	body.Material = Enum.Material.SmoothPlastic
	body.Color = baseColor
	body.Size = Vector3.new(sizeSpec.BodyWidth * scale, sizeSpec.BodyWidth * scale * 0.72, sizeSpec.BodyLength * scale)
	body.Parent = model

	local tail = Instance.new("Part")
	tail.Name = "Tail"
	tail.Shape = Enum.PartType.Wedge
	tail.Anchored = true
	tail.CanCollide = false
	tail.CanQuery = false
	tail.CastShadow = false
	tail.Material = Enum.Material.SmoothPlastic
	tail.Color = if secondaryMutColor
		then baseColor:Lerp(secondaryMutColor, 0.55)
		else baseColor:Lerp(Color3.new(1, 1, 1), 0.15)
	tail.Size = Vector3.new(sizeSpec.BodyWidth * scale * 0.35, sizeSpec.TailWidth * scale, sizeSpec.TailLength * scale)
	tail.Parent = model

	local glowPart: Part? = nil
	if mutColor then
		local highlight = Instance.new("Highlight")
		highlight.Name = "MutationHighlight"
		highlight.Adornee = body
		highlight.DepthMode = Enum.HighlightDepthMode.Occluded
		MutationVfx.StyleHighlight(highlight, fish.mutations[1], secondaryMutColor)
		highlight.Parent = body
	end
	sv.mutationEffect = MutationVfx.Attach(body, fish.mutations)

	model.PrimaryPart = body
	sv.fishModel = model
	sv.fishBody = body
	sv.fishTail = tail
	sv.mutationGlow = glowPart
	sv.isRainbow = isRainbow
	sv.sizeSpec = sizeSpec
	sv.visualScale = scale
	sv.currentUid = fish.uid
end

local function setupSlotVisuals(slotsFolder: Instance)
	local plot = slotsFolder.Parent
	-- Plot identity is available even if StreamingEnabled has not loaded the tank.
	local singleAquarium = plot ~= nil and (plot.Name == "Plot_01" or plot:GetAttribute("HarborCourtyardLayout") == true)
	for idx = 1, EconomyConstants.SHOWCASE_SLOT_COUNT do
		local slotModel = slotsFolder:FindFirstChild("Slot" .. tostring(idx))
		if slotModel and slotModel:IsA("Model") then
			local poolWater = slotModel:FindFirstChild("PoolWater")
			local poolFrame = slotModel:FindFirstChild("PoolFrame")
			local adornee: BasePart? = if poolWater and poolWater:IsA("BasePart")
				then poolWater
				elseif poolFrame and poolFrame:IsA("BasePart") then poolFrame
				else nil

			if adornee then
				-- Hide static placeholder PadLabel
				local oldLabel = adornee:FindFirstChild("PadLabel")
				if oldLabel and oldLabel:IsA("BillboardGui") then
					oldLabel.Enabled = false
				end

				local bb = Instance.new("BillboardGui")
				bb.Name = "ShowcaseStatusGui"
				bb.Adornee = adornee
				bb.Size = UDim2.fromOffset(268, 50)
				bb.StudsOffset = Vector3.new(0, 3.3, 0)
				bb.MaxDistance = 65
				bb.AlwaysOnTop = false
				if not singleAquarium then bb.Parent = adornee end

				local card = Instance.new("Frame")
				card.Size = UDim2.fromScale(1, 1)
				card.BackgroundColor3 = Color3.fromRGB(18, 24, 34)
				card.BackgroundTransparency = 0.22
				card.Parent = bb

				local corner = Instance.new("UICorner")
				corner.CornerRadius = UDim.new(0, 10)
				corner.Parent = card

				local stroke = Instance.new("UIStroke")
				stroke.Color = Color3.fromRGB(130, 175, 210)
				stroke.Transparency = 0.72
				stroke.Thickness = 1
				stroke.Parent = card

				local titleLabel = Instance.new("TextLabel")
				titleLabel.Position = UDim2.fromOffset(8, 4)
				titleLabel.Size = UDim2.new(1, -16, 0, 19)
				titleLabel.BackgroundTransparency = 1
				titleLabel.Font = Enum.Font.GothamBold
				titleLabel.TextSize = 12
				titleLabel.TextColor3 = Color3.fromRGB(238, 244, 252)
				titleLabel.TextTruncate = Enum.TextTruncate.AtEnd
				titleLabel.Text = string.format("Slot %d • Empty", idx)
				titleLabel.Parent = card

				local subLabel = Instance.new("TextLabel")
				subLabel.Position = UDim2.fromOffset(8, 23)
				subLabel.Size = UDim2.new(1, -16, 0, 18)
				subLabel.BackgroundTransparency = 1
				subLabel.Font = Enum.Font.GothamMedium
				subLabel.TextSize = 11
				subLabel.TextTruncate = Enum.TextTruncate.AtEnd
				subLabel.TextColor3 = Color3.fromRGB(165, 180, 200)
				subLabel.Text = "Place a fish to earn Coins"
				subLabel.Parent = card

				local prompt = Instance.new("ProximityPrompt")
				prompt.Name="ShowcaseSlotPrompt"
				prompt.ActionText="Place Fish"
				prompt.ObjectText="Showcase Slot "..idx
				prompt.HoldDuration=0
				prompt.MaxActivationDistance=9
				prompt.RequiresLineOfSight=false
				prompt:SetAttribute("SlotIndex",idx)
				prompt:SetAttribute("PlotId",Players.LocalPlayer:GetAttribute("ShowcasePlotId"))
				if singleAquarium then
					bb.Enabled = false
					prompt:Destroy()
				else
					prompt.Parent=adornee
				end
				slotVisuals[idx] = {
					slotIndex = idx,
					slotModel = slotModel,
					poolPart = adornee,
					prompt = if singleAquarium then nil else prompt,
					statusGui = bb,
					titleLabel = titleLabel,
					subLabel = subLabel,
					rigHandle = nil,
					fishModel = nil,
					fishBody = nil,
					fishTail = nil,
					mutationGlow = nil,
					mutationEffect = nil,
					isRainbow = false,
					sizeSpec = nil,
					visualScale = 0.62,
					currentUid = nil,
				}
			end
		end
	end
end

local function formatCompact(n: number): string
	local rounded = math.max(0, math.floor(n + 0.5))
	if rounded >= 1000000 then
		return string.format("%.2fM", rounded / 1000000)
	elseif rounded >= 10000 then
		return string.format("%.1fK", rounded / 1000)
	end
	local s = tostring(rounded)
	local formatted = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	if formatted:sub(1, 1) == "," then
		formatted = formatted:sub(2)
	end
	return formatted
end

local function refreshFromState(state: EconomyStateStore.EconomyClientState)
	for idx = 1, EconomyConstants.SHOWCASE_SLOT_COUNT do
		local sv = slotVisuals[idx]
		local slotData = state.showcase[idx]
		if sv and slotData then
			if not sv.prompt then
				local p = sv.slotModel:FindFirstChild("ShowcaseSlotPrompt", true)
				if p and p:IsA("ProximityPrompt") then
					sv.prompt = p
				end
			end

			local fish = slotData.fish
			if fish then
				if sv.currentUid ~= fish.uid then
					buildSlotFish(sv, fish)
					local tint = if fish.mutations[1] then MUTATION_COLORS[fish.mutations[1]] else nil
					ShowcasePulse.Emit(sv.poolPart.Position + Vector3.new(0, 0.15, 0), tint or RARITY_BASE_COLORS[fish.rarity] or Color3.fromRGB(125, 218, 231))
				end

				local spec = FishConfig.Get(fish.fishId)
				local displayName = if spec then spec.DisplayName else fish.fishId
				local tierSizeSpec = FishConfig.ResolveSizeTier(fish.sizeTier)
				local sizedName = if tierSizeSpec.Id ~= "Normal"
					then string.format("%s %s", tierSizeSpec.DisplayName, displayName)
					else displayName
				sv.titleLabel.TextTruncate = Enum.TextTruncate.AtEnd
				if #fish.mutations > 0 then
					local shownMuts: { string } = {}
					for i = 1, math.min(2, #fish.mutations) do
						table.insert(shownMuts, fish.mutations[i])
					end
					sv.titleLabel.Text = string.format("[%s] %s", table.concat(shownMuts, " + "), sizedName)
				else
					sv.titleLabel.Text = sizedName
				end

				local oddsDenom = if typeof(fish.oddsDenom) == "number"
						and fish.oddsDenom == fish.oddsDenom
						and math.abs(fish.oddsDenom) < math.huge
						and fish.oddsDenom >= 1
					then fish.oddsDenom
					else FishConfig.ComputeCatchOdds(fish.rarity, fish.mutations, tierSizeSpec.Id, fish.fishId)
				local yieldMult = UpgradesConfig.GetShowcaseYieldMultiplier(state.showcaseUpgradeLevel)
				local fallbackRate = math.max(1, math.floor(EconomyConstants.ComputeCoinsPerSecond(oddsDenom) * yieldMult + 0.5))
				local effectiveRate = if typeof(slotData.coinsPerSecond) == "number"
						and slotData.coinsPerSecond == slotData.coinsPerSecond
						and math.abs(slotData.coinsPerSecond) < math.huge
						and slotData.coinsPerSecond > 0
					then slotData.coinsPerSecond
					else fallbackRate
				local effectiveCap = if typeof(slotData.maxStoredCoins) == "number"
						and slotData.maxStoredCoins == slotData.maxStoredCoins
						and math.abs(slotData.maxStoredCoins) < math.huge
						and slotData.maxStoredCoins >= 500
					then slotData.maxStoredCoins
					else EconomyConstants.ComputeMaxStoredCoinsFromRate(effectiveRate)
				local effectiveStored = if typeof(slotData.storedCoins) == "number"
						and slotData.storedCoins == slotData.storedCoins
						and math.abs(slotData.storedCoins) < math.huge
						and slotData.storedCoins > 0
					then slotData.storedCoins
					else 0
				sv.subLabel.Text = string.format(
					"+%s/sec • %s • %s/%s",
					formatCompact(effectiveRate),
					FishConfig.FormatOdds(oddsDenom),
					formatCompact(effectiveStored),
					formatCompact(effectiveCap)
				)
				sv.subLabel.TextColor3 = if effectiveStored > 0
					then Color3.fromRGB(115, 240, 175)
					else Color3.fromRGB(185, 200, 220)

				if sv.prompt then
					sv.prompt.ActionText = if effectiveStored > 0
						then string.format("Claim +%s", formatCompact(effectiveStored))
						else "Manage Slot"
				end
			else
				if sv.currentUid ~= nil then
					clearSlotFish(sv)
				end
				sv.titleLabel.Text = string.format("Slot %d • Empty", idx)
				sv.subLabel.Text = "Place a fish to earn Coins"
				sv.subLabel.TextColor3 = Color3.fromRGB(165, 180, 200)
				if sv.prompt then
					sv.prompt.ActionText = "Place Fish"
				end
			end
		end
	end
end

local currentSlots: Instance? = nil
local scheduled = false
local function reconcileSlots()
 local id=Players.LocalPlayer:GetAttribute("ShowcasePlotId")
 local sunny=workspace:FindFirstChild("SunnyIsland")
 local plots=sunny and sunny:FindFirstChild("Plots")
 local plot=if plots and typeof(id)=="number" then plots:FindFirstChild(string.format("Plot_%02d",id)) else nil
 local slots=plot and plot:FindFirstChild("ShowcaseSlots")
 if slots then
  for i=1,EconomyConstants.SHOWCASE_SLOT_COUNT do
   local model=slots:FindFirstChild("Slot"..i)
   local water=model and model:FindFirstChild("PoolWater")
   if not model or not model:IsA("Model") or not water or not water:IsA("BasePart") then slots=nil;break end
  end
 end
 if slots==currentSlots then return end
 for _,sv in slotVisuals do
  clearSlotFish(sv)
  if sv.prompt then sv.prompt:Destroy() end
  sv.statusGui:Destroy()
 end
 table.clear(slotVisuals)
 currentSlots=slots
 if slots then
  setupSlotVisuals(slots)
  refreshFromState(EconomyStateStore.GetState())
 end
end
local function scheduleReconcile()
 if scheduled then return end
 scheduled=true
 task.defer(function() scheduled=false;reconcileSlots() end)
end

-- Only players who used the pilot publish this display. Resolve their current
-- plot at render time so a rejoin can use a different set of existing slots.
type VisitorDisplay = {
 folder: Folder,
 handles: { FishVisualRigUtil.RiggedFishHandle },
 connection: RBXScriptConnection,
}
local visitorDisplays: { [Player]: VisitorDisplay } = {}
local visitorWatches: { [Player]: { RBXScriptConnection } } = {}

local function clearVisitor(player: Player)
 local display=visitorDisplays[player]
 if not display then return end
 display.connection:Disconnect()
 for _,handle in display.handles do FishVisualRigUtil.DestroyHandle(handle) end
 display.folder:Destroy()
 visitorDisplays[player]=nil
end

local function refreshVisitor(player: Player)
 clearVisitor(player)
 if player==Players.LocalPlayer then return end
 local id=player:GetAttribute("ShowcasePlotId")
 local encoded=player:GetAttribute("PilotPublicDisplay")
 if typeof(id)~="number" or typeof(encoded)~="string" then return end
 local sunny=workspace:FindFirstChild("SunnyIsland")
 local plots=sunny and sunny:FindFirstChild("Plots")
 local plot=plots and plots:FindFirstChild(string.format("Plot_%02d",id))
 local slots=plot and plot:FindFirstChild("ShowcaseSlots")
 if not slots then return end
 local ok,data=pcall(function() return HttpService:JSONDecode(encoded) end)
 if not ok or typeof(data)~="table" then return end
 local folder=Instance.new("Folder")
 folder.Name="LocalPilotVisitorFish"
 folder.Parent=workspace
 local handles: { FishVisualRigUtil.RiggedFishHandle }={}
 local swimmers: { {root: BasePart, center: Vector3, index: number} }={}
 for index=1,3 do
  local fish=data[tostring(index)]
  local slot=slots:FindFirstChild("Slot"..index)
  local water=slot and slot:FindFirstChild("PoolWater")
  if typeof(fish)=="table" and typeof(fish.fishId)=="string" and water and water:IsA("BasePart") then
   local spec=FishConfig.Get(fish.fishId)
   if spec then
    local scale=math.clamp(0.68*FishConfig.ResolveSizeTier(fish.sizeTier).VisualScale,0.48,1.25)
    local handle=FishVisualRigUtil.CloneHeroFish(spec.Id,scale,folder,"VisitorFish"..index,false)
    local root: BasePart
    if handle then
     table.insert(handles,handle)
     if typeof(fish.mutations)=="table" then FishVisualRigUtil.ApplyMutationVisuals(handle,fish.mutations) end
     root=handle.rootPart
    else
     local body=Instance.new("Part")
     body.Shape=Enum.PartType.Ball
     body.Size=Vector3.new(0.75,0.6,1.5)*scale/0.68
     body.Anchored=true
     body.CanCollide=false;body.CanTouch=false;body.CanQuery=false
     body.Color=RARITY_BASE_COLORS[spec.Rarity] or RARITY_BASE_COLORS.Common
     body.Material=Enum.Material.SmoothPlastic
     body.Parent=folder
     root=body
    end
    table.insert(swimmers,{root=root,center=water.Position+Vector3.new(0,0.8,0),index=index})
   end
  end
 end
 local connection=RunService.RenderStepped:Connect(function()
  local t=os.clock()*0.85
  for _,swimmer in swimmers do
   local angle=t+swimmer.index*2.1
   local pos=swimmer.center+Vector3.new(math.cos(angle),math.sin(angle*2)*0.1,math.sin(angle)*1.1)
   local tangent=Vector3.new(-math.sin(angle),0,math.cos(angle))
   local cf=CFrame.lookAt(pos,pos+tangent)
   swimmer.root.CFrame=if swimmer.root:IsA("MeshPart") then FishVisualRigUtil.ToMeshCFrame(cf) else cf
  end
 end)
 visitorDisplays[player]={folder=folder,handles=handles,connection=connection}
end

local function initVisitorDisplays()
 local function watch(player: Player)
  if player==Players.LocalPlayer or visitorWatches[player] then return end
  visitorWatches[player]={
   player:GetAttributeChangedSignal("PilotPublicDisplay"):Connect(function() refreshVisitor(player) end),
   player:GetAttributeChangedSignal("ShowcasePlotId"):Connect(function() refreshVisitor(player) end),
  }
  refreshVisitor(player)
 end
 Players.PlayerAdded:Connect(watch)
 Players.PlayerRemoving:Connect(function(player)
  clearVisitor(player)
  local connections=visitorWatches[player]
  if connections then for _,connection in connections do connection:Disconnect() end end
  visitorWatches[player]=nil
 end)
 for _,player in Players:GetPlayers() do watch(player) end
 local scheduledRefresh=false
 local function changed(inst: Instance)
  if inst.Name~="ShowcaseSlots" and inst.Name~="PoolWater" and not string.match(inst.Name,"^Plot_%d%d$") then return end
  if scheduledRefresh then return end
  scheduledRefresh=true
  task.defer(function()
   scheduledRefresh=false
   for player in visitorWatches do refreshVisitor(player) end
  end)
 end
 workspace.DescendantAdded:Connect(changed)
 workspace.DescendantRemoving:Connect(changed)
end

function ShowcaseVisualController.Init()
	ensureVisualsFolder()
 Players.LocalPlayer:GetAttributeChangedSignal("ShowcasePlotId"):Connect(scheduleReconcile)
 local function changed(inst: Instance)
  if inst.Name=="ShowcaseSlots" or inst.Name=="PoolWater" or string.match(inst.Name,"^Slot[123]$") then
   scheduleReconcile()
  end
 end
 workspace.DescendantAdded:Connect(changed)
 workspace.DescendantRemoving:Connect(changed)
 initVisitorDisplays()
 scheduleReconcile()

	EconomyStateStore.Subscribe(refreshFromState)

	RunService.RenderStepped:Connect(function()
		local t = os.clock()
		for idx = 1, EconomyConstants.SHOWCASE_SLOT_COUNT do
			local sv = slotVisuals[idx]
			if not sv then
				continue
			end
			if sv.rigHandle and sv.rigHandle.model.Parent then
				local center = sv.poolPart.Position + Vector3.new(0, 1.05, 0)
				local angle = t * 0.85 + idx * 2.1
				local orbitRadius = 1.25
				local pos = center + Vector3.new(
					math.cos(angle) * orbitRadius,
					math.sin(t * 2.0 + idx) * 0.12,
					math.sin(angle) * orbitRadius
				)
				local tangent = Vector3.new(-math.sin(angle), 0, math.cos(angle))
				local pitch = math.cos(t * 2.0 + idx) * math.rad(5)
				local bankRoll = math.rad(-9)
				local cf = CFrame.lookAt(pos, pos + tangent) * CFrame.Angles(pitch, 0, bankRoll)
				sv.rigHandle.rootPart.CFrame = FishVisualRigUtil.ToMeshCFrame(cf)
				FishVisualRigUtil.UpdateMutationVisuals(sv.rigHandle, t, idx * 0.2)
			elseif sv.fishBody and sv.fishTail and sv.sizeSpec then
				local center = sv.poolPart.Position + Vector3.new(0, 1.05, 0)
				local angle = t * 0.85 + idx * 2.1
				local orbitRadius = 1.25
				local pos = center + Vector3.new(
					math.cos(angle) * orbitRadius,
					math.sin(t * 2.0 + idx) * 0.14,
					math.sin(angle) * orbitRadius
				)
				local tangent = Vector3.new(-math.sin(angle), 0, math.cos(angle))
				local cf = CFrame.lookAt(pos, pos + tangent)
				sv.fishBody.CFrame = cf
				MutationVfx.Update(sv.mutationEffect, t, idx * 0.2)
				if sv.mutationEffect and sv.mutationEffect.mutations[1] == "Rainbow" then
					local highlight = sv.fishBody:FindFirstChild("MutationHighlight")
					if highlight and highlight:IsA("Highlight") then
						local rainbowTime = if sv.mutationEffect.nextUpdate == -1 then 0.5 else t
						MutationVfx.UpdateRainbowHighlight(highlight, rainbowTime, idx * 0.2)
					end
				end
				if sv.mutationGlow then
					sv.mutationGlow.CFrame = cf
					if sv.isRainbow then
						sv.mutationGlow.Color = Color3.fromHSV((t * 0.25 + idx * 0.2) % 1, 0.75, 1)
					end
				end

				local tailAngle = math.sin(t * 4.5 + idx) * math.rad(16)
				local scale = sv.visualScale
				local tailPivot = cf * CFrame.new(0, 0, sv.sizeSpec.BodyLength * scale * 0.42)
				sv.fishTail.CFrame = tailPivot
					* CFrame.Angles(0, tailAngle, 0)
					* CFrame.new(0, 0, sv.sizeSpec.TailLength * scale * 0.42)
					* CFrame.Angles(0, 0, math.rad(90))
			end
		end
	end)
end

return ShowcaseVisualController
