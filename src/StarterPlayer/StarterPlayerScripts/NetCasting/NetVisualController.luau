--!strict
--[[
	Client-side net visuals driven by NetVisualSync:
	- Tier-specific woven net assemblies and tether beam.
	- Parabolic throw arc with bloom & flight tilt.
	- Staggered expanding water impact ripples, splash droplets, and catch pulse.
	- Gentle soak bobbing & rocking.
	- Smooth cinch & pull-back haul animation.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CastingConstants = require(Shared:WaitForChild("CastingConstants"))
local CosmeticsConfig = require(Shared:WaitForChild("CosmeticsConfig"))
local FishConfig = require(Shared:WaitForChild("FishConfig"))
local NetConfig = require(Shared:WaitForChild("NetConfig"))

local FishingAudio = require(script.Parent:WaitForChild("FishingAudioController"))
local FishVisualRigUtil = require(script.Parent:WaitForChild("FishVisualRigUtil"))
local FishingVfx = require(script.Parent:WaitForChild("FishingVfx"))
local MutationVfx = require(script.Parent:WaitForChild("MutationVfx"))
local NetThemeVfx = require(script.Parent:WaitForChild("NetThemeVfx"))
local NetNetModel = require(script.Parent:WaitForChild("NetNetModel"))
local NetDeformation = require(script.Parent:WaitForChild("NetDeformation"))
local CastMotion = require(script.Parent:WaitForChild("NetCastMotion"))
local HaulMotion = require(script.Parent:WaitForChild("NetHaulMotion"))
local NetWaterSurface = require(script.Parent:WaitForChild("NetWaterSurface"))
local NetVisualGeometry = require(script.Parent:WaitForChild("NetNamedVisualGeometry"))

type HaulFishVisual = {
	rigHandle: FishVisualRigUtil.RiggedFishHandle?,
	fallbackPart: Part?,
	localOffset: Vector3,
	yawOffset: number,
	phase: number,
	accents: { ParticleEmitter },
	fallbackMutation: MutationVfx.Effect?,
	burstPlayed: boolean,
	flopSpeed: number,
	airborne: boolean,
}

type VisualEntry = {
	playerId: number,
	netId: string,
	baseRadius: number,
	color: Color3,
	themeTint: Color3,
	model: Model,
	centerPart: Part,
	assembly: NetNetModel.Handle,
	beam: Beam,
	fishingVfx: FishingVfx.Handle,
	originAnchorPart: Part,
	originAttachment: Attachment,
	netAttachment: Attachment,
	haulFish: { HaulFishVisual },
	phase: string,
	startedAt: number,
	duration: number,
	originPos: Vector3,
	gripFrame: CFrame?,
	gripAt: number,
	gripVelocity: Vector3,
	launchFrame: CFrame?,
	launchAt: number,
	targetPos: Vector3,
	waterBase: number,
	waterTarget: Vector3,
	surfaceUp: Vector3,
	nextSurfaceAt: number,
	heading: Vector3,
	lastFrame: CFrame,
	lastShape: NetDeformation.Shape,
	haulStart: Vector3?,
	transitionFrame: CFrame?,
	transitionShape: NetDeformation.Shape?,
	nextPoseAt: number,
	blendStartedAt: number?,
	blendFromShape: NetDeformation.Shape?,
	blendToShape: NetDeformation.Shape?,
	released: boolean,
	contactCuePlayed: boolean,
	catchPulseAt: number?,
	nextSoakRippleAt: number,
	nextRunoffAt: number,
	lastWakePos: Vector3?,
	conn: RBXScriptConnection?,
}

local VISUALS_FOLDER_NAME = "NetCastingVisuals"
local RIPPLE_SEGMENTS = 16
local activeRipples = 0
local activeHaulFish = 0
local FLAT_SHAPE: NetDeformation.Shape = { scale = 1, lag = 0, sag = 0, ripple = 0, drag = 0, phase = 0 }

local function reducedMotion(): boolean
	return Players.LocalPlayer:GetAttribute("NauticalReducedMotion") == true
end

local function isTouchDevice(): boolean
	return UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
end

local function cameraDistance(position: Vector3): number
	local camera = workspace.CurrentCamera
	return if camera then (camera.CFrame.Position - position).Magnitude else math.huge
end

local NetVisualController = {}
local activeVisuals: { [number]: VisualEntry } = {}
local visualsFolder: Folder

local function easeOutCubic(t: number): number
	local inv = 1 - t
	return 1 - inv * inv * inv
end

local function smooth(t: number): number
	local x = math.clamp(t, 0, 1)
	return x * x * (3 - 2 * x)
end

local function blendShape(a: NetDeformation.Shape, b: NetDeformation.Shape, t: number): NetDeformation.Shape
	return {
		scale = a.scale + (b.scale - a.scale) * t,
		lag = a.lag + (b.lag - a.lag) * t,
		sag = a.sag + (b.sag - a.sag) * t,
		ripple = a.ripple + (b.ripple - a.ripple) * t,
		drag = a.drag + (b.drag - a.drag) * t,
		phase = a.phase + (b.phase - a.phase) * t,
	}
end

local function heading(origin: Vector3, target: Vector3): Vector3
	local delta = Vector3.new(target.X - origin.X, 0, target.Z - origin.Z)
	return if delta.Magnitude > 0.001 then delta.Unit else Vector3.new(0, 0, -1)
end

local function refreshSurface(entry: VisualEntry, now: number)
	if now >= entry.nextSurfaceAt then
		entry.waterTarget = NetWaterSurface.Point(entry.targetPos, entry.waterBase)
		local x = NetWaterSurface.Point(entry.targetPos + Vector3.xAxis, entry.waterBase).Y - entry.waterTarget.Y
		local z = NetWaterSurface.Point(entry.targetPos + Vector3.zAxis, entry.waterBase).Y - entry.waterTarget.Y
		entry.surfaceUp = Vector3.new(-x, 1, -z).Unit
		entry.nextSurfaceAt = now + 0.1
	end
end

local function beginTransition(entry: VisualEntry)
	entry.transitionFrame = entry.lastFrame
	entry.transitionShape = entry.lastShape
	entry.nextPoseAt = 0
end

local function updateGrip(entry: VisualEntry, now: number): CFrame
	local player = Players:GetPlayerByUserId(entry.playerId)
	local hand = if player and player.Character then
		(player.Character:FindFirstChild("RightHand") or player.Character:FindFirstChild("Right Arm")) else nil
	local fallback = entry.originPos + Vector3.new(0, 1.4, 0)
	local frame = if hand and hand:IsA("BasePart") then CastMotion.GripFrame(hand)
		else CFrame.lookAt(fallback, fallback + entry.heading)
	if entry.gripFrame and now > entry.gripAt then
		local dt = now - entry.gripAt
		local velocity = (frame.Position - entry.gripFrame.Position) / math.max(dt, 0.001)
		if velocity.Magnitude > 90 then velocity = velocity.Unit * 90 end
		entry.gripVelocity = entry.gripVelocity:Lerp(velocity, 1 - math.exp(-dt * 28))
	end
	entry.gripFrame, entry.gripAt = frame, now
	return frame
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

local function themeAccent(entry: VisualEntry, phase: NetThemeVfx.Phase, position: Vector3)
	if reducedMotion() then return end
	if cameraDistance(position) < 120 then
		NetThemeVfx.Emit(ensureVisualsFolder(), entry.netId, phase, position, entry.baseRadius, entry.themeTint)
	end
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
	activeHaulFish -= #entry.haulFish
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

-- Some species have no imported hero mesh yet. Keep their silhouette readable
-- with a small welded body, tail, fins and eyes during the haul.
local function makeFallbackFish(parent: Model, index: number, scale: number, color: Color3, outline: Color3?): Part
	local body = Instance.new("Part")
	body.Name = "HaulFishFallback_" .. tostring(index)
	body.Shape = Enum.PartType.Ball
	body.Anchored = true
	body.CanCollide = false
	body.CanQuery = false
	body.CanTouch = false
	body.CastShadow = false
	body.Material = Enum.Material.SmoothPlastic
	body.Color = color
	body.Size = Vector3.new(1.15, 0.8, 2.35) * scale
	body.Parent = parent
	local function detail(name: string, size: Vector3, offset: Vector3, rotation: CFrame, tint: Color3)
		local part = Instance.new("Part")
		part.Name = name
		part.Shape = Enum.PartType.Ball
		part.Size = size * scale
		part.CFrame = body.CFrame * CFrame.new(offset * scale) * rotation
		part.Color = tint
		part.Material = Enum.Material.SmoothPlastic
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = false
		part.Massless = true
		part.Parent = body
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = body
		weld.Part1 = part
		weld.Parent = part
	end
	local fin = color:Lerp(Color3.fromRGB(175, 224, 232), 0.25)
	for _, side in { -1, 1 } do
		detail("TailFin", Vector3.new(0.18, 0.65, 0.72), Vector3.new(0, side * 0.25, 1.19), CFrame.Angles(side * 0.4, 0, 0), fin)
		detail("Eye", Vector3.new(0.16, 0.19, 0.19), Vector3.new(side * 0.46, 0.12, -0.73), CFrame.identity, Color3.fromRGB(24, 35, 42))
	end
	detail("DorsalFin", Vector3.new(0.16, 0.48, 0.8), Vector3.new(0, 0.4, 0.05), CFrame.Angles(-0.3, 0, 0), fin)
	if outline then
		local highlight = Instance.new("Highlight")
		highlight.Name = "MutationHighlight"
		highlight.Adornee = body
		highlight.DepthMode = Enum.HighlightDepthMode.Occluded
		highlight.FillTransparency = 1
		highlight.OutlineColor = outline
		highlight.OutlineTransparency = 0.25
		highlight.Parent = body
	end
	return body
end

local function spawnHaulFishVisuals(entry: VisualEntry, previewCatches: any)
	clearHaulFish(entry)
	if typeof(previewCatches) ~= "table" then
		return
	end
	-- Reserve three slots for the local player's haul during busy scenes.
	local budget = if isTouchDevice() then 6 else 12
	local localHaul = entry.playerId == Players.LocalPlayer.UserId
	local available = math.max(0, budget - (if localHaul then 0 else 3) - activeHaulFish)
	local distanceLimit = if cameraDistance(entry.targetPos) > 70 and not localHaul then 1 else 3
	local count = math.min(distanceLimit, #previewCatches, available)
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
			local colors: { Color3 } = {}
			for _, mutation in mutations or {} do
				local color = FishVisualRigUtil.GetMutationColor(mutation)
				if color then table.insert(colors, color) end
			end
			local spec = FishConfig.Get(item.fishId)
			local accents = FishingVfx.HaulFish(handle.rootPart, if spec then spec.RarityRank else 1, colors, mutations or {})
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
				accents = accents,
				fallbackMutation = nil,
				burstPlayed = false,
				flopSpeed = 1,
				airborne = false,
			})
			activeHaulFish += 1
		else
			-- Lightweight procedural fallback for unmodeled species resolved via FishConfig
			local colors: { Color3 } = {}
			for _, mutation in mutations or {} do
				local color = FishVisualRigUtil.GetMutationColor(mutation)
				if color then table.insert(colors, color) end
			end
			local color = Color3.fromRGB(98, 175, 212)
			if colors[1] then color = color:Lerp(colors[1], 0.45) end
			local fallback = makeFallbackFish(entry.model, i, fishScale, color, colors[2] or colors[1])
			local spec = FishConfig.Get(item.fishId)
			local accents = FishingVfx.HaulFish(fallback, if spec then spec.RarityRank else 1, colors, mutations or {})
			table.insert(entry.haulFish, {
				rigHandle = nil,
				fallbackPart = fallback,
				localOffset = localOffset,
				yawOffset = angle + math.pi * 0.5,
				phase = i * 1.9,
				accents = accents,
				fallbackMutation = MutationVfx.Attach(fallback, mutations),
				burstPlayed = false,
				flopSpeed = 1,
				airborne = false,
			})
			activeHaulFish += 1
		end
	end
end

local function updateHaulFishPoses(entry: VisualEntry, netCF: CFrame, netScale: number, now: number)
	if #entry.haulFish == 0 then return end
	local phase = math.clamp((now - entry.startedAt) / math.max(entry.duration, 0.05), 0, 1)
	local spread = math.clamp(netScale, 0.35, 1)
	for index, hf in ipairs(entry.haulFish) do
		local effort = if reducedMotion() then 0 else HaulMotion.FishEffort(phase, index)
		local kick = math.sin(phase * 48 + hf.phase) * effort
		local pocketOffset = Vector3.new(hf.localOffset.X * spread, hf.localOffset.Y, hf.localOffset.Z * spread)
		local fishCF = netCF * CFrame.new(pocketOffset)
			* CFrame.Angles(kick * 0.28, hf.yawOffset + kick * 0.38, kick * 0.20)
		local aboveWater = fishCF.Position.Y - entry.waterTarget.Y
		-- Hysteresis prevents swim/flop flicker as the fish crosses the surface.
		if aboveWater > 0.16 then hf.airborne = true
		elseif aboveWater < -0.12 then hf.airborne = false end
		for _, emitter in hf.accents do
			local enabled = not reducedMotion() and hf.airborne and cameraDistance(fishCF.Position) < 70
			if emitter.Enabled ~= enabled then emitter.Enabled = enabled end
		end
		if hf.rigHandle and hf.rigHandle.model.Parent then
			FishVisualRigUtil.CrossfadeMode(hf.rigHandle, if hf.airborne then "Flop" else "Swim", 0.22)
			local speed = 0.08 + effort * 1.12
			local track = hf.rigHandle.flopTrack
			if track and math.abs(speed - hf.flopSpeed) > 0.04 then
				track:AdjustSpeed(speed)
				hf.flopSpeed = speed
			end
			hf.rigHandle.rootPart.CFrame = FishVisualRigUtil.ToMeshCFrame(fishCF)
			FishVisualRigUtil.UpdateMutationVisuals(hf.rigHandle, now, hf.phase)
		elseif hf.fallbackPart and hf.fallbackPart.Parent then
			hf.fallbackPart.CFrame = fishCF
			MutationVfx.Update(hf.fallbackMutation, now, hf.phase)
		end
		if hf.airborne and not hf.burstPlayed then
			hf.burstPlayed = true
			local root = if hf.rigHandle then hf.rigHandle.rootPart else hf.fallbackPart
			local effect = if hf.rigHandle then hf.rigHandle.mutationEffect else hf.fallbackMutation
			if root and effect and not reducedMotion() and cameraDistance(root.Position) < 55 then
				FishingVfx.MutationBurst(root, effect.mutations)
			end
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

local function poseNetAssembly(entry: VisualEntry, centerCF: CFrame, shape: NetDeformation.Shape, force: boolean?)
	local now = os.clock()
	local distance = cameraDistance(centerCF.Position)
	-- Move the nearby net every render while blending its more expensive weave deformation.
	local smoothHaul = not force and (entry.phase == "Haul" or entry.phase == "Cancel")
		and (entry.playerId == Players.LocalPlayer.UserId or distance < 70)
	local smoothCast = entry.phase == "Cast" and (entry.playerId == Players.LocalPlayer.UserId or distance < 70)
	if not force and not smoothCast and not smoothHaul and now < entry.nextPoseAt then return end
	if reducedMotion() then
		shape = {
			scale = shape.scale, lag = shape.lag * 0.4, sag = shape.sag * 0.55,
			ripple = 0, drag = 0, phase = 0,
		}
	end
	local appliedShape = shape
	if smoothHaul then
		if not entry.blendStartedAt or now >= entry.nextPoseAt then
			entry.blendFromShape = entry.lastShape
			entry.blendToShape = shape
			entry.blendStartedAt = now
			entry.nextPoseAt = now + 1 / 30
			NetNetModel.BeginBlend(entry.assembly, shape)
		end
		local alpha = math.clamp((now - (entry.blendStartedAt :: number)) * 30, 0, 1)
		NetNetModel.MoveBlended(entry.assembly, centerCF, alpha)
		if entry.blendFromShape and entry.blendToShape then
			appliedShape = blendShape(entry.blendFromShape, entry.blendToShape, alpha)
		end
	else
		entry.blendStartedAt, entry.blendFromShape, entry.blendToShape = nil, nil, nil
		entry.nextPoseAt = now + (if distance < 55 then 1 / 30 else 1 / 12)
		NetNetModel.Pose(entry.assembly, centerCF, shape)
	end
	if entry.phase == "Haul" or entry.phase == "Cancel" then
		for i, source in entry.fishingVfx.haulSources do
			local angle = (i - 1) * math.pi * 2 / #entry.fishingVfx.haulSources
			local rest = Vector3.new(math.cos(angle), 0, math.sin(angle)) * entry.baseRadius * 0.9
			local worldPoint = centerCF:PointToWorldSpace(NetDeformation.Map(rest, entry.baseRadius, appliedShape))
			source.Position = entry.centerPart.CFrame:PointToObjectSpace(worldPoint)
		end
	end
	entry.lastFrame = centerCF
	entry.lastShape = appliedShape
end

local function spawnHollowRipple(centerPos: Vector3, baseHeight: number, color: Color3, startRadius: number, endRadius: number, duration: number, delaySeconds: number?)
	local distance = cameraDistance(centerPos)
	if distance > 180 or (distance > 90 and delaySeconds and delaySeconds > 0) then
		return
	end
	local segmentCount = if distance > 60 then 8 else RIPPLE_SEGMENTS
	local folder = ensureVisualsFolder()
	local delayTime = delaySeconds or 0

	task.delay(delayTime, function()
		if not folder.Parent then
			return
		end
		local limit = if isTouchDevice() then 12 else 24
		if activeRipples >= limit or (activeRipples >= limit / 2 and delayTime > 0) then
			return
		end
		activeRipples += 1

		local rippleModel = Instance.new("Model")
		rippleModel.Name = "WaterRipple"
		rippleModel.Parent = folder

		local count = if isTouchDevice() then math.min(segmentCount, 8) else segmentCount
		local segments: { Part } = table.create(count)
		for i = 1, count do
			local seg = Instance.new("Part")
			seg.Name = "RippleSeg_" .. tostring(i)
			seg.Shape = Enum.PartType.Block
			seg.Anchored = true
			seg.CanCollide = false
			seg.CanQuery = false
			seg.CastShadow = false
			seg.Material = Enum.Material.SmoothPlastic
			seg.Color = color
			seg.Transparency = 0.25
			seg.Size = Vector3.new(0.5, 0.06, 0.1)
			seg.Parent = rippleModel
			segments[i] = seg
		end

		local started = os.clock()
		local surface = NetWaterSurface.Point(centerPos, baseHeight)
		local slopeX, slopeZ = 0, 0
		local nextSample = 0
		local conn: RBXScriptConnection
		conn = RunService.Heartbeat:Connect(function()
			if not rippleModel.Parent then
				conn:Disconnect()
				activeRipples -= 1
				return
			end

			local alpha = math.clamp((os.clock() - started) / duration, 0, 1)
			local eased = easeOutCubic(alpha)
			local r = startRadius + (endRadius - startRadius) * eased
			local segLen = 2 * r * math.sin(math.pi / count) * 1.05
			local trans = 0.38 + eased * 0.62
			local now = os.clock()
			if now >= nextSample then
				surface = NetWaterSurface.Point(centerPos, baseHeight)
				slopeX = NetWaterSurface.Point(centerPos + Vector3.xAxis, baseHeight).Y - surface.Y
				slopeZ = NetWaterSurface.Point(centerPos + Vector3.zAxis, baseHeight).Y - surface.Y
				nextSample = now + 0.1
			end
			local basePos = surface + Vector3.new(0, 0.08, 0)

			for i, seg in ipairs(segments) do
				local angle = ((i - 1) / count) * math.pi * 2
				local unevenRadius = r * (1 + 0.025 * math.sin(angle * 3 + 0.8))
				local dx, dz = math.cos(angle) * unevenRadius, math.sin(angle) * unevenRadius
				local segPos = basePos + Vector3.new(dx, slopeX * dx + slopeZ * dz, dz)
				local tx, tz = -math.sin(angle), math.cos(angle)
				local tangent = Vector3.new(tx, slopeX * tx + slopeZ * tz, tz)
				-- The trailing impact ring separates into fading arcs as energy dissipates.
				local secondary = delayTime > 0
				local arcGap = math.max(0, math.sin(angle * 3 + 0.7)) ^ 4
				local breakup = if secondary then arcGap * eased else arcGap * eased * 0.35
				seg.Size = Vector3.new(segLen, 0.035, 0.075 * (1 - 0.55 * breakup))
				seg.CFrame = CFrame.lookAt(segPos, segPos + tangent) * CFrame.Angles(0, math.rad(90), 0)
				seg.Transparency = math.clamp(trans + breakup * (if secondary then 1.1 else 0.65), 0, 1)
			end

			if alpha >= 1 then
				conn:Disconnect()
				activeRipples -= 1
				rippleModel:Destroy()
			end
		end)
	end)
end

-- Keep the player's landing area legible during the soak. The ring is created
-- once per landing and follows the visual entry's lifetime.
local function showLocalLandingRing(entry: VisualEntry)
	if entry.playerId ~= Players.LocalPlayer.UserId then return end
	local old = entry.model:FindFirstChild("LocalLandingRing")
	if old then old:Destroy() end
	local ring = Instance.new("Folder")
	ring.Name = "LocalLandingRing"
	local radius = entry.baseRadius * 1.06
	local center = entry.waterTarget + entry.surfaceUp * 0.18
	local basis = CFrame.lookAt(center, center + entry.heading, entry.surfaceUp)
	local count = if isTouchDevice() then 12 else 20
	for i = 0, count - 1 do
		local a = i * math.pi * 2 / count
		local b = (i + 0.68) * math.pi * 2 / count
		local p = basis:PointToWorldSpace(Vector3.new(math.cos(a) * radius, 0, math.sin(a) * radius))
		local q = basis:PointToWorldSpace(Vector3.new(math.cos(b) * radius, 0, math.sin(b) * radius))
		local seg = Instance.new("Part")
		seg.Name = "LandingDash"
		seg.Anchored = true
		seg.CanCollide = false
		seg.CanTouch = false
		seg.CanQuery = false
		seg.CastShadow = false
		seg.Material = Enum.Material.Neon
		seg.Color = Color3.fromRGB(91, 222, 185)
		seg.Transparency = 0.3
		seg.Size = Vector3.new(0.13, 0.05, (q - p).Magnitude)
		local mid = (p + q) * 0.5
		seg.CFrame = CFrame.lookAt(mid, mid + (q - p), entry.surfaceUp)
		seg.Parent = ring
	end
	ring.Parent = entry.model
end

local function updateTetherAttachment(entry: VisualEntry, fallbackPos: Vector3)
	local hrp = findPlayerRoot(entry.playerId)
	local player = Players:GetPlayerByUserId(entry.playerId)
	local hand = if player and player.Character then
		(player.Character:FindFirstChild("RightHand") or player.Character:FindFirstChild("Right Arm")) else nil
	local origin = if hrp then hrp.CFrame:PointToWorldSpace(Vector3.new(0.45, 0.15, -0.35)) else fallbackPos
	if hrp and hand and hand:IsA("BasePart") then
		local grip = hand.CFrame:PointToWorldSpace(Vector3.new(0, -hand.Size.Y * 0.35, 0))
		-- The right hand holds the line while the left gathers it. Keep the tether
		-- attached to that grip throughout the transfer.
		origin = grip
	end
	-- Beam curves follow each attachment's X axis. Orient both ends along
	-- the rope so avatar rotation cannot bend it sideways.
	local finish = entry.centerPart.Position
	local delta = finish - origin
	local distance = delta.Magnitude
	local direction = if distance > 0.001 then delta / distance else Vector3.zAxis
	local sag = math.min(distance * 0.16, 1.8)
	local bend = if distance > 0.001 then math.min(sag * 3, distance * 0.45) else 0
	local function ropeFrame(position: Vector3, tangent: Vector3): CFrame
		local right = tangent.Unit
		local back = right:Cross(Vector3.yAxis)
		if back.Magnitude < 0.001 then back = right:Cross(Vector3.zAxis) end
		back = back.Unit
		return CFrame.fromMatrix(position, right, back:Cross(right), back)
	end
	entry.originAnchorPart.CFrame = ropeFrame(origin, direction - Vector3.yAxis * 0.35)
	entry.originAttachment.CFrame = CFrame.identity
	entry.netAttachment.CFrame = entry.centerPart.CFrame:ToObjectSpace(
		ropeFrame(finish, direction + Vector3.yAxis * 0.35))
	entry.beam.CurveSize0 = bend
	entry.beam.CurveSize1 = bend
end

local function createVisualEntry(playerId: number, netId: string, originPos: Vector3, targetPos: Vector3): VisualEntry
	destroyVisual(playerId)

	local netSpec = NetConfig.Get(netId)
	local design = NetVisualGeometry[netId] or NetVisualGeometry.Twine
	local color = design.colors.rim
	local baseRadius = (if netSpec then netSpec.RingDiameter else 6.5) * 0.5
	local skinPrimary: Color3? = nil
	local skinAccent: Color3? = nil
	local skinNeon = false

	local ownerPlayer = Players:GetPlayerByUserId(playerId)
	if ownerPlayer then
		local skinId = ownerPlayer:GetAttribute("EquippedNetSkin")
		local skinSpec = if typeof(skinId) == "string" then CosmeticsConfig.Get(skinId) else nil
		if skinSpec and skinSpec.Slot == "netSkin" then
			color = skinSpec.PrimaryColor
			skinPrimary = skinSpec.PrimaryColor
			skinAccent = skinSpec.AccentColor
			skinNeon = skinSpec.UseNeonRim == true
		end
	end

	local folder = ensureVisualsFolder()
	local model = Instance.new("Model")
	model.Name = "NetVisual_" .. tostring(playerId)
	model.Parent = folder

	local lowDetail = playerId ~= Players.LocalPlayer.UserId
		and (isTouchDevice() or cameraDistance(targetPos) > 40)
	local assembly = NetNetModel.Build(model, netId, baseRadius, skinPrimary, skinAccent, skinNeon, lowDetail)
	local centerPart = assembly.center
	local waterBase = NetWaterSurface.BaseHeight(targetPos)
	local waterTarget = NetWaterSurface.Point(targetPos, waterBase)
	local initialFrame = CFrame.new(waterTarget)
	NetNetModel.Pose(assembly, initialFrame, FLAT_SHAPE)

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
	originAttachment.Parent = originAnchorPart

	local netAttachment = Instance.new("Attachment")
	netAttachment.Name = "TetherNet"
	netAttachment.Parent = centerPart

	local beam = Instance.new("Beam")
	beam.Name = "TetherLine"
	beam.Attachment0 = originAttachment
	beam.Attachment1 = netAttachment
	beam.Color = ColorSequence.new(color:Lerp(Color3.fromRGB(225, 205, 158), 0.55))
	beam.Transparency = NumberSequence.new(0.12)
	beam.Width0 = 0.10
	beam.Width1 = 0.09
	beam.FaceCamera = true
	beam.Segments = 8
	beam.CurveSize0 = 0
	beam.CurveSize1 = 0
	beam.Parent = model

	local entry: VisualEntry = {
		playerId = playerId,
		netId = netId,
		baseRadius = baseRadius,
		color = color,
		themeTint = skinAccent or design.colors.accent or color,
		model = model,
		centerPart = centerPart,
		assembly = assembly,
		beam = beam,
		fishingVfx = FishingVfx.Attach(centerPart, netId, color),
		originAnchorPart = originAnchorPart,
		originAttachment = originAttachment,
		netAttachment = netAttachment,
		haulFish = {},
		phase = "Cast",
		startedAt = os.clock(),
		duration = 0.5,
		originPos = originPos,
		gripFrame = nil,
		gripAt = 0,
		gripVelocity = Vector3.zero,
		launchFrame = nil,
		launchAt = 0,
		targetPos = targetPos,
		waterBase = waterBase,
		waterTarget = waterTarget,
		surfaceUp = Vector3.yAxis,
		nextSurfaceAt = 0,
		heading = heading(originPos, targetPos),
		lastFrame = initialFrame,
		lastShape = FLAT_SHAPE,
		haulStart = nil,
		transitionFrame = nil,
		transitionShape = nil,
		nextPoseAt = 0,
		blendStartedAt = nil, blendFromShape = nil, blendToShape = nil,
		released = true,
		contactCuePlayed = false,
		catchPulseAt = nil,
		nextSoakRippleAt = os.clock() + 2.4,
		nextRunoffAt = 0,
		lastWakePos = nil,
		conn = nil,
	}

	entry.conn = RunService.PreRender:Connect(function()
		if not entry.model.Parent then
			destroyVisual(playerId)
			return
		end

		local now = os.clock()
		local nearby = cameraDistance(entry.centerPart.Position) < 70
		local castTrail = entry.phase == "Cast" and nearby and not reducedMotion()
		if entry.fishingVfx.trail.Enabled ~= castTrail then
			entry.fishingVfx.trail.Enabled = castTrail
		end
		if entry.fishingVfx.sparks.Enabled ~= castTrail then
			entry.fishingVfx.sparks.Enabled = castTrail
		end
		if entry.phase ~= "Haul" and entry.fishingVfx.drips.Enabled then
			entry.fishingVfx.drips.Enabled = false
		end

		if entry.phase == "Cast" then
			local releaseDelay = entry.duration * CastMotion.ReleaseFraction
			local released = now - entry.startedAt >= releaseDelay
			if entry.released ~= released then
				entry.released = released
				for _, part in entry.assembly.moveParts do
					part.LocalTransparencyModifier = if released then 0 else 1
				end
			end
			entry.beam.Enabled = released
			if not entry.launchFrame then
				local grip = updateGrip(entry, now)
				if released then
					entry.launchFrame = grip
					entry.launchAt = now
					if entry.playerId == Players.LocalPlayer.UserId then FishingAudio.Play("Release") end
				end
			end
			if not released then return end
			entry.waterTarget = NetWaterSurface.Point(entry.targetPos, entry.waterBase)
			local flightDuration = math.max(entry.startedAt + entry.duration - entry.launchAt, 0.05)
			local alpha = math.clamp((now - entry.launchAt) / flightDuration, 0, 1)
			local launch = entry.launchFrame or CFrame.new(entry.originPos + Vector3.new(0, 1.4, 0))
			local pos = CastMotion.FlightPosition(launch.Position, entry.waterTarget + Vector3.new(0, 0.06, 0),
				entry.gripVelocity, alpha, flightDuration)
			if alpha >= 1 and not entry.contactCuePlayed and entry.playerId == Players.LocalPlayer.UserId then
				entry.contactCuePlayed = true
				FishingAudio.Play("Water")
			end
			local pitch = math.rad(26) * math.sin(math.pi * alpha) * (1 - alpha)
			local flight = CFrame.lookAt(pos, pos + entry.heading) * CFrame.Angles(pitch, 0, 0)
			local rotation = launch.Rotation:Lerp(flight.Rotation, smooth(alpha / 0.48))
			local cf = CFrame.new(pos) * rotation
			local open = smooth((alpha - 0.04) / 0.72)
			local held = CastMotion.HeldShape(entry.baseRadius)
			local shape: NetDeformation.Shape = {
				scale = held.scale + (1 - held.scale) * open,
				lag = 0.22 * math.sin(alpha * math.pi) ^ 2,
				sag = held.sag * (1 - open) + 0.16 * math.sin(alpha * math.pi) ^ 2,
				ripple = 0.02 * math.sin(alpha * math.pi) ^ 2,
				drag = -0.08 * math.sin(alpha * math.pi) ^ 2,
				phase = alpha * 4,
			}
			poseNetAssembly(entry, cf, shape)
		elseif entry.phase == "Splash" then
			entry.beam.Enabled = true
			refreshSurface(entry, now)
			local t = now - entry.startedAt
			if nearby and not reducedMotion() and now >= entry.nextSoakRippleAt then
				entry.nextSoakRippleAt = now + 2.4
				spawnHollowRipple(entry.waterTarget, entry.waterBase, Color3.fromRGB(170, 221, 231), entry.baseRadius * 0.75, entry.baseRadius * 1.25, 1.1, 0)
			end
			local bobY = if reducedMotion() then 0 else math.sin(t * 1.6) * 0.11

			local catchDip = 0
			if entry.catchPulseAt then
				local pulseAge = now - entry.catchPulseAt
				if pulseAge < 0.55 then
					catchDip = -math.sin((pulseAge / 0.55) * math.pi) * 0.10
				else
					entry.catchPulseAt = nil
				end
			end

			local impact = math.exp(-t * 6) * math.sin(t * 19)
			local pos = entry.waterTarget + Vector3.new(0, 0.23 + bobY + catchDip - impact * 0.12, 0)
			local up = Vector3.yAxis:Lerp(entry.surfaceUp, smooth(t / 0.2)).Unit
			local cf = CFrame.lookAt(pos, pos + entry.heading, up)
				* CFrame.Angles(math.rad(1.2) * math.sin(t * 1.7), 0, math.rad(1.0) * math.sin(t * 1.4))
			local shape: NetDeformation.Shape = {
				scale = 1, lag = 0, sag = 0.18 * smooth(t / 0.55) + impact * 0.11 - catchDip * 0.2,
				ripple = (if reducedMotion() then 0.012 else 0.018) + math.abs(impact) * 0.045, drag = 0, phase = t * 2,
			}
			if entry.transitionFrame and entry.transitionShape then
				local blend = smooth(t / 0.12)
				cf = entry.transitionFrame:Lerp(cf, blend)
				shape = blendShape(entry.transitionShape, shape, blend)
				if blend >= 1 then entry.transitionFrame, entry.transitionShape = nil, nil end
			end
			poseNetAssembly(entry, cf, shape)
		elseif entry.phase == "Haul" or entry.phase == "Cancel" then
			if entry.phase == "Haul" then refreshSurface(entry, now) end
			local alpha = math.clamp((now - entry.startedAt) / math.max(entry.duration, 0.05), 0, 1)
			local dripping = entry.phase == "Haul" and nearby and not reducedMotion() and alpha > 0.12 and alpha < 0.98
			FishingVfx.SetHaulDrips(entry.fishingVfx, dripping)
			if dripping and now >= entry.nextRunoffAt then
				local rate = (if isTouchDevice() then 4 else 3) * HaulMotion.Runoff(alpha)
				for _, stream in entry.fishingVfx.haulDrips do stream.Rate = rate end
				entry.nextRunoffAt = now + 0.1
			end
			local hrpNow = findPlayerRoot(entry.playerId)
			local dest = (if hrpNow then hrpNow.Position else entry.originPos) + Vector3.new(0, 1.3, 0)
			local owner = Players:GetPlayerByUserId(entry.playerId)
			local hand = if owner and owner.Character then owner.Character:FindFirstChild("RightHand") else nil
			if hand and hand:IsA("BasePart") then
				local lift = math.clamp((alpha - 0.35) / 0.60, 0, 1)
				local grip = CastMotion.GripFrame(hand).Position - Vector3.yAxis * 0.18
				dest = dest:Lerp(grip, lift * lift * (3 - 2 * lift))
			end

			-- Two pulls move the net in bursts, with a brief pause between strokes.
			local skimAlpha = if entry.phase == "Cancel" then HaulMotion.Cancel(alpha) else HaulMotion.Pull(alpha)
			local liftAlpha = skimAlpha
			local start = if entry.phase == "Cancel" and entry.transitionFrame then entry.transitionFrame.Position
				elseif entry.phase == "Haul" and entry.haulStart then entry.haulStart
				else entry.waterTarget + Vector3.new(0, 0.08, 0)
			local x = start.X + (dest.X - start.X) * skimAlpha
			local z = start.Z + (dest.Z - start.Z) * skimAlpha
			local y = start.Y + (dest.Y - start.Y) * liftAlpha
			local pos = Vector3.new(x, y, z)

			local cinchAlpha = if entry.phase == "Cancel" then smooth(alpha) else smooth(skimAlpha / 0.52)
			local scale = 1.0 - 0.68 * cinchAlpha

			local pullDirection = entry.heading
			local cf = CFrame.lookAt(pos, pos + pullDirection) * CFrame.Angles(math.rad(-10 * liftAlpha), 0, 0)
			if entry.phase == "Haul" and nearby and not reducedMotion() and alpha < 0.65
				and now >= entry.nextSoakRippleAt then
				local water = NetWaterSurface.Point(pos, entry.waterBase)
				local previous = entry.lastWakePos or entry.waterTarget
				if (Vector3.new(water.X, 0, water.Z) - Vector3.new(previous.X, 0, previous.Z)).Magnitude > entry.baseRadius * 0.45
					and pos.Y - water.Y < 1.2 then
					spawnHollowRipple(water, entry.waterBase, Color3.fromRGB(181, 225, 234),
						entry.baseRadius * 0.35, entry.baseRadius * 0.8, 0.65, 0)
					entry.lastWakePos = water
				end
				entry.nextSoakRippleAt = now + 0.25
			end

			-- The center rises first, with the weighted rim trailing into a bag.
			local shape: NetDeformation.Shape = {
				scale = scale, lag = 0.08 * math.sin(skimAlpha * math.pi),
				sag = -0.72 * cinchAlpha,
				ripple = 0.025 * (1 - alpha),
				drag = 0.28 * math.sin(skimAlpha * math.pi), phase = skimAlpha * 4,
			}
			if entry.transitionFrame and entry.transitionShape then
				local blend = smooth(alpha / 0.18)
				cf = if entry.phase == "Haul" then CFrame.new(pos) * entry.transitionFrame.Rotation:Lerp(cf.Rotation, blend)
					else entry.transitionFrame:Lerp(cf, blend)
				shape = blendShape(entry.transitionShape, shape, blend)
				if blend >= 1 and entry.phase ~= "Cancel" then entry.transitionFrame, entry.transitionShape = nil, nil end
			end
			poseNetAssembly(entry, cf, shape)
			updateHaulFishPoses(entry, cf, scale, now)
			-- Let the gathered net disappear into the hand over the recovery beat.
			if alpha > 0.88 then
				local fade = smooth((alpha - 0.88) / 0.12)
				for _, part in entry.assembly.moveParts do part.LocalTransparencyModifier = fade end
				for _, fish in entry.haulFish do
					if fish.rigHandle then FishVisualRigUtil.SetTransparency(fish.rigHandle, fade) end
					if fish.fallbackPart then fish.fallbackPart.LocalTransparencyModifier = fade end
					for _, emitter in fish.accents do emitter.Enabled = false end
				end
			end

			if alpha >= 1 then
				destroyVisual(playerId)
			end
		end
		if entry.model.Parent then
			updateTetherAttachment(entry, entry.originPos)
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
	themeAccent(entry, "Bite", entry.targetPos + Vector3.new(0, 0.12, 0))
	if not reducedMotion() then FishingVfx.Bite(entry.fishingVfx) end
	spawnHollowRipple(
		entry.waterTarget,
		entry.waterBase,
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
		local entry = activeVisuals[playerId]
		if entry then
			local landingRing = entry.model:FindFirstChild("LocalLandingRing")
			if landingRing then landingRing:Destroy() end
			clearHaulFish(entry)
			beginTransition(entry)
			entry.beam.Enabled = true
			for _, part in entry.assembly.moveParts do
				part.LocalTransparencyModifier = 0
			end
			entry.phase = "Cancel"
			entry.startedAt = os.clock()
			entry.duration = 0.65
		end
		return
	end

	-- Distant clients can reconstruct the net when a later phase arrives nearby.
	if typeof(payload.targetPos) == "Vector3" and cameraDistance(payload.targetPos) > 200 then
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
		local launch = payload.originPos + Vector3.new(0, 1.4, 0)
		poseNetAssembly(entry, CFrame.lookAt(launch, launch + entry.heading),
			{ scale = 0.25, lag = 0.5, sag = 0.3, ripple = 0, drag = 0, phase = 0 }, true)
		themeAccent(entry, "Cast", payload.originPos + Vector3.new(0, 1.4, 0))
	elseif action == CastingConstants.VISUAL_ACTIONS.Bite then
		NetVisualController.TriggerCatchPulse(playerId)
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
		if playerId == Players.LocalPlayer.UserId and not entry.contactCuePlayed then
			entry.contactCuePlayed = true
			FishingAudio.Play("Water")
		end
		beginTransition(entry)
		entry.phase = "Splash"
		entry.startedAt = os.clock()
		entry.targetPos = payload.targetPos
		entry.waterBase = NetWaterSurface.BaseHeight(payload.targetPos)
		entry.heading = heading(entry.originPos, payload.targetPos)
		entry.nextSurfaceAt = 0
		refreshSurface(entry, os.clock())
		showLocalLandingRing(entry)
		themeAccent(entry, "Impact", entry.waterTarget + Vector3.new(0, 0.12, 0))

		local rippleColor = Color3.fromRGB(189, 232, 239)
		spawnHollowRipple(entry.waterTarget, entry.waterBase, rippleColor, entry.baseRadius * 0.6, entry.baseRadius * 1.85, if reducedMotion() then 0.25 else 0.8, 0)
		if not reducedMotion() then
			spawnHollowRipple(entry.waterTarget, entry.waterBase, Color3.fromRGB(225, 248, 255), entry.baseRadius * 0.5, entry.baseRadius * 1.65, 0.75, 0.14)
		end
		if not reducedMotion() and cameraDistance(entry.waterTarget) < 90 then
			FishingVfx.Impact(ensureVisualsFolder(), entry.waterTarget, entry.baseRadius)
		end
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
		local landingRing = entry.model:FindFirstChild("LocalLandingRing")
		if landingRing then landingRing:Destroy() end
		if typeof(payload.originPos) == "Vector3" then
			entry.originPos = payload.originPos
		end
		entry.targetPos = payload.targetPos
		beginTransition(entry)
		entry.haulStart = entry.lastFrame.Position
		if playerId == Players.LocalPlayer.UserId and entry.phase ~= "Haul" then FishingAudio.Play("Haul") end
		entry.phase = "Haul"
		entry.startedAt = os.clock()
		entry.duration = if typeof(payload.duration) == "number" then payload.duration else 1.2
		entry.lastWakePos = nil
		entry.nextRunoffAt = 0
		entry.nextSoakRippleAt = os.clock() + 0.18
		entry.waterBase = NetWaterSurface.BaseHeight(payload.targetPos)
		entry.nextSurfaceAt = 0
		refreshSurface(entry, os.clock())
		themeAccent(entry, "Haul", entry.waterTarget + Vector3.new(0, 0.16, 0))
		spawnHaulFishVisuals(entry, payload.previewCatches)

		spawnHollowRipple(entry.waterTarget, entry.waterBase, Color3.fromRGB(220, 245, 255), entry.baseRadius * 0.85, entry.baseRadius * 1.45, 0.45, 0)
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
