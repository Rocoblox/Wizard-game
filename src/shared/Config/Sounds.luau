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
}
