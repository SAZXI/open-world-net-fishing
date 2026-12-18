--!strict
-- Client water effects follow replicated hulls. All positions are cosmetic.
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BoatConfig = require(Shared:WaitForChild("BoatConfig"))
local OceanWaveMath = require(Shared:WaitForChild("OceanWaveMath"))
local OceanWaves = require(script.Parent.Parent:WaitForChild("World"):WaitForChild("OceanWaveVisualController"))

type Node = { part: Part, left: Attachment, right: Attachment, center: Attachment, flecks: { Part } }
type Sample = { frame: CFrame, speed: number, turn: number, time: number }
type BoatEffect = {
	model: Model, hull: BasePart, spec: BoatConfig.BoatSpec, folder: Folder,
	nodes: { Node }, beams: { { Beam } }, spray: { ParticleEmitter },
	history: { Sample }, lastMoving: number, lastDock: number, rings: { { part: Part, start: number } },
	reflections: { Part },
	waterline: { Part },
	reverseSpray: { ParticleEmitter },
}

local BoatWaterVfx = {}
local effects: { [Model]: BoatEffect } = {}
local NODE_COUNT = 8
local STEP = 0.14
local FOAM = Color3.fromRGB(213, 244, 249)
local GOLD = Color3.fromRGB(255, 205, 123)
local initialized = false

local function invisiblePart(parent: Instance, name: string): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = Vector3.new(0.1, 0.1, 0.1)
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.Transparency = 1
	part.Parent = parent
	return part
end

local function attachment(part: BasePart, name: string): Attachment
	local a = Instance.new("Attachment")
	a.Name = name
	a.Parent = part
	return a
end

local function makeBeam(parent: Instance, a: Attachment, b: Attachment): Beam
	local beam = Instance.new("Beam")
	beam.Name = "WakeFoam"
	beam.Attachment0 = a
	beam.Attachment1 = b
	beam.FaceCamera = false
	beam.Color = ColorSequence.new(FOAM)
	beam.LightInfluence = 0.8
	beam.Segments = 1
	beam.Enabled = false
	beam.Parent = parent
	return beam
end

local function makeSpray(hull: BasePart, spec: BoatConfig.BoatSpec, side: number, reverse: boolean?): ParticleEmitter
	local a = Instance.new("Attachment")
	a.Name = "BowSpray"
	local endSign = if reverse then 1 else -1
	local pos = Vector3.new(side * spec.HullWidth * 0.34, -spec.FloatHeight, endSign * spec.HullLength * 0.48)
	local dir = Vector3.new(side * 0.75, 0.65, -endSign * 0.55).Unit
	a.CFrame = CFrame.lookAt(pos, pos + dir)
	a.Parent = hull
	local p = Instance.new("ParticleEmitter")
	p.Name = "BowSprayParticles"
	p.EmissionDirection = Enum.NormalId.Front
	p.Color = ColorSequence.new(FOAM)
	p.Rate = 0
	p.Enabled = false
	p.Lifetime = NumberRange.new(0.3, 0.55)
	p.Speed = NumberRange.new(5, 9)
	p.SpreadAngle = Vector2.new(24, 24)
	p.Acceleration = Vector3.new(0, -65, 0)
	p.VelocityInheritance = 0.25
	p.Size = NumberSequence.new(0.24, 0.04)
	p.Transparency = NumberSequence.new(0.05, 1)
	p.LightInfluence = 0.75
	p.Parent = a
	return p
end

local function surfaceY(x: number, z: number, time: number, amplitude: number): number
	return 0.12 + OceanWaveMath.SampleHeight(x, z, time, amplitude, OceanWaveMath.GetSpatialScale(x, z))
		+ OceanWaveMath.GetCoveDepression(x, z)
end

local function createEffect(model: Model): BoatEffect?
	local hull = model.PrimaryPart
	local id = model:GetAttribute("BoatId")
	local spec = BoatConfig.Get(if typeof(id) == "string" then id else nil)
	if not hull or not spec then return nil end
	local folder = Instance.new("Folder")
	folder.Name = "BoatWater_" .. model.Name
	folder.Parent = workspace:FindFirstChild("LocalBoatWaterVfx") or workspace
	local nodes: { Node } = {}
	for i = 1, NODE_COUNT do
		local part = invisiblePart(folder, "WakeSample")
		local flecks: { Part } = {}
		for j = 1, 3 do
			local fleck = invisiblePart(folder, "FoamFleck")
			fleck.Shape = Enum.PartType.Ball
			fleck.Color = FOAM
			fleck.Material = Enum.Material.SmoothPlastic
			table.insert(flecks, fleck)
		end
		table.insert(nodes, { part = part, left = attachment(part, "Left"), right = attachment(part, "Right"), center = attachment(part, "Center"), flecks = flecks })
	end
	local beams: { { Beam } } = {}
	for i = 1, NODE_COUNT - 1 do
		table.insert(beams, {
			makeBeam(folder, nodes[i].left, nodes[i + 1].left),
			makeBeam(folder, nodes[i].right, nodes[i + 1].right),
			makeBeam(folder, nodes[i].center, nodes[i + 1].center),
		})
	end
	local reflections: { Part } = {}
	local waterline: { Part } = {}
	for i = 1, 6 do
		local part = invisiblePart(folder, "HullWaterline")
		part.Color = FOAM
		part.Material = Enum.Material.SmoothPlastic
		table.insert(waterline, part)
	end
	if spec.Id == "LanternGalleon" then
		for i = 1, 6 do
			local part = invisiblePart(folder, "LanternReflection")
			part.Shape = Enum.PartType.Cylinder
			part.Material = Enum.Material.Neon
			part.Color = GOLD
			table.insert(reflections, part)
		end
	end
	return {
		model = model, hull = hull, spec = spec, folder = folder, nodes = nodes, beams = beams,
		spray = { makeSpray(hull, spec, -1), makeSpray(hull, spec, 1) },
		reverseSpray = { makeSpray(hull, spec, -1, true), makeSpray(hull, spec, 1, true) },
		waterline = waterline,
		history = {}, lastMoving = -100, lastDock = -100, rings = {}, reflections = reflections,
	}
end

local function dockNearby(position: Vector3): boolean
	for _, id in { "SunnyIsland", "LanternHarbor" } do
		local dock = BoatConfig.GetFastTravelDock(id)
		if dock and (Vector2.new(position.X, position.Z) - Vector2.new(dock.ArrivalFallbackPos.X, dock.ArrivalFallbackPos.Z)).Magnitude < 65 then
			return true
		end
	end
	return false
end

local function dockRipple(e: BoatEffect, position: Vector3, now: number)
	-- One ring per arrival, made of short flat segments.
	local holder = invisiblePart(e.folder, "DockRipple")
	holder:SetAttribute("RippleCenter", Vector3.new(position.X, 0, position.Z))
	for i = 0, 11 do
		local part = Instance.new("Part")
		part.Name = "RippleSegment"
		part.Anchored = true
		part.CanCollide = false
		part.CanTouch = false
		part.CanQuery = false
		part.CastShadow = false
		part.Color = FOAM
		part.Material = Enum.Material.SmoothPlastic
		part.Parent = holder
	end
	table.insert(e.rings, { part = holder, start = now })
	e.lastDock = now
end

local function updateRings(e: BoatEffect, now: number, waveTime: number, amplitude: number)
	for i = #e.rings, 1, -1 do
		local ring = e.rings[i]
		local u = (now - ring.start) / 1.5
		if u >= 1 then
			ring.part:Destroy()
			table.remove(e.rings, i)
			continue
		end
		local center = ring.part:GetAttribute("RippleCenter") :: Vector3
		local radius = 2 + (1 - (1 - u) ^ 2) * e.spec.HullWidth
		for j, child in ring.part:GetChildren() do
			if child:IsA("BasePart") then
				local angle = (j - 1) * math.pi * 2 / 12
				local x, z = center.X + math.cos(angle) * radius, center.Z + math.sin(angle) * radius
				local p = Vector3.new(x, surfaceY(x, z, waveTime, amplitude), z)
				local tangent = Vector3.new(-math.sin(angle), 0, math.cos(angle))
				child.Size = Vector3.new(2 * radius * math.sin(math.pi / 12) * 1.03, 0.035, 0.10)
				child.CFrame = CFrame.lookAt(p, p + tangent) * CFrame.Angles(0, math.pi / 2, 0)
				child.Transparency = 0.42 + 0.58 * u
			end
		end
	end
end

local function update(e: BoatEffect, now: number, waveTime: number, amplitude: number)
	local hull = e.hull
	local velocity = hull.AssemblyLinearVelocity
	local forward = hull.CFrame.LookVector
	local signedSpeed = velocity.X * forward.X + velocity.Z * forward.Z
	local speed = math.abs(signedSpeed)
	local strength = math.clamp((speed - 1.5) / 25, 0, 1)
	local turn = math.clamp(hull.AssemblyAngularVelocity.Y, -2.8, 2.8)
	local camera = workspace.CurrentCamera
	local distance = if camera then (camera.CFrame.Position - hull.Position).Magnitude else math.huge
	local visible = distance < 160
	local touch = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
	local detail = if touch then 0.55 else 1

	for _, emitter in e.spray do
		emitter.Enabled = visible and signedSpeed > 3
		emitter.Rate = 28 * strength * detail
		emitter.Speed = NumberRange.new(5 + strength * 3, 8 + strength * 5)
	end
	for _, emitter in e.reverseSpray do
		emitter.Enabled = visible and signedSpeed < -3
		emitter.Rate = 22 * strength * detail
		emitter.Speed = NumberRange.new(4 + strength * 2, 7 + strength * 4)
	end

	-- Broken foam hugs each side of the hull and follows the rendered surface.
	local flatForward = Vector3.new(forward.X, 0, forward.Z)
	if visible and strength > 0 and flatForward.Magnitude > 0.001 then
		flatForward = flatForward.Unit
		local right = flatForward:Cross(Vector3.yAxis)
		for i, part in e.waterline do
			local side = if i <= 3 then -1 else 1
			local band = (i - 1) % 3
			local along = e.spec.HullLength * (0.40 - band * 0.30)
			local offset = right * side * e.spec.HullWidth * (0.36 + band * 0.055)
			local pos = hull.Position + flatForward * along + offset
			local y = surfaceY(pos.X, pos.Z, waveTime, amplitude)
			local direction = (flatForward + right * side * (0.15 + math.abs(turn) * 0.08)).Unit
			part.Size = Vector3.new(0.12 + strength * 0.15, 0.035, e.spec.HullLength * (0.20 - band * 0.02))
			part.CFrame = CFrame.lookAt(Vector3.new(pos.X, y, pos.Z), Vector3.new(pos.X, y, pos.Z) + direction)
			part.Transparency = math.clamp(0.83 - strength * 0.38 + band * 0.045, 0, 1)
		end
	else
		for _, part in e.waterline do part.Transparency = 1 end
	end

	if speed > 3 then e.lastMoving = now end
	if visible and dockNearby(hull.Position) and speed < 2
		and (e.lastDock < 0 or (e.lastMoving > e.lastDock and now - e.lastMoving < 5))
		and now - e.lastDock > 3 then
		dockRipple(e, hull.Position - forward * e.spec.HullLength * 0.5, now)
	end
	updateRings(e, now, waveTime, amplitude)

	if visible and strength > 0 then
		local flat = Vector3.new(forward.X, 0, forward.Z)
		if flat.Magnitude > 0.001 then
			flat = flat.Unit
			local right = flat:Cross(Vector3.yAxis)
			local travel = if signedSpeed >= 0 then flat else -flat
			local stern = hull.Position - travel * (e.spec.HullLength * 0.48)
			local frame = CFrame.fromMatrix(Vector3.new(stern.X, 0, stern.Z), right, Vector3.yAxis)
			if e.history[1] and (e.history[1].frame.Position - frame.Position).Magnitude > 30 then
				table.clear(e.history)
			end
			table.insert(e.history, 1, { frame = frame, speed = strength, turn = turn, time = now })
			if #e.history > NODE_COUNT then table.remove(e.history) end
		end
	elseif not visible then
		table.clear(e.history)
	end
	for i = #e.history, 1, -1 do
		if now - e.history[i].time > STEP * NODE_COUNT then
			table.remove(e.history, i)
		end
	end

	for i, node in e.nodes do
		local sample = e.history[i]
		if sample then
			local age = math.clamp((now - sample.time) / (STEP * NODE_COUNT), 0, 1)
			local spread = e.spec.HullWidth * (0.32 + age * (0.55 + math.abs(sample.turn) * 0.10))
			local pos = sample.frame.Position
			local y = surfaceY(pos.X, pos.Z, waveTime, amplitude)
			node.part.CFrame = sample.frame + Vector3.new(0, y, 0)
			node.left.Position = Vector3.new(-spread, 0, 0)
			node.right.Position = Vector3.new(spread, 0, 0)
			node.center.Position = Vector3.zero
			for j, fleck in node.flecks do
				if distance > 110 or (touch and j > 2) then
					fleck.Transparency = 1
					continue
				end
				local phase = sample.time * 47.13 + j * 3.71
				local offset = sample.frame:PointToWorldSpace(Vector3.new(math.sin(phase) * spread * 1.25, 0, math.cos(phase * 1.7) * 0.8))
				local height = surfaceY(offset.X, offset.Z, waveTime, amplitude)
				fleck.Size = Vector3.new((0.32 + 0.36 * sample.speed) * (1 - age * 0.4), 0.045, 0.75 + 0.75 * sample.speed)
				fleck.CFrame = CFrame.new(offset.X, height + 0.025, offset.Z) * sample.frame.Rotation * CFrame.Angles(0, math.sin(phase) * 0.5, 0)
				fleck.Transparency = math.clamp(0.12 + age * 0.76 + (1 - sample.speed) * 0.15, 0, 1)
			end
		else
			for _, fleck in node.flecks do fleck.Transparency = 1 end
		end
	end
	for i, group in e.beams do
		local sample = e.history[i]
		local enabled = visible and e.history[i + 1] ~= nil and sample ~= nil
		for side, beam in group do
			beam.Enabled = enabled
			if enabled and sample then
				local age = math.clamp((now - sample.time) / (STEP * NODE_COUNT), 0, 1)
				local width = (if side == 3 then 0.65 else 0.34) * (0.6 + sample.speed) * (1 + age)
				beam.Width0 = width
				beam.Width1 = width * 1.12
				local alpha = math.clamp(0.58 + age * 0.39 + (1 - sample.speed) * 0.10 + (if side == 3 then 0.08 else 0), 0, 0.99)
				beam.Transparency = NumberSequence.new(alpha, math.min(1, alpha + 0.09))
			end
		end
	end

	local night = Lighting.ClockTime < 6 or Lighting.ClockTime > 17.5
	for i, part in e.reflections do
		if visible and night then
			local side = if i <= 3 then -1 else 1
			local band = (i - 1) % 3
			local localPos = Vector3.new(side * e.spec.HullWidth * 0.36, 0, -e.spec.HullLength * 0.5 - 0.2 - band * 0.8)
			local pos = hull.CFrame:PointToWorldSpace(localPos)
			local y = surfaceY(pos.X, pos.Z, waveTime, amplitude)
			part.Size = Vector3.new(0.025, 0.45 + band * 0.14, 1.0 - band * 0.15)
			part.CFrame = CFrame.new(pos.X, y + 0.025, pos.Z) * CFrame.Angles(0, math.atan2(forward.X, forward.Z), math.pi / 2)
			part.Transparency = 0.65 + band * 0.08 + 0.06 * math.sin(now * 2 + i)
		else
			part.Transparency = 1
		end
	end
end

function BoatWaterVfx.Init()
	if initialized then return end
	initialized = true
	local root = Instance.new("Folder")
	root.Name = "LocalBoatWaterVfx"
	root.Parent = workspace
	local elapsed = 0
	RunService.Heartbeat:Connect(function(dt)
		elapsed += dt
		if elapsed < STEP then return end
		elapsed = 0
		local boats = workspace:FindFirstChild("ActiveBoats")
		local now = os.clock()
		local waveTime = workspace:GetServerTimeNow()
		local amplitude = OceanWaves.GetLiveWaveParams().amplitude
		local camera = workspace.CurrentCamera
		local candidates: { { model: Model, distance: number } } = {}
		if boats and camera then
			for _, model in boats:GetChildren() do
				if model:IsA("Model") and model.PrimaryPart then
					local distance = (model.PrimaryPart.Position - camera.CFrame.Position).Magnitude
					if distance < 200 then
						table.insert(candidates, { model = model, distance = distance - (if effects[model] then 12 else 0) })
					end
				end
			end
		end
		table.sort(candidates, function(a, b) return a.distance < b.distance end)
		local limit = if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then 6 else 12
		local selected: { [Model]: boolean } = {}
		for i = 1, math.min(limit, #candidates) do selected[candidates[i].model] = true end
		for model, e in effects do
			if not selected[model] or not e.hull.Parent then
				e.folder:Destroy()
				for _, p in e.spray do
					if p.Parent then p.Parent:Destroy() end
				end
				for _, p in e.reverseSpray do
					if p.Parent then p.Parent:Destroy() end
				end
				effects[model] = nil
			else
				update(e, now, waveTime, amplitude)
			end
		end
		for _, candidate in candidates do
			local model = candidate.model
			if selected[model] and not effects[model] then
				local effect = createEffect(model)
				if effect then effects[model] = effect end
			end
		end
	end)
end

return BoatWaterVfx
