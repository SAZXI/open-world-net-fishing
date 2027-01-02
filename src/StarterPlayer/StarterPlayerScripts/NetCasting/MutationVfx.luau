--!strict
-- Local mutation atmosphere and particles. All instances are owned by the fish.
local Players = game:GetService("Players")
local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")

export type Effect = {
	root: BasePart,
	mutations: { string },
	parts: { BasePart },
	emitters: { ParticleEmitter },
	lights: { PointLight },
	update: (number, number) -> (),
	nextUpdate: number,
	visible: boolean,
}

type Theme = {
	base: Color3,
	light: Color3,
	dark: Color3,
}
local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

local themes: { [string]: Theme } = {
	Gold = { base = rgb(246, 173, 39), light = rgb(255, 235, 150), dark = rgb(157, 82, 22) },
	Bubble = { base = rgb(39, 188, 220), light = rgb(189, 255, 253), dark = rgb(26, 105, 177) },
	Moss = { base = rgb(63, 151, 72), light = rgb(176, 226, 108), dark = rgb(27, 94, 71) },
	Frost = { base = rgb(112, 191, 249), light = rgb(224, 250, 255), dark = rgb(70, 102, 205) },
	Lantern = { base = rgb(238, 121, 31), light = rgb(255, 228, 125), dark = rgb(159, 66, 25) },
	Coral = { base = rgb(238, 92, 115), light = rgb(255, 181, 157), dark = rgb(161, 52, 105) },
	Storm = { base = rgb(73, 119, 247), light = rgb(194, 235, 255), dark = rgb(91, 58, 198) },
	Star = { base = rgb(121, 87, 218), light = rgb(255, 230, 160), dark = rgb(71, 54, 149) },
	Shadow = { base = rgb(75, 46, 117), light = rgb(182, 132, 239), dark = rgb(39, 25, 72) },
	Rainbow = { base = rgb(236, 100, 178), light = rgb(255, 234, 177), dark = rgb(99, 93, 205) },
}

local Vfx = {}

function Vfx.Color(id: string): Color3?
	local theme = themes[id]
	return if theme then theme.base else nil
end

local bodyStyle: { [string]: { fill: Color3, opacity: number, outline: number } } = {
	Gold = { fill = rgb(243, 166, 48), opacity = 0.69, outline = 0.89 },
	Bubble = { fill = rgb(91, 204, 220), opacity = 0.24, outline = 0.59 },
	Moss = { fill = rgb(68, 142, 57), opacity = 0.49, outline = 0.68 },
	Frost = { fill = rgb(177, 225, 250), opacity = 0.36, outline = 0.38 },
	Lantern = { fill = rgb(103, 67, 48), opacity = 0.33, outline = 0.92 },
	Coral = { fill = rgb(207, 111, 116), opacity = 0.46, outline = 0.87 },
	Storm = { fill = rgb(41, 53, 111), opacity = 0.65, outline = 0.65 },
	Star = { fill = rgb(58, 54, 101), opacity = 0.39, outline = 0.83 },
	Shadow = { fill = rgb(24, 17, 40), opacity = 0.78, outline = 0.77 },
	Rainbow = { fill = rgb(225, 108, 172), opacity = 0.45, outline = 0.65 },
}

function Vfx.UpdateRainbowHighlight(highlight: Highlight, now: number, phase: number)
	local hue = (now * 0.22 + phase) % 1
	highlight.FillColor = Color3.fromHSV(hue, 0.70, 1)
	highlight.OutlineColor = Color3.fromHSV((hue + 0.18) % 1, 0.66, 1)
end

function Vfx.StyleHighlight(highlight: Highlight, id: string, secondary: Color3?)
	local style = bodyStyle[id]
	if not style then return end
	highlight.FillColor = style.fill
	highlight.FillTransparency = 1 - style.opacity
	highlight.OutlineColor = secondary or themes[id].light
	highlight.OutlineTransparency = style.outline
end

function Vfx.Attach(root: BasePart, mutations: { string }?): Effect?
	if not mutations or not root:IsDescendantOf(workspace) then return nil end
	local ids: { string } = {}
	for _, id in mutations do
		if themes[id] and not table.find(ids, id) and #ids < 2 then table.insert(ids, id) end
	end
	if #ids == 0 then return nil end
	local size = root.Size
	local unit = math.clamp(size.Magnitude / 3.5, 0.15, 2)
	local touch = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
	local carrier = Instance.new("Part")
	carrier.Name = "MutationAtmosphere"
	carrier.Size = Vector3.new(0.1, 0.1, 0.1)
	carrier.Transparency = 1
	carrier.CanCollide, carrier.CanTouch, carrier.CanQuery = false, false, false
	carrier.CastShadow, carrier.Massless = false, true
	carrier.CFrame = root.CFrame
	carrier.Parent = root
	local anchor = Instance.new("WeldConstraint")
	anchor.Part0, anchor.Part1 = root, carrier
	anchor.Parent = carrier

	local emitters: { ParticleEmitter } = {}
	local lights: { PointLight } = {}
	local updates: { (number, number) -> () } = {}
	local function weldedPart(className: string, name: string, shape: Enum.PartType?, color: Color3, alpha: number): (BasePart, Weld)
		local p = Instance.new(className) :: BasePart
		p.Name = name
		if shape and p:IsA("Part") then p.Shape = shape end
		p.Size = Vector3.one * 0.1
		p.Color, p.Transparency = color, alpha
		p.Material = Enum.Material.Neon
		p.CanCollide, p.CanTouch, p.CanQuery = false, false, false
		p.CastShadow, p.Massless = false, true
		p.CFrame = root.CFrame
		p.Parent = carrier
		local weld = Instance.new("Weld")
		weld.Part0, weld.Part1 = carrier, p
		weld.Parent = p
		return p, weld
	end

	local function point(position: Vector3): Attachment
		local socket = Instance.new("Attachment")
		socket.Position = position
		socket.Parent = carrier
		return socket
	end

	local function particles(position: Vector3, texture: string, color: Color3, rate: number,
		direction: Enum.NormalId, reach: number, lifetime: number, opacity: number)
		local emitter = Instance.new("ParticleEmitter")
		emitter.Texture = "rbxasset://textures/particles/" .. texture .. "_main.dds"
		emitter.Color = ColorSequence.new(color)
		emitter.EmissionDirection = direction
		emitter.Rate = rate * (if touch then 0.55 else 1)
		emitter.Lifetime = NumberRange.new(lifetime * 0.7, lifetime)
		emitter.Speed = NumberRange.new(unit * 0.12, unit * reach)
		emitter.SpreadAngle = Vector2.new(24, 32)
		emitter.Rotation = NumberRange.new(-180, 180)
		emitter.RotSpeed = NumberRange.new(-32, 32)
		emitter.LightInfluence = 0
		emitter.LightEmission = if texture == "smoke" then 0.35 else 0.8
		emitter.LockedToPart = true
		emitter.Size = NumberSequence.new(unit * (if texture == "smoke" then 0.78 else 0.14))
		emitter.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.22, opacity),
			NumberSequenceKeypoint.new(0.63, opacity + (1 - opacity) * 0.32),
			NumberSequenceKeypoint.new(1, 1),
		})
		emitter.Enabled = false
		emitter.Parent = point(position)
		table.insert(emitters, emitter)
		return emitter
	end

	local function piece(className: string, shape: Enum.PartType?, color: Color3,
		material: Enum.Material, dimensions: Vector3, opacity: number)
		local part, joint = weldedPart(className, "MutationDetail", shape, color, opacity)
		part.Material = material
		part.Size = dimensions
		return part, joint
	end

	local function bend(position: Vector3, tangent: Vector3): CFrame
		local axis = tangent.Unit
		local normal = axis:Cross(Vector3.xAxis).Unit
		return CFrame.fromMatrix(position, axis, normal:Cross(axis), normal)
	end

	local function line(color: Color3, width: number)
		local first, last = point(Vector3.zero), point(Vector3.zero)
		local beam = Instance.new("Beam")
		beam.Attachment0, beam.Attachment1 = first, last
		beam.FaceCamera, beam.Segments = true, 24
		beam.Width0, beam.Width1 = unit * width, unit * width * 0.66
		beam.LightEmission, beam.LightInfluence = 0.82, 0
		beam.Color = ColorSequence.new(color)
		beam.Parent = carrier
		return beam, first, last
	end

	local function build(id: string, secondary: boolean)
		local theme = themes[id]
		local scale = if secondary then 0.72 else 1
		local sideOffset = size.X * 0.51
		local gill = -size.Z * 0.30
		local tail = size.Z * 0.46
		if id == "Gold" then
			-- One moving specular accent per flank, with no joined beam segments.
			for _, side in { -1, 1 } do
				local shine, first, last = line(theme.light, 0.27 * scale)
				shine.Color = ColorSequence.new(theme.base, theme.light)
				table.insert(updates, function(t, phase)
					local u = (t * 0.48 + phase) % 1
					local z = size.Z * (-0.24 + 0.48 * u)
					local x = side * sideOffset * (0.95 - 0.45 * math.abs(u - 0.43))
					first.Position = Vector3.new(x, -size.Y * 0.11, z + size.Z * 0.050)
					last.Position = Vector3.new(x, size.Y * 0.115, z - size.Z * 0.046)
					local fade = math.sin(math.pi * u)^1.4
					shine.Transparency = NumberSequence.new({
						NumberSequenceKeypoint.new(0, 1),
						NumberSequenceKeypoint.new(0.5, 1 - 0.91 * fade),
						NumberSequenceKeypoint.new(1, 1),
					})
				end)
			end
			local flecks = particles(Vector3.new(0, size.Y * 0.16, -size.Z * 0.08), "sparkles", theme.light,
				9 * scale, Enum.NormalId.Top, 0.28, 0.73, 0.22)
			flecks.SpreadAngle = Vector2.new(65, 48)
		elseif id == "Bubble" then
			for n = 1, (if secondary then 4 else 8) do
				local side = if n % 2 == 0 then 1 else -1
				local bubble, joint = piece("Part", Enum.PartType.Ball, theme.base,
					Enum.Material.Glass, Vector3.one, 0.45)
				local glint, glintJoint = piece("Part", Enum.PartType.Ball, theme.light,
					Enum.Material.Neon, Vector3.one, 0.1)
				table.insert(updates, function(t, phase)
					local u = (t * (0.42 + n * 0.017) + n * 0.134 + phase) % 1
					local fade = math.sin(u * math.pi)^0.8
					local radius = unit * scale * (0.12 + (n % 4) * 0.064) * fade
					local position = Vector3.new(side * sideOffset * (0.72 + 0.35 * u),
						size.Y * (-0.17 + 1.48 * u), gill + size.Z * (0.31 * u + 0.04 * math.sin(u * 8 + n)))
					bubble.Size = Vector3.one * math.max(0.01, radius)
					bubble.Transparency = 1 - fade * 0.55
					glint.Size = Vector3.one * math.max(0.01, radius * 0.21)
					glint.Transparency = 1 - fade * 0.9
					joint.C0 = CFrame.new(position)
					glintJoint.C0 = CFrame.new(position + Vector3.new(side * 0.38, 0.24, -0.15) * radius)
				end)
			end
		elseif id == "Moss" or id == "Frost" or id == "Coral" then
			if id == "Moss" then
				-- Fronds grow from the flanks and sway around their roots.
				for _, side in { -1, 1 } do
					for n = 1, (if secondary then 1 else 2) do
						local rootPos = Vector3.new(side * size.X * 0.35, size.Y * 0.12,
							size.Z * (-0.16 + (n - 1) * 0.27))
						local height = size.Y * (if n == 1 then 0.34 else 0.27) * scale
						local stem, stemJoint = piece("Part", Enum.PartType.Cylinder, theme.dark,
							Enum.Material.SmoothPlastic,
							Vector3.new(height * 0.5, size.X * 0.025 * scale, size.X * 0.025 * scale), 0.03)
						stem.Name = "MossStem"
						local leaf, leafJoint = piece("Part", Enum.PartType.Block, theme.base, Enum.Material.SmoothPlastic,
							Vector3.one, 0.06)
						leaf.Name = "MossFrond"
						local leafMesh = Instance.new("SpecialMesh")
						leafMesh.MeshType = Enum.MeshType.Sphere
						leafMesh.Scale = Vector3.new(size.X * 0.065 * scale, height * 0.66, size.Z * 0.065 * scale)
						leafMesh.Parent = leaf
						local leaflet, leafletJoint = piece("Part", Enum.PartType.Block, theme.base:Lerp(theme.light, 0.3),
							Enum.Material.SmoothPlastic, Vector3.one, 0.06)
						leaflet.Name = "MossLeaflet"
						local leafletMesh = Instance.new("SpecialMesh")
						leafletMesh.MeshType = Enum.MeshType.Sphere
						leafletMesh.Scale = Vector3.new(size.X * 0.055 * scale, height * 0.42, size.Z * 0.048 * scale)
						leafletMesh.Parent = leaflet
						table.insert(updates, function(t, phase)
							local sway = math.sin(t * 1.45 + n * 1.9 + phase * 6) * 0.13
							local frame = CFrame.new(rootPos) * CFrame.Angles(0, 0, -side * (0.48 + sway))
								* CFrame.Angles(0.2, 0, 0)
							stemJoint.C0 = frame * CFrame.new(0, height * 0.25, 0) * CFrame.Angles(0, 0, math.pi / 2)
							leafJoint.C0 = frame * CFrame.new(0, height * 0.73, 0) * CFrame.Angles(0.25, 0, 0)
							leafletJoint.C0 = frame * CFrame.new(0, height * 0.42, size.Z * 0.022 * scale)
								* CFrame.Angles(0.7, 0, 0)
						end)
					end
				end
			elseif id == "Coral" then
				-- Short branching stalks distinguish coral from the moving moss leaves.
				local function branch(a: Vector3, b: Vector3, thickness: number, color: Color3)
					local delta = b - a
					local stem, joint = piece("Part", Enum.PartType.Cylinder, color,
						Enum.Material.SmoothPlastic, Vector3.new(delta.Magnitude, thickness, thickness), 0.03)
					stem.Name = "CoralBranch"
					joint.C0 = CFrame.lookAt((a + b) * 0.5, b) * CFrame.Angles(0, math.pi / 2, 0)
				end
				for _, side in { -1, 1 } do
					for n = 1, (if secondary then 1 else 2) do
						local base = Vector3.new(side * size.X * 0.35, size.Y * 0.12,
							size.Z * (-0.15 + (n - 1) * 0.27))
						local fork = base + Vector3.new(side * size.X * 0.06, size.Y * 0.12 * scale, 0)
						local thickness = unit * 0.065 * scale
						branch(base, fork, thickness, theme.dark)
						for _, direction in { -1, 1 } do
							local tip = fork + Vector3.new(side * size.X * 0.035,
								size.Y * (if direction == 1 then 0.10 else 0.07) * scale, direction * size.Z * 0.055 * scale)
							branch(fork, tip, thickness * 0.72, theme.base)
							local bud, joint = piece("Part", Enum.PartType.Ball, theme.light,
								Enum.Material.SmoothPlastic, Vector3.one * thickness * 1.3, 0.05)
							bud.Name = "CoralTip"
							joint.C0 = CFrame.new(tip)
						end
					end
				end
			end
			if id == "Frost" then
				-- Paired wedges form a fixed dorsal ridge above the body. Keep the
				-- largest crystal near the middle and leave the head unobscured.
				local count = if secondary then 2 else 3
				for n = 1, count do
					local prominence = if n == 2 then 1 else 0.72
					local pos = Vector3.new(
						0,
						size.Y * (if secondary then 0.39 else 0.46),
						size.Z * (-0.10 + (n - 1) * 0.15)
					)
					local dimensions = Vector3.new(
						size.X * 0.14 * scale,
						size.Y * 0.30 * prominence * scale,
						size.Z * 0.14 * scale
					)
					for _, turn in { 0, math.pi } do
						local crystal, joint = piece("WedgePart", nil,
							if turn == 0 then theme.base else theme.light,
							Enum.Material.Glass,
							Vector3.new(dimensions.X, dimensions.Y, dimensions.Z * 0.5), 0.24)
						local halfOffset = if turn == 0 then -dimensions.Z * 0.25 else dimensions.Z * 0.25
						joint.C0 = CFrame.new(pos + Vector3.new(0, 0, halfOffset)) * CFrame.Angles(0, turn, 0)
						crystal.Name = "FrostDorsalCrystal"
					end
				end
			end
			-- Small, fixed-size silhouettes in world units. Fade before recycling a mote.
			local moss, frost = id == "Moss", id == "Frost"
			local count = if secondary then 5 elseif touch then 8 elseif frost then 8 else 13
			for n = 1, count do
				local seed = (n * 0.618034) % 1
				local side = if n % 2 == 0 then 1 else -1
				local socket = point(Vector3.zero)
				local sprite = Instance.new("BillboardGui")
				sprite.Name = id .. "Mote"
				local span = unit * scale * (0.085 + seed * 0.085)
				sprite.Size = UDim2.fromScale(span, span)
				sprite.LightInfluence = if moss then 0.35 else 0
				sprite.MaxDistance = 45
				sprite.Parent = socket
				local layers: { Frame } = {}
				local function oval(x: number, y: number, w: number, h: number, angle: number, color: Color3)
					local f = Instance.new("Frame")
					f.AnchorPoint = Vector2.new(0.5, 0.5)
					f.Position = UDim2.fromScale(x, y)
					f.Size = UDim2.fromScale(w, h)
					f.Rotation = angle
					f.BackgroundColor3 = color
					f.BorderSizePixel = 0
					local corner = Instance.new("UICorner")
					corner.CornerRadius = UDim.new(0.5, 0)
					corner.Parent = f
					f.Parent = sprite
					table.insert(layers, f)
					return f
				end
				local tint = theme.base:Lerp(theme.light, seed)
				local pivot: Frame
				if frost then
					pivot = oval(0.5, 0.5, 0.11, 1, 0, theme.light)
					for j = 1, 2 do oval(0.5, 0.5, 1, 1, j * 60, theme.light).Parent = pivot end
				elseif moss then
					pivot = oval(0.5, 0.5, 0.66, 0.72, 0, tint)
					local corners = pivot:FindFirstChildOfClass("UICorner") :: UICorner
					corners.TopLeftRadius = UDim.new(0, 0)
					corners.BottomRightRadius = UDim.new(0, 0)
					oval(0.57, 0.57, 0.09, 0.96, -43, theme.light).Parent = pivot
				else
					pivot = oval(0.5, 0.5, 0.55, 0.74, 0, tint)
					oval(0.93, 0.53, 0.86, 0.95, 42, theme.light).Parent = pivot
				end
				table.insert(updates, function(t, phase)
					local u = (t * (if moss then 0.39 elseif frost then 0.52 else 0.44) + n / count + phase) % 1
					local wave = math.sin(u * 5 + n * 2.4)
					local z = if secondary then 0.25 + seed * 0.14 else seed * 0.63 - 0.34
					local y: number
					if moss then
						y = 0.43 - u * 0.98 + wave * 0.055
						z += 0.18 * u + wave * 0.045
					elseif frost then
						y = 0.78 - 1.48 * u
						z += 0.09 * u + wave * 0.022
					else
						local arc = n * 2.4
						local drift = 1 - (1 - u)^2
						y = math.sin(arc) * (0.12 + drift * 0.39) + u * 0.32
						z += math.cos(arc) * drift * 0.15
					end
					socket.Position = Vector3.new(side * sideOffset * (1.04 + 0.16 * wave), size.Y * y, size.Z * z)
					pivot.Rotation = n * 137 + (if moss then wave * 55 else side * u * 115)
					local alpha = 1 - 0.92 * math.sin(math.pi * u)^0.7
					for _, layer in layers do layer.BackgroundTransparency = alpha end
				end)
			end
			for _, offset in { -0.16, 0.16 } do
				local source = Vector3.new(0, size.Y * 0.12, size.Z * (if secondary then 0.34 else offset))
				local haze = particles(source, "smoke", theme.base, (if frost then 3 else 6) * scale, if frost or moss then Enum.NormalId.Bottom else Enum.NormalId.Top,
					0.48, 1.45, if frost then 0.77 else 0.85)
				haze.ZOffset = -unit * 0.36
				-- Keep the dorsal crystals readable through the smaller frost mist.
				haze.Size = NumberSequence.new(unit * (if frost then 0.65 else 1.18))
				haze.LightEmission = if moss then 0.08 else 0.36
				haze.SpreadAngle = Vector2.new(75, 80)
				if secondary then break end
			end
		elseif id == "Lantern" then
			for _, side in { -1, 1 } do
				local place = Vector3.new(side * size.X * 0.36, size.Y * 0.12, gill)
				local base, baseJoint = piece("Part", Enum.PartType.Ball, theme.dark, Enum.Material.Metal,
					Vector3.one * unit * 0.35 * scale, 0)
				local bulb, joint = piece("Part", Enum.PartType.Ball, theme.light, Enum.Material.Neon,
					Vector3.one * unit * 0.24 * scale, 0.06)
				baseJoint.C0 = CFrame.new(place)
				joint.C0 = CFrame.new(place + Vector3.new(side * unit * 0.11, unit * 0.025, 0))
				local light = Instance.new("PointLight")
				light.Color, light.Range, light.Shadows = theme.base, unit * 4, false
				light.Parent = base
				table.insert(lights, light)
				table.insert(updates, function(t, phase)
					local breath = 0.5 + 0.5 * math.sin(t * 2.45 + phase * 6)
					bulb.Transparency = 0.19 - breath * 0.13
					light.Brightness = 0.38 + breath * 0.8
				end)
			end
			particles(Vector3.new(0, size.Y * 0.24, gill), "fire", theme.base, 11 * scale,
				Enum.NormalId.Top, 0.68, 0.95, 0.35)
		elseif id == "Storm" then
			-- Independent short discharges leave open space between flashes.
			for _, side in { -1, 1 } do
				for cluster = 1, (if secondary then 2 else 3) do
					local center = Vector3.new(side * sideOffset * (0.94 - cluster * 0.035),
						size.Y * (if cluster == 2 then -0.10 else 0.07),
						size.Z * (-0.28 + (cluster - 1) * 0.25))
					local shape = { Vector3.new(0, 0, 0), Vector3.new(0, 0.07, 0.045),
						Vector3.new(0, -0.025, 0.075), Vector3.new(0, 0.025, 0.13) }
					local nodes: { Attachment } = {}
					local bases: { Vector3 } = {}
					for _, v in shape do
						local pos = center + Vector3.new(v.X, v.Y * size.Y, v.Z * size.Z)
						table.insert(bases, pos)
						table.insert(nodes, point(pos))
					end
					local core: { Beam } = {}
					local halo: { Beam } = {}
					local function segment(a: Attachment, b: Attachment, taper: number)
						for layer = 1, 2 do
							local beam = Instance.new("Beam")
							beam.Attachment0, beam.Attachment1 = a, b
							beam.FaceCamera, beam.Segments = true, 1
							local w = unit * scale * (if layer == 1 then 0.064 else 0.018)
							beam.Width0, beam.Width1 = w, w * taper
							beam.Color = ColorSequence.new(if layer == 1 then theme.base else theme.light)
							beam.LightEmission, beam.LightInfluence = 1, 0
							beam.Parent = carrier
							table.insert(if layer == 1 then halo else core, beam)
						end
					end
					for i = 1, #nodes - 1 do segment(nodes[i], nodes[i + 1], if i == 3 then 0.08 else 1) end
					local tip = point(center + Vector3.new(0, size.Y * 0.17, size.Z * 0.055))
					segment(nodes[2], tip, 0.05)
					table.insert(updates, function(t, phase)
						local seed = cluster * 4.37 + side * 9 + phase
						local energy = math.clamp((math.noise(seed, t * 1.6) + 0.24) * 3, 0, 1)
						for i, node in nodes do
							node.Position = bases[i] + Vector3.new(0,
								size.Y * 0.09 * math.noise(seed + i * 2, t * 5),
								size.Z * 0.012 * math.noise(seed + i, t * 4))
						end
						for _, beam in halo do beam.Transparency = NumberSequence.new(1 - energy * 0.48) end
						for _, beam in core do beam.Transparency = NumberSequence.new(1 - energy * 0.96) end
					end)
				end
			end
			local charge = particles(Vector3.new(0, 0, tail), "sparkles", theme.light, 12 * scale,
				Enum.NormalId.Back, 1.15, 0.42, 0.20)
			charge.Orientation = Enum.ParticleOrientation.VelocityParallel
			charge.Squash = NumberSequence.new(-0.8)
		elseif id == "Star" then
			for n = 1, 6 do
				local index = (n - 1) % 3 + 1
				local side = if n <= 3 then -1 else 1
				local position = Vector3.new(side * sideOffset * (1 - (index - 1) * 0.12),
					size.Y * (if index == 2 then 0.10 else -0.04), size.Z * (-0.32 + index * 0.15))
				for axis = 1, 2 do
					local ray, joint = piece("Part", Enum.PartType.Block, theme.light, Enum.Material.Neon, Vector3.one, 0)
					local shape = Instance.new("SpecialMesh")
					shape.MeshType = Enum.MeshType.Sphere
					local span = unit * scale * (if index == 2 then 0.31 else 0.24)
					shape.Scale = if axis == 1 then Vector3.new(span * 0.24, span, span * 0.24)
						else Vector3.new(span * 0.24, span * 0.25, span)
					shape.Parent = ray
					joint.C0 = CFrame.new(position)
					table.insert(updates, function(t, phase)
						local glow = 0.55 + 0.45 * math.sin(t * 2.4 - index * 1.45 + phase * 6)
						ray.Transparency = 0.34 * (1 - glow)
					end)
				end
			end
		elseif id == "Shadow" then
			-- A concentrated wake starts at the tail and dissipates behind it.
			particles(Vector3.new(0, 0, tail * 0.98), "smoke", theme.base, 25 * scale,
				Enum.NormalId.Back, 1.55, 1.65, 0.29)
			particles(Vector3.new(0, -size.Y * 0.12, tail * 0.78), "smoke", theme.light, 11 * scale,
				Enum.NormalId.Back, 0.90, 1.13, 0.51)
		elseif id == "Rainbow" then
			for _, side in { -1, 1 } do
				local sheen, first, last = line(theme.light, 0.095 * scale)
				local x = side * sideOffset
				first.CFrame = bend(Vector3.new(x * 0.78, size.Y * 0.045, -size.Z * 0.26),
					Vector3.new(side * 0.28, 0.10, 1))
				last.CFrame = bend(Vector3.new(x * 0.55, size.Y * 0.035, size.Z * 0.29),
					Vector3.new(-side * 0.42, -0.08, 1))
				sheen.CurveSize0, sheen.CurveSize1 = size.Z * 0.22, size.Z * 0.21
				sheen.Transparency = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 1),
					NumberSequenceKeypoint.new(0.21, 0.25),
					NumberSequenceKeypoint.new(0.79, 0.25),
					NumberSequenceKeypoint.new(1, 1),
				})
				table.insert(updates, function(t, phase)
					local hue = (t * 0.22 + phase) % 1
					sheen.Color = ColorSequence.new({
						ColorSequenceKeypoint.new(0, Color3.fromHSV(hue, 0.78, 1)),
						ColorSequenceKeypoint.new(0.34, Color3.fromHSV((hue + 0.22) % 1, 0.84, 1)),
						ColorSequenceKeypoint.new(0.67, Color3.fromHSV((hue + 0.46) % 1, 0.80, 1)),
						ColorSequenceKeypoint.new(1, Color3.fromHSV((hue + 0.69) % 1, 0.70, 1)),
					})
				end)
			end
		end
	end
	for i, id in ids do build(id, i > 1) end
	local effect: Effect = {
		root = root, mutations = ids, parts = { carrier }, emitters = emitters, lights = lights,
		nextUpdate = 0, visible = true,
		update = function(t, phase)
			for _, fn in updates do fn(t, phase) end
		end,
	}
	effect.update(0, 0)
	return effect
end

function Vfx.Update(effect: Effect?, now: number, phase: number)
	if not effect then return end
	local camera = workspace.CurrentCamera
	local distance = if camera then (camera.CFrame.Position - effect.root.Position).Magnitude else math.huge
	local visible = distance < 45
	local reduced = GuiService.ReducedMotionEnabled or Players.LocalPlayer:GetAttribute("NauticalReducedMotion") == true
	for _, emitter in effect.emitters do
		local enabled = visible and not reduced
		if emitter.Enabled ~= enabled then
			emitter.Enabled = enabled
			if not enabled then emitter:Clear() end
		end
	end
	if visible ~= effect.visible then
		effect.visible = visible
		for _, child in effect.parts[1]:GetDescendants() do
			if child:IsA("BasePart") then
				child.LocalTransparencyModifier = if visible then 0 else 1
			elseif child:IsA("Beam") then
				child.Enabled = visible
			end
		end
	end
	for _, light in effect.lights do light.Enabled = visible end
	if not visible then return end
	if reduced then
		if effect.nextUpdate ~= -1 then effect.update(0.45, phase) end
		effect.nextUpdate = -1
		return
	end
	if effect.nextUpdate == -1 then effect.nextUpdate = 0 end
	if now < effect.nextUpdate then return end
	effect.nextUpdate = now + (if distance > 24 then 1 / 20 else 0)
	effect.update(now, phase)
end

return Vfx
