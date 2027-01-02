--!strict
-- Studio Edit. Reconstruct the terrain surface from its original facet vertices.
-- Original parts remain as colliders and can be restored using the saved transparency.
local PREVIEW = false
assert(not game:GetService("RunService"):IsRunning(), "Use Edit mode")
local w=workspace
local roots={w.SunnyIsland.Terrain,w.LanternHarbor.Terrain,
    w.OuterWaters.Driftshore.RebuiltTerrain21,w.OuterWaters.DeepReef.RiftTerrain}
local output=w:FindFirstChild("PolySurfaceRepair")
assert(not output or not output:GetAttribute("Complete"),"Surface repair already applied")
if not output then
    output=Instance.new("Folder");output.Name="PolySurfaceRepair";output.Parent=w
end
local function inArea(p:Vector3):boolean
    return not PREVIEW or (p.X>=600 and p.X<800 and p.Z>=-820 and p.Z< -620)
end
local function smooth(t:number):number
    t=math.clamp(t,0,1);return t*t*(3-2*t)
end
local function deform(p:Vector3):Vector3
    local y=p.Y
    y+=1.8*smooth((-y-.5)/7)*(1-smooth((-y-45)/30))
    if y<0 then y*=1.6 end
    return Vector3.new(p.X,y,p.Z)
end
type Vertex={sum:Vector3,count:number}
local verts:{Vertex}={}
local bins:{[string]:{number}}={}
local function key(x:number,z:number):string return x..":"..z end
local function vertex(p:Vector3):number
    local bx,bz=math.floor(p.X),math.floor(p.Z)
    for dx=-1,1 do for dz=-1,1 do
        local bin=bins[key(bx+dx,bz+dz)]
        if bin then for _,id in ipairs(bin) do
            local v=verts[id];local q=v.sum/v.count
            if Vector2.new(p.X-q.X,p.Z-q.Z).Magnitude<.35 and math.abs(p.Y-q.Y)<.5 then
                v.sum+=p;v.count+=1;return id
            end
        end end
    end end
    local id=#verts+1;verts[id]={sum=p,count=1}
    local k=key(bx,bz);bins[k]=bins[k] or {};table.insert(bins[k],id)
    return id
end
local faces={}
local originals={}
for _,root in ipairs(roots) do
    for i,p in ipairs(root:GetChildren()) do
        if not p:IsA("WedgePart") or not inArea(p.Position) then continue end
        if p.Name=="GroundFacetDepthSplit" then
            table.insert(originals,p);continue
        end
        if p.Name~="GroundFacet" then continue end
        local oldTransparency=p:GetAttribute("PolyGapOriginalTransparency") or p.Transparency
        if oldTransparency>=1 and p:GetAttribute("SubmergedOriginalTransparency")==nil then continue end
        local cf=p:GetAttribute("ShelfOriginalCFrame") or p:GetAttribute("DepthOriginalCFrame") or p.CFrame
        local s=p:GetAttribute("DepthOriginalSize") or p.Size
        local x=(if cf.RightVector.Y>0 then 1 else -1)*s.X/2
        local a=cf:PointToWorldSpace(Vector3.new(x,-s.Y/2,-s.Z/2))
        local b=cf:PointToWorldSpace(Vector3.new(x,-s.Y/2,s.Z/2))
        local c=cf:PointToWorldSpace(Vector3.new(x,s.Y/2,s.Z/2))
        if (b-a):Cross(c-a).Y<0 then b,c=c,b end
        if (b-a):Cross(c-a).Magnitude<.01 then continue end
        local ia,ib,ic=vertex(a),vertex(b),vertex(c)
        if ia==ib or ib==ic or ia==ic then continue end
        local changed=p:GetAttribute("DepthOriginalCFrame")~=nil or p:GetAttribute("ShelfOriginalCFrame")~=nil
        if PREVIEW or changed then
            table.insert(faces,{ia,ib,ic,p.Color,p})
            if PREVIEW then table.insert(originals,p) end
        end
        if i%2000==0 then task.wait() end
    end
end
local function point(id:number):Vector3
    local v=verts[id];return deform(v.sum/v.count)
end
local count=0
local group=Instance.new("Folder")
group.Name=if PREVIEW then "Preview" else "Terrain"
group.Parent=output
local shapes={}
local function rightWedge(d:Vector3,a:Vector3,b:Vector3,color:Color3)
    local u,v=a-d,b-d
    if u.Magnitude<.025 or v.Magnitude<.025 then return end
    local y,z=u.Unit,-v.Unit
    local x=y:Cross(z)
    if x.Magnitude<.001 then return end
    x=x.Unit
    local side=if x.Y>=0 then 1 else -1
    local thickness=.25
    table.insert(shapes,{
        size=Vector3.new(thickness,u.Magnitude,v.Magnitude),
        cf=CFrame.fromMatrix(d+y*u.Magnitude/2-z*v.Magnitude/2-x*side*thickness/2,x,y,z)
    })
end
local function triangle(a:Vector3,b:Vector3,c:Vector3,color:Color3)
    local center=(a+b+c)/3
    -- A small overlap closes sub-stud cracks at neighboring edges.
    a=a:Lerp(center,-.025);b=b:Lerp(center,-.025);c=c:Lerp(center,-.025)
    if (a-b).Magnitude>(b-c).Magnitude and (a-b).Magnitude>=(a-c).Magnitude then
        a,b,c=c,a,b
    elseif (a-c).Magnitude>(b-c).Magnitude then
        a,b,c=b,a,c
    end
    local edge=c-b
    if edge.Magnitude<.05 then return end
    local d=b+edge*math.clamp((a-b):Dot(edge)/edge:Dot(edge),0,1)
    rightWedge(d,a,b,color);rightWedge(d,a,c,color)
end
for i,f in ipairs(faces) do
    table.clear(shapes)
    triangle(point(f[1]),point(f[2]),point(f[3]),f[4])
    local source=f[5] :: WedgePart
    for j,shape in ipairs(shapes) do
        local p:WedgePart
        if not PREVIEW and j==1 then
            p=source
            if p:GetAttribute("PolyGapOriginalCFrame")==nil then
                p:SetAttribute("PolyGapOriginalCFrame",p.CFrame)
                p:SetAttribute("PolyGapOriginalSize",p.Size)
                p:SetAttribute("PolyGapOriginalMaterial",p.Material.Name)
                p:SetAttribute("PolyGapOriginalTransparency",p.Transparency)
            end
        else
            p=Instance.new("WedgePart")
            p.Name="PolyGapExtension"
            p.Anchored=true;p.CastShadow=false
            p.CanCollide=if PREVIEW then false else source.CanCollide
            p.CanQuery=if PREVIEW then false else source.CanQuery
            p.CanTouch=if PREVIEW then false else source.CanTouch
            p.CollisionGroup=source.CollisionGroup
            p.Transparency=source.Transparency
        end
        p.Size=shape.size;p.CFrame=shape.cf
        p.Material=Enum.Material.SmoothPlastic;p.Color=f[4]
        if p~=source then p.Parent=group end
        count+=1
    end
    if i%500==0 then task.wait() end
end
for i,p in ipairs(originals) do
    if not PREVIEW then
        p:SetAttribute("PolyGapOriginalTransparency",p.Transparency)
        p:SetAttribute("PolyGapOriginalCanCollide",p.CanCollide)
        p:SetAttribute("PolyGapOriginalCanQuery",p.CanQuery)
        p.CanCollide=false
        p.CanQuery=false
    elseif p:GetAttribute("PolyGapOriginalTransparency")==nil then
        p:SetAttribute("PolyGapOriginalTransparency",p.Transparency)
    end
    p.Transparency=1
    if i%1000==0 then task.wait() end
end
if not PREVIEW then output:SetAttribute("Complete",true) end
return {faces=#faces,wedges=count,originals=#originals,preview=PREVIEW}
