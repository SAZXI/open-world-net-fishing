--!strict
-- Local surface caustics and rising bubbles. Geometry is pooled and never affects physics.
local CollectionService = game:GetService("CollectionService")
local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Waves = require(script.Parent:WaitForChild("OceanWaveVisualController"))
local Environment = require(script.Parent:WaitForChild("WorldEnvironmentController"))

local UnderwaterDetailVfx = {}
local initialized = false
type Edge = { a: Vector3, b: Vector3, normal: Vector3, phase: number }
type Segment = { first: Part, second: Part }
type Bubble = { body: Part, glint: Part, seed: number }

local function cosmeticPart(parent: Instance, name: string): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Transparency = 1
	p.Size = Vector3.new(0.1, 0.1, 0.1)
	p.Parent = parent
	return p
end

local function hash(x: number, z: number): number
	return (math.sin(x * 127.1 + z * 311.7) * 43758.5453) % 1
end

-- Clip a cell to the half-plane closer to its site than to a neighboring site.
local function clipCell(poly: { Vector2 }, site: Vector2, neighbor: Vector2): { Vector2 }
	local normal = neighbor - site
	local midpoint = (site + neighbor) * 0.5
	local result: { Vector2 } = {}
	if #poly == 0 then return result end
	local previous = poly[#poly]
	local previousDistance = (previous - midpoint):Dot(normal)
	for _, point in poly do
		local distance = (point - midpoint):Dot(normal)
		if (distance <= 0) ~= (previousDistance <= 0) then
			table.insert(result, previous:Lerp(point, previousDistance / (previousDistance - distance)))
		end
		if distance <= 0 then table.insert(result, point) end
		previous, previousDistance = point, distance
	end
	return result
end

function UnderwaterDetailVfx.Init()
	if initialized then return end
	initialized = true
	local folder = Instance.new("Folder")
	folder.Name = "LocalUnderwaterDetails"
	folder.Parent = workspace
	local edges: { Edge } = {}
	local segments: { Segment } = {}
	local bubbles: { Bubble } = {}
	for i = 1, 24 do
		local body = cosmeticPart(folder, "Bubble")
		body.Shape = Enum.PartType.Ball
		body.Material = Enum.Material.SmoothPlastic
		body.Color = Color3.fromRGB(161, 224, 239)
		local glint = cosmeticPart(folder, "BubbleGlint")
		glint.Shape = Enum.PartType.Ball
		glint.Material = Enum.Material.Neon
		glint.Color = Color3.fromRGB(204, 246, 255)
		table.insert(bubbles, { body = body, glint = glint, seed = hash(i, 17) })
	end
	-- Pooled pairs bend each cell edge into a soft, irregular caustic.
	for _ = 1, 110 do
		local first = cosmeticPart(folder, "Caustic")
		local second = cosmeticPart(folder, "Caustic")
		for _, p in { first, second } do
			p.Material = Enum.Material.Neon
			p.Color = Color3.fromRGB(143, 235, 225)
		end
		table.insert(segments, { first = first, second = second })
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.RespectCanCollide = true
	local lastCenter = Vector3.new(math.huge, 0, math.huge)
	local lastScan = -math.huge
	local lastTier = ""
	local elapsed = 0
	local hidden = true
	local function hide()
		if hidden then return end
		hidden = true
		for _, s in segments do s.first.Transparency = 1; s.second.Transparency = 1 end
		for _, b in bubbles do b.body.Transparency = 1; b.glint.Transparency = 1 end
	end
	RunService.Heartbeat:Connect(function(dt)
		elapsed += dt
		if elapsed < 0.1 then return end
		elapsed = 0
		local cam = workspace.CurrentCamera
		if not cam then hide(); return end
		local pos = cam.CFrame.Position
		local time = workspace:GetServerTimeNow()
		local wave = Waves.GetLiveWaveParams()
		local surface = Waves.SampleSurfaceHeight(pos.X, pos.Z, time)
		local depth = surface - pos.Y
		if depth < 0.2 then hide(); lastScan = -math.huge; return end
		hidden = false

		local touch = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
		local tier = if touch and wave.tier == "High" then "Medium" else wave.tier
		local reducedMotion = GuiService.ReducedMotionEnabled
			or Players.LocalPlayer:GetAttribute("NauticalReducedMotion") == true
		local center = Vector3.new(math.floor(pos.X / 4) * 4, math.floor(pos.Y / 4) * 4, math.floor(pos.Z / 4) * 4)
		if (center - lastCenter).Magnitude > 0.1 or time - lastScan > 1.2 or tier ~= lastTier then
			lastCenter, lastScan, lastTier = center, time, tier
			local excluded: { Instance } = { folder, cam }
			local char = Players.LocalPlayer.Character
			if char then table.insert(excluded, char) end
			for _, water in CollectionService:GetTagged("Water") do table.insert(excluded, water) end
			params.FilterDescendantsInstances = excluded
			table.clear(edges)
			if depth > 1.5 and tier ~= "Low" then
				local sites: { [number]: { [number]: Vector2 } } = {}
				for x = -3, 3 do
					sites[x] = {}
					for z = -3, 3 do
						local gx, gz = center.X / 4 + x, center.Z / 4 + z
						sites[x][z] = Vector2.new(center.X + x * 4 + (hash(gx, gz) - 0.5) * 2.8,
							center.Z + z * 4 + (hash(gz + 31, gx - 19) - 0.5) * 2.8)
					end
				end
				local seen: { [string]: boolean } = {}
				local function key(v: Vector2): string
					return string.format("%d,%d", math.round(v.X * 100), math.round(v.Y * 100))
				end
				local hits: { [string]: RaycastResult | boolean } = {}
				local function floorAt(v: Vector2): RaycastResult?
					local k = key(v)
					local cached = hits[k]
					if cached ~= nil then return if typeof(cached) == "RaycastResult" then cached else nil end
					local hit = workspace:Raycast(Vector3.new(v.X, pos.Y + 1, v.Y), Vector3.new(0, -24, 0), params)
					hits[k] = hit or false
					return hit
				end
				for x = -2, 2 do
					for z = -2, 2 do
						local site = sites[x][z]
						local poly = { site + Vector2.new(-8, -8), site + Vector2.new(8, -8),
							site + Vector2.new(8, 8), site + Vector2.new(-8, 8) }
						for nx = x - 1, x + 1 do
							for nz = z - 1, z + 1 do
								if nx ~= x or nz ~= z then poly = clipCell(poly, site, sites[nx][nz]) end
							end
						end
						for j, a in poly do
							local b = poly[j % #poly + 1]
							local ka, kb = key(a), key(b)
							local edgeKey = if ka < kb then ka .. ":" .. kb else kb .. ":" .. ka
							if not seen[edgeKey] and (a - b).Magnitude > 0.3 and #edges < #segments then
								seen[edgeKey] = true
								local ha, hb = floorAt(a), floorAt(b)
								if ha and hb and ha.Normal.Y > 0.55 and hb.Normal.Y > 0.55
									and ha.Normal:Dot(hb.Normal) > 0.85 and math.abs(ha.Position.Y - hb.Position.Y) < 1.7
									and (ha.Instance == workspace.Terrain or (ha.Instance:IsA("BasePart") and ha.Instance.Anchored))
									and (hb.Instance == workspace.Terrain or (hb.Instance:IsA("BasePart") and hb.Instance.Anchored)) then
									local normal = (ha.Normal + hb.Normal).Unit
									table.insert(edges, { a = ha.Position + normal * 0.07, b = hb.Position + normal * 0.07,
										normal = normal, phase = hash(a.X, a.Y) * math.pi * 2 })
								end
							end
						end
					end
				end
			end
		end

		local env = Environment.GetOceanSnapshot()
		local daylight = Lighting.ClockTime >= 7 and Lighting.ClockTime <= 17.5
		local sun = if not daylight then 0.18
			elseif env.weather == "Clear" or env.weather == "Breezy" then 1.0
			elseif env.weather == "LightRain" then 0.65
			elseif env.weather == "Rain" then 0.22
			else 0.15
		if env.hasMist then sun *= 0.78 end
		local causticStrength = math.clamp((depth - 0.8) / 2, 0, 1)
			* math.clamp(1 - depth / 60, 0.18, 1) * sun
		if tier == "Low" then causticStrength *= 0.45 end
		for i, segment in segments do
			local e = edges[i]
			if not e or (tier == "Low" and i % 2 ~= 0) then
				segment.first.Transparency = 1; segment.second.Transparency = 1
				continue
			end
			local delta = e.b - e.a
			local side = delta:Cross(e.normal).Unit
			local wavePhase = if reducedMotion then e.phase else time * 0.9 + e.phase
			local shimmerPhase = if reducedMotion then e.phase else time * 1.2 + e.phase
			local middle = (e.a + e.b) * 0.5 + side * math.sin(wavePhase) * delta.Magnitude * 0.13
			local width = 0.018 + 0.018 * math.sin(wavePhase) ^ 2
			local transparency = 1 - causticStrength * (0.07 + 0.09 * math.sin(shimmerPhase) ^ 2)
			local function draw(part: Part, a: Vector3, b: Vector3)
				part.CFrame = CFrame.lookAt((a + b) * 0.5, b, e.normal)
				part.Size = Vector3.new(width, 0.018, (b - a).Magnitude * 1.03)
				part.Transparency = transparency
			end
			draw(segment.first, e.a, middle)
			draw(segment.second, middle, e.b)
		end
		local bubbleLimit = if tier == "High" then 24 elseif tier == "Medium" then 12 else 5
		-- Snap the spawn area to world coordinates so bubbles do not follow the camera.
		local origin = Vector3.new(math.floor(pos.X / 10) * 10, math.floor(pos.Y / 10) * 10, math.floor(pos.Z / 10) * 10)
		for i, b in bubbles do
			local seed = b.seed
			local age = (time * (0.09 + seed * 0.035) + seed) % 1
			local angle = i * 2.39996
			local radius = 2.5 + (i % 5) * 1.2
			local p = origin + Vector3.new(math.cos(angle) * radius + math.sin(time + i) * 0.2,
				-9 + age * 15, math.sin(angle) * radius)
			if i > bubbleLimit or p.Y > surface - 0.35 or (p - pos).Magnitude < 1.5 then
				b.body.Transparency = 1; b.glint.Transparency = 1
				continue
			end
			local size = (0.07 + seed * 0.13) * math.sin(age * math.pi) ^ 0.4
			b.body.Size = Vector3.one * math.max(0.02, size)
			b.body.CFrame = CFrame.new(p)
			b.body.Transparency = 0.57 + age * 0.27
			b.glint.Size = Vector3.one * math.max(0.02, size * 0.24)
			b.glint.CFrame = CFrame.new(p + Vector3.new(-size * 0.22, size * 0.25, size * 0.25))
			b.glint.Transparency = 0.35 + age * 0.5
		end
	end)
end

return UnderwaterDetailVfx
