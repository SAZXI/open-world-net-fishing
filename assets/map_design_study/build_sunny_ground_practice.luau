--!strict
-- Isolated Studio Edit sample. Does not change the production islands.
local assets = game:GetService("AssetService")
local storage = game:GetService("ServerStorage")
local V = Vector3.new
local origin = V(6000, 0, 0)
assert(not workspace:FindFirstChild("SunnyGroundPractice"), "Practice sample already exists")

local function smooth(t: number): number
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end

local function coast(x: number, z: number): number
	local main = (1 - math.sqrt((x / 113)^2 + (z / 65)^2)) * 65
	local bay = (1 - math.sqrt(((x + 67) / 49)^2 + ((z - 9) / 44)^2)) * 44
	local blend = math.max(0, 12 - math.abs(main - bay)) / 12
	return math.max(main, bay) + 3 * blend^2
		+ math.noise(x * .035, z * .035, 4) * 4
		+ math.noise(x * .09, z * .09, 2) * 1.1
end

local function height(x: number, z: number): number
	local d = coast(x, z)
	local shore = smooth((d + 18) / 29)
	local inland = smooth((d - 8) / 22)
	local ridge = 12 * math.exp(-((z + 28 + math.sin(x * .028) * 6) / 23)^2)
		* (.6 + .4 * math.exp(-((x + 37) / 48)^2))
	local rolling = 1.4 + math.noise(x * .035, z * .035, 7) * 1.5
	return -10 + 12.8 * shore + inland * (ridge + rolling)
end

local wet = Color3.fromRGB(143, 130, 99)
local sand = Color3.fromRGB(207, 185, 140)
local grassA = Color3.fromRGB(102, 130, 72)
local grassB = Color3.fromRGB(143, 157, 89)
local function colorAt(x: number, z: number): Color3
	local d = coast(x, z)
	local variation = math.clamp(.45 + math.noise(x * .026, z * .026, 8) * .65
		+ math.noise(x * .08, z * .08, 3) * .12, 0, 1)
	local grass = grassA:Lerp(grassB, variation)
	local land = wet:Lerp(sand, smooth((d + 6) / 12)):Lerp(grass, smooth((d - 6) / 11))
	return land:Lerp(Color3.fromRGB(64, 142, 144), smooth((-d - 5) / 16))
end

local stage = Instance.new("Folder")
stage.Name = "SunnyGroundPractice"
local function finish(mesh: EditableMesh, name: string, transparent: number): MeshPart
	local result, content = assets:CreateDataModelContentAsync(Content.fromObject(mesh))
	assert(result == Enum.CreateContentResult.Success, "Mesh content creation failed")
	local part = assets:CreateMeshPartAsync(content, {CollisionFidelity = Enum.CollisionFidelity.Default})
	part.Name = name
	part.CFrame = CFrame.new(origin)
	part.Anchored = true
	part.Color = Color3.new(1, 1, 1)
	part.Material = Enum.Material.Plastic
	part.Transparency = transparent
	part.Parent = stage
	mesh:Destroy()
	return part
end

local ground = assets:CreateEditableMesh()
assert(ground, "Editable mesh unavailable")
type Node = {id: number, color: number, normal: number, light: number?, dark: number?, pos: Vector3?}
local grid: {[number]: {[number]: Node}} = {}
local step = 3
local jitter = Random.new(631)
for i = 0, 100 do
	grid[i] = {}
	for j = 0, 62 do
		local x = -150 + i * step + jitter:NextNumber(-.85,.85)
		local z = -93 + j * step + jitter:NextNumber(-.85,.85)
		local dx = (height(x + .5, z) - height(x - .5, z))
		local dz = (height(x, z + .5) - height(x, z - .5))
		local col = colorAt(x, z)
		grid[i][j] = {
			id = ground:AddVertex(V(x, height(x, z), z)),
			pos = V(x, height(x, z), z),
			color = ground:AddColor(col, 1),
			light = ground:AddColor(col:Lerp(Color3.new(1, 1, 1), .009), 1),
			dark = ground:AddColor(col:Lerp(Color3.new(0, 0, 0), .012), 1),
			normal = ground:AddNormal(V(-dx, 1, -dz).Unit),
		}
	end
	if i % 20 == 0 then task.wait() end
end
local function triangle(mesh: EditableMesh, a: Node, b: Node, c: Node)
	local face = mesh:AddTriangle(a.id, b.id, c.id)
	local shade = if mesh == ground then math.floor(math.abs(math.sin(a.id*12.9898 + b.id*78.233 + c.id*37.719))*10000) % 7 else 6
	if shade == 0 then
		mesh:SetFaceColors(face, {a.light :: number, b.light :: number, c.light :: number})
	elseif shade == 1 then
		mesh:SetFaceColors(face, {a.dark :: number, b.dark :: number, c.dark :: number})
	else
		mesh:SetFaceColors(face, {a.color, b.color, c.color})
	end
	if mesh == ground then
		local pa, pb, pc = a.pos :: Vector3, b.pos :: Vector3, c.pos :: Vector3
		local normal = mesh:AddNormal((pb-pa):Cross(pc-pa).Unit)
		mesh:SetFaceNormals(face, {normal, normal, normal})
	else
		mesh:SetFaceNormals(face, {a.normal, b.normal, c.normal})
	end
end
for i = 0, 99 do
	for j = 0, 61 do
		local a, b, c, d = grid[i][j], grid[i+1][j], grid[i+1][j+1], grid[i][j+1]
		local x, z = -150 + (i+.5)*step, -93 + (j+.5)*step
		if coast(x,z) < -18 then continue end
		if (i+j) % 2 == 0 then
			triangle(ground, a, c, b)
			triangle(ground, a, d, c)
		else
			triangle(ground, a, d, b)
			triangle(ground, b, d, c)
		end
	end
	if i % 20 == 0 then task.wait() end
end
finish(ground, "ContinuousGround", 0)

-- An oval water surface makes the shallow beach visible in the sample.
local water = assets:CreateEditableMesh()
assert(water, "Water mesh unavailable")
local rings: {{Node}} = {}
local shallow = Color3.fromRGB(72, 176, 163)
local deep = Color3.fromRGB(37, 119, 145)
for r = 0, 12 do
	rings[r+1] = {}
	local radius = math.max(.001, r / 12)
	for k = 0, 63 do
		local angle = k * math.pi * 2 / 64
		local x = math.cos(angle) * 174 * radius
		local z = math.sin(angle) * 114 * radius
		local col = shallow:Lerp(deep, smooth((-coast(x,z) - 4) / 35))
		rings[r+1][k+1] = {
			id = water:AddVertex(V(x, .12 + math.noise(x*.06, z*.06, 1)*.035, z)),
			color = water:AddColor(col, 1),
			normal = water:AddNormal(Vector3.yAxis),
		}
	end
end
for r = 1, 12 do
	for k = 1, 64 do
		local next = k % 64 + 1
		local a,b,c,d = rings[r][k],rings[r+1][k],rings[r+1][next],rings[r][next]
		triangle(water,a,c,b)
		triangle(water,a,d,c)
	end
end
-- Opaque preview avoids revealing the cut edge of the sample seabed.
local waterPart = finish(water, "ShallowWaterPreview", 0)
waterPart.CanCollide = false
waterPart.CanTouch = false
waterPart.CanQuery = false

local rng = Random.new(20261218)
local pines = workspace:FindFirstChild("SunnyPineVariants_10_14")
local pineNames = {"Original", "BroadCoastal", "WindBent", "YoungPine"}
local function plant(source: BasePart, x: number, z: number, scale: number, name: string)
	local item = source:Clone()
	item.Name = name
	item.Size = source.Size * scale
	item.Anchored = true
	item.CanTouch = false
	item.CanCollide = false
	local y = height(x,z) + item.Size.Y/2 - .35
	item.CFrame = CFrame.new(origin + V(x,y,z)) * CFrame.Angles(0,rng:NextNumber(0,math.pi*2),0)
	item.Parent = stage
end
if pines then
	for group, center in {Vector2.new(-70,-24),Vector2.new(-30,-34),Vector2.new(24,-30),Vector2.new(70,-14)} do
		for n = 1, 4 do
			local src = pines:FindFirstChild(pineNames[(n+group-2)%4+1])
			local x = center.X + rng:NextNumber(-12,12)
			local z = center.Y + rng:NextNumber(-8,8)
			if src and src:IsA("BasePart") and coast(x,z)>13 then
				plant(src,x,z,rng:NextNumber(.65,1.05),"CoastalPine")
			end
		end
	end
end
local refs = storage:FindFirstChild("MapAssetReferences")
local function firstMesh(root: Instance?): BasePart?
	if root then
		for _, d in root:GetDescendants() do if d:IsA("BasePart") then return d end end
	end
	return nil
end
local rock = firstMesh(if refs then refs:FindFirstChild("Low Poly Rocks") else nil)
if rock then
	for _, center in {Vector2.new(-93,0),Vector2.new(55,-34),Vector2.new(85,15)} do
		for n = 1, 4 do
			local x = center.X + rng:NextNumber(-6,6)
			local z = center.Y + rng:NextNumber(-5,5)
			plant(rock,x,z,rng:NextNumber(.7,2),"ShoreRock")
		end
	end
end
local grass = firstMesh(if refs then refs:FindFirstChild("Low Poly Grass Mesh") else nil)
if grass then
	for n = 1, 32 do
		local cx, cz = rng:NextNumber(-100,100), rng:NextNumber(-52,35)
		for k = 1, rng:NextInteger(3,8) do
			local x, z = cx + rng:NextNumber(-4,4), cz + rng:NextNumber(-3,3)
			if coast(x,z)>15 and (z < -5 or rng:NextNumber()<.3) then
				plant(grass,x,z,rng:NextNumber(.65,1.15),"GrassTuft")
			end
		end
	end
end
stage.Parent = workspace
return stage:GetFullName() .. " | objects " .. #stage:GetChildren()
