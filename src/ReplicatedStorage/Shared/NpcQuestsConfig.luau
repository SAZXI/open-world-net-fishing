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
	CompletedVoiceLineId: string?,
	RankGreetings: { [string]: string },
	RankGreetingVoiceLineIds: { [string]: string }?,
}

export type QuestSpec = {
	Id: string,
	NpcId: string,
	Title: string,
	Dialogue: string,
	TurnInDialogue: string,
	PromptVoiceLineId: string?,
	TurnInVoiceLineId: string?,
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
		CompletedDialogue = "You've outgrown my little cove, Netcaster—but there's always a seat on Sunny Dock whenever you need quiet water.",
		CompletedVoiceLineId = "VO_Barnaby_CompletedAll",
		RankGreetings = table.freeze({
			["Deckhand"] = "Easy now, Deckhand. Stay by the cove till your hands trust the twine—the deep can wait.",
			["Netter"] = "Clean cast, Netter. Even Nori slowed down long enough to sketch that haul—no wonder she calls you Knots.",
			["Skiffhand"] = "Look at you, Skiffhand—stepping off the pier without checking the knots twice. Even Nori's Patchwork will struggle to keep up.",
			["Tidecaster"] = "Steady work, Tidecaster. The cove fish know your ripple before the floats hit water.",
			["Seaweaver"] = "Fine mending, Seaweaver. A net carries every friend who helped tie it, you know.",
			["Driftfarer"] = "Safe keel, Driftfarer. Not many young hands read the Drift Isles' channels like you.",
			["Current Runner"] = "Sharp eyes, Current Runner. You time the outer rips better than my old charts ever did.",
			["Squallhand"] = "Steady nerves, Squallhand. Even when the sky turns dark, you bring the haul home.",
			["Wayfinder"] = "Good to see a Wayfinder at Sunny Dock. Tell the harbor kids what's swimming past the reef.",
			["Open-Sea Hand"] = "An honor sharing a pier with an Open-Sea Hand. From first twine to the trench—well cast.",
		}),
		RankGreetingVoiceLineIds = table.freeze({
			["Deckhand"] = "VO_Barnaby_Rank_Deckhand",
			["Netter"] = "VO_Barnaby_Rank_Netter",
			["Skiffhand"] = "VO_Barnaby_Rank_Skiffhand",
			["Tidecaster"] = "VO_Barnaby_Rank_Tidecaster",
			["Seaweaver"] = "VO_Barnaby_Rank_Seaweaver",
			["Driftfarer"] = "VO_Barnaby_Rank_Driftfarer",
			["Current Runner"] = "VO_Barnaby_Rank_CurrentRunner",
			["Squallhand"] = "VO_Barnaby_Rank_Squallhand",
			["Wayfinder"] = "VO_Barnaby_Rank_Wayfinder",
			["Open-Sea Hand"] = "VO_Barnaby_Rank_OpenSeaHand",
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
		CompletedDialogue = "Every lantern on the quay burns warmer for your work. Wherever the Glowtide leads next, this harbor is home.",
		CompletedVoiceLineId = "VO_Mira_CompletedAll",
		RankGreetings = table.freeze({
			["Deckhand"] = "Welcome to Lantern Harbor, Deckhand. Mind the wet quay—the harbor lamps are steady on the tide tonight.",
			["Netter"] = "Good tide, Netter! Pip's already talking up the sketches filling Nori's List.",
			["Skiffhand"] = "Smooth mooring, Skiffhand. The pier lantern always seems a little warmer when you dock.",
			["Tidecaster"] = "Fair winds, Tidecaster. Word from Sunny Island says your net barely misses a shadow.",
			["Seaweaver"] = "Well met, Seaweaver. You mend a mesh and read a rising tide like harbor-born crew.",
			["Driftfarer"] = "Welcome in, Driftfarer. Past the breakwater, the outer shelf is unlit—we count on your eyes out there.",
			["Current Runner"] = "Clean run, Current Runner. Few boats slip the Bluewide rips as neatly as yours.",
			["Squallhand"] = "Glad you're back, Squallhand. Even a heavy squall can't keep you from making harbor.",
			["Wayfinder"] = "Welcome by the beacon, Wayfinder. Nights like this, the Glowtide hums loudest near your bow.",
			["Open-Sea Hand"] = "Welcome home, Open-Sea Hand. The Lighthouse beam reaches the horizon because of crew like you.",
		}),
		RankGreetingVoiceLineIds = table.freeze({
			["Deckhand"] = "VO_Mira_Rank_Deckhand",
			["Netter"] = "VO_Mira_Rank_Netter",
			["Skiffhand"] = "VO_Mira_Rank_Skiffhand",
			["Tidecaster"] = "VO_Mira_Rank_Tidecaster",
			["Seaweaver"] = "VO_Mira_Rank_Seaweaver",
			["Driftfarer"] = "VO_Mira_Rank_Driftfarer",
			["Current Runner"] = "VO_Mira_Rank_CurrentRunner",
			["Squallhand"] = "VO_Mira_Rank_Squallhand",
			["Wayfinder"] = "VO_Mira_Rank_Wayfinder",
			["Open-Sea Hand"] = "VO_Mira_Rank_OpenSeaHand",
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
		Title = "First Haul on the Cove",
		Dialogue = "Easy hands, steady knot. Bring me 3 Perch from the cove—good practice before Nori drags you past the pier.",
		TurnInDialogue = "Clean pull. Put that sketch on Nori's plank—there's still a hot bowl of chowder waiting by the dock.",
		PromptVoiceLineId = "VO_Barnaby_Sunny_Perch3_Prompt",
		TurnInVoiceLineId = "VO_Barnaby_Sunny_Perch3_TurnIn",
		ObjectiveLabel = "Perch",
		SpeciesId = "Perch",
		ZoneId = nil,
		Rarity = nil,
		RequireMutated = false,
		RequiredCount = 3,
		RewardCoins = 3250,
		RewardXp = 45,
		PrereqQuestId = nil,
	}),
	Sunny_Bass2 = table.freeze({
		Id = "Sunny_Bass2",
		NpcId = "OldManBarnaby",
		Title = "Past the Pier Shadows",
		Dialogue = "Bigger Bass hug the drop-off past the pier. Tie a sturdier net and haul me 2 Bass when your nerves are ready.",
		TurnInDialogue = "Look at that—you didn't even flinch at the deep shadow. Your grandmother taught you well.",
		PromptVoiceLineId = "VO_Barnaby_Sunny_Bass2_Prompt",
		TurnInVoiceLineId = "VO_Barnaby_Sunny_Bass2_TurnIn",
		ObjectiveLabel = "Bass",
		SpeciesId = "Bass",
		ZoneId = nil,
		Rarity = nil,
		RequireMutated = false,
		RequiredCount = 2,
		RewardCoins = 7500,
		RewardXp = 75,
		PrereqQuestId = "Sunny_Perch3",
	}),
	Sunny_Mutated1 = table.freeze({
		Id = "Sunny_Mutated1",
		NpcId = "OldManBarnaby",
		Title = "A Trace of the Glow",
		Dialogue = "Even in the calm cove, some fish carry a faint Glowtide shimmer. Bring me 1 Mutated fish.",
		TurnInDialogue = "Still warm to the eye. Old fishers say that glow comes from the same school rising out in the deep.",
		PromptVoiceLineId = "VO_Barnaby_Sunny_Mutated1_Prompt",
		TurnInVoiceLineId = "VO_Barnaby_Sunny_Mutated1_TurnIn",
		ObjectiveLabel = "Mutated Fish",
		SpeciesId = nil,
		ZoneId = nil,
		Rarity = nil,
		RequireMutated = true,
		RequiredCount = 1,
		RewardCoins = 10000,
		RewardXp = 100,
		PrereqQuestId = "Sunny_Bass2",
	}),
	Sunny_DriftshoreUnusual3 = table.freeze({
		Id = "Sunny_DriftshoreUnusual3",
		NpcId = "OldManBarnaby",
		Title = "Where the Land Fades",
		Dialogue = "Past Lantern Harbor, Driftshore's where the cove ends and real sea starts. Bring back 3 Unusual Driftshore fish.",
		TurnInDialogue = "You kept your head when the shoreline shrank. Nori's List is starting to look like a real chart.",
		PromptVoiceLineId = "VO_Barnaby_Sunny_DriftshoreUnusual3_Prompt",
		TurnInVoiceLineId = "VO_Barnaby_Sunny_DriftshoreUnusual3_TurnIn",
		ObjectiveLabel = "Unusual Driftshore Fish",
		SpeciesId = nil,
		ZoneId = "Driftshore",
		Rarity = "Unusual",
		RequireMutated = false,
		RequiredCount = 3,
		RewardCoins = 37500,
		RewardXp = 160,
		PrereqQuestId = "Sunny_Mutated1",
	}),
	Sunny_BluewideTuna2 = table.freeze({
		Id = "Sunny_BluewideTuna2",
		NpcId = "OldManBarnaby",
		Title = "Running the Big Blue",
		Dialogue = "Out in Bluewide, Tuna cut faster than a squall. Take the lead on the water and haul me 2 Bluewide Tuna.",
		TurnInDialogue = "Salt on your sleeves and Tuna in the net—you're not clinging to the dock anymore, Netcaster.",
		PromptVoiceLineId = "VO_Barnaby_Sunny_BluewideTuna2_Prompt",
		TurnInVoiceLineId = "VO_Barnaby_Sunny_BluewideTuna2_TurnIn",
		ObjectiveLabel = "Tuna",
		SpeciesId = "Tuna",
		ZoneId = "Bluewide",
		Rarity = "Rare",
		RequireMutated = false,
		RequiredCount = 2,
		RewardCoins = 140000,
		RewardXp = 260,
		PrereqQuestId = "Sunny_DriftshoreUnusual3",
	}),
	Sunny_DeepReefDoubleRare2 = table.freeze({
		Id = "Sunny_DeepReefDoubleRare2",
		NpcId = "OldManBarnaby",
		Title = "Weight of the Deep Reef",
		Dialogue = "Deep Reef hides wrecks and heavy swimmers. Bring a Steel or Silver net and land 2 Double Rare Deep Reef fish.",
		TurnInDialogue = "Takes patience to haul from down there without snapping the line. You've got real Netcaster hands now.",
		PromptVoiceLineId = "VO_Barnaby_Sunny_DeepReefDoubleRare2_Prompt",
		TurnInVoiceLineId = "VO_Barnaby_Sunny_DeepReefDoubleRare2_TurnIn",
		ObjectiveLabel = "Double Rare Reef Fish",
		SpeciesId = nil,
		ZoneId = "DeepReef",
		Rarity = "DoubleRare",
		RequireMutated = false,
		RequiredCount = 2,
		RewardCoins = 425000,
		RewardXp = 420,
		PrereqQuestId = "Sunny_BluewideTuna2",
	}),
	Sunny_SunkenSuperRare1 = table.freeze({
		Id = "Sunny_SunkenSuperRare1",
		NpcId = "OldManBarnaby",
		Title = "What the Trench Keeps",
		Dialogue = "I sailed to Sunken Reach once, with an old friend I still miss. Bring back 1 Super Rare catch from the trench.",
		TurnInDialogue = "You went all the way down and came back whole. Whatever the sea takes, it never takes what we remember.",
		PromptVoiceLineId = "VO_Barnaby_Sunny_SunkenSuperRare1_Prompt",
		TurnInVoiceLineId = "VO_Barnaby_Sunny_SunkenSuperRare1_TurnIn",
		ObjectiveLabel = "Super Rare Trench Fish",
		SpeciesId = nil,
		ZoneId = "SunkenReach",
		Rarity = "SuperRare",
		RequireMutated = false,
		RequiredCount = 1,
		RewardCoins = 1100000,
		RewardXp = 700,
		PrereqQuestId = "Sunny_DeepReefDoubleRare2",
	}),
	Harbor_Anchovy3 = table.freeze({
		Id = "Harbor_Anchovy3",
		NpcId = "HarborKeeperMira",
		Title = "Quay Side Welcome",
		Dialogue = "Glad you made the crossing! Bring me 3 fresh Anchovies from the quay—Pip's been eyeing them for bait all morning.",
		TurnInDialogue = "Fresh off the stone wall. Take a breath—Lantern Harbor's a safe moorage for you and Nori both.",
		PromptVoiceLineId = "VO_Mira_Harbor_Anchovy3_Prompt",
		TurnInVoiceLineId = "VO_Mira_Harbor_Anchovy3_TurnIn",
		ObjectiveLabel = "Anchovy",
		SpeciesId = "Anchovy",
		ZoneId = nil,
		Rarity = nil,
		RequireMutated = false,
		RequiredCount = 3,
		RewardCoins = 4250,
		RewardXp = 55,
		PrereqQuestId = nil,
	}),
	Harbor_LanternFish1 = table.freeze({
		Id = "Harbor_LanternFish1",
		NpcId = "HarborKeeperMira",
		Title = "The Harbor Lights",
		Dialogue = "Even after the Long Squall, Lantern Fish still gather under our pier lights at dusk. Bring me 1 Lantern Fish.",
		TurnInDialogue = "See how softly it shines? Old fishers say the Glowtide rises when lights like this find their way home.",
		PromptVoiceLineId = "VO_Mira_Harbor_LanternFish1_Prompt",
		TurnInVoiceLineId = "VO_Mira_Harbor_LanternFish1_TurnIn",
		ObjectiveLabel = "Lantern Fish",
		SpeciesId = "LanternFish",
		ZoneId = nil,
		Rarity = nil,
		RequireMutated = false,
		RequiredCount = 1,
		RewardCoins = 9000,
		RewardXp = 90,
		PrereqQuestId = "Harbor_Anchovy3",
	}),
	Harbor_MutatedHarbor1 = table.freeze({
		Id = "Harbor_MutatedHarbor1",
		NpcId = "HarborKeeperMira",
		Title = "Echo of the Beacon",
		Dialogue = "When the lighthouse sweeps the water at dusk, harbor fish pick up strange light. Bring me 1 Mutated Lantern Harbor catch.",
		TurnInDialogue = "That shimmer belongs on Nori's List—and in my logbook. The beacon's burning a touch steadier tonight.",
		PromptVoiceLineId = "VO_Mira_Harbor_MutatedHarbor1_Prompt",
		TurnInVoiceLineId = "VO_Mira_Harbor_MutatedHarbor1_TurnIn",
		ObjectiveLabel = "Mutated Harbor Fish",
		SpeciesId = nil,
		ZoneId = "LanternHarbor",
		Rarity = nil,
		RequireMutated = true,
		RequiredCount = 1,
		RewardCoins = 15000,
		RewardXp = 130,
		PrereqQuestId = "Harbor_LanternFish1",
	}),
	Harbor_DriftshoreCod3 = table.freeze({
		Id = "Harbor_DriftshoreCod3",
		NpcId = "HarborKeeperMira",
		Title = "Supplies for the Outer Run",
		Dialogue = "Boats heading past the breakwater need steady rations. Sail out to Driftshore and bring me 3 Cod for the quay.",
		TurnInDialogue = "Good weight on all three. Pip's already boasting you're the sharpest Netcaster to tie up here in years.",
		PromptVoiceLineId = "VO_Mira_Harbor_DriftshoreCod3_Prompt",
		TurnInVoiceLineId = "VO_Mira_Harbor_DriftshoreCod3_TurnIn",
		ObjectiveLabel = "Cod",
		SpeciesId = "Cod",
		ZoneId = "Driftshore",
		Rarity = "Unusual",
		RequireMutated = false,
		RequiredCount = 3,
		RewardCoins = 42500,
		RewardXp = 175,
		PrereqQuestId = "Harbor_MutatedHarbor1",
	}),
	Harbor_BluewideFineRare3 = table.freeze({
		Id = "Harbor_BluewideFineRare3",
		NpcId = "HarborKeeperMira",
		Title = "Charting the Outer Lanes",
		Dialogue = "Past the breakwater, the outer channels and buoys are unlit and wild. Bring 3 Fine Bluewide fish so I can update our charts.",
		TurnInDialogue = "Strong currents out there, and still you logged them clean. Those sketches on Nori's plank are helping the whole port.",
		PromptVoiceLineId = "VO_Mira_Harbor_BluewideFineRare3_Prompt",
		TurnInVoiceLineId = "VO_Mira_Harbor_BluewideFineRare3_TurnIn",
		ObjectiveLabel = "Fine Bluewide Fish",
		SpeciesId = nil,
		ZoneId = "Bluewide",
		Rarity = "Fine",
		RequireMutated = false,
		RequiredCount = 3,
		RewardCoins = 90000,
		RewardXp = 230,
		PrereqQuestId = "Harbor_DriftshoreCod3",
	}),
	Harbor_DeepReefMarlin1 = table.freeze({
		Id = "Harbor_DeepReefMarlin1",
		NpcId = "HarborKeeperMira",
		Title = "Through Storm and Reef",
		Dialogue = "Marlin run the deep reef edge when squalls roll in. Rig a Steel or Silver net and bring me 1 Deep Reef Marlin.",
		TurnInDialogue = "What a catch! Even old captains respect a Marlin hauled clean from the reef—the harbor's proud of you.",
		PromptVoiceLineId = "VO_Mira_Harbor_DeepReefMarlin1_Prompt",
		TurnInVoiceLineId = "VO_Mira_Harbor_DeepReefMarlin1_TurnIn",
		ObjectiveLabel = "Marlin",
		SpeciesId = "Marlin",
		ZoneId = "DeepReef",
		Rarity = "DoubleRare",
		RequireMutated = false,
		RequiredCount = 1,
		RewardCoins = 360000,
		RewardXp = 380,
		PrereqQuestId = "Harbor_BluewideFineRare3",
	}),
	Harbor_SunkenMutated1 = table.freeze({
		Id = "Harbor_SunkenMutated1",
		NpcId = "HarborKeeperMira",
		Title = "The Hum in the Deep",
		Dialogue = "Fishers swear they hear a low hum down in Sunken Reach, where the Glowtide thins. Bring me 1 Mutated trench fish.",
		TurnInDialogue = "The Glowtide really is stirring—and thinner than the old logs told. Word says Dredgeport's steel nets are creeping south; keep your knots tight.",
		PromptVoiceLineId = "VO_Mira_Harbor_SunkenMutated1_Prompt",
		TurnInVoiceLineId = "VO_Mira_Harbor_SunkenMutated1_TurnIn",
		ObjectiveLabel = "Mutated Trench Fish",
		SpeciesId = nil,
		ZoneId = "SunkenReach",
		Rarity = nil,
		RequireMutated = true,
		RequiredCount = 1,
		RewardCoins = 1300000,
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

function NpcQuestsConfig.GetNpcRankGreetingVoiceLineId(npcId: string, licenseLevel: number?): string?
	local rank = EconomyConstants.GetLicenseRank(if typeof(licenseLevel) == "number" then licenseLevel else 1)
	local npc = NpcQuestsConfig.GetNpc(npcId)
	if npc and npc.RankGreetingVoiceLineIds then
		local voiceLineId = npc.RankGreetingVoiceLineIds[rank.Title]
		if typeof(voiceLineId) == "string" and #voiceLineId > 0 then
			return voiceLineId
		end
	end
	return nil
end

return table.freeze(NpcQuestsConfig)
