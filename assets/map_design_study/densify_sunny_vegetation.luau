--!strict
-- Studio Edit. Add shared trees and grass to open Sunny Island ground.
local RunService=game:GetService("RunService")
local CollectionService=game:GetService("CollectionService")
local ServerStorage=game:GetService("ServerStorage")
assert(not RunService:IsRunning())
local island=workspace.SunnyIsland
assert(not island:FindFirstChild("AdditionalVegetation"))
local canopy=ServerStorage.ApprovedTreeTemplates.CoastalCanopy
local cover=ServerStorage.HorizonCoverTemplates18
local pines=island.ApprovedCoastalPines
local sources={canopy,pines:FindFirstChild("CoastalPine_03"),pines:FindFirstChild("CoastalPine_05")}
local rng=Random.new(81932)
local protected: {BasePart}={}
for _,name in {"Paths","Plots","Facilities","Docks","OldManBarnaby","SpawnLocation","RecordBoardPad","ArtDetails"} do
	local r=island:FindFirstChild(name)
	if r then
		if r:IsA("BasePart") then table.insert(protected,r) end
		for _,p in r:GetDescendants() do if p:IsA("BasePart") then table.insert(protected,p) end end
	end
end
local function clear(pos: Vector3,r: number): boolean
	for _,p in protected do
		local q=p.CFrame:PointToObjectSpace(pos)
		local h=p.Size/2
		if math.abs(q.X)<h.X+r and math.abs(q.Y)<h.Y+10 and math.abs(q.Z)<h.Z+r then return false end
	end
	return true
end
local params=RaycastParams.new()
params.FilterType=Enum.RaycastFilterType.Include
params.FilterDescendantsInstances={island.Terrain}
local function ground(x: number,z: number,r: number): Vector3?
	local h=workspace:Raycast(Vector3.new(x,40,z),Vector3.new(0,-45,0),params)
	if not h or h.Position.Y<2 or h.Normal.Y<0.88 or not h.Instance:IsA("BasePart") then return nil end
	if h.Instance.Color.G<=h.Instance.Color.R*1.04 or not clear(h.Position,r) then return nil end
	return h.Position
end
local occupied: {Vector3}={}
for _,p in CollectionService:GetTagged("HorizonWindTree") do
	if p:IsDescendantOf(island) then
		if p:IsA("BasePart") then table.insert(occupied,p.Position)
		elseif p:IsA("Model") then table.insert(occupied,p:GetPivot().Position) end
	end
end
local function spaced(pos: Vector3,d: number): boolean
	for _,p in occupied do
		if (Vector2.new(pos.X,pos.Z)-Vector2.new(p.X,p.Z)).Magnitude<d then return false end
	end
	return true
end
local root=Instance.new("Folder");root.Name="AdditionalVegetation"
local trees=Instance.new("Folder");trees.Name="TreeGroups";trees.Parent=root
local grass=Instance.new("Folder");grass.Name="GrassPatches";grass.Parent=root
local treeCount,grassCount=0,0
local centers: {Vector3}={}
for _=1,3500 do
	if treeCount>=42 then break end
	local center=ground(rng:NextNumber(-210,960),rng:NextNumber(-710,-190),9)
	if not center or not spaced(center,18) then continue end
	local distant=true
	for _,c in centers do if (c-center).Magnitude<48 then distant=false;break end end
	if not distant then continue end
	table.insert(centers,center)
	local group=Instance.new("Folder");group.Name="Grove_"..#centers;group.Parent=trees
	for j=1,3 do
		if treeCount>=42 then break end
		local a=rng:NextNumber(0,math.pi*2)
		local d=if j==1 then 0 else rng:NextNumber(10,19)
		local pos=ground(center.X+math.cos(a)*d,center.Z+math.sin(a)*d,9)
		if not pos or not spaced(pos,12) then continue end
		local src=sources[rng:NextInteger(1,3)]
		if not src or not src:IsA("BasePart") then continue end
		local p=src:Clone()
		for _,child in p:GetChildren() do child:Destroy() end
		p.Name="CoastalTree";p.Size=src.Size*rng:NextNumber(0.7,1.05)
		p.CFrame=CFrame.new(pos+Vector3.yAxis*(p.Size.Y/2-0.35))*CFrame.Angles(0,a,0)
		p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false
		p:SetAttribute("WindPivot",pos-Vector3.yAxis*0.35)
		CollectionService:AddTag(p,"HorizonWindTree")
		p.Parent=group
		table.insert(occupied,pos);treeCount+=1
	end
end
-- Grass grows in small patches around groves and across the open meadow.
for i=1,110 do
	local center: Vector3?
	if i<=#centers then center=centers[i]
	else center=ground(rng:NextNumber(-210,960),rng:NextNumber(-710,-190),3) end
	if not center then continue end
	local group=Instance.new("Folder");group.Name="GrassPatch_"..i;group.Parent=grass
	for j=1,rng:NextInteger(5,9) do
		local a=rng:NextNumber(0,math.pi*2)
		local d=rng:NextNumber(0.5,4.5)
		local pos=ground(center.X+math.cos(a)*d,center.Z+math.sin(a)*d,1.5)
		local src=cover:FindFirstChild(({"GrassA","GrassB","GrassC"})[rng:NextInteger(1,3)])
		if not pos or not src or not src:IsA("MeshPart") then continue end
		local p=src:Clone()
		p.Size=src.Size*rng:NextNumber(0.75,1.45)
		p.CFrame=CFrame.new(pos+Vector3.yAxis*(p.Size.Y/2-0.12))*CFrame.Angles(0,a,0)
		p.Name="MeadowGrass";p.CastShadow=false
		p.CanCollide=false;p.CanTouch=false;p.CanQuery=false
		p:SetAttribute("WindPivot",pos-Vector3.yAxis*0.12)
		CollectionService:AddTag(p,"HorizonWindGrass")
		p.Parent=group;grassCount+=1
	end
end
root.Parent=island
return {trees=treeCount,grass=grassCount,groves=#centers}
