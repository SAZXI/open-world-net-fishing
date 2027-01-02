--!strict
-- Studio Edit. Add slanted, embedded rock ridges to the sea-stack surface.
local root=workspace.OuterWaters.SunkenReach
local rock=assert(root:FindFirstChild("SeaStackRock"))
assert(not root:FindFirstChild("SeaStackRelief"))
local query=RaycastParams.new()
query.FilterType=Enum.RaycastFilterType.Include
query.FilterDescendantsInstances={rock}
local origin=Vector3.new(1186,0,-5620)
local U,V=Vector3.new(.8,0,-.6),Vector3.new(.6,0,.8)
local folder=Instance.new("Folder");folder.Name="SeaStackRelief";folder.Parent=root
local dark,light=Color3.fromRGB(88,97,99),Color3.fromRGB(157,153,137)
local count=0
local function triangle(a:Vector3,b:Vector3,c:Vector3,col:Color3)
	local center=(a+b+c)/3
	a=center+(a-center)*1.01;b=center+(b-center)*1.01;c=center+(c-center)*1.01
	if (a-b).Magnitude>(b-c).Magnitude and (a-b).Magnitude>=(c-a).Magnitude then
		a,b,c=c,a,b
	elseif (c-a).Magnitude>(b-c).Magnitude then a,b,c=b,c,a end
	if (c-b).Magnitude<.05 then return end
	local back=(c-b).Unit
	local foot=b+back*(a-b):Dot(back)
	local h=(a-foot).Magnitude
	if h<.05 then return end
	local up=(a-foot).Unit;local right=up:Cross(back).Unit
	local function wedge(v:Vector3,w:Vector3,dir:number)
		local len=(w-v).Magnitude
		if len<.05 then return end
		local p=Instance.new("WedgePart");p.Name="JointFacet"
		p.Size=Vector3.new(.25,h+.01,len+.01)
		local mid=(v+w)/2+up*h/2
		p.CFrame=if dir==1 then CFrame.fromMatrix(mid-right*.125,right,up,back)
			else CFrame.fromMatrix(mid+right*.125,-right,up,-back)
		p.Color=col;p.Material=Enum.Material.Slate;p.Anchored=true
		p.CanTouch=false;p.CastShadow=false;p.Parent=folder;count+=1
	end
	wedge(b,foot,1);wedge(foot,c,-1)
end
-- Start angle, end angle, base height, crest height, angular half-width, relief.
local ridges={
	{8,24,-30,108,13,6},{43,57,-25,139,15,8},
	{108,123,27,188,16,7},{142,151,-36,150,18,9},
	{179,193,-30,132,17,7},{216,228,-28,165,15,8},
	{253,262,-25,115,17,6},{282,294,-35,177,18,9},
	{322,335,-28,137,16,7},
}
local across={-1,-.48,0,.4,1}
local lift={-1,.36,1,.48,-1}
for _,r in ridges do
	local rows={}
	local steps=9
	for j=0,steps do
		local t=j/steps
		local y=r[3]+(r[4]-r[3])*t
		local angle=r[1]+(r[2]-r[1])*t+1.7*math.sin(t*math.pi*2)
		local strength=math.sin(t*math.pi)^.8
		local row={}
		for k,s in across do
			local a=math.rad(angle+s*r[5]*(.5+.5*strength))
			local d=U*math.cos(a)+V*math.sin(a)
			local yy=y+s*2*strength
			local c=origin+Vector3.new(0,yy,0)
			local hit=workspace:Raycast(c+d*180,-d*180,query)
			if hit and (hit.Position-c).Magnitude>3 then
				local offset=if k==1 or k==5 then -1.4 else lift[k]*r[6]*strength-1.2
				row[k]=hit.Position+d*offset
			end
		end
		rows[j+1]=row
	end
	for j=1,steps do
		for k=1,4 do
			local a,b,c,d=rows[j][k],rows[j][k+1],rows[j+1][k+1],rows[j+1][k]
			if a and b and c and d and (a-d).Magnitude<45 and (b-c).Magnitude<45 then
				local col=dark:Lerp(light,.52+.08*math.sin(j*1.8+k))
				triangle(a,b,c,col);triangle(a,c,d,col)
			end
		end
	end
	task.wait()
end
return count
