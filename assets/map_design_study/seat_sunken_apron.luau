--!strict
-- Studio Edit. Bring the added shoal into contact with the existing apron.
assert(not game:GetService("RunService"):IsRunning())
local root=workspace.OuterWaters.SunkenReach
local terrain=workspace.Terrain
local storage=game:GetService("ServerStorage")
assert(not storage:FindFirstChild("SunkenApronContactBackup"))
local q=RaycastParams.new()
q.FilterType=Enum.RaycastFilterType.Include
q.FilterDescendantsInstances={root.NativeApron}
local backup=Instance.new("Folder");backup.Name="SunkenApronContactBackup";backup.Parent=storage
local changed=0
for x0=1152,1280,64 do for z0=-5632,-5504,64 do
	local reg=Region3.new(Vector3.new(x0,-24,z0),Vector3.new(x0+64,0,z0+64))
	local mat,occ=terrain:ReadVoxels(reg,4)
	local edits=0
	for x=1,16 do for z=1,16 do
		local h=workspace:Raycast(Vector3.new(x0+(x-.5)*4,30,z0+(z-.5)*4),Vector3.new(0,-60,0),q)
		if h and h.Position.Y> -20 then
			local top=math.min(-1.5,h.Position.Y-.5)
			for y=1,6 do
				local fill=math.clamp((top-(-24+(y-1)*4))/4,0,1)
				if fill>occ[x][y][z] and (mat[x][y][z]==Enum.Material.Air or mat[x][y][z]==Enum.Material.Sand) then
					mat[x][y][z]=Enum.Material.Sand;occ[x][y][z]=fill;edits+=1
				end
			end
		end
	end end
	if edits>0 then
		local corner=Vector3.new(x0/4,-6,z0/4)
		local copy=terrain:CopyRegion(Region3int16.new(
			Vector3int16.new(corner.X,corner.Y,corner.Z),
			Vector3int16.new(corner.X+15,corner.Y+5,corner.Z+15)))
		copy.Name="Tile_"..x0.."_"..z0;copy:SetAttribute("Corner",corner);copy.Parent=backup
		terrain:WriteVoxels(reg,4,mat,occ);changed+=1
	end
	task.wait()
end end
return changed
