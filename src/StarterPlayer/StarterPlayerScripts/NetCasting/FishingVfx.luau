--!strict
-- Cosmetic effects attached to the client net. Gameplay remains server owned.
local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local NauticalUi = require(script.Parent.Parent:WaitForChild("NauticalUi"))
local Motion = require(script.Parent.Parent:WaitForChild("HudMotion"))
local MutationVfx = require(script.Parent:WaitForChild("MutationVfx"))

local FishingVfx = {}
local activeImpacts = 0

export type Handle = {
	trail: Trail,
	drips: ParticleEmitter,
	sparks: ParticleEmitter,
	haulSources: { Attachment },
	haulDrips: { ParticleEmitter },
}

-- Accent density and motion follow each net's material and theme.
local accents: { [string]: { rate: number, size: number, speed: number } } = {
	Twine = { rate = 0, size = 0.08, speed = 0.5 },
	Rope = { rate = 3, size = 0.08, speed = 0.5 },
	Reed = { rate = 4, size = 0.12, speed = 1.1 },
	Bamboo = { rate = 4, size = 0.10, speed = 0.8 },
	Iron = { rate = 4, size = 0.08, speed = 1.4 },
	Steel = { rate = 5, size = 0.09, speed = 1.6 },
	Silver = { rate = 6, size = 0.10, speed = 1.2 },
	LanternNet = { rate = 7, size = 0.15, speed = 0.6 },
	NightNet = { rate = 6, size = 0.12, speed = 0.7 },
	TideNet = { rate = 8, size = 0.13, speed = 1.5 },
	MagnetNet = { rate = 7, size = 0.10, speed = 1.8 },
	StormNet = { rate = 10, size = 0.09, speed = 2.5 },
	BubbleNet = { rate = 8, size = 0.18, speed = 1.0 },
	ChainNet = { rate = 6, size = 0.09, speed = 1.3 },
	GoldenNet = { rate = 9, size = 0.13, speed = 1.1 },
}

function FishingVfx.Attach(center: BasePart, netId: string, color: Color3): Handle
	local left = Instance.new("Attachment")
	left.Name = "CastTrailLeft"
	left.Position = Vector3.new(-0.32, 0, 0)
	left.Parent = center
	local right = Instance.new("Attachment")
	right.Name = "CastTrailRight"
	right.Position = Vector3.new(0.32, 0, 0)
	right.Parent = center

	local trail = Instance.new("Trail")
	trail.Name = "CastMotionTrail"
	trail.Attachment0 = left
	trail.Attachment1 = right
	trail.FaceCamera = true
	trail.Lifetime = 0.16
	trail.MinLength = 0.05
	trail.MaxLength = 9
	trail.WidthScale = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.55, 0.65),
		NumberSequenceKeypoint.new(1, 0),
	})
	trail.LightInfluence = 0.8
	trail.Color = ColorSequence.new(color:Lerp(Color3.fromRGB(185, 231, 242), 0.55))
	trail.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.55),
		NumberSequenceKeypoint.new(1, 1),
	})
	trail.Enabled = false
	trail.Parent = center

	local drips = Instance.new("ParticleEmitter")
	drips.Name = "HaulWaterDrips"
	drips.EmissionDirection = Enum.NormalId.Bottom
	drips.Rate = 12
	drips.Lifetime = NumberRange.new(0.25, 0.45)
	drips.Speed = NumberRange.new(0.4, 1.2)
	drips.SpreadAngle = Vector2.new(24, 24)
	drips.Acceleration = Vector3.new(0, -workspace.Gravity * 0.45, 0)
	drips.Color = ColorSequence.new(Color3.fromRGB(177, 222, 237))
	drips.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.13),
		NumberSequenceKeypoint.new(1, 0.03),
	})
	drips.Transparency = NumberSequence.new(0.25, 1)
	drips.LightInfluence = 0.7
	drips.Enabled = false
	drips.Parent = center
	-- Spread the runoff around the moving rim instead of emitting from one point.
	local sources: { Attachment } = {}
	local streams: { ParticleEmitter } = {}
	local count = if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then 2 else 4
	for i = 1, count do
		local source = Instance.new("Attachment")
		source.Name = "RimRunoff_" .. tostring(i)
		source.Parent = center
		local stream = drips:Clone()
		stream.Rate = if count == 2 then 4 else 3
		stream.Speed = NumberRange.new(0.3, 1.0)
		stream.Parent = source
		table.insert(sources, source)
		table.insert(streams, stream)
	end
	local spec = accents[netId] or accents.Twine
	local sparks = Instance.new("ParticleEmitter")
	sparks.Name = "NetCastAccents"
	sparks.Color = ColorSequence.new(color:Lerp(Color3.new(1, 1, 1), 0.35))
	sparks.Rate = spec.rate
	sparks.Speed = NumberRange.new(spec.speed * 0.5, spec.speed)
	sparks.Lifetime = NumberRange.new(0.18, 0.35)
	sparks.SpreadAngle = Vector2.new(90, 90)
	sparks.Size = NumberSequence.new(spec.size, 0)
	sparks.Transparency = NumberSequence.new(0.3, 1)
	sparks.LightEmission = 0.35
	if netId == "Iron" or netId == "Steel" or netId == "Silver" or netId == "LanternNet"
		or netId == "NightNet" or netId == "StormNet" or netId == "GoldenNet" then
		sparks.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	end
	if netId == "TideNet" or netId == "StormNet" then
		sparks.EmissionDirection = Enum.NormalId.Right
	elseif netId == "BubbleNet" or netId == "LanternNet" then
		sparks.EmissionDirection = Enum.NormalId.Top
	end
	sparks.Enabled = false
	sparks.Parent = center
	return { trail = trail, drips = drips, sparks = sparks, haulSources = sources, haulDrips = streams }
end

function FishingVfx.SetHaulDrips(handle: Handle, enabled: boolean)
	for _, stream in handle.haulDrips do
		if stream.Enabled ~= enabled then stream.Enabled = enabled end
	end
end

function FishingVfx.Bite(handle: Handle)
	handle.drips:Emit(6)
	if handle.sparks.Rate > 0 then handle.sparks:Emit(2) end
end

-- A short, layered particle bloom celebrates a mutated catch.
local activeMutationBursts = 0

function FishingVfx.MutationBurst(root: BasePart, mutations: { string })
	if not MutationVfx.Color(mutations[1] or "") or activeMutationBursts >= 3 then return end
	local reduced = Players.LocalPlayer:GetAttribute("NauticalReducedMotion") == true
	activeMutationBursts += 1
	local unit = math.clamp(root.Size.Magnitude / 3.5, 0.4, 2)
	for i = 1, math.min(2, #mutations) do
		local themeColor = MutationVfx.Color(mutations[i])
		if not themeColor then continue end
		-- Keep the first mutation clear when two bursts overlap.
		local color = if i == 1 then themeColor else themeColor:Lerp(NauticalUi.Colors.Muted, 0.35)
		local source = Instance.new("Attachment")
		source.Name = "MutationReveal"
		source.Position = Vector3.new((if i == 1 then -0.22 else 0.22) * root.Size.X, root.Size.Y * 0.12, 0)
		source.Parent = root
		local sparks = Instance.new("ParticleEmitter")
		sparks.Name = "MutationBurst"
		sparks.Enabled = false
		sparks.Texture = "rbxasset://textures/particle/sparkles_main.dds"
		sparks.Color = ColorSequence.new(color, color:Lerp(Color3.new(1, 1, 1), 0.65))
		sparks.Lifetime = NumberRange.new(0.55, 0.95)
		sparks.Speed = NumberRange.new(unit * 1.5, unit * 4)
		sparks.SpreadAngle = Vector2.new(180, 180)
		sparks.Rotation = NumberRange.new(0, 360)
		sparks.RotSpeed = NumberRange.new(-70, 70)
		sparks.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, unit * 0.04),
			NumberSequenceKeypoint.new(0.2, unit * 0.26),
			NumberSequenceKeypoint.new(1, unit * 0.01),
		})
		sparks.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.15, 0.08),
			NumberSequenceKeypoint.new(1, 1),
		})
		sparks.LightEmission, sparks.LightInfluence = 0.85, 0
		sparks.Parent = source
			sparks:Emit(if reduced then 4 elseif i == 1 then 32 else 10)
		if not reduced then
			local mist = Instance.new("ParticleEmitter")
			mist.Name = "MutationBloom"
			mist.Enabled = false
			mist.Texture = "rbxasset://textures/particles/smoke_main.dds"
			mist.Color = ColorSequence.new(color)
			mist.Lifetime = NumberRange.new(0.65, 1.1)
			mist.Speed = NumberRange.new(unit * 0.8, unit * 2)
			mist.SpreadAngle = Vector2.new(180, 180)
			mist.Rotation = NumberRange.new(0, 360)
			mist.Size = NumberSequence.new({
				NumberSequenceKeypoint.new(0, unit * 0.2),
				NumberSequenceKeypoint.new(0.4, unit * 0.85),
				NumberSequenceKeypoint.new(1, unit * 1.1),
			})
			mist.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1),
				NumberSequenceKeypoint.new(0.25, 0.76),
				NumberSequenceKeypoint.new(1, 1),
			})
			mist.LightEmission, mist.LightInfluence = 0.6, 0
			mist.Parent = source
			mist:Emit(if i == 1 then 10 else 4)
		end
		Debris:AddItem(source, 1.4)
	end
	task.delay(1.4, function() activeMutationBursts = math.max(0, activeMutationBursts - 1) end)
end

-- Small streams of water follow the fish as it breaks the surface. Attachments
-- belong to the fish and disappear with its preview model.
function FishingVfx.HaulFish(root: BasePart, rank: number, mutationColors: { Color3 }, mutations: { string }): { ParticleEmitter }
	local emitters: { ParticleEmitter } = {}
	local colors = table.clone(mutationColors)
	if #colors == 0 and rank >= 4 then
		table.insert(colors, Color3.fromRGB(190, 230, 240))
	end
	local touch = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
	for i = 1, math.min(#colors, 2) do
		local side = if i == 1 then -1 else 1
		local attachment = Instance.new("Attachment")
		attachment.Name = "HaulWaterSource"
		attachment.Position = Vector3.new(side * root.Size.X * 0.32, root.Size.Y * 0.15, 0)
		attachment.Parent = root
		local water = Instance.new("ParticleEmitter")
		water.Name = "HaulWaterAccent"
		water.Enabled = false
		water.Color = ColorSequence.new(colors[i], Color3.fromRGB(220, 242, 248))
		water.EmissionDirection = Enum.NormalId.Top
		local mutation = mutations[i]
		local wide = mutation == "Frost" or mutation == "Bubble" or mutation == "Coral"
		local drifting = mutation == "Moss" or mutation == "Shadow" or mutation == "Storm"
		water.SpreadAngle = if wide then Vector2.new(55, 38) elseif drifting then Vector2.new(34, 12) else Vector2.new(15 + i * 8, 20)
		water.Squash = NumberSequence.new(if wide then -0.25 elseif drifting then 0.2 else 0)
		water.Rotation = NumberRange.new(-35, 35)
		water.Rate = (if touch then 3 else 6) + math.clamp(rank - 4, 0, 3)
		water.Lifetime = NumberRange.new(0.22, 0.42)
		water.Speed = if drifting then NumberRange.new(0.4, 1.1) else NumberRange.new(0.7, 1.8)
		water.Acceleration = Vector3.new(0, -workspace.Gravity * 0.12, 0)
		water.Size = NumberSequence.new(0.10, 0.025)
		water.Transparency = NumberSequence.new(0.25, 1)
		water.LightEmission = 0.15
		water.Parent = attachment
		table.insert(emitters, water)
	end
	return emitters
end

local revealGui: ScreenGui? = nil
local revealTween: Tween? = nil

function FishingVfx.Reveal(name: string, rarity: string, rank: number, mutations: { string }?, weight: number?, value: number?)
	local player = Players.LocalPlayer
	local playerGui = player:FindFirstChildOfClass("PlayerGui")
	if not playerGui then
		return
	end
	if revealTween then
		revealTween:Cancel()
	end
	if revealGui then
		revealGui:Destroy()
	end
	local gui = Instance.new("ScreenGui")
	gui.Name = "FishCatchReveal"
	gui.ResetOnSpawn = true
	gui.DisplayOrder = 15
	gui.Parent = playerGui
	revealGui = gui
	local hasMutations = mutations ~= nil and #mutations > 0
	local panel = Instance.new("CanvasGroup")
	panel.AnchorPoint = Vector2.new(0.5, 0)
	panel.Position = UDim2.fromScale(0.5, 0.16)
	panel.Size = UDim2.new(0.78, 0, 0, if hasMutations then 88 else 68)
	panel.Parent = gui
	local sizeLimit = Instance.new("UISizeConstraint")
	sizeLimit.MaxSize = Vector2.new(390, 88)
	sizeLimit.Parent = panel
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 14)
	corner.Parent = panel
	NauticalUi.Surface(panel, true)
	NauticalUi.Icon(panel, "Fish", UDim2.new(0, 9, 0.5, -20), 40)
	local displayRarity = string.gsub(rarity, "(%l)(%u)", "%1 %2")
	local function textLine(text: string, y: number, height: number, font: Enum.Font, size: number, color: Color3)
		local label = Instance.new("TextLabel")
		label.BackgroundTransparency = 1
		label.Position = UDim2.fromOffset(55, y)
		label.Size = UDim2.new(1, -66, 0, height)
		label.Font = font
		label.TextSize = size
		label.TextColor3 = color
		label.TextXAlignment = Enum.TextXAlignment.Left
		label.TextTruncate = Enum.TextTruncate.AtEnd
		label.Text = text
		label.Parent = panel
	end
	local titleColor = if rank >= 5 or hasMutations then NauticalUi.Colors.LightBrass else NauticalUi.Colors.Cream
	textLine(displayRarity .. " · " .. name, 7, 27, Enum.Font.Garamond, 20, titleColor)
	local details = if weight and value then string.format("%.2f kg · Est. %d coins", weight, math.round(value))
		elseif weight then string.format("%.2f kg", weight) else "Catch recorded"
	textLine(details, 34, 22, Enum.Font.GothamMedium, 13, NauticalUi.Colors.Cream)
	if hasMutations and mutations then
		local mutationColor = MutationVfx.Color(mutations[1]) or NauticalUi.Colors.Sea
		textLine(table.concat(mutations, " · "), 56, 23, Enum.Font.GothamMedium, 12,
			mutationColor:Lerp(NauticalUi.Colors.Cream, 0.65))
	end
	if Motion.IsReduced() then
		task.delay(if rank >= 4 or hasMutations then 2.0 else 1.4, function()
			gui:Destroy()
			if revealGui == gui then revealGui = nil end
		end)
		return
	end
	local scale = Instance.new("UIScale")
	scale.Scale = 0.88
	scale.Parent = panel
	TweenService:Create(scale, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	local glintCount = if rank >= 6 then 6 elseif rank >= 4 or hasMutations then 3 else 0
	for i = 1, glintCount do
		local side = if i % 2 == 0 then 1 else -1
		local row = math.floor((i - 1) / 2)
		local glint = Instance.new("Frame")
		glint.Name = "RevealGlint"
		glint.BorderSizePixel = 0
		glint.AnchorPoint = Vector2.new(0.5, 0.5)
		glint.Size = UDim2.fromOffset(5 + row, 5 + row)
		glint.Position = UDim2.new(if side > 0 then 1 else 0, 0, 0.25 + row * 0.25, 0)
		glint.Rotation = 45
		glint.BackgroundColor3 = NauticalUi.Colors.LightBrass
		glint.Parent = panel
		TweenService:Create(glint, TweenInfo.new(0.65, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Position = UDim2.new(if side > 0 then 1 else 0, side * (16 + row * 7), 0.25 + row * 0.25, -12),
			BackgroundTransparency = 1,
		}):Play()
	end
	task.delay(if rank >= 4 or hasMutations then 1.5 else 0.9, function()
		if revealGui ~= gui or not gui.Parent then
			return
		end
		revealTween = TweenService:Create(panel, TweenInfo.new(0.25), { GroupTransparency = 1 })
		revealTween.Completed:Once(function()
			gui:Destroy()
			if revealGui == gui then
				revealGui = nil
			end
		end)
		revealTween:Play()
	end)
end

function FishingVfx.Impact(parent: Instance, position: Vector3, radius: number)
	local touch = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
	if activeImpacts >= (if touch then 4 else 8) then
		return
	end
	activeImpacts += 1
	local anchor = Instance.new("Part")
	anchor.Name = "FishingImpactSpray"
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanTouch = false
	anchor.CanQuery = false
	anchor.CastShadow = false
	anchor.Transparency = 1
	anchor.Size = Vector3.new(radius, 0.05, radius)
	anchor.Position = position + Vector3.new(0, 0.08, 0)
	anchor.Parent = parent

	local spray = Instance.new("ParticleEmitter")
	spray.Name = "ImpactSpray"
	spray.Enabled = false
	spray.Shape = Enum.ParticleEmitterShape.Disc
	spray.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface
	spray.EmissionDirection = Enum.NormalId.Top
	spray.SpreadAngle = Vector2.new(48, 48)
	spray.Speed = NumberRange.new(6, 10)
	spray.Acceleration = Vector3.new(0, -workspace.Gravity * 0.35, 0)
	spray.Lifetime = NumberRange.new(0.22, 0.42)
	spray.Color = ColorSequence.new(Color3.fromRGB(230, 250, 255))
	spray.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.28),
		NumberSequenceKeypoint.new(0.5, 0.19),
		NumberSequenceKeypoint.new(1, 0.02),
	})
	spray.Transparency = NumberSequence.new(0.05, 1)
	spray.LightInfluence = 0.7
	spray.Parent = anchor
	spray:Emit(math.clamp(math.round(radius * 4), 8, 24))
	Debris:AddItem(anchor, 0.6)

	-- A few solid droplets keep the impact readable against bright water.
	local drops: { { part: Part, origin: Vector3, velocity: Vector3, life: number, size: Vector3 } } = {}
	local count = if touch then 4 else 8
	for i = 1, count do
		-- Stagger the launch angles and speeds so the crown breaks up naturally.
		local variation = (math.sin(i * 2.37) + 1) * 0.5
		local angle = (i - 1) * math.pi * 2 / count + 0.2 + variation * 0.16
		local direction = Vector3.new(math.cos(angle), 0, math.sin(angle))
		local drop = Instance.new("Part")
		drop.Name = "ImpactDroplet"
		drop.Shape = Enum.PartType.Ball
		drop.Anchored = true
		drop.CanCollide = false
		drop.CanTouch = false
		drop.CanQuery = false
		drop.CastShadow = false
		drop.Material = Enum.Material.SmoothPlastic
		drop.Color = Color3.fromRGB(224, 248, 255)
		drop.Size = Vector3.new(0.11, 0.20 + variation * 0.12, 0.11)
		drop.Position = position + direction * radius * (0.3 + variation * 0.16) + Vector3.new(0, 0.15, 0)
		drop.Parent = anchor
		table.insert(drops, {
			part = drop, origin = drop.Position, size = drop.Size,
			velocity = direction * (3.5 + variation * 2.5) + Vector3.new(0, 7 + variation * 5, 0),
			life = 0.32 + variation * 0.18,
		})
	end
	local started = os.clock()
	local connection: RBXScriptConnection
	connection = RunService.Heartbeat:Connect(function()
		local t = os.clock() - started
		if t >= 0.5 or not anchor.Parent then
			connection:Disconnect()
			activeImpacts -= 1
			return
		end
		for _, drop in drops do
			local age = math.clamp(t / drop.life, 0, 1)
			drop.part.Position = drop.origin + drop.velocity * t - Vector3.yAxis * (22 * t * t)
			drop.part.Size = drop.size * (1 - age * 0.65)
			drop.part.Transparency = math.clamp((age - 0.4) / 0.6, 0, 1)
		end
	end)
end

return FishingVfx
