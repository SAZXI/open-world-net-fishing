--!strict
-- Run in Studio Edit to replace the coastal tree in the isolated review gallery.
local AssetService = game:GetService("AssetService")
local gallery = workspace:FindFirstChild("SunnyTreeReview_10_12")
assert(gallery, "Missing Sunny tree review gallery")
local old = gallery:FindFirstChild("03_CoastalCanopy")
assert(old, "Missing coastal tree")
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
local V=Vector3.new
limb({V(0,-.3,0),V(-.2,1.8,.1),V(.1,5,0),V(-.25,9,-.1),V(-.45,13,-.1),V(-.65,16.5,0)},
    {1.0,.65,.48,.35,.22,.06})
for i=0,5 do
    local a=i*math.pi/3+.3
    local d=V(math.cos(a),0,math.sin(a))
    limb({V(0,1.0,0),d*.85+Vector3.yAxis*.22,d*1.55-Vector3.yAxis*.12},{.36,.28,.07})
end
-- Each tier has a scalloped skirt, a raised ridge and a narrow upper tip.
local tiers={
    {4.7,4.35,3.8},{7.0,3.85,3.6},{9.2,3.24,3.35},
    {11.3,2.66,3.05},{13.2,2.02,2.75},{15.0,1.28,2.15},
}
for n,tier in tiers do
    local y,r,h=tier[1],tier[2],tier[3]
    local center=V(-.04*y,y,0)
    local rows: {{number}}={}
    local count=18
    for k=1,3 do
        local row: {number}={}
        for j=0,count-1 do
            local a=j*math.pi*2/count+n*.41
            local notch=if j%2==0 then 1 else .82
            local radius=if k==1 then r*notch*(1+.08*math.sin(j*2.1+n))
                elseif k==2 then r*.62*(1+.06*math.sin(j*2.1+n)) else r*.25
            local dy=if k==1 then (if j%2==0 then -.22 else .27)+.15*math.sin(j*1.7+n)
                elseif k==2 then h*.44 else h*.78
            table.insert(row,vertex(center+V(math.cos(a)*radius,dy,math.sin(a)*radius)))
        end
        table.insert(rows,row)
    end
    for k=1,2 do
        for j=1,count do
            local q=j%count+1
            local col=if k==1 then (if j%3==0 then 8 else 7) else (if j%3==0 then 9 else 8)
            -- The winding faces outward from the skirt.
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
local part=AssetService:CreateMeshPartAsync(Content.fromObject(mesh))
part.Name="03_CoastalCanopy"
part.Color=Color3.new(1,1,1)
part.Material=Enum.Material.SmoothPlastic
part.Anchored=true
part.CanCollide=false
part.CanTouch=false
part.CanQuery=false
part.CFrame=CFrame.new(42,108,1200)
part.Parent=gallery
old:Destroy()
return {name=part.Name,size=tostring(part.Size)}

