--!strict
-- Review copies of the imported map assets. Originals stay in ServerStorage.
local storage=game:GetService("ServerStorage")
assert(not workspace:FindFirstChild("ImportedMapAssetGallery"),"Gallery already exists")
local ground=storage:FindFirstChild("GroundSurfaceReferences")
local maps=storage:FindFirstChild("MapAssetReferences")
assert(ground and maps,"Missing imported references")
local gallery=Instance.new("Folder")
gallery.Name="ImportedMapAssetGallery"
local V=Vector3.new
local rgb=Color3.fromRGB
local items={
	{ground,"Seamless Low-Poly Green Grass Texture"},
	{ground,"Low Poly Grass Texture"},
	{ground,"Green Grass low poly texture"},
	{ground,"Cartoon dirt texture"},
	{ground,"Sand"},
	{ground,"Low-Poly Terrain Pack (Textured)"},
	{maps,"Stylized Terrain Kit"},
	{maps,"Low Poly Mountain Terrain Pack"},
	{maps,"Nature Kit - Cliffs Rocks and Trees"},
	{maps,"Low Poly Pine Tree Set"},
	{maps,"Tropical Trees Pack Low Poly"},
	{maps,"Low Poly Grass Mesh"},
	{maps,"Low Poly Rocks"},
	{maps,"Beach Terrain"},
}
local function block(parent: Instance,name: string,size: Vector3,cf: CFrame,col: Color3): Part
	local p=Instance.new("Part")
	p.Name=name;p.Size=size;p.CFrame=cf;p.Color=col
	p.Material=Enum.Material.SmoothPlastic;p.Anchored=true
	p.CanTouch=false;p.CanCollide=false;p.Parent=parent
	return p
end
for i,entry in items do
	-- Terrain surfaces rejected during the visual review.
	if i <= 6 or i == 8 then continue end
	local root=entry[1] :: Instance
	local name=entry[2] :: string
	local src=root:FindFirstChild(name)
	assert(src,"Missing " .. name)
	local x=6800+((i-1)%5-2)*34
	local z=math.floor((i-1)/5)*36-36
	local card=Instance.new("Folder")
	card.Name=string.format("%02d %s",i,name)
	card.Parent=gallery
	block(card,"Review Pad",V(31,1,30),CFrame.new(x,-.5,z),rgb(116,140,82))
	if src:IsA("Decal") then
		local board=block(card,"Texture Board",V(23,15,.5),CFrame.new(x,8,z-2),rgb(53,70,54))
		local gui=Instance.new("SurfaceGui")
		gui.Face=Enum.NormalId.Back
		gui.CanvasSize=Vector2.new(920,600)
		gui.SizingMode=Enum.SurfaceGuiSizingMode.FixedSize
		gui.Parent=board
		local img=Instance.new("ImageLabel")
		img.Size=UDim2.fromScale(1,1);img.BackgroundTransparency=1
		img.Image=src.Texture;img.ScaleType=Enum.ScaleType.Fit
		img.Parent=gui
	elseif src:IsA("Model") then
		local model=src:Clone()
		for _,d in model:GetDescendants() do
			if d:IsA("LuaSourceContainer") then d:Destroy()
			elseif d:IsA("BasePart") then
				d.Anchored=true;d.CanCollide=false;d.CanTouch=false
			end
		end
		local _,size=model:GetBoundingBox()
		local factor=math.min(25/math.max(size.X,.01),19/math.max(size.Y,.01),23/math.max(size.Z,.01))
		model:ScaleTo(model:GetScale()*factor)
		local cf,sz=model:GetBoundingBox()
		local delta=V(x-cf.Position.X,.05-(cf.Position.Y-sz.Y/2),z-2-cf.Position.Z)
		model:PivotTo(CFrame.new(delta)*model:GetPivot())
		model.Parent=card
	end
	local sign=block(card,"Label",V(29,2.8,.4),CFrame.new(x,1.35,z+14),rgb(53,70,54))
	local gui=Instance.new("SurfaceGui")
	gui.Face=Enum.NormalId.Back;gui.CanvasSize=Vector2.new(580,56)
	gui.SizingMode=Enum.SurfaceGuiSizingMode.FixedSize;gui.Parent=sign
	local label=Instance.new("TextLabel")
	label.Size=UDim2.fromScale(1,1);label.BackgroundTransparency=1
	label.Text=if i==9 then "Nature Kit - Rocks and Trees" elseif i==14 then "Beach Terrain - Palms" else name
	label.TextColor3=rgb(241,231,193)
	label.Font=Enum.Font.GothamMedium;label.TextScaled=true;label.Parent=gui
end
gallery.Parent=workspace
return gallery:GetFullName() .. " | " .. #gallery:GetChildren() .. " previews"
