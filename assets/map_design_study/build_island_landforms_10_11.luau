--!strict
-- Build a removable island art layer in Studio Edit. Existing world roots stay intact.
local storage=game:GetService("ServerStorage")
local name="HorizonLandforms_10_11"
assert(not workspace:FindFirstChild(name) and not storage:FindFirstChild(name),"Detail layer already exists")
local layer=Instance.new("Folder");layer.Name=name;layer.Parent=storage
local function rgb(r: number,g: number,b: number): Color3 return Color3.fromRGB(r,g,b) end
local function group(parent: Instance,n: string): Folder
    local f=Instance.new("Folder");f.Name=n;f.Parent=parent;return f
end
-- Thin wedges form the visible triangular surface. Their collision follows the slope.
local function face(parent: Instance,a: Vector3,b: Vector3,c: Vector3,col: Color3,solid: boolean,material: Enum.Material?)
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
        local w=Instance.new("WedgePart")
        w.Name="Facet";w.Size=Vector3.new(.22,h,len)
        local center=(p+q)/2+up*h/2-right*.11
        w.CFrame=if flip then CFrame.fromMatrix(center,-right,up,-back) else CFrame.fromMatrix(center,right,up,back)
        w.Anchored=true;w.Color=col;w.Material=material or Enum.Material.SmoothPlastic
        w.CanCollide=solid;w.CanQuery=solid;w.CanTouch=false
        w.Parent=parent
    end
    half(b,foot,false);half(foot,c,true)
end
local function groundFilter(root: Instance,folder: Instance?): RaycastParams
    local list: {Instance}={}
    if folder then table.insert(list,folder) else
        for _,v in root:GetDescendants() do
            if v:IsA("BasePart") and (v.Name:find("_Land_") or v.Name:find("_Shore_") or v.Name:find("_Apron_")) then
                table.insert(list,v)
            end
        end
    end
    local rp=RaycastParams.new();rp.FilterType=Enum.RaycastFilterType.Include;rp.FilterDescendantsInstances=list
    return rp
end
local function height(rp: RaycastParams,x: number,z: number): number?
    local hit=workspace:Raycast(Vector3.new(x,400,z),Vector3.new(0,-480,0),rp)
    return if hit then hit.Position.Y else nil
end
type Palette={low: Color3,mid: Color3,high: Color3,rock: Color3}
local meadow: Palette={low=rgb(102,151,86),mid=rgb(109,155,89),high=rgb(116,160,93),rock=rgb(103,122,96)}
local bluff: Palette={low=rgb(98,148,100),mid=rgb(108,132,113),high=rgb(117,140,119),rock=rgb(88,108,110)}
local dune: Palette={low=rgb(99,149,101),mid=rgb(173,160,111),high=rgb(196,173,118),rock=rgb(150,142,101)}
local rift: Palette={low=rgb(105,123,124),mid=rgb(94,113,121),high=rgb(116,135,138),rock=rgb(80,100,110)}
local abyss: Palette={low=rgb(65,91,107),mid=rgb(79,106,119),high=rgb(101,126,134),rock=rgb(49,73,93)}
-- Grounded leaf fans with a folded central rib.
local function fan(parent: Instance,p: Vector3,scale: number,seed: number,colors: {Color3})
    local f=group(parent,"LeafFan")
    for i=0,4 do
        local a=seed+i*math.pi*2/5
        local dir=Vector3.new(math.cos(a),0,math.sin(a))
        local side=Vector3.new(-dir.Z,0,dir.X)
        local tip=p+dir*scale*(.75+.08*(i%3))+Vector3.new(0,scale*(.65+.15*(i%2)),0)
        local mid=p+dir*scale*.42+Vector3.new(0,scale*.58,0)
        local left=mid+side*scale*.19-Vector3.new(0,scale*.11,0)
        local right=mid-side*scale*.19-Vector3.new(0,scale*.11,0)
        face(f,p,left,mid,colors[1],false);face(f,left,tip,mid,colors[1],false)
        face(f,p,mid,right,colors[2],false);face(f,mid,tip,right,colors[2],false)
    end
end
local function hill(parent: Instance,rp: RaycastParams,x: number,z: number,r: number,h: number,seed: number,pal: Palette,plants: boolean)
    local f=group(parent,"Landform_"..seed)
    local angle=if pal==rift then math.atan2(z+4050,x+810)+math.pi/2
        elseif pal==bluff then .45+math.sin(seed*1.4)*.75
        else math.sin(seed*1.7)*.35
    local ca,sa=math.cos(angle),math.sin(angle)
    local stations={-1,-.72,-.38,-.04,.31,.66,1}
    local crest={0,.49,.85,1,.78,.45,0}
    local widths={-1,-.53,0,.43,1}
    local slope={0,.46,1,.58,0}
    local grid: {{Vector3}}={}
    for i,t in stations do
        local row: {Vector3}={}
        local bend=math.sin(t*2.6+seed)*r*.11
        local width=r*.40*(.72+.28*math.sin(i*1.9+seed))
        for j,v in widths do
            local dx=t*r*.88
            local dz=bend+v*width
            local xx=x+dx*ca-dz*sa
            local zz=z+dx*sa+dz*ca
            local y=height(rp,xx,zz) or 2.8
            local rise=h*crest[i]*slope[j]*(1+.10*math.sin(i*2+seed+j))
            table.insert(row,Vector3.new(xx,y+rise-.48,zz))
        end
        grid[i]=row
    end
    for i=1,#stations-1 do
        for j=1,#widths-1 do
            local col=if j==1 or j==4 then pal.low
                elseif pal==bluff and j==2 then pal.rock
                elseif j==2 then pal.mid else pal.high
            local other=if pal==bluff and j==2 and i%3==0 then pal.mid else col
            local material=if pal==meadow then Enum.Material.Grass else nil
            if pal==meadow then
                col=col:Lerp(meadow.low,.45);other=other:Lerp(meadow.low,.45)
            end
            if (i+j)%2==0 then
                face(f,grid[i][j],grid[i+1][j],grid[i+1][j+1],col,true,material)
                face(f,grid[i][j],grid[i+1][j+1],grid[i][j+1],other,true,material)
            else
                face(f,grid[i][j],grid[i+1][j],grid[i][j+1],col,true,material)
                face(f,grid[i+1][j],grid[i+1][j+1],grid[i][j+1],other,true,material)
            end
        end
    end
    if plants then
        local greens={rgb(79,135,76),rgb(105,153,83)}
        for _,i in {2,3,5,6} do
            local p=grid[i][if i%2==0 then 2 else 4]
            fan(f,p+Vector3.new(0,.15,0),math.clamp(r*.085,1.1,3.1),seed+i,greens)
        end
    end
    task.wait()
end
local specs={
    {name="SunnyIsland",root=workspace.SunnyIsland,ground=workspace.SunnyIsland.Terrain,pal=meadow,plants=true,
        sites={{176,-616,45,12},{126,-566,39,9},{376,-566,38,15},{726,-541,37,11},{276,-591,36,8},{301,-316,32,10}}},
    {name="LanternHarbor",root=workspace.LanternHarbor,ground=workspace.LanternHarbor.Terrain,pal=bluff,plants=false,
        sites={{-893,-1294,45,22},{-911,-1402,45,17},{-821,-1294,45,15},{-965,-1456,45,20},{-983,-1348,45,14}}},
    {name="Driftshore",root=workspace.OuterWaters.Driftshore,pal=dune,plants=true,
        sites={{644,-2474,45,9},{616,-2404,45,7},{728,-2488,45,11},{784,-2432,43,8}}},
    {name="DeepRift",root=workspace.OuterWaters.DeepReef,pal=rift,plants=false,
        sites={{-828,-4007,12,8},{-848,-4077,12,10},{-778,-4017,12,7}}},
}
local seed=0
for _,s in specs do
    local f=group(layer,s.name)
    local rp=groundFilter(s.root,s.ground)
    for _,site in s.sites do
        seed+=1
        hill(f,rp,site[1],site[2],site[3],site[4],seed,s.pal,s.plants)
    end
end
-- Slanted, layered rock spurs around the pillar, clear of the cave and dock.
local sunken=group(layer,"SunkenReach")
local rp=groundFilter(workspace.OuterWaters.SunkenReach,nil)
local spurs={{1115,-5630,17,30},{1155,-5700,19,33},{1220,-5710,17,28},
    {1265,-5670,16,25},{1125,-5580,15,22}}
for index,s in spurs do
    local x,z,r,h=s[1],s[2],s[3],s[4]
    local f=group(sunken,"RockSpur_"..index)
    local base=height(rp,x,z) or -14
    local direction=Vector3.new(1200-x,0,-5625-z).Unit
    local rings: {{Vector3}}={}
    for k=1,4 do
        local ring: {Vector3}={}
        local radius=({1,.83,.57,.23})[k]
        local y=({base-5,base+h*.27,base+h*.64,base+h*.9})[k]
        for i=0,6 do
            local a=i*math.pi*2/7+index
            local v=Vector3.new(x+math.cos(a)*r*radius,y+math.sin(i*2+index)*1.1,z+math.sin(a)*r*.7*radius)
            table.insert(ring,v+direction*r*(1-radius)*.8)
        end
        rings[k]=ring
    end
    for k=1,3 do
        for i=1,7 do
            local j=i%7+1
            local col=if k==1 then abyss.rock elseif k==2 then abyss.low else abyss.mid
            face(f,rings[k][i],rings[k][j],rings[k+1][j],col,true)
            face(f,rings[k][i],rings[k+1][j],rings[k+1][i],col,true)
        end
    end
    local peak=Vector3.new(x,base+h,z)+direction*r*.9
    for i=1,7 do face(f,rings[4][i],rings[4][i%7+1],peak,abyss.high,true) end
    task.wait()
end
return {path=layer:GetFullName(),descendants=#layer:GetDescendants()}
