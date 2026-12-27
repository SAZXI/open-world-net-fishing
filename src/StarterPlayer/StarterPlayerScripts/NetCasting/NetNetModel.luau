--!strict
-- Native, client-local geometry extracted from the approved Blender collection.
local Geometry = require(script.Parent:WaitForChild("NetNamedVisualGeometry"))
local Deformation = require(script.Parent:WaitForChild("NetDeformation"))

type RestPiece = {
	part: Part,
	frame: CFrame,
	size: Vector3,
	aIndex: number,
	bIndex: number?,
}

export type Handle = {
	model: Model,
	center: Part,
	scale: number,
	radius: number,
	pieces: { RestPiece },
	moveParts: { BasePart },
	moveFrames: { CFrame },
	localFrames: { CFrame },
	restPoints: { Vector3 },
	mappedPoints: { Vector3 },
	targetSizes: { Vector3 },
	renderFrames: { CFrame }?,
	blendFromFrames: { CFrame }?,
	blendFromSizes: { Vector3 }?,
}

local NetNetModel = {}
local templates: { [string]: Model } = {}
type Rod = { role: string, width: number, a: { number }, b: { number } }
local distantRods: { [string]: { Rod } } = {}

local function vector(values: { number }): Vector3
	return Vector3.new(values[1], values[2], values[3])
end

-- Simplify connected runs at a distance while keeping each net's own weave.
local function getDistantRods(id: string, rods: { Rod }): { Rod }
	local cached = distantRods[id]
	if cached then return cached end
	local result: { Rod } = {}
	local run: { Vector3 } = {}
	local first: Rod? = nil
	local function flush()
		if not first or #run < 2 then return end
		local a, b = run[1], run[#run]
		table.insert(result, { role = first.role, width = first.width,
			a = { a.X, a.Y, a.Z }, b = { b.X, b.Y, b.Z } })
	end
	for _, rod in rods do
		if rod.role == "rimPly" then
			flush()
			first = nil
			table.clear(run)
			continue
		end
		local a, b = vector(rod.a), vector(rod.b)
		local merge = first ~= nil and first.role == rod.role
			and math.abs(first.width - rod.width) <= first.width * 0.2
			and (run[#run] - a).Magnitude < 0.0002
		if merge then
			local delta = b - run[1]
			merge = delta.Magnitude > 0.0001 and delta.Magnitude <= 1.2
			if merge then
				for _, point in run do
					local t = math.clamp((point - run[1]):Dot(delta) / delta:Dot(delta), 0, 1)
					if (point - (run[1] + delta * t)).Magnitude > 0.025 then
						merge = false
						break
					end
				end
			end
		end
		if merge then
			table.insert(run, b)
		else
			flush()
			first = rod
			table.clear(run)
			table.insert(run, a)
			table.insert(run, b)
		end
	end
	flush()
	distantRods[id] = result
	return result
end

local function configure(part: Part)
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
end

local function buildTemplate(id: string, radius: number, lowDetail: boolean): Model
	local design = Geometry[id]
	local colors = design.colors
	local model = Instance.new("Model")
	model.Name = "WovenNet"
	local center = Instance.new("Part")
	center.Name = "NetCenter"
	center.Size = Vector3.new(0.2, 0.2, 0.2)
	center.Transparency = 1
	configure(center)
	center.Parent = model
	model.PrimaryPart = center

	local function materialFor(role: string): Enum.Material
		local edge = role == "rim" or role == "binding" or role == "accent" or role == "spoke"
		if id == "Iron" or id == "Steel" or id == "Silver" or id == "ChainNet" or id == "GoldenNet" then
			return Enum.Material.Metal
		elseif id == "LanternNet" and edge then
			return Enum.Material.Metal
		elseif (id == "Rope" and (role == "binding" or role == "accent"))
			or ((id == "Reed" or id == "Bamboo") and edge) then
			return Enum.Material.Wood
		elseif id == "Twine" or id == "Rope" or id == "StormNet" then
			return Enum.Material.Fabric
		end
		return Enum.Material.SmoothPlastic
	end

	local rods = if lowDetail then getDistantRods(id, design.rods) else design.rods
	for _, rod in rods do
		local a, b = vector(rod.a) * radius, vector(rod.b) * radius
		local delta = b - a
		if delta.Magnitude < 0.0001 then continue end
		local right = delta.Unit
		local reference = if math.abs(right.Y) > 0.98 then Vector3.zAxis else Vector3.yAxis
		local back = right:Cross(reference).Unit
		local up = back:Cross(right).Unit
		local part = Instance.new("Part")
		part.Name = rod.role
		part.Shape = Enum.PartType.Cylinder
		part:SetAttribute("NetRod", true)
		part:SetAttribute("NetA", a)
		part:SetAttribute("NetB", b)
		local width = rod.width * radius
		if lowDetail and rod.role == "rim" and (id == "Twine" or id == "Rope" or id == "StormNet") then
			width *= 1.6
		end
		part.Size = Vector3.new(delta.Magnitude * 1.035, width, width)
		part.CFrame = CFrame.fromMatrix((a + b) / 2, right, up, back)
		part.Color = if rod.role == "rimPly" then colors.rim else colors[rod.role] or colors.thread
		part.Material = materialFor(rod.role)
		configure(part)
		part.Parent = model
	end

	for _, hub in design.hubs do
		local size = vector(hub.size) * radius
		local part = Instance.new("Part")
		part.Name = hub.role
		part.Shape = Enum.PartType.Cylinder
		part.Size = Vector3.new(size.Y, size.X, size.Z)
		part.CFrame = CFrame.new(vector(hub.center) * radius) * CFrame.Angles(0, 0, math.pi / 2)
		part.Color = colors[hub.role] or colors.dark
		part.Material = materialFor(hub.role)
		configure(part)
		part.Parent = model
	end
	return model
end

function NetNetModel.Build(
	parent: Instance,
	netId: string,
	radius: number,
	primary: Color3?,
	secondary: Color3?,
	neon: boolean?,
	lowDetail: boolean?
): Handle
	local id = if Geometry[netId] then netId else "Twine"
	local key = id .. ":" .. tostring(radius) .. (if lowDetail then ":simple" else ":full")
	local template = templates[key]
	if not template then
		template = buildTemplate(id, radius, lowDetail == true)
		templates[key] = template
	end
	local model = template:Clone()
	local center = model.PrimaryPart :: Part

	-- Cosmetics recolor the approved structure without changing its weave.
	if primary then
		local rim = primary
		local binding = secondary or primary
		local thread = primary:Lerp(Color3.new(1, 1, 1), 0.27)
		local dark = primary:Lerp(Color3.fromRGB(25, 32, 41), 0.58)
		local colors: { [string]: Color3 } = {
			rim = rim, rimPly = rim, binding = binding, thread = thread, accent = binding, dark = dark,
			seal = dark:Lerp(rim, 0.18), threadShade = thread:Lerp(dark, 0.13),
			spoke = binding:Lerp(thread, 0.45), motif = binding:Lerp(thread, 0.55),
			sideInlay = dark:Lerp(rim, 0.38), sideBand = binding:Lerp(rim, 0.55),
		}
		for _, child in model:GetChildren() do
			if child:IsA("Part") and child ~= center then
				child.Color = colors[child.Name] or child.Color
				if neon and child.Name == "rim" then
					child.Material = Enum.Material.Neon
				end
			end
		end
	end
	model.Parent = parent
	local pieces: { RestPiece } = {}
	local moveParts: { BasePart } = { center }
	local points: { Vector3 } = {}
	local indices: { [Vector3]: number } = {}
	local function indexPoint(point: Vector3): number
		local existing = indices[point]
		if existing then return existing end
		table.insert(points, point)
		indices[point] = #points
		return #points
	end
	for _, child in model:GetChildren() do
		if child:IsA("Part") and child ~= center then
			local cf = child.CFrame
			local rod = child:GetAttribute("NetRod") == true
			local a = if rod then child:GetAttribute("NetA") :: Vector3 else cf.Position
			local b = if rod then child:GetAttribute("NetB") :: Vector3 else nil
			table.insert(pieces, {
				part = child, frame = cf, size = child.Size,
				aIndex = indexPoint(a), bIndex = if b then indexPoint(b) else nil,
			})
			table.insert(moveParts, child)
		end
	end
	return {
		model = model, center = center, scale = 1, radius = radius,
		pieces = pieces, moveParts = moveParts, moveFrames = table.create(#moveParts),
		localFrames = table.create(#moveParts),
		restPoints = points, mappedPoints = table.create(#points),
		targetSizes = table.create(#pieces),
		renderFrames = nil, blendFromFrames = nil, blendFromSizes = nil,
	}
end

function NetNetModel.Move(handle: Handle, frame: CFrame)
	for i, localFrame in handle.localFrames do
		handle.moveFrames[i] = frame * localFrame
	end
	workspace:BulkMoveTo(handle.moveParts, handle.moveFrames, Enum.BulkMoveMode.FireCFrameChanged)
end

local function prepareShape(handle: Handle, shape: Deformation.Shape)
	local radius = handle.radius
	local frames = handle.localFrames
	-- The tether follows the actual central weave point.
	frames[1] = CFrame.new(Deformation.Map(Vector3.zero, radius, shape))
	local thickness = if shape.scale < 0.25 then 0.25 ^ 0.35 * math.max(0.01, shape.scale / 0.25)
		else shape.scale ^ 0.35
	for i, point in handle.restPoints do
		handle.mappedPoints[i] = Deformation.Map(point, radius, shape)
	end
	for i, piece in handle.pieces do
		local cf: CFrame
		local size: Vector3
		if piece.bIndex then
			local a = handle.mappedPoints[piece.aIndex]
			local b = handle.mappedPoints[piece.bIndex]
			local delta = b - a
			local length = delta.Magnitude
			local right = if length > 0.00001 then delta / length else piece.frame.RightVector
			local up = piece.frame.UpVector - right * piece.frame.UpVector:Dot(right)
			if up.Magnitude < 0.001 then
				up = right:Cross(Vector3.zAxis)
				if up.Magnitude < 0.001 then up = right:Cross(Vector3.yAxis) end
			end
			up = up.Unit
			cf = CFrame.fromMatrix((a + b) * 0.5, right, up, right:Cross(up))
			size = Vector3.new(math.max(0.001, length * 1.035), piece.size.Y * thickness, piece.size.Z * thickness)
		else
			cf = CFrame.new(handle.mappedPoints[piece.aIndex]) * piece.frame.Rotation
			size = piece.size * thickness
		end
		handle.targetSizes[i] = size
		frames[i + 1] = cf
	end
	handle.scale = shape.scale
end

function NetNetModel.Pose(handle: Handle, frame: CFrame, shape: Deformation.Shape)
	handle.renderFrames, handle.blendFromFrames, handle.blendFromSizes = nil, nil, nil
	prepareShape(handle, shape)
	for i, piece in handle.pieces do
		local size = handle.targetSizes[i]
		if (piece.part.Size - size).Magnitude > 0.002 then piece.part.Size = size end
	end
	NetNetModel.Move(handle, frame)
end

-- Deform at a lower rate, then interpolate the local weave on every render.
function NetNetModel.BeginBlend(handle: Handle, shape: Deformation.Shape)
	local rendered = handle.renderFrames or table.clone(handle.localFrames)
	handle.renderFrames = rendered
	handle.blendFromFrames = table.clone(rendered)
	local sizes: { Vector3 } = table.create(#handle.pieces)
	for i, piece in handle.pieces do sizes[i] = piece.part.Size end
	handle.blendFromSizes = sizes
	prepareShape(handle, shape)
end

function NetNetModel.MoveBlended(handle: Handle, frame: CFrame, alpha: number)
	local rendered, from, sizes = handle.renderFrames, handle.blendFromFrames, handle.blendFromSizes
	if not rendered or not from or not sizes then return end
	for i, target in handle.localFrames do
		local localFrame = from[i]:Lerp(target, alpha)
		rendered[i] = localFrame
		handle.moveFrames[i] = frame * localFrame
	end
	for i, piece in handle.pieces do
		local size = sizes[i]:Lerp(handle.targetSizes[i], alpha)
		if (piece.part.Size - size).Magnitude > 0.002 then piece.part.Size = size end
	end
	workspace:BulkMoveTo(handle.moveParts, handle.moveFrames, Enum.BulkMoveMode.FireCFrameChanged)
end

return NetNetModel
