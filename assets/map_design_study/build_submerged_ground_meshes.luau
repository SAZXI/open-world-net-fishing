--!strict
-- Studio Edit. Bake underwater GroundFacet surfaces into static mesh tiles.
-- Slightly inset closed prisms avoid non-manifold edges in the CSG bake.
-- Smooth shared normals and colors preserve the appearance of a continuous surface.
-- Original parts remain in place for collision and recovery.
local FIRST_X,LAST_X,FIRST_Z,LAST_Z = -100,100,-100,100
local assets=game:GetService("AssetService")
local geometry=game:GetService("GeometryService")
local run=game:GetService("RunService")
assert(not run:IsRunning(),"Use Edit mode")
local w=workspace
local roots={w.SunnyIsland.Terrain,w.LanternHarbor.Terrain,
	w.OuterWaters.Driftshore.RebuiltTerrain21,w.OuterWaters.DeepReef.RiftTerrain}
local output=w:FindFirstChild("SubmergedGroundMeshes")
if not output then
	output=Instance.new("Folder");output.Name="SubmergedGroundMeshes";output.Parent=w
end
local vertices={}
local buckets={}
local triangles={}
local tileSize=200
local cell=.5
local function bucketKey(x:number,z:number):string return x..":"..z end
local function vertex(p:Vector3,c:Color3):number
	local bx,bz=math.floor(p.X/cell),math.floor(p.Z/cell)
	for dx=-1,1 do for dz=-1,1 do
		local ids=buckets[bucketKey(bx+dx,bz+dz)]
		if ids then for _,id in ipairs(ids) do
			local v=vertices[id]
			local q=v.sum/v.count
			if (Vector2.new(p.X-q.X,p.Z-q.Z)).Magnitude < .35 and math.abs(p.Y-q.Y)<.5 then
				v.sum+=p;v.count+=1
				v.r+=c.R;v.g+=c.G;v.b+=c.B
				return id
			end
		end end
	end end
	local id=#vertices+1
	vertices[id]={sum=p,count=1,r=c.R,g=c.G,b=c.B,normal=Vector3.zero}
	local key=bucketKey(bx,bz);buckets[key]=buckets[key] or {};table.insert(buckets[key],id)
	return id
end
for _,root in ipairs(roots) do
	for k,p in ipairs(root:GetChildren()) do
		if not p:IsA("WedgePart") or p.Name~="GroundFacet" then continue end
		local s,cf=p.Size,p.CFrame
		local sign=if cf.RightVector.Y>0 then 1 else -1
		local x=sign*s.X/2
		local a=cf:PointToWorldSpace(Vector3.new(x,-s.Y/2,-s.Z/2))
		local b=cf:PointToWorldSpace(Vector3.new(x,-s.Y/2,s.Z/2))
		local c=cf:PointToWorldSpace(Vector3.new(x,s.Y/2,s.Z/2))
		if (b-a):Cross(c-a).Y<0 then b,c=c,b end
		if (b-a):Cross(c-a).Magnitude<.01 then continue end
		local ia,ib,ic=vertex(a,p.Color),vertex(b,p.Color),vertex(c,p.Color)
		if ia==ib or ib==ic or ic==ia then continue end
		table.insert(triangles,{a=ia,b=ib,c=ic,source=p,sub=math.max(a.Y,b.Y,c.Y)<-.3})
		if k%1500==0 then task.wait() end
	end
end
local tiles={}
for _,t in ipairs(triangles) do
	local a,b,c=vertices[t.a].sum/vertices[t.a].count,vertices[t.b].sum/vertices[t.b].count,vertices[t.c].sum/vertices[t.c].count
	local n=(b-a):Cross(c-a)
	if n.Y<0 then n=-n end
	for _,id in ipairs({t.a,t.b,t.c}) do vertices[id].normal+=n end
	if t.sub then
		local center=(a+b+c)/3
		local tx,tz=math.floor(center.X/tileSize),math.floor(center.Z/tileSize)
		if tx>=FIRST_X and tx<=LAST_X and tz>=FIRST_Z and tz<=LAST_Z then
			local key=bucketKey(tx,tz)
			tiles[key]=tiles[key] or {x=tx,z=tz,faces={}}
			table.insert(tiles[key].faces,t)
		end
	end
end
task.wait()
local built,hidden=0,0
for key,tile in pairs(tiles) do
	local name="Ground_"..key
	if output:FindFirstChild(name) then continue end
	local minY,maxY=math.huge,-math.huge
	for _,t in ipairs(tile.faces) do for _,id in ipairs({t.a,t.b,t.c}) do
		local p=vertices[id].sum/vertices[id].count
		minY=math.min(minY,p.Y);maxY=math.max(maxY,p.Y)
	end end
	local origin=Vector3.new((tile.x+.5)*tileSize,(minY+maxY-3)/2,(tile.z+.5)*tileSize)
	local mesh=assets:CreateEditableMesh()

 local first=tile.faces[1]
 for _,t in ipairs(tile.faces) do
  local ids={t.a,t.b,t.c}
  local points={}
  for i,id in ipairs(ids) do local v=vertices[id];points[i]=v.sum/v.count end
  local center=(points[1]+points[2]+points[3])/3
  local top,low,ns,cs={},{},{},{}
  for i,id in ipairs(ids) do
   local v=vertices[id]
   local p=points[i]:Lerp(center,.0005)-origin
   top[i]=mesh:AddVertex(p);low[i]=mesh:AddVertex(p-Vector3.new(0,3,0))
   ns[i]=mesh:AddNormal(if v.normal.Magnitude>.001 then v.normal.Unit else Vector3.yAxis)
   cs[i]=mesh:AddColor(Color3.new(v.r/v.count,v.g/v.count,v.b/v.count),1)
  end
  local f=mesh:AddTriangle(top[1],top[2],top[3])
  mesh:SetFaceNormals(f,ns);mesh:SetFaceColors(f,cs)
  mesh:AddTriangle(low[3],low[2],low[1])
  for i=1,3 do local j=i%3+1
   mesh:AddTriangle(top[i],low[i],low[j]);mesh:AddTriangle(top[i],low[j],top[j])
  end
 end
	local part=assets:CreateMeshPartAsync(Content.fromObject(mesh),{CollisionFidelity=Enum.CollisionFidelity.Box})
	local inner=Instance.new("Part");inner.Size=Vector3.new(.1,.1,.1)
	local first=tile.faces[1]
	local a,b,c=vertices[first.a],vertices[first.b],vertices[first.c]
	local at=(a.sum/a.count+b.sum/b.count+c.sum/c.count)/3-Vector3.new(0,1.5,0)-origin
	inner.CFrame=part.CFrame*CFrame.new(at)
	local ok,res=pcall(function()
		return geometry:UnionAsync(part,{inner},{SplitApart=false,CollisionFidelity=Enum.CollisionFidelity.Box,RenderFidelity=Enum.RenderFidelity.Precise})
	end)
	part:Destroy();inner:Destroy();mesh:Destroy()
	assert(ok,tostring(res))
	local baked=res[1]
	assert(baked and baked:IsA("MeshPart"),"Expected baked MeshPart")
	baked.CFrame=CFrame.new(origin);baked.Name=name
	baked.Anchored=true;baked.CanCollide=false;baked.CanTouch=false;baked.CanQuery=false
	baked.CastShadow=false;baked.Material=Enum.Material.Plastic;baked.Color=Color3.new(1,1,1)
	baked.Parent=output
	for _,t in ipairs(tile.faces) do
		local p=t.source
		if p:GetAttribute("SubmergedOriginalTransparency")==nil then
			p:SetAttribute("SubmergedOriginalTransparency",p.Transparency)
		end
		p.Transparency=1
		hidden+=1
	end
	built+=1
	task.wait()
end
return {built=built,hidden=hidden,total=#output:GetChildren()}
