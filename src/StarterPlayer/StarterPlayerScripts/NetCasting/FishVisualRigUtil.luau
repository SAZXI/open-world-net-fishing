--!strict
--[[
	Shared client-side helper for cloning, scaling, animating, and cleaning up rigged 3D
	fish hero models (resolved dynamically via `FishConfig` under `ReplicatedStorage.Assets.FishModels.<Tier>.Fish_*`)
	and shadow proxies (`ReplicatedStorage.Assets.ShadowModels.Shadow_*`).
	- Moves the skinned MeshPart directly (exact identity CFrame.Rotation: -Z forward, +Y up)
	  so Model.WorldPivot FBX import offsets never pitch the fish vertically.
	- Scales uniformly via Model:ScaleTo(...) so nested Bone offsets stay aligned.
	- Preserves embedded palette textures by rendering mutation accents with Highlight.
	- Safely guards against placeholder/unconfigured animation IDs.
]]

local KeyframeSequenceProvider = game:GetService("KeyframeSequenceProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local GuiService = game:GetService("GuiService")
local RunService = game:GetService("RunService")
local MutationVfx = require(script.Parent:WaitForChild("MutationVfx"))

local Shared = ReplicatedStorage:WaitForChild("Shared")
local FishConfig = require(Shared:WaitForChild("FishConfig"))

export type AnimMode = "Swim" | "Flop"

export type RiggedFishHandle = {
	model: Model,
	rootPart: MeshPart,
	baseColor: Color3,
	animator: Animator?,
	swimTrack: AnimationTrack?,
	flopTrack: AnimationTrack?,
	spineHead: Bone?,
	spineMid: Bone?,
	spineTail: Bone?,
	tailFin: Bone?,
	shadowGroup: FishConfig.ShadowGroupId,
	highlight: Highlight?,
	particles: ParticleEmitter?,
	mutationEffect: MutationVfx.Effect?,
	fillLight: PointLight?,
	isRainbow: boolean,
	mode: AnimMode,
	lastSwimSpeed: number,
	smoothedSwimSpeed: number,
	targetTurn: number,
	smoothedTurn: number,
}

type TurnFlexProfile = {
	gainRadPerRadSec: number,
	maxBendRad: number,
	midWeight: number,
	tailWeight: number,
	finWeight: number,
}

-- Archetype stiffness profiles for procedural PreSimulation turn curvature.
-- Spine_Head is intentionally omitted (0% flex) so eyes and snouts never warp.
local TURN_FLEX_PROFILES: { [FishConfig.ShadowGroupId]: TurnFlexProfile } = {
	Slender = {
		gainRadPerRadSec = 0.25,
		maxBendRad = math.rad(22),
		midWeight = 0.26,
		tailWeight = 0.42,
		finWeight = 0.32,
	},
	Oval = {
		gainRadPerRadSec = 0.22,
		maxBendRad = math.rad(18),
		midWeight = 0.22,
		tailWeight = 0.42,
		finWeight = 0.36,
	},
	Bottom = {
		gainRadPerRadSec = 0.20,
		maxBendRad = math.rad(16),
		midWeight = 0.18,
		tailWeight = 0.44,
		finWeight = 0.38,
	},
	Disky = {
		gainRadPerRadSec = 0.16,
		maxBendRad = math.rad(13),
		midWeight = 0.12,
		tailWeight = 0.44,
		finWeight = 0.44,
	},
	Spear = {
		gainRadPerRadSec = 0.25,
		maxBendRad = math.rad(22),
		midWeight = 0.28,
		tailWeight = 0.42,
		finWeight = 0.30,
	},
	Flat = {
		gainRadPerRadSec = 0.14,
		maxBendRad = math.rad(11),
		midWeight = 0.14,
		tailWeight = 0.42,
		finWeight = 0.44,
	},
}

local FLATFISH_PITCH_SCALE = 0.72

local TURN_SMOOTH_RATE = 8.5
local SPEED_SMOOTH_RATE = 7.0
local IDLE_HOVER_CADENCE = 0.42

local activeTurnHandles: { [RiggedFishHandle]: boolean } = {}
local preSimulationConn: RBXScriptConnection? = nil
local preAnimationConn: RBXScriptConnection? = nil
local boneBases: { [RiggedFishHandle]: { [Bone]: CFrame } } = {}

local function stopPreSimulationIfEmpty()
	if preSimulationConn and next(activeTurnHandles) == nil then
		preSimulationConn:Disconnect()
		preSimulationConn = nil
		if preAnimationConn then preAnimationConn:Disconnect(); preAnimationConn = nil end
		table.clear(boneBases)
	end
end

local function ensurePreSimulationLoop()
	if preSimulationConn then
		return
	end
	-- Restore the evaluated base before the Animator runs, including skipped evaluations.
	preAnimationConn = RunService.PreAnimation:Connect(function()
		for handle, bases in boneBases do
			for bone, base in bases do
				if bone.Parent then bone.Transform = base end
			end
			table.clear(bases)
			if not activeTurnHandles[handle] then boneBases[handle] = nil end
		end
	end)
	preSimulationConn = RunService.PreSimulation:Connect(function(dt: number)
		local safeDt = math.clamp(dt, 1 / 240, 0.1)
		local turnAlpha = 1 - math.exp(-TURN_SMOOTH_RATE * safeDt)
		local deadHandles: { RiggedFishHandle }? = nil

		for handle in pairs(activeTurnHandles) do
			if not handle.model.Parent then
				if not deadHandles then
					deadHandles = {}
				end
				table.insert(deadHandles :: { RiggedFishHandle }, handle)
				continue
			end

			local target = if handle.mode == "Flop" then 0 else handle.targetTurn
			handle.smoothedTurn += (target - handle.smoothedTurn) * turnAlpha

			local bases: { [Bone]: CFrame } = boneBases[handle] or {}
			boneBases[handle] = bases
			local function setBone(bone: Bone, transform: CFrame)
				if not bases[bone] then bases[bone] = bone.Transform end
				bone.Transform = transform
			end
			local turnVal = handle.smoothedTurn
			if handle.shadowGroup == "Flat" and handle.mode == "Swim" then
				-- Flatfish (Flounder, Sole, Shadow_Flat) rest horizontally in XZ (+Y ocular side up):
				-- remap the shared Swim_Loop's local Z horizontal yaw into a smooth dorsoventral
				-- pitch wave around local X, while preserving gentle turn yaw on Mid/Tail/Fin.
				local profile = TURN_FLEX_PROFILES.Flat
				local totalBend = if math.abs(turnVal) >= 1e-3
					then math.clamp(turnVal * profile.gainRadPerRadSec, -profile.maxBendRad, profile.maxBendRad)
					else 0

				local function remapFlatBone(bone: Bone?, turnWeight: number)
					if not bone then
						return
					end
					local _, _, rz = bone.Transform:ToEulerAnglesXYZ()
					setBone(bone, CFrame.Angles(rz * FLATFISH_PITCH_SCALE, 0, totalBend * turnWeight))
				end

				remapFlatBone(handle.spineHead, 0)
				remapFlatBone(handle.spineMid, profile.midWeight)
				remapFlatBone(handle.spineTail, profile.tailWeight)
				remapFlatBone(handle.tailFin, profile.finWeight)
			elseif handle.mode ~= "Flop" and math.abs(turnVal) >= 1e-3 then
				local profile = TURN_FLEX_PROFILES[handle.shadowGroup] or TURN_FLEX_PROFILES.Oval
				local totalBend = math.clamp(turnVal * profile.gainRadPerRadSec, -profile.maxBendRad, profile.maxBendRad)

				-- Additive rotation-only horizontal yaw around local bone Z (verified +Z = dorsal/down yaw axis,
				-- positive theta bends tail left into a +yawRate left turn, negative right into a -yawRate right turn).
				-- Spine_Head is never mutated so facial features stay strictly locked.
				if handle.spineMid then
					setBone(handle.spineMid, handle.spineMid.Transform * CFrame.Angles(0, 0, totalBend * profile.midWeight))
				end
				if handle.spineTail then
					setBone(handle.spineTail, handle.spineTail.Transform * CFrame.Angles(0, 0, totalBend * profile.tailWeight))
				end
				if handle.tailFin then
					setBone(handle.tailFin, handle.tailFin.Transform * CFrame.Angles(0, 0, totalBend * profile.finWeight))
				end
			end
		end

		if deadHandles then
			for _, handle in ipairs(deadHandles) do
				activeTurnHandles[handle] = nil
			end
			stopPreSimulationIfEmpty()
		end
	end)
end



local FishVisualRigUtil = {}

function FishVisualRigUtil.GetMutationColor(mutation: string): Color3?
	return MutationVfx.Color(mutation)
end

-- Imported Studio FBX meshes are authored with Spine_Head at -Z and Tail_Fin at +Z,
-- matching Roblox CFrame.lookAt (-Z forward, +Y up) directly with zero rotation offset.
local MODEL_FORWARD_OFFSET = CFrame.identity
FishVisualRigUtil.MODEL_FORWARD_OFFSET = MODEL_FORWARD_OFFSET

function FishVisualRigUtil.ToMeshCFrame(headingCF: CFrame): CFrame
	return headingCF * MODEL_FORWARD_OFFSET
end

local cachedSwimAnim: Animation? = nil
local cachedFlopAnim: Animation? = nil

local function getAssetsRoot(): Instance?
	return ReplicatedStorage:FindFirstChild(FishConfig.AssetPaths.Root)
end

local function getHeroTemplate(fishId: string): Model?
	local visual = FishConfig.GetVisualSpec(fishId)
	if not visual then
		return nil
	end
	local assetsRoot = getAssetsRoot()
	if not assetsRoot then
		return nil
	end
	local fishModels = assetsRoot:FindFirstChild(FishConfig.AssetPaths.FishModels)
	if not fishModels then
		return nil
	end
	local tierFolder = fishModels:FindFirstChild(visual.HeroFolder)
	if not tierFolder then
		return nil
	end
	local resolvedId = FishConfig.ResolveId(fishId) or fishId
	local template = tierFolder:FindFirstChild(visual.HeroModelName) or tierFolder:FindFirstChild(resolvedId)
	if template and template:IsA("Model") then
		return template
	end
	return nil
end

local function getShadowTemplate(shadowGroup: string): Model?
	local modelName = FishConfig.GetShadowModelName(shadowGroup)
	if not modelName then
		return nil
	end
	local assetsRoot = getAssetsRoot()
	if not assetsRoot then
		return nil
	end
	local shadowModels = assetsRoot:FindFirstChild(FishConfig.AssetPaths.ShadowModels)
	if not shadowModels then
		return nil
	end
	local template = shadowModels:FindFirstChild(modelName)
	if template and template:IsA("Model") then
		return template
	end
	return nil
end

local function resolveStudioFallbackAnimationId(clipName: string): string?
	if not RunService:IsStudio() then
		return nil
	end
	local assetsRoot = getAssetsRoot()
	if not assetsRoot then
		return nil
	end
	local animFolder = assetsRoot:FindFirstChild("Animations")
	if not animFolder then
		return nil
	end
	local sequence = animFolder:FindFirstChild(clipName)
	if not (sequence and sequence:IsA("KeyframeSequence")) then
		return nil
	end
	local ok, registeredId = pcall(function()
		return KeyframeSequenceProvider:RegisterKeyframeSequence(sequence)
	end)
	if ok and typeof(registeredId) == "string" and registeredId ~= "" then
		return registeredId
	end
	return nil
end

local function getSharedAnimation(kind: AnimMode): Animation?
	if kind == "Swim" then
		if cachedSwimAnim then
			return cachedSwimAnim
		end
		local id: string? = FishConfig.Animations.SwimLoop
		if not FishConfig.IsValidAnimationId(id) then
			id = resolveStudioFallbackAnimationId("Swim_Loop")
		end
		if not id then
			return nil
		end
		local anim = Instance.new("Animation")
		anim.Name = "SharedFishSwimLoop"
		anim.AnimationId = id
		cachedSwimAnim = anim
		return cachedSwimAnim
	else
		if cachedFlopAnim then
			return cachedFlopAnim
		end
		local id: string? = FishConfig.Animations.FlopLoop
		if not FishConfig.IsValidAnimationId(id) then
			id = resolveStudioFallbackAnimationId("Flop_Loop")
		end
		if not id then
			return nil
		end
		local anim = Instance.new("Animation")
		anim.Name = "SharedFishFlopLoop"
		anim.AnimationId = id
		cachedFlopAnim = anim
		return cachedFlopAnim
	end
end

local function prepareClone(
	template: Model,
	scale: number,
	parent: Instance,
	modelName: string?,
	castShadow: boolean,
	loadFlop: boolean,
	initialTransparency: number?,
	isHeroVisual: boolean,
	shadowGroup: FishConfig.ShadowGroupId
): RiggedFishHandle?
	local clone = template:Clone()
	clone.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	if modelName then
		clone.Name = modelName
	end

	-- Remove studio import metadata folders from runtime clones
	local initialPoses = clone:FindFirstChild("InitialPoses")
	if initialPoses then
		initialPoses:Destroy()
	end
	local animSaves = clone:FindFirstChild("AnimSaves")
	if animSaves then
		animSaves:Destroy()
	end

	local rootPart: MeshPart? = nil
	if clone.PrimaryPart and clone.PrimaryPart:IsA("MeshPart") then
		rootPart = clone.PrimaryPart
	else
		local found = clone:FindFirstChildWhichIsA("MeshPart", true)
		if found then
			rootPart = found
			clone.PrimaryPart = found
		end
	end

	if not rootPart then
		clone:Destroy()
		return nil
	end

	for _, desc in ipairs(clone:GetDescendants()) do
		if desc:IsA("BasePart") then
			desc.Anchored = true
			desc.CanCollide = false
			desc.CanQuery = false
			desc.CanTouch = false
			desc.CastShadow = castShadow
			desc.Massless = true
			desc.EnableFluidForces = false
			if isHeroVisual then
				-- Keep MeshPart.TextureID bright and clean (imported FBX templates default to Medium stone grey Plastic)
				desc.Color = Color3.new(1, 1, 1)
				desc.Material = Enum.Material.SmoothPlastic
				desc.Reflectance = 0
			end
			if initialTransparency ~= nil then
				desc.Transparency = initialTransparency
			end
		end
	end

	local clampedScale = math.clamp(scale, 0.25, 3.0)
	if math.abs(clampedScale - 1.0) > 1e-3 then
		pcall(function()
			clone:ScaleTo(clampedScale)
		end)
	end

	-- Parent into DataModel before loading Animator tracks
	clone.Parent = parent

	local animController = clone:FindFirstChildOfClass("AnimationController")
	if not animController then
		animController = Instance.new("AnimationController")
		animController.Parent = clone
	end

	local animator: Animator? = nil
	if animController then
		local existingAnim = animController:FindFirstChildOfClass("Animator")
		if existingAnim then
			animator = existingAnim
		else
			local newAnim = Instance.new("Animator")
			newAnim.Parent = animController
			animator = newAnim
		end
	end

	local swimTrack: AnimationTrack? = nil
	local flopTrack: AnimationTrack? = nil

	if animator then
		local swimAnim = getSharedAnimation("Swim")
		if swimAnim then
			local ok, track = pcall(function()
				return animator:LoadAnimation(swimAnim)
			end)
			if ok and track then
				track.Looped = true
				track.Priority = Enum.AnimationPriority.Movement
				track:Play(0.05, 1.0, 1.0)
				swimTrack = track
			end
		end

		if loadFlop then
			local flopAnim = getSharedAnimation("Flop")
			if flopAnim then
				local ok, track = pcall(function()
					return animator:LoadAnimation(flopAnim)
				end)
				if ok and track then
					track.Looped = true
					track.Priority = Enum.AnimationPriority.Action
					track:Play(0.05, 0.001, 1.0)
					track:AdjustWeight(0.001, 0)
					flopTrack = track
				end
			end
		end
	end

	local spineHeadInst = rootPart:FindFirstChild("Spine_Head", true)
	local spineMidInst = rootPart:FindFirstChild("Spine_Mid", true)
	local spineTailInst = rootPart:FindFirstChild("Spine_Tail", true)
	local tailFinInst = rootPart:FindFirstChild("Tail_Fin", true)
	local spineHead: Bone? = if spineHeadInst and spineHeadInst:IsA("Bone") then spineHeadInst else nil
	local spineMid: Bone? = if spineMidInst and spineMidInst:IsA("Bone") then spineMidInst else nil
	local spineTail: Bone? = if spineTailInst and spineTailInst:IsA("Bone") then spineTailInst else nil
	local tailFin: Bone? = if tailFinInst and tailFinInst:IsA("Bone") then tailFinInst else nil

	local handle: RiggedFishHandle = {
		model = clone,
		rootPart = rootPart,
		baseColor = rootPart.Color,
		animator = animator,
		swimTrack = swimTrack,
		flopTrack = flopTrack,
		spineHead = spineHead,
		spineMid = spineMid,
		spineTail = spineTail,
		tailFin = tailFin,
		shadowGroup = shadowGroup,
		highlight = nil,
		particles = nil,
		mutationEffect = nil,
		fillLight = nil,
		isRainbow = false,
		mode = "Swim",
		lastSwimSpeed = 1.0,
		smoothedSwimSpeed = 1.0,
		targetTurn = 0,
		smoothedTurn = 0,
	}

	if spineMid or spineTail or tailFin then
		activeTurnHandles[handle] = true
		ensurePreSimulationLoop()
	end

	return handle
end

function FishVisualRigUtil.CloneHeroFish(
	fishId: string,
	scale: number,
	parent: Instance,
	modelName: string?,
	loadFlop: boolean?
): RiggedFishHandle?
	local template = getHeroTemplate(fishId)
	if not template then
		return nil
	end
	local shadowGroup: FishConfig.ShadowGroupId = FishConfig.GetShadowGroup(fishId) or "Oval"
	return prepareClone(template, scale, parent, modelName, false, loadFlop == true, 0, true, shadowGroup)
end

function FishVisualRigUtil.CloneShadowProxy(
	shadowGroup: string,
	scale: number,
	parent: Instance,
	modelName: string?
): RiggedFishHandle?
	local template = getShadowTemplate(shadowGroup)
	if not template then
		return nil
	end
	local resolvedGroup: FishConfig.ShadowGroupId = if shadowGroup == "Oval"
			or shadowGroup == "Slender"
			or shadowGroup == "Disky"
			or shadowGroup == "Bottom"
			or shadowGroup == "Spear"
			or shadowGroup == "Flat"
		then (shadowGroup :: FishConfig.ShadowGroupId)
		else "Oval"
	return prepareClone(template, scale, parent, modelName, false, false, 1, false, resolvedGroup)
end

function FishVisualRigUtil.AttachSoftFillLight(handle: RiggedFishHandle, brightness: number?, range: number?)
	if handle.fillLight and handle.fillLight.Parent then
		handle.fillLight.Brightness = brightness or 0.45
		handle.fillLight.Range = range or 6
		return
	end
	local light = Instance.new("PointLight")
	light.Name = "FishSoftFillLight"
	light.Color = Color3.fromRGB(255, 250, 240)
	light.Brightness = brightness or 0.45
	light.Range = range or 6
	light.Shadows = false
	light.Parent = handle.rootPart
	handle.fillLight = light
end

function FishVisualRigUtil.ApplyMutationVisuals(handle: RiggedFishHandle, mutations: { string }?)
	if handle.highlight then handle.highlight:Destroy() end
	if handle.mutationEffect then
		for _, part in handle.mutationEffect.parts do part:Destroy() end
	end
	handle.highlight = nil
	handle.mutationEffect = nil
	handle.isRainbow = false
	handle.rootPart.Color = handle.baseColor
	if not mutations or #mutations == 0 then
		return
	end

	local isRainbow = false
	for _, mutId in ipairs(mutations) do
		if mutId == "Rainbow" then
			isRainbow = true
		end
	end
	handle.isRainbow = isRainbow

	local primaryColor = MutationVfx.Color(mutations[1])
	local secondaryColor = if mutations[2] then MutationVfx.Color(mutations[2]) else nil

	if not primaryColor then
		return
	end
	-- A body tint remains visible even when highlights or particles are culled.
	handle.rootPart.Color = handle.baseColor:Lerp(primaryColor, if isRainbow then 0.2 else 0.55)

	-- Tint the body while retaining the underlying species texture.
	local hl = Instance.new("Highlight")
	hl.Name = "MutationHighlight"
	hl.Adornee = handle.rootPart
	hl.DepthMode = Enum.HighlightDepthMode.Occluded
	MutationVfx.StyleHighlight(hl, mutations[1], secondaryColor)
	hl.Parent = handle.model
	handle.highlight = hl

	handle.mutationEffect = MutationVfx.Attach(handle.rootPart, mutations)
end

function FishVisualRigUtil.UpdateMutationVisuals(handle: RiggedFishHandle, timeNow: number, phaseOffset: number)
	MutationVfx.Update(handle.mutationEffect, timeNow, phaseOffset)
	if handle.highlight and handle.mutationEffect and handle.mutationEffect.mutations[1] == "Rainbow" then
		local t = if GuiService.ReducedMotionEnabled or Players.LocalPlayer:GetAttribute("NauticalReducedMotion") == true then 0.5 else timeNow
		MutationVfx.UpdateRainbowHighlight(handle.highlight, t, phaseOffset)
	end
end

function FishVisualRigUtil.ComputeSwimSpeed(
	instSpeed: number,
	cruiseSpeed: number,
	baseAnimSpeed: number?,
	sizeCadenceScale: number?,
	isDarting: boolean?,
	isTrophy: boolean?
): number
	local safeCruise = math.max(0.75, cruiseSpeed)
	local safeSpeed = math.max(0, instSpeed)
	local speciesScale = if typeof(baseAnimSpeed) == "number" and baseAnimSpeed > 0 then baseAnimSpeed else 1.0
	local sizeScale = if typeof(sizeCadenceScale) == "number" and sizeCadenceScale > 0 then sizeCadenceScale else 1.0
	local trophyScale = if isTrophy then 0.80 else 1.0

	-- Continuous speed-to-cadence curve with a gentle idle/hover floor so stationary
	-- or slow-gliding fish keep subtle breathing tail motion without ice-skating.
	local speedRatio = safeSpeed / safeCruise
	local locomotionFactor: number
	if isDarting then
		locomotionFactor = math.max(1.95, IDLE_HOVER_CADENCE + speedRatio * 0.62)
	else
		locomotionFactor = IDLE_HOVER_CADENCE + (1.0 - IDLE_HOVER_CADENCE) * math.clamp(speedRatio, 0, 2.2)
	end

	return math.clamp(locomotionFactor * speciesScale * sizeScale * trophyScale, 0.32, 2.80)
end

function FishVisualRigUtil.SetSwimSpeed(handle: RiggedFishHandle, speed: number, dt: number?)
	local track = handle.swimTrack
	if not track then
		return
	end
	local target = math.clamp(speed, 0.32, 2.80)
	if typeof(dt) == "number" and dt > 0 then
		local alpha = 1 - math.exp(-SPEED_SMOOTH_RATE * math.min(dt, 0.1))
		handle.smoothedSwimSpeed += (target - handle.smoothedSwimSpeed) * alpha
	else
		handle.smoothedSwimSpeed = target
	end
	local effective = handle.smoothedSwimSpeed
	if math.abs(effective - handle.lastSwimSpeed) >= 0.03 then
		handle.lastSwimSpeed = effective
		track:AdjustSpeed(effective)
	end
end

function FishVisualRigUtil.SetTurnCurvature(handle: RiggedFishHandle, yawRateRadPerSec: number)
	if handle.mode == "Flop" then
		handle.targetTurn = 0
		return
	end
	if yawRateRadPerSec ~= yawRateRadPerSec or math.abs(yawRateRadPerSec) == math.huge then
		handle.targetTurn = 0
		return
	end
	handle.targetTurn = math.clamp(yawRateRadPerSec, -4.0, 4.0)
end

function FishVisualRigUtil.CrossfadeMode(handle: RiggedFishHandle, mode: AnimMode, fadeTime: number?)
	if handle.mode == mode then
		return
	end
	handle.mode = mode
	local fade = fadeTime or 0.22
	if mode == "Flop" then
		if handle.swimTrack then
			handle.swimTrack:AdjustWeight(0.05, fade)
		end
		if handle.flopTrack then
			if not handle.flopTrack.IsPlaying then
				handle.flopTrack:Play(fade, 1.0, 1.0)
			end
			handle.flopTrack:AdjustWeight(1.0, fade)
		end
	else
		if handle.flopTrack then
			handle.flopTrack:AdjustWeight(0.001, fade)
		end
		if handle.swimTrack then
			if not handle.swimTrack.IsPlaying then
				handle.swimTrack:Play(fade, 1.0, handle.lastSwimSpeed)
			end
			handle.swimTrack:AdjustWeight(1.0, fade)
		end
	end
end

function FishVisualRigUtil.SetTransparency(handle: RiggedFishHandle, transparency: number)
	handle.rootPart.Transparency = math.clamp(transparency, 0, 1)
end

function FishVisualRigUtil.DestroyHandle(handle: RiggedFishHandle?)
	if not handle then
		return
	end
	activeTurnHandles[handle] = nil
	boneBases[handle] = nil
	stopPreSimulationIfEmpty()
	handle.spineHead = nil
	handle.spineMid = nil
	handle.spineTail = nil
	handle.tailFin = nil
	if handle.swimTrack then
		pcall(function()
			handle.swimTrack:Stop(0)
		end)
		handle.swimTrack = nil
	end
	if handle.flopTrack then
		pcall(function()
			handle.flopTrack:Stop(0)
		end)
		handle.flopTrack = nil
	end
	if handle.model and handle.model.Parent then
		handle.model:Destroy()
	end
end

return FishVisualRigUtil
