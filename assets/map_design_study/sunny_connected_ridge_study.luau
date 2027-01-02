--!strict
-- Studio Edit only. A single connected ridge study on Sunny Island.
local AssetService=game:GetService("AssetService")
local Storage=game:GetService("ServerStorage")
local sunny=workspace:FindFirstChild("SunnyIsland")
local terrain=workspace:FindFirstChild("HorizonTerrainNatural_10_16")
local backup=Storage:FindFirstChild("HorizonTerrainBackup_10_15")
assert(sunny and terrain and backup,"Missing terrain")
assert(not backup:FindFirstChild("BeforeConnectedRidge") and not Storage:FindFirstChild("ConnectedRidgeStage"),"Study already exists")
local V=Vector3.new
local function rgb(r: number,g: number,b: number): Color3 return Color3.fromRGB(r,g,b) end
type Palette={low: Color3,mid: Color3,high: Color3,stone: Color3,shore: Color3}
local meadow: Palette={low=rgb(112,137,76),mid=rgb(121,146,81),high=rgb(140,155,91),stone=rgb(119,123,102),shore=rgb(202,175,126)}
local bluff: Palette={low=rgb(99,124,82),mid=rgb(109,133,88),high=rgb(127,143,101),stone=rgb(105,116,109),shore=rgb(168,154,125)}
local dune: Palette={low=rgb(132,140,82),mid=rgb(149,149,92),high=rgb(171,157,107),stone=rgb(144,132,105),shore=rgb(205,177,127)}
local rift: Palette={low=rgb(79,96,103),mid=rgb(91,107,113),high=rgb(107,120,124),stone=rgb(73,88,98),shore=rgb(104,116,119)}
local abyss: Palette={low=rgb(61,80,94),mid=rgb(75,94,108),high=rgb(88,109,122),stone=rgb(51,69,85),shore=rgb(73,94,108)}
local function natural(p: BasePart,pos: Vector3,pal: Palette): Color3
    local n=p.Name:lower()
    local orig=p:GetAttribute("Terrain16OriginalColor")
    local base=if typeof(orig)=="Color3" then orig else p.Color
    local target=if n:find("beach") or n:find("shore") then pal.shore
        elseif n:find("ridge") or n:find("hill") or n:find("summit") or n:find("apron") then pal.stone
        else pal.low
    local variation=math.noise(pos.X*.012,pos.Z*.012,3)*.15+math.noise(pos.X*.035,pos.Z*.035,8)*.045
    target=target:Lerp(pal.high,math.clamp(.12+variation,0,.32))
    return base:Lerp(target,.78)
end
local function group(parent: Instance,name: string): Folder
    local f=Instance.new("Folder");f.Name=name;f.Parent=parent;return f
end
local function filter(list: {Instance}): RaycastParams
    local rp=RaycastParams.new();rp.FilterType=Enum.RaycastFilterType.Include
    rp.FilterDescendantsInstances=list
    return rp
end
local function sample(rp: RaycastParams,x: number,z: number): number?
    local hit=workspace:Raycast(V(x,420,z),V(0,-550,0),rp)
    return if hit then hit.Position.Y else nil
end
local function outerGround(root: Instance,prefix: string,tags: {string}): {Instance}
    local list: {Instance}={}
    for _,p in root:GetDescendants() do
        if p:IsA("BasePart") then
            for _,tag in tags do
                if p.Name:find(prefix.."_"..tag.."_",1,true)==1 then
                    table.insert(list,p);break
                end
            end
        end
    end
    assert(#list>0,"No ground for "..prefix)
    return list
end
-- Each hill is a separate convex collision surface. Shore sectors are visual
-- transitions over the existing solid shore and remain clear of boat routes.
type Builder={mesh: EditableMesh,origin: Vector3,colors: {[Color3]: number},vertexColors: {[number]: Color3}}
type Vertex={id: number,p: Vector3}
local function begin(origin: Vector3): Builder
    local m=AssetService:CreateEditableMesh()
    assert(m,"Terrain mesh allocation failed")
    return {mesh=m,origin=origin,colors={},vertexColors={}}
end
local function vert(b: Builder,p: Vector3,col: Color3?): Vertex
    local id=b.mesh:AddVertex(p-b.origin)
    if col then b.vertexColors[id]=col end
    return {id=id,p=p}
end
local function triangle(b: Builder,a: Vertex,c: Vertex,d: Vertex,col: Color3)
    local n=(c.p-a.p):Cross(d.p-a.p)
    if n.Magnitude<.001 then return end
    if n.Y<0 then c,d=d,c;n=-n end
    local face=b.mesh:AddTriangle(a.id,c.id,d.id)
    local function colorId(id: number): number
        local c=b.vertexColors[id] or col
        local cid=b.colors[c]
        if not cid then cid=b.mesh:AddColor(c,1);b.colors[c]=cid end
        return cid
    end
    b.mesh:SetFaceColors(face,{colorId(a.id),colorId(c.id),colorId(d.id)})
end
local function finish(b: Builder,parent: Instance,name: string,solid: boolean)
    -- Average adjacent triangle normals, with a small facet contribution.
    local faces=b.mesh:GetFaces()
    local sums: {[number]: Vector3}={}
    local normals: {[number]: Vector3}={}
    for _,f in faces do
        local ids=b.mesh:GetFaceVertices(f)
        local a,c,d=b.mesh:GetPosition(ids[1]),b.mesh:GetPosition(ids[2]),b.mesh:GetPosition(ids[3])
        local n=(c-a):Cross(d-a)
        normals[f]=n
        for _,id in ids do sums[id]=(sums[id] or Vector3.zero)+n end
    end
    for _,f in faces do
        local ids=b.mesh:GetFaceVertices(f)
        local faceNormal=normals[f].Unit
        local ns: {number}={}
        for _,id in ids do
            local average=sums[id].Unit
            table.insert(ns,b.mesh:AddNormal(average:Lerp(faceNormal,.20).Unit))
        end
        b.mesh:SetFaceNormals(f,ns)
    end
    local result,content=AssetService:CreateDataModelContentAsync(Content.fromObject(b.mesh))
    assert(result==Enum.CreateContentResult.Success,"Could not store "..name)
    local p=AssetService:CreateMeshPartAsync(content,{CollisionFidelity=if solid then Enum.CollisionFidelity.PreciseConvexDecomposition else Enum.CollisionFidelity.Hull})
    p.Name=name;p.CFrame=CFrame.new(b.origin);p.Color=Color3.new(1,1,1)
    p.Material=Enum.Material.SmoothPlastic;p.Anchored=true
    p.CanCollide=solid;p.CanQuery=solid;p.CanTouch=false;p.Parent=parent
    b.mesh:Destroy()
end
local function tint(c: Color3,other: Color3,t: number): Color3 return c:Lerp(other,t) end
local function protectedParts(name: string): {BasePart}
    local roots: {Instance}={}
    if name=="SunnyIsland" then
        for _,n in {"Plots","Paths","Facilities","Docks","SpawnLocation","OldManBarnaby","RecordBoardPad"} do
            local p=sunny:FindFirstChild(n);if p then table.insert(roots,p) end
        end
    elseif name=="LanternHarbor" then
        for _,n in {"Trails","Landmarks","Arch","Docks","Facilities","HarborKeeperMira","RecordBoardPad"} do
            local p=harbor:FindFirstChild(n);if p then table.insert(roots,p) end
        end
    else
        local root=if name=="Driftshore" then workspace.OuterWaters.Driftshore else workspace.OuterWaters.DeepReef
        for _,p in root:GetDescendants() do
            if p:IsA("BasePart") and (p.Name=="Floor" or p.Name=="Board" or p.Name:find("Dock")) then table.insert(roots,p) end
        end
    end
    local parts: {BasePart}={}
    for _,root in roots do
        if root:IsA("BasePart") then table.insert(parts,root) end
        for _,p in root:GetDescendants() do if p:IsA("BasePart") then table.insert(parts,p) end end
    end
    return parts
end
local function clearance(parts: {BasePart},x: number,z: number): number
    local nearest=math.huge
    for _,p in parts do
        local q=p.CFrame:PointToObjectSpace(V(x,p.Position.Y,z))
        local dx=math.max(0,math.abs(q.X)-p.Size.X/2)
        local dz=math.max(0,math.abs(q.Z)-p.Size.Z/2)
        nearest=math.min(nearest,math.sqrt(dx*dx+dz*dz))
    end
    return math.clamp((nearest-8)/20,0,1)
end

local rp=filter({sunny.Terrain})
local protected=protectedParts("SunnyIsland")
local origin=V(376,0,-566)
local b=begin(origin)
local rows: {{Vertex}}={}
local valid: {{boolean}}={}
local function smooth(t: number): number
    t=math.clamp(t,0,1)
    return t*t*(3-2*t)
end
for i=0,28 do
    local row: {Vertex}={}
    local ok: {boolean}={}
    local u=i/14-1
    for j=0,18 do
        local v=j/9-1
        local x=origin.X+u*61+v*5
        local z=origin.Z+v*35+u*7
        local hit=workspace:Raycast(V(x,420,z),V(0,-550,0),rp)
        local land=hit~=nil and hit.Instance:IsA("BasePart") and hit.Instance.Name:match("^Grass_")~=nil
        local y=if hit then hit.Position.Y else -5
        local base=if hit and hit.Instance:IsA("BasePart") then hit.Instance.Color else meadow.low
        local edge=smooth((1-math.abs(u))/.28)*smooth((1-math.abs(v))/.38)
        local coast=if land then 1 else 0
        if land then
            for k=0,7 do
                local a=k*math.pi/4
                for _,d in {8,18} do
                    local h=workspace:Raycast(V(x+math.cos(a)*d,420,z+math.sin(a)*d),V(0,-550,0),rp)
                    if not h or not h.Instance.Name:match("^Grass_") then
                        coast=math.min(coast,if d==8 then 0 else .5)
                    end
                end
            end
        end
        local route=smooth(clearance(protected,x,z))
        -- An elongated crest and a lower shoulder share a continuous surface.
        local crest=math.exp(-((v+.22*math.sin(u*2.4))/.55)^2)*math.exp(-((u+.15)/.85)^2)
        local shoulder=math.exp(-((u-.48)/.48)^2-((v-.36)/.52)^2)
        local variation=math.noise(x*.035,z*.035,5)*.65+math.noise(x*.085,z*.085,2)*.18
        local rise=math.max(0,(8.2*crest+3.1*shoulder+variation)*edge*coast*route)
        local col=base:Lerp(meadow.mid,math.clamp(rise/12,0,1)*.13)
        table.insert(row,vert(b,V(x,y+rise-.10,z),col))
        table.insert(ok,land)
    end
    rows[i+1]=row;valid[i+1]=ok
end
for i=1,28 do for j=1,18 do
    if valid[i][j] and valid[i+1][j] and valid[i][j+1] and valid[i+1][j+1] then
        local a,c,d,e=rows[i][j],rows[i+1][j],rows[i+1][j+1],rows[i][j+1]
        if (i+j)%2==0 then triangle(b,a,c,d,meadow.mid);triangle(b,a,d,e,meadow.mid)
        else triangle(b,a,c,e,meadow.mid);triangle(b,c,d,e,meadow.mid) end
    end
end end
local stage=Instance.new("Folder");stage.Name="ConnectedRidgeStage";stage.Parent=Storage
finish(b,stage,"SunnyConnectedRidge",true)
local mesh=stage:FindFirstChild("SunnyConnectedRidge")
assert(mesh and mesh:IsA("MeshPart"))
mesh.Material=Enum.Material.Grass
local old=terrain:FindFirstChild("SunnyIsland")
assert(old and old:FindFirstChild("Ridge_3"))
local saved=group(backup,"BeforeConnectedRidge")
local previous=old:FindFirstChild("Ridge_3") :: Instance
previous.Parent=saved
mesh.Parent=old
stage:Destroy()
local ground=filter({sunny.Terrain,old})
local pines=sunny:FindFirstChild("ApprovedCoastalPines")
if pines then
    for _,p in pines:GetChildren() do
        if p:IsA("MeshPart") and math.abs(p.Position.X-origin.X)<70 and math.abs(p.Position.Z-origin.Z)<45 then
            local y=sample(ground,p.Position.X,p.Position.Z)
            if y then p.CFrame=p.CFrame+V(0,y-.18+8*(p.Size.Y/17.54671)-p.Position.Y,0) end
        end
    end
end
return {ridge=mesh:GetFullName(),backup=saved:GetFullName()}

