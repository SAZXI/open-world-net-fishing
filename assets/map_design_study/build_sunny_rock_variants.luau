--!strict
-- Studio Edit review gallery for coastal rock silhouettes.
local AssetService=game:GetService("AssetService")
assert(not workspace:FindFirstChild("SunnyRockVariants_10_14"),"Review already exists")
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
    local result,content=AssetService:CreateDataModelContentAsync(Content.fromObject(mesh))
    assert(result==Enum.CreateContentResult.Success,"Could not freeze rock")
    local part=AssetService:CreateMeshPartAsync(content)
    part.Color=Color3.new(1,1,1);part.Material=Enum.Material.SmoothPlastic
    part.Anchored=true;part.CanCollide=false;part.CanTouch=false;part.CanQuery=false
    mesh:Destroy()
    return part
end
local ground=Instance.new("Part");ground.Name="ReviewGround"
ground.Size=V(84,1,26);ground.CFrame=CFrame.new(0,99.5,1800)
ground.Anchored=true;ground.Color=Color3.fromRGB(104,137,77)
ground.Material=Enum.Material.SmoothPlastic;ground.Parent=gallery
for kind=1,4 do
    local p=makeRock(kind)
    p.Name=({"Original","SandstoneShelf","SplitOutcrop","ShoreBoulders"})[kind]
    p.CFrame=CFrame.new(-24+(kind-1)*16,104,1800);p.Parent=gallery
    task.wait()
end
gallery.Parent=workspace
return gallery.Name

