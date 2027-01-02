--!strict
--[[
	Shared read-only Story Episodes configuration for Season 1 ("Nori's List", Eps 1-24).
	Aligned with Story_Bible.md:
	- 18-19 close platonic friendship between the Netcaster ("you"/"Knots") and Nori.
	- Canonical cast & rituals (two taps on the float, "Cast it, Knots!", Nori's List, the Hum, the Glowtide).
	- Every episode carries spoken-friendly dialogue lines with optional VO placeholder IDs (zero audio code).
]]

export type DialogueLine = {
	speaker: string,
	role: string,
	text: string,
	voiceLineId: string?,
}

export type EpisodeTrigger = {
	fishId: string?,
	zoneId: string?,
	altZoneIds: { string }?,
	weather: { string }?,
	timePhase: { string }?,
	castMode: string?,
	minLicenseLevel: number?,
	minFishBookCount: number?,
	ownedNetId: string?,
	anyBoat: boolean?,
	hasShowcaseFish: boolean?,
	minTotalHauls: number?,
	requirePreviousCompleted: boolean?,
	worldEventHook: string?,
}

export type EpisodeSpec = {
	id: string,
	season: number,
	number: number,
	chapter: number,
	chapterTitle: string,
	title: string,
	zoneId: string,
	futureHook: string?,
	triggerSummary: string,
	prereqId: string?,
	trigger: EpisodeTrigger,
	lines: { DialogueLine },
}

export type ChapterSpec = {
	chapter: number,
	title: string,
	zoneLabel: string,
}

export type StoryState = {
	unlockedIds: { string },
	completedIds: { string },
	pendingIds: { string },
	newlyUnlockedId: string?,
	replayEpisodeId: string?,
}

local StoryEpisodesConfig = {}

StoryEpisodesConfig.REMOTES_ROOT = "Remotes"
StoryEpisodesConfig.REMOTES_FOLDER = "Story"
StoryEpisodesConfig.REMOTE_NAMES = table.freeze({
	RequestStorySync = "RequestStorySync",
	StoryStateChanged = "StoryStateChanged",
	CompleteStoryEpisode = "CompleteStoryEpisode",
	ReplayStoryEpisode = "ReplayStoryEpisode",
})

StoryEpisodesConfig.Chapters = table.freeze({
	table.freeze({ chapter = 1, title = "Sunny Island", zoneLabel = "Sunny Island" }),
	table.freeze({ chapter = 2, title = "Lantern Harbor", zoneLabel = "Lantern Harbor" }),
	table.freeze({ chapter = 3, title = "Willowbend River", zoneLabel = "Driftshore • Willowbend" }),
	table.freeze({ chapter = 4, title = "Driftshore", zoneLabel = "Driftshore" }),
	table.freeze({ chapter = 5, title = "Coral Gardens & Kelpwood", zoneLabel = "Driftshore • Gardens & Kelp" }),
	table.freeze({ chapter = 6, title = "Bluewide & Outer Straits", zoneLabel = "Bluewide" }),
	table.freeze({ chapter = 7, title = "Deep Reef & The Glowtide", zoneLabel = "Deep Reef & Sunken Reach" }),
}) :: { ChapterSpec }

local function makeEpisode(spec: EpisodeSpec): EpisodeSpec
	local frozenLines = table.create(#spec.lines)
	for i, line in ipairs(spec.lines) do
		frozenLines[i] = table.freeze({
			speaker = line.speaker,
			role = line.role,
			text = line.text,
			voiceLineId = line.voiceLineId,
		})
	end

	local trig = spec.trigger
	local frozenTrigger = table.freeze({
		fishId = trig.fishId,
		zoneId = trig.zoneId,
		altZoneIds = if trig.altZoneIds then table.freeze(table.clone(trig.altZoneIds)) else nil,
		weather = if trig.weather then table.freeze(table.clone(trig.weather)) else nil,
		timePhase = if trig.timePhase then table.freeze(table.clone(trig.timePhase)) else nil,
		castMode = trig.castMode,
		minLicenseLevel = trig.minLicenseLevel,
		minFishBookCount = trig.minFishBookCount,
		ownedNetId = trig.ownedNetId,
		anyBoat = trig.anyBoat,
		hasShowcaseFish = trig.hasShowcaseFish,
		minTotalHauls = trig.minTotalHauls,
		requirePreviousCompleted = trig.requirePreviousCompleted,
		worldEventHook = trig.worldEventHook,
	})

	return table.freeze({
		id = spec.id,
		season = spec.season,
		number = spec.number,
		chapter = spec.chapter,
		chapterTitle = spec.chapterTitle,
		title = spec.title,
		zoneId = spec.zoneId,
		futureHook = spec.futureHook,
		triggerSummary = spec.triggerSummary,
		prereqId = spec.prereqId,
		trigger = frozenTrigger,
		lines = table.freeze(frozenLines),
	})
end

local EPISODE_LIST: { EpisodeSpec } = {
	-- Chapter 1: Sunny Island
	makeEpisode({
		id = "S1_E01",
		season = 1,
		number = 1,
		chapter = 1,
		chapterTitle = "Sunny Island",
		title = "Driftwood",
		zoneId = "SunnyIsland",
		triggerSummary = "Complete your first haul or catch a Perch at Sunny Island.",
		prereqId = nil,
		trigger = {
			fishId = "Perch",
			minTotalHauls = 1,
		},
		lines = {
			{
				speaker = "Nori",
				role = "Drifter",
				text = "Hey! Put that down—that plank isn't firewood, it's my chart!",
				voiceLineId = "VO_S1_E01_01",
			},
			{
				speaker = "Nori",
				role = "Drifter",
				text = "Okay, fine, your haul pulled it out of the cove faster than I could wade. Nice throw, by the way.",
				voiceLineId = "VO_S1_E01_02",
			},
			{
				speaker = "Barnaby",
				role = "Dock Angler",
				text = "Settle down, you two. That board's covered in fish ink and salt. Looks like half of Horizon.",
				voiceLineId = "VO_S1_E01_03",
			},
			{
				speaker = "Nori",
				role = "Drifter",
				text = "Wait—who tied your twine float like that? Look at that double hitch. You're Knots now, whether you like it or not.",
				voiceLineId = "VO_S1_E01_04",
			},
		},
	}),
	makeEpisode({
		id = "S1_E02",
		season = 1,
		number = 2,
		chapter = 1,
		chapterTitle = "Sunny Island",
		title = "The List",
		zoneId = "SunnyIsland",
		triggerSummary = "Catch a Sunfish or place a fish in your Showcase.",
		prereqId = "S1_E01",
		trigger = {
			fishId = "Sunfish",
			hasShowcaseFish = true,
		},
		lines = {
			{
				speaker = "Nori",
				role = "Drifter",
				text = "Look at this sketchbook. Every blank page lines up with a fish on my plank—right down to the Glowtide at the end.",
				voiceLineId = "VO_S1_E02_01",
			},
			{
				speaker = "Nori",
				role = "Drifter",
				text = "Whoa, hold on—did you put that shiny Sunfish in your dock showcase before I even got to name it?",
				voiceLineId = "VO_S1_E02_02",
			},
			{
				speaker = "Barnaby",
				role = "Dock Angler",
				text = "A clean pool keeps fish healthy and brings coin to the pier. You've got an eye for good water, kid.",
				voiceLineId = "VO_S1_E02_03",
			},
			{
				speaker = "Nori",
				role = "Drifter",
				text = "Fine, you keep the showcase, I keep the sketches. Let's fill this list together, Knots.",
				voiceLineId = "VO_S1_E02_04",
			},
		},
	}),
	makeEpisode({
		id = "S1_E03",
		season = 1,
		number = 3,
		chapter = 1,
		chapterTitle = "Sunny Island",
		title = "Not Past the Pier",
		zoneId = "SunnyIsland",
		triggerSummary = "Catch a Bass or buy the Rope Net at Sunny Island.",
		prereqId = "S1_E02",
		trigger = {
			fishId = "Bass",
			ownedNetId = "Rope",
		},
		lines = {
			{
				speaker = "Nori",
				role = "Drifter",
				text = "See that swell past the jetty? Lantern Harbor's right across the channel. Come on, my dinghy Patchwork can carry two.",
				voiceLineId = "VO_S1_E03_01",
			},
			{
				speaker = "Barnaby",
				role = "Dock Angler",
				text = "Leave him be, Nori. A fisher only steps past the pier when his own hands trust the rope.",
				voiceLineId = "VO_S1_E03_02",
			},
			{
				speaker = "Nori",
				role = "Drifter",
				text = "Yeah, okay... sorry. I forget not everyone jumps straight off the dock. Tie a steadier knot on that Rope Net and take your time.",
				voiceLineId = "VO_S1_E03_03",
			},
			{
				speaker = "Nori",
				role = "Drifter",
				text = "When you're ready for deeper water, tap the float twice for me. That means we cast.",
				voiceLineId = "VO_S1_E03_04",
			},
		},
	}),

	-- Chapter 2: Lantern Harbor
	makeEpisode({
		id = "S1_E04",
		season = 1,
		number = 4,
		chapter = 2,
		chapterTitle = "Lantern Harbor",
		title = "The Boat",
		zoneId = "LanternHarbor",
		triggerSummary = "Buy a boat, catch a Mackerel, or haul at Lantern Harbor.",
		prereqId = "S1_E03",
		trigger = {
			fishId = "Mackerel",
			anyBoat = true,
			zoneId = "LanternHarbor",
		},
		lines = {
			{
				speaker = "Nori",
				role = "Drifter",
				text = "Now that's a proper hull! Keep your bow into the wake, Knots—I'll watch the shoals while you steer.",
				voiceLineId = "VO_S1_E04_01",
			},
			{
				speaker = "Pip",
				role = "Harbor Bait Kid",
				text = "Whoa! Are you two actually heading past the harbor buoys? Wait—dropped a bucket! Hold on, wait up!",
				voiceLineId = "VO_S1_E04_02",
			},
			{
				speaker = "Nori",
				role = "Drifter",
				text = "Careful, Pip, you almost dumped your whole bait crate into the slip. Need a hand?",
				voiceLineId = "VO_S1_E04_03",
			},
			{
				speaker = "Pip",
				role = "Harbor Bait Kid",
				text = "One day I'm gonna cast a net half as clean as yours, Knots. Keep some mackerel out there for me!",
				voiceLineId = "VO_S1_E04_04",
			},
		},
	}),
	makeEpisode({
		id = "S1_E05",
		season = 1,
		number = 5,
		chapter = 2,
		chapterTitle = "Lantern Harbor",
		title = "Harbor Lights",
		zoneId = "LanternHarbor",
		triggerSummary = "Catch a Lantern Fish or haul at Lantern Harbor during Dusk or Night.",
		prereqId = "S1_E04",
		trigger = {
			fishId = "LanternFish",
			zoneId = "LanternHarbor",
			timePhase = { "Dusk", "Night" },
		},
		lines = {
			{
				speaker = "Mira",
				role = "Harbor Keeper",
				text = "Watch the pier lamps reflect on the tide tonight. Old sailors say that's when the Glowtide wakes beneath the shelf.",
				voiceLineId = "VO_S1_E05_01",
			},
			{
				speaker = "Nori",
				role = "Drifter",
				text = "Wait—did you see that glow flash in your haul? That's not just a Lantern Fish, Mira. Tell him the legend's real.",
				voiceLineId = "VO_S1_E05_02",
			},
			{
				speaker = "Mira",
				role = "Harbor Keeper",
				text = "Real enough to guide a lost boat home once, they say. Though the rising schools haven't been seen near the piers in years.",
				voiceLineId = "VO_S1_E05_03",
			},
			{
				speaker = "Nori",
				role = "Drifter",
				text = "Then we're going farther out than the piers. Tap the float twice next cast—cast it, Knots!",
				voiceLineId = "VO_S1_E05_04",
			},
		},
	}),

	-- Chapter 3: Willowbend River (sub-zone anchored in Driftshore until M6 sub-zones)
	makeEpisode({
		id = "S1_E06",
		season = 1,
		number = 6,
		chapter = 3,
		chapterTitle = "Willowbend River",
		title = "Slow Water",
		zoneId = "Driftshore",
		futureHook = "M6_SubZone",
		triggerSummary = "Catch a Whitefish or reach Fishing License Level 6.",
		prereqId = "S1_E05",
		trigger = {
			fishId = "Whitefish",
			minLicenseLevel = 6,
		},
		lines = {
			{
				speaker = "Hollis",
				role = "Ferry Keeper",
				text = "Easy on the oar, young lady. You haul in willow eddies by listening to the current, not racing it.",
				voiceLineId = "VO_S1_E06_01",
			},
			{
				speaker = "Nori",
				role = "Drifter",
				text = "Ugh, sitting still for ten whole minutes is harder than docking in a gale. Look—Knots hasn't even blinked.",
				voiceLineId = "VO_S1_E06_02",
			},
			{
				speaker = "Hollis",
				role = "Ferry Keeper",
				text = "Watch how he lets the twine settle before he pulls. Nets let the small things through and keep what matters.",
				voiceLineId = "VO_S1_E06_03",
			},
			{
				speaker = "Nori",
				role = "Drifter",
				text = "Huh. Okay, fine... a clean Whitefish in calm water beats chasing shadows empty-handed. I'll try waiting.",
				voiceLineId = "VO_S1_E06_04",
			},
		},
	}),
	makeEpisode({
		id = "S1_E07",
		season = 1,
		number = 7,
		chapter = 3,
		chapterTitle = "Willowbend River",
		title = "Rain Day",
		zoneId = "Driftshore",
		futureHook = "M6_SubZone",
		triggerSummary = "Catch a Crappie or haul in Driftshore during Sunshower, Rain, or a Squall.",
		prereqId = "S1_E06",
		trigger = {
			fishId = "Crappie",
			zoneId = "Driftshore",
			weather = { "LightRain", "Rain", "Squall" },
		},
		lines = {
			{
				speaker = "Nori",
				role = "Drifter",
				text = "Whoa—that thunder cracked right overhead. Don't mind me, I just... hate when the sky goes flat gray like this.",
				voiceLineId = "VO_S1_E07_01",
			},
			{
				speaker = "Hollis",
				role = "Ferry Keeper",
				text = "Tie up under the awning till it passes, you two. Nobody loses a boat on my bend.",
				voiceLineId = "VO_S1_E07_02",
			},
			{
				speaker = "Nori",
				role = "Drifter",
				text = "...Thanks for staying under the tarp instead of calling it quits, Knots. Most folks just pack up and leave.",
				voiceLineId = "VO_S1_E07_03",
			},
			{
				speaker = "Nori",
				role = "Drifter",
				text = "Here—I saved half a sleeve of dried crackers. Don't look at me like that, fish smell stays off if you wrap 'em.",
				voiceLineId = "VO_S1_E07_04",
			},
		},
	}),

	-- Chapter 4: Driftshore
	makeEpisode({
		id = "S1_E08",
		season = 1,
		number = 8,
		chapter = 4,
		chapterTitle = "Driftshore",
		title = "Open Water",
		zoneId = "Driftshore",
		triggerSummary = "Catch a Sole or complete a haul in Driftshore.",
		prereqId = "S1_E07",
		trigger = {
			fishId = "Sole",
			zoneId = "Driftshore",
		},
		lines = {
			{
				speaker = "Wren",
				role = "Driftshore Lookout",
				text = "Once you clear the outer sandbar, the island shrinks behind the haze fast. Keep your bearings on the buoy line.",
				voiceLineId = "VO_S1_E08_01",
			},
			{
				speaker = "Nori",
				role = "Drifter",
				text = "Hey, Knots—easy, breathe. Your hands are shaking on the tiller. Look at my compass, not the empty horizon.",
				voiceLineId = "VO_S1_E08_02",
			},
			{
				speaker = "Nori",
				role = "Drifter",
				text = "I've got the sail trim, and the raft back there still has lights burning. We don't have to cross the ocean today.",
				voiceLineId = "VO_S1_E08_03",
			},
			{
				speaker = "Wren",
				role = "Driftshore Lookout",
				text = "Good crew work, you two. Steady the stern and drop your mesh—the Sole run thick along the sandbar.",
				voiceLineId = "VO_S1_E08_04",
			},
		},
	}),
	makeEpisode({
		id = "S1_E09",
		season = 1,
		number = 9,
		chapter = 4,
		chapterTitle = "Driftshore",
		title = "The One That Got Away",
		zoneId = "Driftshore",
		triggerSummary = "Catch a Pike or complete a Challenge cast in Driftshore.",
		prereqId = "S1_E08",
		trigger = {
			fishId = "Pike",
			zoneId = "Driftshore",
			castMode = "Challenge",
		},
		lines = {
			{
				speaker = "Nori",
				role = "Drifter",
				text = "Did you see the size of that shadow?! Hit the Challenge timing, Knots—pull right when the float dips!",
				voiceLineId = "VO_S1_E09_01",
			},
			{
				speaker = "Nori",
				role = "Drifter",
				text = "Whoa—he shredded two whole loops out of the rim! Haha, okay, a Pike that fast deserves its own arrow in the sketchbook.",
				voiceLineId = "VO_S1_E09_02",
			},
			{
				speaker = "Wren",
				role = "Driftshore Lookout",
				text = "That river-mouth Pike fights twice as hard as harbor fish. Mend the corner knot before he comes back for seconds.",
				voiceLineId = "VO_S1_E09_03",
			},
			{
				speaker = "Nori",
				role = "Drifter",
				text = "Here, let me tie one of my reef knots next to yours. Stronger net, cleaner haul next cast.",
				voiceLineId = "VO_S1_E09_04",
			},
		},
	}),

	-- Chapter 5: Coral Gardens & Kelpwood
	makeEpisode({
		id = "S1_E10",
		season = 1,
		number = 10,
		chapter = 5,
		chapterTitle = "Coral Gardens & Kelpwood",
		title = "Color",
		zoneId = "Driftshore",
		futureHook = "M6_SubZone",
		triggerSummary = "Catch a Clownfish in Driftshore waters.",
		prereqId = "S1_E09",
		trigger = {
			fishId = "Clownfish",
		},
		lines = {
			{
				speaker = "Juno",
				role = "Reef Diver",
				text = "Haha, look at your friend dancing on the gunwale! Did nobody warn her Clownfish splash right back?",
				voiceLineId = "VO_S1_E10_01",
			},
			{
				speaker = "Nori",
				role = "Drifter",
				text = "Look at those coral heads down through clear water, Knots! Every color on that reef belongs in ink!",
				voiceLineId = "VO_S1_E10_02",
			},
			{
				speaker = "Juno",
				role = "Reef Diver",
				text = "If you two keep pulling hauls this clean, save me a berth later—I'm tired of diving solo!",
				voiceLineId = "VO_S1_E10_03",
			},
			{
				speaker = "Nori",
				role = "Drifter",
				text = "Deal! Best day we've had since Sunny Island, hands down.",
				voiceLineId = "VO_S1_E10_04",
			},
		},
	}),
	makeEpisode({
		id = "S1_E11",
		season = 1,
		number = 11,
		chapter = 5,
		chapterTitle = "Coral Gardens & Kelpwood",
		title = "Nori's Corner",
		zoneId = "Driftshore",
		futureHook = "M6_SubZone",
		triggerSummary = "Catch an Angelfish or discover 20 species in Nori's List.",
		prereqId = "S1_E10",
		trigger = {
			fishId = "Angelfish",
			minFishBookCount = 20,
		},
		lines = {
			{
				speaker = "Nori",
				role = "Drifter",
				text = "Wait—when did you hang up my charcoal sketches and that chipped sea-glass bottle by your home dock?",
				voiceLineId = "VO_S1_E11_01",
			},
			{
				speaker = "Barnaby",
				role = "Dock Angler",
				text = "Left a whole corner of the pilings clear for her gear, too. Keeps a drifting boat from feeling temporary.",
				voiceLineId = "VO_S1_E11_02",
			},
			{
				speaker = "Nori",
				role = "Drifter",
				text = "...I never stay in one harbor long enough to leave things behind. That's dumb—why am I blinking like that?",
				voiceLineId = "VO_S1_E11_03",
			},
			{
				speaker = "Nori",
				role = "Drifter",
				text = "Okay, fine. Hang this Angelfish fin rubbing right in the middle of Nori's Corner. We're making space.",
				voiceLineId = "VO_S1_E11_04",
			},
		},
	}),
	makeEpisode({
		id = "S1_E12",
		season = 1,
		number = 12,
		chapter = 5,
		chapterTitle = "Coral Gardens & Kelpwood",
		title = "Lost in Green",
		zoneId = "Driftshore",
		futureHook = "M6_SubZone",
		triggerSummary = "Catch a Kelp Eel in Driftshore or Bluewide.",
		prereqId = "S1_E11",
		trigger = {
			fishId = "KelpEel",
		},
		lines = {
			{
				speaker = "Tam",
				role = "Kelp Forager",
				text = "Easy, lad—her skiff slipped into the green canopy right behind that Kelp Eel line. Follow the parted fronds!",
				voiceLineId = "VO_S1_E12_01",
			},
			{
				speaker = "Nori",
				role = "Drifter",
				text = "Knots! Over here—my oar wedged under a kelp root! Man, the canopy snapped shut right over my head!",
				voiceLineId = "VO_S1_E12_02",
			},
			{
				speaker = "Tam",
				role = "Kelp Forager",
				text = "That's why nobody chases an eel into deep kelp without a spotter. Good thing your partner came right in after you.",
				voiceLineId = "VO_S1_E12_03",
			},
			{
				speaker = "Nori",
				role = "Drifter",
				text = "...Okay, okay, you're right—no more vanishing out of earshot. Thanks for coming through the weeds for me.",
				voiceLineId = "VO_S1_E12_04",
			},
		},
	}),

	-- Chapter 6: Bluewide & Outer Straits
	makeEpisode({
		id = "S1_E13",
		season = 1,
		number = 13,
		chapter = 6,
		chapterTitle = "Bluewide & Outer Straits",
		title = "The Big Blue",
		zoneId = "Bluewide",
		triggerSummary = "Catch a Tuna in Bluewide.",
		prereqId = "S1_E12",
		trigger = {
			fishId = "Tuna",
		},
		lines = {
			{
				speaker = "Ash",
				role = "Bluewide Trader",
				text = "No coastline in sight out here, kids—just deep indigo shelf and fast Tuna schools running north.",
				voiceLineId = "VO_S1_E13_01",
			},
			{
				speaker = "Nori",
				role = "Drifter",
				text = "Wait a second—you just lined up the drift angle and called the cast before I even opened my plank!",
				voiceLineId = "VO_S1_E13_02",
			},
			{
				speaker = "Ash",
				role = "Bluewide Trader",
				text = "Looks like your quiet steersman found his sea legs. That Tuna haul didn't wobble an inch.",
				voiceLineId = "VO_S1_E13_03",
			},
			{
				speaker = "Nori",
				role = "Drifter",
				text = "Look at you taking the lead, Knots. Lead the way—I've got the ink ready.",
				voiceLineId = "VO_S1_E13_04",
			},
		},
	}),
	makeEpisode({
		id = "S1_E14",
		season = 1,
		number = 14,
		chapter = 6,
		chapterTitle = "Bluewide & Outer Straits",
		title = "Moonlit",
		zoneId = "Bluewide",
		futureHook = "M6_SubZone",
		triggerSummary = "Catch a Moon Carp or haul in Bluewide at Night (License Lv. 15+).",
		prereqId = "S1_E13",
		trigger = {
			fishId = "MoonCarp",
			zoneId = "Bluewide",
			timePhase = { "Night" },
			minLicenseLevel = 15,
		},
		lines = {
			{
				speaker = "Luma",
				role = "Stargazer",
				text = "Moonwake Bay mirrors the sky dead-flat tonight. Look down past the Moon Carp—that faint shimmer under the keel.",
				voiceLineId = "VO_S1_E14_01",
			},
			{
				speaker = "Nori",
				role = "Drifter",
				text = "Five years ago, during the Long Squall... our stilt village broke apart. A school of light just like that led my dinghy ashore.",
				voiceLineId = "VO_S1_E14_02",
			},
			{
				speaker = "Nori",
				role = "Drifter",
				text = "Wait—your twine net's odd knot. That crooked fisherman's bend... my grandmother taught that exact knot at our old village!",
				voiceLineId = "VO_S1_E14_03",
			},
			{
				speaker = "Nori",
				role = "Drifter",
				text = "Both of us came out of that same storm, Knots. No wonder you held onto a torn net and I held onto a plank.",
				voiceLineId = "VO_S1_E14_04",
			},
		},
	}),
	makeEpisode({
		id = "S1_E15",
		season = 1,
		number = 15,
		chapter = 6,
		chapterTitle = "Bluewide & Outer Straits",
		title = "Cold Shoulder",
		zoneId = "Bluewide",
		futureHook = "M6_SubZone",
		triggerSummary = "Catch an Arctic Char in Bluewide.",
		prereqId = "S1_E14",
		trigger = {
			fishId = "ArcticChar",
		},
		lines = {
			{
				speaker = "Brisk",
				role = "Ice Fisher",
				text = "Whoa there—drift ice closes faster than pride around Icebreak Strait. Listen to your partner when he says veer port.",
				voiceLineId = "VO_S1_E15_01",
			},
			{
				speaker = "Nori",
				role = "Drifter",
				text = "I'm not waiting on another tide, Knots! If the Glowtide's thinning near the Deep Reef, playing safe just leaves us behind!",
				voiceLineId = "VO_S1_E15_02",
			},
			{
				speaker = "Nori",
				role = "Drifter",
				text = "...Fine! Wrap your own rope around the cleat then. If you only care about staying safe, maybe I'll scout ahead alone!",
				voiceLineId = "VO_S1_E15_03",
			},
			{
				speaker = "Brisk",
				role = "Ice Fisher",
				text = "Give the cold wind an hour to settle, lad. She rushes because she's scared of losing what's left—and you hold fast for the same reason.",
				voiceLineId = "VO_S1_E15_04",
			},
		},
	}),
	makeEpisode({
		id = "S1_E16",
		season = 1,
		number = 16,
		chapter = 6,
		chapterTitle = "Bluewide & Outer Straits",
		title = "Thaw",
		zoneId = "Bluewide",
		futureHook = "M6_SubZone",
		triggerSummary = "Catch a Sturgeon in Bluewide.",
		prereqId = "S1_E15",
		trigger = {
			fishId = "Sturgeon",
		},
		lines = {
			{
				speaker = "Nori",
				role = "Drifter",
				text = "...Hey. I brought hot cider from Brisk's kettle. Look, you're right about the ice floes—I shouldn't have snapped at you.",
				voiceLineId = "VO_S1_E16_01",
			},
			{
				speaker = "Brisk",
				role = "Ice Fisher",
				text = "That big Sturgeon took both of you hauling the stern line together. Neither caution nor nerve lands a prize solo.",
				voiceLineId = "VO_S1_E16_02",
			},
			{
				speaker = "Nori",
				role = "Drifter",
				text = "Deal: I won't outrun your compass, and you won't let fear turn us back before we reach the Glowtide.",
				voiceLineId = "VO_S1_E16_03",
			},
			{
				speaker = "Nori",
				role = "Drifter",
				text = "Promise stays intact, Knots. Tap the float twice whenever you're set for Deep Reef.",
				voiceLineId = "VO_S1_E16_04",
			},
		},
	}),

	-- Chapter 7: Deep Reef & The Glowtide
	makeEpisode({
		id = "S1_E17",
		season = 1,
		number = 17,
		chapter = 7,
		chapterTitle = "Deep Reef & The Glowtide",
		title = "Braving the Storm",
		zoneId = "DeepReef",
		futureHook = "M6_SubZone",
		triggerSummary = "Catch a Marlin or haul in Deep Reef during a Squall.",
		prereqId = "S1_E16",
		trigger = {
			fishId = "Marlin",
			zoneId = "DeepReef",
			weather = { "Squall" },
		},
		lines = {
			{
				speaker = "Captain Ro",
				role = "Storm Captain",
				text = "Reef the canvas and lash the net locker! This squall's rolling straight across Deep Reef!",
				voiceLineId = "VO_S1_E17_01",
			},
			{
				speaker = "Nori",
				role = "Drifter",
				text = "My knees are rattling from that thunder, Knots, but look—a Marlin just breached right off your bow!",
				voiceLineId = "VO_S1_E17_02",
			},
			{
				speaker = "Nori",
				role = "Drifter",
				text = "You hold the rudder steady and I'll brace the haul line! Neither of us is letting a storm turn us back now!",
				voiceLineId = "VO_S1_E17_03",
			},
			{
				speaker = "Captain Ro",
				role = "Storm Captain",
				text = "Ha! That's proper Netcaster grit! Both of you just earned your storm stripes!",
				voiceLineId = "VO_S1_E17_04",
			},
		},
	}),
	makeEpisode({
		id = "S1_E18",
		season = 1,
		number = 18,
		chapter = 7,
		chapterTitle = "Deep Reef & The Glowtide",
		title = "Captain Nori",
		zoneId = "DeepReef",
		futureHook = "M6_SubZone",
		triggerSummary = "Catch a Storm Eel in Deep Reef.",
		prereqId = "S1_E17",
		trigger = {
			fishId = "StormEel",
		},
		lines = {
			{
				speaker = "Captain Ro",
				role = "Storm Captain",
				text = "Alright, Nori—calm between swells! Take my wheel for ten minutes while Knots nets that Storm Eel run!",
				voiceLineId = "VO_S1_E18_01",
			},
			{
				speaker = "Nori",
				role = "Drifter",
				text = "Wait, seriously?! Permission to yell 'Hard to starboard!' even when we're going straight?!",
				voiceLineId = "VO_S1_E18_02",
			},
			{
				speaker = "Captain Ro",
				role = "Storm Captain",
				text = "Hahaha! Keep your hand off the bell unless you're buying dinner for the whole dock!",
				voiceLineId = "VO_S1_E18_03",
			},
			{
				speaker = "Nori",
				role = "Drifter",
				text = "Best shift at sea ever! Look at that eel glowing in the mesh—Captain Nori approves!",
				voiceLineId = "VO_S1_E18_04",
			},
		},
	}),
	makeEpisode({
		id = "S1_E19",
		season = 1,
		number = 19,
		chapter = 7,
		chapterTitle = "Deep Reef & The Glowtide",
		title = "The Old Cove",
		zoneId = "DeepReef",
		futureHook = "M6_SubZone",
		triggerSummary = "Catch a Pearl Shark in Deep Reef.",
		prereqId = "S1_E18",
		trigger = {
			fishId = "PearlShark",
		},
		lines = {
			{
				speaker = "Sable",
				role = "Pearl Deep Hermit",
				text = "Lower your voices past the coral arch, kids. That half-buried hull on the shelf belongs to the Long Squall.",
				voiceLineId = "VO_S1_E19_01",
			},
			{
				speaker = "Nori",
				role = "Drifter",
				text = "...That blue trim on the prow. That's my parents' boat. I didn't think the cove kept anything whole.",
				voiceLineId = "VO_S1_E19_02",
			},
			{
				speaker = "Sable",
				role = "Pearl Deep Hermit",
				text = "The sea rests softly here. No waves break down below the reef—just pearl shells and quiet tide.",
				voiceLineId = "VO_S1_E19_03",
			},
			{
				speaker = "Nori",
				role = "Drifter",
				text = "Let me tie my shell charm to the rail before we go. Thanks for standing beside me quietly, Knots.",
				voiceLineId = "VO_S1_E19_04",
			},
		},
	}),
	makeEpisode({
		id = "S1_E20",
		season = 1,
		number = 20,
		chapter = 7,
		chapterTitle = "Deep Reef & The Glowtide",
		title = "Sable's Night",
		zoneId = "DeepReef",
		futureHook = "M6_SubZone",
		triggerSummary = "Catch a Giant Grouper or haul in Deep Reef at Night.",
		prereqId = "S1_E19",
		trigger = {
			fishId = "GiantGrouper",
			zoneId = "DeepReef",
			timePhase = { "Night" },
		},
		lines = {
			{
				speaker = "Sable",
				role = "Pearl Deep Hermit",
				text = "Look at her—sound asleep leaning against the net barrel with charcoal still on her thumb.",
				voiceLineId = "VO_S1_E20_01",
			},
			{
				speaker = "Sable",
				role = "Pearl Deep Hermit",
				text = "She stopped running tonight, kid. Takes a steady friend to make open water feel safe enough for sleep.",
				voiceLineId = "VO_S1_E20_02",
			},
			{
				speaker = "Nori",
				role = "Drifter",
				text = "Mmph... did we land that Giant Grouper or am I dreaming about stars again...?",
				voiceLineId = "VO_S1_E20_03",
			},
			{
				speaker = "Sable",
				role = "Pearl Deep Hermit",
				text = "Rest easy till dawn, both of you. Beyond Deep Reef lies Sunken Reach—and whatever wakes beneath the trench.",
				voiceLineId = "VO_S1_E20_04",
			},
		},
	}),
	makeEpisode({
		id = "S1_E21",
		season = 1,
		number = 21,
		chapter = 7,
		chapterTitle = "Deep Reef & The Glowtide",
		title = "Welcome Back",
		zoneId = "LanternHarbor",
		triggerSummary = "Return to Sunny Island or Lantern Harbor for a haul (or discover 45 species).",
		prereqId = "S1_E20",
		trigger = {
			fishId = "Sardine",
			altZoneIds = { "LanternHarbor", "SunnyIsland" },
			minFishBookCount = 45,
		},
		lines = {
			{
				speaker = "Pip",
				role = "Harbor Bait Kid",
				text = "Hey! Mira, Barnaby—they're back from the outer waters! Look at all the stamps on their hull!",
				voiceLineId = "VO_S1_E21_01",
			},
			{
				speaker = "Mira",
				role = "Harbor Keeper",
				text = "Saved a whole platter of grilled sardines and fresh twine for you two. Feels brighter down on the pier already.",
				voiceLineId = "VO_S1_E21_02",
			},
			{
				speaker = "Barnaby",
				role = "Dock Angler",
				text = "Didn't I say Nori's Corner wouldn't stay empty? You brought half the sea back with you, kid.",
				voiceLineId = "VO_S1_E21_03",
			},
			{
				speaker = "Nori",
				role = "Drifter",
				text = "Whoa... wait—nobody ever threw me a welcome back before. Hey, Knots? Let's come home here after Sunken Reach.",
				voiceLineId = "VO_S1_E21_04",
			},
		},
	}),
	makeEpisode({
		id = "S1_E22",
		season = 1,
		number = 22,
		chapter = 7,
		chapterTitle = "Deep Reef & The Glowtide",
		title = "The Hum",
		zoneId = "SunkenReach",
		futureHook = "M4_Glowtide",
		triggerSummary = "Catch a Mola Mola or haul in Sunken Reach at Night.",
		prereqId = "S1_E21",
		trigger = {
			fishId = "MolaMola",
			zoneId = "SunkenReach",
			timePhase = { "Night" },
			worldEventHook = "GlowtideStart",
		},
		lines = {
			{
				speaker = "Nori",
				role = "Drifter",
				text = "Shh—cut the engine for a second, Knots. Do you feel that low hum vibrating right through the wooden hull?",
				voiceLineId = "VO_S1_E22_01",
			},
			{
				speaker = "Luma",
				role = "Stargazer",
				text = "Listen over the trench edge! Every star reflection is bending toward Sunken Reach—something vast is rising.",
				voiceLineId = "VO_S1_E22_02",
			},
			{
				speaker = "Nori",
				role = "Drifter",
				text = "Even that giant Mola Mola is turning toward the light below. That's the exact hum from five years ago!",
				voiceLineId = "VO_S1_E22_03",
			},
			{
				speaker = "Nori",
				role = "Drifter",
				text = "Last blank page in Nori's List, Knots. Right past the wrecks—let's go see the Glow.",
				voiceLineId = "VO_S1_E22_04",
			},
		},
	}),
	makeEpisode({
		id = "S1_E23",
		season = 1,
		number = 23,
		chapter = 7,
		chapterTitle = "Deep Reef & The Glowtide",
		title = "The Glowtide",
		zoneId = "SunkenReach",
		futureHook = "M4_Glowtide",
		triggerSummary = "Catch a Coelacanth in Sunken Reach.",
		prereqId = "S1_E22",
		trigger = {
			fishId = "Coelacanth",
			worldEventHook = "GlowtideClimax",
		},
		lines = {
			{
				speaker = "Nori",
				role = "Drifter",
				text = "Look down, Knots—look at the water! Silver-gold, blue, ribbon after ribbon rising out of the trench!",
				voiceLineId = "VO_S1_E23_01",
			},
			{
				speaker = "Nori",
				role = "Drifter",
				text = "A Coelacanth right beside the school—that's the final page! We filled every single drawing on the plank!",
				voiceLineId = "VO_S1_E23_02",
			},
			{
				speaker = "Nori",
				role = "Drifter",
				text = "I told you it wasn't just an old harbor story! Wait—why am I laughing and crying at the same time?!",
				voiceLineId = "VO_S1_E23_03",
			},
			{
				speaker = "Nori",
				role = "Drifter",
				text = "We kept the promise, Knots. From Sunny Island to the Glowtide—every knot held.",
				voiceLineId = "VO_S1_E23_04",
			},
		},
	}),
	makeEpisode({
		id = "S1_E24",
		season = 1,
		number = 24,
		chapter = 7,
		chapterTitle = "Deep Reef & The Glowtide",
		title = "Torn Net",
		zoneId = "SunkenReach",
		futureHook = "M4_Glowtide",
		triggerSummary = "Complete Episode 23 (The Glowtide) to witness the Season 1 finale.",
		prereqId = "S1_E23",
		trigger = {
			requirePreviousCompleted = true,
			worldEventHook = "GlowtideAftermath",
		},
		lines = {
			{
				speaker = "Nori",
				role = "Drifter",
				text = "...Wait. Stop cheering for a second, Knots. Look closer at the Glowtide below the bow.",
				voiceLineId = "VO_S1_E24_01",
			},
			{
				speaker = "Nori",
				role = "Drifter",
				text = "It's... thinner than five years ago. Not even half the schools that lifted Patchwork ashore back then.",
				voiceLineId = "VO_S1_E24_02",
			},
			{
				speaker = "Captain Ro",
				role = "Storm Captain",
				text = "Haul that scrap snagged on the rudder—wait. Heavy machine-spun steel mesh, stamped with Dredgeport's iron mark.",
				voiceLineId = "VO_S1_E24_03",
			},
			{
				speaker = "Nori",
				role = "Drifter",
				text = "Someone's netting the Glowtide out at the Far Reaches. Looks like our list just grew fresh blank pages, Knots.",
				voiceLineId = "VO_S1_E24_04",
			},
		},
	}),
}

local order: { string } = table.create(#EPISODE_LIST)
local byId: { [string]: EpisodeSpec } = {}
local byNumber: { [number]: EpisodeSpec } = {}

for i, ep in ipairs(EPISODE_LIST) do
	order[i] = ep.id
	byId[ep.id] = ep
	byNumber[ep.number] = ep
end

StoryEpisodesConfig.Order = table.freeze(order)
StoryEpisodesConfig.ById = table.freeze(byId)
StoryEpisodesConfig.ByNumber = table.freeze(byNumber)

function StoryEpisodesConfig.Get(episodeId: string): EpisodeSpec?
	return StoryEpisodesConfig.ById[episodeId]
end

function StoryEpisodesConfig.GetByNumber(num: number): EpisodeSpec?
	return StoryEpisodesConfig.ByNumber[num]
end

return table.freeze(StoryEpisodesConfig)
