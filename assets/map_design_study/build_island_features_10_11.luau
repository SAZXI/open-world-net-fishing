--!strict
-- Studio Edit command. Adds removable features to the landform sites.
local storage=game:GetService("ServerStorage")
local terrainLayer=workspace:FindFirstChild("HorizonLandforms_10_11")
assert(terrainLayer,"Landform layer missing")
local name="HorizonFeatures_10_11"
assert(not workspace:FindFirstChild(name) and not storage:FindFirstChild(name),"Features already exist")
local layer=Instance.new("Folder");layer.Name=name;layer.Parent=storage
local function group(parent: Instance,label: string): Folder
    local f=Instance.new("Folder");f.Name=label;f.Parent=parent;return f
end
local function rgb(r: number,g: number,b: number): Color3 return Color3.fromRGB(r,g,b) end
local function face(parent: Instance,a: Vector3,b: Vector3,c: Vector3,color: Color3,solid: boolean)
    if (a-b).Magnitude>(b-c).Magnitude and (a-b).Magnitude>=(c-a).Magnitude then a,b,c=c,a,b
    elseif (c-a).Magnitude>(b-c).Magnitude and (c-a).Magnitude>(a-b).Magnitude then a,b,c=b,c,a end
    local back=(c-b).Unit
    local foot=b+back*(a-b):Dot(back)
    local h=(a-foot).Magnitude
    if h<.05 then return end
    local up=(a-foot).Unit
    local right=up:Cross(back).Unit
    if right.Y<0 then
        b,c=c,b;back=(c-b).Unit;foot=b+back*(a-b):Dot(back)
        up=(a-foot).Unit;right=up:Cross(back).Unit
    end
    local function half(p: Vector3,q: Vector3,flip: boolean)
        local len=(q-p).Magnitude
        if len<.05 then return end
        local w=Instance.new("WedgePart");w.Name="Facet";w.Size=Vector3.new(.18,h,len)
        local center=(p+q)/2+up*h/2-right*.09
        w.CFrame=if flip then CFrame.fromMatrix(center,-right,up,-back) else CFrame.fromMatrix(center,right,up,back)
        w.Anchored=true;w.Color=color;w.Material=Enum.Material.SmoothPlastic
        w.CanCollide=solid;w.CanQuery=solid;w.CanTouch=false;w.Parent=parent
    end
    half(b,foot,false);half(foot,c,true)
end
local function stem(parent: Instance,a: Vector3,b: Vector3,width: number,color: Color3)
    local p=Instance.new("Part");p.Name="Branch";p.Size=Vector3.new(width,width,(b-a).Magnitude)
    p.CFrame=CFrame.lookAt((a+b)/2,b);p.Anchored=true;p.Color=color;p.Material=Enum.Material.Wood
    p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.Parent=parent
end
-- Uneven, faceted crowns with a broad silhouette.
local function crown(parent: Instance,p: Vector3,r: number,h: number,seed: number,colors: {Color3})
    local lower: {Vector3}={};local upper: {Vector3}={}
    for i=0,6 do
        local a=i*math.pi*2/7+seed
        local d=Vector3.new(math.cos(a),0,math.sin(a))
        lower[i+1]=p+d*r*(.86+.12*math.sin(i*3+seed))+Vector3.new(0,h*.22,0)
        upper[i+1]=p+d*r*(.55+.1*math.cos(i*2+seed))+Vector3.new(0,h*(.72+.1*math.sin(i+seed)),0)
    end
    local top=p+Vector3.new(r*.16,h,0)
    for i=1,7 do
        local j=i%7+1
        face(parent,lower[i],lower[j],upper[j],colors[1+i%2],false)
        face(parent,lower[i],upper[j],upper[i],colors[2],false)
        face(parent,upper[i],upper[j],top,colors[2+i%2],false)
    end
end
local bark=rgb(107,78,54)
local leaves={rgb(62,116,67),rgb(81,139,74),rgb(109,155,83)}
local dryLeaves={rgb(105,125,67),rgb(137,148,78),rgb(157,161,92)}
local function tree(parent: Instance,p: Vector3,scale: number,seed: number,dry: boolean)
    local f=group(parent,"Tree")
    local d=Vector3.new(math.cos(seed),0,math.sin(seed))
    local joint=p+d*scale*.12+Vector3.new(0,scale*.59,0)
    stem(f,p-Vector3.new(0,.5,0),joint,scale*.12,bark)
    local colors=if dry then dryLeaves else leaves
    for i=1,3 do
        local a=seed+i*math.pi*2/3
        local endp=joint+Vector3.new(math.cos(a)*scale*.26,scale*(.09+.06*(i%2)),math.sin(a)*scale*.26)
        stem(f,joint,endp,scale*.06,bark)
        crown(f,endp,scale*.39,scale*.32,seed+i,colors)
    end
end
-- Tilted sandstone or slate slabs, with visible bedding bands.
local function slab(parent: Instance,p: Vector3,r: number,h: number,seed: number,colors: {Color3})
    local f=group(parent,"StratifiedRock")
    local rings: {{Vector3}}={}
    for k=1,4 do
        local row: {Vector3}={}
        local width=({1,.92,.72,.36})[k]
        local y=({-.22,.32,.69,1})[k]*h
        for i=0,5 do
            local a=seed+i*math.pi/3
            table.insert(row,p+Vector3.new(math.cos(a)*r*width+(k-1)*r*.14,y+math.sin(a)*h*.12,math.sin(a)*r*.64*width))
        end
        rings[k]=row
    end
    for k=1,3 do
        for i=1,6 do
            local j=i%6+1
            face(f,rings[k][i],rings[k][j],rings[k+1][j],colors[k],true)
            face(f,rings[k][i],rings[k+1][j],rings[k+1][i],colors[k],true)
        end
    end
    local tip=p+Vector3.new(r*.42,h*1.03,0)
    for i=1,6 do face(f,rings[4][i],rings[4][i%6+1],tip,colors[3],true) end
end
local slate={rgb(79,98,106),rgb(98,117,119),rgb(119,134,130)}
local sand={rgb(151,137,93),rgb(174,154,104),rgb(195,172,118)}
local rift={rgb(68,87,98),rgb(86,105,115),rgb(109,125,130)}
local function ground(parts: {Instance}): RaycastParams
    local rp=RaycastParams.new();rp.FilterType=Enum.RaycastFilterType.Include
    rp.FilterDescendantsInstances=parts;return rp
end
local function point(rp: RaycastParams,x: number,z: number): Vector3?
    local hit=workspace:Raycast(Vector3.new(x,400,z),Vector3.new(0,-480,0),rp)
    return if hit then hit.Position else nil
end
local specs={
    {name="SunnyIsland",base=workspace.SunnyIsland.Terrain,kind="trees",sites={{176,-616,45},{126,-566,39},{376,-566,38},{726,-541,37},{276,-591,36},{301,-316,32}}},
    {name="LanternHarbor",base=workspace.LanternHarbor.Terrain,kind="slate",sites={{-893,-1294,45},{-911,-1402,45},{-821,-1294,45},{-965,-1456,45},{-983,-1348,45}}},
    {name="Driftshore",base=workspace.OuterWaters.Driftshore,kind="sand",sites={{644,-2474,45},{616,-2404,45},{728,-2488,45},{784,-2432,43}}},
    {name="DeepRift",base=workspace.OuterWaters.DeepReef,kind="rift",sites={{-828,-4007,12},{-848,-4077,12},{-778,-4017,12}}},
}
for _,s in specs do
    local f=group(layer,s.name)
    local existing=terrainLayer:FindFirstChild(s.name)
    local list: {Instance}={s.base};if existing then table.insert(list,existing) end
    local rp=ground(list)
    for index,site in s.sites do
        local x,z,r=site[1],site[2],site[3]
        local seed=index*1.79
        if s.kind=="trees" then
            for j=1,2 do
                local a=seed+j*2.1
                local p=point(rp,x+math.cos(a)*r*.38,z+math.sin(a)*r*.21)
                if p then tree(f,p,14+(index+j)%4,seed+j,false) end
            end
        elseif s.kind=="sand" then
            for j=1,3 do
                local a=seed+j*2.1
                local p=point(rp,x+math.cos(a)*r*.38,z+math.sin(a)*r*.2)
                if p then
                    slab(f,p,2.3+j*.5,1.4+j*.45,seed+j,sand)
                    if j==2 then tree(f,p,5,seed,true) end
                end
            end
        else
            local colors=if s.kind=="slate" then slate else rift
            for j=1,3 do
                local a=seed+j*2.1
                local p=point(rp,x+math.cos(a)*r*.35,z+math.sin(a)*r*.18)
                if p then slab(f,p,math.min(r*.25,9)*(1+j*.09),math.min(r*.14,6)*(1+j*.12),seed+j,colors) end
            end
        end
        task.wait()
    end
end
return {path=layer:GetFullName(),descendants=#layer:GetDescendants()}
