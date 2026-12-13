-- Battleground arena (W-016, W-020, W-057; plan in ARENA_PLAN.md). The map itself is built in Studio by
-- Tools/Arena (Workspace.Arena); these values tell the game where it is and how it looks.

return {
	-- centre of the arena, Meadow floor top (must match Tools/Arena/src/Lib.luau ORIGIN)
	Origin = Vector3.new(0, 40, -800),

	-- where a player lands when sent to the arena (relative to Origin); the generator also puts an
	-- "ArrivalPoint" part here, which wins if it exists
	ArrivalOffset = Vector3.new(0, 4, 112), -- the arrival shrine at the south edge (world Z = Origin.Z + 112)

	-- the daytime look is used while your character is inside this box around Origin (studs)
	Bounds = { Min = Vector3.new(-240, -130, -240), Max = Vector3.new(240, 180, 240) },

	-- bright daytime (owner choice, W-057). Applied on your own screen only, like the hub's dusk look.
	Lighting = {
		ClockTime = 13.6,
		Brightness = 2.4, -- PLACEHOLDER
		Ambient = Color3.fromRGB(96, 100, 116), -- PLACEHOLDER
		OutdoorAmbient = Color3.fromRGB(140, 146, 162), -- PLACEHOLDER
		ColorShift_Top = Color3.fromRGB(255, 244, 226),
		ColorShift_Bottom = Color3.fromRGB(150, 160, 190),
		EnvironmentDiffuseScale = 1,
		EnvironmentSpecularScale = 0.5,
		ExposureCompensation = 0.15, -- PLACEHOLDER
		Atmosphere = {
			Density = 0.26,
			Offset = 0.15,
			Color = Color3.fromRGB(205, 225, 255),
			Decay = Color3.fromRGB(120, 160, 205),
			Glare = 0,
			Haze = 0.6,
		},
		Bloom = { Intensity = 0.45, Size = 24, Threshold = 1.5 },
		ColorCorrection = {
			Brightness = 0.02,
			Contrast = 0.08,
			Saturation = 0.15,
			TintColor = Color3.fromRGB(255, 255, 255),
		},
	},

	-- Breaking (ARENA_PLAN.md §4, Phase 2). Props and stair steps break inside each spell's own effect area
	-- (the radius / wall box / line the server already sends with the effect), so small hits break small things.
	Break = {
		-- a hit's power comes from the size of its area: radius below Small -> 1, below Big -> 2, else 3.
		-- A piece breaks if power >= its Toughness (1 bushes, bamboo, steps; 2 trees, rocks; 3 giant trees,
		-- pillars, the sacred rock)
		SmallRadius = 3, -- PLACEHOLDER
		BigRadius = 8, -- PLACEHOLDER
		-- area used when an effect only gives a point (bolt / punch / zap impact) and the spell has no radius
		PointRadius = 2.5, -- PLACEHOLDER
		-- area round a line effect (dash trail, laser) when it gives no width
		LineRadius = 2, -- PLACEHOLDER
		-- broken pieces grow back after this long (owner: 10-20 s); waits while a body stands in the spot
		RespawnMin = 10,
		RespawnMax = 20,
		RetryEvery = 1, -- s, when the spot is occupied
		-- effect kinds that are warnings, charging or casting, not impacts: never break anything
		IgnoreKinds = {
			"CastCharge",
			"CastCancel",
			"SlamCharge",
			"ZapCharge",
			"Status",
			"BodyHit",
			"Deflected",
			"DownShieldHit",
		},
		-- a body flung sideways at least this fast (studs/s) breaks what it crashes into (owner: pushed into a
		-- tree or stone, it breaks); faster = stronger. Walking is 16, so only knockback / ragdoll / dashes count
		BodySpeed1 = 34, -- PLACEHOLDER: breaks Toughness 1 (bushes, bamboo, steps)
		BodySpeed2 = 50, -- PLACEHOLDER: Toughness 2 (trees, rocks)
		BodySpeed3 = 75, -- PLACEHOLDER: Toughness 3 (giant trees, pillars)
		BodyRadius = 3, -- studs round the flying body
		-- client smash: the piece cracks into fragments that fill its shape, then they burst away from the hit
		FragmentsPerBreak = 48, -- fragments one broken piece is shared out into (by part size; each part gets 1+)
		MaxFragmentsPerPart = 24, -- most fragments one single part can crack into
		DebrisLife = 3, -- s the fragments lie around before they sink away
		MaxDebris = 300, -- about this many fragments at once on each player's computer (oldest sink away first)
		FragmentMinAge = 0.6, -- s: fresh fragments are never cleared to make room (so a slam keeps its rubble)
		MinBurstShare = 0.2, -- in a huge blast each break still gets at least this share of its fragments
		SecondSoundShare = 0.15, -- a second break sound (wood + leaves) plays when that kind is this share of the piece
		LeafSoundWeight = 0.15, -- leaf crowns count for this much of their size when picking the sound (they are airy)
		MaxBreakSounds = 2, -- at most this many break sounds of each kind (stone, wood, leaves) play...
		BreakSoundWindow = 0.3, -- ...within this many seconds (a big slam is one crash, not 30)
		RubbleVolume = 30, -- stone pieces at least this big (studs^3) also play the falling-rubble sound
		RegrowTime = 0.35, -- s, the piece scales back in
	},
}
