--!strict
-- Studio Edit: replace only the newly added pine unions with shared meshes.
local AssetService=game:GetService("AssetService")
local CollectionService=game:GetService("CollectionService")
local ServerStorage=game:GetService("ServerStorage")
assert(not game:GetService("RunService"):IsRunning())
assert(not ServerStorage:FindFirstChild("SunnyAdditionalPineMeshes"))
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
    local result,content=AssetService:CreateDataModelContentAsync(Content.fromObject(mesh))
    assert(result==Enum.CreateContentResult.Success,"Could not freeze pine")
    local part=AssetService:CreateMeshPartAsync(content)
    part.Color=Color3.new(1,1,1);part.Material=Enum.Material.SmoothPlastic
    part.Anchored=true;part.CanCollide=false;part.CanTouch=false;part.CanQuery=false
    mesh:Destroy()
    return part
end

local folder=Instance.new("Folder");folder.Name="SunnyAdditionalPineMeshes"
local templates: {MeshPart}={}
for i=1,4 do
 local p=makePine(i);p.Name="Pine_"..i;p.Parent=folder;table.insert(templates,p)
end
local root=workspace.SunnyIsland.AdditionalVegetation.TreeGroups
local count=0
for _,p in root:GetDescendants() do
 if not p:IsA("UnionOperation") or p.Name~="CoastalTree" then continue end
 local q=templates[count%#templates+1]:Clone()
 local size=q.Size
 local ratio=p.Size.Y/size.Y
 q.Size=size*ratio;q.CFrame=p.CFrame;q.Name=p.Name
 q:SetAttribute("WindPivot",p:GetAttribute("WindPivot"))
 CollectionService:AddTag(q,"HorizonWindTree")
 q.Parent=p.Parent
 p:Destroy();count+=1
end
folder.Parent=ServerStorage
return count

