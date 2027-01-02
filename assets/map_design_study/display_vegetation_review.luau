--!strict
-- Studio Edit only. Temporary isolated review gallery.
local RunService=game:GetService("RunService")
local ServerStorage=game:GetService("ServerStorage")
assert(not RunService:IsRunning())
assert(not workspace:FindFirstChild("VegetationReviewDisplay"))
local refs=ServerStorage:WaitForChild("MapAssetReferences")
local entries: {{name: string, source: Instance}}={}
for _,p in refs:WaitForChild("Low Poly Pine Tree Set"):GetChildren() do
	if p:IsA("Model") then table.insert(entries,{name=p.Name,source=p}) end
end
table.sort(entries,function(a,b) return a.name<b.name end)
table.insert(entries,{name="Coastal Canopy",source=ServerStorage.ApprovedTreeTemplates.CoastalCanopy})
for _,p in ServerStorage.SunnyAdditionalPineMeshes:GetChildren() do
	table.insert(entries,{name="Coastal "..p.Name,source=p})
end
table.insert(entries,{name="Creator Grass",source=refs["Low Poly Grass Mesh"]["Low-Poly Grass"]})
for _,name in {"GrassA","GrassB","GrassC"} do
	table.insert(entries,{name=name,source=ServerStorage.HorizonCoverTemplates18:WaitForChild(name)})
end
table.insert(entries,{name="Coastal Shrub",source=ServerStorage.SunnyShrubTemplate})
local root=Instance.new("Folder");root.Name="VegetationReviewDisplay"
local origin=Vector3.new(0,120,3000)
local function pad(name: string,size: Vector3,cf: CFrame,color: Color3): Part
	local p=Instance.new("Part");p.Name=name;p.Size=size;p.CFrame=cf;p.Color=color
	p.Material=Enum.Material.SmoothPlastic;p.Anchored=true;p.Parent=root
	return p
end
pad("ReviewFloor",Vector3.new(128,1,128),CFrame.new(origin-Vector3.yAxis*1.5),Color3.fromRGB(55,68,65))
for i,e in entries do
	local col=(i-1)%4
	local row=math.floor((i-1)/4)
	local pos=origin+Vector3.new((col-1.5)*30,0,(row-1.5)*30)
	pad("Pad_"..i,Vector3.new(27,0.6,27),CFrame.new(pos-Vector3.yAxis*0.4),Color3.fromRGB(101,125,91))
	local clone=e.source:Clone()
	for _,p in clone:GetDescendants() do
		if p:IsA("LuaSourceContainer") then p:Destroy()
		elseif p:IsA("BasePart") then p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false end
	end
	if clone:IsA("Model") then
		local _,size=clone:GetBoundingBox()
		clone:ScaleTo(clone:GetScale()*math.min(1,19/size.Y))
		local box,sz=clone:GetBoundingBox()
		clone:PivotTo(CFrame.new(pos+Vector3.yAxis*sz.Y/2)*box:Inverse()*clone:GetPivot())
	elseif clone:IsA("BasePart") then
		local scale=math.min(2,19/clone.Size.Y)
		clone.Size*=scale;clone.CFrame=CFrame.new(pos+Vector3.yAxis*clone.Size.Y/2)
		clone.Anchored=true;clone.CanCollide=false;clone.CanTouch=false;clone.CanQuery=false
	end
	clone.Parent=root
	local anchor=pad("LabelAnchor",Vector3.one*0.1,CFrame.new(pos+Vector3.new(0,1,10)),Color3.new())
	anchor.Transparency=1;anchor.CanCollide=false;anchor.CanQuery=false;anchor.CanTouch=false
	local label=Instance.new("BillboardGui");label.Size=UDim2.fromOffset(160,28);label.AlwaysOnTop=true;label.MaxDistance=500;label.Parent=anchor
	local text=Instance.new("TextLabel");text.Size=UDim2.fromScale(1,1);text.BackgroundColor3=Color3.fromRGB(35,48,45)
	text.BackgroundTransparency=0.1;text.TextColor3=Color3.fromRGB(245,235,210);text.TextSize=15;text.Text=e.name;text.Parent=label
end
root.Parent=workspace
return #entries
