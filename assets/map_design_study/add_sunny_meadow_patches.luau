--!strict
-- Studio Edit. Small patches of coastal meadow flowers and reusable grass.
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")
local ServerStorage = game:GetService("ServerStorage")
assert(not RunService:IsRunning())
local island = workspace.SunnyIsland
assert(not island:FindFirstChild("MeadowPatches"))
local templates = ServerStorage:WaitForChild("HorizonCoverTemplates18")
local rng = Random.new(6124)
local folder = Instance.new("Folder")
folder.Name = "MeadowPatches"
local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Include
params.FilterDescendantsInstances = {island.Terrain}
local protected: {BasePart} = {}
for _, name in {"Paths","Plots","Facilities","Docks","OldManBarnaby","SpawnLocation","RecordBoardPad"} do
	local root = island:FindFirstChild(name)
	if root then
		if root:IsA("BasePart") then table.insert(protected, root) end
		for _, p in root:GetDescendants() do if p:IsA("BasePart") then table.insert(protected, p) end end
	end
end
local function clear(pos: Vector3): boolean
	for _, p in protected do
		local q = p.CFrame:PointToObjectSpace(pos)
		local h = p.Size / 2
		if math.abs(q.X)<h.X+6 and math.abs(q.Y)<h.Y+8 and math.abs(q.Z)<h.Z+6 then return false end
	end
	return true
end
local function ground(x: number, z: number): Vector3?
	local hit = workspace:Raycast(Vector3.new(x,35,z),Vector3.new(0,-40,0),params)
	if not hit or hit.Position.Y<2 or hit.Normal.Y<0.9 or not hit.Instance:IsA("BasePart") then return nil end
	if hit.Instance.Color.G <= hit.Instance.Color.R * 1.04 or not clear(hit.Position) then return nil end
	return hit.Position
end
local function detail(parent: Instance, name: string, size: Vector3, cf: CFrame, color: Color3, wedge: boolean): BasePart
	local p: BasePart = if wedge then Instance.new("WedgePart") else Instance.new("Part")
	p.Name=name; p.Size=size; p.CFrame=cf; p.Color=color; p.Material=Enum.Material.SmoothPlastic
	p.Anchored=true; p.CanCollide=false; p.CanTouch=false; p.CanQuery=false; p.CastShadow=false
	p.Parent=parent
	return p
end
local used: {Vector3} = {}
for _=1,3000 do
	if #used>=28 then break end
	local center=ground(rng:NextNumber(-210,960),rng:NextNumber(-710,-185))
	if not center then continue end
	local distant=true
	for _, p in used do if (p-center).Magnitude<24 then distant=false; break end end
	if not distant then continue end
	table.insert(used,center)
	local group=Instance.new("Folder"); group.Name="Meadow_"..#used; group.Parent=folder
	for j=1,3 do
		local a=j*2.094+rng:NextNumber(-0.3,0.3)
		local pos=ground(center.X+math.cos(a)*1.3,center.Z+math.sin(a)*1.3)
		local source=templates:FindFirstChild(({"GrassA","GrassB","GrassC"})[j])
		if pos and source and source:IsA("MeshPart") then
			local p=source:Clone()
			p.CFrame=CFrame.new(pos+Vector3.yAxis*(p.Size.Y/2-0.1))*CFrame.Angles(0,a,0)
			p.CastShadow=false; p.CanCollide=false; p.CanTouch=false; p.CanQuery=false
			p:SetAttribute("WindPivot",pos-Vector3.yAxis*0.1)
			CollectionService:AddTag(p,"HorizonWindGrass")
			p.Parent=group
		end
	end
	for j=1,2 do
		local pos=ground(center.X+rng:NextNumber(-0.8,0.8),center.Z+rng:NextNumber(-0.8,0.8))
		if not pos then continue end
		local height=rng:NextNumber(0.55,0.9)
		detail(group,"FlowerStem",Vector3.new(0.045,height,0.045),CFrame.new(pos+Vector3.yAxis*(height/2-0.04)),Color3.fromRGB(91,121,65),false)
		local top=pos+Vector3.yAxis*height
		local col=if #used%3==0 then Color3.fromRGB(224,201,147) else Color3.fromRGB(213,176,85)
		for k=0,4 do
			local a=k*math.pi*2/5+j
			detail(group,"FlowerPetal",Vector3.new(0.2,0.065,0.12),CFrame.new(top)*CFrame.Angles(0,a,0)*CFrame.Angles(0,0,0.23)*CFrame.new(0.12,0,0),col,true)
		end
		local center=detail(group,"FlowerCenter",Vector3.new(0.12,0.09,0.12),CFrame.new(top),Color3.fromRGB(185,137,58),false)
		if center:IsA("Part") then center.Shape=Enum.PartType.Ball end
		for k=0,1 do
			local a=j+k*math.pi
			detail(group,"FlowerLeaf",Vector3.new(0.28,0.055,0.13),CFrame.new(pos+Vector3.yAxis*height*0.35)*CFrame.Angles(0,a,0)*CFrame.Angles(0,0,0.45)*CFrame.new(0.11,0,0),Color3.fromRGB(104,136,72),true)
		end
	end
end
folder.Parent=island
return #used
