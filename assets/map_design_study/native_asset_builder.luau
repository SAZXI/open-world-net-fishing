--!strict
-- Studio Edit. Builds persistent, colored solid-model templates from procedural triangles.
-- This adapter implements the small subset of the editable-mesh interface used by the
-- map's plant and rock generators. It never uploads assets.
local geometry=game:GetService("GeometryService")
local storage=game:GetService("ServerStorage")
local scratch=storage:FindFirstChild("NativeTemplateScratch") or Instance.new("Folder")
scratch.Name="NativeTemplateScratch";scratch.Parent=storage
local NativeAsset={}
local Mesh={}
Mesh.__index=Mesh
function NativeAsset:CreateEditableMesh()
	return setmetatable({vertices={},colors={},faces={}},Mesh)
end
function Mesh:AddVertex(p:Vector3):number
	table.insert(self.vertices,p);return #self.vertices
end
function Mesh:AddColor(c:Color3,_alpha:number):number
	table.insert(self.colors,c);return #self.colors
end
function Mesh:AddTriangle(a:number,b:number,c:number):number
	table.insert(self.faces,{a,b,c,color=1});return #self.faces
end
function Mesh:SetFaceColors(face:number,colors:{number})
	self.faces[face].color=colors[1]
end
function Mesh:AddNormal(_n:Vector3?):number return 1 end
function Mesh:SetFaceNormals(_face:number,_normals:{number}) end
function Mesh:Destroy() end
function NativeAsset:CreateDataModelContentAsync(mesh)
	return Enum.CreateContentResult.Success,mesh
end
local function merge(parts:{BasePart}):BasePart
	local anchor=Instance.new("Part")
	anchor.Size=Vector3.new(.05,.05,.05)
	anchor.CFrame=CFrame.identity
	anchor.Color=Color3.fromRGB(100,110,68)
	anchor.Material=Enum.Material.SmoothPlastic
	anchor.Anchored=true
	anchor.Parent=scratch
	local result=geometry:UnionAsync(anchor,parts,{SplitApart=false,CollisionFidelity=Enum.CollisionFidelity.Box})
	anchor:Destroy()
	assert(#result==1 and result[1]:IsA("BasePart"),"Template union failed")
	local p=result[1] :: BasePart
	if p:IsA("PartOperation") then p.UsePartColor=false end
	p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false
	return p
end
function NativeAsset:CreateMeshPartAsync(mesh,_options)
	local group:{BasePart}={}
	local batches:{BasePart}={}
	local thickness=.06
	local function flush()
		if #group==0 then return end
		local merged=merge(group)
		for _,p in group do p:Destroy() end
		table.clear(group)
		merged.Parent=scratch
		table.insert(batches,merged)
	end
	for n,f in mesh.faces do
		local a,b,c=mesh.vertices[f[1]],mesh.vertices[f[2]],mesh.vertices[f[3]]
		local normal=(c-a):Cross(b-a)
		if normal.Magnitude<.0005 then continue end
		normal=normal.Unit
		local ab,ac,bc=(b-a).Magnitude,(c-a).Magnitude,(c-b).Magnitude
		if ab>ac and ab>bc then c,a=a,c elseif ac>bc and ac>ab then a,b=b,a end
		local right=(c-a):Cross(b-a).Unit
		local back=(c-b).Unit
		local up=back:Cross(right).Unit
		local height=math.abs((a-b):Dot(up))
		local col=mesh.colors[f.color] or Color3.new(1,1,1)
		local function wedge(width:number,center:Vector3,r:Vector3,u:Vector3,k:Vector3)
			if width<.035 or height<.035 then return end
			local p=Instance.new("WedgePart")
			p.Size=Vector3.new(thickness,height,width)
			p.CFrame=CFrame.fromMatrix(center-normal*thickness/2,r,u,k)
			p.Color=col;p.Material=Enum.Material.SmoothPlastic
			p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false
			p.Parent=scratch
			table.insert(group,p)
		end
		wedge(math.abs((b-a):Dot(back)),(a+b)/2,right,up,back)
		wedge(math.abs((c-a):Dot(back)),(a+c)/2,-right,up,-back)
		if #group>=64 then flush() end
		if n%256==0 then task.wait() end
	end
	flush()
	assert(#batches>0,"Empty template")
	while #batches>32 do
		local nextBatch:{BasePart}={}
		for i=1,#batches,32 do
			local subset:{BasePart}={}
			for j=i,math.min(i+31,#batches) do table.insert(subset,batches[j]) end
			local p=merge(subset)
			for _,v in subset do v:Destroy() end
			p.Parent=scratch
			table.insert(nextBatch,p)
		end
		batches=nextBatch
		task.wait()
	end
	local result=merge(batches)
	for _,p in batches do p:Destroy() end
	return result
end
