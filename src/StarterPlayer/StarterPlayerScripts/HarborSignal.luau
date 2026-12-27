--!strict
-- Harbor Signal tokens, shared by navigation, fishing, and panel skins.
local Colors = table.freeze({
	Panel = Color3.fromRGB(20, 43, 52),
	Raised = Color3.fromRGB(32, 61, 71),
	Edge = Color3.fromRGB(69, 98, 107),
	Shell = Color3.fromRGB(255, 243, 220),
	Muted = Color3.fromRGB(194, 211, 205),
	Coral = Color3.fromRGB(255, 145, 111),
	Sea = Color3.fromRGB(118, 216, 199),
	Info = Color3.fromRGB(154, 218, 253),
	Gold = Color3.fromRGB(249, 198, 106),
	Warning = Color3.fromRGB(255, 186, 189),
})
return table.freeze({
	Colors = Colors,
	ShortcutColors = table.freeze({
		Colors.Sea, Colors.Gold, Colors.Info, Color3.fromRGB(202, 186, 255), Color3.fromRGB(163, 230, 181),
	}),
})

