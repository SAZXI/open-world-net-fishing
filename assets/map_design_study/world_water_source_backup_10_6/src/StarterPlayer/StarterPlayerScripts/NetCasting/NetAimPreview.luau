--!strict
--[[
	Live landing-zone aiming preview ring on water under the cursor.
	Clamped to the equipped net's Reach, snapping softly to nearby FishShadows,
	turning green over valid water and red over invalid surfaces.
]]

local CollectionService = game:GetService("CollectionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CastingConstants = require(Shared:WaitForChild("CastingConstants"))
local NetConfig = require(Shared:WaitForChild("NetConfig"))
local Glyphs = require(script.Parent.Parent:WaitForChild("HudGlyphs"))
local Ui = require(script.Parent.Parent:WaitForChild("NauticalUi"))

export type AimTarget = {
	isValid: boolean,
	targetPos: Vector3?,
	aimDirection: Vector3?,
	suggestedShadowId: string?,
	invalidReason: string?,
}

local SEGMENT_COUNT = 16
local SEGMENT_THICKNESS = 0.16
local SEGMENT_HEIGHT = 0.08
local VISUALS_FOLDER_NAME = "NetCastingVisuals"

local VALID_GREEN = Color3.fromRGB(79, 222, 202)
local SNAPPED_MINT = Color3.fromRGB(135, 255, 195)
local SNAPPED_TROPHY_GOLD = Color3.fromRGB(255, 224, 96)
local INVALID_RED = Color3.fromRGB(255, 133, 119)
local MANUAL_AMBER = Color3.fromRGB(255, 207, 112)

local NetAimPreview = {}

local localPlayer = Players.LocalPlayer
local currentState = CastingConstants.STATES.Idle
local autoCastEnabled = false
local manualAim = false
local aimRevision = 0

local previewModel: Model? = nil
local ringSegments: { Part } = {}
local innerDisc: Part? = nil
local isPreviewVisible = false
local touchPoint: Vector2? = nil
local renderedPos: Vector3? = nil
local renderedRadius = 3.25
local aimValid = false
local function setAimValid(valid: boolean)
	if aimValid == valid then return end
	aimValid = valid
	local gui = localPlayer:FindFirstChildOfClass("PlayerGui")
	if gui then gui:SetAttribute("NauticalValidAim", valid) end
end
local lastTarget: AimTarget = {
	isValid = false,
	targetPos = nil,
	aimDirection = nil,
	suggestedShadowId = nil,
}

local function ensureVisualsFolder(): Folder
	local existing = workspace:FindFirstChild(VISUALS_FOLDER_NAME)
	if existing and existing:IsA("Folder") then
		return existing
	end
	local folder = Instance.new("Folder")
	folder.Name = VISUALS_FOLDER_NAME
	folder.Parent = workspace
	return folder
end

local function ensurePreviewModel()
	if previewModel and previewModel.Parent then
		return
	end

	table.clear(ringSegments)

	local folder = ensureVisualsFolder()
	local model = Instance.new("Model")
	model.Name = "NetAimPreviewRing"
	model.Parent = folder

	for i = 1, SEGMENT_COUNT do
		local seg = Instance.new("Part")
		seg.Name = "RingSeg_" .. tostring(i)
		seg.Shape = Enum.PartType.Block
		seg.Anchored = true
		seg.CanCollide = false
		seg.CanQuery = false
		seg.CastShadow = false
		seg.Material = Enum.Material.Neon
		seg.Color = VALID_GREEN
		seg.Transparency = 1
		seg.Size = Vector3.new(1, SEGMENT_HEIGHT, SEGMENT_THICKNESS)
		seg.Parent = model
		table.insert(ringSegments, seg)
	end

	local disc = Instance.new("Part")
	disc.Name = "PreviewDisc"
	disc.Shape = Enum.PartType.Cylinder
	disc.Anchored = true
	disc.CanCollide = false
	disc.CanQuery = false
	disc.CastShadow = false
	disc.Material = Enum.Material.Neon
	disc.Color = VALID_GREEN
	disc.Transparency = 1
	disc.Size = Vector3.new(0.06, 6, 6)
	disc.Parent = model

	previewModel = model
	innerDisc = disc
end

local function hidePreview()
	setAimValid(false)
	if not isPreviewVisible then
		return
	end
	isPreviewVisible = false
	renderedPos = nil
	for _, seg in ipairs(ringSegments) do
		seg.Transparency = 1
	end
	if innerDisc then
		innerDisc.Transparency = 1
	end
end

local function updatePreviewVisual(pos: Vector3, radius: number, color: Color3, ringTransparency: number, discTransparency: number, dt: number)
	ensurePreviewModel()
	isPreviewVisible = true

	if renderedPos then
		local smoothAlpha = 1 - math.exp(-22 * dt)
		renderedPos = renderedPos:Lerp(pos, smoothAlpha)
		renderedRadius = renderedRadius + (radius - renderedRadius) * smoothAlpha
	else
		renderedPos = pos
		renderedRadius = radius
	end

	local center = (renderedPos :: Vector3) + Vector3.new(0, 0.1, 0)
	local r = math.max(0.5, renderedRadius)
	local segLength = 2 * r * math.sin(math.pi / SEGMENT_COUNT) * 0.76

	for i, seg in ipairs(ringSegments) do
		local angle = ((i - 1) / SEGMENT_COUNT) * math.pi * 2
		local offset = Vector3.new(math.cos(angle) * r, 0, math.sin(angle) * r)
		local segPos = center + offset
		local tangent = Vector3.new(-math.sin(angle), 0, math.cos(angle))
		seg.Size = Vector3.new(segLength, SEGMENT_HEIGHT, SEGMENT_THICKNESS)
		seg.CFrame = CFrame.lookAt(segPos, segPos + tangent) * CFrame.Angles(0, math.rad(90), 0)
		seg.Color = color
		seg.Transparency = ringTransparency
	end

	if innerDisc then
		local diam = r * 1.88
		innerDisc.Size = Vector3.new(0.06, diam, diam)
		innerDisc.CFrame = CFrame.new(center - Vector3.new(0, 0.02, 0)) * CFrame.Angles(0, 0, math.rad(90))
		innerDisc.Color = color
		innerDisc.Transparency = discTransparency
	end
end

local function getEquippedNet(): NetConfig.NetSpec
	local attr = localPlayer:GetAttribute("EquippedNet")
	local netSpec = NetConfig.Get(if typeof(attr) == "string" then attr else NetConfig.DefaultNetId)
	return netSpec or NetConfig.Nets[NetConfig.DefaultNetId]
end

local function getAuthoritativeClientOrigin(): (Vector3?, Vector3?)
	local char = localPlayer.Character
	if not char then
		return nil, nil
	end
	local humanoid = char:FindFirstChildOfClass("Humanoid")
	local hrp = char:FindFirstChild("HumanoidRootPart")
	if not humanoid or humanoid.Health <= 0 or not hrp or not hrp:IsA("BasePart") then
		return nil, nil
	end

	local seatPart = humanoid.SeatPart
	if seatPart and seatPart:IsA("BasePart") then
		local look = Vector3.new(seatPart.CFrame.LookVector.X, 0, seatPart.CFrame.LookVector.Z)
		return seatPart.Position, if look.Magnitude > 1e-4 then look.Unit else Vector3.new(0, 0, -1)
	end

	local look = Vector3.new(hrp.CFrame.LookVector.X, 0, hrp.CFrame.LookVector.Z)
	return hrp.Position, if look.Magnitude > 1e-4 then look.Unit else Vector3.new(0, 0, -1)
end

local cachedShadows = CollectionService:GetTagged(CastingConstants.FISH_SHADOW_TAG)
local cachedParams: RaycastParams? = nil
local paramsExpire = 0
local function refreshShadows()
	cachedShadows = CollectionService:GetTagged(CastingConstants.FISH_SHADOW_TAG)
	paramsExpire = 0
end
CollectionService:GetInstanceAddedSignal(CastingConstants.FISH_SHADOW_TAG):Connect(refreshShadows)
CollectionService:GetInstanceRemovedSignal(CastingConstants.FISH_SHADOW_TAG):Connect(refreshShadows)

local function buildRaycastParams(): RaycastParams
	local now = os.clock()
	if cachedParams and now < paramsExpire then return cachedParams end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.IgnoreWater = false

	local exclude: { Instance } = {}
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr.Character then
			table.insert(exclude, plr.Character)
		end
	end
	for _, shadow in ipairs(cachedShadows) do
		table.insert(exclude, shadow)
	end
	for _, folderName in ipairs({ VISUALS_FOLDER_NAME, "FishShadows", "ShowcaseFishVisuals", "ActiveBoats" }) do
		local folder = workspace:FindFirstChild(folderName)
		if folder then
			table.insert(exclude, folder)
		end
	end

	params.FilterDescendantsInstances = exclude
	cachedParams = params
	paramsExpire = now + 0.35
	return params
end

local function isWaterHit(result: RaycastResult): boolean
	if result.Material == Enum.Material.Water then
		return true
	end
	local inst = result.Instance
	if inst then
		if CollectionService:HasTag(inst, CastingConstants.WATER_TAG) then
			return true
		end
		if string.lower(inst.Name) == "water" then
			return true
		end
	end
	return false
end

local function isCursorOverButton(viewportPos: Vector2): boolean
	local playerGui = localPlayer:FindFirstChildOfClass("PlayerGui")
	if not playerGui then
		return false
	end
	local inset = GuiService:GetGuiInset()
	local screenPos = viewportPos - inset
	local guiObjects = playerGui:GetGuiObjectsAtPosition(screenPos.X, screenPos.Y)
	for _, obj in ipairs(guiObjects) do
		if obj:IsA("GuiButton") and obj.Visible then
			return true
		end
	end
	return false
end

local function evaluateRay(ray: Ray): (AimTarget, Vector3?, boolean, boolean)
	local originPos, fallbackDir = getAuthoritativeClientOrigin()
	if not originPos or not fallbackDir then
		return { isValid = false, targetPos = nil, aimDirection = nil, suggestedShadowId = nil }, nil, false, false
	end

	local netSpec = getEquippedNet()
	local reachBonusAttr = localPlayer:GetAttribute("EquippedNetReachBonus")
	local effectiveReach = netSpec.Reach + (if typeof(reachBonusAttr) == "number" and reachBonusAttr == reachBonusAttr and reachBonusAttr > 0
		then reachBonusAttr
		else 0)
	local rayParams = buildRaycastParams()

	local aimPoint: Vector3? = nil
	local worldHit = workspace:Raycast(ray.Origin, ray.Direction * 400, rayParams)
	if worldHit then
		aimPoint = worldHit.Position
	elseif ray.Direction.Y < -0.02 then
		local t = (originPos.Y - 1.5 - ray.Origin.Y) / ray.Direction.Y
		if t > 0 and t < 400 then
			aimPoint = ray.Origin + ray.Direction * t
		end
	end

	if not aimPoint then
		return { isValid = false, targetPos = nil, aimDirection = nil, suggestedShadowId = nil, invalidReason = "Aim at water" }, nil, false, false
	end

	local offsetXZ = Vector3.new(aimPoint.X - originPos.X, 0, aimPoint.Z - originPos.Z)
	local distXZ = offsetXZ.Magnitude
	local aimDir = if distXZ > 1e-4 then offsetXZ.Unit else fallbackDir

	if distXZ < 1e-4 then
		offsetXZ = aimDir * CastingConstants.MIN_CAST_DISTANCE
	elseif distXZ < CastingConstants.MIN_CAST_DISTANCE then
		offsetXZ = offsetXZ.Unit * CastingConstants.MIN_CAST_DISTANCE
	elseif distXZ > effectiveReach then
		offsetXZ = offsetXZ.Unit * effectiveReach
	end

	local clampedXZ = originPos + offsetXZ
	local downHit = workspace:Raycast(Vector3.new(clampedXZ.X, originPos.Y + 12, clampedXZ.Z), Vector3.new(0, -100, 0), rayParams)
	if not downHit then
		return { isValid = false, targetPos = nil, aimDirection = aimDir, suggestedShadowId = nil, invalidReason = "Aim at water" }, nil, false, false
	end

	-- The ring at the reach limit explains why the original point cannot be cast to.
	if distXZ > effectiveReach then
		return { isValid = false, targetPos = nil, aimDirection = aimDir, suggestedShadowId = nil, invalidReason = "Out of range" }, downHit.Position, false, false
	end

	if isWaterHit(downHit) then
		local finalPos = downHit.Position
		local snappedShadowId: string? = nil
		local snappedIsTrophy = false
		local bestShadowDist = CastingConstants.AIM_SHADOW_SNAP_RADIUS

		if not manualAim then
		for _, shadow in ipairs(cachedShadows) do
			local stock = shadow:GetAttribute("Stock")
			if typeof(stock) ~= "number" or stock > 0 then
				local shadowPos: Vector3? = nil
				if shadow:IsA("BasePart") then
					shadowPos = shadow.Position
				elseif shadow:IsA("Model") then
					shadowPos = shadow:GetPivot().Position
				end
				if shadowPos then
					local originDist = Vector3.new(shadowPos.X - originPos.X, 0, shadowPos.Z - originPos.Z).Magnitude
					local cursorDist = Vector3.new(shadowPos.X - finalPos.X, 0, shadowPos.Z - finalPos.Z).Magnitude
					if originDist <= effectiveReach and cursorDist <= bestShadowDist then
						local shadowWater = workspace:Raycast(
							Vector3.new(shadowPos.X, originPos.Y + 12, shadowPos.Z),
							Vector3.new(0, -100, 0),
							rayParams
						)
						if shadowWater and isWaterHit(shadowWater) then
							bestShadowDist = cursorDist
							finalPos = shadowWater.Position
							local idAttr = shadow:GetAttribute("ShadowId")
							snappedShadowId = if typeof(idAttr) == "string" and idAttr ~= "" then idAttr else shadow.Name
							snappedIsTrophy = shadow:GetAttribute("IsTrophy") == true
						end
					end
				end
			end
		end

		end

		local finalOffset = Vector3.new(finalPos.X - originPos.X, 0, finalPos.Z - originPos.Z)
		local finalAimDir = if finalOffset.Magnitude > 1e-4 then finalOffset.Unit else aimDir

		return {
			isValid = true,
			targetPos = finalPos,
			aimDirection = finalAimDir,
			suggestedShadowId = snappedShadowId,
		}, finalPos, snappedShadowId ~= nil, snappedIsTrophy
	end

	-- Invalid surface (land/dock)
	return {
		isValid = false,
		targetPos = downHit.Position,
		aimDirection = aimDir,
		suggestedShadowId = nil,
		invalidReason = "Aim at water",
	}, downHit.Position, false, false
end

function NetAimPreview.SetManualAim(enabled: boolean)
	if manualAim == enabled then return end
	manualAim = enabled
	aimRevision += 1
	lastTarget = { isValid = false, targetPos = nil, aimDirection = nil, suggestedShadowId = nil }
	hidePreview()
end

function NetAimPreview.SetState(state: string, autoEnabled: boolean)
	currentState = state
	autoCastEnabled = autoEnabled
	if currentState ~= CastingConstants.STATES.Idle or autoCastEnabled then
		hidePreview()
	end
end

function NetAimPreview.GetCurrentTarget(): AimTarget
	return lastTarget
end

-- Touch aims only while a finger is held on the world after pressing Cast Net.
function NetAimPreview.SetTouchPoint(point: Vector2?)
	touchPoint = point
end

function NetAimPreview.EvaluateScreenPoint(screenPos: Vector3): AimTarget
	local camera = workspace.CurrentCamera
	if not camera then
		return { isValid = false, targetPos = nil, aimDirection = nil, suggestedShadowId = nil }
	end
	local ray = camera:ViewportPointToRay(screenPos.X, screenPos.Y)
	local target = evaluateRay(ray)
	return target
end

function NetAimPreview.Init()
	ensurePreviewModel()
	local playerGui = localPlayer:WaitForChild("PlayerGui") :: PlayerGui
	local gui = Instance.new("ScreenGui")
	gui.Name = "NetAimHint"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.ScreenInsets = Enum.ScreenInsets.None
	gui.DisplayOrder = 10
	gui.Parent = playerGui
	local label = Instance.new("TextLabel")
	label.Name = "Reason"
	label.AnchorPoint = Vector2.new(0.5, 1)
	label.Size = UDim2.fromOffset(142, 34)
	label.BackgroundColor3 = Color3.fromRGB(27, 46, 58)
	label.TextColor3 = Color3.fromRGB(255, 174, 159)
	label.FontFace = Ui.Fonts.Text
	label.TextSize = 13
	label.Visible = false
	label.Parent = gui
	local labelEdge = Instance.new("UIStroke")
	labelEdge.Thickness = 1
	labelEdge.Transparency = 0.35
	labelEdge.Parent = label
	local validMark = Glyphs.Draw(label, "Check", UDim2.fromOffset(7, 7), 20)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 9)
	corner.Parent = label

	local function hideHint()
		label.Visible = false
	end
	local nextEvaluation = 0
	local cachedTarget: AimTarget? = nil
	local cachedSurface: Vector3? = nil
	local cachedSnap = false
	local cachedTrophy = false
	local cachedRevision = -1

	RunService.RenderStepped:Connect(function(dt: number)
		if currentState ~= CastingConstants.STATES.Idle or autoCastEnabled or localPlayer:GetAttribute("PhotoModeActive") == true then
			cachedTarget = nil
			lastTarget = { isValid = false, targetPos = nil, aimDirection = nil, suggestedShadowId = nil }
			hidePreview()
			hideHint()
			return
		end

		local controllerAim = UserInputService.PreferredInput == Enum.PreferredInput.Gamepad
		if playerGui:GetAttribute("NauticalModalOpen") == true then
			cachedTarget = nil
			lastTarget = { isValid = false, targetPos = nil, aimDirection = nil, suggestedShadowId = nil }
			hidePreview()
			hideHint()
			return
		end
		local touchAim = touchPoint ~= nil or UserInputService.PreferredInput == Enum.PreferredInput.Touch
		if (touchAim and not touchPoint) or (not controllerAim and not touchAim and not UserInputService.MouseEnabled) then
			cachedTarget = nil
			hidePreview()
			hideHint()
			return
		end

		local camera = workspace.CurrentCamera
		if not camera then
			cachedTarget = nil
			hidePreview()
			hideHint()
			return
		end

		local mouseLoc = if controllerAim then camera.ViewportSize / 2 elseif touchAim then touchPoint :: Vector2 else UserInputService:GetMouseLocation()
		if not controllerAim and not touchAim and isCursorOverButton(mouseLoc) then
			cachedTarget = nil
			lastTarget = { isValid = false, targetPos = nil, aimDirection = nil, suggestedShadowId = nil }
			hidePreview()
			hideHint()
			return
		end

		-- Raycasts and shadow searches run at 30 Hz. The ring still interpolates
		-- every rendered frame.
		local now = os.clock()
		if not cachedTarget or cachedRevision ~= aimRevision or now >= nextEvaluation then
			cachedRevision = aimRevision
			local ray = camera:ViewportPointToRay(mouseLoc.X, mouseLoc.Y)
			cachedTarget, cachedSurface, cachedSnap, cachedTrophy = evaluateRay(ray)
			nextEvaluation = now + 1 / 30
		end
		local target = cachedTarget :: AimTarget
		local surfacePos, isSnapped, isTrophySnap = cachedSurface, cachedSnap, cachedTrophy
		lastTarget = target
		setAimValid(target.isValid and surfacePos ~= nil)
		local viewport = camera.ViewportSize
		-- Keep explanations away from the edge-mounted HUD and system controls.
		if (target.isValid or target.invalidReason) and mouseLoc.X > 155 and mouseLoc.X < viewport.X - 155
			and mouseLoc.Y > 135 and mouseLoc.Y < viewport.Y - 85 then
			local message = if target.isValid then (if manualAim then "Manual aim · Cast here" else "Valid target") else (target.invalidReason or "Invalid target")
			if label.Text ~= message then
				label.Text = message
				label.TextColor3 = if target.isValid then VALID_GREEN else INVALID_RED
				labelEdge.Color = if target.isValid then VALID_GREEN else INVALID_RED
				validMark.Visible = target.isValid
				label.TextXAlignment = if target.isValid then Enum.TextXAlignment.Right else Enum.TextXAlignment.Center
			end
			local side = if target.isValid then 0 elseif mouseLoc.X + 155 < viewport.X then 82 else -82
			label.Position = UDim2.fromOffset(mouseLoc.X + side, mouseLoc.Y - (if touchAim then 48 else 24))
			label.Visible = true
		else
			hideHint()
		end

		if not surfacePos then
			hidePreview()
			return
		end

		local netSpec = getEquippedNet()
		local radius = netSpec.RingDiameter * 0.5
		if target.isValid then
			local color = if manualAim then MANUAL_AMBER elseif isTrophySnap then SNAPPED_TROPHY_GOLD elseif isSnapped then SNAPPED_MINT else VALID_GREEN
			updatePreviewVisual(surfacePos, radius, color, 0.35, 0.88, dt)
		else
			updatePreviewVisual(surfacePos, radius, INVALID_RED, 0.55, 0.92, dt)
		end
	end)
end

return NetAimPreview
