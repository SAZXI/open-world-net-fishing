--!strict
--[[
	Shared client-side helper for cloning, scaling, animating, and cleaning up rigged 3D
	fish hero models (`ReplicatedStorage.Assets.FishModels.Common.Fish_*`) and shadow
	proxies (`ReplicatedStorage.Assets.ShadowModels.Shadow_*`).
	- Moves the skinned MeshPart directly (exact identity CFrame.Rotation: -Z forward, +Y up)
	  so Model.WorldPivot FBX import offsets never pitch the fish vertically.
	- Scales uniformly via Model:ScaleTo(...) so nested Bone offsets stay aligned.
	- Preserves embedded palette textures by rendering mutation accents with Highlight.
	- Safely guards against placeholder/unconfigured animation IDs.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local FishConfig = require(Shared:WaitForChild("FishConfig"))

export type AnimMode = "Swim" | "Flop"

export type RiggedFishHandle = {
	model: Model,
	rootPart: MeshPart,
	animator: Animator?,
	swimTrack: AnimationTrack?,
	flopTrack: AnimationTrack?,
	highlight: Highlight?,
	particles: ParticleEmitter?,
	fillLight: PointLight?,
	isRainbow: boolean,
	mode: AnimMode,
	lastSwimSpeed: number,
}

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

local FishVisualRigUtil = {}

-- Imported Studio FBX meshes have Spine_Head at +Z and Tail_Fin at -Z, whereas Roblox
-- CFrame.lookAt faces -Z forward. Rotate 180 deg around Y so every fish/shadow swims nose-first.
local MODEL_FORWARD_OFFSET = CFrame.Angles(0, math.pi, 0)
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

local function getSharedAnimation(kind: AnimMode): Animation?
	if kind == "Swim" then
		local id = FishConfig.Animations.SwimLoop
		if not FishConfig.IsValidAnimationId(id) then
			return nil
		end
		if not cachedSwimAnim then
			local anim = Instance.new("Animation")
			anim.Name = "SharedFishSwimLoop"
			anim.AnimationId = id
			cachedSwimAnim = anim
		end
		return cachedSwimAnim
	else
		local id = FishConfig.Animations.FlopLoop
		if not FishConfig.IsValidAnimationId(id) then
			return nil
		end
		if not cachedFlopAnim then
			local anim = Instance.new("Animation")
			anim.Name = "SharedFishFlopLoop"
			anim.AnimationId = id
			cachedFlopAnim = anim
		end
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
	isHeroVisual: boolean
): RiggedFishHandle?
	local clone = template:Clone()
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

	return {
		model = clone,
		rootPart = rootPart,
		animator = animator,
		swimTrack = swimTrack,
		flopTrack = flopTrack,
		highlight = nil,
		particles = nil,
		fillLight = nil,
		isRainbow = false,
		mode = "Swim",
		lastSwimSpeed = 1.0,
	}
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
	return prepareClone(template, scale, parent, modelName, false, loadFlop == true, 0, true)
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
	return prepareClone(template, scale, parent, modelName, false, false, 1, false)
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

	local primaryColor: Color3? = nil
	local secondaryColor: Color3? = nil
	if #mutations >= 2 then
		local c1 = MUTATION_COLORS[mutations[1]]
		local c2 = MUTATION_COLORS[mutations[2]]
		primaryColor = if c1 and c2 then c1:Lerp(c2, 0.5) else (c1 or c2)
		secondaryColor = c2 or c1
	else
		primaryColor = MUTATION_COLORS[mutations[1]]
	end

	if not primaryColor then
		return
	end

	-- Preserve embedded palette texture via light Highlight fill + crisp outline (never darken TextureID)
	local hl = Instance.new("Highlight")
	hl.Name = "MutationHighlight"
	hl.Adornee = handle.model
	hl.DepthMode = Enum.HighlightDepthMode.Occluded
	hl.FillColor = primaryColor
	hl.FillTransparency = 0.92
	hl.OutlineColor = secondaryColor or primaryColor
	hl.OutlineTransparency = 0.15
	hl.Parent = handle.model
	handle.highlight = hl

	-- Subtle shimmer emitter for mutated fish
	local emitter = Instance.new("ParticleEmitter")
	emitter.Name = "MutationSparkles"
	emitter.Rate = if #mutations >= 2 or isRainbow then 9 else 5
	emitter.Lifetime = NumberRange.new(0.55, 0.95)
	emitter.Speed = NumberRange.new(0.4, 1.1)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Color = ColorSequence.new(primaryColor, secondaryColor or primaryColor)
	emitter.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.12),
		NumberSequenceKeypoint.new(1, 0.02),
	})
	emitter.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.25),
		NumberSequenceKeypoint.new(1, 1),
	})
	emitter.LightEmission = 0.75
	emitter.Parent = handle.rootPart
	handle.particles = emitter
end

function FishVisualRigUtil.UpdateRainbowHighlight(handle: RiggedFishHandle, timeNow: number, phaseOffset: number)
	if not handle.isRainbow or not handle.highlight then
		return
	end
	local hue = (timeNow * 0.25 + phaseOffset) % 1
	local c = Color3.fromHSV(hue, 0.78, 1)
	handle.highlight.FillColor = c
	handle.highlight.OutlineColor = Color3.fromHSV((hue + 0.14) % 1, 0.82, 1)
end

function FishVisualRigUtil.SetSwimSpeed(handle: RiggedFishHandle, speed: number)
	local track = handle.swimTrack
	if not track then
		return
	end
	local clamped = math.clamp(speed, 0.25, 3.5)
	if math.abs(clamped - handle.lastSwimSpeed) >= 0.04 then
		handle.lastSwimSpeed = clamped
		track:AdjustSpeed(clamped)
	end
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
