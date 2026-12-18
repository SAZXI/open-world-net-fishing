--!strict
-- Small distance cues attached to existing landmarks. These never affect navigation.
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local Environment = require(script.Parent:WaitForChild("WorldEnvironmentController"))
local Waves = require(script.Parent:WaitForChild("OceanWaveVisualController"))

local DistantLandmarkVfx = {}
local initialized = false
type Landmark = { name: string, color: Color3, beacon: boolean }
type Cue = { source: Instance, anchor: Part, gui: BillboardGui, core: Frame, rim: UIStroke }
local landmarks: { Landmark } = {
	{ name = "HarborLighthouse", color = Color3.fromRGB(255, 211, 134), beacon = true },
	{ name = "SunnyMainDock", color = Color3.fromRGB(255, 218, 151), beacon = false },
	{ name = "DriftshoreSupplyRaft", color = Color3.fromRGB(147, 224, 207), beacon = false },
	{ name = "BluewideSupplyRaft", color = Color3.fromRGB(142, 202, 255), beacon = false },
	{ name = "DeepReefSupplyRaft", color = Color3.fromRGB(123, 229, 196), beacon = false },
	{ name = "SunkenReachSupplyRaft", color = Color3.fromRGB(184, 173, 255), beacon = false },
}

local function resolve(name: string): Instance?
	if name == "SunnyMainDock" then
		local sunny = workspace:FindFirstChild("SunnyIsland")
		return if sunny then sunny:FindFirstChild("MainDock", true) else nil
	end
	if name == "HarborLighthouse" then
		local harbor = workspace:FindFirstChild("LanternHarbor")
		local landmarks = if harbor then harbor:FindFirstChild("Landmarks") else nil
		return if landmarks then landmarks:FindFirstChild(name) else nil
	end
	local outer = workspace:FindFirstChild("OuterWaters")
	return if outer then outer:FindFirstChild(name) else nil
end

local function positionOf(source: Instance, beacon: boolean): Vector3?
	if beacon then
		local core = source:FindFirstChild("BeaconCore", true)
		if core and core:IsA("BasePart") then return core.Position end
	end
	if source:IsA("BasePart") then return source.Position + Vector3.new(0, source.Size.Y * 0.5, 0) end
	if source:IsA("Model") and source:FindFirstChildWhichIsA("BasePart", true) then
		local cf, size = source:GetBoundingBox()
		return cf.Position + Vector3.new(0, size.Y * 0.5 + 0.15, 0)
	end
	return nil
end

local function createCue(parent: Folder, source: Instance, spec: Landmark, pos: Vector3): Cue
	local anchor = Instance.new("Part")
	anchor.Name = spec.name .. "Cue"
	anchor.Size = Vector3.new(0.1, 0.1, 0.1)
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanTouch = false
	anchor.CanQuery = false
	anchor.CastShadow = false
	anchor.Transparency = 1
	anchor.Position = pos
	anchor.Parent = parent
	local gui = Instance.new("BillboardGui")
	gui.Name = "DistantLight"
	gui.Adornee = anchor
	gui.AlwaysOnTop = false
	gui.LightInfluence = 0
	gui.MaxDistance = 850
	gui.Enabled = false
	gui.Parent = anchor
	local core = Instance.new("Frame")
	core.AnchorPoint = Vector2.new(0.5, 0.5)
	core.Position = UDim2.fromScale(0.5, 0.5)
	core.Size = UDim2.fromScale(0.36, 0.36)
	core.BackgroundColor3 = spec.color
	core.BorderSizePixel = 0
	core.Rotation = 45
	core.Parent = gui
	local rim = Instance.new("UIStroke")
	rim.Color = spec.color
	rim.Thickness = 1
	rim.Parent = core
	return { source = source, anchor = anchor, gui = gui, core = core, rim = rim }
end

function DistantLandmarkVfx.Init()
	if initialized then return end
	initialized = true
	local folder = Instance.new("Folder")
	folder.Name = "LocalLandmarkCues"
	folder.Parent = workspace
	local cues: { [number]: Cue } = {}
	local elapsed, rescan = 0, 10
	RunService.Heartbeat:Connect(function(dt)
		elapsed += dt
		rescan += dt
		if elapsed < 0.25 then return end
		elapsed = 0
		local camera = workspace.CurrentCamera
		if not camera then return end
		if rescan >= 10 then
			rescan = 0
			for i, spec in landmarks do
				local cue = cues[i]
				if cue and not cue.source:IsDescendantOf(workspace) then cue.anchor:Destroy(); cues[i] = nil; cue = nil end
				if not cue then
					local source = resolve(spec.name)
					local pos = if source then positionOf(source, spec.beacon) else nil
					if source and pos then cues[i] = createCue(folder, source, spec, pos) end
				end
			end
		end
		local night = Lighting.ClockTime < 6 or Lighting.ClockTime > 17.5
		local weather = Environment.GetOceanSnapshot().weather
		local low = Waves.GetLiveWaveParams().tier == "Low"
		local now = os.clock()
		for i, cue in cues do
			local distance = (camera.CFrame.Position - cue.anchor.Position).Magnitude
			local spec = landmarks[i]
			local fade = math.clamp((distance - 95) / 85, 0, 1) * math.clamp((850 - distance) / 180, 0, 1)
			if camera.CFrame.Position.Y < -1 then fade = 0 end
			cue.gui.Enabled = fade > 0.02
			if cue.gui.Enabled then
				local light = if night then 1 else 0.48
				if weather == "Misty" or weather == "Squall" then light *= 0.7 end
				local pulse = if spec.beacon then 0.82 + 0.18 * math.sin(now * 1.6) else 1
				local size = if spec.beacon then 16 else 9
				cue.gui.Size = UDim2.fromOffset(size, size)
				cue.core.BackgroundTransparency = 1 - fade * light * pulse * (if low then 0.65 else 0.88)
				cue.rim.Transparency = 1 - fade * light * 0.45
			end
		end
	end)
end

return DistantLandmarkVfx
