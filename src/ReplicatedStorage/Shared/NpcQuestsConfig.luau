--!strict
--[[
	Shared read-only configuration for Island NPC Quests:
	- 2 cozy Quest NPCs (OldManBarnaby on SunnyIsland, HarborKeeperMira on LanternHarbor)
	- 14 sequential delivery quests (7 per NPC across Starter -> Driftshore -> Bluewide -> DeepReef -> SunkenReach)
	- Bag matching & prized-catch protection selection helpers (unmutated/lowest-value first)
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local EconomyConstants = require(script.Parent:WaitForChild("EconomyConstants"))
local FishConfig = require(script.Parent:WaitForChild("FishConfig"))

export type NpcQuestStatus = "Available" | "Active" | "CompletedAll"

export type NpcSpec = {
	Id: string,
	DisplayName: string,
	RoleTitle: string,
	IslandName: string,
	QuestIds: { string },
	CompletedDialogue: string,
	RankGreetings: { [string]: string },
}

export type QuestSpec = {
	Id: string,
	NpcId: string,
	Title: string,
	Dialogue: string,
	ObjectiveLabel: string,
	SpeciesId: string?,
	ZoneId: string?,
	Rarity: string?,
	RequireMutated: boolean,
	RequiredCount: number,
	RewardCoins: number,
	RewardXp: number,
	PrereqQuestId: string?,
}

export type QuestFishCandidate = {
	uid: string,
	fishId: string,
	weight: number,
	mutations: { string },
	value: number,
}

local Npcs: { [string]: NpcSpec } = {
	OldManBarnaby = table.freeze({
		Id = "OldManBarnaby",
		DisplayName = "Barnaby",
		RoleTitle = "Sunny Island Angler",
		IslandName = "Sunny Island",
		QuestIds = table.freeze({
			"Sunny_Perch3",
			"Sunny_Bass2",
			"Sunny_Mutated1",
			"Sunny_DriftshoreUnusual3",
			"Sunny_BluewideTuna2",
			"Sunny_DeepReefDoubleRare2",
			"Sunny_SunkenSuperRare1",
		}),
		CompletedDialogue = "You're a natural with that net, friend. Enjoy the calm cove!",
		RankGreetings = table.freeze({
			["Deckhand"] = "Welcome to the cove, Deckhand! Take it slow—the shallows are always kind.",
			["Netter"] = "Good eye, Netter! Your throws are already looking steadier along the sandbar.",
			["Skiffhand"] = "Looking sharp, Skiffhand! You handle yourself like you grew up on Sunny Island.",
			["Tidecaster"] = "Well now, a real Tidecaster! Even the older fish know the sound of your cast.",
			["Seaweaver"] = "Good to see you, Seaweaver! Your nets pull clean even when the kelp gets thick.",
			["Driftfarer"] = "Safe drift, Driftfarer! Not many cove hands chart the outer channels like you do.",
			["Current Runner"] = "Look at you, Current Runner! You read those surface ripples better than my old charts.",
			["Squallhand"] = "Steady nerves, Squallhand! Even when the wind picks up, you bring the haul home.",
			["Wayfinder"] = "Good to see a true Wayfinder back at Sunny Dock—tell the young ones what the reef looks like.",
			["Open-Sea Hand"] = "An honor to share a pier with an Open-Sea Hand! The whole Drift Isles talks about your hauls.",
		}),
	}),
	HarborKeeperMira = table.freeze({
		Id = "HarborKeeperMira",
		DisplayName = "Mira",
		RoleTitle = "Lantern Harbor Keeper",
		IslandName = "Lantern Harbor",
		QuestIds = table.freeze({
			"Harbor_Anchovy3",
			"Harbor_LanternFish1",
			"Harbor_MutatedHarbor1",
			"Harbor_DriftshoreCod3",
			"Harbor_BluewideFineRare3",
			"Harbor_DeepReefMarlin1",
			"Harbor_SunkenMutated1",
		}),
		CompletedDialogue = "Lantern Harbor is brighter with your hauls. Safe sailing!",
		RankGreetings = table.freeze({
			["Deckhand"] = "Welcome to Lantern Harbor, Deckhand! Mind the quay stones and watch for the Glowtide.",
			["Netter"] = "Good evening, Netter! Word of your catches already drifted north from Sunny Island.",
			["Skiffhand"] = "Fair tide, Skiffhand! The harbor lights always gleam brighter for steady crew.",
			["Tidecaster"] = "Safe winds, Tidecaster! The harbor beacon seems steadier whenever you sail in.",
			["Seaweaver"] = "Greetings, Seaweaver! You mend a net and read a tide as cleanly as any harbor hand.",
			["Driftfarer"] = "Welcome in, Driftfarer! Beyond the breakwater, the Drift Isles' open channels are yours to roam.",
			["Current Runner"] = "Well sailed, Current Runner! Few fishers time the outer rips as cleanly as you.",
			["Squallhand"] = "Greetings, Squallhand! Heavy weather never stops your boat from making harbor.",
			["Wayfinder"] = "Good to have a Wayfinder by the lighthouse—some nights the Glowtide hums strongest near your keel.",
			["Open-Sea Hand"] = "Welcome home, Open-Sea Hand! With your keel on the water, the far horizon feels close indeed.",
		}),
	}),
}

local NpcOrder: { string } = table.freeze({
	"OldManBarnaby",
	"HarborKeeperMira",
})

local Quests: { [string]: QuestSpec } = {
	Sunny_Perch3 = table.freeze({
		Id = "Sunny_Perch3",
		NpcId = "OldManBarnaby",
		Title = "Cove Chowder",
		Dialogue = "I'm simmering a pot of cove chowder! Could you bring me 3 Perch from Sunny Island?",
		ObjectiveLabel = "Perch",
		SpeciesId = "Perch",
		ZoneId = nil,
		Rarity = nil,
		RequireMutated = false,
		RequiredCount = 3,
		RewardCoins = 650,
		RewardXp = 45,
		PrereqQuestId = nil,
	}),
	Sunny_Bass2 = table.freeze({
		Id = "Sunny_Bass2",
		NpcId = "OldManBarnaby",
		Title = "Dockside Trophy",
		Dialogue = "Big Bass have been darting near the deep shadows. Grab a sturdy net and bring me 2 Bass!",
		ObjectiveLabel = "Bass",
		SpeciesId = "Bass",
		ZoneId = nil,
		Rarity = nil,
		RequireMutated = false,
		RequiredCount = 2,
		RewardCoins = 1500,
		RewardXp = 75,
		PrereqQuestId = "Sunny_Perch3",
	}),
	Sunny_Mutated1 = table.freeze({
		Id = "Sunny_Mutated1",
		NpcId = "OldManBarnaby",
		Title = "Glimmer in the Net",
		Dialogue = "Ever pull up a shimmering Gold, Bubble, or Mossy fish? Bring me any 1 Mutated fish!",
		ObjectiveLabel = "Mutated Fish",
		SpeciesId = nil,
		ZoneId = nil,
		Rarity = nil,
		RequireMutated = true,
		RequiredCount = 1,
		RewardCoins = 2000,
		RewardXp = 100,
		PrereqQuestId = "Sunny_Bass2",
	}),
	Sunny_DriftshoreUnusual3 = table.freeze({
		Id = "Sunny_DriftshoreUnusual3",
		NpcId = "OldManBarnaby",
		Title = "Driftshore Currents",
		Dialogue = "Sail north past Lantern Harbor into Driftshore and bring me 3 Unusual coastal fish!",
		ObjectiveLabel = "Unusual Driftshore Fish",
		SpeciesId = nil,
		ZoneId = "Driftshore",
		Rarity = "Unusual",
		RequireMutated = false,
		RequiredCount = 3,
		RewardCoins = 7500,
		RewardXp = 160,
		PrereqQuestId = "Sunny_Mutated1",
	}),
	Sunny_BluewideTuna2 = table.freeze({
		Id = "Sunny_BluewideTuna2",
		NpcId = "OldManBarnaby",
		Title = "Open-Sea Sprinter",
		Dialogue = "Deep Bluewide currents carry prized Tuna. Haul 2 Bluewide Tuna back to the cove!",
		ObjectiveLabel = "Tuna",
		SpeciesId = "Tuna",
		ZoneId = "Bluewide",
		Rarity = "Rare",
		RequireMutated = false,
		RequiredCount = 2,
		RewardCoins = 28000,
		RewardXp = 260,
		PrereqQuestId = "Sunny_DriftshoreUnusual3",
	}),
	Sunny_DeepReefDoubleRare2 = table.freeze({
		Id = "Sunny_DeepReefDoubleRare2",
		NpcId = "OldManBarnaby",
		Title = "Giants of the Reef",
		Dialogue = "Only a Steel or Silver net can tame Deep Reef. Bring me 2 Double Rare Deep Reef giants!",
		ObjectiveLabel = "Double Rare Reef Fish",
		SpeciesId = nil,
		ZoneId = "DeepReef",
		Rarity = "DoubleRare",
		RequireMutated = false,
		RequiredCount = 2,
		RewardCoins = 85000,
		RewardXp = 420,
		PrereqQuestId = "Sunny_BluewideTuna2",
	}),
	Sunny_SunkenSuperRare1 = table.freeze({
		Id = "Sunny_SunkenSuperRare1",
		NpcId = "OldManBarnaby",
		Title = "Legend of the Trench",
		Dialogue = "Prove you command the farthest horizon: bring back 1 Super Rare catch from Sunken Reach!",
		ObjectiveLabel = "Super Rare Trench Fish",
		SpeciesId = nil,
		ZoneId = "SunkenReach",
		Rarity = "SuperRare",
		RequireMutated = false,
		RequiredCount = 1,
		RewardCoins = 220000,
		RewardXp = 700,
		PrereqQuestId = "Sunny_DeepReefDoubleRare2",
	}),
	Harbor_Anchovy3 = table.freeze({
		Id = "Harbor_Anchovy3",
		NpcId = "HarborKeeperMira",
		Title = "Harbor Snack Run",
		Dialogue = "Welcome to Lantern Harbor! Bring me 3 fresh Anchovies from our stone quay waters.",
		ObjectiveLabel = "Anchovy",
		SpeciesId = "Anchovy",
		ZoneId = nil,
		Rarity = nil,
		RequireMutated = false,
		RequiredCount = 3,
		RewardCoins = 850,
		RewardXp = 55,
		PrereqQuestId = nil,
	}),
	Harbor_LanternFish1 = table.freeze({
		Id = "Harbor_LanternFish1",
		NpcId = "HarborKeeperMira",
		Title = "Beacon's Namesake",
		Dialogue = "Lantern Fish love the glow around our pier. Catch and bring me 1 Lantern Fish!",
		ObjectiveLabel = "Lantern Fish",
		SpeciesId = "LanternFish",
		ZoneId = nil,
		Rarity = nil,
		RequireMutated = false,
		RequiredCount = 1,
		RewardCoins = 1800,
		RewardXp = 90,
		PrereqQuestId = "Harbor_Anchovy3",
	}),
	Harbor_MutatedHarbor1 = table.freeze({
		Id = "Harbor_MutatedHarbor1",
		NpcId = "HarborKeeperMira",
		Title = "Lanternlight Curio",
		Dialogue = "Bring me 1 Mutated fish caught from Lantern Harbor's species pool for my lighthouse display!",
		ObjectiveLabel = "Mutated Harbor Fish",
		SpeciesId = nil,
		ZoneId = "LanternHarbor",
		Rarity = nil,
		RequireMutated = true,
		RequiredCount = 1,
		RewardCoins = 3000,
		RewardXp = 130,
		PrereqQuestId = "Harbor_LanternFish1",
	}),
	Harbor_DriftshoreCod3 = table.freeze({
		Id = "Harbor_DriftshoreCod3",
		NpcId = "HarborKeeperMira",
		Title = "Coastal Galley Supply",
		Dialogue = "Our harbor cooks need sturdy outer-shelf fish. Sail to Driftshore and bring me 3 Cod!",
		ObjectiveLabel = "Cod",
		SpeciesId = "Cod",
		ZoneId = "Driftshore",
		Rarity = "Unusual",
		RequireMutated = false,
		RequiredCount = 3,
		RewardCoins = 8500,
		RewardXp = 175,
		PrereqQuestId = "Harbor_MutatedHarbor1",
	}),
	Harbor_BluewideFineRare3 = table.freeze({
		Id = "Harbor_BluewideFineRare3",
		NpcId = "HarborKeeperMira",
		Title = "Charts of Bluewide",
		Dialogue = "Venture into Bluewide waters and bring back 3 Fine-tier pelagic fish to log our outer charts!",
		ObjectiveLabel = "Fine Bluewide Fish",
		SpeciesId = nil,
		ZoneId = "Bluewide",
		Rarity = "Fine",
		RequireMutated = false,
		RequiredCount = 3,
		RewardCoins = 18000,
		RewardXp = 230,
		PrereqQuestId = "Harbor_DriftshoreCod3",
	}),
	Harbor_DeepReefMarlin1 = table.freeze({
		Id = "Harbor_DeepReefMarlin1",
		NpcId = "HarborKeeperMira",
		Title = "Spear of the Deep",
		Dialogue = "Swift Blue Marlin patrol Deep Reef. Cast with a Steel+ net and bring me 1 Marlin!",
		ObjectiveLabel = "Marlin",
		SpeciesId = "Marlin",
		ZoneId = "DeepReef",
		Rarity = "DoubleRare",
		RequireMutated = false,
		RequiredCount = 1,
		RewardCoins = 72000,
		RewardXp = 380,
		PrereqQuestId = "Harbor_BluewideFineRare3",
	}),
	Harbor_SunkenMutated1 = table.freeze({
		Id = "Harbor_SunkenMutated1",
		NpcId = "HarborKeeperMira",
		Title = "Lantern of the Abyss",
		Dialogue = "Seek the abyssal currents of Sunken Reach and bring me 1 Mutated trench fish!",
		ObjectiveLabel = "Mutated Trench Fish",
		SpeciesId = nil,
		ZoneId = "SunkenReach",
		Rarity = nil,
		RequireMutated = true,
		RequiredCount = 1,
		RewardCoins = 260000,
		RewardXp = 800,
		PrereqQuestId = "Harbor_DeepReefMarlin1",
	}),
}

local Order: { string } = table.freeze({
	"Sunny_Perch3",
	"Sunny_Bass2",
	"Sunny_Mutated1",
	"Sunny_DriftshoreUnusual3",
	"Sunny_BluewideTuna2",
	"Sunny_DeepReefDoubleRare2",
	"Sunny_SunkenSuperRare1",
	"Harbor_Anchovy3",
	"Harbor_LanternFish1",
	"Harbor_MutatedHarbor1",
	"Harbor_DriftshoreCod3",
	"Harbor_BluewideFineRare3",
	"Harbor_DeepReefMarlin1",
	"Harbor_SunkenMutated1",
})

local NpcQuestsConfig = {}

NpcQuestsConfig.Npcs = table.freeze(Npcs)
NpcQuestsConfig.NpcOrder = NpcOrder
NpcQuestsConfig.Quests = table.freeze(Quests)
NpcQuestsConfig.Order = Order

function NpcQuestsConfig.GetNpc(npcId: string?): NpcSpec?
	if typeof(npcId) ~= "string" then
		return nil
	end
	return NpcQuestsConfig.Npcs[npcId]
end

function NpcQuestsConfig.GetQuest(questId: string?): QuestSpec?
	if typeof(questId) ~= "string" then
		return nil
	end
	return NpcQuestsConfig.Quests[questId]
end

function NpcQuestsConfig.DoesFishMatchQuest(fish: QuestFishCandidate, quest: QuestSpec): boolean
	local spec = FishConfig.Get(fish.fishId)
	if not spec then
		return false
	end

	if quest.SpeciesId ~= nil and spec.Id ~= quest.SpeciesId then
		return false
	end

	if quest.Rarity ~= nil and spec.Rarity ~= quest.Rarity then
		return false
	end

	if quest.ZoneId ~= nil then
		local inZone = false
		for _, zoneId in ipairs(spec.Zones) do
			if zoneId == quest.ZoneId then
				inZone = true
				break
			end
		end
		if not inZone then
			return false
		end
	end

	if quest.RequireMutated and #fish.mutations == 0 then
		return false
	end

	return true
end

function NpcQuestsConfig.CountMatchingFish(fishBag: { QuestFishCandidate }, quest: QuestSpec): number
	local count = 0
	for _, fish in ipairs(fishBag) do
		if NpcQuestsConfig.DoesFishMatchQuest(fish, quest) then
			count += 1
		end
	end
	return count
end

function NpcQuestsConfig.SelectFishForTurnIn(
	fishBag: { QuestFishCandidate },
	quest: QuestSpec
): { QuestFishCandidate }?
	local matches: { QuestFishCandidate } = {}
	for _, fish in ipairs(fishBag) do
		if NpcQuestsConfig.DoesFishMatchQuest(fish, quest) then
			table.insert(matches, fish)
		end
	end

	if #matches < quest.RequiredCount then
		return nil
	end

	table.sort(matches, function(a: QuestFishCandidate, b: QuestFishCandidate): boolean
		if not quest.RequireMutated then
			local aMut = #a.mutations > 0
			local bMut = #b.mutations > 0
			if aMut ~= bMut then
				return not aMut
			end
		end
		if a.value ~= b.value then
			return a.value < b.value
		end
		if a.weight ~= b.weight then
			return a.weight < b.weight
		end
		return a.uid < b.uid
	end)

	local chosen: { QuestFishCandidate } = table.create(quest.RequiredCount)
	for i = 1, quest.RequiredCount do
		chosen[i] = matches[i]
	end
	return chosen
end

function NpcQuestsConfig.GetNpcQuestState(
	npcId: string,
	activeQuestIds: { string },
	completedQuestIds: { string }
): (NpcQuestStatus, QuestSpec?)
	local npc = NpcQuestsConfig.GetNpc(npcId)
	if not npc then
		return "CompletedAll", nil
	end

	local activeSet: { [string]: boolean } = {}
	for _, qId in ipairs(activeQuestIds) do
		activeSet[qId] = true
	end

	local completedSet: { [string]: boolean } = {}
	for _, qId in ipairs(completedQuestIds) do
		completedSet[qId] = true
	end

	for _, qId in ipairs(npc.QuestIds) do
		if activeSet[qId] and not completedSet[qId] then
			local qSpec = NpcQuestsConfig.GetQuest(qId)
			if qSpec then
				return "Active", qSpec
			end
		end
	end

	for _, qId in ipairs(npc.QuestIds) do
		if not completedSet[qId] then
			local qSpec = NpcQuestsConfig.GetQuest(qId)
			if qSpec then
				return "Available", qSpec
			end
		end
	end

	return "CompletedAll", nil
end

function NpcQuestsConfig.GetNpcRankGreeting(npcId: string, licenseLevel: number?): (string, EconomyConstants.LicenseRankSpec)
	local rank = EconomyConstants.GetLicenseRank(if typeof(licenseLevel) == "number" then licenseLevel else 1)
	local npc = NpcQuestsConfig.GetNpc(npcId)
	if npc then
		local line = npc.RankGreetings[rank.Title]
		if typeof(line) == "string" and #line > 0 then
			return line, rank
		end
	end
	return string.format("Good to see you on the water, %s!", rank.Title), rank
end

return table.freeze(NpcQuestsConfig)
