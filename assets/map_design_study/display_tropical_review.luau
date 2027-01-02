--!strict
-- Studio Edit. Add the other imported tree pack to the isolated review area.
local RunService=game:GetService("RunService")
local ServerStorage=game:GetService("ServerStorage")
assert(not RunService:IsRunning())
local root=workspace:WaitForChild("VegetationReviewDisplay")
assert(not root:FindFirstChild("TropicalReview"))
local pack=ServerStorage.MapAssetReferences["Tropical Trees Pack Low Poly"]:FindFirstChildOfClass("Model")
assert(pack)
local models: {Model}={}
for _,p in pack:GetChildren() do if p:IsA("Model") then table.insert(models,p) end end
table.sort(models,function(a,b) return a:GetPivot().Position.X<b:GetPivot().Position.X end)
local group=Instance.new("Folder");group.Name="TropicalReview"
local origin=Vector3.new(155,120,3000)
local function block(name: string,size: Vector3,cf: CFrame,color: Color3): Part
	local p=Instance.new("Part");p.Name=name;p.Size=size;p.CFrame=cf;p.Color=color
	p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.Parent=group
	return p
end
local function plaque(pos: Vector3,name: string)
	local p=block("Label",Vector3.new(19,0.12,3),CFrame.new(pos),Color3.fromRGB(35,48,45))
	local gui=Instance.new("SurfaceGui");gui.Face=Enum.NormalId.Top;gui.CanvasSize=Vector2.new(380,60);gui.Parent=p
	local text=Instance.new("TextLabel");text.Size=UDim2.fromScale(1,1);text.BackgroundTransparency=1
	text.TextColor3=Color3.fromRGB(245,235,210);text.TextScaled=true;text.Text=name;text.Parent=gui
end
block("ReviewFloor",Vector3.new(138,1,112),CFrame.new(origin-Vector3.yAxis*1.5),Color3.fromRGB(55,68,65))
for i,source in models do
	local pos=origin+Vector3.new(((i-1)%5-2)*26,0,(math.floor((i-1)/5)-1.5)*26)
	block("Pad_"..i,Vector3.new(23,0.6,23),CFrame.new(pos-Vector3.yAxis*0.4),Color3.fromRGB(101,125,91))
	local model=source:Clone()
	for _,p in model:GetDescendants() do
		if p:IsA("LuaSourceContainer") then p:Destroy()
		elseif p:IsA("BasePart") then p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false end
	end
	local _,size=model:GetBoundingBox()
	model:ScaleTo(model:GetScale()*math.min(20/size.Y,21/math.max(size.X,size.Z)))
	local box,sz=model:GetBoundingBox()
	model:PivotTo(CFrame.new(pos+Vector3.yAxis*sz.Y/2)*box:Inverse()*model:GetPivot())
	model.Name="Tropical_"..i;model.Parent=group
	plaque(pos+Vector3.new(0,0.02,9.5),"Tropical "..i)
end
group.Parent=root
return #models
