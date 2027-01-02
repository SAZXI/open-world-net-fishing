--!strict
-- Studio Edit only. Replaces the four earlier hill art layers with sculpted
-- terrain meshes and adds shore slopes to all five islands. Original layers
-- are retained in ServerStorage. Gameplay anchors and base land stay intact.
local AssetService=game:GetService("AssetService")
local Storage=game:GetService("ServerStorage")
local previous=workspace:FindFirstChild("HorizonTerrainArt_10_15")
local sunny=workspace:FindFirstChild("SunnyIsland")
local harbor=workspace:FindFirstChild("LanternHarbor")
local backup=Storage:FindFirstChild("HorizonTerrainBackup_10_15")
assert(previous and sunny and harbor and backup,"Missing terrain pass")
assert(not workspace:FindFirstChild("HorizonTerrainNatural_10_16") and not backup:FindFirstChild("BeforeNaturalPass"),"Natural pass already exists")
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
local stage=Instance.new("Folder");stage.Name="HorizonTerrainNatural_10_16";stage.Parent=Storage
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
            table.insert(ns,b.mesh:AddNormal(average:Lerp(faceNormal,.12).Unit))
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
            local color=if hit and hit.Instance:IsA("BasePart") then natural(hit.Instance,hit.Position,pal) else pal.low
            local slope=math.max(0,1-math.abs(w)^1.65)
            local mask=clearance(protected,xx,zz)
            mask=mask*mask*(3-2*mask)
            local rise=h*crest*slope*mask*(1+.07*math.sin(i*.9+seed+w*3))
            local strength=math.clamp(rise/math.max(h,1),0,1)
            local tone=color:Lerp(pal.mid,strength*.25):Lerp(pal.high,strength*.09)
            table.insert(row,vert(b,V(xx,y+rise-.8,zz),tone))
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
local function shore(parent: Instance,s: Island,rp: RaycastParams)
    local count=96
    local edge: {{number}?}={}
    for i=1,count do
        local a=(i-1)*math.pi*2/count
        local dx,dz=math.cos(a),math.sin(a)
        local found: number?=nil
        local distance=s.radius
        while distance>0 do
            local y=sample(rp,s.center.X+dx*distance,s.center.Z+dz*distance)
            if y and y>-.5 then found=distance;break end
            distance-=8
        end
        if found then
            local lo,hi=found,found+8
            for _=1,5 do
                local m=(lo+hi)/2
                local y=sample(rp,s.center.X+dx*m,s.center.Z+dz*m)
                if y and y>-.5 then lo=m else hi=m end
            end
            edge[i]={lo,dx,dz}
        end
        if i%8==0 then task.wait() end
    end
    for first=1,count,8 do
        local b=begin(s.center)
        local rows: {[number]: {Vertex}}={}
        for offset=0,8 do
            local idx=(first+offset-1)%count+1
            local e=edge[idx]
            if e then
                local r,dx,dz=e[1],e[2],e[3]
                local w=s.shoreWidth*(.78+.18*math.sin(idx*.77)+.12*math.cos(idx*1.3))
                local row: {Vertex}={}
                for k=1,4 do
                    local rr=r+({-4,2,w*.48,w})[k]
                    local x=s.center.X+dx*rr;local z=s.center.Z+dz*rr
                    local ground=sample(rp,x,z)
                    local y=if k==1 then (ground or 2.5)-.7
                        elseif k==2 then -.7+math.sin(idx*1.7)*.35
                        elseif k==3 then -4.8-math.abs(math.sin(idx*.7))*1.7
                        else (if s.pal==abyss then -30 elseif s.pal==rift then -18 else -15)
                    local hit=workspace:Raycast(V(x,420,z),V(0,-550,0),rp)
                    local top=if hit and hit.Instance:IsA("BasePart") then natural(hit.Instance,hit.Position,s.pal) else s.pal.low
                    local tone=if k==1 then top elseif k==2 then s.pal.shore
                        elseif k==3 then s.pal.shore:Lerp(s.pal.stone,.55) else s.pal.stone
                    table.insert(row,vert(b,V(x,y,z),tone))
                end
                rows[offset+1]=row
            end
        end
        local faces=0
        for i=1,8 do
            local a,c=rows[i],rows[i+1]
            local ea=edge[(first+i-2)%count+1];local ec=edge[(first+i-1)%count+1]
            if a and c and ea and ec and math.abs(ea[1]-ec[1])<math.max(24,ea[1]*.15) then
                for k=1,3 do
                    local col=if k==1 then s.pal.shore elseif k==2 then tint(s.pal.shore,s.pal.stone,.38) else s.pal.stone
                    triangle(b,a[k],c[k],c[k+1],col)
                    triangle(b,a[k],c[k+1],a[k+1],tint(col,s.pal.low,.09))
                    faces+=2
                end
            end
        end
        if faces>0 then finish(b,parent,"ShoreSlope_"..first,false) else b.mesh:Destroy() end
        task.wait()
    end
end
local seed=0
for _,s in islands do
    local folder=group(stage,s.name)
    local rp=filter(s.ground)
    local protected=if #s.sites>0 then protectedParts(s.name) else {}
    for _,site in s.sites do
        seed+=1;hill(folder,rp,site[1],site[2],site[3],site[4],seed,s.pal,protected)
        task.wait()
    end
    shore(folder,s,rp)
end
-- Preserve the previous pass and the original colors for recovery.
local saved=Instance.new("Folder");saved.Name="BeforeNaturalPass";saved.Parent=backup
for _,island in islands do
    for _,p in island.ground do
        local parts=if p:IsA("BasePart") then {p} else p:GetDescendants()
        for _,v in parts do
            if v:IsA("BasePart") and v:GetAttribute("Terrain16OriginalColor")==nil then
                local tone=natural(v,v.Position,island.pal)
                v:SetAttribute("Terrain16OriginalColor",v.Color)
                v.Color=tone
            end
        end
    end
end
previous.Parent=saved
stage.Parent=workspace
local gallery=workspace:FindFirstChild("SunnyTreeReview_10_12")
if gallery then
    for _,p in gallery:GetDescendants() do
        if p:IsA("BillboardGui") then p.MaxDistance=70 end
    end
end
local pines=sunny:FindFirstChild("ApprovedCoastalPines")
if pines then
    local rp=filter({sunny.Terrain,stage.SunnyIsland})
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
return {islands=#stage:GetChildren(),backup=saved:GetFullName()}

