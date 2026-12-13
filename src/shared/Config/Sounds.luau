-- Spell sounds. Every sound has its own hearing distance by how loud it is (owner rule):
-- Range = RollOffMaxDistance (silent beyond it), MinRange = full volume within it.
-- Pitch = playback speed. Length = seconds before the sound fades out (for clips longer than the effect);
-- nil = play all.
-- Id = one id, or a LIST of variants (owner, 2026-12-10: "more variety so not every waterfall, zap or slam
-- sounds the same"). A variant is an id string or { Id = ..., Pitch = ..., Volume = ... } (its own Pitch /
-- Volume replace the entry's). Common.sound picks one at random each play, never the same twice in a row.
-- All picks are licensed Roblox library sounds from Pro Sound Effects (free, usable in any experience)
-- unless a comment names another creator. PLACEHOLDER picks: the owner should listen and swap any he dislikes.

local function id(n: number): string
	return "rbxassetid://" .. n
end

return {
	-- every play is randomly pitched up or down by up to this much (0.06 = +-6%). PLACEHOLDER
	PitchJitter = 0.06,

	-- Magic Swoosh Fast Zooming Pass Bys 15 / 16 / 19 / 20 (SFX)
	BoltCast = {
		Id = { id(9116414181), id(9116411561), id(9116414578), id(9116411824) },
		Volume = 0.55,
		MinRange = 10,
		Range = 160,
		Pitch = 1.25,
		Length = 0.8,
	},
	-- Lightning Flashes Quick Electrical Bursts 52 / 56 / 28 (SFX): electric crackle where the bolt lands
	-- (was Tesla Coil 3, the "zap" the owner wanted changed)
	BoltImpact = {
		Id = { id(9116279339), id(9116279560), id(9116277729) },
		Volume = 0.7,
		MinRange = 10,
		Range = 180,
		Pitch = 1.0,
		Length = 0.9,
	},
	-- Cloth Whooshes Pass Bys Light And Air Wind 1 / 2 / 3 / 4 (SFX), Fast Pass By Airy Whooshes Windy 8 (SFX)
	GustCast = {
		Id = { id(9113840530), id(9113840280), id(9113840367), id(9113840464), id(9114374049) },
		Volume = 0.8,
		MinRange = 10,
		Range = 140,
		Pitch = 1.1,
		Length = 1.2,
	},
	-- W-054 Punch: a short sharp swish of the fist (the gust whooshes, pitched up and short)
	PunchSwing = {
		Id = { id(9113840530), id(9113840280), id(9113840367), id(9113840464) },
		Volume = 0.45,
		MinRange = 6,
		Range = 50,
		Pitch = 1.7,
		Length = 0.35,
	},
	-- Body Impact 3 (SFX), higher and louder: the punch landing
	PunchHit = { Id = id(9113524447), Volume = 0.85, MinRange = 6, Range = 70, Pitch = 1.15, Length = 0.6 },
	-- Magic Vocal Hiss Sharp Swooshing Pass By 2 (SFX): energy sucked in during the hop
	SlamCharge = { Id = id(9116430237), Volume = 0.45, MinRange = 8, Range = 90, Pitch = 1.3, Length = 0.6 },
	-- Cinder Block Impact Falling To Dirt 5 / 13 / 1 / 7 / 3 (SFX): very heavy deep thump + debris
	SlamImpact = {
		Id = { id(9113805607), id(9113806729), id(9113805428), id(9113806401), id(9113805426) },
		Volume = 1,
		MinRange = 15,
		Range = 300,
		Pitch = 0.85,
	},
	-- Magic Vocal Hiss Sharp Swooshing Pass By 3 (SFX)
	BlockUp = { Id = id(9116430994), Volume = 0.4, MinRange = 8, Range = 90, Pitch = 1.5, Length = 0.5 },
	-- Electric Arcing 6 / Electric Zaps 8 (SFX), lower: a spell crackling against a shield (was Tesla Coil 3)
	BlockHit = {
		Id = { id(9114237705), id(9114277623) },
		Volume = 0.6,
		MinRange = 10,
		Range = 140,
		Pitch = 0.8,
		Length = 0.6,
	},
	-- Magic Swoosh Fast Zooming Pass Bys 18 / 17 (SFX): the whoosh layered on a successful deflect
	Deflect = {
		Id = { id(9116411685), id(9116411556) },
		Volume = 0.7,
		MinRange = 10,
		Range = 160,
		Pitch = 1.3,
		Length = 0.7,
	},
	-- Comet Pass By Intense Fiery Whoosh By Sizzling 1 (SFX) + Fire Whoosh 5 / 3 / 7 / 6 (SFX, kerosene torch
	-- bursts): the roar of a fire stream
	FlameCast = {
		Id = {
			id(9125445726),
			{ Id = id(9114444052), Pitch = 1.0 },
			{ Id = id(9114444008), Pitch = 1.0 },
			{ Id = id(9114444126), Pitch = 1.0 },
			{ Id = id(9114446277), Pitch = 1.0 },
		},
		Volume = 0.7,
		MinRange = 10,
		Range = 150,
		Pitch = 1.15,
		Length = 1.0,
	},
	-- Body Impact 3 (SFX): the thud on the body that got hit
	HitBody = { Id = id(9113524447), Volume = 0.5, MinRange = 6, Range = 70, Pitch = 1.0, Length = 0.6 },
	-- ===== Batch 1b (PLACEHOLDER picks, all Pro Sound Effects) =====
	-- Magic Swoosh Fast Zooming Pass Bys 15 / 8 (SFX), higher: the shards whistling off
	ShardCast = {
		Id = { id(9116414181), id(9116410932) },
		Volume = 0.45,
		MinRange = 8,
		Range = 130,
		Pitch = 1.6,
		Length = 0.6,
	},
	-- Ice Block Drop To Concrete Shatter 1 / 3 (SFX): a shard breaking
	ShardImpact = {
		Id = { id(9114855870), id(9114856304) },
		Volume = 0.45,
		MinRange = 6,
		Range = 110,
		Pitch = 1.4,
		Length = 0.6,
	},
	-- Rocks Knock Against Each Other 3 (SFX), low: the ground grinding before the pillar
	PillarWarn = { Id = id(9118689425), Volume = 0.6, MinRange = 8, Range = 120, Pitch = 0.6, Length = 0.6 },
	-- Shale Break 12 (SFX) + Shale Break Low End Crackling Rock 1 / 2 / 3 (SFX): huge rocks bursting out
	PillarRise = {
		Id = { id(9119042093), id(9119050283), id(9119050441), id(9119050444) },
		Volume = 0.9,
		MinRange = 15,
		Range = 260,
		Pitch = 1.0,
		Length = 1.6,
	},
	-- Water Splash Big Water Splash Dive In 1 / 3 / 4 / 5 (SFX) + Splash Deep Thunking Impact 2 (SFX): the wave
	SplashCast = {
		Id = { id(9120585252), id(9120585530), id(9120585539), id(9120585562), id(9119476512) },
		Volume = 0.65,
		MinRange = 10,
		Range = 140,
		Pitch = 1.15,
		Length = 1.2,
	},
	-- Magic Vocal Hiss Sharp Swooshing Pass By 2 (SFX), low: the orb pushed out
	OrbCast = { Id = id(9116430237), Volume = 0.55, MinRange = 8, Range = 130, Pitch = 0.8, Length = 0.8 },
	-- Shale Break 15 / 1 / 6 (SFX): a heavy blast with debris
	OrbImpact = {
		Id = { id(9119037874), id(9119041016), id(9119041618) },
		Volume = 1,
		MinRange = 15,
		Range = 300,
		Pitch = 0.9,
	},
	-- Magic Swoosh Fast Zooming Pass Bys 15 / 19 (SFX), a little lower: the hook flying out
	HookCast = {
		Id = { id(9116414181), id(9116414578) },
		Volume = 0.5,
		MinRange = 8,
		Range = 130,
		Pitch = 1.05,
		Length = 0.6,
	},
	-- Electric Zaps 12 / 9 (SFX), high: the hook catching someone (was Tesla Coil 3)
	HookGrab = {
		Id = { id(9114277757), id(9114277601) },
		Volume = 0.6,
		MinRange = 8,
		Range = 140,
		Pitch = 1.3,
		Length = 0.5,
	},
	-- Magic Swoosh Fast Zooming Pass Bys 18 (SFX), low + Whoosh Slam Whoosh Bys Doppler 1 / 4 (SFX) + Whoosh
	-- Impact 1 (SFX, thick swish with a hard stop): the wall shooting up
	WallUp = {
		Id = {
			id(9116411685),
			{ Id = id(9126233739), Pitch = 1.0 },
			{ Id = id(9126233944), Pitch = 1.0 },
			{ Id = id(9120730275), Pitch = 1.0 },
		},
		Volume = 0.7,
		MinRange = 10,
		Range = 160,
		Pitch = 0.7,
		Length = 0.9,
	},
	-- Ice Block Drop To Concrete Shatter 3 / 1 (SFX), higher + Shale Break Low End Crackling Rock 5 (SFX):
	-- the wall breaking
	WallBreak = {
		Id = { id(9114856304), id(9114855870), { Id = id(9119050031), Pitch = 1.0 } },
		Volume = 0.55,
		MinRange = 10,
		Range = 140,
		Pitch = 1.3,
		Length = 0.9,
	},
	-- arena breaking, stone (rocks, steps, pillars, walls, cliff chips): Rock Drop On Concrete Drops Breaks 10 / 6
	-- and Rock Cracks Big Boulder Hits 4 (SFX): real rock cracking apart (owner: "a proper stone breaking sound";
	-- was the WallBreak ice-shatter sounds). PLACEHOLDER volume and pitch
	PropBreak = {
		Id = { id(9118588165), id(9118587973), { Id = id(9118585250), Volume = 0.5 } },
		Volume = 0.6,
		MinRange = 6,
		Range = 80,
		Pitch = 1.0,
		Length = 1.4,
	},
	-- big stone pieces also rumble as the rubble falls: Rocks Tumble 2 / Loose Rocks 1 (SFX). PLACEHOLDER
	PropBreakRubble = {
		Id = { id(9118693443), id(9116327457) },
		Volume = 0.35,
		MinRange = 8,
		Range = 70,
		Pitch = 1.0,
		Length = 2.2,
	},
	-- arena breaking, wood (trunks, roots, bridge, drums): Wood Break 1 / Branch Snap Wood Stick Crack 7 and 5 /
	-- Wood Splinter 1 (SFX). PLACEHOLDER volume and pitch: owner to listen in play
	PropBreakWood = {
		Id = { id(9120801590), id(9113582284), id(9113582134), id(9120965080) },
		Volume = 0.45,
		MinRange = 6,
		Range = 70,
		Pitch = 1.05,
		Length = 1.2,
	},
	-- arena breaking, leaves (bushes, tree crowns, grass lips): Foliage Movement 1 / 2 / 3, bursting through a
	-- thick hedge, branches snapping, leaves crunch (SFX). PLACEHOLDER volume and pitch
	PropBreakLeaf = {
		Id = { id(9114518077), id(9114518070), id(9114518245) },
		Volume = 0.5,
		MinRange = 6,
		Range = 60,
		Pitch = 1.1,
		Length = 1.3,
	},
	-- ===== Batch 1c =====
	-- Electric Zaps 4 / 6 / Electric Arcing 6 (SFX), high and short: electricity gathering in the hand
	-- (was Tesla Coil 3)
	ZapCharge = {
		Id = { id(9114277338), id(9114277402), id(9114237705) },
		Volume = 0.35,
		MinRange = 6,
		Range = 90,
		Pitch = 1.35,
		Length = 0.3,
	},
	-- Lightning Flashes Quick Electrical Bursts 55 / 13 / 14 / 11 (SFX) + Electric Zaps 12 (SFX), low and loud:
	-- the lightning crack where it lands (owner: "change the zap"; was Tesla Coil 3 at 0.65 pitch)
	ZapStrike = {
		Id = { id(9116279561), id(9116275998), id(9116276288), id(9116276051), id(9114277757) },
		Volume = 0.9,
		MinRange = 12,
		Range = 220,
		Pitch = 0.85,
		Length = 0.8,
	},
	-- Magic Vocal Hiss Sharp Swooshing Pass By 3 / 2 (SFX), low: the beam charging
	BeamCharge = {
		Id = { id(9116430994), id(9116430237) },
		Volume = 0.5,
		MinRange = 8,
		Range = 110,
		Pitch = 0.8,
		Length = 0.5,
	},
	-- Comet Pass By Intense Fiery Whoosh By Sizzling 1 / 2 / 3 / 4 (SFX), low: the beam roaring
	BeamFire = {
		Id = { id(9125445726), id(9125445731), id(9125445790), id(9125445871) },
		Volume = 0.65,
		MinRange = 10,
		Range = 170,
		Pitch = 0.75,
		Length = 1.6,
	},
	-- Magic Swoosh Fast Zooming Pass Bys 18 / 20 (SFX), high: zipping forward
	DashCast = {
		Id = { id(9116411685), id(9116411824) },
		Volume = 0.55,
		MinRange = 8,
		Range = 120,
		Pitch = 1.5,
		Length = 0.5,
	},
	-- Body Impact 3 (SFX), low: a knocked-down body slamming into the ground (client/HitPose.luau)
	BodyLand = { Id = id(9113524447), Volume = 0.6, MinRange = 6, Range = 80, Pitch = 0.7, Length = 0.6 },
	-- the generic charge hum in the hand (W-037), reusing the Beam charge clip quieter and higher. PLACEHOLDER
	CastCharge = {
		Id = id(9116430994),
		Volume = 0.22,
		MinRange = 5,
		Range = 60,
		Pitch = 1.25,
		Length = 0.45,
	},
	-- batch 1d (licensed Pro Sound Effects clips, retuned; each with its own range)
	-- Cloth Whooshes Pass Bys Light And Air Wind 1 / 3 / 5 (SFX), low: the cloud rolling out
	CloudCast = {
		Id = { id(9113840530), id(9113840367), id(9113840154) },
		Volume = 0.7,
		MinRange = 10,
		Range = 130,
		Pitch = 0.55,
		Length = 1.4,
	},
	-- W-040: a tentacle whips out of the cloud (Cloth Whooshes ... Wind 1 / 2, higher)
	CloudLash = {
		Id = { id(9113840530), id(9113840280) },
		Volume = 0.45,
		MinRange = 10,
		Range = 130,
		Pitch = 1.6,
		Length = 1.4,
	},
	FlashBurst = {
		Id = id(9116430994),
		Volume = 0.8,
		MinRange = 10,
		Range = 170,
		Pitch = 1.25,
		Length = 0.9,
	},
	RainWarn = { Id = id(9116430994), Volume = 0.5, MinRange = 8, Range = 120, Pitch = 0.6, Length = 0.8 },
	-- Lightning Flashes Quick Electrical Bursts 52 / 56 / 12 (SFX), short: each falling strike (was Tesla Coil 3)
	RainDrop = {
		Id = { id(9116279339), id(9116279560), id(9116275992) },
		Volume = 0.45,
		MinRange = 8,
		Range = 150,
		Pitch = 1.15,
		Length = 0.35,
	},
	-- a charge fizzling out when a hit cancels it: Electric Zaps 4 / 10 (SFX) low and short, or Magic Vocal
	-- Hiss 3 (SFX) low (was Tesla Coil 3)
	CastFizzle = {
		Id = { id(9114277338), id(9114277709), { Id = id(9116430994), Pitch = 0.6 } },
		Volume = 0.4,
		MinRange = 5,
		Range = 70,
		Pitch = 0.8,
		Length = 0.3,
	},

	-- ===== Seraph's Verdict (Legendary): its own sounds, nothing shared with the other spells =====
	-- (owner 2026-12-13: "make it sound cool and realistic, right now it sounds like all the other ones")
	-- Picks from APM Music "Must Save Jane: Trailer Tools" (live recorded choir/orchestra, trailer booms) and Pro
	-- Sound Effects. Each peak was measured in Studio (PlaybackLoudness) so the code can start a sound early and
	-- land its peak on the impact; the "peak" comments are seconds into the clip. All PLACEHOLDER: listen and swap.

	-- the sword forms: a sword draw ring (PSE Sword Draw Clang Unsheathing 1), lower and heavier
	SeraphSwordDraw = { Id = id(9119742466), Volume = 0.8, MinRange = 10, Range = 120, Pitch = 0.8 },
	-- ...over a bright synth strike with a long shimmering tail (APM "Luminous Particle")
	SeraphShimmer = { Id = id(9040282877), Volume = 0.35, MinRange = 10, Range = 140, Pitch = 1.2, Length = 3 },
	-- rushing air rising the whole cast long (APM "Icy Wind", builds for 3.6 s then cuts: the code speeds it so the
	-- cut lands on the impact)
	SeraphRiser = { Id = id(9040281357), Volume = 0.45, MinRange = 15, Range = 200, Pitch = 1, NoJitter = true },
	-- the wings snapping open: real wing flaps (PSE Wing Flaps 2), slowed down for huge wings; peak 0.45 s
	SeraphWings = {
		Id = id(9120769674),
		Volume = 0.9,
		MinRange = 10,
		Range = 110,
		Pitch = 0.7,
		StartAt = 0.25,
		Length = 1.6,
	},
	-- the warning sigil locks on: a deep sonar-like ping with a long tail (APM "Heavy Sonar") - heard far, it is the
	-- warning for everyone in the ring
	SeraphWarn = { Id = id(9040279850), Volume = 0.5, MinRange = 20, Range = 260, Pitch = 0.85, Length = 2.6 },
	-- a live choir building to a shout (APM "Paranormal Preacher"); peak 1.85 s
	SeraphChoir = { Id = id(9040286519), Volume = 0.75, MinRange = 25, Range = 320, Pitch = 1, NoJitter = true },
	-- a reverse cymbal swelling into the impact (APM "Urgent Smash (Alt)"); peak 1.7 s
	SeraphSwell = {
		Id = id(9040284927),
		Volume = 0.6,
		MinRange = 20,
		Range = 260,
		Pitch = 1,
		NoJitter = true,
		Length = 2.4,
	},
	-- the swirling crescents and the dive: a whoosh with doppler (PSE Whoosh Slam Doppler 9); peak 0.55 s
	SeraphWhoosh = {
		Id = id(9126234246),
		Volume = 0.8,
		MinRange = 10,
		Range = 160,
		Pitch = 1,
		NoJitter = true,
		Length = 1.2,
	},
	SeraphSwirl = {
		Id = id(9126234246),
		Volume = 0.35,
		MinRange = 8,
		Range = 90,
		Pitch = 1.35,
		StartAt = 0.3,
		Length = 0.7,
	},
	-- the impact, four layers: choir + orchestra hit (APM "Sudden Strike", peak 0.25 s), a huge crushing smash with a
	-- long tail (APM "Knocked Out"), a metallic sword-like smash (APM "Solid Action (Alt)", peak 0.15 s) and a deep
	-- reverberant boom heard across the map (PSE Deep Hits Big Reverberant Booms 2)
	SeraphChoirHit = {
		Id = id(9040287613),
		Volume = 0.8,
		MinRange = 30,
		Range = 380,
		Pitch = 1,
		StartAt = 0.18,
		Length = 2.6,
	},
	SeraphSmash = { Id = id(9040279039), Volume = 0.9, MinRange = 30, Range = 300, Pitch = 1, Length = 4.5 },
	SeraphBlade = {
		Id = id(9040285698),
		Volume = 0.7,
		MinRange = 15,
		Range = 200,
		Pitch = 0.9,
		StartAt = 0.08,
		Length = 2.5,
	},
	SeraphBoom = { Id = id(9125484367), Volume = 0.8, MinRange = 40, Range = 600, Pitch = 0.8, Length = 4.4 },
	-- the sword shatters into feathers: glass breaking (PSE Glass Breaks 11, from its first crash) over the shimmer
	SeraphShatter = {
		Id = id(9114592102),
		Volume = 0.6,
		MinRange = 10,
		Range = 120,
		Pitch = 1.25,
		StartAt = 0.55,
		Length = 1.5,
	},
	-- the wings fold away: the wing flaps, softer and quicker
	SeraphFold = {
		Id = id(9120769674),
		Volume = 0.45,
		MinRange = 8,
		Range = 80,
		Pitch = 0.95,
		StartAt = 0.3,
		Length = 1.0,
	},
	-- ===== Reaper's Harvest (Legendary D1): its own sounds (owner: realistic, each Legendary its own) =====
	-- heavy chains dragging as the scythe forms in the hands (PSE Heavy Chain 2)
	ReaperChains = { Id = id(9114792187), Volume = 0.6, MinRange = 10, Range = 120, Pitch = 0.75, Length = 2.2 },
	-- the black iron hardening: a low ringing metal hit (PSE Tank Impact 2), pitched down
	ReaperForge = { Id = id(9119915228), Volume = 0.55, MinRange = 10, Range = 140, Pitch = 0.55, Length = 1.9 },
	-- a deep low swell under the whole hover (APM Epic Score "SWELL 15"); played from the rise
	ReaperSwell = { Id = id(9043335401), Volume = 0.65, MinRange = 25, Range = 300, Pitch = 1, NoJitter = true },
	-- ghostly whisper wind pulled in to the caster while the circle shows (PSE Choral Wind Eerie Vocal Whisper Wind)
	ReaperWhispers = {
		Id = id(9125440141),
		Volume = 0.55,
		MinRange = 20,
		Range = 240,
		Pitch = 0.9,
		NoJitter = true,
		StartAt = 2,
		Length = 2.6,
	},
	-- the smoke wings unfurling: big slow wing flaps (PSE Wing Flaps 2), lower than the angel's
	ReaperWings = {
		Id = id(9120769674),
		Volume = 0.8,
		MinRange = 10,
		Range = 110,
		Pitch = 0.5,
		StartAt = 0.25,
		Length = 1.8,
	},
	-- the full-turn sweep: a fast airy whoosh with a whipping thud (PSE Whoosh By Fast Airy Swooshing 3)
	ReaperSweep = { Id = id(9126229280), Volume = 0.9, MinRange = 12, Range = 200, Pitch = 0.75, NoJitter = true },
	-- a yanked body: a short chain rattle (PSE Chain Movement 3)
	ReaperYank = { Id = id(9113760225), Volume = 0.5, MinRange = 6, Range = 80, Pitch = 0.9, Length = 1.2 },
	-- the reap: a big low resonant impact (PSE Big Low-End Impacts 3) + the iron into the ground
	ReaperBoom = { Id = id(9113436052), Volume = 0.95, MinRange = 40, Range = 600, Pitch = 0.9, Length = 5 },
	ReaperClang = { Id = id(9119915230), Volume = 0.7, MinRange = 15, Range = 220, Pitch = 0.7, Length = 1.6 },
	-- the scythe crumbling to ash: chains dropping (PSE Metal Chains Slide 4), soft
	ReaperCrumble = { Id = id(9116539669), Volume = 0.35, MinRange = 6, Range = 70, Pitch = 1.1, Length = 1.4 },

	-- ===== Legendary batch 1 (W-069): each its own sounds, all Pro Sound Effects. Ranges by loudness =====
	-- Heaven's Lance: a hissing swell building while the spear is aimed (PSE Air Fingers Swooshing Sucking 3)
	LanceWhine = { Id = id(9113069138), Volume = 0.45, MinRange = 10, Range = 110, Pitch = 1.25, NoJitter = true },
	-- the throw: a fast airy pass-by (PSE Fast Pass By Airy Whooshes Windy 8)
	LanceThrow = { Id = id(9114374049), Volume = 0.55, MinRange = 10, Range = 120, Pitch = 1.15, Length = 1.2 },
	-- the strike: a big thunder crack heard across the map (PSE Thunder Cracks Big Rumbling Blasts 1)
	LanceThunder = { Id = id(9120016037), Volume = 0.8, MinRange = 30, Range = 400, Pitch = 1, Length = 3.5 },
	-- Cleaver of Ruin: the ground rumbling under the warning line (PSE Earthquake Rumble 2)
	CleaverRumble = { Id = id(9112775181), Volume = 0.6, MinRange = 20, Range = 200, Pitch = 1, Length = 3 },
	-- the chop: a giant metal axe strike, pitched down (PSE Axe Clang Twice 1)
	CleaverChop = { Id = id(9113224751), Volume = 0.7, MinRange = 15, Range = 220, Pitch = 0.6, Length = 1.6 },
	-- the wall grinding up out of the ground (PSE Avalanche Deep Crumbling 4)
	CleaverRock = { Id = id(9113218938), Volume = 0.6, MinRange = 15, Range = 200, Pitch = 1, Length = 2.6 },
	-- magma bubbling in the wall: slow bubbles pitched far down (PSE Bubbles Dribble Small Bloops 1)
	CleaverBubble = { Id = id(9112752570), Volume = 0.35, MinRange = 8, Range = 70, Pitch = 0.4, Length = 4 },
	-- Throne Hammer: the roar of the leap (PSE Whoosh By Airy Whomping Rumbling 12)
	HammerWind = { Id = id(9120696702), Volume = 0.6, MinRange = 12, Range = 160, Pitch = 0.8, Length = 1.9 },
	-- the landing: a heavy ringing metal hit, pitched down (PSE Metal Pole Impact With Wrench 3)
	HammerClang = { Id = id(9116768008), Volume = 0.7, MinRange = 15, Range = 220, Pitch = 0.5, Length = 1.8 },
	-- and its thunder (PSE Synth Thunder Cracks Individual Explosion Booms 5)
	HammerThunder = { Id = id(9126082854), Volume = 0.75, MinRange = 30, Range = 350, Pitch = 1, Length = 3.5 },
	-- Infernal Frenzy: the blades igniting (PSE Soldering From Sparklers 1: a fizzing sizzle)
	FrenzyIgnite = { Id = id(9119380593), Volume = 0.4, MinRange = 6, Range = 70, Pitch = 0.8, StartAt = 1, Length = 1 },
	-- each dash: a quick whip of air (PSE Fast Pass By Airy Whooshes Windy 8, sped up)
	FrenzyDash = { Id = id(9114374049), Volume = 0.45, MinRange = 8, Range = 100, Pitch = 1.7, Length = 0.6 },
	-- each slash landing: a sharp ringing blade hit (PSE Metal Pole Impact With Wrench 4, sped up)
	FrenzySlash = { Id = id(9116768135), Volume = 0.5, MinRange = 8, Range = 110, Pitch = 1.5, Length = 0.7 },
	-- the last slash: a huge combined whoosh and impact (PSE Whoosh Combo Of Impacts Bys 3)
	FrenzyFinish = { Id = id(9120703361), Volume = 0.6, MinRange = 12, Range = 160, Pitch = 1, Length = 2 },

	-- ===== Legendary batch 2 (W-070): Pro Sound Effects and APM Music only. Ranges by loudness =====
	-- Chains of the Abyss: the ground cracking open under the circle (PSE Rock Scrape Deep Grinding Impacts 19)
	ChainsCrack = { Id = id(9118667090), Volume = 0.6, MinRange = 15, Range = 180, Pitch = 0.8, Length = 3 },
	-- chains coiling and bursting up (PSE Chain Rattle Glassy Metal Rattle 4), low
	ChainsRattle = { Id = id(9113763639), Volume = 0.6, MinRange = 10, Range = 130, Pitch = 0.7, Length = 1.8 },
	-- the drag down: a heavy iron clank (PSE Tank Impact, as the Reaper's) and a low impact (PSE Big Low-End Impacts 3)
	ChainsClank = { Id = id(9119915230), Volume = 0.7, MinRange = 15, Range = 220, Pitch = 0.5, Length = 1.6 },
	ChainsSlam = { Id = id(9113436052), Volume = 0.75, MinRange = 30, Range = 400, Pitch = 1.15, Length = 3.5 },
	-- Dawnbreaker: the bow drawn (PSE Wood Groan Creak 8), higher and short
	DawnCreak = { Id = id(9120881884), Volume = 0.45, MinRange = 6, Range = 70, Pitch = 1.4, Length = 1.2 },
	-- the volley loosed (PSE Arrow Out Whooshing Pass By 1)
	DawnVolley = { Id = id(9113166206), Volume = 0.65, MinRange = 12, Range = 180, Pitch = 0.9, Length = 2.2 },
	-- the arrows falling and landing, played a few times over the rain (PSE Arrow In Landing In Mud 13 / Hit 14)
	DawnRain = { Id = id(9113165314), Volume = 0.45, MinRange = 12, Range = 160, Pitch = 1.1, Length = 2.6 },
	DawnThud = { Id = id(9113160887), Volume = 0.35, MinRange = 8, Range = 100, Pitch = 1.3, Length = 1 },
	-- Brimstone Trident: lava hardening into the trident (PSE Soldering From Sparklers 1), far down
	TridentForge = {
		Id = id(9119380593),
		Volume = 0.4,
		MinRange = 6,
		Range = 70,
		Pitch = 0.5,
		StartAt = 1,
		Length = 1.4,
	},
	-- the vents building pressure (PSE Medium Pressure Air Release 6), low
	TridentHiss = { Id = id(9116496074), Volume = 0.5, MinRange = 10, Range = 140, Pitch = 0.7, Length = 2.2 },
	-- the eruption: a deep whump (PSE Big Low-End Impacts 3) and a roaring blast (PSE Wave Crashes Single Large
	-- Impacts 9: a phasey rocket take-off)
	TridentWhump = { Id = id(9113436052), Volume = 0.85, MinRange = 30, Range = 450, Pitch = 0.85, Length = 4 },
	TridentGeyser = { Id = id(9120611664), Volume = 0.7, MinRange = 20, Range = 260, Pitch = 0.8, Length = 3 },
	-- Choir of Blades: one choir note per mark (APM "Angel Voices A")
	ChoirNote = { Id = id(1846115874), Volume = 0.45, MinRange = 15, Range = 200, Pitch = 1, Length = 1.6 },
	-- the blades launching (PSE Synth Bys Tubular Whoosh Tonal Ring Airy Slices 3)
	ChoirSwish = { Id = id(9126055508), Volume = 0.55, MinRange = 10, Range = 150, Pitch = 1.1, Length = 1.5 },
	-- a blade striking: a bright ringing hit (PSE Metal Impacts 11, glass objects, ringy)
	ChoirHit = { Id = id(9116687128), Volume = 0.5, MinRange = 8, Range = 110, Pitch = 1.2, Length = 1.2 },

	-- ===== Legendary batch 3 (W-071): Pro Sound Effects and APM Music only. Ranges by loudness =====
	-- Halo of Judgement: the halo forming overhead (PSE Magic Glows Soft Clusters Of Chiming Hits 4)
	HaloForm = { Id = id(9116395089), Volume = 0.45, MinRange = 10, Range = 150, Pitch = 0.9, Length = 2.2 },
	-- the throw (the Lance's spear whoosh, lower)
	HaloThrow = { Id = id(9114374049), Volume = 0.6, MinRange = 12, Range = 180, Pitch = 0.75, Length = 1.2 },
	-- the halo whirring past (PSE Magical Exit Sparkling Pass Bys Clinking Chimes 10)
	HaloPass = { Id = id(9125635650), Volume = 0.5, MinRange = 10, Range = 160, Pitch = 0.8, Length = 1.4 },
	-- a cut (PSE Metal Impacts 11, ringy, as Choir of Blades, lower)
	HaloCut = { Id = id(9116687128), Volume = 0.55, MinRange = 8, Range = 120, Pitch = 0.8, Length = 1.2 },
	-- Hellfire Lash: the whip swirling (PSE Buggy Whip Quick Swish Crack 11), quiet
	LashSwish = { Id = id(9113612888), Volume = 0.45, MinRange = 6, Range = 90, Pitch = 0.8, Length = 0.7 },
	-- the crack: sharp, echoing (PSE Whip Cracks Recorded In Reverberant Hallway 18), carries far
	LashCrack = { Id = id(9126212438), Volume = 0.75, MinRange = 20, Range = 280, Pitch = 0.9, Length = 1.2 },
	-- the launch: a punchy fire burst (PSE Fire Whoosh 5) and a deep whump (PSE Big Low-End Impacts 3)
	LashFire = { Id = id(9114444052), Volume = 0.65, MinRange = 14, Range = 200, Pitch = 0.9, Length = 1.3 },
	LashWhump = { Id = id(9113436052), Volume = 0.7, MinRange = 20, Range = 320, Pitch = 1.1, Length = 2.5 },
	-- Mercy's Radiance: the sceptre forming in petals (PSE Magic Glows Soft Clusters Of Chiming Hits 1)
	MercyForm = { Id = id(9116394545), Volume = 0.45, MinRange = 10, Range = 140, Pitch = 1, Length = 2.1 },
	-- the light building (the Seraph's riser, APM)
	MercySwell = { Id = id(9040281357), Volume = 0.45, MinRange = 15, Range = 200, Pitch = 1.1, Length = 1.6 },
	-- the wave: a bright sweep (PSE Magical Exit Sparkling Pass Bys Clinking Chimes 5) over the Seraph's boom
	MercyWave = { Id = id(9125635430), Volume = 0.65, MinRange = 18, Range = 240, Pitch = 1, Length = 2.5 },
	MercyBoom = { Id = id(9125484367), Volume = 0.6, MinRange = 20, Range = 300, Pitch = 1.2, Length = 2.5 },
	-- Pact of Embers: the dagger thrown (PSE Fire Whoosh 15)
	PactThrow = { Id = id(9114446852), Volume = 0.5, MinRange = 8, Range = 130, Pitch = 1.1, Length = 0.9 },
	-- the brand burning on (PSE Soldering From Sparklers 1, as the Frenzy ignite)
	PactBrand = { Id = id(9119380593), Volume = 0.45, MinRange = 6, Range = 90, Pitch = 0.8, Length = 1 },
	-- the fuse: a heartbeat (APM "Heartbeat 02 96BPM"), close only
	PactFuse = { Id = id(9043365842), Volume = 0.6, MinRange = 6, Range = 80, Pitch = 1.25, Length = 2.2 },
	-- the burst (PSE Fire Whoosh 6 over Big Low-End Impacts 3)
	PactFlare = { Id = id(9114446277), Volume = 0.7, MinRange = 15, Range = 220, Pitch = 0.85, Length = 1.5 },
	PactBoom = { Id = id(9113436052), Volume = 0.8, MinRange = 25, Range = 380, Pitch = 0.95, Length = 3 },
	-- ===== Legendary batch 4 (W-072): Pro Sound Effects only. Ranges by loudness =====
	-- Aegis Sanctum: shield and sword forming (PSE Gong No Hit 2, a metal ring-off, pitched up: a glassy hum)
	AegisForm = { Id = id(9114630613), Volume = 0.4, MinRange = 10, Range = 130, Pitch = 1.6, Length = 2 },
	-- the dome rising: a deep gong (PSE Gong Hit Resonant Trail 1) over a low impact (PSE Big Low-End Impacts 3)
	AegisGong = { Id = id(9114630316), Volume = 0.7, MinRange = 25, Range = 340, Pitch = 0.8, Length = 4 },
	AegisRise = { Id = id(9113436052), Volume = 0.5, MinRange = 15, Range = 220, Pitch = 1.3, Length = 2 },
	-- the dome humming while it holds, rising before the burst (PSE Gong Humming Metallic Whomping Impacts 2, high)
	AegisHum = { Id = id(9114630556), Volume = 0.35, MinRange = 10, Range = 120, Pitch = 1.9, Length = 3.4 },
	-- an enemy spell stopped on the glass (PSE Glass Breaks 11, short, high)
	AegisBlock = { Id = id(9114592102), Volume = 0.35, MinRange = 6, Range = 90, Pitch = 1.5, Length = 0.6 },
	-- the burst: the whole dome shattering (PSE Glass Break 2) over a deep boom (PSE Big Low-End Impacts 3)
	AegisShatter = { Id = id(9114590265), Volume = 0.8, MinRange = 25, Range = 330, Pitch = 0.85, Length = 3.5 },
	AegisBoom = { Id = id(9113436052), Volume = 0.75, MinRange = 25, Range = 380, Pitch = 1.05, Length = 3 },
	-- Warlord's Flail: the flail forming (PSE Heavy Chain 2, as the Reaper's, lower)
	FlailChains = { Id = id(9114792187), Volume = 0.6, MinRange = 10, Range = 130, Pitch = 0.6, Length = 2 },
	-- each turn of the whirl: a heavy airy swoosh (PSE Whoosh By Fast Airy Swooshing 3, as the Reaper's sweep, low)
	FlailSwing = { Id = id(9126229280), Volume = 0.7, MinRange = 12, Range = 180, Pitch = 0.6, NoJitter = true },
	-- the fire tornado roaring (PSE Comet Pass By Intense Fiery Whoosh By Sizzling 1, low)
	FlailRoar = { Id = id(9125445726), Volume = 0.6, MinRange = 15, Range = 220, Pitch = 0.7, Length = 4.2 },
	-- a body struck by the ball: a heavy thud (PSE Body Impact 3, low) with an iron clank (PSE Tank Impact)
	FlailThud = { Id = id(9113524447), Volume = 0.8, MinRange = 10, Range = 140, Pitch = 0.6, Length = 0.8 },
	FlailClank = { Id = id(9119915230), Volume = 0.45, MinRange = 10, Range = 150, Pitch = 0.9, Length = 1 },
	-- the last slam into the ground (PSE Big Low-End Impacts 3)
	FlailSlam = { Id = id(9113436052), Volume = 0.75, MinRange = 25, Range = 360, Pitch = 1.2, Length = 3 },

	-- ===== Element layers (owner, 2026-12-13: spells "sound like all the other ones"). =====
	-- Common.sound plays one of these ON TOP of a shared Form sound (BoltCast, OrbImpact, SlamImpact...) so a Fire
	-- bolt crackles and roars, a Frost bolt clinks with ice, an Earth slam crunches rock. Role "Cast" = the spell
	-- leaving the hand, "Hit" = where it lands. Peaks measured in Studio (PlaybackLoudness); StartAt skips the
	-- quiet lead-in so the layer lands with the Form sound. All picks and numbers PLACEHOLDER.
	-- Fire Burst 1 / 10 (SFX): wave of flame, searing roar
	Layer_Fire_Cast = {
		Id = id(9114429957),
		Volume = 0.5,
		MinRange = 10,
		Range = 170,
		Pitch = 1.2,
		StartAt = 0.35,
		Length = 1.3,
	},
	Layer_Fire_Hit = {
		Id = id(9114429501),
		Volume = 0.6,
		MinRange = 12,
		Range = 200,
		Pitch = 1.0,
		StartAt = 0.9,
		Length = 1.8,
	},
	-- Ice Cubes Drop Few At A Time 1 (SFX) / Ice Cubes Fall Full Tray 1 (SFX): sharp clinks, ice scattering
	Layer_Frost_Cast = {
		Id = id(9125610927),
		Volume = 0.5,
		MinRange = 8,
		Range = 140,
		Pitch = 1.15,
		StartAt = 0.15,
		Length = 0.9,
	},
	Layer_Frost_Hit = {
		Id = id(9114863733),
		Volume = 0.6,
		MinRange = 10,
		Range = 170,
		Pitch = 0.9,
		StartAt = 0.08,
		Length = 1.6,
	},
	-- Rock Impacts Deep Crunchy Hits 12 (SFX) / Avalanche Crashing 3 (SFX): rock crunch, boulders crashing
	Layer_Earth_Cast = { Id = id(9118633923), Volume = 0.6, MinRange = 10, Range = 150, Pitch = 1.1, Length = 1.2 },
	Layer_Earth_Hit = {
		Id = id(9113216700),
		Volume = 0.6,
		MinRange = 15,
		Range = 220,
		Pitch = 1.0,
		StartAt = 0.12,
		Length = 2.2,
	},
	-- Splash Thunking Impact 1 (SFX) / Bath Water Big Splashes 2 (SFX)
	Layer_Water_Cast = {
		Id = id(9119481909),
		Volume = 0.45,
		MinRange = 8,
		Range = 140,
		Pitch = 1.2,
		StartAt = 0.08,
		Length = 1.0,
	},
	Layer_Water_Hit = {
		Id = id(9113374527),
		Volume = 0.55,
		MinRange = 10,
		Range = 170,
		Pitch = 1.0,
		StartAt = 0.3,
		Length = 1.4,
	},
	-- Static Zap Impact Gun Shot Buzz Twice 2 / Static Zap Mix Reverberant Bursts 2 (SFX)
	Layer_Lightning_Cast = {
		Id = id(9119594928),
		Volume = 0.4,
		MinRange = 10,
		Range = 180,
		Pitch = 1.1,
		StartAt = 0.1,
		Length = 0.8,
	},
	Layer_Lightning_Hit = {
		Id = id(9119595110),
		Volume = 0.5,
		MinRange = 12,
		Range = 220,
		Pitch = 1.0,
		StartAt = 0.1,
		Length = 1.8,
	},
	-- Air Whoosh High End Ascending Short 2 / Air Whoosh Heavy Bys And Impacts 1 (SFX)
	Layer_Wind_Cast = {
		Id = id(9113077880),
		Volume = 0.5,
		MinRange = 8,
		Range = 140,
		Pitch = 1.15,
		StartAt = 0.45,
		Length = 1.0,
	},
	Layer_Wind_Hit = {
		Id = id(9113077334),
		Volume = 0.55,
		MinRange = 10,
		Range = 170,
		Pitch = 1.0,
		StartAt = 0.75,
		Length = 1.6,
	},
	-- Sparkle Bell Tree Wind Chimes 1 (SFX) / APM "Luminous Particle": bright shimmer
	Layer_Light_Cast = {
		Id = id(9119447936),
		Volume = 0.8,
		MinRange = 8,
		Range = 140,
		Pitch = 1.1,
		StartAt = 0.7,
		Length = 1.3,
	},
	Layer_Light_Hit = { Id = id(9040282877), Volume = 0.5, MinRange = 10, Range = 170, Pitch = 1.1, Length = 1.6 },
	-- APM "Creep Next Door Dark Whoosh" / APM "Whoosh Hit Thick Grit": low dark whoosh, heavy gritty hit
	Layer_Shadow_Cast = {
		Id = id(1835336214),
		Volume = 0.55,
		MinRange = 8,
		Range = 150,
		Pitch = 1.1,
		StartAt = 0.2,
		Length = 1.2,
	},
	Layer_Shadow_Hit = { Id = id(99721226509576), Volume = 0.45, MinRange = 12, Range = 190, Pitch = 0.9, Length = 1.6 },
	-- Energy Burst Growl 1 / Static Zap Blast 1 (SFX): searing magic whomp, build into blast
	Layer_Arcane_Cast = {
		Id = id(9114315023),
		Volume = 0.45,
		MinRange = 10,
		Range = 160,
		Pitch = 1.1,
		StartAt = 0.2,
		Length = 1.2,
	},
	Layer_Arcane_Hit = {
		Id = id(9119594530),
		Volume = 0.45,
		MinRange = 12,
		Range = 190,
		Pitch = 1.0,
		StartAt = 1.1,
		Length = 1.0,
	},

	-- Which shared sounds get an element layer, and as which role. Sounds already made for one element
	-- (FlameCast, ZapStrike, SplashCast, GustCast, CloudCast, ShardImpact...) and non-spell sounds are left out.
	LayerRoles = {
		BoltCast = "Cast",
		OrbCast = "Cast",
		HookCast = "Cast",
		DashCast = "Cast",
		BeamCharge = "Cast",
		BeamFire = "Cast",
		CastCharge = "Cast",
		SlamCharge = "Cast",
		BoltImpact = "Hit",
		OrbImpact = "Hit",
		SlamImpact = "Hit",
		WallUp = "Hit",
		WallBreak = "Hit",
		HookGrab = "Hit",
		RainDrop = "Hit",
		PillarRise = "Hit",
	},
	-- A mix sounds like its two elements: the first gives the cast layer, the second the hit layer. PLACEHOLDER
	-- (my pairing from the mix ingredients in Spells.luau; a single name = both roles).
	LayerMixes = {
		Mud = { "Water", "Earth" },
		Sinkhole = { "Shadow", "Earth" },
		Crystal = { "Light", "Frost" },
		Ink = { "Shadow", "Water" },
		HealingSpring = { "Light", "Water" },
		Eclipse = { "Light", "Shadow" },
		Steam = { "Fire", "Water" },
		Plasma = { "Fire", "Lightning" },
		Firestorm = { "Wind", "Fire" },
		Lava = { "Fire", "Earth" },
		Geyser = { "Water", "Fire" },
		DarkFlame = { "Shadow", "Fire" },
		SolarFlare = { "Light", "Fire" },
		CrystalShock = { "Frost", "Lightning" },
		Blizzard = { "Wind", "Frost" },
		Glacier = { "Frost", "Earth" },
		Freeze = { "Water", "Frost" },
		Frostbite = { "Shadow", "Frost" },
		Prism = { "Light", "Frost" },
		Storm = { "Wind", "Lightning" },
		Magnet = { "Lightning", "Earth" },
		ChainShock = { "Water", "Lightning" },
		BlackThunder = { "Shadow", "Lightning" },
		Laser = { "Light", "Lightning" },
		Sandstorm = { "Wind", "Earth" },
		Hurricane = { "Wind", "Water" },
		Smoke = { "Wind", "Shadow" },
		Aurora = { "Wind", "Light" },
	},
}
