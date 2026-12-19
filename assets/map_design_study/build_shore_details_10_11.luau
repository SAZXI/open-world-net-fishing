--!strict
-- Small grounded details around the island landforms. Run in Studio Edit.
local storage=game:GetService("ServerStorage")
local layerName="HorizonShoreDetails_10_11"
assert(not workspace:FindFirstChild(layerName) and not storage:FindFirstChild(layerName))
local layer=Instance.new("Folder");layer.Name=layerName;layer.Parent=storage
local function folder(parent: Instance,name: string): Folder
    local f=Instance.new("Folder");f.Name=name;f.Parent=parent;return f
end
local function part(parent: Instance,cf: CFrame,size: Vector3,color: Color3,shape: string)
    local p: BasePart=if shape=="wedge" then Instance.new("WedgePart") else Instance.new("Part")
    p.Size=size;p.CFrame=cf;p.Color=color;p.Material=Enum.Material.SmoothPlastic
    p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.Parent=parent
end
local function point(rp: RaycastParams,x: number,z: number): Vector3?
    local hit=workspace:Raycast(Vector3.new(x,400,z),Vector3.new(0,-480,0),rp)
    return if hit then hit.Position else nil
end
local function tuft(parent: Instance,p: Vector3,scale: number,seed: number,dry: boolean)
    local f=folder(parent,"GrassClump")
    for i=0,4 do
        local a=seed+i*math.pi*2/5
        local d=Vector3.new(math.cos(a),0,math.sin(a))
        local h=scale*(.72+.12*(i%3))
        local bottom=p+d*.15-Vector3.new(0,.14,0)
        local tip=p+d*scale*.46+Vector3.new(0,h,0)
        local color=if dry then Color3.fromRGB(145+i*3,145+i*2,79) else Color3.fromRGB(76+i*4,127+i*3,68)
        part(f,CFrame.lookAt((bottom+tip)/2,tip)*CFrame.Angles(math.pi/2,0,0),Vector3.new(scale*.22,(tip-bottom).Magnitude,scale*.28),color,"wedge")
    end
end
local function blooms(parent: Instance,p: Vector3,seed: number)
    local f=folder(parent,"CoastalFlowers")
    for i=0,2 do
        local a=seed+i*2.1
        local q=p+Vector3.new(math.cos(a)*.65,.65+i*.17,math.sin(a)*.65)
        part(f,CFrame.new((p+q)/2),Vector3.new(.12,(q-p).Magnitude,.12),Color3.fromRGB(70,123,66),"block")
        for j=0,2 do
            local b=a+j*math.pi*2/3
            local offset=Vector3.new(math.cos(b)*.23,.10,math.sin(b)*.23)
            part(f,CFrame.new(q+offset)*CFrame.Angles(0,-b,math.pi/5),Vector3.new(.49,.3,.34),Color3.fromRGB(235,155+i*10,77),"wedge")
        end
    end
end
local function driftwood(parent: Instance,p: Vector3,seed: number)
    local f=folder(parent,"Driftwood")
    local d=Vector3.new(math.cos(seed),0,math.sin(seed))
    local a=p-d*3+Vector3.new(0,.45,0);local b=p+d*3+Vector3.new(0,.65,0)
    local wood=Color3.fromRGB(145,118,83)
    part(f,CFrame.lookAt((a+b)/2,b),Vector3.new(.9,.8,(b-a).Magnitude),wood,"block")
    local endp=p+Vector3.new(-d.Z*1.7,1.05,d.X*1.7)
    part(f,CFrame.lookAt((p+endp)/2,endp),Vector3.new(.38,.38,(endp-p).Magnitude),wood,"block")
end
local specs={
    {name="SunnyIsland",base=workspace.SunnyIsland.Terrain,dry=false,sites={{176,-616,45},{126,-566,39},{376,-566,38},{726,-541,37},{276,-591,36},{301,-316,32}}},
    {name="LanternHarbor",base=workspace.LanternHarbor.Terrain,dry=true,sites={{-893,-1294,45},{-911,-1402,45},{-821,-1294,45},{-965,-1456,45},{-983,-1348,45}}},
    {name="Driftshore",base=workspace.OuterWaters.Driftshore,dry=true,sites={{644,-2474,45},{616,-2404,45},{728,-2488,45},{784,-2432,43}}},
}
for _,s in specs do
    local f=folder(layer,s.name)
    local rp=RaycastParams.new();rp.FilterType=Enum.RaycastFilterType.Include
    local includes: {Instance}={s.base};local land=workspace.HorizonLandforms_10_11:FindFirstChild(s.name)
    if land then table.insert(includes,land) end
    rp.FilterDescendantsInstances=includes
    for index,site in s.sites do
        local x,z,r=site[1],site[2],site[3];local seed=index*2.3
        for j=0,3 do
            local a=seed+j*1.5
            local p=point(rp,x+math.cos(a)*r*.62,z+math.sin(a)*r*.24)
            if p then
                tuft(f,p,1.6+(j%2)*.65,seed+j,s.dry)
                if not s.dry and j%2==0 then blooms(f,p,seed+j) end
                if s.name=="Driftshore" and j==1 then driftwood(f,p,seed) end
            end
        end
        task.wait()
    end
end
return {path=layer:GetFullName(),descendants=#layer:GetDescendants()}
