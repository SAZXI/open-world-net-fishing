--!strict
-- Local, distance-limited motion for decorative vegetation.
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Quality = require(script.Parent:WaitForChild("AmbientQuality"))

type Plant = { parts: {BasePart}, rest: {CFrame}, pivot: Vector3, strength: number, moving: boolean, grass: boolean, cost: number }
local plants: {[Instance]: Plant} = {}
local cells: {[string]: {[Instance]: Plant}} = {}
local cellSize = 96
local function cellKey(x: number, z: number): string
	return tostring(x) .. ":" .. tostring(z)
end
local function plantKey(p: Vector3): string
	return cellKey(math.floor(p.X / cellSize), math.floor(p.Z / cellSize))
end
local tags = {"HorizonWindGrass", "HorizonWindTree", "HorizonWindCrown"}

-- Moving a union can be more expensive than moving a simple part.
-- These weights bound work conservatively until device profiling calibrates them.
local function movementCost(parts: {BasePart}): number
	local cost = 0
	for _, part in parts do
		cost += if part:IsA("UnionOperation") then 4 elseif part:IsA("MeshPart") then 2 else 1
	end
	return cost
end

local function register(instance: Instance, tag: string)
	if plants[instance] or not instance:IsDescendantOf(game) or not CollectionService:HasTag(instance, tag) then return end
	local parts: {BasePart} = {}
	if instance:IsA("BasePart") then
		table.insert(parts, instance)
	else
		for _, p in instance:GetDescendants() do
			if p:IsA("BasePart") and (tag ~= "HorizonWindCrown" or p.Name == "Frond") then
				table.insert(parts, p)
			end
		end
	end
	local pivot = instance:GetAttribute("WindPivot")
	if #parts == 0 or typeof(pivot) ~= "Vector3" then return end
	local rest: {CFrame} = {}
	for _, p in parts do table.insert(rest, p.CFrame) end
	plants[instance] = {
		parts = parts, rest = rest, pivot = pivot,
		strength = if instance:GetAttribute("ReferenceGrassPatch") == true then 0.008
			elseif tag == "HorizonWindGrass" then 0.075 elseif tag == "HorizonWindCrown" then 0.035 else 0.012,
		moving = false, grass = tag == "HorizonWindGrass",
		cost = movementCost(parts),
	}
	local key = plantKey(pivot)
	cells[key] = cells[key] or {}
	cells[key][instance] = plants[instance]
end

local function unregister(instance: Instance)
	local plant = plants[instance]
	if plant then
		if plant.moving then
			for i, p in plant.parts do if p.Parent then p.CFrame = plant.rest[i] end end
		end
		local key = plantKey(plant.pivot)
		local cell = cells[key]
		if cell then
			cell[instance] = nil
			if next(cell) == nil then cells[key] = nil end
		end
		plants[instance] = nil
	end
end

type Watch = { connections: { RBXScriptConnection }, pending: boolean }
local watches: {[Instance]: Watch} = {}

local function track(instance: Instance, tag: string)
	-- Streaming can deliver a tagged container before its parts arrive.
	if not instance:IsA("BasePart") and not watches[instance] then
		local watch: Watch = { connections = {}, pending = false }
		watches[instance] = watch
		local function refresh(descendant: Instance)
			if not descendant:IsA("BasePart") or watch.pending then return end
			watch.pending = true
			task.defer(function()
				watch.pending = false
				if watches[instance] ~= watch or not instance:IsDescendantOf(game)
					or not CollectionService:HasTag(instance, tag) then return end
				unregister(instance)
				register(instance, tag)
			end)
		end
		table.insert(watch.connections, instance.DescendantAdded:Connect(refresh))
		table.insert(watch.connections, instance.DescendantRemoving:Connect(refresh))
	end
	register(instance, tag)
end

local function untrack(instance: Instance)
	local watch = watches[instance]
	if watch then
		watches[instance] = nil
		for _, connection in watch.connections do connection:Disconnect() end
	end
	unregister(instance)
end

local connections: { RBXScriptConnection } = {}
for _, tag in tags do
	table.insert(connections, CollectionService:GetInstanceAddedSignal(tag):Connect(function(instance) track(instance, tag) end))
	table.insert(connections, CollectionService:GetInstanceRemovedSignal(tag):Connect(untrack))
end

-- Large islands contain thousands of tagged plants. Spread initial indexing
-- over frames while the tag signals handle streamed-in and removed instances.
local startup = task.spawn(function()
	local processed = 0
	for _, tag in tags do
		for _, instance in CollectionService:GetTagged(tag) do
			track(instance, tag)
			processed += 1
			if processed >= 120 then
				processed = 0
				task.wait()
			end
		end
	end
end)

local elapsed, sinceSelection = 0, math.huge
local selected: {[Instance]: Plant} = {}
local lastCamera: Vector3? = nil
local touch = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
local lastQuality = Quality.GetLevel()
table.insert(connections, RunService.Heartbeat:Connect(function(dt)
	elapsed += dt
	sinceSelection += dt
	if elapsed < 1 / 15 then return end
	elapsed = 0
	local camera = workspace.CurrentCamera
	if not camera then return end
	debug.profilebegin("Fishnett/VegetationWind")
	local parts: {BasePart} = {}
	local frames: {CFrame} = {}
	local quality = Quality.GetLevel()
	local budget = if quality == "High" then 150 elseif quality == "Medium" then (if touch then 64 else 90) else (if touch then 16 else 32)
	local position = camera.CFrame.Position
	if quality ~= lastQuality or sinceSelection >= 0.5 or not lastCamera or (position - lastCamera).Magnitude > 24 then
		lastQuality = quality
		sinceSelection = 0
		lastCamera = position
		local candidates: {{instance: Instance, plant: Plant, distance: number}} = {}
		local cx, cz = math.floor(position.X / cellSize), math.floor(position.Z / cellSize)
		for x = cx - 2, cx + 2 do
			for z = cz - 2, cz + 2 do
				local cell = cells[cellKey(x, z)]
				if cell then
					for instance, plant in cell do
						local distance = (plant.pivot - position).Magnitude
						if distance < 110 and instance.Parent then
							table.insert(candidates, { instance = instance, plant = plant, distance = distance })
						end
					end
				end
			end
		end
		table.sort(candidates, function(a, b) return a.distance < b.distance end)
		local nextSelected: {[Instance]: Plant} = {}
		local count = 0
		-- Reserve some space for trees so dense grass cannot crowd out all canopy motion.
		local treeBudget = math.floor(budget * 0.3)
		for _, candidate in candidates do
			local n = candidate.plant.cost
			if not candidate.plant.grass and count + n <= treeBudget then
				nextSelected[candidate.instance] = candidate.plant
				count += n
			end
		end
		for _, candidate in candidates do
			local n = candidate.plant.cost
			if not nextSelected[candidate.instance] and count + n <= budget then
				nextSelected[candidate.instance] = candidate.plant
				count += n
			end
		end
		for instance, plant in selected do
			if not nextSelected[instance] and plants[instance] == plant and plant.moving then
				for i, part in plant.parts do
					if part.Parent then
						table.insert(parts, part)
						table.insert(frames, plant.rest[i])
					end
				end
				plant.moving = false
			end
		end
		selected = nextSelected
	end
	local t = workspace:GetServerTimeNow()
	for instance, plant in selected do
		if not instance.Parent or plants[instance] ~= plant then continue end
		local p = plant.pivot
		local gust = 0.65 + 0.35 * math.sin(t * 0.72 + p.X * 0.012 - p.Z * 0.009)
		local wave = math.sin(t * 1.8 + p.X * 0.19 + p.Z * 0.11)
		local angle = plant.strength * gust * wave
		local transform = CFrame.new(p) * CFrame.Angles(angle * 0.38, 0, -angle) * CFrame.new(-p)
		for i, part in plant.parts do
			if part.Parent then
				table.insert(parts, part)
				table.insert(frames, transform * plant.rest[i])
			end
		end
		plant.moving = true
	end
	if #parts > 0 then workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged) end
	debug.profileend()
end))

script.Destroying:Connect(function()
	if coroutine.status(startup) ~= "dead" then task.cancel(startup) end
	for _, connection in connections do connection:Disconnect() end
	for instance in watches do untrack(instance) end
	for instance in plants do unregister(instance) end
end)
