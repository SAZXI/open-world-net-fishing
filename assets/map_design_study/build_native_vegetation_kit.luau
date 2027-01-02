--!strict
-- Run in Studio Edit to create the persistent vegetation templates.
-- This uses native CSG and does not upload assets.
local storage=game:GetService("ServerStorage")
assert(not storage:FindFirstChild("NativeVegetationKit"),"Kit already exists")
local kit=Instance.new("Folder");kit.Name="NativeVegetationKit";kit.Parent=storage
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


do
--!strict
-- Studio Edit review only. Each variant shares the approved coastal pine style.
local AssetService=NativeAsset
local gallery=Instance.new("Folder")
gallery.Name="SunnyPineVariants_10_14"
local V=Vector3.new
local function makePine(kind: number): MeshPart
    local mesh = AssetService:CreateEditableMesh()
    assert(mesh, "Editable mesh allocation failed")
    local rng = Random.new(2149)
    local function rgb(r: number,g: number,b: number): Color3
        return Color3.fromRGB(r,g,b)
    end
    local palette = {
        rgb(111,76,48), rgb(143,99,59), rgb(170,123,76), rgb(126,86,54),
        rgb(55,94,45), rgb(72,115,49), rgb(89,135,54), rgb(110,151,65),
        rgb(130,166,77), rgb(150,179,91), rgb(98,140,57),
    }
    local colors: {number} = {}
    for _,c in palette do table.insert(colors,mesh:AddColor(c,1)) end
    local function triangle(a: number,b: number,c: number,color: number)
        local f=mesh:AddTriangle(a,b,c)
        local col=colors[color]
        mesh:SetFaceColors(f,{col,col,col})
        local n=mesh:AddNormal()
        mesh:SetFaceNormals(f,{n,n,n})
    end
    local function vertex(p: Vector3): number
        -- Center the mesh around its bounding box for predictable Studio placement.
        return mesh:AddVertex(p-Vector3.new(0,8,0))
    end
    local function limb(points: {Vector3},radii: {number})
        local rows: {{number}}={}
        for k,p in points do
            local axis: Vector3
            if k==1 then axis=(points[2]-p).Unit
            elseif k==#points then axis=(p-points[k-1]).Unit
            else axis=(points[k+1]-points[k-1]).Unit end
            local guide=if math.abs(axis.Z)>.9 then Vector3.xAxis else Vector3.zAxis
            local u=axis:Cross(guide).Unit
            local v=axis:Cross(u).Unit
            local row: {number}={}
            for j=0,7 do
                local t=j*math.pi/4
                local r=radii[k]*(1+.09*math.sin(j*2.3))
                table.insert(row,vertex(p+(u*math.cos(t)+v*math.sin(t))*r))
            end
            table.insert(rows,row)
        end
        for k=1,#rows-1 do
            for j=1,8 do
                local q=j%8+1
                local col=({2,3,2,4,1,4,2,3})[j]
                triangle(rows[k][j],rows[k][q],rows[k+1][q],col)
                triangle(rows[k][j],rows[k+1][q],rows[k+1][j],col)
            end
        end
    end

    local height=({1, .79, 1.05, .72})[kind]
    local spread=({1, 1.15, .82, 1.26})[kind]
    local lean=({0, -.8, -2.2, .65})[kind]
    limb({V(0,-.3,0),V(-.2,1.8,.1),V(.1,5*height,0),
        V(lean*.4,9*height,-.1),V(lean*.8,13*height,-.1),V(lean,16.5*height,0)},
        {1,.65,.48,.35,.22,.06})
    for i=0,5 do
        local a=i*math.pi/3+.3
        local d=V(math.cos(a),0,math.sin(a))
        limb({V(0,1,0),d*.85+Vector3.yAxis*.22,d*1.55-Vector3.yAxis*.12},{.36,.28,.07})
    end
    local tiers={{4.7,4.35,3.8},{7,3.85,3.6},{9.2,3.24,3.35},
        {11.3,2.66,3.05},{13.2,2.02,2.75},{15,1.28,2.15}}
    for n,tier in tiers do
        local y,r,h=tier[1]*height,tier[2]*spread,tier[3]*height
        local center=V(lean*(tier[1]/16)^1.5,y,0)
        local rows: {{number}}={}
        local count=18
        for k=1,3 do
            local row: {number}={}
            for j=0,count-1 do
                local a=j*math.pi*2/count+n*.41
                local notch=if j%2==0 then 1 else .82
                local radius=if k==1 then r*notch*(1+.10*math.sin(j*2.1+n))
                    elseif k==2 then r*.62*(1+.07*math.sin(j*2.1+n)) else r*.25
                local dy=if k==1 then (if j%2==0 then -.22 else .27)+.15*math.sin(j*1.7+n)
                    elseif k==2 then h*.44 else h*.78
                local wind=if kind==3 then 1+.19*math.cos(a) else 1
                table.insert(row,vertex(center+V(math.cos(a)*radius*wind,dy,math.sin(a)*radius)))
            end
            table.insert(rows,row)
        end
        for k=1,2 do
            for j=1,count do
                local q=j%count+1
                local col=if k==1 then (if j%3==0 then 8 else 7) else (if j%3==0 then 9 else 8)
                triangle(rows[k][j],rows[k+1][q],rows[k][q],col)
                triangle(rows[k][j],rows[k+1][j],rows[k+1][q],col)
            end
        end
        local apex=vertex(center+V(-.10,h,0))
        local underside=vertex(center+Vector3.yAxis*.38)
        for j=1,count do
            local q=j%count+1
            triangle(rows[3][j],apex,rows[3][q],9)
            triangle(rows[1][q],underside,rows[1][j],5)
        end
    end
    local result,content=AssetService:CreateDataModelContentAsync(mesh)
    assert(result==Enum.CreateContentResult.Success,"Could not freeze pine")
    local part=AssetService:CreateMeshPartAsync(content)
    part.Color=Color3.new(1,1,1);part.Material=Enum.Material.SmoothPlastic
    part.Anchored=true;part.CanCollide=false;part.CanTouch=false;part.CanQuery=false
    mesh:Destroy()
    return part
end

for kind=1,4 do local p=makePine(kind);p.Name=({"Coastal Pine","Broad Pine","Wind Pine","Young Pine"})[kind];p.Parent=kit;task.wait() end
end
do
--!strict
-- Studio Edit review gallery for coastal rock silhouettes.
local AssetService=NativeAsset
local gallery=Instance.new("Folder");gallery.Name="SunnyRockVariants_10_14"
local V=Vector3.new
local function makeRock(kind: number): MeshPart
local mesh=AssetService:CreateEditableMesh()
assert(mesh,"Could not allocate rock mesh")
local rng=Random.new(1013+kind*19)
local V=Vector3.new
local palette={
    Color3.fromRGB(98,89,72), Color3.fromRGB(121,111,91),
    Color3.fromRGB(143,133,111), Color3.fromRGB(158,148,124),
    Color3.fromRGB(175,164,140), Color3.fromRGB(130,121,102),
    Color3.fromRGB(117,133,82), Color3.fromRGB(133,146,91),
}
local colors: {number}={}
for _,c in palette do table.insert(colors,mesh:AddColor(c,1)) end
type Point={id: number, pos: Vector3}
local function point(p: Vector3): Point
    return {id=mesh:AddVertex(p-V(0,4,0)),pos=p}
end
local function tri(a: Point,b: Point,c: Point,col: number)
    local n=(b.pos-a.pos):Cross(c.pos-a.pos)
    if n.Magnitude<.001 then return end
    local f=mesh:AddTriangle(a.id,b.id,c.id)
    local normal=mesh:AddNormal(n.Unit)
    mesh:SetFaceNormals(f,{normal,normal,normal})
    local color=colors[col]
    mesh:SetFaceColors(f,{color,color,color})
end
local function rock(center: Vector3,scale: Vector3,angle: number,lichen: boolean)
    local count=8
    local rot=CFrame.Angles(0,angle,0)
    local radial: {number}={}
    local angles: {number}={}
    for j=1,count do
        radial[j]=rng:NextNumber(.86,1.12)
        angles[j]=(j-1)*math.pi*2/count+rng:NextNumber(-.10,.10)
    end
    local rows: {{Point}}={}
    -- A shallow, irregular weathering seam runs through the lower face.
    local levels=if kind==2 then
        {{-.08,.88,0},{.18,1,0},{.25,.98,0},{.70,.88,.08},{.94,.70,.16}}
        elseif kind==3 then
        {{-.08,.80,0},{.22,1,0},{.28,.97,0},{.62,.67,.24},{.94,.25,.42}}
        elseif kind==4 then
        {{-.08,.70,0},{.22,1,0},{.32,.98,0},{.67,.80,.02},{.91,.39,.03}}
        else {{-.08,.82,0},{.20,1,0},{.27,.98,0},{.64,.78,.16},{.91,.57,.28}}
    for k,level in levels do
        local row: {Point}={}
        for j=1,count do
            local a=angles[j];local r=radial[j]*level[2]
            local uneven=math.sin(a*2+.6)*.045+math.cos(a*3)*.028
            local localPos=V((math.cos(a)*r+level[3])*scale.X,
                (level[1]+uneven+math.cos(a)*.10*level[1])*scale.Y,math.sin(a)*r*scale.Z)
            table.insert(row,point(center+rot:VectorToWorldSpace(localPos)))
        end
        table.insert(rows,row)
    end
    for k=1,#rows-1 do
        for j=1,count do
            local q=j%count+1
            local col=if k==1 then 2 elseif k==2 then 3 elseif k==3 then (if j%3==0 then 2 else 3) else (if j%3==0 then 3 else 4)
            local alt=if k==2 then col else math.clamp(col+(if j%2==0 then 0 else -1),1,5)
            tri(rows[k][j],rows[k+1][j],rows[k+1][q],col)
            tri(rows[k][j],rows[k+1][q],rows[k][q],alt)
        end
    end
    local summit=point(center+rot:VectorToWorldSpace(V(scale.X*.17,scale.Y*.96,0)))
    local bottom=point(center-V(0,scale.Y*.10,0))
    for j=1,count do
        local q=j%count+1
        local col=if lichen and j>=2 and j<=4 then 7+(j%2) else 4+(j%2)
        tri(rows[5][j],summit,rows[5][q],col)
        tri(rows[1][q],bottom,rows[1][j],1)
    end
end

    if kind==1 then
        rock(V(-1,0,0),V(7,5.8,4.5),.23,true)
        rock(V(5,0,1.8),V(3.5,3.7,3),-.45,true)
        rock(V(-5.5,0,3),V(3.1,3,2.6),.8,false)
        rock(V(1.2,0,4.1),V(2.1,1.8,1.6),.2,false)
        rock(V(-7.7,0,1),V(1.5,1.5,1.4),1.2,false)
    elseif kind==2 then
        rock(V(-1,0,-1),V(8,3.8,4),.13,true)
        rock(V(2,0,2.6),V(5.8,2.1,2.5),-.13,false)
        rock(V(-6.8,0,2),V(2.6,1.6,2),.8,false)
    elseif kind==3 then
        rock(V(-2,0,0),V(4.8,7.5,3.9),.5,true)
        rock(V(3,0,-.7),V(3.5,5.5,3.2),-.4,false)
        rock(V(1,0,3),V(3.3,2.5,2.4),.9,false)
        rock(V(-6,0,2.3),V(2.4,2,2),.1,false)
    else
        rock(V(-3,0,0),V(4.8,4.8,3.8),.3,true)
        rock(V(3,0,1.0),V(4.1,3.6,3.4),1.3,false)
        rock(V(0,0,4),V(2.8,2.5,2.4),.6,false)
        rock(V(-6.8,0,3),V(1.9,1.6,1.7),.9,false)
    end
    local result,content=AssetService:CreateDataModelContentAsync(mesh)
    assert(result==Enum.CreateContentResult.Success,"Could not freeze rock")
    local part=AssetService:CreateMeshPartAsync(content)
    part.Color=Color3.new(1,1,1);part.Material=Enum.Material.SmoothPlastic
    part.Anchored=true;part.CanCollide=false;part.CanTouch=false;part.CanQuery=false
    mesh:Destroy()
    return part
end

for kind=1,4 do local p=makeRock(kind);p.Name=({"Coastal Rock","Sandstone Shelf","Split Outcrop","Shore Boulders"})[kind];p.Parent=kit;task.wait() end
end
do
--!strict
-- Build an isolated review lineup and reusable templates. Preserve the ground.
local assets = NativeAsset
local storage = game:GetService("ServerStorage")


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
	local result, content = assets:CreateDataModelContentAsync(s.mesh)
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


end
do
--!strict
-- Studio Edit. Rebuild the coastal canopy with persistent DataModel mesh content.
local AssetService = NativeAsset
local storage = game:GetService("ServerStorage")
local mesh = AssetService:CreateEditableMesh()
assert(mesh, "Editable mesh allocation failed")
local rng = Random.new(2149)
local function rgb(r: number,g: number,b: number): Color3
    return Color3.fromRGB(r,g,b)
end
local palette = {
    rgb(111,76,48), rgb(143,99,59), rgb(170,123,76), rgb(126,86,54),
    rgb(50,91,49), rgb(65,111,52), rgb(80,128,57), rgb(101,144,65),
    rgb(122,157,74), rgb(145,172,86), rgb(92,134,58),
}
local colors: {number} = {}
for _,c in palette do table.insert(colors,mesh:AddColor(c,1)) end
local function triangle(a: number,b: number,c: number,color: number)
    local f=mesh:AddTriangle(a,b,c)
    local col=colors[color]
    mesh:SetFaceColors(f,{col,col,col})
    local n=mesh:AddNormal()
    mesh:SetFaceNormals(f,{n,n,n})
end
local function vertex(p: Vector3): number
    -- Center the mesh around its bounding box for predictable Studio placement.
    return mesh:AddVertex(p-Vector3.new(0,8,0))
end
local function limb(points: {Vector3},radii: {number})
    local rows: {{number}}={}
    for k,p in points do
        local axis: Vector3
        if k==1 then axis=(points[2]-p).Unit
        elseif k==#points then axis=(p-points[k-1]).Unit
        else axis=(points[k+1]-points[k-1]).Unit end
        local guide=if math.abs(axis.Z)>.9 then Vector3.xAxis else Vector3.zAxis
        local u=axis:Cross(guide).Unit
        local v=axis:Cross(u).Unit
        local row: {number}={}
        for j=0,7 do
            local t=j*math.pi/4
            local r=radii[k]*(1+.09*math.sin(j*2.3))
            table.insert(row,vertex(p+(u*math.cos(t)+v*math.sin(t))*r))
        end
        table.insert(rows,row)
    end
    for k=1,#rows-1 do
        for j=1,8 do
            local q=j%8+1
            local col=({2,3,2,4,1,4,2,3})[j]
            triangle(rows[k][j],rows[k][q],rows[k+1][q],col)
            triangle(rows[k][j],rows[k+1][q],rows[k+1][j],col)
        end
    end
end
local V=Vector3.new
limb({V(0,-.3,0),V(-.35,1.8,.15),V(.1,4.4,0),V(-.4,7.1,-.3),V(.3,10.6,-.6)},
    {1.25,.83,.64,.47,.19})
for i=0,5 do
    local t=i*math.pi/3+.3
    local d=V(math.cos(t),0,math.sin(t))
    limb({V(0,1.3,0),d*1.1+Vector3.yAxis*.35,d*2.0-Vector3.yAxis*.15},{.47,.38,.08})
end
local branches={
    {V(-.1,3.4,0),V(-2.1,5.6,.4),V(-4.2,7.3,1.0),V(-5.0,9.0,1.2)},
    {V(.0,4.3,0),V(2.0,6.0,.4),V(3.8,7.4,1.0),V(4.8,9.1,1.5)},
    {V(-.3,5.7,-.1),V(-1.0,7.0,-2),V(-1.8,8.2,-3.8),V(-2.3,10,-4.3)},
    {V(-.3,6.1,-.2),V(1.4,7.3,-2),V(3.1,8.8,-3.1)},
    {V(-2.1,5.6,.4),V(-3.5,7.1,2.3),V(-3.8,9.0,3.4)},
    {V(2,6,.4),V(2.5,7.5,2.7),V(2.2,9.3,3.8)},
}
for _,b in branches do
    if #b==4 then limb(b,{.43,.34,.22,.10})
    else limb(b,{.26,.18,.07}) end
end
-- An icosahedron supplies irregular, faceted volumes for the leaf masses.
local phi=(1+math.sqrt(5))/2
local ico={V(-1,phi,0),V(1,phi,0),V(-1,-phi,0),V(1,-phi,0),
    V(0,-1,phi),V(0,1,phi),V(0,-1,-phi),V(0,1,-phi),
    V(phi,0,-1),V(phi,0,1),V(-phi,0,-1),V(-phi,0,1)}
for i,p in ico do ico[i]=p.Unit end
local tris={
    {1,12,6},{1,6,2},{1,2,8},{1,8,11},{1,11,12},
    {2,6,10},{6,12,5},{12,11,3},{11,8,7},{8,2,9},
    {4,10,5},{4,5,3},{4,3,7},{4,7,9},{4,9,10},
    {5,10,6},{3,5,12},{7,3,11},{9,7,8},{10,9,2},
}
local function icoGeometry(subdivide: boolean): ({Vector3},{{number}})
    local verts=table.clone(ico)
    local faces: {{number}}={}
    if not subdivide then return verts,tris end
    local cache: {[string]: number}={}
    local function midpoint(a: number,b: number): number
        local key=tostring(math.min(a,b))..":"..tostring(math.max(a,b))
        if cache[key] then return cache[key] end
        table.insert(verts,(verts[a]+verts[b]).Unit)
        cache[key]=#verts
        return #verts
    end
    for _,f in tris do
        local a,b,c=f[1],f[2],f[3]
        local ab,bc,ca=midpoint(a,b),midpoint(b,c),midpoint(c,a)
        table.insert(faces,{a,ab,ca});table.insert(faces,{b,bc,ab})
        table.insert(faces,{c,ca,bc});table.insert(faces,{ab,bc,ca})
    end
    return verts,faces
end
local sphereV,sphereF=icoGeometry(true)
local function blob(center: Vector3,scale: Vector3,rotation: number,baseColor: number,small: boolean)
    local verts=if small then ico else sphereV
    local faces=if small then tris else sphereF
    local ids: {number}={}
    local shape: {Vector3}={}
    local rot=CFrame.Angles(rng:NextNumber(-.2,.2),rotation,rng:NextNumber(-.12,.12))
    for _,p in verts do
        local q=p*(rng:NextNumber(.89,1.11))
        local pos=center+rot:VectorToWorldSpace(V(q.X*scale.X,q.Y*scale.Y,q.Z*scale.Z))
        table.insert(shape,pos)
        table.insert(ids,vertex(pos))
    end
    for _,f in faces do
        local a,b,c=f[1],f[2],f[3]
        local normal=(shape[b]-shape[a]):Cross(shape[c]-shape[a])
        if normal:Dot((shape[a]+shape[b]+shape[c])/3-center)<0 then b,c=c,b end
        local col=baseColor
        if rng:NextNumber()<.22 then col=math.clamp(baseColor+(if rng:NextNumber()<.5 then -1 else 1),5,10) end
        triangle(ids[a],ids[b],ids[c],col)
    end
end
local crowns={
    {V(-4.9,9.4,1.1),V(3.1,2.25,2.7)},
    {V(-3.5,10.0,3.5),V(2.7,2.0,2.4)},
    {V(1.9,10.0,3.8),V(3.1,2.4,2.6)},
    {V(4.8,9.6,1.0),V(3.0,2.35,2.9)},
    {V(3.1,10.1,-3.0),V(3.0,2.5,2.9)},
    {V(-1.7,10.3,-4.0),V(3.3,2.5,2.7)},
    {V(-4.4,10.1,-2.1),V(2.7,2.4,2.5)},
    {V(-.4,12.2,-.9),V(3.4,2.7,3.2)},
    {V(-1.4,11.7,1.9),V(2.6,2.4,2.5)},
}
local function leaflet(origin: Vector3, direction: Vector3, normal: Vector3, length: number, color: number)
    local side=normal:Cross(direction).Unit
    local points={
        origin,
        origin+direction*length*.40+side*length*.26,
        origin+direction*length*.72+side*length*.17,
        origin+direction*length,
        origin+direction*length*.72-side*length*.17,
        origin+direction*length*.40-side*length*.26,
        origin+direction*length*.48+normal*length*.12,
    }
    local ids: {number}={}
    for _,p in points do table.insert(ids,vertex(p)) end
    for j=1,6 do
        local k=j%6+1
        if (points[k]-points[j]):Cross(points[7]-points[j]):Dot(normal)>0 then
            triangle(ids[j],ids[k],ids[7],color)
        else
            triangle(ids[k],ids[j],ids[7],color)
        end
    end
end
for n,entry in crowns do
    local center,scale=entry[1],entry[2]
    blob(center,scale*.86,n*.7,if n>=8 then 8 else 7,false)
    -- Smaller overlapping leaf masses soften each crown's silhouette.
    for j=0,10 do
        local a=j*2.399963+n*.7
        local y=1-2*(j+.5)/11
        local r=math.sqrt(1-y*y)
        local d=V(math.cos(a)*r,y,math.sin(a)*r)
        local pos=center+V(d.X*scale.X,d.Y*scale.Y,d.Z*scale.Z)*.73
        local s=rng:NextNumber(.65,1.05)
        local col=if y>.35 then 8 else if y<-.35 then 6 else 7
        blob(pos,V(s*1.25,s*.81,s*1.08),a,col,true)
    end
    -- Leaf clusters lie across the outside of the crown.
    for j=0,17 do
        local a=j*2.399963+n*1.3
        local y=1-2*(j+.5)/18
        local r=math.sqrt(1-y*y)
        local d=V(math.cos(a)*r,y,math.sin(a)*r)
        local normal=V(d.X/scale.X,d.Y/scale.Y,d.Z/scale.Z).Unit
        local origin=center+V(d.X*scale.X,d.Y*scale.Y,d.Z*scale.Z)*rng:NextNumber(.98,1.08)
        local tangent=normal:Cross(if math.abs(normal.Y)>.85 then Vector3.xAxis else Vector3.yAxis).Unit
        local other=normal:Cross(tangent).Unit
        for k=-1,1 do
            local dir=(tangent*.8+other*k*.7).Unit
            leaflet(origin,dir,normal,rng:NextNumber(.65,1.05),if y>.2 then 8+(j%2) else 6+(j%3))
        end
    end
end
local result,content=AssetService:CreateDataModelContentAsync(mesh)
assert(result==Enum.CreateContentResult.Success,"Could not create canopy content")
local part=AssetService:CreateMeshPartAsync(content,{CollisionFidelity=Enum.CollisionFidelity.Box})
part.Name="CoastalCanopy"
part.Color=Color3.new(1,1,1)
part.Material=Enum.Material.Plastic
part.Anchored=true
part.CanCollide=false
part.CanTouch=false
part.CanQuery=false

part.Name="Coastal Canopy";part.Parent=kit;mesh:Destroy()
end
return kit:GetFullName()

