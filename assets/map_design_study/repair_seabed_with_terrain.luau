--!strict
-- Studio Edit. Render the existing deep seabed as smooth native terrain.
-- Source tiles and separate depth collision remain in place for recovery.
local PREVIEW = false
assert(not game:GetService("RunService"):IsRunning(), "Use Edit mode")
local w = workspace
local terrain = w.Terrain
local source = w.Seabed.SeabedDepthSurface
local storage = game:GetService("ServerStorage")
local backup = storage:FindFirstChild("SeabedTerrainRepairBackup")
if not backup then
    backup = Instance.new("Folder")
    backup.Name = "SeabedTerrainRepairBackup"
    backup.Parent = storage
end
local query = {}
for _,p in source:GetChildren() do
    if p:IsA("BasePart") then query[p]=p.CanQuery;p.CanQuery=true end
end
local ray=RaycastParams.new()
ray.FilterType=Enum.RaycastFilterType.Include
ray.FilterDescendantsInstances={source}
local cache: {{number}} = {}
local function sample(i:number,j:number):number
    i=math.clamp(i,0,240);j=math.clamp(j,0,288)
    cache[i]=cache[i] or {}
    local h=cache[i][j]
    if h then return h end
    local x=math.clamp(-2025+i*25,-2024.75,3974.75)
    local z=math.clamp(-6892.5+j*25,-6892.25,307.25)
    local hit=w:Raycast(Vector3.new(x,500,z),Vector3.new(0,-1500,0),ray)
    if not hit then
        ray.FilterDescendantsInstances={w.Seabed.DepthCollision}
        hit=w:Raycast(Vector3.new(x,500,z),Vector3.new(0,-1500,0),ray)
        ray.FilterDescendantsInstances={source}
    end
    if not hit then
        -- Some baked collision triangles have tiny gaps at tile boundaries.
        for _,offset in ipairs({1,3,8,16,25,50,75,100,200}) do
            for _,dx in ipairs({-1,0,1}) do
                for _,dz in ipairs({-1,0,1}) do
                    local sx=math.clamp(x+dx*offset,-2024.75,3974.75)
                    local sz=math.clamp(z+dz*offset,-6892.25,307.25)
                    hit=w:Raycast(Vector3.new(sx,500,sz),Vector3.new(0,-1500,0),ray)
                    if hit then break end
                end
                if hit then break end
            end
            if hit then break end
        end
    end
    assert(hit,"Missing seabed source at "..i..","..j)
    cache[i][j]=hit.Position.Y
    return hit.Position.Y
end
local function height(x:number,z:number):number
    local u=math.clamp((x+2025)/25,0,240)
    local v=math.clamp((z+6892.5)/25,0,288)
    local i,j=math.floor(u),math.floor(v)
    local a,b=u-i,v-j
    return (sample(i,j)*(1-a)+sample(i+1,j)*a)*(1-b)
        +(sample(i,j+1)*(1-a)+sample(i+1,j+1)*a)*b
end
local built,skipped=0,0
local ok,err=pcall(function()
    for tx=0,9 do for tz=0,11 do
        if PREVIEW and (tx~=4 or tz~=10) then continue end
        local name=string.format("Seabed_%d_%d",tx,tz)
        local old=source:FindFirstChild(name)
        assert(old and old:IsA("BasePart"),"Missing "..name)
        if old:GetAttribute("NativeTerrainRepair") then continue end
        local x0,z0=-2028+tx*600,-6896+tz*600
        local complete=true
        for bx=0,1 do for bz=0,1 do
            local x1,z1=x0+bx*300,z0+bz*300
            local width=if tx==9 and bx==1 then 304 else 300
            local depth=if tz==11 and bz==1 then 304 else 300
            local nx,nz=width/4,depth/4
            local h={}
            local lo,hi=math.huge,-math.huge
            for i=1,nx do
                h[i]={}
                for j=1,nz do
                    local y=height(x1+(i-.5)*4,z1+(j-.5)*4)
                    h[i][j]=y;lo=math.min(lo,y);hi=math.max(hi,y)
                end
            end
            local y1=math.floor((lo-20)/4)*4
            local y2=math.ceil((hi+4)/4)*4
            local region=Region3.new(Vector3.new(x1,y1,z1),Vector3.new(x1+width,y2,z1+depth))
            local mats,occ=terrain:ReadVoxels(region,4)
            local occupied=false
            for i=1,nx do for k=1,#occ[i] do for j=1,nz do
                if occ[i][k][j]>0 then occupied=true;break end
            end if occupied then break end end if occupied then break end end
            if occupied then
                complete=false;skipped+=1;continue
            end
            local corner=Vector3int16.new(x1/4,y1/4,z1/4)
            local backupName=string.format("%s_%d_%d",name,bx,bz)
            if not backup:FindFirstChild(backupName) then
                local copy=terrain:CopyRegion(Region3int16.new(corner,
                    Vector3int16.new((x1+width)/4-1,y2/4-1,(z1+depth)/4-1)))
                copy.Name=backupName
                copy:SetAttribute("Corner",Vector3.new(corner.X,corner.Y,corner.Z))
                copy.Parent=backup
            end
            for i=1,nx do for k=1,#occ[i] do for j=1,nz do
                local bottom=y1+(k-1)*4
                local y=h[i][j]
                local density=math.clamp((y-bottom)/4,0,1)
                if bottom<y-20 then density=0 end
                if density>0 then
                    mats[i][k][j]=Enum.Material.Sand
                    occ[i][k][j]=density
                end
            end end end
            terrain:WriteVoxels(region,4,mats,occ)
            built+=1
            task.wait()
        end end
        if complete then
            old:SetAttribute("NativeTerrainRepair",true)
            old:SetAttribute("NativeTerrainOriginalTransparency",old.Transparency)
            old.Transparency=1
        end
        task.wait()
    end end
end)
for p,v in pairs(query) do p.CanQuery=v end
assert(ok,tostring(err))
return {chunks=built,skipped=skipped,preview=PREVIEW}
