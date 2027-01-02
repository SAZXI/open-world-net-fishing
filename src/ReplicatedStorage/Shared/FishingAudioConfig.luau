--!strict
export type CueName = "Release" | "Water" | "Haul" | "Catch"
export type Cue = { assetId: string, volume: number, minInterval: number }
local cues: { [CueName]: Cue } = {
	Release = table.freeze({ assetId = "", volume = 0.55, minInterval = 0.25 }),
	Water = table.freeze({ assetId = "", volume = 0.65, minInterval = 0.30 }),
	Haul = table.freeze({ assetId = "", volume = 0.45, minInterval = 0.35 }),
	Catch = table.freeze({ assetId = "", volume = 0.55, minInterval = 0.30 }),
}
return table.freeze({ Enabled = false, Cues = table.freeze(cues) })
