--!strict
-- Studio Edit. Fill open Sunny Island meadow with reusable grass clumps.
local RunService=game:GetService("RunService")
local CollectionService=game:GetService("CollectionService")
local ServerStorage=game:GetService("ServerStorage")
assert(not RunService:IsRunning())
local island=workspace.SunnyIsland
assert(not island:FindFirstChild("MeadowGrassFill"))
local cover=ServerStorage.HorizonCoverTemplates18
local rng=Random.new(72941)
local protected: {BasePart}={}
for _,name in {"Paths","Plots","Facilities","Docks","OldManBarnaby","SpawnLocation","RecordBoardPad","ArtDetails"} do
	local r=island:FindFirstChild(name)
	if r then
		if r:IsA("BasePart") then table.insert(protected,r) end
		for _,p in r:GetDescendants() do if p:IsA("BasePart") then table.insert(protected,p) end end
	end
end
local params=RaycastParams.new()
params.FilterType=Enum.RaycastFilterType.Include
params.FilterDescendantsInstances={island.Terrain}
local function ground(x: number,z: number): Vector3?
	local h=workspace:Raycast(Vector3.new(x,40,z),Vector3.new(0,-45,0),params)
	if not h or h.Position.Y<2 or h.Normal.Y<0.88 or not h.Instance:IsA("BasePart") then return nil end
	if h.Instance.Color.G<=h.Instance.Color.R*1.04 then return nil end
	for _,p in protected do
		local q=p.CFrame:PointToObjectSpace(h.Position)
		local s=p.Size/2
		if math.abs(q.X)<s.X+2 and math.abs(q.Y)<s.Y+8 and math.abs(q.Z)<s.Z+2 then return nil end
	end
	return h.Position
end
local root=Instance.new("Folder");root.Name="MeadowGrassFill"
local centers: {Vector3}={}
local count=0
for _=1,5000 do
	if #centers>=180 then break end
	local c=ground(rng:NextNumber(-210,960),rng:NextNumber(-710,-190))
	if not c then continue end
	local spaced=true
	for _,p in centers do if (p-c).Magnitude<13 then spaced=false;break end end
	if not spaced then continue end
	table.insert(centers,c)
	local group=Instance.new("Folder");group.Name="Patch_"..#centers;group.Parent=root
	local a=rng:NextNumber(0,math.pi*2)
	local stretch=rng:NextNumber(1.3,2.4)
	for j=1,rng:NextInteger(7,11) do
		local t=rng:NextNumber(0,math.pi*2)
		local d=math.sqrt(rng:NextNumber())
		local dx=math.cos(t)*d*stretch
		local dz=math.sin(t)*d
		local pos=ground(c.X+dx*math.cos(a)-dz*math.sin(a),c.Z+dx*math.sin(a)+dz*math.cos(a))
		if not pos then continue end
		local src=cover:FindFirstChild(({"GrassA","GrassB","GrassC"})[rng:NextInteger(1,3)])
		if not src or not src:IsA("MeshPart") then continue end
		local p=src:Clone()
		p.Name="MeadowGrass";p.Size=src.Size*rng:NextNumber(0.85,1.55)
		p.CFrame=CFrame.new(pos+Vector3.yAxis*(p.Size.Y/2-0.14))*CFrame.Angles(0,rng:NextNumber(0,math.pi*2),0)
		p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.CastShadow=false
		p:SetAttribute("WindPivot",pos-Vector3.yAxis*0.14)
		CollectionService:AddTag(p,"HorizonWindGrass")
		p.Parent=group;count+=1
	end
end
root.Parent=island
return {patches=#centers,grass=count}
