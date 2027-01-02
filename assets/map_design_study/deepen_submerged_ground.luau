--!strict
-- Run in Studio Edit mode after building the deeper ocean floor.
-- The waterline and all above-water vertices remain fixed.
local APPLY = false
local FACTOR = 1.6
local TOLERANCE = 0.2
local w = workspace
assert(not game:GetService("RunService"):IsRunning(), "Use Edit mode")
local roots = {w.SunnyIsland.Terrain, w.LanternHarbor.Terrain,
	w.OuterWaters.Driftshore.RebuiltTerrain21, w.OuterWaters.DeepReef.RiftTerrain}

local function deform(p: Vector3): Vector3
	return Vector3.new(p.X, if p.Y < 0 then p.Y * FACTOR else p.Y, p.Z)
end

-- D is the right angle, A the apex, E the other end of the base.
local function wedge(d: Vector3, a: Vector3, e: Vector3): (CFrame?, Vector3?)
	local u, v = a-d, e-d
	if u.Magnitude < .001 or v.Magnitude < .001 then return nil, nil end
	local y = u.Unit
	local base = v-y*v:Dot(y)
	if base.Magnitude < .001 then return nil, nil end
	local z = -base.Unit
	local x = y:Cross(z).Unit
	local side = if x.Y >= 0 then 1 else -1
	local size = Vector3.new(.12, u.Magnitude, base.Magnitude)
	local center = d+y*size.Y/2-z*size.Z/2-x*side*size.X/2
	return CFrame.fromMatrix(center, x, y, z), size
end

local function addWedge(result: {any}, d: Vector3, a: Vector3, e: Vector3)
	local cf, size = wedge(d, a, e)
	if cf and size then table.insert(result, {cf, size}) end
end

local function triangle(result: {any}, a: Vector3, b: Vector3, c: Vector3)
	-- Split at the altitude to the longest edge for two right triangles.
	if (a-b).Magnitude > (b-c).Magnitude and (a-b).Magnitude >= (a-c).Magnitude then
		a,b,c = c,a,b
	elseif (a-c).Magnitude > (b-c).Magnitude then
		a,b,c = b,a,c
	end
	local edge = c-b
	if edge.Magnitude < .001 then return end
	local d = b+edge*math.clamp((a-b):Dot(edge)/edge:Dot(edge),0,1)
	addWedge(result,d,a,b)
	addWedge(result,d,a,c)
end

local function clip(poly: {Vector3}, below: boolean): {Vector3}
	local out = {}
	local prev = poly[#poly]
	local function inside(p: Vector3): boolean
		return if below then p.Y <= 0 else p.Y >= 0
	end
	for _, cur in poly do
		if inside(prev) ~= inside(cur) then
			local t = -prev.Y/(cur.Y-prev.Y)
			table.insert(out, prev:Lerp(cur,t))
		end
		if inside(cur) then table.insert(out,cur) end
		prev = cur
	end
	return out
end

local count, splits, crossing, maxError = 0, 0, 0, 0
for _, root in roots do
	for i, p in root:GetChildren() do
		if p:IsA("WedgePart") and p.Name == "GroundFacet" and p:GetAttribute("DepthOriginalCFrame") == nil then
			local s, cf = p.Size, p.CFrame
			local x = (if cf.RightVector.Y > 0 then 1 else -1)*s.X/2
			local d = cf:PointToWorldSpace(Vector3.new(x,-s.Y/2,s.Z/2))
			local a = cf:PointToWorldSpace(Vector3.new(x,s.Y/2,s.Z/2))
			local e = cf:PointToWorldSpace(Vector3.new(x,-s.Y/2,-s.Z/2))
			local lo,hi = math.min(d.Y,a.Y,e.Y), math.max(d.Y,a.Y,e.Y)
			if lo < 0 then
				local shapes = {}
				if hi < 0 then
					local dd,aa,ee = deform(d),deform(a),deform(e)
					local u,v = aa-dd,ee-dd
					local err = if u.Magnitude > .001 then math.abs(v:Dot(u.Unit)) else math.huge
					maxError = math.max(maxError,err)
					if err <= TOLERANCE then addWedge(shapes,dd,aa,ee)
					else triangle(shapes,dd,aa,ee) end
				else
					crossing += 1
					for _, below in {true,false} do
						local poly = clip({d,a,e},below)
						for j=2,#poly-1 do
							triangle(shapes,deform(poly[1]),deform(poly[j]),deform(poly[j+1]))
						end
					end
				end
				if #shapes > 0 then
					count += 1; splits += #shapes-1
					if APPLY then
						local template = if #shapes > 1 then p:Clone() else nil
						p:SetAttribute("DepthOriginalCFrame",cf)
						p:SetAttribute("DepthOriginalSize",s)
						for j, shape in shapes do
							local part = if j == 1 then p else (template :: WedgePart):Clone()
							if j > 1 then
								part.Name = "GroundFacetDepthSplit"
								part:SetAttribute("SubmergedOriginalTransparency",nil)
								part:SetAttribute("DepthGenerated",true)
							end
							part.Size = shape[2]; part.CFrame = shape[1]
							if j > 1 then part.Parent = root end
						end
						if template then template:Destroy() end
					end
				end
			end
		end
		if i%1000 == 0 then task.wait() end
	end
end
if APPLY then
	for i,p in w.SubmergedGroundMeshes:GetChildren() do
		if p:IsA("MeshPart") and p:GetAttribute("DepthOriginalCFrame") == nil then
			p:SetAttribute("DepthOriginalCFrame",p.CFrame)
			p:SetAttribute("DepthOriginalSize",p.Size)
			p.Size = Vector3.new(p.Size.X,p.Size.Y*FACTOR,p.Size.Z)
			p.CFrame = CFrame.new(p.Position.X,p.Position.Y*FACTOR,p.Position.Z)
		end
		if i%20 == 0 then task.wait() end
	end
end
return {applied=APPLY, sourceFacets=count, extraWedges=splits, crossing=crossing, maxFitError=maxError}
