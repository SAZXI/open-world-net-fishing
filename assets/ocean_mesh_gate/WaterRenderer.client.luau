--!strict
local AssetService = game:GetService("AssetService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
while not Workspace:GetAttribute("OceanGateReady") do
	Workspace:GetAttributeChangedSignal("OceanGateReady"):Wait()
end
local Field = require(ReplicatedStorage:WaitForChild("OceanWaveField"))
local terrain = Workspace.Terrain
local camera = Workspace.CurrentCamera
while not camera do
	Workspace:GetPropertyChangedSignal("CurrentCamera"):Wait()
	camera = Workspace.CurrentCamera
end
local cam = camera :: Camera
local gui = Instance.new("ScreenGui")
gui.Name = "OceanGateControls"
gui:SetAttribute("Build", "Gate3")
gui.ResetOnSpawn = false
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
local panel = Instance.new("Frame")
panel.Size = UDim2.fromOffset(290, 158)
panel.Position = UDim2.fromOffset(12, 12)
panel.BackgroundColor3 = Color3.fromRGB(20, 35, 47)
panel.Parent = gui
local status = Instance.new("TextLabel")
status.Size = UDim2.new(1, -12, 0, 50)
status.Position = UDim2.fromOffset(6, 4)
status.BackgroundTransparency = 1
status.TextColor3 = Color3.new(1, 1, 1)
status.TextWrapped = true
status.TextSize = 15
status.Parent = panel
local function button(label: string, x: number, y: number, callback: () -> ())
	local b = Instance.new("TextButton")
	b.Size = UDim2.fromOffset(136, 29)
	b.Position = UDim2.fromOffset(x, y)
	b.TextSize = 14
	b.Text = label
	b.BackgroundColor3 = Color3.fromRGB(43, 74, 89)
	b.TextColor3 = Color3.new(1, 1, 1)
	b.Parent = panel
	b.Activated:Connect(callback)
end
local views = {
	{Vector3.new(23, 13, 87), Vector3.new(0, 0, 0)},
	{Vector3.new(70, 24, 32), Vector3.new(0, 0, 0)},
	{Vector3.new(10, 8, 24), Vector3.new(0, 0, -35)},
}
local view = 1
local custom = false
local function setView()
	cam.CameraType = Enum.CameraType.Scriptable
	cam.FieldOfView = 65
	local offset = if custom then Vector3.zero else Vector3.new(160, 0, 0)
	cam.CFrame = CFrame.lookAt(views[view][1] + offset, views[view][2] + offset)
end
RunService:BindToRenderStep("OceanGateCamera", Enum.RenderPriority.Camera.Value + 1, setView)
local frozen = false
local frozenTime = 12
local epoch = Workspace:GetServerTimeNow()
local function waveTime(): number
	return if frozen then frozenTime else Workspace:GetServerTimeNow() - epoch + 12
end
type Surface = {mesh: EditableMesh, part: MeshPart, image: EditableImage?, normalImage: EditableImage?, roughImage: EditableImage?, vertices: {number}, normals: {number}}
local surface: Surface? = nil
local lastMessage = ""
local function release()
	if surface then
		surface.part:Destroy()
		surface.mesh:Destroy()
		if surface.image then surface.image:Destroy() end
		if surface.normalImage then surface.normalImage:Destroy() end
		if surface.roughImage then surface.roughImage:Destroy() end
		surface = nil
	end
end
local function build(): Surface
	local mesh = AssetService:CreateEditableMesh()
	assert(mesh, "EditableMesh memory unavailable")
	local image: EditableImage? = nil
	local normalImage: EditableImage? = nil
	local roughImage: EditableImage? = nil
	local part: MeshPart? = nil
	local ok, result = pcall(function()
		local vertices: {number} = {}
		local normals: {number} = {}
		local uvs: {number} = {}
		local n = 48
		for z = 0, n do
			for x = 0, n do
				local px, pz = -48 + x * 2, -48 + z * 2
				local s = Field.sample(px, pz, waveTime())
				table.insert(vertices, mesh:AddVertex(Vector3.new(px, s.height, pz)))
				table.insert(normals, mesh:AddNormal(s.normal))
				table.insert(uvs, mesh:AddUV(Vector2.new(x / n, z / n)))
			end
		end
		local function face(a: number, b: number, c: number)
			local f = mesh:AddTriangle(vertices[a], vertices[b], vertices[c])
			mesh:SetFaceNormals(f, {normals[a], normals[b], normals[c]})
			mesh:SetFaceUVs(f, {uvs[a], uvs[b], uvs[c]})
		end
		for z = 0, n - 1 do
			for x = 0, n - 1 do
				local a = z * (n + 1) + x + 1
				local b, c, d = a + 1, a + n + 1, a + n + 2
				face(a, c, b)
				face(b, c, d)
			end
		end
		part = AssetService:CreateMeshPartAsync(Content.fromObject(mesh), {CollisionFidelity = Enum.CollisionFidelity.Box})
		local p = part :: MeshPart
		p.Name = "OceanGateRuntimeSurface"
		p.Anchored = true
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
		p.Material = Enum.Material.SmoothPlastic
		p.Color = Color3.fromRGB(38, 121, 141)
		-- Texture is generated once from source, never updated per frame.
		local textureOK = pcall(function()
			image = AssetService:CreateEditableImage({Size = Vector2.new(128, 128)})
			assert(image, "EditableImage memory unavailable")
			local pixels = buffer.create(128 * 128 * 4)
			for y = 0, 127 do
				for x = 0, 127 do
					local u, v = x / 128 * 2 * math.pi, y / 128 * 2 * math.pi
					local ripple = (math.sin(9*u + 3*v) + math.sin(5*u - 11*v) + math.cos(15*u + 7*v)) / 3
					local value = math.floor(7 * ripple)
					local i = (y * 128 + x) * 4
					buffer.writeu8(pixels, i, 38 + value)
					buffer.writeu8(pixels, i+1, 121 + value)
					buffer.writeu8(pixels, i+2, 141 + value)
					buffer.writeu8(pixels, i+3, 255)
				end
			end
			local colorImage = image :: EditableImage
			colorImage:WritePixelsBuffer(Vector2.zero, Vector2.new(128, 128), pixels)
			p.TextureContent = Content.fromObject(image :: EditableImage)
		end)
		if not textureOK then
			if image then image:Destroy(); image = nil end
			warn("[OceanGate] Texture unavailable; using native material")
		end
		if image then
			local normalOK = pcall(function()
				normalImage = AssetService:CreateEditableImage({Size = Vector2.new(128, 128)})
				assert(normalImage, "Normal image memory unavailable")
				local pixels = buffer.create(128 * 128 * 4)
				for y = 0, 127 do
					for x = 0, 127 do
						local u, v = x / 128 * 2 * math.pi, y / 128 * 2 * math.pi
						local nx = 0.55 * math.cos(23*u + 11*v) + 0.20 * math.cos(13*u - 19*v)
						local ny = 0.42 * math.cos(23*u + 11*v) - 0.25 * math.cos(13*u - 19*v)
						local n = Vector3.new(nx, ny, 1).Unit
						local i = (y * 128 + x) * 4
						buffer.writeu8(pixels, i, math.floor(127.5 * (n.X + 1)))
						buffer.writeu8(pixels, i+1, math.floor(127.5 * (n.Y + 1)))
						buffer.writeu8(pixels, i+2, math.floor(127.5 * (n.Z + 1)))
						buffer.writeu8(pixels, i+3, 255)
					end
				end
				local ni = normalImage :: EditableImage
				ni:WritePixelsBuffer(Vector2.zero, Vector2.new(128, 128), pixels)
				roughImage = AssetService:CreateEditableImage({Size = Vector2.new(16, 16)})
				assert(roughImage, "Roughness image memory unavailable")
				local ri = roughImage :: EditableImage
				ri:DrawRectangle(Vector2.zero, Vector2.new(16, 16), Color3.fromRGB(52, 52, 52), 0, Enum.ImageCombineType.Overwrite)
				local appearance = AssetService:CreateSurfaceAppearanceAsync({
					ColorMap = Content.fromObject(image :: EditableImage),
					NormalMap = Content.fromObject(normalImage :: EditableImage),
					RoughnessMap = Content.fromObject(roughImage :: EditableImage),
				})
				appearance.Parent = p
				p.Color = Color3.new(1, 1, 1)
			end)
			if not normalOK then
				if normalImage then normalImage:Destroy(); normalImage = nil end
				if roughImage then roughImage:Destroy(); roughImage = nil end
				warn("[OceanGate] PBR normal unavailable; retaining color texture")
			end
		end
		p.CFrame = CFrame.new(0, 0, 0)
		return {mesh = mesh, part = p, image = image, normalImage = normalImage, roughImage = roughImage, vertices = vertices, normals = normals}
	end)
	if not ok then
		if part then part:Destroy() end
		if image then image:Destroy() end
		if normalImage then normalImage:Destroy() end
		if roughImage then roughImage:Destroy() end
		mesh:Destroy()
		error(tostring(result))
	end
	return result :: Surface
end
local function native()
	custom = false
	release()
	setView()
	lastMessage = "Native Terrain / matched scene"
end
local function enableCustom(forceFailure: boolean)
	if custom then return end
	local ok, err = pcall(function()
		if forceFailure then error("Injected allocation failure") end
		surface = build()
		local ready = surface :: Surface
		ready.part.Parent = Workspace
	end)
	if not ok then
		native()
		lastMessage = "Fallback: " .. tostring(err):sub(1, 65)
		warn("[OceanGate] " .. lastMessage)
		return
	end
	custom = true
	setView()
	lastMessage = if (surface :: Surface).normalImage then "Custom mesh + source PBR" elseif (surface :: Surface).image then "Custom mesh + source texture" else "Custom mesh / material only"
end
local function refresh()
	status.Text = "OCEAN GATE  |  View " .. view .. "\n" .. lastMessage .. (if frozen then "  |  paused" else "")
	gui:SetAttribute("Mode", if custom then "Custom" else "Native")
	gui:SetAttribute("View", view)
	gui:SetAttribute("Frozen", frozen)
end
button("Native / custom", 6, 58, function()
	if custom then native() else enableCustom(false) end
	refresh()
end)
button("Change camera", 148, 58, function()
	view = view % #views + 1
	setView()
	refresh()
end)
button("Freeze / play", 6, 91, function()
	if not frozen then frozenTime = waveTime() else epoch = Workspace:GetServerTimeNow() - frozenTime + 12 end
	frozen = not frozen
	refresh()
end)
button("Test fallback", 148, 91, function()
	native()
	enableCustom(true)
	refresh()
end)
button("Retry custom", 6, 124, function()
	enableCustom(false)
	refresh()
end)
-- Local test entry point for the Studio lab harness.
gui:GetAttributeChangedSignal("Command"):Connect(function()
	local command = gui:GetAttribute("Command")
	if command == "Native" then native()
	elseif command == "Custom" then enableCustom(false)
	elseif command == "Fail" then native(); enableCustom(true)
	elseif command == "NextView" then view = view % #views + 1; setView()
	elseif command == "Freeze" then frozenTime = waveTime(); frozen = true
	elseif command == "Play" then epoch = Workspace:GetServerTimeNow() - frozenTime + 12; frozen = false
	end
	refresh()
end)
local accumulator = 0
local function update()
	local s = surface
	if not custom or not s then return end
	local t = waveTime()
	local index = 0
	for z = 0, 48 do
		for x = 0, 48 do
			index += 1
			local px, pz = -48 + x * 2, -48 + z * 2
			local sample = Field.sample(px, pz, t)
			s.mesh:SetPosition(s.vertices[index], Vector3.new(px, sample.height, pz))
			s.mesh:SetNormal(s.normals[index], sample.normal)
		end
	end
end
local connection = RunService.Heartbeat:Connect(function(dt)
	accumulator += dt
	if accumulator < 1/15 then return end
	accumulator = 0
	if custom and not frozen then
		local ok, err = pcall(update)
		if not ok then
			native()
			lastMessage = "Update failed: " .. tostring(err):sub(1, 55)
			refresh()
			warn("[OceanGate] " .. lastMessage)
		end
	end
end)
script.Destroying:Connect(function()
	connection:Disconnect()
	RunService:UnbindFromRenderStep("OceanGateCamera")
	release()
end)
setView()
enableCustom(false)
refresh()
