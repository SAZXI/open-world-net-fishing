--!strict
-- Read-only survey of open ground for the island detail pass.
local roots = {
    {root=workspace.SunnyIsland, ground=workspace.SunnyIsland.Terrain, bounds={-224,974,-716,-187}, step=25, count=6},
    {root=workspace.LanternHarbor, ground=workspace.LanternHarbor.Terrain, bounds={-1055,-585,-1600,-1190}, step=18, count=5},
    {root=workspace.OuterWaters.Driftshore, bounds={490,870,-2600,-2265}, step=14, count=4},
    {root=workspace.OuterWaters.DeepReef, bounds={-908,-714,-4137,-3963}, step=10, count=3},
    {root=workspace.OuterWaters.SunkenReach, bounds={985,1415,-5835,-5440}, step=16, count=5},
}
local function isGround(v: BasePart): boolean
    local n=v.Name
    return n:find("_Land_") ~= nil or n:find("_Shore_") ~= nil or n:find("_Apron_") ~= nil
end
local results={}
for _,spec in roots do
    local ground: {Instance}={}
    if spec.ground then table.insert(ground,spec.ground) else
        for _,v in spec.root:GetDescendants() do
            if v:IsA("BasePart") and isGround(v) then table.insert(ground,v) end
        end
    end
    local rp=RaycastParams.new()
    rp.FilterType=Enum.RaycastFilterType.Include
    rp.FilterDescendantsInstances=ground
    local boxes={}
    for _,v in spec.root:GetDescendants() do
        if v:IsA("BasePart") and not (if spec.ground then v:IsDescendantOf(spec.ground) else isGround(v)) then
            local h=v.Size/2;local cf=v.CFrame
            local r,u,b=cf.RightVector,cf.UpVector,cf.LookVector
            table.insert(boxes,{p=v.Position,x=math.abs(r.X)*h.X+math.abs(u.X)*h.Y+math.abs(b.X)*h.Z,
                z=math.abs(r.Z)*h.X+math.abs(u.Z)*h.Y+math.abs(b.Z)*h.Z})
        end
    end
    local function height(x: number,z: number): number?
        local hit=workspace:Raycast(Vector3.new(x,400,z),Vector3.new(0,-460,0),rp)
        return if hit then hit.Position.Y else nil
    end
    local candidates={}
    local b=spec.bounds
    for x=b[1],b[2],spec.step do
        for z=b[3],b[4],spec.step do
            local y=height(x,z)
            if y and y>1 then
                local clearance=80
                for _,box in boxes do
                    local dx=math.max(0,math.abs(x-box.p.X)-box.x)
                    local dz=math.max(0,math.abs(z-box.p.Z)-box.z)
                    clearance=math.min(clearance,math.sqrt(dx*dx+dz*dz))
                end
                local radius=math.min(clearance-3,45)
                while radius>=12 do
                    local valid=true
                    for i=0,7 do
                        local a=i*math.pi/4
                        local h=height(x+math.cos(a)*radius,z+math.sin(a)*radius)
                        if not h or h<1 then valid=false;break end
                    end
                    if valid then break end
                    radius-=3
                end
                if radius>=12 then table.insert(candidates,{x=x,y=y,z=z,r=radius}) end
            end
        end
        task.wait()
    end
    table.sort(candidates,function(a,b) return a.r>b.r end)
    local chosen={}
    for _,c in candidates do
        local clear=true
        for _,o in chosen do
            if (Vector2.new(c.x,c.z)-Vector2.new(o.x,o.z)).Magnitude < (c.r+o.r)*.8 then clear=false;break end
        end
        if clear then table.insert(chosen,c) end
        if #chosen>=spec.count then break end
    end
    results[spec.root.Name]=chosen
end
return game:GetService("HttpService"):JSONEncode(results)
