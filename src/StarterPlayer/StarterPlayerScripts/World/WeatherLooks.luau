--!strict
-- Approved V8 grades and V7 Slate Storm. Legacy gameplay IDs remain independent.
export type Look = {
	brightness: number, ambient: Color3, outdoor: Color3, shift: Color3,
	density: number, offset: number, haze: number, glare: number,
	air: Color3, decay: Color3, cover: number, cloudDensity: number,
	cloudColor: Color3, tint: Color3, saturation: number, contrast: number,
	wind: Vector3, waterColor: Color3, rainIntensity: number,
}
local rgb = Color3.fromRGB
local looks: {[string]: Look} = {
	Clear = {
		brightness=2.4, ambient=rgb(135,119,101), outdoor=rgb(174,157,134), shift=rgb(24,14,7),
		density=0.24, offset=0.15, haze=1.1, glare=0.12, air=rgb(241,210,184), decay=rgb(204,166,143),
		cover=0.32, cloudDensity=0.38, cloudColor=rgb(249,230,207), tint=rgb(255,240,222),
		saturation=0.02, contrast=0.04, wind=Vector3.new(80,0,0), waterColor=rgb(45,137,146), rainIntensity=0,
	},
	CoastalMist = {
		brightness=2.1, ambient=rgb(114,127,123), outdoor=rgb(154,171,164), shift=rgb(8,9,5),
		density=0.48, offset=0.02, haze=2.3, glare=0.04, air=rgb(214,231,233), decay=rgb(148,177,184),
		cover=0.54, cloudDensity=0.38, cloudColor=rgb(229,234,231), tint=rgb(239,248,244),
		saturation=-0.10, contrast=0.05, wind=Vector3.new(160,0,0), waterColor=rgb(69,120,125), rainIntensity=0,
	},
	SlateStorm = {
		brightness=1.25, ambient=rgb(88,91,96), outdoor=rgb(115,123,126), shift=rgb(14,10,6),
		density=0.34, offset=0.08, haze=2.1, glare=0.02, air=rgb(139,145,151), decay=rgb(72,81,87),
		cover=0.82, cloudDensity=0.50, cloudColor=rgb(128,133,139), tint=rgb(239,240,239),
		saturation=-0.24, contrast=0.10, wind=Vector3.new(200,0,0), waterColor=rgb(47,77,83), rainIntensity=1,
	},
}

local WeatherLooks = {}
function WeatherLooks.Resolve(weather: string, hasMist: boolean?, forceStorm: boolean): string
	if forceStorm or weather == "Squall" or weather == "Rain" then return "SlateStorm" end
	if hasMist or weather == "Misty" then return "CoastalMist" end
	return "Clear"
end

function WeatherLooks.New()
	local current = table.clone(looks.CoastalMist)
	local from = table.clone(current)
	local target = "CoastalMist"
	local started = -math.huge
	return {
		Select = function(name: string, now: number)
			assert(looks[name], "Unknown weather look")
			if name == target then return end
			from = table.clone(current)
			target = name
			started = now
		end,
		Step = function(now: number): Look
			local t = math.clamp((now - started) / 5, 0, 1)
			local s = t*t*(3-2*t)
			local goal = looks[target]
			for key, first in pairs(from :: any) do
				local last = (goal :: any)[key]
				if typeof(first) == "Color3" or typeof(first) == "Vector3" then
					(current :: any)[key] = first:Lerp(last, s)
				else
					(current :: any)[key] = first + (last-first)*s
				end
			end
			return current
		end,
	}
end
return WeatherLooks
