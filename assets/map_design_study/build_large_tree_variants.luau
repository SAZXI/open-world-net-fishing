--!strict
-- Generate three original broadleaf meshes from the approved Sunny study.
local AssetService=game:GetService("AssetService")
local function make(form: number): MeshPart
local mesh = AssetService:CreateEditableMesh()
assert(mesh, "Editable mesh allocation failed")
local rng = Random.new(2149+form*117)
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
    local w=math.clamp(p.Y/15,0,1)
    if form==1 then p=Vector3.new(p.X*(1+0.17*w),p.Y*0.94,p.Z*(1+0.12*w))
    elseif form==2 then p=Vector3.new(p.X*0.92+2.3*w*w,p.Y*1.08,p.Z*0.93)
    else p=Vector3.new(p.X*(1-0.13*w),p.Y*1.17,p.Z*(1-0.10*w)) end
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

local result,content=AssetService:CreateDataModelContentAsync(Content.fromObject(mesh))
assert(result==Enum.CreateContentResult.Success,"Could not create mesh content")
local part=AssetService:CreateMeshPartAsync(content)
part.Name=({"SpreadingCrown","WindBentCrown","UprightCrown"})[form]
part.Color=Color3.new(1,1,1)
part.Material=Enum.Material.SmoothPlastic
part.Anchored=true;part.CanCollide=false;part.CanTouch=false;part.CanQuery=false
return part
end
local storage=game:GetService("ServerStorage")
assert(not storage:FindFirstChild("LargeTreeMeshTemplates"),"Templates already exist")
local root=Instance.new("Folder");root.Name="LargeTreeMeshTemplates"
for form=1,3 do
 local part=make(form)
 part.Parent=root
end
root.Parent=storage
return {templates=#root:GetChildren()}

