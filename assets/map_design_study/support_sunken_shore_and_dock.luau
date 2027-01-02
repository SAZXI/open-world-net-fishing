--!strict
-- Studio Edit. Add a solid submerged shoal beneath the existing shore apron.
-- Existing seabed and shoreline geometry are preserved.
assert(not game:GetService("RunService"):IsRunning(),"Use Studio Edit mode")
local root=workspace.OuterWaters.SunkenReach
local terrain=workspace.Terrain
local storage=game:GetService("ServerStorage")
assert(not storage:FindFirstChild("SunkenShoalTerrainBackup"))
assert(not root:FindFirstChild("DockFoundationSupports"))
local q=RaycastParams.new()
q.FilterType=Enum.RaycastFilterType.Include
q.FilterDescendantsInstances={root.NativeApron}
local samples={}
for x=1170,1320,4 do
	for z=-5620,-5500,4 do
		local h=workspace:Raycast(Vector3.new(x,30,z),Vector3.new(0,-60,0),q)
		if h and h.Position.Y> -20 then
			table.insert(samples,{x=x,z=z,y=math.min(-5,h.Position.Y-6)})
		end
	end
	task.wait()
end
assert(#samples>100,"Missing apron survey")
local backup=Instance.new("Folder");backup.Name="SunkenShoalTerrainBackup";backup.Parent=storage
local changed,voxels=0,0
local size=64
for x0=1024,1471,size do
	for z0=-5760,-5313,size do
		local region=Region3.new(Vector3.new(x0,-144,z0),Vector3.new(x0+size,0,z0+size))
		local mat,occ=terrain:ReadVoxels(region,4)
		local edits=0
		for ix=1,16 do for iz=1,16 do
			local x,z=x0+(ix-.5)*4,z0+(iz-.5)*4
			local height=-200
			for _,s in samples do
				local dx,dz=x-s.x,z-s.z
				local dist2=dx*dx+dz*dz
				if dist2<18000 then height=math.max(height,s.y-math.sqrt(dist2)*1.2) end
			end
			if height> -144 then
				height=math.min(-5,height+2*math.noise(x*.025,z*.025,4))
				for iy=1,36 do
					local fill=math.clamp((height-(-144+(iy-1)*4))/4,0,1)
					local m=mat[ix][iy][iz]
					if fill>occ[ix][iy][iz] and (m==Enum.Material.Air or m==Enum.Material.Sand) then
						mat[ix][iy][iz]=Enum.Material.Sand
						occ[ix][iy][iz]=fill
						edits+=1
					end
				end
			end
		end end
		if edits>0 then
			local corner=Vector3.new(x0/4,-36,z0/4)
			local copy=terrain:CopyRegion(Region3int16.new(
				Vector3int16.new(corner.X,corner.Y,corner.Z),
				Vector3int16.new(corner.X+15,corner.Y+35,corner.Z+15)))
			copy.Name="Tile_"..x0.."_"..z0
			copy:SetAttribute("Corner",corner);copy.Parent=backup
			terrain:WriteVoxels(region,4,mat,occ)
			changed+=1;voxels+=edits
		end
		task.wait()
	end
end
local floor=RaycastParams.new()
floor.FilterType=Enum.RaycastFilterType.Include
floor.FilterDescendantsInstances={terrain,workspace.Seabed,root.NativeApron}
local supports=Instance.new("Folder");supports.Name="DockFoundationSupports";supports.Parent=root
local function ground(x:number,z:number):number
	local h=workspace:Raycast(Vector3.new(x,20,z),Vector3.new(0,-240,0),floor)
	return if h then h.Position.Y else -128
end
local reference=assert(root:FindFirstChild("SunkenReachDock_Pile_1_1")) :: BasePart
local function post(x:number,z:number,top:number,width:number)
	local bottom=ground(x,z)-2
	if bottom>=top then return end
	local p=Instance.new("Part")
	p.Name="SeabedPile";p.Size=Vector3.new(width,top-bottom,width)
	p.Position=Vector3.new(x,(top+bottom)/2,z)
	p.Anchored=true;p.Material=reference.Material;p.Color=reference.Color
	p.Parent=supports
end
for _,p in root:GetChildren() do
	if p:IsA("BasePart") and p.Name:match("^SunkenReachDock_Pile_") then
		post(p.Position.X,p.Position.Z,p.Position.Y-p.Size.Y/2+.25,math.min(p.Size.X,p.Size.Z))
	end
end
for _,x in {1264,1282,1300} do
	for _,z in {-5558,-5552} do post(x,z,2.15,.85) end
end
return {terrainRegions=changed,filledVoxels=voxels,supportParts=#supports:GetChildren()}
