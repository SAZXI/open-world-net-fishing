--!strict
-- Studio Edit only. Shared low-poly shrubs around existing meadow patches.
local RunService=game:GetService("RunService")
local AssetService=game:GetService("AssetService")
local ServerStorage=game:GetService("ServerStorage")
assert(not RunService:IsRunning())
local island=workspace.SunnyIsland
local existing=island:FindFirstChild("CoastalShrubs")
local oldTemplate=ServerStorage:FindFirstChild("SunnyShrubTemplate")
assert((existing==nil and oldTemplate==nil) or (existing and oldTemplate and oldTemplate:IsA("MeshPart")))
assert(not existing or existing:GetAttribute("LeafSpraysVersion")~=2)
local mesh=AssetService:CreateEditableMesh()
assert(mesh,"Editable mesh allocation failed")
local phi=(1+math.sqrt(5))/2
local V=Vector3.new
local verts={V(-1,phi,0),V(1,phi,0),V(-1,-phi,0),V(1,-phi,0),
	V(0,-1,phi),V(0,1,phi),V(0,-1,-phi),V(0,1,-phi),
	V(phi,0,-1),V(phi,0,1),V(-phi,0,-1),V(-phi,0,1)}
local faces={{1,12,6},{1,6,2},{1,2,8},{1,8,11},{1,11,12},
	{2,6,10},{6,12,5},{12,11,3},{11,8,7},{8,2,9},
	{4,10,5},{4,5,3},{4,3,7},{4,7,9},{4,9,10},
	{5,10,6},{3,5,12},{7,3,11},{9,7,8},{10,9,2}}
local rng=Random.new(324)
local lobes={
	{V(0,0.8,0),V(0.82,0.68,0.72)},
	{V(-0.73,0.5,0.1),V(0.66,0.48,0.62)},
	{V(0.7,0.53,0.13),V(0.65,0.5,0.66)},
	{V(0.1,0.48,-0.65),V(0.67,0.47,0.64)},
	{V(-0.16,0.45,0.68),V(0.66,0.43,0.58)},
}
for _,lobe in lobes do
	local center,scale=lobe[1],lobe[2]
	local points: {Vector3}={}
	local ids: {number}={}
	for _,vertex in verts do
		local u=vertex.Unit
		local p=center+V(u.X*scale.X,u.Y*scale.Y,u.Z*scale.Z)*rng:NextNumber(0.65,0.78)
		table.insert(points,p); table.insert(ids,mesh:AddVertex(p))
	end
	for _,f in faces do
		local a,b,c=f[1],f[2],f[3]
		local n=(points[b]-points[a]):Cross(points[c]-points[a])
		if n:Dot((points[a]+points[b]+points[c])/3-center)<0 then b,c=c,b; n=-n end
		local face=mesh:AddTriangle(ids[a],ids[b],ids[c])
		local normal=mesh:AddNormal(n.Unit)
		mesh:SetFaceNormals(face,{normal,normal,normal})
	end
end
-- Folded leaves break up the silhouette of the larger foliage masses.
for _,lobe in lobes do
	local center,scale=lobe[1],lobe[2]
	for j=0,21 do
		local a=j*2.399963+rng:NextNumber(-0.15,0.15)
		local y=1-2*(j+0.5)/22
		local dir=V(math.cos(a),0,math.sin(a))
		local side=V(-math.sin(a),0,math.cos(a))
		local radius=math.sqrt(1-y*y)
		local base=center+V(dir.X*scale.X*radius,scale.Y*y,dir.Z*scale.Z*radius)*0.66
		local tip=base+dir*rng:NextNumber(0.25,0.4)+Vector3.yAxis*(0.14+y*0.1)
		local mid=base:Lerp(tip,0.53)
		local points={base,mid+side*0.105,tip,mid-side*0.105,mid+Vector3.yAxis*0.045}
		local ids: {number}={}
		for _,p in points do table.insert(ids,mesh:AddVertex(p)) end
		for k=1,4 do
			local next=k%4+1
			local face=mesh:AddTriangle(ids[k],ids[next],ids[5])
			local normal=(points[next]-points[k]):Cross(points[5]-points[k]).Unit
			local n=mesh:AddNormal(normal)
			mesh:SetFaceNormals(face,{n,n,n})
		end
	end
end
local result,content=AssetService:CreateDataModelContentAsync(Content.fromObject(mesh))
assert(result==Enum.CreateContentResult.Success)
local template=AssetService:CreateMeshPartAsync(content,{CollisionFidelity=Enum.CollisionFidelity.Box})
mesh:Destroy()
template.Name="SunnyShrubTemplate"; template.Anchored=true
template.CanCollide=false; template.CanTouch=false; template.CanQuery=false
template.CastShadow=true; template.Material=Enum.Material.SmoothPlastic; template.DoubleSided=true
if existing and oldTemplate and oldTemplate:IsA("MeshPart") then
	local count=0
	for _,p in existing:GetChildren() do
		if not p:IsA("MeshPart") or p.Name~="CoastalShrub" then continue end
		local ratio=p.Size.Y/oldTemplate.Size.Y
		local replacement=template:Clone()
		replacement.Name=p.Name
		replacement.Size=template.Size*ratio
		replacement.Color=p.Color
		replacement.CFrame=p.CFrame+Vector3.yAxis*((replacement.Size.Y-p.Size.Y)/2)
		replacement.Parent=existing
		p:Destroy()
		count+=1
	end
	oldTemplate:Destroy()
	template.Parent=ServerStorage
	existing:SetAttribute("LeafSpraysInstalled",true)
	existing:SetAttribute("LeafSpraysVersion",2)
	return count
end
template.Parent=ServerStorage
local params=RaycastParams.new()
params.FilterType=Enum.RaycastFilterType.Include
params.FilterDescendantsInstances={island.Terrain}
local folder=Instance.new("Folder");folder.Name="CoastalShrubs"
local palette={Color3.fromRGB(107,137,76),Color3.fromRGB(121,145,83),Color3.fromRGB(99,131,77)}
local count=0
for _,group in island.MeadowPatches:GetChildren() do
	local stem=group:FindFirstChild("FlowerStem")
	if not stem or not stem:IsA("BasePart") then continue end
	local origin=stem.Position
	local start=rng:NextNumber(0,math.pi*2)
	for j=1,2 do
		local a=start+j*2.3
		local d=rng:NextNumber(2.5,3.7)
		local x,z=origin.X+math.cos(a)*d,origin.Z+math.sin(a)*d
		local hit=workspace:Raycast(V(x,35,z),V(0,-40,0),params)
		if not hit or hit.Position.Y<2 or hit.Normal.Y<0.9 or not hit.Instance:IsA("BasePart") then continue end
		if hit.Instance.Color.G<=hit.Instance.Color.R*1.04 then continue end
		local p=template:Clone()
		p.Name="CoastalShrub"
		p.Size=template.Size*rng:NextNumber(0.75,1.25)
		p.Color=palette[rng:NextInteger(1,#palette)]
		p.CFrame=CFrame.new(hit.Position+Vector3.yAxis*(p.Size.Y/2-0.18))*CFrame.Angles(0,a,0)
		p.Parent=folder; count+=1
	end
end
folder.Parent=island
folder:SetAttribute("LeafSpraysInstalled",true)
folder:SetAttribute("LeafSpraysVersion",2)
return count
