--!strict
-- Revise the staged ridges while retaining the existing shoreline pass.
local AssetService=game:GetService("AssetService")
local Storage=game:GetService("ServerStorage")
local sunny=workspace:FindFirstChild("SunnyIsland")
local harbor=workspace:FindFirstChild("LanternHarbor")
local terrain=workspace:FindFirstChild("HorizonTerrainArt_10_15")
local backup=Storage:FindFirstChild("HorizonTerrainBackup_10_15")
assert(sunny and harbor and terrain and backup,"Missing terrain pass")
assert(not backup:FindFirstChild("FirstRidges"),"Ridge revision already applied")
local V=Vector3.new
local function rgb(r: number,g: number,b: number): Color3 return Color3.fromRGB(r,g,b) end
type Palette={low: Color3,mid: Color3,high: Color3,stone: Color3,shore: Color3}
local meadow: Palette={low=rgb(100,145,78),mid=rgb(110,153,83),high=rgb(122,161,91),stone=rgb(110,119,92),shore=rgb(207,175,116)}
local bluff: Palette={low=rgb(91,125,93),mid=rgb(101,133,103),high=rgb(115,140,111),stone=rgb(91,107,107),shore=rgb(164,151,118)}
local dune: Palette={low=rgb(155,145,95),mid=rgb(180,159,106),high=rgb(195,174,120),stone=rgb(145,130,93),shore=rgb(207,179,123)}
local rift: Palette={low=rgb(76,97,108),mid=rgb(92,112,120),high=rgb(105,125,131),stone=rgb(74,91,103),shore=rgb(104,119,121)}
local abyss: Palette={low=rgb(60,82,100),mid=rgb(76,99,114),high=rgb(92,115,128),stone=rgb(52,73,91),shore=rgb(75,99,113)}
local stage=Instance.new("Folder")
stage.Name="HorizonRidgeRevision_10_15";stage.Parent=Storage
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
type Builder={mesh: EditableMesh,origin: Vector3,colors: {[Color3]: number}}
type Vertex={id: number,p: Vector3}
local function begin(origin: Vector3): Builder
    local m=AssetService:CreateEditableMesh()
    assert(m,"Terrain mesh allocation failed")
    return {mesh=m,origin=origin,colors={}}
end
local function vert(b: Builder,p: Vector3): Vertex
    return {id=b.mesh:AddVertex(p-b.origin),p=p}
end
local function triangle(b: Builder,a: Vertex,c: Vertex,d: Vertex,col: Color3)
    local n=(c.p-a.p):Cross(d.p-a.p)
    if n.Magnitude<.001 then return end
    if n.Y<0 then c,d=d,c;n=-n end
    local face=b.mesh:AddTriangle(a.id,c.id,d.id)
    local color=b.colors[col]
    if not color then color=b.mesh:AddColor(col,1);b.colors[col]=color end
    b.mesh:SetFaceColors(face,{color,color,color})
    local normal=b.mesh:AddNormal(n.Unit)
    b.mesh:SetFaceNormals(face,{normal,normal,normal})
end
local function finish(b: Builder,parent: Instance,name: string,solid: boolean)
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
    return math.clamp((nearest-3)/12,0,1)
end
local function hill(parent: Instance,rp: RaycastParams,x: number,z: number,r: number,h: number,seed: number,pal: Palette,protected: {BasePart})
    local origin=V(x,0,z)
    local b=begin(origin)
    local angle=if pal==rift then math.atan2(z+4050,x+810)+math.pi/2
        elseif pal==bluff then .45+math.sin(seed*1.4)*.75 else math.sin(seed*1.7)*.35
    local ca,sa=math.cos(angle),math.sin(angle)
    local widths={-1,-.78,-.52,-.26,0,.25,.50,.76,1}
    local grid: {{Vertex}}={}
    local heights: {{number}}={}
    local bases: {{Color3}}={}
    for i=0,12 do
        local t=i/6-1
        local crest=math.max(0,math.sin(math.pi*i/12))^1.3
        local bend=math.sin(t*2.6+seed)*r*.11
        local width=r*.55*(.87+.12*math.sin(i*.8+seed))
        local row: {Vertex}={}
        local hr: {number}={};local cr: {Color3}={}
        for _,w in widths do
            local dx=t*r*.88
            local dz=bend+w*width
            local xx=x+dx*ca-dz*sa;local zz=z+dx*sa+dz*ca
            local hit=workspace:Raycast(V(xx,420,zz),V(0,-550,0),rp)
            local y=if hit then hit.Position.Y else -3
            local color=if hit and hit.Instance:IsA("BasePart") then hit.Instance.Color else pal.low
            local slope=math.max(0,1-math.abs(w)^1.65)
            local mask=clearance(protected,xx,zz)
            mask=mask*mask*(3-2*mask)
            local rise=h*crest*slope*mask*(1+.07*math.sin(i*.9+seed+w*3))
            table.insert(row,vert(b,V(xx,y+rise-.8,zz)))
            table.insert(hr,rise);table.insert(cr,color)
        end
        grid[i+1]=row;heights[i+1]=hr;bases[i+1]=cr
    end
    for i=1,12 do for j=1,8 do
        local rise=(heights[i][j]+heights[i+1][j]+heights[i][j+1]+heights[i+1][j+1])/4
        local strength=math.clamp(rise/math.max(h,1),0,1)
        local base=bases[i][j]:Lerp(bases[i+1][j],.5):Lerp(bases[i][j+1]:Lerp(bases[i+1][j+1],.5),.5)
        local target=if pal==bluff or pal==rift then tint(pal.mid,pal.stone,.45) else pal.mid
        local col=tint(base,target,strength*.53)
        local alt=tint(col,pal.high,strength*.045)
        local a,c,d,e=grid[i][j],grid[i+1][j],grid[i+1][j+1],grid[i][j+1]
        if (i+j)%2==0 then triangle(b,a,c,d,col);triangle(b,a,d,e,alt)
        else triangle(b,a,c,e,col);triangle(b,c,d,e,alt) end
    end end
    finish(b,parent,"Ridge_"..seed,true)
end
type Island={name: string,center: Vector3,radius: number,shoreWidth: number,ground: {Instance},pal: Palette,sites: {{number}}}
local islands: {Island}={
    {name="SunnyIsland",center=V(370,0,-460),radius=650,shoreWidth=15,ground={sunny:FindFirstChild("Terrain") :: Instance},pal=meadow,
        sites={{176,-616,45,12},{126,-566,39,9},{376,-566,38,15},{726,-541,37,11},{276,-591,36,8},{301,-316,32,10}}},
    {name="LanternHarbor",center=V(-850,0,-1390),radius=320,shoreWidth=16,ground={harbor:FindFirstChild("Terrain") :: Instance},pal=bluff,
        sites={{-893,-1294,45,22},{-911,-1402,45,17},{-821,-1294,45,15},{-965,-1456,45,20},{-983,-1348,45,14}}},
    {name="Driftshore",center=V(700,0,-2450),radius=260,shoreWidth=18,
        ground=outerGround(workspace.OuterWaters.Driftshore,"Driftshore",{"Land","Shore"}),pal=dune,
        sites={{644,-2474,45,9},{616,-2404,45,7},{728,-2488,45,11},{784,-2432,43,8}}},
    {name="DeepRift",center=V(-810,0,-4050),radius=170,shoreWidth=9,
        ground=outerGround(workspace.OuterWaters.DeepReef,"DeepRift",{"Land","Shore"}),pal=rift,
        sites={{-828,-4007,12,8},{-848,-4077,12,10},{-778,-4017,12,7}}},
    {name="SunkenReach",center=V(1200,0,-5625),radius=260,shoreWidth=12,
        ground=outerGround(workspace.OuterWaters.SunkenReach,"SunkenReach",{"Apron"}),pal=abyss,sites={}},
}

local seed=0
for _,s in islands do
    if #s.sites==0 then continue end
    local folder=group(stage,s.name)
    local rp=filter(s.ground)
    local protected=protectedParts(s.name)
    for _,site in s.sites do
        seed+=1;hill(folder,rp,site[1],site[2],site[3],site[4],seed,s.pal,protected)
        task.wait()
    end
end
local saved=group(backup,"FirstRidges")
for _,folder in stage:GetChildren() do
    local target=terrain:FindFirstChild(folder.Name)
    assert(target,"Missing island folder")
    local prior=group(saved,folder.Name)
    for _,p in target:GetChildren() do
        if p.Name:find("Ridge_")==1 then p.Parent=prior end
    end
    for _,p in folder:GetChildren() do p.Parent=target end
end
stage:Destroy()
local pines=sunny:FindFirstChild("ApprovedCoastalPines")
if pines then
    local rp=filter({sunny.Terrain,terrain.SunnyIsland})
    for _,p in pines:GetChildren() do
        if p:IsA("MeshPart") then
            local y=sample(rp,p.Position.X,p.Position.Z)
            if y then
                local scale=p.Size.Y/17.54671
                p.CFrame=p.CFrame+V(0,y-.18+8*scale-p.Position.Y,0)
            end
        end
    end
end
return {ridges=seed,backup=saved:GetFullName()}

