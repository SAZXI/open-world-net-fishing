--!strict
-- Studio Edit. Cluster vegetation and shore rocks on the open Deep Rift coastline.
local storage=game:GetService("ServerStorage")
local tags=game:GetService("CollectionService")
local kit=storage:WaitForChild("SunnyEnvironmentKit")
local root=workspace.OuterWaters.DeepReef.LowRiftIslands
local parent=workspace.ApprovedLandscapeDetails
assert(not parent:FindFirstChild("DeepReef"))
local folder=Instance.new("Folder")
folder.Name="DeepReef"
folder.Parent=parent
local ray=RaycastParams.new()
ray.FilterType=Enum.RaycastFilterType.Include
ray.FilterDescendantsInstances={root}
local rng=Random.new(728104)
local sites:{ {x:number,z:number,r:number} }={}
local function sample(x:number,z:number):RaycastResult?
	local h=workspace:Raycast(Vector3.new(x,40,z),Vector3.new(0,-100,0),ray)
	if not h or h.Position.Y<-.7 then return nil end
	if (Vector2.new(x,z)-Vector2.new(-884,-4050)).Magnitude<45 then return nil end
	return h
end
local function free(x:number,z:number,r:number):boolean
	for _,s in sites do
		if (x-s.x)^2+(z-s.z)^2<(r+s.r)^2 then return false end
	end
	return true
end
local function place(names:{string},h:RaycastResult,kind:string,scale:number)
	local src=kit:FindFirstChild(names[rng:NextInteger(1,#names)])
	assert(src and src:IsA("BasePart"))
	local p=src:Clone()
	p.Size=src.Size*scale
	p.Anchored=true
	p.CanCollide=false
	p.CanTouch=false
	p.CanQuery=false
	local bury=if kind=="tree" then .3 elseif kind=="grass" then .12 else p.Size.Y*.36
	local base=h.Position-Vector3.yAxis*bury
	p.CFrame=CFrame.new(base+Vector3.yAxis*p.Size.Y/2)*CFrame.Angles(0,rng:NextNumber(0,2*math.pi),0)
	p.Name=src.Name:gsub(" ","")
	if kind=="tree" or kind=="grass" then
		p:SetAttribute("WindPivot",base)
		tags:AddTag(p,if kind=="tree" then "HorizonWindTree" else "HorizonWindGrass")
	end
	if kind=="grass" then p.CastShadow=false end
	p.Parent=folder
end
local trees={"Coastal Pine","Broad Pine","Wind Pine","Young Pine"}
local grass={"Meadow Grass","Coastal Grass","Wind Grass"}
local rocks={"Coastal Rock","Sandstone Shelf","Split Outcrop","Shore Boulders","Small Stone"}
local counts={trees=0,grass=0,rocks=0}
local anchors=0
for attempt=1,1500 do
	if anchors>=25 then break end
	local x,z=rng:NextNumber(-1080,-280),rng:NextNumber(-4530,-3660)
	local h=sample(x,z)
	if not h or h.Position.Y<2.8 or h.Normal.Y<.92 or not free(x,z,24) then continue end
	table.insert(sites,{x=x,z=z,r=18})
	anchors+=1
	for k=1,rng:NextInteger(3,6) do
		for retry=1,12 do
			local angle=rng:NextNumber(0,2*math.pi)
			local dist=if k==1 then 0 else rng:NextNumber(5,17)
			local hit=sample(x+math.cos(angle)*dist,z+math.sin(angle)*dist)
			if hit and hit.Position.Y>=2.8 and hit.Normal.Y>.9 then
				local p=hit.Position
				local ok=true
				for _,child in folder:GetChildren() do
					if child:IsA("BasePart") and child:GetAttribute("WindPivot") then
						local b=child:GetAttribute("WindPivot") :: Vector3
						if (Vector2.new(p.X,p.Z)-Vector2.new(b.X,b.Z)).Magnitude<5 then ok=false;break end
					end
				end
				if ok then
					place(trees,hit,"tree",rng:NextNumber(.65,1.05))
					counts.trees+=1
					break
				end
			end
		end
	end
end
for attempt=1,1600 do
	if counts.rocks>=90 then break end
	local x,z=rng:NextNumber(-1090,-265),rng:NextNumber(-4540,-3650)
	local h=sample(x,z)
	if not h or h.Position.Y>3.2 or not free(x,z,8) then continue end
	place(rocks,h,"rock",rng:NextNumber(.35,.85))
	counts.rocks+=1
	table.insert(sites,{x=x,z=z,r=5})
end
for patch=1,210 do
	for attempt=1,20 do
		local x,z=rng:NextNumber(-1080,-280),rng:NextNumber(-4530,-3660)
		local h=sample(x,z)
		if not h or h.Position.Y<2.7 or h.Normal.Y<.85 then continue end
		for k=1,rng:NextInteger(3,7) do
			local hit=sample(x+rng:NextNumber(-4,4),z+rng:NextNumber(-4,4))
			if hit and hit.Position.Y>=2.6 and hit.Normal.Y>.85 then
				place(grass,hit,"grass",rng:NextNumber(.7,1.3))
				counts.grass+=1
			end
		end
		break
	end
	if patch%20==0 then task.wait() end
end
return counts
