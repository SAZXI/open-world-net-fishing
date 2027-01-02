--!strict
-- Studio Edit. Place the imported Creator Store grass and pine models on Sunny.
local RunService=game:GetService("RunService")
local CollectionService=game:GetService("CollectionService")
local ServerStorage=game:GetService("ServerStorage")
assert(not RunService:IsRunning())
local island=workspace.SunnyIsland
assert(not island:FindFirstChild("CreatorVegetation"))
local refs=ServerStorage:WaitForChild("MapAssetReferences")
local grass=refs:WaitForChild("Low Poly Grass Mesh"):WaitForChild("Low-Poly Grass")
assert(grass:IsA("MeshPart"))
local pineSet=refs:WaitForChild("Low Poly Pine Tree Set")
local pines: {Model}={}
for _,p in pineSet:GetChildren() do
	if p:IsA("Model") and #p:GetDescendants()==2 then table.insert(pines,p) end
end
assert(#pines>0)
table.sort(pines,function(a,b) return a.Name<b.Name end)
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
local function ground(x: number,z: number,margin: number): Vector3?
	local h=workspace:Raycast(Vector3.new(x,40,z),Vector3.new(0,-45,0),params)
	if not h or h.Position.Y<2 or h.Normal.Y<0.88 or not h.Instance:IsA("BasePart") then return nil end
	if h.Instance.Color.G<=h.Instance.Color.R*1.04 then return nil end
	for _,p in protected do
		local q=p.CFrame:PointToObjectSpace(h.Position)
		local s=p.Size/2
		if math.abs(q.X)<s.X+margin and math.abs(q.Y)<s.Y+10 and math.abs(q.Z)<s.Z+margin then return nil end
	end
	return h.Position
end
local rng=Random.new(93821)
local occupied: {Vector3}={}
for _,p in CollectionService:GetTagged("HorizonWindTree") do
	if p:IsDescendantOf(island) then
		if p:IsA("BasePart") then table.insert(occupied,p.Position)
		elseif p:IsA("Model") then table.insert(occupied,p:GetPivot().Position) end
	end
end
local function spaced(pos: Vector3,d: number): boolean
	for _,p in occupied do if Vector2.new(pos.X-p.X,pos.Z-p.Z).Magnitude<d then return false end end
	return true
end
local root=Instance.new("Folder");root.Name="CreatorVegetation"
local forest=Instance.new("Folder");forest.Name="ImportedPines";forest.Parent=root
local meadow=Instance.new("Folder");meadow.Name="ImportedGrass";meadow.Parent=root
local centers: {Vector3}={}
local trees=0
for _=1,2500 do
	if trees>=24 then break end
	local c=ground(rng:NextNumber(-210,960),rng:NextNumber(-710,-190),9)
	if not c or not spaced(c,16) then continue end
	local far=true
	for _,p in centers do if (p-c).Magnitude<38 then far=false;break end end
	if not far then continue end
	table.insert(centers,c)
	local group=Instance.new("Folder");group.Name="PineGrove_"..#centers;group.Parent=forest
	for j=1,3 do
		if trees>=24 then break end
		local a=rng:NextNumber(0,math.pi*2)
		local d=if j==1 then 0 else rng:NextNumber(11,17)
		local pos=ground(c.X+math.cos(a)*d,c.Z+math.sin(a)*d,9)
		if not pos or not spaced(pos,12) then continue end
		local model=pines[rng:NextInteger(1,#pines)]:Clone()
		for _,p in model:GetDescendants() do
			if p:IsA("BasePart") then
				p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false
			elseif p:IsA("LuaSourceContainer") then p:Destroy() end
		end
		model:ScaleTo(model:GetScale()*rng:NextNumber(0.48,0.72))
		local box,size=model:GetBoundingBox()
		local target=CFrame.new(pos+Vector3.yAxis*(size.Y/2-0.3))*CFrame.Angles(0,a,0)
		model:PivotTo(target*box:Inverse()*model:GetPivot())
		model:SetAttribute("WindPivot",pos-Vector3.yAxis*0.3)
		CollectionService:AddTag(model,"HorizonWindTree")
		model.Parent=group
		table.insert(occupied,pos);trees+=1
	end
end
local patches,blades=0,0
local grassCenters: {Vector3}={}
for _=1,4000 do
	if patches>=110 then break end
	local c=ground(rng:NextNumber(-210,960),rng:NextNumber(-710,-190),2)
	if not c then continue end
	local far=true
	for _,p in grassCenters do if (p-c).Magnitude<10 then far=false;break end end
	if not far then continue end
	table.insert(grassCenters,c);patches+=1
	local group=Instance.new("Folder");group.Name="GrassBed_"..patches;group.Parent=meadow
	local angle=rng:NextNumber(0,math.pi*2)
	for j=1,rng:NextInteger(5,8) do
		local a=rng:NextNumber(0,math.pi*2)
		local d=math.sqrt(rng:NextNumber())
		local dx=math.cos(a)*d*3.2;local dz=math.sin(a)*d*1.6
		local pos=ground(c.X+dx*math.cos(angle)-dz*math.sin(angle),c.Z+dx*math.sin(angle)+dz*math.cos(angle),1.5)
		if not pos then continue end
		local p=grass:Clone()
		p.Size=grass.Size*rng:NextNumber(0.32,0.55)
		p.Color=Color3.fromRGB(121+rng:NextInteger(-6,6),151+rng:NextInteger(-6,6),78+rng:NextInteger(-5,5))
		p.CFrame=CFrame.new(pos+Vector3.yAxis*(p.Size.Y/2-0.12))*CFrame.Angles(0,rng:NextNumber(0,math.pi*2),0)
		p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.CastShadow=false
		p:SetAttribute("WindPivot",pos-Vector3.yAxis*0.12)
		CollectionService:AddTag(p,"HorizonWindGrass")
		p.Parent=group;blades+=1
	end
end
root.Parent=island
return {trees=trees,grass=blades,patches=patches}
