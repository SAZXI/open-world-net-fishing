--!strict
-- Build an isolated review lineup and reusable templates. Preserve the ground.
local assets = game:GetService("AssetService")
local storage = game:GetService("ServerStorage")
assert(not workspace:FindFirstChild("SunnyEnvironmentAssetLineup"), "Lineup already exists")
assert(not storage:FindFirstChild("SunnyEnvironmentKit"), "Kit already exists")

local kit = Instance.new("Folder")
kit.Name = "SunnyEnvironmentKit"
local lineup = Instance.new("Folder")
lineup.Name = "SunnyEnvironmentAssetLineup"
local V = Vector3.new
local rgb = Color3.fromRGB
local rng = Random.new(1817)

type Shape = {
	mesh: EditableMesh,
	colors: {[string]: number},
	shift: number,
}
local function shape(shift: number): Shape
	local m = assets:CreateEditableMesh()
	assert(m, "Editable mesh unavailable")
	return {mesh=m, colors={}, shift=shift}
end
local function face(s: Shape, a: Vector3, b: Vector3, c: Vector3, col: Color3, two: boolean?)
	local offset = V(0, -s.shift, 0)
	local i = s.mesh:AddVertex(a+offset)
	local j = s.mesh:AddVertex(b+offset)
	local k = s.mesh:AddVertex(c+offset)
	local key = tostring(col)
	local color = s.colors[key]
	if not color then color = s.mesh:AddColor(col, 1); s.colors[key] = color end
	local f = s.mesh:AddTriangle(i,j,k)
	s.mesh:SetFaceColors(f,{color,color,color})
	if two then
		local back = s.mesh:AddTriangle(k,j,i)
		s.mesh:SetFaceColors(back,{color,color,color})
	end
end
local function finish(s: Shape, name: string): MeshPart
	local result, content = assets:CreateDataModelContentAsync(Content.fromObject(s.mesh))
	assert(result == Enum.CreateContentResult.Success, "Could not create " .. name)
	local p = assets:CreateMeshPartAsync(content,{CollisionFidelity=Enum.CollisionFidelity.Box})
	s.mesh:Destroy()
	p.Name = name
	p.Color = Color3.new(1,1,1)
	p.Material = Enum.Material.Plastic
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.Parent = kit
	return p
end
local function tube(s: Shape, points: {Vector3}, radii: {number}, col: Color3, sides: number)
	local rings: {{Vector3}} = {}
	for n, p in points do
		rings[n] = {}
		for k=0,sides-1 do
			local a = 2*math.pi*k/sides
			rings[n][k+1] = p+V(math.cos(a)*radii[n],0,math.sin(a)*radii[n])
		end
	end
	for n=1,#rings-1 do
		for k=1,sides do
			local l=k%sides+1
			local a,b,c,d=rings[n][k],rings[n][l],rings[n+1][l],rings[n+1][k]
			local shade=col:Lerp(rgb(63,45,31),if k%3==0 then .18 else .03)
			face(s,a,d,c,shade); face(s,a,c,b,shade)
		end
	end
end
local function palm(name: string, h: number, bend: number, seed: number)
	local r=Random.new(seed)
	local s=shape(h/2)
	local points: {Vector3} = {}
	local radii: {number} = {}
	for n=0,10 do
		local t=n/10
		points[n+1]=V(bend*t*t,h*t,math.sin(t*2)*.35)
		radii[n+1]=(.65*(1-t)+.28*t)*(if n%2==0 then 1.08 else .94)
	end
	tube(s,points,radii,rgb(138,101,65),7)
	local top=points[#points]
	for n=0,8 do
		local angle=n*math.pi*2/9+r:NextNumber(-.12,.12)
		local dir=V(math.cos(angle),0,math.sin(angle))
		local side=V(-dir.Z,0,dir.X)
		local length=r:NextNumber(3.5,5.1)
		local col=({rgb(77,123,65),rgb(93,138,72),rgb(65,112,64)})[n%3+1]
		local last=top
		local left,right=top,top
		for k=1,5 do
			local t=k/5
			local mid=top+dir*(length*t)+V(0,math.sin(t*math.pi)*1.45-t*t*1.25,0)
			local width=math.sin(t*math.pi)*.85
			local l=mid+side*width-V(0,width*.38,0)
			local q=mid-side*width-V(0,width*.38,0)
			face(s,last,l,mid,col,true); face(s,last,left,l,col,true)
			face(s,last,mid,q,col:Lerp(rgb(44,83,47),.14),true)
			face(s,last,q,right,col,true)
			last,left,right=mid,l,q
		end
	end
	finish(s,name)
end
palm("Cove Palm",16,2.3,41)
palm("Shore Fan Palm",12,3.1,57)

local function tuft(name: string, h: number, spread: number, blades: number, seed: number, reed: boolean)
	local r=Random.new(seed)
	local s=shape(h/2)
	local palette={rgb(112,141,73),rgb(132,154,83),rgb(88,123,65)}
	for n=1,blades do
		local angle=r:NextNumber(0,math.pi*2)
		local dir=V(math.cos(angle),0,math.sin(angle))
		local side=V(-dir.Z,0,dir.X)
		local base=dir*r:NextNumber(0,spread*.23)
		local tall=h*r:NextNumber(.55,1.1)
		local tip=base+dir*r:NextNumber(spread*.35,spread)+V(0,tall,0)
		local mid=base+(tip-base)*.55+V(0,tall*.12,0)
		local width=r:NextNumber(.07,.15)*math.max(1,h*.7)
		local col=palette[n%3+1]
		face(s,base-side*width,mid-side*width*.65,mid,col,true)
		face(s,base-side*width,mid,base,col,true)
		face(s,base,mid,mid+side*width*.65,col,true)
		face(s,base,mid+side*width*.65,base+side*width,col,true)
		face(s,mid-side*width*.65,tip,mid,col,true)
		face(s,mid,tip,mid+side*width*.65,col,true)
		if reed and n%4==0 then
			local p=tip+V(0,.2,0)
			tube(s,{tip,p,p+V(0,.2,0)},{.045,.095,.01},rgb(159,124,69),5)
		end
	end
	finish(s,name)
end
tuft("Meadow Grass",.85,.65,13,10,false)
tuft("Coastal Grass",1.5,1.1,17,20,false)
tuft("Wind Grass",1.15,1.35,14,30,false)
tuft("Shore Reeds",2,1,12,40,true)

local function copyPart(src: Instance?, name: string)
	assert(src and src:IsA("BasePart"), "Missing source " .. name)
	local p=src:Clone()
	p.Name=name
	p.Anchored=true
	p.CanCollide=false
	p.CanTouch=false
	p.Parent=kit
end
local pines=workspace:FindFirstChild("SunnyPineVariants_10_14")
local trees=workspace:FindFirstChild("SunnyTreeReview_10_12")
local rocks=workspace:FindFirstChild("SunnyRockVariants_10_14")
assert(pines and trees and rocks, "Missing approved source variants")
for _,pair in {{"Original","Coastal Pine"},{"BroadCoastal","Broad Pine"},
	{"WindBent","Wind Pine"},{"YoungPine","Young Pine"}} do
	copyPart(pines:FindFirstChild(pair[1]),pair[2])
end
copyPart(trees:FindFirstChild("03_CoastalCanopy"),"Coastal Canopy")
for _,pair in {{"Original","Coastal Rock"},{"SandstoneShelf","Sandstone Shelf"},
	{"SplitOutcrop","Split Outcrop"},{"ShoreBoulders","Shore Boulders"}} do
	copyPart(rocks:FindFirstChild(pair[1]),pair[2])
end
local ref=storage:FindFirstChild("MapAssetReferences")
local rockRoot=if ref then ref:FindFirstChild("Low Poly Rocks") else nil
local small: BasePart? = nil
if rockRoot then
	for _,d in rockRoot:GetDescendants() do if d:IsA("BasePart") then small=d;break end end
end
if small then copyPart(small,"Small Stone") end

local function part(name: string, size: Vector3, cf: CFrame, col: Color3): Part
	local p=Instance.new("Part")
	p.Name=name;p.Size=size;p.CFrame=cf;p.Color=col
	p.Material=Enum.Material.SmoothPlastic;p.Anchored=true
	p.Parent=lineup
	return p
end
local rows={
	{z=-42,names={"Coastal Pine","Broad Pine","Wind Pine","Young Pine","Coastal Canopy","Cove Palm","Shore Fan Palm"}},
	{z=0,names={"Meadow Grass","Coastal Grass","Wind Grass","Shore Reeds"}},
	{z=42,names={"Coastal Rock","Sandstone Shelf","Split Outcrop","Shore Boulders","Small Stone"}},
}
for _,row in rows do
	for i,name in row.names do
		local x=6500+(i-(#row.names+1)/2)*28
		local z=row.z
		local pad=part("Review Pad",V(25,1,25),CFrame.new(x,-.5,z),rgb(116,140,82))
		pad.CanTouch=false
		local src=kit:FindFirstChild(name)
		if src and src:IsA("BasePart") then
			local item=src:Clone()
			item.Name=name
			item.CFrame=CFrame.new(x,item.Size.Y/2-.2,z)
			item.Parent=lineup
		end
		local sign=part("Label",V(23,2.7,.4),CFrame.new(x,1.3,z+11.5),rgb(53,70,54))
		sign.CanCollide=false
		local gui=Instance.new("SurfaceGui")
		gui.Face=Enum.NormalId.Back
		gui.CanvasSize=Vector2.new(460,54)
		gui.SizingMode=Enum.SurfaceGuiSizingMode.FixedSize
		gui.Parent=sign
		local label=Instance.new("TextLabel")
		label.Size=UDim2.fromScale(1,1);label.BackgroundTransparency=1
		label.Text=name;label.TextColor3=rgb(241,231,193)
		label.Font=Enum.Font.GothamMedium;label.TextScaled=true
		label.Parent=gui
	end
end
kit.Parent=storage
lineup.Parent=workspace
return "Created " .. #kit:GetChildren() .. " templates at " .. kit:GetFullName() .. " | " .. lineup:GetFullName()
