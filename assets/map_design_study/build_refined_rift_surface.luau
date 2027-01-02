--!strict
-- Studio Edit. Build low, separated Deep Rift landforms from the shared coastline definition.
-- The caller supplies COASTS from RiftIslandCoasts.luau.
local AssetService = game:GetService("AssetService")
local storage = game:GetService("ServerStorage")
local stage = storage:WaitForChild("NativeLandStageRefined")
assert(not stage:FindFirstChild("DeepReef"))
local folder=Instance.new("Folder")
folder.Name="DeepReef"
folder.Parent=stage

local function smooth(t: number): number
	t = math.clamp(t, 0, 1)
	return t*t*(3-2*t)
end
local function distance(x: number, z: number): number
	local result = -100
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
local x0, z0 = -1180, -4630
local nx, nz, step = 222, 220, 5
for i = 0, nx do
	nodes[i] = {}
	for j = 0, nz do
		local x = x0+i*step+math.noise(i*.73,j*.73,12)*.5
		local z = z0+j*step+math.noise(i*.73,j*.73,27)*.5
		local d = distance(x,z)
		local y = -5+8.3*smooth((d+15)/25)
			+smooth((d-4)/32)*(1.0+math.noise(x*.012,z*.012,8)*1.3
				+math.noise(x*.033,z*.033,5)*.45)
		local dock = math.sqrt(math.max(0,math.abs(x+887.5)-23)^2+math.max(0,math.abs(z+4050)-5)^2)
		local shop = math.sqrt(math.max(0,math.abs(x+864)-13)^2+math.max(0,math.abs(z+4050)-13)^2)
		y += (math.min(y,1.85)-y)*(1-smooth(dock/6))
		y += (2.25-y)*(1-smooth(shop/8))
		if d < -20 then
			local h = workspace:Raycast(Vector3.new(x,30,z),Vector3.new(0,-200,0),floor)
			local bottom = if h then h.Position.Y else -35
			y += (bottom-.6-y)*smooth((-d-20)/70)
		end
		local v = math.clamp(.45+math.noise(x*.018,z*.018,8)*.38
			+math.noise(x*.055,z*.055,3)*.08,0,1)
		local edge = math.noise(x*.025,z*.025,3)*5
		local col = Color3.fromRGB(143,130,99):Lerp(Color3.fromRGB(200,180,138),smooth((d+7)/14))
		local grass = Color3.fromRGB(102,130,72):Lerp(Color3.fromRGB(143,157,89),v)
		local rock = Color3.fromRGB(91,106,101):Lerp(Color3.fromRGB(137,142,120),v)
		local exposure = smooth((math.noise(x*.014,z*.014,19)-.12)/.65)
		col = col:Lerp(grass:Lerp(rock,exposure*.42),smooth((d-4+edge)/26))
		col = col:Lerp(Color3.fromRGB(105,124,111),smooth((-d-10)/45)*.8)
		nodes[i][j] = {p=Vector3.new(x,y,z),d=d,col=col}
	end
	if i%8 == 0 then task.wait() end
end
local count=0
local thickness=.12
type Vertex={p:Vector3,col:Color3,d:number}
local function triangle(a:Vertex,b:Vertex,c:Vertex)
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
  p.Size=Vector3.new(thickness,height,width)
  p.CFrame=CFrame.fromMatrix(center-normal*thickness/2,r,u,bk)
  p.Color=col;p.Material=Enum.Material.Plastic;p.Anchored=true
  p.CanTouch=false;p.CastShadow=false;p.Parent=folder
  count+=1
 end
 make(math.abs((bp-ap):Dot(back)),(ap+bp)/2,right,up,back)
 make(math.abs((cp-ap):Dot(back)),(ap+cp)/2,-right,up,-back)
end

local stride=1
for i=0,nx-1,stride do
 for j=0,nz-1,stride do
  local ei,ej=math.min(i+stride,nx),math.min(j+stride,nz)
  local a,b,c,d=nodes[i][j],nodes[ei][j],nodes[ei][ej],nodes[i][ej]
  if (a.d+c.d)*.5 < -90 then continue end
  if (i/stride+j/stride)%2==0 then triangle(a,b,c);triangle(a,c,d)
  else triangle(a,b,d);triangle(b,c,d) end
 end
 if i%8==0 then task.wait() end
end
return {wedges=count,stage=folder:GetFullName()}



