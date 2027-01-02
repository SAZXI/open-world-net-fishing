--!strict
-- Studio Edit only. Replace the temporary meadow petals with a shared mesh.
local RunService=game:GetService("RunService")
local AssetService=game:GetService("AssetService")
local ServerStorage=game:GetService("ServerStorage")
assert(not RunService:IsRunning())
local root=workspace.SunnyIsland:FindFirstChild("MeadowPatches")
assert(root and not root:GetAttribute("PetalMeshInstalled"))
assert(not ServerStorage:FindFirstChild("SunnyFlowerPetalTemplate"))
local mesh=AssetService:CreateEditableMesh()
assert(mesh,"Editable mesh allocation failed")
local function v(p: Vector3): number return mesh:AddVertex(p) end
for i=0,4 do
	local a=i*math.pi*2/5
	local radial=Vector3.new(math.cos(a),0,math.sin(a))
	local side=Vector3.new(-math.sin(a),0,math.cos(a))
	local base=radial*0.035
	local length=0.23+0.014*math.sin(i*2.4)
	local points={
		base,
		radial*(length*0.57)+side*0.067+Vector3.yAxis*0.026,
		radial*(length*0.88)+side*0.04+Vector3.yAxis*0.047,
		radial*length+Vector3.yAxis*0.064,
		radial*(length*0.88)-side*0.04+Vector3.yAxis*0.047,
		radial*(length*0.57)-side*0.067+Vector3.yAxis*0.026,
		radial*(length*0.61)+Vector3.yAxis*0.053,
	}
	local ids: {number}={}
	for _,p in points do table.insert(ids,v(p)) end
	for j=1,6 do
		local k=j%6+1
		if (points[k]-points[j]):Cross(points[7]-points[j]).Y>0 then
			mesh:AddTriangle(ids[j],ids[k],ids[7])
		else
			mesh:AddTriangle(ids[k],ids[j],ids[7])
		end
	end
end
local result,content=AssetService:CreateDataModelContentAsync(Content.fromObject(mesh))
assert(result==Enum.CreateContentResult.Success,"Could not create flower content")
local template=AssetService:CreateMeshPartAsync(content,{CollisionFidelity=Enum.CollisionFidelity.Box})
mesh:Destroy()
template.Name="SunnyFlowerPetalTemplate"
template.Anchored=true; template.CanCollide=false; template.CanTouch=false; template.CanQuery=false
template.CastShadow=false; template.DoubleSided=true; template.Material=Enum.Material.SmoothPlastic
template.Parent=ServerStorage
local count=0
for _,group in root:GetChildren() do
	local petals: {BasePart}={}
	local centers: {BasePart}={}
	for _,p in group:GetChildren() do
		if p:IsA("BasePart") and p.Name=="FlowerPetal" then table.insert(petals,p) end
		if p:IsA("BasePart") and p.Name=="FlowerCenter" then table.insert(centers,p) end
	end
	if #centers==0 or #petals~=#centers*5 then continue end
	local color=petals[1].Color
	for j,center in centers do
		local p=template:Clone()
		p.Name="FlowerCorolla"; p.Color=color
		p.CFrame=CFrame.new(center.Position)*CFrame.Angles(0,j*1.7,0)
		p.Parent=group
		count+=1
	end
	for _,p in petals do p:Destroy() end
end
root:SetAttribute("PetalMeshInstalled",true)
return count
