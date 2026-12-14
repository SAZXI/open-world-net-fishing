--!strict
--[[
	Client-side net visuals driven by NetVisualSync:
	- Hollow ring net assembly (12 rim segments, 4 bobbers, faint inner mesh disc, tether beam).
	- Parabolic throw arc with bloom & flight tilt.
	- Staggered expanding water impact ripples, splash droplets, and catch pulse.
	- Gentle soak bobbing & rocking.
	- Smooth cinch & pull-back haul animation.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CastingConstants = require(Shared:WaitForChild("CastingConstants"))
local CosmeticsConfig = require(Shared:WaitForChild("CosmeticsConfig"))
local FishConfig = require(Shared:WaitForChild("FishConfig"))
local NetConfig = require(Shared:WaitForChild("NetConfig"))

local FishVisualRigUtil = require(script.Parent:WaitForChild("FishVisualRigUtil"))

type HaulFishVisual = {
	rigHandle: FishVisualRigUtil.RiggedFishHandle?,
	fallbackPart: Part?,
	localOffset: Vector3,
	yawOffset: number,
	phase: number,
}

type VisualEntry = {
	playerId: number,
	netId: string,
	baseRadius: number,
	color: Color3,
	model: Model,
	centerPart: Part,
	rimSegments: { Part },
	bobbers: { Part },
	discPart: Part,
	beam: Beam,
	originAnchorPart: Part,
	originAttachment: Attachment,
	netAttachment: Attachment,
	haulFish: { HaulFishVisual },
	phase: string,
	startedAt: number,
	duration: number,
	originPos: Vector3,
	targetPos: Vector3,
	catchPulseAt: number?,
	conn: RBXScriptConnection?,
}

local VISUALS_FOLDER_NAME = "NetCastingVisuals"
local RIM_SEGMENTS = 12
local RIM_THICKNESS = 0.16
local RIM_HEIGHT = 0.16
local RIPPLE_SEGMENTS = 16

local NetVisualController = {}
local activeVisuals: { [number]: VisualEntry } = {}
local visualsFolder: Folder

local function easeOutCubic(t: number): number
	local inv = 1 - t
	return 1 - inv * inv * inv
end

local function easeInOutQuad(t: number): number
	if t < 0.5 then
		return 2 * t * t
	end
	return 1 - ((-2 * t + 2) ^ 2) / 2
end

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

local function findPlayerRoot(playerId: number): BasePart?
	local player = Players:GetPlayerByUserId(playerId)
	if not player or not player.Character then
		return nil
	end
	local hrp = player.Character:FindFirstChild("HumanoidRootPart")
	if hrp and hrp:IsA("BasePart") then
		return hrp
	end
	return nil
end

local function clearHaulFish(entry: VisualEntry)
	for _, hf in ipairs(entry.haulFish) do
		if hf.rigHandle then
			FishVisualRigUtil.DestroyHandle(hf.rigHandle)
		end
		if hf.fallbackPart and hf.fallbackPart.Parent then
			hf.fallbackPart:Destroy()
		end
	end
	table.clear(entry.haulFish)
end

local function spawnHaulFishVisuals(entry: VisualEntry, previewCatches: any)
	clearHaulFish(entry)
	if typeof(previewCatches) ~= "table" then
		return
	end
	local count = math.min(3, #previewCatches)
	if count <= 0 then
		return
	end

	for i = 1, count do
		local item = previewCatches[i]
		if typeof(item) ~= "table" or typeof(item.fishId) ~= "string" then
			continue
		end

		local tierSpec = FishConfig.ResolveSizeTier(if typeof(item.sizeTier) == "string" then item.sizeTier else nil)
		local fishScale = math.clamp(0.46 * tierSpec.VisualScale, 0.34, 0.82)
		local angle = ((i - 1) / math.max(1, count)) * math.pi * 2 + 0.45
		local radial = if count == 1 then 0 else math.min(0.85, entry.baseRadius * 0.24)
		-- Place caught fish cleanly inside/above the NetMeshDisc so they stay bright and unobstructed
		local localOffset = Vector3.new(math.cos(angle) * radial, 0.18 + (i - 1) * 0.08, math.sin(angle) * radial)

		local mutations: { string }? = nil
		if typeof(item.mutations) == "table" then
			local list: { string } = {}
			for _, m in ipairs(item.mutations) do
				if typeof(m) == "string" then
					table.insert(list, m)
				end
			end
			if #list > 0 then
				mutations = list
			end
		end

		local handle = FishVisualRigUtil.CloneHeroFish(
			item.fishId,
			fishScale,
			entry.model,
			"HaulFish_" .. tostring(i),
			true
		)
		if handle then
			FishVisualRigUtil.ApplyMutationVisuals(handle, mutations)
			FishVisualRigUtil.AttachSoftFillLight(handle, 0.50, 6.5)
			local visualSpec = FishConfig.GetVisualSpec(item.fishId)
			FishVisualRigUtil.SetSwimSpeed(handle, if visualSpec then visualSpec.BaseAnimSpeed * 1.15 else 1.15)
			FishVisualRigUtil.CrossfadeMode(handle, "Swim", 0.05)
			table.insert(entry.haulFish, {
				rigHandle = handle,
				fallbackPart = nil,
				localOffset = localOffset,
				yawOffset = angle + math.pi * 0.5,
				phase = i * 1.9,
			})
		else
			-- Lightweight procedural fallback for unmodeled species resolved via FishConfig
			local fallback = Instance.new("Part")
			fallback.Name = "HaulFishFallback_" .. tostring(i)
			fallback.Shape = Enum.PartType.Ball
			fallback.Anchored = true
			fallback.CanCollide = false
			fallback.CanQuery = false
			fallback.CanTouch = false
			fallback.CastShadow = false
			fallback.Material = Enum.Material.SmoothPlastic
			fallback.Color = Color3.fromRGB(98, 175, 212)
			fallback.Size = Vector3.new(0.42 * fishScale, 0.36 * fishScale, 1.15 * fishScale)
			fallback.Parent = entry.model
			table.insert(entry.haulFish, {
				rigHandle = nil,
				fallbackPart = fallback,
				localOffset = localOffset,
				yawOffset = angle + math.pi * 0.5,
				phase = i * 1.9,
			})
		end
	end
end

local function updateHaulFishPoses(entry: VisualEntry, netCF: CFrame, netScale: number, now: number)
	if #entry.haulFish == 0 then
		return
	end
	local spread = math.clamp(netScale, 0.35, 1.0)
	for _, hf in ipairs(entry.haulFish) do
		local pocketOffset = Vector3.new(hf.localOffset.X * spread, hf.localOffset.Y, hf.localOffset.Z * spread)
		local fishCF = netCF
			* CFrame.new(pocketOffset)
			* CFrame.Angles(0, hf.yawOffset + math.sin(now * 3.0 + hf.phase) * 0.18, 0)
		local worldY = fishCF.Position.Y

		if hf.rigHandle and hf.rigHandle.model.Parent then
			-- Crossfade Swim_Loop -> Flop_Loop smoothly once lifted above water surface Y = 0
			if worldY > 0.05 then
				FishVisualRigUtil.CrossfadeMode(hf.rigHandle, "Flop", 0.22)
			else
				FishVisualRigUtil.CrossfadeMode(hf.rigHandle, "Swim", 0.15)
			end
			hf.rigHandle.rootPart.CFrame = FishVisualRigUtil.ToMeshCFrame(fishCF)
			if hf.rigHandle.isRainbow then
				FishVisualRigUtil.UpdateRainbowHighlight(hf.rigHandle, now, hf.phase)
			end
		elseif hf.fallbackPart and hf.fallbackPart.Parent then
			local wriggle = if worldY > 0.05 then math.sin(now * 16 + hf.phase) * math.rad(24) else 0
			hf.fallbackPart.CFrame = fishCF * CFrame.Angles(0, wriggle, wriggle * 0.5)
		end
	end
end

local function destroyVisual(playerId: number)
	local entry = activeVisuals[playerId]
	if not entry then
		return
	end
	activeVisuals[playerId] = nil

	if entry.conn then
		entry.conn:Disconnect()
		entry.conn = nil
	end
	clearHaulFish(entry)
	if entry.originAttachment and entry.originAttachment.Parent then
		entry.originAttachment:Destroy()
	end
	if entry.model and entry.model.Parent then
		entry.model:Destroy()
	end
end

local function poseNetAssembly(entry: VisualEntry, centerCF: CFrame, radiusScale: number)
	local r = math.max(0.45, entry.baseRadius * radiusScale)
	local segLen = 2 * r * math.sin(math.pi / RIM_SEGMENTS) * 1.06

	entry.centerPart.CFrame = centerCF

	for i, seg in ipairs(entry.rimSegments) do
		local angle = ((i - 1) / RIM_SEGMENTS) * math.pi * 2
		local localPos = Vector3.new(math.cos(angle) * r, 0, math.sin(angle) * r)
		local tangent = Vector3.new(-math.sin(angle), 0, math.cos(angle))
		local localCF = CFrame.lookAt(localPos, localPos + tangent) * CFrame.Angles(0, math.rad(90), 0)
		seg.Size = Vector3.new(segLen, RIM_HEIGHT, RIM_THICKNESS)
		seg.CFrame = centerCF * localCF
	end

	local bobberScale = math.clamp(0.45 + 0.55 * radiusScale, 0.4, 1)
	local bobberDiam = 0.34 * bobberScale
	for i, bobber in ipairs(entry.bobbers) do
		local angle = ((i - 1) / 4) * math.pi * 2
		local localPos = Vector3.new(math.cos(angle) * r, 0.07 * bobberScale, math.sin(angle) * r)
		bobber.Size = Vector3.new(bobberDiam, bobberDiam, bobberDiam)
		bobber.CFrame = centerCF * CFrame.new(localPos)
	end

	local discDiam = r * 1.92
	entry.discPart.Size = Vector3.new(0.06, discDiam, discDiam)
	entry.discPart.CFrame = centerCF * CFrame.Angles(0, 0, math.rad(90))
end

local function spawnHollowRipple(centerPos: Vector3, color: Color3, startRadius: number, endRadius: number, duration: number, delaySeconds: number?)
	local folder = ensureVisualsFolder()
	local delayTime = delaySeconds or 0

	task.delay(delayTime, function()
		if not folder.Parent then
			return
		end

		local rippleModel = Instance.new("Model")
		rippleModel.Name = "WaterRipple"
		rippleModel.Parent = folder

		local segments: { Part } = table.create(RIPPLE_SEGMENTS)
		for i = 1, RIPPLE_SEGMENTS do
			local seg = Instance.new("Part")
			seg.Name = "RippleSeg_" .. tostring(i)
			seg.Shape = Enum.PartType.Block
			seg.Anchored = true
			seg.CanCollide = false
			seg.CanQuery = false
			seg.CastShadow = false
			seg.Material = Enum.Material.Neon
			seg.Color = color
			seg.Transparency = 0.25
			seg.Size = Vector3.new(0.5, 0.06, 0.1)
			seg.Parent = rippleModel
			segments[i] = seg
		end

		local started = os.clock()
		local conn: RBXScriptConnection
		conn = RunService.Heartbeat:Connect(function()
			if not rippleModel.Parent then
				conn:Disconnect()
				return
			end

			local alpha = math.clamp((os.clock() - started) / duration, 0, 1)
			local eased = easeOutCubic(alpha)
			local r = startRadius + (endRadius - startRadius) * eased
			local segLen = 2 * r * math.sin(math.pi / RIPPLE_SEGMENTS) * 1.05
			local trans = 0.25 + eased * 0.75
			local basePos = centerPos + Vector3.new(0, 0.07, 0)

			for i, seg in ipairs(segments) do
				local angle = ((i - 1) / RIPPLE_SEGMENTS) * math.pi * 2
				local segPos = basePos + Vector3.new(math.cos(angle) * r, 0, math.sin(angle) * r)
				local tangent = Vector3.new(-math.sin(angle), 0, math.cos(angle))
				seg.Size = Vector3.new(segLen, 0.06, 0.1)
				seg.CFrame = CFrame.lookAt(segPos, segPos + tangent) * CFrame.Angles(0, math.rad(90), 0)
				seg.Transparency = trans
			end

			if alpha >= 1 then
				conn:Disconnect()
				rippleModel:Destroy()
			end
		end)
	end)
end

local function spawnSplashDroplets(centerPos: Vector3, baseRadius: number)
	local folder = ensureVisualsFolder()
	local dropletColor = Color3.fromRGB(220, 245, 255)

	for i = 1, 4 do
		local angle = ((i - 1) / 4) * math.pi * 2 + 0.35
		local dir = Vector3.new(math.cos(angle), 0, math.sin(angle))
		local startPos = centerPos + dir * (baseRadius * 0.45) + Vector3.new(0, 0.15, 0)
		local endPos = centerPos + dir * (baseRadius * 0.95) + Vector3.new(0, 0.05, 0)

		local drop = Instance.new("Part")
		drop.Name = "SplashDroplet"
		drop.Shape = Enum.PartType.Ball
		drop.Anchored = true
		drop.CanCollide = false
		drop.CanQuery = false
		drop.CastShadow = false
		drop.Material = Enum.Material.SmoothPlastic
		drop.Color = dropletColor
		drop.Transparency = 0.2
		drop.Size = Vector3.new(0.22, 0.22, 0.22)
		drop.Position = startPos
		drop.Parent = folder

		local started = os.clock()
		local life = 0.42
		local conn: RBXScriptConnection
		conn = RunService.Heartbeat:Connect(function()
			if not drop.Parent then
				conn:Disconnect()
				return
			end
			local alpha = math.clamp((os.clock() - started) / life, 0, 1)
			local arcY = 4 * alpha * (1 - alpha) * 1.65
			drop.Position = startPos:Lerp(endPos, alpha) + Vector3.new(0, arcY, 0)
			drop.Transparency = 0.2 + alpha * 0.8
			if alpha >= 1 then
				conn:Disconnect()
				drop:Destroy()
			end
		end)
	end
end

local function updateTetherAttachment(entry: VisualEntry, fallbackPos: Vector3)
	local hrp = findPlayerRoot(entry.playerId)
	if hrp then
		if entry.originAttachment.Parent ~= hrp then
			entry.originAttachment.Parent = hrp
			entry.originAttachment.Position = Vector3.zero
		end
	else
		entry.originAnchorPart.Position = fallbackPos
		if entry.originAttachment.Parent ~= entry.originAnchorPart then
			entry.originAttachment.Parent = entry.originAnchorPart
			entry.originAttachment.Position = Vector3.zero
		end
	end
end

local function createVisualEntry(playerId: number, netId: string, originPos: Vector3, targetPos: Vector3): VisualEntry
	destroyVisual(playerId)

	local netSpec = NetConfig.Get(netId)
	local color = if netSpec then netSpec.Color else Color3.fromRGB(235, 198, 128)
	local baseRadius = (if netSpec then netSpec.RingDiameter else 6.5) * 0.5
	local bobberColor = color:Lerp(Color3.new(1, 1, 1), 0.35)
	local rimMaterial = Enum.Material.SmoothPlastic

	local ownerPlayer = Players:GetPlayerByUserId(playerId)
	if ownerPlayer then
		local skinId = ownerPlayer:GetAttribute("EquippedNetSkin")
		local skinSpec = if typeof(skinId) == "string" then CosmeticsConfig.Get(skinId) else nil
		if skinSpec and skinSpec.Slot == "netSkin" then
			color = skinSpec.PrimaryColor
			bobberColor = skinSpec.AccentColor or color:Lerp(Color3.new(1, 1, 1), 0.35)
			if skinSpec.UseNeonRim then
				rimMaterial = Enum.Material.Neon
			end
		end
	end

	local folder = ensureVisualsFolder()
	local model = Instance.new("Model")
	model.Name = "NetVisual_" .. tostring(playerId)
	model.Parent = folder

	local centerPart = Instance.new("Part")
	centerPart.Name = "NetCenter"
	centerPart.Anchored = true
	centerPart.CanCollide = false
	centerPart.CanQuery = false
	centerPart.CastShadow = false
	centerPart.Transparency = 1
	centerPart.Size = Vector3.new(0.2, 0.2, 0.2)
	centerPart.Position = targetPos
	centerPart.Parent = model

	local rimSegments: { Part } = table.create(RIM_SEGMENTS)
	for i = 1, RIM_SEGMENTS do
		local seg = Instance.new("Part")
		seg.Name = "NetRim_" .. tostring(i)
		seg.Shape = Enum.PartType.Block
		seg.Anchored = true
		seg.CanCollide = false
		seg.CanQuery = false
		seg.CastShadow = false
		seg.Material = rimMaterial
		seg.Color = color
		seg.Transparency = 0.08
		seg.Parent = model
		rimSegments[i] = seg
	end

	local bobbers: { Part } = table.create(4)
	for i = 1, 4 do
		local bobber = Instance.new("Part")
		bobber.Name = "NetBobber_" .. tostring(i)
		bobber.Shape = Enum.PartType.Ball
		bobber.Anchored = true
		bobber.CanCollide = false
		bobber.CanQuery = false
		bobber.CastShadow = false
		bobber.Material = Enum.Material.Neon
		bobber.Color = bobberColor
		bobber.Transparency = 0.1
		bobber.Parent = model
		bobbers[i] = bobber
	end

	local discPart = Instance.new("Part")
	discPart.Name = "NetMeshDisc"
	discPart.Shape = Enum.PartType.Cylinder
	discPart.Anchored = true
	discPart.CanCollide = false
	discPart.CanQuery = false
	discPart.CastShadow = false
	discPart.Material = Enum.Material.ForceField
	discPart.Color = color
	discPart.Transparency = 0.82
	discPart.Parent = model

	local light = Instance.new("PointLight")
	light.Color = color
	light.Range = 12
	light.Brightness = 0.9
	light.Parent = centerPart

	local originAnchorPart = Instance.new("Part")
	originAnchorPart.Name = "OriginAnchor"
	originAnchorPart.Anchored = true
	originAnchorPart.CanCollide = false
	originAnchorPart.CanQuery = false
	originAnchorPart.CastShadow = false
	originAnchorPart.Transparency = 1
	originAnchorPart.Size = Vector3.new(0.2, 0.2, 0.2)
	originAnchorPart.Position = originPos
	originAnchorPart.Parent = model

	local originAttachment = Instance.new("Attachment")
	originAttachment.Name = "TetherOrigin"
	local hrp = findPlayerRoot(playerId)
	originAttachment.Parent = hrp or originAnchorPart

	local netAttachment = Instance.new("Attachment")
	netAttachment.Name = "TetherNet"
	netAttachment.Parent = centerPart

	local beam = Instance.new("Beam")
	beam.Name = "TetherLine"
	beam.Attachment0 = originAttachment
	beam.Attachment1 = netAttachment
	beam.Color = ColorSequence.new(color)
	beam.Transparency = NumberSequence.new(0.45)
	beam.Width0 = 0.07
	beam.Width1 = 0.07
	beam.FaceCamera = true
	beam.Segments = 8
	beam.CurveSize0 = -2.0
	beam.CurveSize1 = -1.2
	beam.Parent = centerPart

	local entry: VisualEntry = {
		playerId = playerId,
		netId = netId,
		baseRadius = baseRadius,
		color = color,
		model = model,
		centerPart = centerPart,
		rimSegments = rimSegments,
		bobbers = bobbers,
		discPart = discPart,
		beam = beam,
		originAnchorPart = originAnchorPart,
		originAttachment = originAttachment,
		netAttachment = netAttachment,
		haulFish = {},
		phase = "Cast",
		startedAt = os.clock(),
		duration = 0.5,
		originPos = originPos,
		targetPos = targetPos,
		catchPulseAt = nil,
		conn = nil,
	}

	entry.conn = RunService.Heartbeat:Connect(function()
		if not entry.model.Parent then
			destroyVisual(playerId)
			return
		end

		local now = os.clock()
		updateTetherAttachment(entry, entry.originPos)

		if entry.phase == "Cast" then
			local alpha = math.clamp((now - entry.startedAt) / math.max(entry.duration, 0.05), 0, 1)
			local launchPos = entry.originPos + Vector3.new(0, 1.4, 0)
			local dist = (entry.targetPos - launchPos).Magnitude
			local arcPeak = math.clamp(dist * 0.28, 4.5, 11)
			local arcY = 4 * alpha * (1 - alpha) * arcPeak
			local pos = launchPos:Lerp(entry.targetPos, alpha) + Vector3.new(0, arcY, 0)

			local horiz = Vector3.new(entry.targetPos.X - launchPos.X, 0, entry.targetPos.Z - launchPos.Z)
			local forwardDir = if horiz.Magnitude > 1e-4 then horiz.Unit else Vector3.new(0, 0, -1)
			local levelBlend = (1 - alpha) * (1 - alpha)
			local pitch = math.rad(28 * (1 - 2 * alpha)) * levelBlend
			local cf = CFrame.lookAt(pos, pos + forwardDir) * CFrame.Angles(pitch, 0, 0)

			local scale = 0.25 + 0.75 * easeOutCubic(alpha)
			entry.beam.CurveSize0 = -2.2
			entry.beam.CurveSize1 = -1.2
			poseNetAssembly(entry, cf, scale)
		elseif entry.phase == "Splash" then
			local t = now - entry.startedAt
			local bobY = math.sin(t * 2.1) * 0.12

			local catchDip = 0
			if entry.catchPulseAt then
				local pulseAge = now - entry.catchPulseAt
				if pulseAge < 0.45 then
					catchDip = -math.sin((pulseAge / 0.45) * math.pi) * 0.3
				else
					entry.catchPulseAt = nil
				end
			end

			local pitchRock = math.rad(2.5) * math.sin(t * 1.7)
			local rollRock = math.rad(2.2) * math.cos(t * 1.4)
			local pos = entry.targetPos + Vector3.new(0, 0.06 + bobY + catchDip, 0)
			local cf = CFrame.new(pos) * CFrame.Angles(pitchRock, t * 0.12, rollRock)
			local pulseScale = 1 + math.sin(t * 2.8) * 0.03

			entry.beam.CurveSize0 = -1.6
			entry.beam.CurveSize1 = -1.0
			poseNetAssembly(entry, cf, pulseScale)
		elseif entry.phase == "Haul" then
			local alpha = math.clamp((now - entry.startedAt) / math.max(entry.duration, 0.05), 0, 1)
			local hrpNow = findPlayerRoot(entry.playerId)
			local dest = (if hrpNow then hrpNow.Position else entry.originPos) + Vector3.new(0, 1.0, 0)

			local skimAlpha = easeInOutQuad(alpha)
			local liftAlpha = math.pow(alpha, 1.6)
			local x = entry.targetPos.X + (dest.X - entry.targetPos.X) * skimAlpha
			local z = entry.targetPos.Z + (dest.Z - entry.targetPos.Z) * skimAlpha
			local y = entry.targetPos.Y + (dest.Y - entry.targetPos.Y) * liftAlpha
			local pos = Vector3.new(x, y + 0.08, z)

			local cinchAlpha = math.clamp(alpha / 0.35, 0, 1)
			local scale = 1.0 - 0.68 * easeOutCubic(cinchAlpha)

			local toDest = Vector3.new(dest.X - pos.X, 0, dest.Z - pos.Z)
			local cf = if toDest.Magnitude > 1e-4
				then CFrame.lookAt(pos, pos + toDest.Unit) * CFrame.Angles(math.rad(-10 * liftAlpha), 0, 0)
				else CFrame.new(pos)

			entry.beam.CurveSize0 = -1.6 * (1 - alpha)
			entry.beam.CurveSize1 = -1.0 * (1 - alpha)
			poseNetAssembly(entry, cf, scale)
			updateHaulFishPoses(entry, cf, scale, now)

			if alpha >= 1 then
				destroyVisual(playerId)
			end
		end
	end)

	activeVisuals[playerId] = entry
	return entry
end

function NetVisualController.TriggerCatchPulse(playerId: number)
	local entry = activeVisuals[playerId]
	if not entry or entry.phase ~= "Splash" then
		return
	end
	entry.catchPulseAt = os.clock()
	spawnHollowRipple(
		entry.targetPos,
		entry.color:Lerp(Color3.new(1, 1, 1), 0.5),
		entry.baseRadius * 0.45,
		entry.baseRadius * 1.3,
		0.45,
		0
	)
end

local function onVisualSync(payload: any)
	if typeof(payload) ~= "table" then
		return
	end
	local playerId = payload.playerId
	local action = payload.action
	if typeof(playerId) ~= "number" or typeof(action) ~= "string" then
		return
	end

	local netId = if typeof(payload.netId) == "string" then payload.netId else NetConfig.DefaultNetId

	if action == CastingConstants.VISUAL_ACTIONS.Cancel then
		destroyVisual(playerId)
		return
	end

	if action == CastingConstants.VISUAL_ACTIONS.Cast then
		if typeof(payload.originPos) ~= "Vector3" or typeof(payload.targetPos) ~= "Vector3" then
			return
		end
		local duration = if typeof(payload.duration) == "number" then payload.duration else CastingConstants.CAST_DURATION
		local entry = createVisualEntry(playerId, netId, payload.originPos, payload.targetPos)
		entry.phase = "Cast"
		entry.startedAt = os.clock()
		entry.duration = duration
		poseNetAssembly(entry, CFrame.new(payload.originPos + Vector3.new(0, 1.4, 0)), 0.25)
	elseif action == CastingConstants.VISUAL_ACTIONS.Splash then
		if typeof(payload.targetPos) ~= "Vector3" then
			return
		end
		local entry = activeVisuals[playerId]
		if not entry then
			local hrp = findPlayerRoot(playerId)
			local fallbackOrigin = if hrp then hrp.Position else payload.targetPos
			entry = createVisualEntry(playerId, netId, fallbackOrigin, payload.targetPos)
		end
		entry.phase = "Splash"
		entry.startedAt = os.clock()
		entry.targetPos = payload.targetPos
		poseNetAssembly(entry, CFrame.new(payload.targetPos + Vector3.new(0, 0.06, 0)), 1.0)

		local rippleColor = entry.color:Lerp(Color3.new(1, 1, 1), 0.6)
		spawnHollowRipple(payload.targetPos, rippleColor, entry.baseRadius * 0.6, entry.baseRadius * 1.85, 0.65, 0)
		spawnHollowRipple(payload.targetPos, Color3.fromRGB(225, 248, 255), entry.baseRadius * 0.5, entry.baseRadius * 1.65, 0.6, 0.14)
		spawnSplashDroplets(payload.targetPos, entry.baseRadius)
	elseif action == CastingConstants.VISUAL_ACTIONS.Haul then
		if typeof(payload.targetPos) ~= "Vector3" then
			destroyVisual(playerId)
			return
		end
		local entry = activeVisuals[playerId]
		if not entry then
			local fallbackOrigin = if typeof(payload.originPos) == "Vector3" then payload.originPos else payload.targetPos
			entry = createVisualEntry(playerId, netId, fallbackOrigin, payload.targetPos)
		end
		if typeof(payload.originPos) == "Vector3" then
			entry.originPos = payload.originPos
		end
		entry.targetPos = payload.targetPos
		entry.phase = "Haul"
		entry.startedAt = os.clock()
		entry.duration = if typeof(payload.duration) == "number" then payload.duration else 1.2
		spawnHaulFishVisuals(entry, payload.previewCatches)

		spawnHollowRipple(payload.targetPos, Color3.fromRGB(220, 245, 255), entry.baseRadius * 0.85, entry.baseRadius * 1.45, 0.45, 0)
	end
end

function NetVisualController.Init(netVisualSyncRemote: RemoteEvent)
	ensureVisualsFolder()
	netVisualSyncRemote.OnClientEvent:Connect(onVisualSync)
	Players.PlayerRemoving:Connect(function(player: Player)
		destroyVisual(player.UserId)
	end)
end

return NetVisualController
