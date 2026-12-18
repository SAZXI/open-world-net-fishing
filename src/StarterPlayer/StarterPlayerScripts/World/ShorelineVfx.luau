--!strict
-- Broken foam strokes along nearby shores, sampled from existing geometry.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local WaveMath = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("OceanWaveMath"))
local Waves = require(script.Parent:WaitForChild("OceanWaveVisualController"))
local Environment = require(script.Parent:WaitForChild("WorldEnvironmentController"))

local ShorelineVfx = {}
local initialized = false
type Patch = { position: Vector3?, tangent: Vector3, seed: number, parts: { Part } }

local function hash(x: number, z: number): number
	return (math.sin(x * 127.1 + z * 311.7) * 43758.5453) % 1
end

function ShorelineVfx.Init()
	if initialized then return end
	initialized = true
	local root = Instance.new("Folder")
	root.Name = "LocalShoreFoam"
	root.Parent = workspace
	local patches: { Patch } = {}
	for _ = 1, 8 do
		local patch: Patch = { position = nil, tangent = Vector3.xAxis, seed = 0, parts = {} }
		for _ = 1, 4 do
			local p = Instance.new("Part")
			p.Name = "FoamStroke"
			p.Anchored = true
			p.CanCollide = false
			p.CanTouch = false
			p.CanQuery = false
			p.CastShadow = false
			p.Material = Enum.Material.SmoothPlastic
			p.Color = Color3.fromRGB(204, 235, 231)
			p.Transparency = 1
			p.Parent = root
			table.insert(patch.parts, p)
		end
		table.insert(patches, patch)
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local landParams = RaycastParams.new()
	landParams.FilterType = Enum.RaycastFilterType.Exclude
	local directions = { Vector3.xAxis, -Vector3.xAxis, Vector3.zAxis, -Vector3.zAxis }
	local elapsed, lastX, lastZ, lastScan = 0, math.huge, math.huge, -math.huge
	local function hide()
		for _, patch in patches do for _, p in patch.parts do p.Transparency = 1 end end
	end
	RunService.Heartbeat:Connect(function(dt)
		elapsed += dt
		if elapsed < 0.15 then return end
		elapsed = 0
		local camera = workspace.CurrentCamera
		if not camera or camera.CFrame.Position.Y < -1 or camera.CFrame.Position.Y > 65 then hide(); return end
		local pos = camera.CFrame.Position
		local gx, gz = math.floor(pos.X / 10), math.floor(pos.Z / 10)
		local now = workspace:GetServerTimeNow()
		if gx ~= lastX or gz ~= lastZ or now - lastScan > 4 then
			lastX, lastZ, lastScan = gx, gz, now
			local excluded: { Instance } = { root }
			local character = Players.LocalPlayer.Character
			if character then table.insert(excluded, character) end
			params.FilterDescendantsInstances = excluded
			local landExcluded = table.clone(excluded)
			for _, water in CollectionService:GetTagged("Water") do table.insert(landExcluded, water) end
			landParams.FilterDescendantsInstances = landExcluded
			local candidates: { { position: Vector3, tangent: Vector3, seed: number, distance: number } } = {}
			for x = -2, 2 do
				for z = -2, 2 do
					local seed = hash(gx + x, gz + z)
					local wx = (gx + x + 0.2 + seed * 0.6) * 10
					local wz = (gz + z + 0.8 - seed * 0.6) * 10
					local hit = workspace:Raycast(Vector3.new(wx, 35, wz), Vector3.new(0, -55, 0), params)
					local water = false
					if hit then
						local cur: Instance? = hit.Instance
						while cur and cur ~= workspace do
							if CollectionService:HasTag(cur, "Water") then water = true; break end
							cur = cur.Parent
						end
						if hit.Instance == workspace.Terrain and hit.Material == Enum.Material.Water then water = true end
					end
					if water and hit then
						for _, dir in directions do
							local land = workspace:Raycast(hit.Position + dir * 4 + Vector3.new(0, 4, 0), Vector3.new(0, -5, 0), landParams)
							if land and land.Material ~= Enum.Material.Water and land.Normal.Y > 0.5
								and land.Position.Y > hit.Position.Y - 0.35
								and (land.Instance == workspace.Terrain or (land.Instance:IsA("BasePart") and land.Instance.Anchored)) then
								table.insert(candidates, { position = hit.Position, tangent = Vector3.new(-dir.Z, 0, dir.X),
									seed = seed, distance = (hit.Position - pos).Magnitude })
								break
							end
						end
					end
				end
			end
			table.sort(candidates, function(a, b) return a.distance < b.distance end)
			for i, patch in patches do
				local c = candidates[i]
				patch.position = if c then c.position else nil
				if c then patch.tangent, patch.seed = c.tangent, c.seed end
			end
		end
		local wave = Waves.GetLiveWaveParams()
		local weather = Environment.GetOceanSnapshot().weather
		local touch = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
		for i, patch in patches do
			local base = patch.position
			if not base or ((touch or wave.tier == "Low") and i > 4) then
				for _, p in patch.parts do p.Transparency = 1 end
				continue
			end
			local age = (now * 0.22 + patch.seed) % 1
			local fade = math.sin(age * math.pi) * (if weather == "Squall" then 0.58 else 0.38)
			local function point(t: number): Vector3
				local x = base.X + patch.tangent.X * (t - 0.5) * (2 + age * 1.2)
				local z = base.Z + patch.tangent.Z * (t - 0.5) * (2 + age * 1.2)
				local y = WaveMath.SampleHeight(x, z, now, wave.amplitude, WaveMath.GetSpatialScale(x, z))
					+ WaveMath.GetCoveDepression(x, z) + 0.10
				local bend = math.sin(t * math.pi) * (0.18 + age * 0.2)
				return Vector3.new(x + patch.tangent.Z * bend, y, z - patch.tangent.X * bend)
			end
			for j, part in patch.parts do
				local a, b = point((j - 1) / 4), point((j - 0.12) / 4)
				part.CFrame = CFrame.lookAt((a + b) * 0.5, b)
				part.Size = Vector3.new(0.035 + 0.035 * math.sin(j / 5 * math.pi), 0.02, (b - a).Magnitude)
				part.Transparency = 1 - fade
			end
		end
	end)
end

return ShorelineVfx
