--!strict
-- Studio Edit. Build low, separated Deep Rift landforms from the shared coastline definition.
-- The caller supplies COASTS from RiftIslandCoasts.luau.
local AssetService = game:GetService("AssetService")
local storage = game:GetService("ServerStorage")
local stage = workspace
assert(not stage:FindFirstChild("DeepReefCoastCandidate"))
local COASTS = require(game:GetService("ReplicatedStorage").Shared.RiftIslandCoasts)
local folder=Instance.new("Folder")
folder.Name="DeepReefCoastCandidate"
folder.Parent=stage

local function smooth(t: number): number
	t = math.clamp(t, 0, 1)
	return t*t*(3-2*t)
end
local function distance(x: number, z: number): number
	local result = -1000
	for _, coast in COASTS do
		local poly = coast.Polygon
		local inside = false
		local best = 1e9
		for i = 1, #poly do
			local a, b = poly[i], poly[i % #poly + 1]
			if (a.Z > z) ~= (b.Z > z) and x < (b.X-a.X)*(z-a.Z)/(b.Z-a.Z)+a.X then
				inside = not inside
			end
			local dx, dz = b.X-a.X, b.Z-a.Z
			local t = math.clamp(((x-a.X)*dx+(z-a.Z)*dz)/(dx*dx+dz*dz), 0, 1)
			best = math.min(best, (x-a.X-t*dx)^2+(z-a.Z-t*dz)^2)
		end
		result = math.max(result, (if inside then 1 else -1)*math.sqrt(best))
	end
	return result + math.noise(x*.09,z*.09,4)*.7
end
local floor = RaycastParams.new()
floor.FilterType = Enum.RaycastFilterType.Include
floor.FilterDescendantsInstances = {workspace.Seabed}
local nodes = {}
local x0, z0 = -1300, -4760
local nx, nz, step = 126, 135, 10
for i = 0, nx do
	nodes[i] = {}
	for j = 0, nz do
		local x = x0+i*step+math.noise(i*.73,0,12)*.5
		local z = z0+j*step+math.noise(0,j*.73,27)*.5
		local d = distance(x,z)
		local y = -8*(1-smooth((d+52)/52))+2.55*smooth(d/30)
   +smooth((d-8)/32)*(.35+math.noise(x*.012,z*.012,8)*.65
    +math.noise(x*.033,z*.033,5)*.20)
		local dock = math.sqrt(math.max(0,math.abs(x+887.5)-23)^2+math.max(0,math.abs(z+4050)-5)^2)
		local shop = math.sqrt(math.max(0,math.abs(x+864)-13)^2+math.max(0,math.abs(z+4050)-13)^2)
		y += (math.min(y,1.85)-y)*(1-smooth(dock/6))
		y += (2.25-y)*(1-smooth(shop/8))
		if d < 0 then
            local u = -d
            y = -.11*u - .001*u*u
            local h = workspace:Raycast(Vector3.new(x,30,z),Vector3.new(0,-220,0),floor)
            local bottom = if h then h.Position.Y else -95
            y = math.max(bottom-.6, y + (bottom-.6-y)*smooth((u-140)/80))
        end
		local v = math.clamp(.45+math.noise(x*.018,z*.018,8)*.38
			+math.noise(x*.055,z*.055,3)*.08,0,1)
		local edge = math.noise(x*.025,z*.025,3)*5
		local col = Color3.fromRGB(143,130,99):Lerp(Color3.fromRGB(200,180,138),smooth((d+15)/30))
		local grass = Color3.fromRGB(102,130,72):Lerp(Color3.fromRGB(143,157,89),v)
		local rock = Color3.fromRGB(91,106,101):Lerp(Color3.fromRGB(137,142,120),v)
		local exposure = smooth((math.noise(x*.014,z*.014,19)-.12)/.65)
		col = col:Lerp(grass:Lerp(rock,exposure*.42),smooth((d-2+edge)/34))
		col = col:Lerp(Color3.fromRGB(105,124,111),smooth((-d-30)/46)*.8)
		nodes[i][j] = {p=Vector3.new(x,y,z),d=d,col=col}
	end
	if i%8 == 0 then task.wait() end
end
local count=0
local thickness=.12
type Vertex={p:Vector3,col:Color3,d:number}
local function fullTriangle(a:Vertex,b:Vertex,c:Vertex)
 local normal=(c.p-a.p):Cross(b.p-a.p)
 if normal.Magnitude<.01 then return end
 normal=normal.Unit
 if normal.Y<0 then normal=-normal end
 local col=Color3.new((a.col.R+b.col.R+c.col.R)/3,(a.col.G+b.col.G+c.col.G)/3,(a.col.B+b.col.B+c.col.B)/3)
 local function quant(v:number):number return math.clamp(math.round(v*255/4)*4/255,0,1) end
 col=Color3.new(quant(col.R),quant(col.G),quant(col.B))
 local ap,bp,cp=a.p,b.p,c.p
 local ab,ac,bc=(bp-ap).Magnitude,(cp-ap).Magnitude,(cp-bp).Magnitude
 if ab>ac and ab>bc then cp,ap=ap,cp elseif ac>bc and ac>ab then ap,bp=bp,ap end
 local right=(cp-ap):Cross(bp-ap).Unit
 local back=(cp-bp).Unit
 local up=back:Cross(right).Unit
 local height=math.abs((ap-bp):Dot(up))
 if height<.05 then return end
 local function make(width:number,center:Vector3,r:Vector3,u:Vector3,bk:Vector3)
  if width<.05 then return end
  local p=Instance.new("WedgePart")
  p.Name="GroundFacet"
  p.Size=Vector3.new(thickness,height+.22,width+.22)
  p.CFrame=CFrame.fromMatrix(center-normal*thickness/2,r,u,bk)
  p.Color=col;p.Material=Enum.Material.Plastic;p.Anchored=true
  p.CanTouch=false;p.CastShadow=false;p.Parent=folder
  count+=1
 end
 make(math.abs((bp-ap):Dot(back)),(ap+bp)/2,right,up,back)
 make(math.abs((cp-ap):Dot(back)),(ap+cp)/2,-right,up,-back)
end


-- Use a single native wedge for nearly right triangles. Retain the exact
-- two-wedge construction wherever a slope would leave a visible seam.
local function triangle(a:Vertex,b:Vertex,c:Vertex)
 local vs={a,b,c}
 local corner=1;local error=math.huge
 for i=1,3 do
  local u=vs[i%3+1].p-vs[i].p
  local v=vs[(i+1)%3+1].p-vs[i].p
  if u.Magnitude<.05 or v.Magnitude<.05 then return end
  local e=math.abs(u.Unit:Dot(v.Unit))
  if e<error then corner=i;error=e end
 end
 if error>.006 then fullTriangle(a,b,c);return end
 local base=vs[corner].p
 local top=vs[corner%3+1].p
 local foot=vs[(corner+1)%3+1].p
 local up=(top-base).Unit
 local back=(base-foot)-up*((base-foot):Dot(up))
 if back.Magnitude<.05 then return end
 back=back.Unit
 local right=up:Cross(back).Unit
 if right.Y<0 then
  top,foot=foot,top
  up=(top-base).Unit
  back=((base-foot)-up*((base-foot):Dot(up))).Unit
  right=up:Cross(back).Unit
 end
 local h=(top-base).Magnitude
 local w=(base-foot):Dot(back)
 if h<.05 or w<.05 then return end
 local col=Color3.new((a.col.R+b.col.R+c.col.R)/3,(a.col.G+b.col.G+c.col.G)/3,(a.col.B+b.col.B+c.col.B)/3)
 local function q(v:number):number return math.clamp(math.round(v*255/4)*4/255,0,1) end
 local p=Instance.new("WedgePart")
 p.Name="GroundFacet"
 p.Size=Vector3.new(.12,h+.235,w+.235)
 p.CFrame=CFrame.fromMatrix(base+up*h/2-back*w/2-right*.06,right,up,back)
 p.Color=Color3.new(q(col.R),q(col.G),q(col.B));p.Material=Enum.Material.Plastic
 p.Anchored=true;p.CanTouch=false;p.CastShadow=false;p.Parent=folder
 count+=1
end

local stride=1
for i=0,nx-1,stride do
 for j=0,nz-1,stride do
  local ei,ej=math.min(i+stride,nx),math.min(j+stride,nz)
  local a,b,c,d=nodes[i][j],nodes[ei][j],nodes[ei][ej],nodes[i][ej]
  if (a.d+c.d)*.5 < -225 then continue end
  if (i/stride+j/stride)%2==0 then triangle(a,b,c);triangle(a,c,d)
  else triangle(a,b,d);triangle(b,c,d) end
 end
 if i%8==0 then task.wait() end
end
return {wedges=count,stage=folder:GetFullName()}



