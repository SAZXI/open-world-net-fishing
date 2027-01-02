--!strict
-- Studio Edit. Reshape Sunken Reach as an eroded, asymmetric sea stack.
local root = workspace.OuterWaters.SunkenReach
local storage=game:GetService("ServerStorage")
assert(not storage:FindFirstChild("SeaStackRockV2"))
local previous=root:FindFirstChild("SeaStackRock")
local U = Vector3.new(.8,0,-.6)
local V = Vector3.new(.6,0,.8)
local origin = Vector3.new(1186,0,-5620)
local function localPoint(u:number,y:number,v:number):Vector3
	return origin+U*u+V*v+Vector3.new(0,y,0)
end
-- Height, left/right extent, back/front extent. The ledge at 150
-- separates the lower shoulder from the main summit.
local profile = {
	{-150,-105,110,-100,115},{-118,-94,98,-89,103},
	{-85,-83,88,-78,94},{-55,-75,80,-70,88},
	{-30,-70,76,-65,83},{-8,-68,73,-62,79},
	{-5,-67,72,-61,78},{4,-65,70,-60,77},
	{14,-64,68,-59,75},{24,-62,66,-57,72},
	{39,-59,58,-54,67},{58,-55,50,-49,61},
	{80,-51,43,-44,56},{101,-48,31,-40,50},
	{120,-45,17,-36,45},{137,-42,4,-33,40},
	{149,-40,0,-30,35},{157,-39,-3,-29,32},
	{174,-37,-7,-26,28},{192,-34,-11,-22,23},
	{209,-32,-16,-18,17},{225,-30,-20,-13,10},
	{239,-28,-23,-8,3},{248,-26,-24,-4,-1},
}
local angles={}
for a=0,350,10 do table.insert(angles,a) end
table.insert(angles,75);table.insert(angles,85);table.sort(angles)
local rings={}
for j,s in profile do
	local ring={}
	local y=s[1]
	for i,deg in angles do
		local a=math.rad(deg)
		local cu,cv=(s[2]+s[3])/2,(s[4]+s[5])/2
		local ru,rv=(s[3]-s[2])/2,(s[5]-s[4])/2
		-- Persistent joint lines create ridges running through several beds.
		local ridge=1+.13*math.sin(3*a+.7+y*.003)+.09*math.sin(7*a-.4+y*.004)
			+.045*math.sin(11*a+j*.18)
			-.13*math.max(0,math.cos(5*a+y*.009))^12
			+.16*math.noise(math.cos(a)*3,math.sin(a)*3,y*.024)
		local u=cu+ru*math.cos(a)*ridge
		local v=cv+rv*math.sin(a)*ridge
		local jitter=if y>=-8 and y<=24 then 0 else
			math.min(6,ru*.18)*(math.sin(2*a+.5)+.35*math.sin(5*a+j*.6))
		ring[i]=localPoint(u,y+jitter,v)
	end
	rings[j]=ring
end
local folder=Instance.new("Folder");folder.Name="SeaStackStage";folder.Parent=root
local count=0
local function triangle(a:Vector3,b:Vector3,c:Vector3,color:Color3)
	local centroid=(a+b+c)/3
	a=centroid+(a-centroid)*1.008
	b=centroid+(b-centroid)*1.008
	c=centroid+(c-centroid)*1.008
	if (a-b).Magnitude>(b-c).Magnitude and (a-b).Magnitude>=(c-a).Magnitude then
		a,b,c=c,a,b
	elseif (c-a).Magnitude>(b-c).Magnitude then a,b,c=b,c,a end
	if (c-b).Magnitude<.05 then return end
	local back=(c-b).Unit
	local foot=b+back*(a-b):Dot(back)
	local h=(a-foot).Magnitude
	if h<.05 then return end
	local up=(a-foot).Unit
	local right=up:Cross(back).Unit
	local function wedge(v:Vector3,w:Vector3,dir:number)
		local len=(w-v).Magnitude
		if len<.05 then return end
		local p=Instance.new("WedgePart");p.Name="RockBed"
		p.Size=Vector3.new(.25,h+.01,len+.01)
		local mid=(v+w)/2+up*h/2
		p.CFrame=if dir==1 then CFrame.fromMatrix(mid-right*.125,right,up,back)
			else CFrame.fromMatrix(mid+right*.125,-right,up,-back)
		p.Color=color;p.Material=Enum.Material.Slate;p.Anchored=true
		p.CanTouch=false;p.CastShadow=false;p.Parent=folder;count+=1
	end
	wedge(b,foot,1);wedge(foot,c,-1)
end
local dark=Color3.fromRGB(88,97,99)
local light=Color3.fromRGB(157,153,137)
local n=#angles
for j=1,#rings-1 do
	for i=1,n do
		local k=i%n+1
		local angle=angles[i]
		local y=profile[j][1]
		-- Keep the existing cave entrance clear.
		local opening=y>=-5 and y<24 and angle>=70 and angle<90
		if y==14 and (angle==70 or angle==85) then
			local a,b,c,d=rings[j][i],rings[j][k],rings[j+1][k],rings[j+1][i]
			if angle==70 then triangle(a,c,d,dark:Lerp(light,.4))
			else triangle(b,c,d,dark:Lerp(light,.4)) end
		elseif not opening then
			local a,b,c,d=rings[j][i],rings[j][k],rings[j+1][k],rings[j+1][i]
			local mid=(rings[j][i]+rings[j+1][k])/2-origin
			local u,v=mid:Dot(U),mid:Dot(V)
			local tone=math.clamp(.53+.23*math.noise(u*.065,y*.04,v*.065)
				+.09*math.sin((y+u*.62-v*.21)*.16),0,1)
			local col=dark:Lerp(light,tone)
			if (i+j)%2==0 then triangle(a,b,c,col);triangle(a,c,d,col)
			else triangle(a,b,d,col);triangle(b,c,d,col) end
		end
	end
	task.wait()
end
local tip=localPoint(-25,251,-3)
for i=1,n do triangle(rings[#rings][i],rings[#rings][i%n+1],tip,light:Lerp(dark,.5)) end
-- A subsidiary ridge rises from the main mass on the seaward side.
local shoulderProfile={
	{-55,29,-2,38,35},{-18,31,-5,34,28},{12,32,-5,31,25},
	{43,31,8,26,27},{72,29,14,22,23},{94,27,19,18,19},
	{114,24,19,14,15},{126,22,17,11,12},{134,20,15,8,9},
	{140,19,13,5,6},{144,16,12,3,4},
}
local shoulder={}
for j,s in shoulderProfile do
	local row={}
	for i=1,13 do
		local a=(i-1)*2*math.pi/13
		local f=1+.13*math.sin(3*a+.5)+.08*math.cos(5*a+j*.4)
		row[i]=localPoint(s[2]+s[4]*math.cos(a)*f,
			s[1]+math.min(3,s[4]*.14)*math.sin(2*a+j*.5),
			s[3]+s[5]*math.sin(a)*f)
	end
	shoulder[j]=row
end
for j=1,#shoulder-1 do
	for i=1,13 do
		local k=i%13+1
		local a,b,c,d=shoulder[j][i],shoulder[j][k],shoulder[j+1][k],shoulder[j+1][i]
		local col=dark:Lerp(light,.42+.10*math.sin(i*1.7+j*.9))
		triangle(a,b,c,col);triangle(a,c,d,col)
	end
end
for i=1,13 do
	triangle(shoulder[#shoulder][i],shoulder[#shoulder][i%13+1],localPoint(14,146,11),light:Lerp(dark,.5))
end
-- Line the opening back into the existing cave.
local function indexOf(a:number):number
	for i,v in angles do if v==a then return i end end
	error("Missing angle")
end
local left,right=indexOf(70),indexOf(90)
local low,high=7,10
local innerL=localPoint(24,-5,34)
local innerR=localPoint(0,-5,34)
local innerLT=localPoint(24,24,34)
local innerRT=localPoint(0,24,34)
triangle(rings[low][left],rings[high][left],innerLT,dark)
triangle(rings[low][left],innerLT,innerL,dark)
triangle(rings[low][right],innerR,innerRT,dark)
triangle(rings[low][right],innerRT,rings[high][right],dark)
for i=left,right-1 do
	triangle(rings[high][i],rings[high][i+1],innerRT,dark)
end
triangle(rings[high][left],innerRT,innerLT,dark)
-- Keep the previous exterior recoverable in place.
local hidden=0
if not previous then for _,p in root:GetDescendants() do
	if not p:IsA("BasePart") or p:IsDescendantOf(folder) or p:IsDescendantOf(root.PillarCave)
		or p:IsDescendantOf(root.NativeApron) then continue end
	if p.Name:match("^SunkenReach_Column_") or p.Name:match("^SunkenReach_Spur_")
		or p.Name=="SummitFacet" or p:IsDescendantOf(root.RockFoundationRepair)
		or p:IsDescendantOf(root.SurroundingSpikes) then
		p:SetAttribute("SeaStackOldTransparency",p.Transparency)
		p:SetAttribute("SeaStackOldCollide",p.CanCollide)
		p:SetAttribute("SeaStackOldQuery",p.CanQuery)
		p:SetAttribute("SeaStackOldTouch",p.CanTouch)
		p.Transparency=1;p.CanCollide=false;p.CanQuery=false;p.CanTouch=false
		hidden+=1
	end
end end
if previous then previous.Parent=storage;previous.Name="SeaStackRockV2" end
folder.Name="SeaStackRock"
return {facets=count,previousPartsHidden=hidden}
