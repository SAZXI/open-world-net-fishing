--!strict
-- Studio Edit. Rebuild the surrounding spikes as rooted rock buttresses.
local root = workspace.OuterWaters.SunkenReach
local storage = game:GetService("ServerStorage")
local old = assert(root:FindFirstChild("SurroundingSpikes"))
assert(not storage:FindFirstChild("SunkenRootedButtressesV1"))
assert(not root:FindFirstChild("RootedButtressStage"))
local source = {}
for _, p in root:GetDescendants() do
	if p:IsA("BasePart") and p.Transparency < .9 and p.Name:match("^SunkenReach_Column_0_") then
		table.insert(source, p)
	end
end
local query = RaycastParams.new()
query.FilterType = Enum.RaycastFilterType.Include
query.FilterDescendantsInstances = source
local foundation = RaycastParams.new()
foundation.FilterType = Enum.RaycastFilterType.Include
foundation.FilterDescendantsInstances = {root.RockFoundationRepair}
local origin = Vector3.new(1186, 0, -5620)
local function radius(d: Vector3, y: number, params: RaycastParams): number?
	local c = origin + Vector3.new(0,y,0)
	local hit = workspace:Raycast(c+d*180,-d*180,params)
	return if hit then (hit.Position-c).Magnitude else nil
end
local stage = Instance.new("Folder")
stage.Name = "RootedButtressStage"
stage.Parent = root
local rng = Random.new(67319)
local baseColor = Color3.fromRGB(76,92,96)
local tipColor = Color3.fromRGB(106,117,112)
local count = 0
local function triangle(a: Vector3,b: Vector3,c: Vector3,color: Color3,parent: Instance)
	local center = (a+b+c)/3
	a=center+(a-center)*1.009; b=center+(b-center)*1.009; c=center+(c-center)*1.009
	if (a-b).Magnitude>(b-c).Magnitude and (a-b).Magnitude>=(c-a).Magnitude then
		a,b,c=c,a,b
	elseif (c-a).Magnitude>(b-c).Magnitude then
		a,b,c=b,c,a
	end
	if (c-b).Magnitude<.05 then return end
	local back=(c-b).Unit
	local foot=b+back*(a-b):Dot(back)
	local h=(a-foot).Magnitude
	if h<.05 then return end
	local up=(a-foot).Unit
	local right=up:Cross(back).Unit
	local function wedge(v: Vector3,w: Vector3,dir: number)
		local len=(w-v).Magnitude
		if len<.05 then return end
		local p=Instance.new("WedgePart")
		p.Name="ButtressFacet"
		p.Size=Vector3.new(.25,h+.01,len+.01)
		local mid=(v+w)/2+up*h/2
		p.CFrame=if dir==1 then CFrame.fromMatrix(mid-right*.125,right,up,back)
			else CFrame.fromMatrix(mid+right*.125,-right,up,-back)
		p.Color=color; p.Material=Enum.Material.Plastic; p.Anchored=true
		p.CanTouch=false; p.CastShadow=false; p.Parent=parent
		count+=1
	end
	wedge(b,foot,1); wedge(foot,c,-1)
end
-- Leave the dock and cave approach clear on the northeast side.
local angles={68,79,116,143,155,202,236,250,302,343}
for index, angle in angles do
	local a=math.rad(angle)
	local d=Vector3.new(math.cos(a),0,math.sin(a))
	local tangent=Vector3.new(-d.Z,0,d.X)
	local r0=radius(d,-8,query)
	if not r0 then continue end
	local tipY=({9,20,7,15,25,10,18,6,14,8})[index]
	local tipR=radius(d,tipY,query) or r0*.94
	local width=rng:NextNumber(.82,1.16)
	local rings={}
	local levels={
		{-148,-22,15,10},{-110,-19,13,9},{-72,-13,11,8},
		{-40,-6,9,7},{-14,-2,7,5},{0,-1,4.5,3.5},
	}
	local ribs={}
	local n=7
	for k=1,n do ribs[k]=rng:NextNumber(.82,1.14) end
	for j,l in levels do
		local y=l[1]
		local surface=if y < -15 then radius(d,y,foundation) else radius(d,y,query)
		local r=surface or (r0+l[2])
		local center=origin+d*(r+l[2])+Vector3.new(0,y,0)
		local ring={}
		for k=1,n do
			local t=(k-1)*2*math.pi/n
			local v=center+d*(math.cos(t)*l[3]*width*ribs[k])
				+tangent*(math.sin(t)*l[4]*width*ribs[k])
			ring[k]=v+Vector3.new(0,if j<5 then math.sin(t*2+index)*1.1 else 0,0)
		end
		rings[j]=ring
	end
	local topCenter=origin+d*(tipR+2)+Vector3.new(0,tipY,0)
	local shoulder={}
	for k=1,n do
		local t=(k-1)*2*math.pi/n
		shoulder[k]=origin+d*(tipR+2+math.cos(t)*1.8*width)
			+tangent*math.sin(t)*1.6*width+Vector3.new(0,tipY*.65,0)
	end
	table.insert(rings,shoulder)
	local group=Instance.new("Folder"); group.Name=string.format("Buttress_%02d",index); group.Parent=stage
	for j=1,#rings-1 do
		local col=baseColor:Lerp(tipColor,math.clamp((j-1)/5,0,1))
		for k=1,n do
			local nextK=k%n+1
			local v,w,x,y=rings[j][k],rings[j][nextK],rings[j+1][nextK],rings[j+1][k]
			triangle(v,w,x,col,group); triangle(v,x,y,col,group)
		end
	end
	for k=1,n do
		triangle(rings[#rings][k],rings[#rings][k%n+1],topCenter,tipColor,group)
	end
	task.wait()
end
-- Keep the previous spikes recoverable.
old.Name="SunkenRootedButtressesV1"
old.Parent=storage
stage.Name="SurroundingSpikes"
return {facets=count,buttresses=#stage:GetChildren()}
