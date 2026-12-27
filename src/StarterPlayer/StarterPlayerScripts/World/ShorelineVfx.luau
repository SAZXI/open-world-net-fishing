--!strict
-- A thin, clear sheet of water runs up the beach and drains back to sea.
-- Ground samples are cached while the camera stays near the same shore.
local AssetService = game:GetService("AssetService")
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local WaveMath = require(Shared:WaitForChild("OceanWaveMath"))
local ZoneMapConfig = require(Shared:WaitForChild("ZoneMapConfig"))
local Waves = require(script.Parent:WaitForChild("OceanWaveVisualController"))
local Environment = require(script.Parent:WaitForChild("WorldEnvironmentController"))

local ShorelineVfx = {}
local COLUMNS, ROWS = 9, 9
local HALF_WIDTH = 6.5
local BACK, FRONT = -3, 14
local UPDATE_INTERVAL = 1 / 20
local SCAN_INTERVAL = 2
local initialized = false
local connection: RBXScriptConnection? = nil
local folder: Folder? = nil

type Ground = { height: number, normal: Vector3 }
type Candidate = { key: string, origin: Vector3, uphill: Vector3, tangent: Vector3, distance: number, seed: number }
type Patch = {
	mesh: EditableMesh,
	part: MeshPart,
	vertices: { number },
	normals: { number },
	key: string?,
	shore: Candidate?,
	ground: { Ground },
}
local activePatches: { Patch } = {}
local generation = 0

local function smooth(t: number): number
	local u = math.clamp(t, 0, 1)
	return u * u * (3 - 2 * u)
end

local function isGround(instance: Instance): boolean
	if instance == workspace.Terrain then return true end
	local current: Instance? = instance
	while current and current ~= workspace do
		if current.Name == "Terrain" or current.Name == "GroundFacet" then return true end
		current = current.Parent
	end
	return false
end

local function groundAt(x: number, z: number, params: RaycastParams): Ground?
	local hit = workspace:Raycast(Vector3.new(x, 6, z), Vector3.new(0, -18, 0), params)
	if not hit or not isGround(hit.Instance) or hit.Normal.Y < 0.75 then return nil end
	return { height = hit.Position.Y, normal = hit.Normal }
end

local function makePatch(parent: Folder): Patch?
	local mesh: EditableMesh? = nil
	local part: MeshPart? = nil
	local vertices, normals = {}, {}
	local ok, err = pcall(function()
		mesh = AssetService:CreateEditableMesh()
		assert(mesh, "EditableMesh unavailable")
		local em = mesh :: EditableMesh
		local colors = {}
		for i = 0, COLUMNS - 1 do
			local u = i / (COLUMNS - 1)
			local along = (u * 2 - 1) * HALF_WIDTH
			for j = 0, ROWS - 1 do
				local v = j / (ROWS - 1)
				local cross = BACK + (FRONT - BACK) * v
				local idx = i * ROWS + j + 1
				vertices[idx] = em:AddVertex(Vector3.new(along, cross * 0.12, cross))
				normals[idx] = em:AddNormal(Vector3.yAxis)
				local edge = smooth(u / 0.25) * smooth((1 - u) / 0.25)
					* smooth(v / 0.24) * smooth((1 - v) / 0.30)
				colors[idx] = em:AddColor(Color3.new(1, 1, 1), edge)
			end
		end
		for i = 0, COLUMNS - 2 do
			for j = 0, ROWS - 2 do
				local a = i * ROWS + j + 1
				local b, c, d = a + ROWS, a + 1, a + ROWS + 1
				local f1 = em:AddTriangle(vertices[a], vertices[b], vertices[c])
				em:SetFaceNormals(f1, { normals[a], normals[b], normals[c] })
				em:SetFaceColors(f1, { colors[a], colors[b], colors[c] })
				local f2 = em:AddTriangle(vertices[b], vertices[d], vertices[c])
				em:SetFaceNormals(f2, { normals[b], normals[d], normals[c] })
				em:SetFaceColors(f2, { colors[b], colors[d], colors[c] })
			end
		end
		part = AssetService:CreateMeshPartAsync(Content.fromObject(em))
		local p = part :: MeshPart
		p.Name = "BeachSwash"
		p.Material = Enum.Material.SmoothPlastic
		p.Anchored = true
		p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = false, false, false, false
		p.DoubleSided = true
		p.Transparency = 0.62
		if p.MeshSize.Magnitude > 0 then p.Size = p.MeshSize end
		p.Parent = parent
	end)
	if not ok or not mesh or not part then
		if part then part:Destroy() end
		if mesh then mesh:Destroy() end
		warn("[ShorelineVfx] Swash mesh unavailable: " .. tostring(err))
		return nil
	end
	return { mesh = mesh :: EditableMesh, part = part :: MeshPart,
		vertices = vertices, normals = normals, key = nil, shore = nil, ground = {} }
end

local function samplePatch(shore: Candidate, params: RaycastParams): { Ground }?
	local samples: { Ground } = {}
	for i = 0, COLUMNS - 1 do
		local along = (i / (COLUMNS - 1) * 2 - 1) * HALF_WIDTH
		for j = 0, ROWS - 1 do
			local cross = BACK + (FRONT - BACK) * j / (ROWS - 1)
			local p = shore.origin + shore.tangent * along + shore.uphill * cross
			local ground = groundAt(p.X, p.Z, params)
			if not ground or ground.height > 5 or ground.height < -3 then return nil end
			samples[i * ROWS + j + 1] = ground
		end
	end
	return samples
end

function ShorelineVfx.Init()
	if initialized then return end
	initialized = true
	generation += 1
	local currentGeneration = generation
	task.spawn(function()
		local root = Instance.new("Folder")
		root.Name = "LocalBeachSwash"
		root.Parent = workspace
		folder = root
		local patches: { Patch } = activePatches
		local mobile = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
		for _ = 1, if mobile then 3 else 6 do
			if currentGeneration ~= generation then return end
			local patch = makePatch(root)
			if not patch then break end
			if currentGeneration ~= generation then
				patch.part:Destroy(); patch.mesh:Destroy(); return
			end
			table.insert(patches, patch)
		end
		if #patches == 0 then root:Destroy(); folder = nil; return end
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.IgnoreWater = true
		local lastScan, lastX, lastZ = -math.huge, math.huge, math.huge
		local elapsed = 0
		connection = RunService.Heartbeat:Connect(function(dt)
			elapsed += dt
			if elapsed < UPDATE_INTERVAL then return end
			elapsed %= UPDATE_INTERVAL
			local cam = workspace.CurrentCamera
			if not cam or cam.CFrame.Position.Y < -2 or cam.CFrame.Position.Y > 50 then
				for _, patch in patches do patch.part.Transparency = 1 end
				return
			end
			local pos = cam.CFrame.Position
			local gx, gz = math.floor(pos.X / 8), math.floor(pos.Z / 8)
			local now = workspace:GetServerTimeNow()
			if gx ~= lastX or gz ~= lastZ or now - lastScan > SCAN_INTERVAL then
				lastX, lastZ, lastScan = gx, gz, now
				local exclude: { Instance } = { root }
				local character = Players.LocalPlayer.Character
				if character then table.insert(exclude, character) end
				for _, water in CollectionService:GetTagged("Water") do table.insert(exclude, water) end
				params.FilterDescendantsInstances = exclude
				local candidates: { Candidate } = {}
				for x = -4, 4 do
					for z = -4, 4 do
						local wx, wz = (gx + x + 0.5) * 8, (gz + z + 0.5) * 8
						local ground = groundAt(wx, wz, params)
						if ground and math.abs(ground.height) < 1.1 then
							local normal = ground.normal
							local gradient = Vector3.new(-normal.X / normal.Y, 0, -normal.Z / normal.Y)
							local slope = gradient.Magnitude
							if slope > 0.025 and slope < 0.45 and math.abs(ground.height / slope) < 8 then
								local uphill = gradient.Unit
								local origin = Vector3.new(wx, 0, wz) - uphill * (ground.height / slope)
								local at = groundAt(origin.X, origin.Z, params)
								if at and math.abs(at.height) < 0.25 then
									local key = tostring(gx + x) .. ":" .. tostring(gz + z)
									table.insert(candidates, { key = key, origin = origin, uphill = uphill,
										tangent = Vector3.new(-uphill.Z, 0, uphill.X),
										distance = (origin - Vector3.new(pos.X, 0, pos.Z)).Magnitude,
										seed = (math.sin(wx * 12.9898 + wz * 78.233) * 43758.5453) % 1 })
								end
							end
						end
					end
				end
				table.sort(candidates, function(a, b) return a.distance < b.distance end)
				local selected: { Candidate } = {}
				for _, c in candidates do
					local separated = true
					for _, s in selected do
						if (s.origin - c.origin).Magnitude < 13 then separated = false; break end
					end
					if separated then table.insert(selected, c) end
					if #selected == #patches then break end
				end
				for i, patch in patches do
					local c = selected[i]
					if not c then
						patch.key, patch.shore = nil, nil
					elseif patch.key ~= c.key then
						local samples = samplePatch(c, params)
						patch.key = c.key
						patch.shore = if samples then c else nil
						patch.ground = samples or {}
					end
				end
			end
			local wave = Waves.GetLiveWaveParams()
			local env = Environment.GetOceanSnapshot()
			for _, patch in patches do
				local shore = patch.shore
				if not shore then patch.part.Transparency = 1; continue end
				local distance = (shore.origin - Vector3.new(pos.X, 0, pos.Z)).Magnitude
				local visibility = 1 - smooth((distance - 28) / 14)
				if visibility <= 0 then patch.part.Transparency = 1; continue end
				-- A quicker uprush followed by a longer, smooth drainage.
				local phase = (now / 6.5 + shore.seed) % 1
				local runup = if phase < 0.34 then smooth(phase / 0.34)
					else 1 - smooth((phase - 0.34) / 0.66)
				local reach = 0.5 + (if env.weather == "Squall" then 13.2 else 11.5) * runup
				local water = WaveMath.SampleHeight(shore.origin.X, shore.origin.Z, now, wave.amplitude,
					WaveMath.GetSpatialScale(shore.origin.X, shore.origin.Z))
					+ WaveMath.GetCoveDepression(shore.origin.X, shore.origin.Z)
				patch.part.CFrame = CFrame.new(shore.origin)
				local zone = ZoneMapConfig.GetDepthProfileAtPosition(shore.origin.X, shore.origin.Z)
				patch.part.Color = zone.SurfaceTint:Lerp(env.tideWaterTint, 0.30):Lerp(Color3.new(0, 0, 0), 0.07)
				patch.part.Transparency = 1 - 0.52 * visibility * (0.65 + 0.35 * runup)
				for i = 0, COLUMNS - 1 do
					local u = i / (COLUMNS - 1)
					local along = (u * 2 - 1) * HALF_WIDTH
					local front = reach * (0.82 + 0.18 * math.cos(u * math.pi * 2 + shore.seed * 6))
					for j = 0, ROWS - 1 do
						local idx = i * ROWS + j + 1
						local cross = BACK + (front - BACK) * j / (ROWS - 1)
						local sample = math.clamp((cross - BACK) / (FRONT - BACK) * (ROWS - 1), 0, ROWS - 1)
						local lo = math.min(math.floor(sample), ROWS - 2)
						local f = sample - lo
						local a = patch.ground[i * ROWS + lo + 1]
						local b = patch.ground[i * ROWS + lo + 2]
						local groundY = a.height + (b.height - a.height) * f
						local groundNormal = a.normal:Lerp(b.normal, f).Unit
						local offset = shore.tangent * along + shore.uphill * cross
						local y = math.max(water, groundY) + 0.035
						patch.mesh:SetPosition(patch.vertices[idx], Vector3.new(offset.X, y, offset.Z))
						local landBlend = smooth((groundY - water + 0.06) / 0.16)
						patch.mesh:SetNormal(patch.normals[idx], Vector3.yAxis:Lerp(groundNormal, landBlend).Unit)
					end
				end
			end
		end)
	end)
end

function ShorelineVfx.Destroy()
	initialized = false
	generation += 1
	if connection then connection:Disconnect(); connection = nil end
	for _, patch in activePatches do
		patch.part:Destroy()
		patch.mesh:Destroy()
	end
	table.clear(activePatches)
	if folder then
		for _, child in folder:GetChildren() do child:Destroy() end
		folder:Destroy()
		folder = nil
	end
end

return ShorelineVfx
