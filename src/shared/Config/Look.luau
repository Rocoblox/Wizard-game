-- The "portfolio reel" look (Docs/VfxReference/VFX_OVERHAUL_PLAN.md, section 1).
--
-- Two parts:
--   1. Lighting profiles for the places where spells are shown (Showcase stage, hub, later the arena). The rule
--      from the reels: the world is darker and less saturated than the spells, so a spell is always the
--      brightest thing on screen. Bloom only catches the white-hot cores (high Threshold), so it never washes
--      the scene or the bodies out. Applied on each player's own screen by src/client/LookLighting.luau.
--   2. Limits and defaults for the shared look kit (src/client/Fx/Kit.luau): light caps, Highlight caps,
--      per-cast budgets, distance detail levels, world-dim strength for finishers.
--
-- Not read by Config/init.luau yet: require it as Shared.Config.Look (Kit and LookLighting do).
-- Every number is a first guess. PLACEHOLDER (W-025): tune in the Spell Lab / Showcase and on a phone-sized view.

return {
	-- ===== 1. Lighting profiles =====
	-- Each profile: Lighting service properties, then the post effects. Anything left out is not changed.
	Profiles = {
		-- The Showcase stage: a dark, neutral "studio" like the reels' dark checker floor, so effects own the frame.
		Showcase = {
			Lighting = {
				ClockTime = 19.4, -- PLACEHOLDER: just after sunset, sky dark but not black
				Brightness = 0.9, -- PLACEHOLDER
				Ambient = Color3.fromRGB(28, 30, 40), -- PLACEHOLDER: dark navy-grey, never pure black
				OutdoorAmbient = Color3.fromRGB(52, 56, 70), -- PLACEHOLDER
				ColorShift_Top = Color3.fromRGB(150, 160, 190), -- PLACEHOLDER: cool, low-saturation key light
				ColorShift_Bottom = Color3.fromRGB(20, 22, 30), -- PLACEHOLDER
				EnvironmentDiffuseScale = 0.35, -- PLACEHOLDER: less sky light on bodies (keeps them mid-value)
				EnvironmentSpecularScale = 0.3, -- PLACEHOLDER
				ExposureCompensation = -0.35, -- PLACEHOLDER: whole world a bit darker than the effects
			},
			Atmosphere = {
				Density = 0.28, -- PLACEHOLDER
				Offset = 0.1,
				Color = Color3.fromRGB(70, 74, 92),
				Decay = Color3.fromRGB(30, 32, 44),
				Glare = 0,
				Haze = 1.2,
			},
			-- High Threshold: only Neon cores and particles with Brightness > 1 / LightEmission 1 bloom
			-- (roblox_vfx_research.md: Threshold ~1.5-2, moderate Intensity, small Size). If Neon cores stop
			-- glowing, lower Threshold in 0.1 steps; don't raise Intensity first.
			Bloom = { Intensity = 0.9, Size = 22, Threshold = 1.35 }, -- PLACEHOLDER
			ColorCorrection = {
				Brightness = -0.03, -- PLACEHOLDER
				Contrast = 0.12, -- PLACEHOLDER: deeper darks so the white cores pop
				Saturation = -0.25, -- PLACEHOLDER: the world is greyer than the effects (look rule 1)
				TintColor = Color3.fromRGB(240, 244, 255), -- PLACEHOLDER: very slightly cool
			},
		},

		-- The hub at dusk, retuned for the new look: same mood as Config.Hub.Lighting, but darker, less
		-- saturated and with a higher bloom threshold. Proposal only: HubLighting still uses Config.Hub.Lighting.
		Hub = {
			Lighting = {
				ClockTime = 18.35,
				Brightness = 1.2, -- PLACEHOLDER (Hub has 1.6)
				Ambient = Color3.fromRGB(36, 35, 48), -- PLACEHOLDER
				OutdoorAmbient = Color3.fromRGB(74, 70, 90), -- PLACEHOLDER
				ColorShift_Top = Color3.fromRGB(235, 190, 150), -- PLACEHOLDER: warm but less orange
				ColorShift_Bottom = Color3.fromRGB(34, 38, 58), -- PLACEHOLDER
				EnvironmentDiffuseScale = 0.5, -- PLACEHOLDER
				EnvironmentSpecularScale = 0.5, -- PLACEHOLDER
				ExposureCompensation = -0.15, -- PLACEHOLDER
			},
			Atmosphere = {
				Density = 0.32,
				Offset = 0.2,
				Color = Color3.fromRGB(170, 146, 132), -- PLACEHOLDER: dustier, less saturated
				Decay = Color3.fromRGB(64, 68, 100),
				Glare = 0.25,
				Haze = 1.6,
			},
			Bloom = { Intensity = 0.8, Size = 24, Threshold = 1.3 }, -- PLACEHOLDER
			ColorCorrection = {
				Brightness = -0.02, -- PLACEHOLDER
				Contrast = 0.1, -- PLACEHOLDER
				Saturation = -0.15, -- PLACEHOLDER (Hub has +0.05)
				TintColor = Color3.fromRGB(255, 244, 232),
			},
		},

		-- The fighting arena (not built yet): a starting point between the two above.
		Arena = {
			Lighting = {
				Brightness = 1.4, -- PLACEHOLDER
				Ambient = Color3.fromRGB(34, 36, 46), -- PLACEHOLDER
				OutdoorAmbient = Color3.fromRGB(70, 74, 88), -- PLACEHOLDER
				EnvironmentDiffuseScale = 0.45, -- PLACEHOLDER
				EnvironmentSpecularScale = 0.4, -- PLACEHOLDER
				ExposureCompensation = -0.2, -- PLACEHOLDER
			},
			Bloom = { Intensity = 0.85, Size = 24, Threshold = 1.35 }, -- PLACEHOLDER
			ColorCorrection = {
				Brightness = -0.02, -- PLACEHOLDER
				Contrast = 0.1, -- PLACEHOLDER
				Saturation = -0.2, -- PLACEHOLDER
				TintColor = Color3.fromRGB(245, 246, 255),
			},
		},
	},

	-- The Showcase profile is used while your character is inside this box around Config.Lab.Showcase.Origin
	-- (half sizes in studs; X/Z come from the stage size plus this margin).
	ShowcaseZone = { Margin = 30, Height = 60 }, -- PLACEHOLDER

	-- ===== 2. Look kit limits (src/client/Fx/Kit.luau) =====
	Kit = {
		-- Lights (the Lightning batch showed strong lights wash bodies out): always shadowless, small, short.
		LightMaxRange = 16, -- studs; any request above this is clamped. PLACEHOLDER
		LightMaxBrightness = 3, -- any request above this is clamped. PLACEHOLDER
		LightHeight = 1.2, -- studs above the ground for floor lights. PLACEHOLDER
		MaxLights = 6, -- kit lights alive at once on this screen; more are skipped. PLACEHOLDER

		-- Hit overlay (Highlight). Roblox draws at most 31 Highlights; other code (HitPose, Freeze...) uses some.
		MaxHighlights = 8, -- kit overlays alive at once; the oldest is removed for a new one. PLACEHOLDER
		HighlightMaxDistance = 180, -- studs from the camera; further bodies get no overlay. PLACEHOLDER
		HitOverlayTime = 0.4, -- seconds (look rule 8: 0.3-0.5 s). PLACEHOLDER

		-- Star flash (look rule 2: there for 2-3 frames, then cut).
		StarFrames = 3,
		StarPopRange = 25, -- studs: closer than this to the camera, the screen gives a tiny FOV pop. PLACEHOLDER
		StarPopFov = -1.2, -- degrees. PLACEHOLDER

		-- Per-cast budget (roblox_vfx_research.md section 4) and distance detail levels.
		CastParticles = 250, -- PLACEHOLDER
		CastEmitters = 6, -- PLACEHOLDER
		CastLights = 1, -- PLACEHOLDER
		LodNear = 70, -- studs: closer than this, full detail. PLACEHOLDER
		LodFar = 160, -- studs: further than this, minimal detail. PLACEHOLDER
		LodReduced = 0.5, -- particle multiplier between Near and Far. PLACEHOLDER
		LodMinimal = 0.25, -- particle multiplier beyond Far (no lights, no flipbook smoke). PLACEHOLDER
		LowQualityLevel = 4, -- graphics level at or below which counts are also halved. PLACEHOLDER
		-- Most players leave graphics on Automatic (the saved level then says nothing), so a frame rate below this
		-- also halves counts. PLACEHOLDER
		LowFps = 40,
		LodMinEmitters = 3, -- emitters per cast at reduced / minimal detail (6 at full). PLACEHOLDER
		Flipbooks = true, -- false: Kit.flip uses single-picture textures (what an old phone sees). Kit.setFlipbooks

		-- World dim for finishers and Legendaries (look rule 9). Kit.stage defaults; a spell can override.
		Stage = {
			Dim = 0.1, -- ColorCorrection Brightness goes down by this. PLACEHOLDER
			Desaturate = 0.35, -- Saturation goes down by this. PLACEHOLDER
			Contrast = 0.05, -- Contrast goes up by this (0.15 crushed dark walls to black in the Phase C recordings). PLACEHOLDER
			Attack = 0.06, -- seconds to dim. PLACEHOLDER
			Release = 0.5, -- seconds to come back. PLACEHOLDER
			Fov = 5, -- degrees of FOV kick on the release. PLACEHOLDER
			FovTime = 0.3, -- PLACEHOLDER
			Blur = 8, -- BlurEffect Size on the release. PLACEHOLDER
			BlurTime = 0.12, -- PLACEHOLDER
			Range = 90, -- studs: further from the camera than this, no staging on your screen. PLACEHOLDER
			MaxTime = 4, -- safety: a stage always ends after this many seconds. PLACEHOLDER
			-- Kit.stage({ worldOnly = true }): how much darker the lit world gets through the Lighting service
			-- (0..1; effects stay at full strength). PLACEHOLDER
			WorldDim = 0.45,
		},
	},
}
