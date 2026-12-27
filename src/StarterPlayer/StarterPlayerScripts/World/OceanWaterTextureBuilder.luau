--!strict
-- Generates seamless water maps from directional waves. Geometry supplies the
-- large swell; the normal map supplies smaller, wind-driven surface slopes.
local AssetService = game:GetService("AssetService")

export type ProceduralWaterMaps = {
	ColorImage: EditableImage,
	NormalImage: EditableImage,
	RoughnessImage: EditableImage,
}

local OceanWaterTextureBuilder = {}
local TEXTURE_SIZE = 192
local TWO_PI = 2 * math.pi

type Component = { u: number, v: number, amplitude: number, phase: number }
-- Integer frequencies keep the texture seamless at both boundaries.
local COMPONENTS: { Component } = {
	{ u = 3, v = 2, amplitude = 0.20, phase = 0.7 },
	{ u = 2, v = 5, amplitude = 0.13, phase = 2.4 },
	{ u = 7, v = 1, amplitude = 0.09, phase = 4.1 },
	{ u = -4, v = 7, amplitude = 0.065, phase = 1.8 },
	{ u = 10, v = -2, amplitude = 0.045, phase = 5.2 },
	{ u = -8, v = 13, amplitude = 0.032, phase = 3.1 },
	{ u = 16, v = 8, amplitude = 0.020, phase = 0.3 },
}

function OceanWaterTextureBuilder.Create(tileStuds: number): ProceduralWaterMaps?
	if tileStuds <= 0 then
		return nil
	end
	local images: { EditableImage } = {}
	local ok, result = pcall(function(): ProceduralWaterMaps
		local size = Vector2.new(TEXTURE_SIZE, TEXTURE_SIZE)
		local count = TEXTURE_SIZE * TEXTURE_SIZE * 4
		local colorBuf, normalBuf, roughBuf = buffer.create(count), buffer.create(count), buffer.create(count)
		for y = 0, TEXTURE_SIZE - 1 do
			local v = y / TEXTURE_SIZE
			for x = 0, TEXTURE_SIZE - 1 do
				local u = x / TEXTURE_SIZE
				-- Bend the wave fronts with a periodic, low-frequency flow field.
				local a = TWO_PI * (2 * u - v) + 1
				local b = TWO_PI * (3 * u + 2 * v)
				local c = TWO_PI * (u + 2 * v) + 2
				local wu = u + 0.035 * math.sin(a) + 0.012 * math.sin(b)
				local wv = v + 0.030 * math.sin(c)
				local au, bu, cu = 0.035 * math.cos(a) * TWO_PI, 0.012 * math.cos(b) * TWO_PI, 0.030 * math.cos(c) * TWO_PI
				local height, slopeX, slopeY = 0, 0, 0
				for _, wave in COMPONENTS do
					local phase = TWO_PI * (wave.u * wu + wave.v * wv) + wave.phase
					-- A small second harmonic rounds the trough and sharpens the crest.
					local s, c = math.sin(phase), math.cos(phase)
					height += wave.amplitude * (s - 0.12 * (2 * s * c))
					local derivative = wave.amplitude * (c - 0.24 * (2 * c * c - 1))
					slopeX += derivative * TWO_PI * wave.u
					slopeY += derivative * TWO_PI * wave.v
				end

				-- Apply the flow field's derivatives to the wave slopes.
				local dx = slopeX * (1 + 2 * au + 3 * bu) + slopeY * cu
				local dy = slopeX * (-au + 2 * bu) + slopeY * (1 + 2 * cu)
				local nx, ny, nz = -dx * 0.48 / tileStuds, -dy * 0.48 / tileStuds, 1
				local invLength = 1 / math.sqrt(nx * nx + ny * ny + nz * nz)
				local offset = (y * TEXTURE_SIZE + x) * 4
				buffer.writeu8(normalBuf, offset, math.floor((nx * invLength * 0.5 + 0.5) * 255 + 0.5))
				buffer.writeu8(normalBuf, offset + 1, math.floor((ny * invLength * 0.5 + 0.5) * 255 + 0.5))
				buffer.writeu8(normalBuf, offset + 2, math.floor((nz * invLength * 0.5 + 0.5) * 255 + 0.5))
				buffer.writeu8(normalBuf, offset + 3, 255)

				-- Keep the albedo quiet so light on the normals defines the waves.
				local shade = math.clamp(0.94 + height * 0.025, 0, 1)
				local alpha = math.clamp(0.72 + height * 0.025, 0, 1)
				local gray = math.floor(shade * 255 + 0.5)
				buffer.writeu8(colorBuf, offset, gray)
				buffer.writeu8(colorBuf, offset + 1, gray)
				buffer.writeu8(colorBuf, offset + 2, gray)
				buffer.writeu8(colorBuf, offset + 3, math.floor(alpha * 255 + 0.5))
				local rough = math.floor(math.clamp(0.34 - height * 0.025, 0.30, 0.38) * 255 + 0.5)
				buffer.writeu8(roughBuf, offset, rough)
				buffer.writeu8(roughBuf, offset + 1, rough)
				buffer.writeu8(roughBuf, offset + 2, rough)
				buffer.writeu8(roughBuf, offset + 3, 255)
			end
		end

		local function createImage(pixels: buffer): EditableImage
			local image = AssetService:CreateEditableImage({ Size = size })
			assert(image, "EditableImage memory budget exceeded")
			table.insert(images, image)
			image:WritePixelsBuffer(Vector2.zero, size, pixels)
			return image
		end
		return {
			ColorImage = createImage(colorBuf),
			NormalImage = createImage(normalBuf),
			RoughnessImage = createImage(roughBuf),
		}
	end)
	if not ok then
		for _, image in images do
			image:Destroy()
		end
		warn("[OceanWaterTextureBuilder] Water maps unavailable: " .. tostring(result))
		return nil
	end
	return result
end

function OceanWaterTextureBuilder.Destroy(maps: ProceduralWaterMaps?)
	if not maps then
		return
	end
	maps.ColorImage:Destroy()
	maps.NormalImage:Destroy()
	maps.RoughnessImage:Destroy()
end

return OceanWaterTextureBuilder
