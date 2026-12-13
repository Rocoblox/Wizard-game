-- Every spell is data (Wizard DECISIONS W-004, W-005, W-008).
-- A spell = a behaviour ("Form" field below: the code in src/server/Forms and src/client/Fx)
--         + an Element (its colours and look, see Elements below).
-- Note: the "Form" field is the code behaviour, not always one of the 8 design Forms (W-033):
-- Wind Gust and Splash use "Push", Flame Burst uses "Stream", Rock Pillar uses "Pillar".
-- Optional "Look" picks a different drawing for the same Form (Bolt: "Shard", "Orb", "Hook"; Push: "Splash"),
-- and "Pose" picks the casting pose (src/client/CastPose.luau); both default to the Form's own.
-- Element "cast alone" spells don't carry their combo effect (Burn, Slow, Soaked...): that is only
-- added when the Element is mixed (Wizard Base Spells: "Effect it adds to combos").
-- A spell id must match its id in the spell list (src/server/Data/SpellBook.luau, generated).
-- Only spells listed here can be equipped and cast; every other spell shows "Coming soon".
-- Numbers marked PLACEHOLDER (W-025) are first guesses, tuned in the Spell Lab.
--
-- Source (W-042, W-043: no wands): the body point a spell comes out of. Code: src/shared/Modules/CastPoint.luau.
--   "RightHand"  just in front of the open right palm: the default for bolts, orbs, hooks/whips, zaps and
--                one-handed beams and streams (a flaming ball held in the palm)
--   "BothHands"  between both palms: two-handed beams, pushes (Wind Gust, Splash), Block, heavy throws
--   "RightFist"  just past the right knuckles: punches and fist strikes (energy on the limbs)
--   "Chest"      in front of the chest: bursts from the whole body (Flash), orbs cupped at the chest
--   "Ground"     the floor just in front: slams, walls, pillars, spells that run along the ground
--   "Feet"       the floor under the caster: dashes
--   "Weapon"     reserved: a weapon conjured for that one spell (its "Tip"), until then the right palm
-- A spell without Source gets one from its Form (Bolt/Beam/Zap/Cloud/Rain/Stream RightHand, Push/Deflect
-- BothHands, Flash Chest, Slam/Wall/Pillar Ground, Dash Feet).

local Spells = {}

-- Element looks. Glowing and readable (W-007) but cool, not cartoonish, and no pink (W-027):
-- an intense colour, a hot near-white core, and a Dark tone for smoke and contrast.
Spells.Elements = {
	Arcane = {
		Primary = Color3.fromRGB(45, 110, 255), -- electric blue
		Secondary = Color3.fromRGB(110, 225, 255), -- cyan highlights
		Core = Color3.fromRGB(225, 245, 255), -- white-hot centre
		Light = Color3.fromRGB(70, 140, 255),
		Dark = Color3.fromRGB(12, 18, 60), -- deep navy smoke
	},
	Wind = {
		Primary = Color3.fromRGB(140, 215, 205), -- pale storm teal
		Secondary = Color3.fromRGB(230, 245, 250), -- white air
		Core = Color3.fromRGB(255, 255, 255),
		Light = Color3.fromRGB(170, 230, 225),
		Dark = Color3.fromRGB(85, 100, 110), -- grey dust
	},
	Fire = {
		Primary = Color3.fromRGB(255, 104, 26), -- deep orange flame
		Secondary = Color3.fromRGB(255, 186, 64), -- yellow-orange tongues
		Core = Color3.fromRGB(255, 244, 205), -- white-hot centre
		Light = Color3.fromRGB(255, 130, 45),
		Dark = Color3.fromRGB(38, 26, 22), -- soot smoke
	},
	Frost = {
		Primary = Color3.fromRGB(110, 205, 255), -- glacier blue
		Secondary = Color3.fromRGB(200, 240, 255), -- pale ice
		Core = Color3.fromRGB(245, 252, 255),
		Light = Color3.fromRGB(140, 215, 255),
		Dark = Color3.fromRGB(28, 55, 85), -- cold deep blue
	},
	Earth = {
		Primary = Color3.fromRGB(192, 138, 74), -- sandstone
		Secondary = Color3.fromRGB(235, 180, 95), -- hot dust
		Core = Color3.fromRGB(255, 225, 160),
		Light = Color3.fromRGB(255, 170, 90),
		Dark = Color3.fromRGB(52, 38, 28), -- dark soil
	},
	Lightning = {
		Primary = Color3.fromRGB(255, 205, 55), -- storm yellow
		Secondary = Color3.fromRGB(255, 245, 165), -- pale electric
		Core = Color3.fromRGB(255, 255, 240), -- white-hot
		Light = Color3.fromRGB(255, 215, 90),
		Dark = Color3.fromRGB(35, 32, 60), -- storm cloud
	},
	Water = {
		Primary = Color3.fromRGB(40, 130, 255), -- deep sea blue
		Secondary = Color3.fromRGB(120, 210, 255), -- bright water
		Core = Color3.fromRGB(225, 248, 255), -- foam
		Light = Color3.fromRGB(80, 170, 255),
		Dark = Color3.fromRGB(10, 38, 80), -- deep water
	},
	-- Shadow: near-black smoke with a cold violet edge (violet, never pink: W-027)
	Shadow = {
		Primary = Color3.fromRGB(88, 52, 170), -- deep violet glow at the edges
		Secondary = Color3.fromRGB(140, 110, 220), -- pale violet wisps
		Core = Color3.fromRGB(205, 195, 255),
		Light = Color3.fromRGB(110, 70, 210),
		Dark = Color3.fromRGB(10, 8, 18), -- the smoke itself: almost black
	},
	-- Light: warm white-gold, like sunlight
	Light = {
		Primary = Color3.fromRGB(255, 214, 120), -- gold
		Secondary = Color3.fromRGB(255, 240, 190), -- pale gold
		Core = Color3.fromRGB(255, 255, 245), -- white
		Light = Color3.fromRGB(255, 225, 150),
		Dark = Color3.fromRGB(120, 90, 40), -- warm shadow
	},
	-- ===== Rare Reactions: Earth / Water / Shadow / Light (Combo rule 2: "a new element with its own look").
	-- Used by their signature spells (Fx/Mud, Sinkhole, Crystal, Ink, HealingSpring, Eclipse). =====
	-- Mud (Earth + Water): wet clay brown with a pale clay highlight; heavy and glossy, no glow
	Mud = {
		Primary = Color3.fromRGB(118, 84, 52), -- wet mud
		Secondary = Color3.fromRGB(168, 128, 84), -- clay where the light catches it
		Core = Color3.fromRGB(214, 190, 150), -- pale wet sheen / muddy foam
		Light = Color3.fromRGB(190, 140, 90),
		Dark = Color3.fromRGB(38, 27, 18), -- deep mud
	},
	-- Sinkhole (Earth + Shadow): black earth with a cold violet glow down in the cracks
	Sinkhole = {
		Primary = Color3.fromRGB(104, 70, 178), -- violet glow in the cracks
		Secondary = Color3.fromRGB(165, 140, 225), -- pale violet rim
		Core = Color3.fromRGB(222, 214, 255),
		Light = Color3.fromRGB(120, 86, 210),
		Dark = Color3.fromRGB(16, 12, 16), -- the hole: near-black soil
	},
	-- Crystal (Earth + Light): honey-gold quartz, white-hot facets
	Crystal = {
		Primary = Color3.fromRGB(255, 196, 104), -- honey quartz
		Secondary = Color3.fromRGB(255, 234, 180), -- pale gold facets
		Core = Color3.fromRGB(255, 252, 238),
		Light = Color3.fromRGB(255, 208, 128),
		Dark = Color3.fromRGB(86, 60, 34), -- the rock it grows out of
	},
	-- Ink (Water + Shadow): glossy blue-black ink with a cold indigo sheen
	Ink = {
		Primary = Color3.fromRGB(58, 50, 118), -- indigo sheen
		Secondary = Color3.fromRGB(118, 110, 196), -- the gloss highlight
		Core = Color3.fromRGB(200, 204, 240),
		Light = Color3.fromRGB(90, 80, 170),
		Dark = Color3.fromRGB(7, 7, 12), -- the ink itself
	},
	-- Healing Spring (Water + Light): clear bright spring water lit gold from inside
	HealingSpring = {
		Primary = Color3.fromRGB(96, 206, 255), -- bright spring water
		Secondary = Color3.fromRGB(205, 244, 255), -- pale water
		Core = Color3.fromRGB(255, 255, 242), -- white light
		Light = Color3.fromRGB(255, 226, 150), -- the warm glow in it
		Dark = Color3.fromRGB(18, 58, 88), -- deep water
	},
	-- Eclipse (Shadow + Light): a black disc with a white-gold corona
	Eclipse = {
		Primary = Color3.fromRGB(255, 212, 124), -- gold corona
		Secondary = Color3.fromRGB(255, 240, 205), -- pale corona
		Core = Color3.fromRGB(255, 255, 250),
		Light = Color3.fromRGB(255, 222, 150),
		Dark = Color3.fromRGB(8, 7, 14), -- the dark disc / the darkness
	},
	-- ===== Rare Reactions: Fire (Combo rule 2: "a new element with its own look"). Used by their signature spells
	-- (Fx/Steam, Plasma, Firestorm, Lava, Geyser, DarkFlame, SolarFlare). No pink (W-027). =====
	-- Steam (Fire + Frost): white scalding vapour with a hot orange glow inside it
	Steam = {
		Primary = Color3.fromRGB(255, 160, 96), -- the heat glowing inside the steam
		Secondary = Color3.fromRGB(236, 232, 226), -- white vapour
		Core = Color3.fromRGB(255, 252, 244),
		Light = Color3.fromRGB(255, 186, 130),
		Dark = Color3.fromRGB(96, 92, 90), -- grey vapour shadow
	},
	-- Plasma (Fire + Lightning): white-hot ball, amber fire and pale electric-yellow arcs
	Plasma = {
		Primary = Color3.fromRGB(255, 140, 36), -- amber fire
		Secondary = Color3.fromRGB(255, 236, 140), -- electric pale yellow arcs
		Core = Color3.fromRGB(255, 255, 238),
		Light = Color3.fromRGB(255, 176, 80),
		Dark = Color3.fromRGB(40, 28, 44), -- storm soot
	},
	-- Firestorm (Fire + Wind): deep orange flame whipped into grey ash and dust
	Firestorm = {
		Primary = Color3.fromRGB(255, 92, 28), -- deep orange
		Secondary = Color3.fromRGB(255, 196, 110), -- flame tongues
		Core = Color3.fromRGB(255, 244, 214),
		Light = Color3.fromRGB(255, 124, 48),
		Dark = Color3.fromRGB(78, 68, 62), -- ash and dust
	},
	-- Lava (Fire + Earth): molten red-orange under black basalt crust
	Lava = {
		Primary = Color3.fromRGB(255, 78, 12), -- molten red-orange
		Secondary = Color3.fromRGB(255, 158, 40), -- bright lava
		Core = Color3.fromRGB(255, 228, 160),
		Light = Color3.fromRGB(255, 104, 30),
		Dark = Color3.fromRGB(34, 26, 22), -- basalt crust
	},
	-- Geyser (Fire + Water): bright boiling water, white foam and steam (orange heat accents in the look)
	Geyser = {
		Primary = Color3.fromRGB(80, 170, 245), -- hot clear water
		Secondary = Color3.fromRGB(222, 240, 252), -- foam and steam
		Core = Color3.fromRGB(255, 255, 255),
		Light = Color3.fromRGB(150, 205, 255),
		Dark = Color3.fromRGB(16, 48, 82), -- deep water
	},
	-- Dark Flame (Fire + Shadow): black fire with a cold violet edge (violet, never pink)
	DarkFlame = {
		Primary = Color3.fromRGB(108, 52, 200), -- violet flame edge
		Secondary = Color3.fromRGB(160, 112, 236), -- pale violet tongues
		Core = Color3.fromRGB(222, 206, 255),
		Light = Color3.fromRGB(118, 70, 222),
		Dark = Color3.fromRGB(8, 5, 14), -- the black fire itself
	},
	-- Solar Flare (Fire + Light): white-gold sunfire
	SolarFlare = {
		Primary = Color3.fromRGB(255, 168, 46), -- sun orange-gold
		Secondary = Color3.fromRGB(255, 226, 128), -- gold
		Core = Color3.fromRGB(255, 255, 242),
		Light = Color3.fromRGB(255, 200, 110),
		Dark = Color3.fromRGB(110, 58, 20), -- burnt umber
	},
	-- ===== Rare Reactions: Frost (Combo rule 2: "a new element with its own look"). Used by their signature spells
	-- (Fx/CrystalShock, Blizzard, Glacier, FreezeBlock, Frostbite, Prism). No pink (W-027). =====
	-- Crystal Shock (Frost + Lightning): clear ice with pale electric yellow-white current in it
	CrystalShock = {
		Primary = Color3.fromRGB(140, 215, 255), -- ice cyan
		Secondary = Color3.fromRGB(255, 240, 150), -- pale electric gold (the current)
		Core = Color3.fromRGB(255, 255, 245),
		Light = Color3.fromRGB(170, 225, 255),
		Dark = Color3.fromRGB(24, 38, 70), -- cold storm blue
	},
	-- Blizzard (Frost + Wind): white driven snow with pale blue shadows and a grey storm
	Blizzard = {
		Primary = Color3.fromRGB(185, 222, 245), -- pale snow blue
		Secondary = Color3.fromRGB(240, 248, 255), -- white snow
		Core = Color3.fromRGB(255, 255, 255),
		Light = Color3.fromRGB(200, 230, 250),
		Dark = Color3.fromRGB(72, 88, 108), -- grey storm cloud
	},
	-- Glacier (Frost + Earth): deep old glacier ice, teal-blue, with dark rock-grey under it
	Glacier = {
		Primary = Color3.fromRGB(70, 168, 220), -- deep glacier blue
		Secondary = Color3.fromRGB(180, 235, 250), -- pale ice
		Core = Color3.fromRGB(240, 252, 255),
		Light = Color3.fromRGB(110, 190, 235),
		Dark = Color3.fromRGB(22, 40, 58), -- cold rock / deep ice
	},
	-- Freeze (Frost + Water): water turning to ice, a clean bright blue (the Freeze status keeps Frost's look)
	Freeze = {
		Primary = Color3.fromRGB(90, 180, 255), -- freezing water blue
		Secondary = Color3.fromRGB(200, 238, 255), -- pale ice
		Core = Color3.fromRGB(245, 252, 255),
		Light = Color3.fromRGB(120, 200, 255),
		Dark = Color3.fromRGB(12, 40, 80), -- deep water
	},
	-- Frostbite (Frost + Shadow): near-black cold mist with a pale ice-blue edge
	Frostbite = {
		Primary = Color3.fromRGB(96, 128, 205), -- cold indigo-blue glow
		Secondary = Color3.fromRGB(175, 205, 240), -- pale ice edge
		Core = Color3.fromRGB(225, 238, 255),
		Light = Color3.fromRGB(105, 135, 210),
		Dark = Color3.fromRGB(8, 11, 22), -- the mist: almost black
	},
	-- Prism (Frost + Light): clear ice that splits white light into cyan and gold beams
	Prism = {
		Primary = Color3.fromRGB(150, 228, 255), -- ice cyan
		Secondary = Color3.fromRGB(255, 236, 185), -- warm gold light
		Core = Color3.fromRGB(255, 255, 250),
		Light = Color3.fromRGB(255, 232, 175),
		Dark = Color3.fromRGB(30, 50, 80), -- the cold shadow under it
	},
	-- ===== Rare Reactions: Lightning / Wind (Combo rule 2: "a new element with its own look"). Used by their
	-- signature spells (Fx/Storm, Magnet, ChainShock, BlackThunder, Laser, Sandstorm, Hurricane, Smoke, Aurora).
	-- No pink (W-027). =====
	-- Storm (Lightning + Wind): steel-blue storm light in a slate-grey thundercloud
	Storm = {
		Primary = Color3.fromRGB(140, 190, 245), -- steel-blue lightning
		Secondary = Color3.fromRGB(215, 235, 255), -- pale electric white-blue
		Core = Color3.fromRGB(250, 253, 255),
		Light = Color3.fromRGB(150, 195, 255),
		Dark = Color3.fromRGB(38, 44, 58), -- the slate thundercloud
	},
	-- Magnet (Lightning + Earth): deep cobalt magnetic current on dark lodestone iron
	Magnet = {
		Primary = Color3.fromRGB(70, 120, 255), -- cobalt field
		Secondary = Color3.fromRGB(165, 200, 255), -- pale current
		Core = Color3.fromRGB(238, 245, 255),
		Light = Color3.fromRGB(90, 140, 255),
		Dark = Color3.fromRGB(30, 30, 36), -- lodestone iron
	},
	-- Chain Shock (Lightning + Water): bright aqua current running through water
	ChainShock = {
		Primary = Color3.fromRGB(60, 215, 255), -- aqua current
		Secondary = Color3.fromRGB(185, 245, 255), -- spray and pale arcs
		Core = Color3.fromRGB(240, 253, 255),
		Light = Color3.fromRGB(80, 200, 255),
		Dark = Color3.fromRGB(10, 40, 70), -- deep water
	},
	-- Black Thunder (Lightning + Shadow): near-black lightning with a cold violet rim (violet, never pink)
	BlackThunder = {
		Primary = Color3.fromRGB(120, 80, 230), -- violet rim of the black bolt
		Secondary = Color3.fromRGB(185, 170, 255), -- pale cold-violet arcs
		Core = Color3.fromRGB(228, 222, 255),
		Light = Color3.fromRGB(120, 90, 230),
		Dark = Color3.fromRGB(8, 6, 14), -- the black channel and the mark
	},
	-- Laser (Lightning + Light): a red plasma blade, white-hot core, black edge (owner 2026-12-10: "red preferably
	-- with black outlines"; deep red, never pink/magenta)
	Laser = {
		Primary = Color3.fromRGB(225, 18, 12), -- deep red body
		Secondary = Color3.fromRGB(255, 70, 35), -- hot red, a touch of orange (not pink)
		Core = Color3.fromRGB(255, 236, 225), -- white-hot core
		Light = Color3.fromRGB(255, 45, 25),
		Dark = Color3.fromRGB(16, 2, 2), -- the black sheath and the scorch
	},
	-- Sandstorm (Wind + Earth): ochre sand driven by grey wind
	Sandstorm = {
		Primary = Color3.fromRGB(205, 160, 95), -- ochre sand
		Secondary = Color3.fromRGB(235, 205, 150), -- pale sand haze
		Core = Color3.fromRGB(255, 240, 210),
		Light = Color3.fromRGB(230, 180, 110),
		Dark = Color3.fromRGB(80, 60, 40), -- the dark dust inside it
	},
	-- Hurricane (Wind + Water): sea-grey water whipped white
	Hurricane = {
		Primary = Color3.fromRGB(70, 150, 200), -- sea blue-grey
		Secondary = Color3.fromRGB(205, 232, 245), -- foam and spray
		Core = Color3.fromRGB(245, 252, 255),
		Light = Color3.fromRGB(110, 175, 215),
		Dark = Color3.fromRGB(26, 46, 62), -- storm sea
	},
	-- Smoke (Wind + Shadow): thick charcoal smoke with a faint cold violet sheen
	Smoke = {
		Primary = Color3.fromRGB(120, 112, 150), -- violet-grey sheen
		Secondary = Color3.fromRGB(185, 182, 200), -- pale smoke edge
		Core = Color3.fromRGB(228, 226, 238),
		Light = Color3.fromRGB(130, 120, 165),
		Dark = Color3.fromRGB(22, 22, 28), -- the smoke itself
	},
	-- Aurora (Wind + Light): northern-lights green and cyan ribbons (no pink)
	Aurora = {
		Primary = Color3.fromRGB(80, 245, 170), -- aurora green
		Secondary = Color3.fromRGB(150, 235, 255), -- cyan upper edge
		Core = Color3.fromRGB(235, 255, 245),
		Light = Color3.fromRGB(110, 240, 190),
		Dark = Color3.fromRGB(14, 40, 48), -- night sky teal
	},
}

-- Hit reaction for a spell:
--   Push     horizontal speed (studs/s) the victim is thrown away from the hit
--   Up       upward speed (studs/s)
--   Tumble   how a knocked-down body flies: "Flip" (head over heels: launches), "Blast" (thrown back,
--            tumbling), "Spin" (spun round like a top: wind, water), "Roll" (rolled along the ground: dash)
-- Reaction  what the body does when hit but still standing (client/HitPose.luau): "Flinch", "Stagger",
--           "Shock" (lightning convulsion), "Frozen" (stiff shiver), "Burn" (swatting at flames), "Yank"
--           (dragged forward), "Soaked" (arms up against the water). Looks only; the server decides the hit.
--   Ragdoll  seconds the victim stays down ON THE GROUND, counted from landing (W-030: 1-2 s;
--            0 = only a shove, the victim stays on their feet)
--   PushTime seconds the shove keeps pushing when not ragdolled

-- Charging (W-037, owner 2026-12-09): every attack spell charges at its Source for its WindUp before it is
-- released. A hit that lands during the charge cancels the cast; the spell is then ready again after
-- InterruptCooldown seconds instead of its full cooldown. Block (a timed deflect, W-032) has no charge.
Spells.Charge = {
	InterruptCooldown = 2, -- PLACEHOLDER
}

-- Status effects an Element adds when it is mixed into a combo (Wizard Combo Spells §2; server:
-- StatusService). A combo spell names its effect with Effect = "...". Every number is a PLACEHOLDER (W-015).
Spells.Effects = {
	Burn = { Ticks = 3, Every = 1, Damage = 2 }, -- Fire: 2 damage each second for 3 s
	-- Fire Reactions (Rare, Wizard Combo Spells §4): Burn with other numbers (StatusService.burn). PLACEHOLDER
	LongBurn = { Ticks = 7, Every = 1, Damage = 2 }, -- Dark Flame: "burns for longer" (7 s instead of 3)
	StrongBurn = { Ticks = 3, Every = 0.75, Damage = 4 }, -- Lava: twice the damage, a little faster
	Slow = { Time = 2.5, SpeedScale = 0.55 }, -- Frost: walk at 55% speed for 2.5 s
	-- Earth / Water / Shadow Reactions (Rare, Combo Spells §4; StatusService). PLACEHOLDER
	StrongSlow = { Time = 3, SpeedScale = 0.35 }, -- Mud "slows heavily": 35% speed for 3 s (Slow with other numbers)
	Root = { Time = 1.5, Immune = 2.5 }, -- Sinkhole: feet stuck 1.5 s (can still cast), then can't be rooted for 2.5 s
	Soaked = { Time = 5 }, -- Water: wet for 5 s (sets up Frost and Lightning reactions later)
	Knockback = { Scale = 1.6, UpScale = 1.2 }, -- Wind: the hit pushes 60% harder
	Launch = { Up = 55, Ragdoll = 1.25 }, -- Earth: the hit also throws the target up
	-- Lightning: "very short freeze, kept short, no stun-lock": legs locked 0.5 s, then can't be shocked again
	-- for 1.5 s (so a wall or orb can't keep you stuck). The hit's push still lands. PLACEHOLDER
	Shock = { Time = 0.5, Immune = 1.5 },
	Freeze = { Time = 1.5, Immune = 2 }, -- W-040 (Ice Wall): frozen in ice, can't move for 1.5 s, then can't be frozen again for 2 s. PLACEHOLDER
	-- Shadow: "screen goes dark briefly" (Combo Spells §2). The victim's own screen darkens (client/ShadowVision.luau,
	-- the same darkness as inside a Shadow Cloud, a little deeper) for Time s; a new Blind restarts the timer.
	-- Darkness = how far the screen's brightness drops (Shadow Cloud's is 0.55). PLACEHOLDER
	Blind = { Time = 1.5, Darkness = 0.8 },
	-- Dazzle (Flash, owner 2026-12-10: "blinds anyone for 1-2 seconds after getting hit... whiten out the middle like it
	-- would in real life"): the victim's own screen whites out in the middle (a soft white bloom over the centre,
	-- clear toward the edges, client/ShadowVision.luau) and fades out over Time s; a new Dazzle restarts it.
	-- Strength = how opaque the white centre is at its peak (0..1). PLACEHOLDER
	Dazzle = { Time = 1.5, Strength = 0.95 },
	-- Light: "caster heals a small part of the damage dealt" (Combo Spells §2; W-034: small heals only, never a full
	-- heal). Each real hit gives the caster Share x the damage back, at most Max HP per hit. PLACEHOLDER
	Heal = { Share = 0.3, Max = 4 },
	-- Lightning + Wind Reactions (Rare, Combo Spells §2 "Reactions only"; StatusService). PLACEHOLDER
	-- Pull: "dragged toward a point" for Time s at up to Speed studs/s, stopping StopAt studs from it (each spell may
	-- pass its own numbers: Magnet, Hurricane). Speed: "caster moves faster for a moment" (Aurora): walk SpeedScale x.
	Pull = { Time = 1.2, Speed = 22, StopAt = 3 },
	Speed = { Time = 4, SpeedScale = 1.45 },
}

Spells.List = {
	-- ===== Legendaries (vault W-059, W-063 – W-067; design: Wizard Legendary Abilities.md) =====
	-- Category "Ultimate": the single Legendary / Mythic slot on G (Config.Ultimate), cast when the meter is full.
	-- The caster can't be hurt while casting (ImmuneTime s); hits ignore the down-shield but one cast deals at most
	-- Config.Ultimate.DamageCapPerCast to one player.
	-- A1 Seraph's Verdict (Angel, greatsword, area clear): rise, gold warning ring, dive, a rock wave racing from
	-- the centre to the edge (server Forms/SeraphVerdict.luau, client Fx/SeraphsVerdict.luau). Stage 2 = how it
	-- plays; stage 3 = its look (sword, wings, halo, Blender rock). All numbers PLACEHOLDER.
	SeraphsVerdict = {
		DisplayName = "Seraph's Verdict",
		Summary = "Rise on light wings and drive a giant sword down: a ring of light blasts everyone inside.", -- one line for the test Legendary picker (client/LegendPicker.luau)
		Icon = "⚔️",
		Category = "Ultimate",
		Legendary = "Angel",
		Form = "SeraphVerdict",
		Pose = "Legendary", -- no CastPose: its own full-body animation (client LegendAnim + LegendClips.Seraph)
		Source = "Ground",
		Element = "Light",
		Cooldown = 1, -- the meter is the real gate
		-- Owner 2026-12-13: the whole cast 1-2 s longer, with more time to run out of the ring. Impact now 3.07 s after
		-- the press (was 1.65); the warning ring shows 2.17 s before it (was 1.25). PLACEHOLDER
		WindUp = 0.9, -- the sword is summoned: hand raised to the sky, light gathers, the sword forms, a flourish
		RiseTime = 1.0, -- up into the air, arms and wings spread; the warning ring shows from here
		RiseHeight = 12, -- studs
		HoverTime = 0.95, -- sword raised overhead in both hands, energy swirling, coiling for the dive
		DiveTime = 0.22, -- down onto the ring's centre with an overhead swing
		Busy = 3.4, -- after the charge: rise + hover + dive + wave + the kneeling landing and getting up
		ImmuneTime = 3.9, -- seconds the caster can't be touched from the press (W-064): charge to end of wave
		Radius = 26, -- studs: the gold ring
		InnerRadius = 10, -- studs: Damage inside, EdgeDamage outside
		Damage = 28, -- W-065 (never above 35)
		EdgeDamage = 22,
		HitHeight = 10, -- studs above the ground the wave still reaches (a jump doesn't dodge it)
		WaveTime = 0.45, -- seconds for the wave to race from the centre to the edge (W-066)
		RockStay = 4, -- seconds the risen rock stays (W-066)
		Knockback = { Push = 200, Up = 64, Ragdoll = 2.0, Tumble = "Flip", PushTime = 0 }, -- ~20-30 studs back
		Reaction = "Flinch",
	},
	-- Legendary D1 (vault Wizard Legendary Abilities.md "Legendary 2", W-068): Demon, black-iron war scythe, group pull.
	-- The caster floats, a dark circle warns, a full-turn sweep closes a wave from the edge to the centre that yanks
	-- everyone it passes in to the caster, then the scythe is driven into the ground: the reap. All PLACEHOLDER.
	ReapersHarvest = {
		DisplayName = "Reaper's Harvest",
		Summary = "Float up as a smoke demon, sweep the scythe to pull everyone in, then reap them into the air.", -- one line for the test Legendary picker (client/LegendPicker.luau)
		Icon = "🌑",
		Category = "Ultimate",
		Legendary = "Demon",
		Form = "ReaperHarvest",
		Pose = "Legendary", -- its own full-body animation (client LegendAnim + LegendClips.Reaper)
		Source = "Ground",
		Element = "Shadow",
		Cooldown = 1, -- the meter is the real gate
		WindUp = 0.9, -- smoke and molten iron pour up into the hands and harden into the scythe
		RiseTime = 0.8, -- float up, smoke wings unfold; the dark circle shows from here (2 s before the sweep)
		RiseHeight = 4, -- studs
		HoverTime = 1.2, -- the scythe drawn back, coiling; ash and wisps spiral in
		SweepTime = 0.5, -- the full-turn sweep: the wave closes from Radius to the centre in this time
		ReapDelay = 0.35, -- after the sweep: down and the scythe into the ground (the yanked land meanwhile)
		Busy = 3.4, -- after the charge: rise + hover + sweep + reap + getting up
		ImmuneTime = 4.6, -- from the press to just after the reap (W-064)
		Radius = 28, -- studs: the dark circle
		PullStop = 4, -- studs from the centre a yanked body lands
		PullFlight = 0.45, -- seconds a yanked body flies
		PullDamage = 6, -- W-065: yank + reap stay at 30, under the 35 cap
		ReapRadius = 10, -- studs: the reap hits everything this close to the centre
		Damage = 24, -- the reap
		HitHeight = 10, -- studs above the ground the wave still reaches
		LeftoverStay = 4, -- seconds the ash spiral and red cracks stay (W-066)
		Knockback = { Push = 40, Up = 75, Ragdoll = 1.8, Tumble = "Flip", PushTime = 0 }, -- the reap: up and a bit out
		Reaction = "Flinch",
	},
	-- ===== Legendary batch 1 (W-069; vault Wizard Legendary Abilities.md "Batch 1"). All numbers PLACEHOLDER =====
	-- A2 Heaven's Lance (Angel, spear of light, long-range snipe): the point under the mouse at the press is locked;
	-- a blue-white circle warns there; the spear is thrown and strikes it (server Forms/HeavensLance.luau, client
	-- Fx/HeavensLance.luau).
	HeavensLance = {
		DisplayName = "Heaven's Lance",
		Summary = "Aim a spear of light at a far spot, throw it, and a huge bolt strikes there.", -- one line for the test Legendary picker (client/LegendPicker.luau)
		Icon = "🔱",
		Category = "Ultimate",
		Legendary = "Angel",
		Form = "HeavensLance",
		Pose = "Legendary", -- its own full-body animation (client LegendAnim + LegendClips.Lance)
		Source = "Ground",
		Element = "Light",
		Cooldown = 1,
		WindUp = 0.8, -- lightning into the raised hand, the spear forms, wings and visor
		AimTime = 1.5, -- the target circle shows; the caster aims and draws back (the warning: 1.75 s with the flight)
		FlightTime = 0.25, -- the spear's flight to the circle
		ArcHeight = 14, -- studs the spear's flight rises in the middle
		Busy = 2.6, -- after the charge: aim + flight + the follow-through
		ImmuneTime = 3.0, -- from the press to just after the strike (W-064)
		MinRange = 20, -- studs: a closer aim is pushed out to this
		MaxRange = 140, -- studs: a further aim is pulled in to this
		Radius = 9, -- studs: the strike circle
		Damage = 30, -- one big hit (W-065: never above 35)
		HitHeight = 12, -- studs above the ground the strike still reaches
		LeftoverStay = 4, -- seconds the crater glow and the fading light pillar stay (W-066)
		Knockback = { Push = 14, Up = 58, Ragdoll = 1.4, Tumble = "Flip", PushTime = 0 }, -- a small knock-up
		Reaction = "Flinch",
	},
	-- D4 Cleaver of Ruin (Demon, great axe, divide the arena): a glowing line races forward along the aim; the axe is
	-- chopped into the ground; the fissure tears along the line hitting those on it, and a lava wall rises along it
	-- that nobody can cross for WallStay s (server Forms/CleaverRuin.luau, client Fx/CleaverOfRuin.luau).
	CleaverOfRuin = {
		DisplayName = "Cleaver of Ruin",
		Summary = "Chop a great axe into the ground: a fissure tears forward and a lava wall splits the arena.", -- one line for the test Legendary picker (client/LegendPicker.luau)
		Icon = "🪓",
		Category = "Ultimate",
		Legendary = "Demon",
		Form = "CleaverRuin",
		Pose = "Legendary", -- LegendClips.Cleaver
		Source = "Ground",
		Element = "Fire",
		Cooldown = 1,
		WindUp = 0.9, -- magma pours up into the hands and cools into the axe; ram horns
		WarnTime = 1.3, -- the line races out and glows; the axe raised overhead
		ChopTime = 0.25, -- a small leap and the chop into the ground
		TearTime = 0.4, -- the fissure races from the caster to the line's end
		Busy = 2.9, -- after the charge
		ImmuneTime = 3.2,
		Length = 60, -- studs of the line
		Width = 7, -- studs: the line's width (hit: within Width / 2 + 1 of its middle)
		Start = 4, -- studs in front of the caster the line starts
		Damage = 26,
		HitHeight = 10,
		WallHeight = 12, -- studs (the wall mesh is 12 high, 6 long, 3 thick per segment)
		WallThick = 3,
		WallRise = 0.3, -- seconds a wall segment takes to rise once the tear has passed it
		WallStay = 4, -- seconds it stands (W-066), then cools, cracks and sinks
		Knockback = { Push = 70, Up = 55, Ragdoll = 1.6, Tumble = "Flip", PushTime = 0 }, -- sideways off the line
		Reaction = "Flinch",
	},
	-- A4 Throne Hammer (Angel, warhammer, engage / gap-closer): the point under the mouse is locked; a landing ring
	-- warns there; the caster leaps and flies to it and slams down; a wave from the centre stuns everyone in the ring
	-- (server Forms/ThroneHammer.luau, client Fx/ThroneHammer.luau). The caster ends the cast at the landing point.
	ThroneHammer = {
		DisplayName = "Throne Hammer",
		Summary = "Leap to a spot with a storm hammer and slam down: a shockwave stuns everyone in the ring.", -- one line for the test Legendary picker (client/LegendPicker.luau)
		Icon = "🔨",
		Category = "Ultimate",
		Legendary = "Angel",
		Form = "ThroneHammer",
		Pose = "Legendary", -- LegendClips.Hammer
		Source = "Ground",
		Element = "Lightning",
		Cooldown = 1,
		WindUp = 0.8, -- storm light gathers, the hammer forms with a thunder crack; wings and storm halo
		CrouchTime = 0.25, -- a crouch before the leap; the landing ring shows from here
		FlightTime = 1.3, -- the leap to the ring
		ApexHeight = 24, -- studs above the higher end the leap rises
		Busy = 2.5, -- after the charge
		ImmuneTime = 2.9,
		MinRange = 15,
		MaxRange = 80,
		Radius = 14, -- studs: the landing ring
		WaveTime = 0.3, -- seconds the wave races from the centre to the edge (W-066)
		Damage = 24,
		StunTime = 1.2, -- seconds the legs are locked (can't walk or jump, can still cast)
		HitHeight = 10,
		LeftoverStay = 4,
		Reaction = "Flinch",
	},
	-- D3 Infernal Frenzy (Demon, twin blades, assassin): up to MaxTargets enemies in Reach that the caster can see are
	-- marked; the caster dashes from one to the next, slashing each once, then dashes back (server
	-- Forms/InfernalFrenzy.luau, client Fx/InfernalFrenzy.luau). A target out of Reach of the start when their turn
	-- comes is skipped.
	InfernalFrenzy = {
		DisplayName = "Infernal Frenzy",
		Summary = "Mark up to 5 enemies nearby, dash to each with twin fire blades, then dash back.", -- one line for the test Legendary picker (client/LegendPicker.luau)
		Icon = "🗡️",
		Category = "Ultimate",
		Legendary = "Demon",
		Form = "InfernalFrenzy",
		Pose = "Legendary", -- LegendClips.Frenzy
		Source = "Ground",
		Element = "Fire",
		Cooldown = 1,
		WindUp = 0.7, -- fire up both arms hardens into the blades; horns, a tail of fire
		MarkTime = 1.0, -- the marks over the targets and the reach ring; a low crouch
		DashTime = 0.16, -- seconds per dash
		SlashTime = 0.12, -- seconds held after each slash
		ReturnTime = 0.25, -- the dash back to the start
		Busy = 3.2, -- after the charge (enough for MaxTargets)
		ImmuneTime = 3.5,
		Reach = 40, -- studs from the start point
		MaxTargets = 5,
		StopShort = 2.5, -- studs short of the target a dash stops
		Damage = 26, -- each target once (W-065)
		HitHeight = 12,
		Knockback = { Push = 50, Up = 38, Ragdoll = 1.2, Tumble = "Flip", PushTime = 0 }, -- knocked aside
		Reaction = "Flinch",
	},
	-- ===== Legendary batch 2 (W-070): vault Wizard Legendary Abilities.md "Batch 2". All numbers PLACEHOLDER =====
	-- D2 Chains of the Abyss (Demon, chains, lockdown): red cracks spread over a circle at the point under the mouse;
	-- black chains burst up and bind everyone inside (rooted, can still cast), then drag them down (server
	-- Forms/ChainsAbyss.luau, client Fx/ChainsOfTheAbyss.luau).
	ChainsOfTheAbyss = {
		DisplayName = "Chains of the Abyss",
		Summary = "Red cracks spread at a spot; chains burst up, root everyone inside, then drag them down.", -- one line for the test Legendary picker (client/LegendPicker.luau)
		Icon = "⛓️",
		Category = "Ultimate",
		Legendary = "Demon",
		Form = "ChainsAbyss",
		Pose = "Legendary", -- LegendClips.Chains
		Source = "Ground",
		Element = "Earth",
		Cooldown = 1,
		WindUp = 0.8, -- red cracks at the feet, chains coil up the arms; horns
		WarnTime = 1.4, -- the cracks spread over the circle; chained fists raised (the warning)
		DragDelay = 1.2, -- seconds from the bind to the drag down
		Busy = 3.2, -- after the charge: warning + bind + drag + a settle
		ImmuneTime = 3.6, -- from the press to just after the drag (W-064)
		MinRange = 12,
		MaxRange = 45,
		Radius = 15, -- studs: the cracked circle
		BindDamage = 8, -- the chains wrapping (a small hit)
		RootTime = 1.6, -- seconds rooted (can't walk or jump, can still cast)
		DragDamage = 20, -- the drag down (28 in all, W-065)
		HitHeight = 10,
		DragKnock = { Push = 4, Up = 0, Ragdoll = 1.0, PushTime = 0 }, -- the drag: knocked flat, not thrown (the bind
		-- itself has no push: no Knockback on this spell)
		LeftoverStay = 4,
		Reaction = "Flinch",
	},
	-- A3 Dawnbreaker (Angel, great bow, zone denial): a volley loosed at the sky; light arrows rain into a circle at
	-- the point under the mouse for RainTime s, a small hit every TickEvery s to anyone inside (server
	-- Forms/Dawnbreaker.luau, client Fx/Dawnbreaker.luau). The caster is free once the volley is loosed.
	Dawnbreaker = {
		DisplayName = "Dawnbreaker",
		Summary = "Loose a volley at the sky: light arrows rain on a big circle for a few seconds.", -- one line for the test Legendary picker (client/LegendPicker.luau)
		Icon = "🏹",
		Category = "Ultimate",
		Legendary = "Angel",
		Form = "Dawnbreaker",
		Pose = "Legendary", -- LegendClips.Dawn
		Source = "Ground",
		Element = "Light",
		Cooldown = 1,
		WindUp = 0.8, -- dawn light, the bow draws itself out of light lines; light-line wings, a sun disc
		DrawTime = 1.0, -- the circle shows; the bow drawn up at the sky; loosed at the end
		Busy = 1.25, -- after the charge: the draw and the loose (then free while it rains)
		ImmuneTime = 2.0, -- from the press to the loose (W-064)
		MinRange = 20,
		MaxRange = 100,
		Radius = 18, -- studs: the rain circle
		RainTime = 3.5, -- seconds the arrows fall
		TickEvery = 0.5, -- seconds between hits
		TickDamage = 5, -- each hit (7 at most: 35, W-065)
		HitHeight = 14,
		LeftoverStay = 2,
		Reaction = "Flinch",
	},
	-- D5 Brimstone Trident (Demon, trident, launcher): a ring of steaming vents cracks open at the point under the
	-- mouse; the trident is driven into the ground and fire geysers throw everyone inside high into the air (server
	-- Forms/BrimstoneTrident.luau, client Fx/BrimstoneTrident.luau).
	BrimstoneTrident = {
		DisplayName = "Brimstone Trident",
		Summary = "A ring of steaming vents cracks open; fire geysers throw everyone inside high into the air.", -- one line for the test Legendary picker (client/LegendPicker.luau)
		Icon = "🔱",
		Category = "Ultimate",
		Legendary = "Demon",
		Form = "BrimstoneTrident",
		Pose = "Legendary", -- LegendClips.Trident
		Source = "Ground",
		Element = "Fire",
		Cooldown = 1,
		WindUp = 0.8, -- lava drips upward into the hand and hardens into the trident; a crown of horns
		WarnTime = 1.3, -- the vents crack open and steam, brighter toward the blast; the trident raised
		Busy = 1.9, -- after the charge: the warning, the plunge and a hold
		ImmuneTime = 2.5, -- from the press to just after the eruption (W-064)
		MinRange = 14,
		MaxRange = 50,
		Radius = 12, -- studs: the ring of vents
		Damage = 22,
		HitHeight = 10,
		Knockback = { Push = 6, Up = 95, Ragdoll = 2.0, Tumble = "Flip", PushTime = 0 }, -- thrown high, helpless
		LeftoverStay = 4,
		Reaction = "Flinch",
	},
	-- A6 Choir of Blades (Angel, a ring of feather-swords, multi-target): the caster rises; up to MaxTargets bodies
	-- within Reach that the caster can see are marked, then one blade flies at each (server Forms/ChoirBlades.luau,
	-- client Fx/ChoirOfBlades.luau). A target behind a wall at the launch: the blade strikes the wall.
	ChoirOfBlades = {
		DisplayName = "Choir of Blades",
		Summary = "Rise with a ring of feather-swords; up to 4 enemies you can see are marked, then each is struck.", -- one line for the test Legendary picker (client/LegendPicker.luau)
		Icon = "🪶",
		Category = "Ultimate",
		Legendary = "Angel",
		Form = "ChoirBlades",
		Pose = "Legendary", -- LegendClips.Choir
		Source = "Ground",
		Element = "Light",
		Cooldown = 1,
		WindUp = 0.8, -- the caster rises; the blades form one by one in a ring behind them
		MarkTime = 1.2, -- the marks over the targets; the ring turns faster
		FlightTime = 0.35, -- a blade's flight to its target
		Busy = 2.0, -- after the charge: the marks, the launch and a settle
		ImmuneTime = 2.5, -- from the press to just after the blades land (W-064)
		Rise = 3, -- studs the caster floats up
		Reach = 50,
		MaxTargets = 4,
		Damage = 28,
		HitHeight = 12,
		Knockback = { Push = 40, Up = 25, Ragdoll = 1.0, Tumble = "Blast", PushTime = 0 },
		Reaction = "Flinch",
	},
	-- ===== Legendary batch 3 (W-071): vault Wizard Legendary Abilities.md "Batch 3". All numbers PLACEHOLDER =====
	-- A7 Halo of Judgement (Angel, a giant saw-toothed halo thrown like a chakram): a white line warns along the aim;
	-- the halo flies out, hangs, and comes back to the caster, cutting through walls and everyone on its line both
	-- ways (server Forms/HaloJudgement.luau, client Fx/HaloOfJudgement.luau).
	HaloOfJudgement = {
		DisplayName = "Halo of Judgement",
		Summary = "Throw a giant blazing halo along a line; it cuts through walls and everyone in its path, then comes back.",
		Icon = "⭕",
		Category = "Ultimate",
		Legendary = "Angel",
		Form = "HaloJudgement",
		Pose = "Legendary", -- LegendClips.Halo
		Source = "Ground",
		Element = "Light",
		Cooldown = 1,
		WindUp = 0.8, -- the halo forms over the head and grows, held overhead
		WarnTime = 1.0, -- the white line along the locked aim; the halo drawn back to throw
		OutTime = 0.55, -- the flight out
		HangTime = 0.15, -- spinning in place at the far end
		BackTime = 0.55, -- the flight back to the caster
		Busy = 2.4, -- after the charge: warn, the flight both ways and a catch
		ImmuneTime = 1.9, -- from the press to the throw (W-064)
		Reach = 70, -- studs along the aim
		Width = 4, -- studs from the line that count as on it
		HitHeight = 8,
		Damage = 14, -- per pass: out and back (28 in all)
		BreakPower = 3, -- what the halo breaks on its line (ArenaBreak.line)
		LineStay = 3, -- s the burnt cut stays on the ground
		Knockback = { Push = 22, Up = 14, Ragdoll = 0.8, Tumble = "Blast", PushTime = 0 }, -- knocked aside
		Reaction = "Flinch",
	},
	-- D6 Hellfire Lash (Demon, a burning bone whip, grab and launch): the nearest player in a narrow cone in front is
	-- lashed, yanked in front of the caster, then launched by a second crack (server Forms/HellfireLash.luau, client
	-- Fx/HellfireLash.luau).
	HellfireLash = {
		DisplayName = "Hellfire Lash",
		Summary = "Crack a burning whip at the nearest enemy in front of you, yank them in, then launch them sky-high.",
		Icon = "🔥",
		Category = "Ultimate",
		Legendary = "Demon",
		Form = "HellfireLash",
		Pose = "Legendary", -- LegendClips.Lash
		Source = "Ground",
		Element = "Fire",
		Cooldown = 1,
		WindUp = 0.7, -- the whip forms; bat wings open; the whip swirls overhead
		AimTime = 1.0, -- a burning aim line to the chosen target
		YankTime = 0.35, -- the target is dragged to YankStop studs in front of the caster
		LaunchDelay = 0.1, -- after the drag: the second crack
		Busy = 2.0,
		ImmuneTime = 1.8, -- from the press to the crack (W-064)
		Reach = 45,
		ConeAngle = 12, -- degrees either side of the aim
		YankStop = 5,
		CrackDamage = 8,
		Damage = 20, -- the launch
		TrailStay = 2.5, -- s the burning line on the ground stays
		Knockback = { Push = 75, Up = 45, Ragdoll = 1.8, Tumble = "Blast", PushTime = 0 }, -- the launch
		Reaction = "Flinch",
	},
	-- A8 Mercy's Radiance (Angel, a sceptre, a wide cone of light): the angel raises the sceptre, a fan of light warns
	-- in front, then a blinding wave sweeps out: everyone in it is hurt, dazzled (white screen) and shoved back; the
	-- caster heals (server Forms/MercyRadiance.luau, client Fx/MercysRadiance.luau).
	MercysRadiance = {
		DisplayName = "Mercy's Radiance",
		Summary = "Raise a sceptre and sweep a wide cone with blinding light: enemies are hurt, blinded and pushed back; you heal.",
		Icon = "🌟",
		Category = "Ultimate",
		Legendary = "Angel",
		Form = "MercyRadiance",
		Pose = "Legendary", -- LegendClips.Mercy
		Source = "Ground",
		Element = "Light",
		Cooldown = 1,
		WindUp = 0.8, -- the sceptre forms in a burst of petals; sky wings open
		WarnTime = 1.2, -- the fan of light on the ground in front, brightening
		WaveTime = 0.3, -- the wave sweeping out to Length
		Busy = 2.2,
		ImmuneTime = 2.1, -- from the press to the wave (W-064)
		Length = 32,
		ConeAngle = 80, -- degrees, full width
		HitHeight = 10,
		Damage = 12,
		DazzleTime = 3, -- s of white screen (ShadowVision's Dazzle, a longer one)
		Heal = 15, -- HP the caster gets back when the wave goes out
		Knockback = { Push = 18, Up = 10, Ragdoll = 0.6, Tumble = "Blast", PushTime = 0 }, -- shoved back
		Reaction = "Flinch",
	},
	-- D7 Pact of Embers (Demon, a cursed dagger, a spreading curse): a thrown dagger brands the first body it hits;
	-- a fuse ring ticks round them, then the brand bursts and hits everyone near them (server Forms/PactEmbers.luau,
	-- client Fx/PactOfEmbers.luau).
	PactOfEmbers = {
		DisplayName = "Pact of Embers",
		Summary = "Throw a cursed dagger; whoever it hits is branded and soon bursts into flame, hurting everyone near them.",
		Icon = "🗡️",
		Category = "Ultimate",
		Legendary = "Demon",
		Form = "PactEmbers",
		Pose = "Legendary", -- LegendClips.Pact
		Source = "Ground",
		Element = "Fire",
		Cooldown = 1,
		WindUp = 0.7, -- the dagger forms in the hand; a horn and a half-mask burn on
		Speed = 110, -- studs/s
		Range = 80,
		HitRadius = 2.5,
		Busy = 0.6, -- after the throw (the caster is free while the fuse burns)
		ImmuneTime = 0.9, -- from the press to just after the throw (W-064)
		MarkDamage = 6,
		FuseTime = 2.2, -- the ticking ring round the branded body
		SpreadRadius = 12, -- the burst: everyone within this of the branded body
		HitHeight = 8,
		Damage = 22, -- the burst (the branded body too)
		Knockback = { Push = 35, Up = 35, Ragdoll = 1.4, Tumble = "Blast", PushTime = 0 }, -- thrown out of the burst
		Reaction = "Flinch",
	},
	-- A5 Aegis Sanctum (Angel, a tower shield and short sword, a dome that stops spells then bursts): vault Wizard
	-- Legendary Abilities.md "Batch 4", W-072 (server Forms/AegisSanctum.luau, client Fx/AegisSanctum.luau). All
	-- numbers PLACEHOLDER.
	AegisSanctum = {
		DisplayName = "Aegis Sanctum",
		Summary = "Plant your shield: a dome of light stops every enemy spell, then shatters and throws everyone back.",
		Icon = "🛡️",
		Category = "Ultimate",
		Legendary = "Angel",
		Form = "AegisSanctum",
		Pose = "Legendary", -- LegendClips.Aegis
		Source = "Ground",
		Element = "Light",
		Cooldown = 1,
		WindUp = 0.8, -- shield and sword form, the wings wrap forward
		RiseTime = 0.4, -- the dome rising from the ground
		HoldTime = 3, -- the dome stands (the caster can't walk; enemy spells are stopped on it)
		GlowTime = 0.8, -- the last part of the hold: the edge glows brighter (the warning)
		Busy = 3.6, -- after the charge: rise, hold and the burst
		ImmuneTime = 1.3, -- from the press until the dome is up (then the dome itself protects, W-034 Dome)
		Radius = 14, -- the dome
		DomeFx = "AegisSanctum", -- a spell it stops splashes on its glass (DeflectService.deflected)
		RiseDamage = 6, -- enemies inside as it rises: hit and shoved out past its edge
		RiseKnock = { Push = 55, Up = 22, Ragdoll = 1, Tumble = "Blast", PushTime = 0 },
		ShoveSpeed = 45, -- an enemy who walks into the dome is pushed back out (no damage)
		BurstRadius = 20,
		HitHeight = 12,
		Damage = 22, -- the burst (28 at most with the rise)
		Knockback = { Push = 75, Up = 40, Ragdoll = 1.6, Tumble = "Blast", PushTime = 0 }, -- thrown out
		Reaction = "Flinch",
	},
	-- D8 Warlord's Flail (Demon, a giant spiked flail, a walking fire whirl): vault Wizard Legendary Abilities.md
	-- "Batch 4", W-072 (server Forms/WarlordFlail.luau, client Fx/WarlordsFlail.luau). All numbers PLACEHOLDER.
	WarlordsFlail = {
		DisplayName = "Warlord's Flail",
		Summary = "Whirl a giant burning flail around you and stride through the arena, smashing everyone it touches.",
		Icon = "⛓️",
		Category = "Ultimate",
		Legendary = "Demon",
		Form = "WarlordFlail",
		Pose = "Legendary", -- LegendClips.Flail
		Source = "Ground",
		Element = "Fire",
		Cooldown = 1,
		WindUp = 0.7, -- horns and a mane of fire grow, the flail forms in both hands
		WhirlTime = 4, -- the walking fire whirl
		SpinTime = 0.6, -- s per turn of the ball
		WalkScale = 0.55, -- the caster's walk speed while whirling (of their normal speed)
		BallRadius = 8, -- how far out the ball circles
		Reach = 10, -- studs from the caster that the whirl hits
		RehitTime = 1, -- the same body can be struck again after this
		SlamTime = 0.4, -- the last slam into the ground in front
		Busy = 4.5, -- after the charge: the whirl and the slam
		ImmuneTime = 0.9, -- the wind-up only: while whirling the caster can be hit (W-064)
		HitHeight = 8,
		Damage = 9, -- each strike (the cap of 35 per cast stops a fourth)
		Knockback = { Push = 60, Up = 30, Ragdoll = 1.2, Tumble = "Spin", PushTime = 0 }, -- knocked aside along the spin
		Reaction = "Flinch",
	},
	-- W-054: Strike alone is a punch on left click (was Arcane Bolt). Category "Basic": its own key, never in a slot.
	-- A punch that lands knocks the target down (W-054, W-055). All numbers PLACEHOLDER.
	Punch = {
		DisplayName = "Punch",
		Icon = "👊",
		Category = "Basic",
		Form = "Punch",
		Source = "RightFist",
		Element = "Arcane",
		Cooldown = 1.2, -- seconds between punches. PLACEHOLDER
		WindUp = 0.12, -- the fist drawn back; a hit during it cancels the punch (W-037). PLACEHOLDER
		Damage = 6, -- PLACEHOLDER
		Range = 6.5, -- studs from the caster's middle to the victim's middle
		ConeAngle = 80, -- degrees in front, full width
		Knockback = { Push = 42, Up = 20, Ragdoll = 1.25, Tumble = "Blast", PushTime = 0 }, -- knocks down
		Reaction = "Flinch",
	},
	-- No longer any Element's own spell (Strike is the Punch now, W-054); kept for crafts that reuse its numbers.
	ArcaneBolt = {
		DisplayName = "Arcane Bolt",
		Icon = "✨",
		Category = "Attack",
		Form = "Bolt",
		Source = "RightHand",
		Element = "Arcane",
		Slot = 1,
		Cooldown = 5, -- 5-10 s per ability (W-029); exact value PLACEHOLDER
		WindUp = 0.3, -- charge time: seconds from the key to the release; a hit during it cancels the cast (W-037). PLACEHOLDER
		Damage = 12, -- PLACEHOLDER (W-025)
		Speed = 150, -- studs/s; visible and dodgeable (Q-W02)
		Range = 180, -- studs before it fizzles
		HitRadius = 2.0, -- studs; how fat the bolt is for hitting
		Knockback = { Push = 50, Up = 24, Ragdoll = 1.25, Tumble = "Blast", PushTime = 0 }, -- knocks down (W-026)
		Reaction = "Flinch", -- how the body reacts when hit standing (client/HitPose.luau)
	},
	WindGust = {
		DisplayName = "Wind Gust",
		Icon = "💨",
		Category = "Attack",
		Form = "Push",
		Source = "BothHands",
		Element = "Wind",
		Slot = 2,
		Cooldown = 7, -- 5-10 s per ability (W-029); exact value PLACEHOLDER
		Damage = 5, -- PLACEHOLDER (W-025)
		WindUp = 0.3, -- charge time: seconds from the key to the release; a hit during it cancels the cast (W-037). PLACEHOLDER
		Range = 26, -- studs in front of the caster
		ConeAngle = 80, -- degrees, full width of the cone
		Knockback = { Push = 95, Up = 28, Ragdoll = 1.5, Tumble = "Spin", PushTime = 0 },
		Reaction = "Stagger", -- how the body reacts when hit standing (client/HitPose.luau)
		FarForce = 0.55, -- force multiplier at the far end of the cone (1 = same everywhere)
	},
	ForceSlam = {
		DisplayName = "Force Slam",
		Icon = "💥",
		Category = "Attack",
		Form = "Slam",
		Source = "Ground",
		Element = "Arcane",
		Slot = 3,
		Cooldown = 10, -- 5-10 s per ability (W-029); exact value PLACEHOLDER
		Damage = 15, -- PLACEHOLDER (W-025)
		WindUp = 0.5, -- charge time: seconds from the key to the release; a hit during it cancels the cast (W-037). PLACEHOLDER
		HopSpeed = 38, -- upward speed of the caster's hop
		Radius = 18, -- studs around the caster
		Knockback = { Push = 55, Up = 70, Ragdoll = 2.0, Tumble = "Flip", PushTime = 0 },
		Reaction = "Flinch", -- how the body reacts when hit standing (client/HitPose.luau)
		EdgeForce = 0.5, -- force multiplier at the edge of the radius
	},
	-- Batch 1a sample spell (SPELL_PLAN.md): Fire cast alone, "short flamethrower blast in front"
	-- (Wizard Base Spells). Burn is only added when Fire is mixed, so Flame Burst itself does not burn.
	FlameBurst = {
		DisplayName = "Flame Burst",
		Icon = "🔥",
		Category = "Attack",
		Form = "Stream", -- a cone in front that keeps hitting while the flames pour out
		Source = "RightHand",
		Element = "Fire",
		Cooldown = 6, -- 5-10 s (W-029); PLACEHOLDER
		WindUp = 0.35, -- charge time: seconds from the key to the release; a hit during it cancels the cast (W-037). PLACEHOLDER
		StreamTime = 0.7, -- seconds the flames pour out
		Ticks = 4, -- hits spread over StreamTime (a target in the cone the whole time takes all of them)
		Damage = 3, -- per tick, so 12 for the full burst. PLACEHOLDER (W-015)
		Range = 20, -- studs in front of the caster
		ConeAngle = 40, -- degrees, full width
		Knockback = { Push = 16, Up = 4, Ragdoll = 0, Tumble = "Blast", PushTime = 0.15 }, -- a shove per tick, no knockdown
		Reaction = "Burn", -- how the body reacts when hit standing (client/HitPose.luau)
	},
	-- ===== Batch 1b (SPELL_PLAN.md): the Early-stage Commons. All numbers PLACEHOLDER (W-015). =====
	-- Frost alone: "3 shards fired in a spread" (Wizard Base Spells). No Slow (combo effect only).
	IceShards = {
		DisplayName = "Ice Shards",
		Icon = "❄️",
		Category = "Attack",
		Form = "Bolt",
		Source = "RightHand",
		Look = "Shard",
		Element = "Frost",
		Cooldown = 6, -- PLACEHOLDER (W-029)
		WindUp = 0.3, -- charge time: seconds from the key to the release; a hit during it cancels the cast (W-037). PLACEHOLDER
		Damage = 4, -- per shard, so 12 if all three hit. PLACEHOLDER
		Count = 3, -- shards per cast
		Spread = 9, -- degrees between neighbouring shards
		Speed = 170, -- studs/s
		Range = 120,
		HitRadius = 1.3,
		Knockback = { Push = 14, Up = 0, Ragdoll = 0, Tumble = "Blast", PushTime = 0.1 }, -- a small flinch per shard
		Reaction = "Frozen", -- how the body reacts when hit standing (client/HitPose.luau)
	},
	-- Earth alone: "pillar bursts up under the target" / Launch (knocks targets up).
	RockPillar = {
		DisplayName = "Rock Pillar",
		Icon = "⛰️",
		Category = "Attack",
		Form = "Pillar",
		Source = "Ground",
		Element = "Earth",
		Cooldown = 8, -- PLACEHOLDER (W-029)
		Damage = 12, -- PLACEHOLDER
		WindUp = 0.4, -- charge time: seconds from the key to the release; a hit during it cancels the cast (W-037). PLACEHOLDER
		Range = 70, -- furthest spot (studs, flat) the pillar can be aimed at
		Warning = 0.45, -- seconds the ground cracks before the pillar bursts out (so it can be dodged)
		Radius = 4.5, -- studs around the spot that get launched
		Knockback = { Push = 8, Up = 85, Ragdoll = 1.5, Tumble = "Flip", PushTime = 0 }, -- straight up (Launch)
		Reaction = "Flinch", -- how the body reacts when hit standing (client/HitPose.luau)
	},
	-- Water alone: "wave in front, small push". No Soaked (combo effect only).
	Splash = {
		DisplayName = "Splash",
		Icon = "🌊",
		Category = "Attack",
		Form = "Push",
		Source = "BothHands",
		Look = "Splash",
		Element = "Water",
		Cooldown = 6, -- PLACEHOLDER (W-029)
		Damage = 6, -- PLACEHOLDER
		WindUp = 0.3, -- charge time: seconds from the key to the release; a hit during it cancels the cast (W-037). PLACEHOLDER
		Range = 18,
		ConeAngle = 70,
		Knockback = { Push = 45, Up = 10, Ragdoll = 0, Tumble = "Spin", PushTime = 0.2 }, -- a small push, stays standing
		Reaction = "Soaked", -- how the body reacts when hit standing (client/HitPose.luau)
		FarForce = 0.6,
	},
	-- Orb alone: "slow, big ball that explodes on impact".
	ArcaneOrb = {
		DisplayName = "Arcane Orb",
		Icon = "🔮",
		Category = "Attack",
		Form = "Bolt",
		Source = "RightHand",
		Look = "Orb",
		Pose = "Orb",
		Element = "Arcane",
		Cooldown = 8, -- PLACEHOLDER (W-029)
		Damage = 14, -- at the centre of the blast. PLACEHOLDER
		WindUp = 0.45, -- charge time: seconds from the key to the release; a hit during it cancels the cast (W-037). PLACEHOLDER
		Speed = 45, -- slow: easy to see coming
		Range = 110,
		HitRadius = 2.6,
		Explode = { Radius = 10, EdgeForce = 0.45 }, -- hits everyone in the blast, weaker at the edge
		Knockback = { Push = 60, Up = 40, Ragdoll = 1.5, Tumble = "Blast", PushTime = 0 },
		Reaction = "Flinch", -- how the body reacts when hit standing (client/HitPose.luau)
	},
	-- Wall alone: "wall in front that stops spells and players for a few seconds". An attack-slot spell (W-034).
	ArcaneWall = {
		DisplayName = "Arcane Wall",
		Icon = "🔷",
		Category = "Attack",
		Form = "Wall",
		Source = "Ground",
		Advance = { Speed = 16, Time = 1.2, Shove = 1.5, Up = 6, Damage = 6 }, -- W-039: slides forward, shoving people; W-040: hurts whoever it hits (once per cast). PLACEHOLDER (Q-W41)
		Crash = { Fall = 0.35, Reach = 9, Damage = 10, Push = 45, Up = 25, Ragdoll = 1, Tumble = "Flip" }, -- W-040: at the end it rears up and falls forward onto whoever is in front. PLACEHOLDER
		Pose = "Wall",
		Element = "Arcane",
		Cooldown = 8, -- PLACEHOLDER (W-029); counted from when the wall goes away
		Damage = 0,
		WindUp = 0.3, -- charge time: seconds from the key to the release; a hit during it cancels the cast (W-037). PLACEHOLDER
		Duration = 4, -- seconds the wall stands
		Distance = 7, -- studs in front of the caster
		Width = 14,
		Height = 9,
		Thickness = 1.2,
	},
	-- Hook alone: "grabs a target and pulls them to you".
	ArcaneHook = {
		DisplayName = "Arcane Hook",
		Icon = "🎣",
		Category = "Attack",
		Form = "Bolt",
		Source = "RightHand",
		Look = "Hook",
		Pose = "Hook",
		Element = "Arcane",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.25, -- charge time: seconds from the key to the release; a hit during it cancels the cast (W-037). PLACEHOLDER
		Damage = 5, -- PLACEHOLDER
		Speed = 140,
		Range = 60,
		HitRadius = 1.6,
		Pull = { StopAt = 5 }, -- the victim is pulled until this many studs in front of the caster
		Knockback = { Push = 75, Up = 4, Ragdoll = 0, Tumble = "Blast", PushTime = 0.4 }, -- pull speed; stays standing
		Reaction = "Yank", -- how the body reacts when hit standing (client/HitPose.luau)
	},
	-- ===== Batch 1c (SPELL_PLAN.md): the Mid-stage Commons. All numbers PLACEHOLDER (W-015). =====
	-- Lightning alone: "instant strike on a nearby aimed target". No Shock (combo effect only).
	Zap = {
		DisplayName = "Zap",
		Icon = "⚡",
		Category = "Attack",
		Form = "Zap",
		Source = "RightHand",
		Pose = "Zap",
		Element = "Lightning",
		Cooldown = 6, -- PLACEHOLDER (W-029)
		Damage = 10, -- PLACEHOLDER
		WindUp = 0.35, -- charge time: seconds from the key to the release; a hit during it cancels the cast (W-037). PLACEHOLDER
		Range = 40, -- studs: furthest it reaches
		SnapRadius = 7, -- studs: a target this close to where you aim is struck even if you missed a little
		Knockback = { Push = 25, Up = 8, Ragdoll = 0, Tumble = "Blast", PushTime = 0.12 }, -- a jolt, stays standing
		Reaction = "Shock", -- how the body reacts when hit standing (client/HitPose.luau)
	},
	-- Beam alone: "straight beam held for about 1.5 s". The caster stands still and can't cast while it fires.
	ArcaneBeam = {
		DisplayName = "Arcane Beam",
		Icon = "🔦",
		Category = "Attack",
		Form = "Beam",
		Source = "BothHands",
		Pose = "Beam",
		Element = "Arcane",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		Damage = 3, -- per tick, so 18 if you stay in it. PLACEHOLDER
		WindUp = 0.45, -- charge time: seconds from the key to the release; a hit during it cancels the cast (W-037). PLACEHOLDER
		BeamTime = 1.5, -- seconds the beam fires
		Ticks = 6, -- hits spread over BeamTime
		Range = 60,
		Radius = 1.4, -- studs: how fat the beam is for hitting
		Knockback = { Push = 18, Up = 2, Ragdoll = 0, Tumble = "Blast", PushTime = 0.12 }, -- a shove per tick
		Reaction = "Stagger", -- how the body reacts when hit standing (client/HitPose.luau)
	},
	-- Dash alone: "zip forward, hitting anyone in your path".
	ArcaneDash = {
		DisplayName = "Arcane Dash",
		Icon = "🏃",
		Category = "Attack",
		Form = "Dash",
		Source = "Feet",
		Pose = "Dash",
		Element = "Arcane",
		Cooldown = 7, -- PLACEHOLDER (W-029)
		Damage = 10, -- PLACEHOLDER
		WindUp = 0.2, -- charge time: seconds from the key to the release; a hit during it cancels the cast (W-037). PLACEHOLDER
		Distance = 26, -- studs travelled
		DashTime = 0.28, -- seconds it takes
		HitRadius = 4, -- studs either side of your path
		Knockback = { Push = 55, Up = 30, Ragdoll = 1.25, Tumble = "Roll", PushTime = 0 }, -- knocked aside and down
		Reaction = "Flinch", -- how the body reacts when hit standing (client/HitPose.luau)
	},
	-- Batch 1d (SPELL_PLAN.md): the three Late-stage Commons.
	-- Shadow alone: "dark cloud that blocks vision inside". No Blind (combo effect only).
	ShadowCloud = {
		DisplayName = "Shadow Cloud",
		Icon = "🌑",
		Category = "Attack",
		Form = "Cloud",
		Source = "RightHand",
		Element = "Shadow",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		Damage = 6, -- PLACEHOLDER: a small hit when it bursts open (Q-W36)
		WindUp = 0.4, -- charge time: seconds from the key to the release; a hit during it cancels the cast (W-037). PLACEHOLDER
		Range = 55, -- furthest spot (studs, flat) it can be thrown to
		Travel = 0.35, -- seconds the cloud takes to fly from the wand to the spot
		Radius = 11, -- studs around the spot it covers
		Height = 12, -- studs high
		Duration = 5, -- seconds it stays: anyone inside can barely see (PLACEHOLDER, Q-W36)
		-- W-040: shadow tentacles lash out of the cloud at anyone inside or within Reach studs of its edge while it
		-- stands (never the caster). One lash every Every seconds; it lands Windup seconds after it starts. PLACEHOLDER
		Lash = { Every = 0.7, Reach = 5, Windup = 0.35, Damage = 4, Push = 25, Up = 8 },
		Knockback = { Push = 14, Up = 4, Ragdoll = 0, Tumble = "Blast", PushTime = 0.15 }, -- a shove, no knockdown
		Reaction = "Stagger", -- how the body reacts when hit standing (client/HitPose.luau)
	},
	-- Light alone: "bright burst around you, small self-heal" (W-034: small heals only). No Blind/Heal effect, but
	-- everyone it hits is Dazzled (owner 2026-12-10: the middle of their screen whites out for a moment).
	Flash = {
		DisplayName = "Flash",
		Icon = "🌟",
		Category = "Attack",
		Form = "Flash",
		Source = "Chest",
		Element = "Light",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		Damage = 7, -- PLACEHOLDER
		WindUp = 0.35, -- charge time: seconds from the key to the release; a hit during it cancels the cast (W-037). PLACEHOLDER
		Radius = 15, -- studs around the caster
		Heal = 8, -- HP the caster gets back (small, W-034). PLACEHOLDER
		Effect = "Dazzle", -- everyone hit (never the caster) is dazzled: Effects.Dazzle
		Knockback = { Push = 45, Up = 14, Ragdoll = 0, Tumble = "Blast", PushTime = 0.25 }, -- pushed back, stays up
		Reaction = "Stagger", -- how the body reacts when hit standing (client/HitPose.luau)
	},
	-- Rain alone: "spells fall onto the aimed spot after a short warning".
	ArcaneRain = {
		DisplayName = "Arcane Rain",
		Icon = "🌧️",
		Category = "Attack",
		Form = "Rain",
		Source = "RightHand",
		Element = "Arcane",
		Cooldown = 10, -- PLACEHOLDER (W-029)
		Damage = 5, -- PLACEHOLDER: per bolt
		WindUp = 0.45, -- charge time: seconds from the key to the release; a hit during it cancels the cast (W-037). PLACEHOLDER
		Range = 75, -- furthest spot (studs, flat) it can be aimed at
		Warning = 0.8, -- seconds the circle glows before the first bolt lands (so it can be dodged)
		Radius = 9, -- studs: the area the bolts fall in
		Drops = 8, -- bolts
		DropGap = 0.09, -- seconds between bolts
		FallTime = 0.25, -- seconds a bolt takes to fall
		DropRadius = 3.5, -- studs around a bolt's landing spot that it hits
		MaxHitsEach = 3, -- most bolts that can hit one player (PLACEHOLDER)
		Knockback = { Push = 10, Up = 8, Ragdoll = 0, Tumble = "Blast", PushTime = 0.12 },
		Reaction = "Flinch", -- how the body reacts when hit standing (client/HitPose.luau)
	},
	-- ===== Phase E: the Rain column (Element + Rain, Uncommon, Late stage; Wizard Combo Spells §3). The Rain Form
	-- (server/Forms/Rain.luau) with the Element's look and effect. Every number is a PLACEHOLDER (W-015). =====
	-- Fire + Rain: burning meteors fall on the spot. Adds Burn.
	MeteorShower = {
		DisplayName = "Meteor Shower",
		Icon = "☄️",
		Category = "Attack",
		Form = "Rain",
		Source = "RightHand", -- a fireball held up and hurled into the sky (CastPose "MeteorShower")
		Element = "Fire",
		Effect = "Burn",
		Cooldown = 10, -- PLACEHOLDER (W-029)
		Damage = 7, -- per meteor, + Burn. PLACEHOLDER
		WindUp = 0.5, -- PLACEHOLDER (W-037)
		Range = 75,
		Warning = 0.9, -- seconds of warning before the first meteor lands (PLACEHOLDER)
		Radius = 10,
		Drops = 6, -- meteors
		DropGap = 0.16,
		FallTime = 0.45, -- they come in slanted from high up
		DropRadius = 4,
		MaxHitsEach = 2,
		Knockback = { Push = 18, Up = 14, Ragdoll = 0, Tumble = "Blast", PushTime = 0.15 },
		Reaction = "Burn",
	},
	-- Frost + Rain: a burst of hailstones. Adds Slow.
	Hailstorm = {
		DisplayName = "Hailstorm",
		Icon = "🌨️",
		Category = "Attack",
		Form = "Rain",
		Source = "RightHand", -- the palm raised to the sky (CastPose "Hailstorm")
		Element = "Frost",
		Effect = "Slow",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		Damage = 3, -- per hailstone, + Slow. PLACEHOLDER
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		Range = 75,
		Warning = 0.7,
		Radius = 9,
		Drops = 14, -- many small stones
		DropGap = 0.06,
		FallTime = 0.3,
		DropRadius = 2.8,
		MaxHitsEach = 4,
		Knockback = { Push = 6, Up = 4, Ragdoll = 0, Tumble = "Blast", PushTime = 0.08 },
		Reaction = "Flinch",
	},
	-- Lightning + Rain: forked strikes out of a dark cloud. Adds Shock (Shock.Immune stops a stun-lock).
	LightningStrikes = {
		DisplayName = "Lightning Strikes",
		Icon = "🌩️",
		Category = "Attack",
		Form = "Rain",
		Source = "RightHand", -- the open hand raised to the storm, then chopped down (CastPose "LightningStrikes")
		Element = "Lightning",
		Effect = "Shock",
		Cooldown = 10, -- PLACEHOLDER (W-029)
		Damage = 7, -- per strike, + Shock. PLACEHOLDER
		WindUp = 0.5, -- PLACEHOLDER (W-037)
		Range = 75,
		Warning = 0.8,
		Radius = 9,
		Drops = 5, -- strikes
		DropGap = 0.18,
		FallTime = 0.05, -- lightning: near instant
		DropRadius = 3.5,
		MaxHitsEach = 2,
		Knockback = { Push = 20, Up = 10, Ragdoll = 0, Tumble = "Blast", PushTime = 0.12 },
		Reaction = "Shock",
	},
	-- Wind + Rain: "slams players in the area flat to the ground" (Combo Spells twist). Columns of air crash down;
	-- the twist is in the Knockback below: a negative Up throws the body DOWN and Ragdoll keeps it flat on the ground
	-- (no extra server code; the Knockback effect makes it 20 % harder). PLACEHOLDER numbers.
	Downdraft = {
		DisplayName = "Downdraft",
		Icon = "🌬️",
		Category = "Attack",
		Form = "Rain",
		Source = "BothHands", -- both palms raised, then pressed down hard (CastPose "Downdraft")
		Element = "Wind",
		Effect = "Knockback",
		Cooldown = 10, -- PLACEHOLDER (W-029)
		Damage = 6, -- per column. PLACEHOLDER
		WindUp = 0.5, -- PLACEHOLDER (W-037)
		Range = 70,
		Warning = 0.75,
		Radius = 9,
		Drops = 5, -- columns of air
		DropGap = 0.14,
		FallTime = 0.18,
		DropRadius = 4.5,
		MaxHitsEach = 1, -- once flat, the down-shield covers the body anyway
		Knockback = { Push = 4, Up = -45, Ragdoll = 1.5, Tumble = "Flip", PushTime = 0 }, -- slammed flat. PLACEHOLDER
		Reaction = "Stagger",
	},
	-- Earth + Rain: rocks tumble out of a cracked overhang in the sky. Adds Launch.
	Rockfall = {
		DisplayName = "Rockfall",
		Icon = "🪨",
		Category = "Attack",
		Form = "Rain",
		Source = "RightFist", -- the fist raised, then hammered down (CastPose "Rockfall")
		Element = "Earth",
		Effect = "Launch",
		Cooldown = 10, -- PLACEHOLDER (W-029)
		Damage = 8, -- per rock, + Launch. PLACEHOLDER
		WindUp = 0.55, -- PLACEHOLDER (W-037)
		Range = 75,
		Warning = 0.9,
		Radius = 9,
		Drops = 5, -- big rocks
		DropGap = 0.2,
		FallTime = 0.5,
		DropRadius = 3.5,
		MaxHitsEach = 1, -- Launch knocks you down: the down-shield covers the rest
		Knockback = { Push = 20, Up = 10, Ragdoll = 1, Tumble = "Flip", PushTime = 0 },
		Reaction = "Stagger",
	},
	-- Water + Rain: a heavy cloudburst soaks the area. Adds Soaked.
	Downpour = {
		DisplayName = "Downpour",
		Icon = "🌧️",
		Category = "Attack",
		Form = "Rain",
		Source = "BothHands", -- both arms raised to the cloud, then swept down (CastPose "Downpour")
		Element = "Water",
		Effect = "Soaked",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		Damage = 2, -- per heavy drop, + Soaked. PLACEHOLDER
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		Range = 75,
		Warning = 0.7,
		Radius = 9,
		Drops = 18, -- heavy bursts of rain
		DropGap = 0.06,
		FallTime = 0.25,
		DropRadius = 3,
		MaxHitsEach = 4,
		Knockback = { Push = 4, Up = 0, Ragdoll = 0, Tumble = "Spin", PushTime = 0.08 },
		Reaction = "Soaked",
	},
	-- ===== Batch 2a (SPELL_PLAN.md): the first combos, Uncommon Element + Form (W-035, Wizard Combo Spells §1):
	-- the Form's shape in the Element's look, plus the Element's effect. All numbers PLACEHOLDER (W-015). =====
	-- Wind + Bolt (Start stage: both pieces are starters)
	AirBlast = {
		DisplayName = "Air Blast",
		Icon = "🌪️",
		Category = "Attack",
		Form = "Bolt",
		Source = "RightHand",
		Element = "Wind",
		Effect = "Knockback",
		Cooldown = 6, -- PLACEHOLDER (W-029)
		Damage = 10, -- PLACEHOLDER
		WindUp = 0.3, -- charge time: seconds from the key to the release; a hit during it cancels the cast (W-037). PLACEHOLDER
		Speed = 165, -- studs/s
		Range = 170,
		HitRadius = 2.2,
		Knockback = { Push = 50, Up = 22, Ragdoll = 1.25, Tumble = "Spin", PushTime = 0 }, -- x Knockback effect
		Reaction = "Stagger",
	},
	-- Wind + Slam (Start stage)
	CycloneSlam = {
		DisplayName = "Cyclone Slam",
		Icon = "🌀",
		Category = "Attack",
		Form = "Slam",
		Source = "Ground",
		Element = "Wind",
		Effect = "Knockback",
		Cooldown = 10, -- PLACEHOLDER (W-029)
		Damage = 13, -- PLACEHOLDER
		WindUp = 0.5, -- charge time: seconds from the key to the release; a hit during it cancels the cast (W-037). PLACEHOLDER
		HopSpeed = 38,
		Radius = 18,
		Knockback = { Push = 55, Up = 45, Ragdoll = 1.75, Tumble = "Spin", PushTime = 0 }, -- x Knockback effect
		Reaction = "Stagger",
		EdgeForce = 0.5,
	},
	-- Fire + Bolt (Early stage): "first Uncommon" in the player journey (Wizard Spell Progression §5)
	Fireball = {
		DisplayName = "Fireball",
		Icon = "☄️",
		Category = "Attack",
		Form = "Bolt",
		Source = "RightHand",
		Element = "Fire",
		Effect = "Burn",
		Cooldown = 6, -- PLACEHOLDER (W-029)
		Damage = 9, -- PLACEHOLDER: + Burn 3 x 2
		WindUp = 0.35, -- charge time: seconds from the key to the release; a hit during it cancels the cast (W-037). PLACEHOLDER
		Speed = 140,
		Range = 170,
		HitRadius = 2.2,
		Knockback = { Push = 45, Up = 22, Ragdoll = 1.25, Tumble = "Blast", PushTime = 0 },
		Reaction = "Burn",
	},
	-- Frost + Bolt (Early stage): one big ice spear instead of three shards
	IceSpear = {
		DisplayName = "Ice Spear",
		Icon = "🗡️",
		Category = "Attack",
		Form = "Bolt",
		Source = "RightHand",
		Look = "Shard",
		LookScale = 1.8, -- one big shard
		Element = "Frost",
		Effect = "Slow",
		Cooldown = 6, -- PLACEHOLDER (W-029)
		Damage = 11, -- PLACEHOLDER
		WindUp = 0.3, -- charge time: seconds from the key to the release; a hit during it cancels the cast (W-037). PLACEHOLDER
		Speed = 175,
		Range = 180,
		HitRadius = 1.8,
		Knockback = { Push = 30, Up = 8, Ragdoll = 0, Tumble = "Blast", PushTime = 0.2 }, -- pins, doesn't knock down
		Reaction = "Frozen",
	},
	-- ===== Batch 2b: Earth + Bolt, Water + Bolt, Fire + Slam, Frost + Slam (Early stage). PLACEHOLDER numbers. =====
	StoneBullet = {
		DisplayName = "Stone Bullet",
		Icon = "🪨",
		Category = "Attack",
		Form = "Bolt",
		Source = "RightHand",
		Element = "Earth",
		Effect = "Launch",
		Cooldown = 7, -- PLACEHOLDER (W-029)
		Damage = 11, -- PLACEHOLDER
		WindUp = 0.35, -- charge time: seconds from the key to the release; a hit during it cancels the cast (W-037). PLACEHOLDER
		Speed = 135, -- heavy: a little slower than a bolt
		Range = 160,
		HitRadius = 2.2,
		Knockback = { Push = 30, Up = 10, Ragdoll = 1, Tumble = "Flip", PushTime = 0 }, -- + Launch effect
		Reaction = "Flinch",
	},
	WaterBullet = {
		DisplayName = "Water Bullet",
		Icon = "💧",
		Category = "Attack",
		Form = "Bolt",
		Source = "RightHand",
		Element = "Water",
		Effect = "Soaked",
		Cooldown = 5, -- PLACEHOLDER (W-029)
		Damage = 10, -- PLACEHOLDER
		WindUp = 0.3, -- charge time: seconds from the key to the release; a hit during it cancels the cast (W-037). PLACEHOLDER
		Speed = 160,
		Range = 170,
		HitRadius = 2.2,
		Knockback = { Push = 35, Up = 3, Ragdoll = 0, Tumble = "Spin", PushTime = 0.2 }, -- a shove, stays up
		Reaction = "Soaked",
	},
	FlameRing = {
		DisplayName = "Flame Ring",
		Icon = "⭕",
		Category = "Attack",
		Form = "Slam",
		Source = "Ground",
		Element = "Fire",
		Effect = "Burn",
		Cooldown = 10, -- PLACEHOLDER (W-029)
		Damage = 11, -- PLACEHOLDER: + Burn
		WindUp = 0.5, -- charge time: seconds from the key to the release; a hit during it cancels the cast (W-037). PLACEHOLDER
		HopSpeed = 38,
		Radius = 17,
		Knockback = { Push = 50, Up = 55, Ragdoll = 1.5, Tumble = "Flip", PushTime = 0 },
		Reaction = "Burn",
		EdgeForce = 0.5,
	},
	FrostNova = {
		DisplayName = "Frost Nova",
		Icon = "❄️",
		Category = "Attack",
		Form = "Slam",
		Source = "Ground",
		Element = "Frost",
		Effect = "Slow",
		Cooldown = 10, -- PLACEHOLDER (W-029)
		Damage = 12, -- PLACEHOLDER
		WindUp = 0.5, -- charge time: seconds from the key to the release; a hit during it cancels the cast (W-037). PLACEHOLDER
		HopSpeed = 38,
		Radius = 18,
		Knockback = { Push = 35, Up = 30, Ragdoll = 0, Tumble = "Blast", PushTime = 0.25 }, -- pushed, stays up (slowed)
		Reaction = "Frozen",
		EdgeForce = 0.5,
	},
	-- ===== Batch 2c: Fire + Orb, Frost + Orb, Fire + Wall, Frost + Wall (Early stage). PLACEHOLDER numbers. =====
	BlazeOrb = {
		DisplayName = "Blaze Orb",
		Icon = "🔥",
		Category = "Attack",
		Form = "Bolt",
		Source = "RightHand",
		Look = "Orb",
		Pose = "Orb",
		Element = "Fire",
		Effect = "Burn",
		Cooldown = 8, -- PLACEHOLDER (W-029)
		Damage = 12, -- at the centre of the blast, + Burn. PLACEHOLDER
		WindUp = 0.45, -- charge time: seconds from the key to the release; a hit during it cancels the cast (W-037). PLACEHOLDER
		Speed = 45,
		Range = 110,
		HitRadius = 2.6,
		Explode = { Radius = 10, EdgeForce = 0.45 },
		Knockback = { Push = 60, Up = 40, Ragdoll = 1.5, Tumble = "Blast", PushTime = 0 },
		Reaction = "Burn",
	},
	FrostOrb = {
		DisplayName = "Frost Orb",
		Icon = "🧊",
		Category = "Attack",
		Form = "Bolt",
		Source = "RightHand",
		Look = "Orb",
		Pose = "Orb",
		Element = "Frost",
		Effect = "Slow",
		Cooldown = 8, -- PLACEHOLDER (W-029)
		Damage = 13, -- at the centre of the blast. PLACEHOLDER
		WindUp = 0.45, -- charge time: seconds from the key to the release; a hit during it cancels the cast (W-037). PLACEHOLDER
		Speed = 45,
		Range = 110,
		HitRadius = 2.6,
		Explode = { Radius = 10, EdgeForce = 0.45 },
		Knockback = { Push = 45, Up = 25, Ragdoll = 0, Tumble = "Blast", PushTime = 0.25 }, -- pushed, stays up (slowed)
		Reaction = "Frozen",
	},
	FireWall = {
		DisplayName = "Fire Wall",
		Icon = "🧱",
		Category = "Attack",
		Form = "Wall",
		Source = "Ground",
		Advance = { Speed = 16, Time = 1.2, Shove = 1.5, Up = 6, Damage = 6 }, -- W-039: slides forward, shoving people; W-040: hurts whoever it hits (once per cast). PLACEHOLDER (Q-W41)
		Crash = { Fall = 0.35, Reach = 9, Damage = 10, Push = 45, Up = 25, Ragdoll = 1, Tumble = "Flip" }, -- W-040: at the end it rears up and falls forward onto whoever is in front. PLACEHOLDER
		Pose = "Wall",
		Element = "Fire",
		Effect = "Burn", -- anyone touching the wall starts burning
		Cooldown = 9, -- PLACEHOLDER (W-029); counted from when the wall goes away
		Damage = 0,
		WindUp = 0.3, -- charge time: seconds from the key to the release; a hit during it cancels the cast (W-037). PLACEHOLDER
		Duration = 4,
		Distance = 7,
		Width = 14,
		Height = 9,
		Thickness = 1.2,
		TouchRange = 2, -- studs from the wall that count as touching it
		EffectEvery = 1, -- seconds before the same player can be set alight again
	},
	IceWall = {
		DisplayName = "Ice Wall",
		Icon = "🧊",
		Category = "Attack",
		Form = "Wall",
		Source = "Ground",
		Advance = { Speed = 16, Time = 1.2, Shove = 1.5, Up = 6, Damage = 6 }, -- W-039: slides forward, shoving people; W-040: hurts whoever it hits (once per cast). PLACEHOLDER (Q-W41)
		Crash = { Fall = 0.15, Burst = 10, Damage = 12, Push = 30, Up = 20, Ragdoll = 0, Tumble = "Blast" }, -- W-040: at the end it cracks and explodes, hurting and freezing everyone within Burst studs. PLACEHOLDER
		Pose = "Wall",
		Element = "Frost",
		Effect = "Freeze", -- W-040: anyone touching it or hit by it is frozen in ice for a moment (was Slow)
		Cooldown = 9, -- PLACEHOLDER (W-029); counted from when the wall goes away
		Damage = 0,
		WindUp = 0.3, -- charge time: seconds from the key to the release; a hit during it cancels the cast (W-037). PLACEHOLDER
		Duration = 5, -- ice lasts a little longer than fire
		Distance = 7,
		Width = 14,
		Height = 9,
		Thickness = 1.6,
		TouchRange = 2,
		EffectEvery = 1, -- (a frozen player can't be frozen again until Effects.Freeze.Immune has passed)
	},
	-- ===== Batch 2d: the Hook combos (Early stage). PLACEHOLDER numbers. =====
	FireWhip = {
		DisplayName = "Fire Whip",
		Icon = "🔥",
		Category = "Attack",
		Form = "Bolt",
		Source = "RightHand",
		Look = "Hook",
		Pose = "Hook",
		Element = "Fire",
		Effect = "Burn",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.25, -- charge time: seconds from the key to the release; a hit during it cancels the cast (W-037). PLACEHOLDER
		Damage = 6, -- PLACEHOLDER
		Speed = 140,
		Range = 60,
		HitRadius = 1.6,
		Pull = { StopAt = 5 }, -- pulled until this many studs in front of the caster
		Knockback = { Push = 75, Up = 4, Ragdoll = 0, Tumble = "Blast", PushTime = 0.4 }, -- pull speed; stays standing
		Reaction = "Burn",
	},
	IceChain = {
		DisplayName = "Ice Chain",
		Icon = "⛓️",
		Category = "Attack",
		Form = "Bolt",
		Source = "RightHand",
		Look = "Hook",
		Pose = "Hook",
		Element = "Frost",
		Effect = "Slow",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.25, -- charge time: seconds from the key to the release; a hit during it cancels the cast (W-037). PLACEHOLDER
		Damage = 6, -- PLACEHOLDER
		Speed = 140,
		Range = 60,
		HitRadius = 1.6,
		Pull = { StopAt = 5 }, -- pulled until this many studs in front of the caster
		Knockback = { Push = 75, Up = 4, Ragdoll = 0, Tumble = "Blast", PushTime = 0.4 }, -- pull speed; stays standing
		Reaction = "Frozen",
	},
	GaleLasso = {
		DisplayName = "Gale Lasso",
		Icon = "🌬️",
		Category = "Attack",
		Form = "Bolt",
		Source = "RightHand",
		Look = "Hook",
		Pose = "Hook",
		Element = "Wind",
		Effect = "Knockback", -- on a pull, Knockback = a harder, faster yank (Push 110 instead of 75). PLACEHOLDER (Q-W38)
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.25, -- charge time: seconds from the key to the release; a hit during it cancels the cast (W-037). PLACEHOLDER
		Damage = 5, -- PLACEHOLDER
		Speed = 140,
		Range = 60,
		HitRadius = 1.6,
		Pull = { StopAt = 5 }, -- pulled until this many studs in front of the caster
		Knockback = { Push = 110, Up = 4, Ragdoll = 0, Tumble = "Blast", PushTime = 0.3 }, -- pull speed; stays standing
		Reaction = "Yank",
	},
	StoneFist = {
		DisplayName = "Stone Fist",
		Icon = "👊",
		Category = "Attack",
		Form = "Bolt",
		Source = "RightFist",
		Look = "Hook",
		Pose = "Hook",
		Element = "Earth",
		Effect = "Launch", -- pulled in and thrown up into the air
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.25, -- charge time: seconds from the key to the release; a hit during it cancels the cast (W-037). PLACEHOLDER
		Damage = 7, -- PLACEHOLDER
		Speed = 140,
		Range = 60,
		HitRadius = 1.6,
		Pull = { StopAt = 5 }, -- pulled until this many studs in front of the caster
		Knockback = { Push = 75, Up = 4, Ragdoll = 0, Tumble = "Blast", PushTime = 0.4 }, -- pull speed; stays standing
		Reaction = "Yank",
	},
	-- ===== Batch 2e: Early combos with their own twist (Wizard Combo Spells). PLACEHOLDER numbers (Q-W39). =====
	WindOrb = {
		DisplayName = "Wind Orb",
		Icon = "🌪️",
		Category = "Attack",
		Form = "Bolt",
		Source = "RightHand",
		Look = "Tornado",
		Pose = "Orb",
		Element = "Wind",
		Effect = "Knockback", -- the throw at the end is stronger
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.45, -- PLACEHOLDER
		Damage = 6, -- once, when it catches you. PLACEHOLDER
		Speed = 28, -- slow: a small tornado drifting across the ground
		Range = 50,
		HitRadius = 2.6, -- (only walls and the ground stop it)
		-- catches everyone it touches and carries them along, W-040: limp (ragdolled) and spinning round the funnel
		Carry = { Radius = 4.5, Pull = 6, Lift = 6, Orbit = 2.5, Spin = 14, Rise = 5 },
		Knockback = { Push = 40, Up = 30, Ragdoll = 1, Tumble = "Spin", PushTime = 0 }, -- thrown out at the end
		Reaction = "Flinch",
	},
	WindWall = {
		DisplayName = "Wind Wall",
		Icon = "🌬️",
		Category = "Attack",
		Form = "Wall",
		Source = "Ground",
		Advance = { Speed = 16, Time = 1.2, Shove = 1.5, Up = 6, Damage = 6 }, -- W-039: slides forward, shoving people; W-040: hurts whoever it hits (once per cast). PLACEHOLDER (Q-W41)
		Crash = { Fall = 0.35, Reach = 9, Damage = 10, Push = 45, Up = 25, Ragdoll = 1, Tumble = "Flip" }, -- W-040: at the end it rears up and falls forward onto whoever is in front. PLACEHOLDER
		Pose = "Wall",
		Element = "Wind",
		Solid = false, -- a wall of wind: no solid part
		Repel = { Push = 45, Up = 10, PushTime = 0.25 }, -- pushes away anyone who comes near it
		Bend = 55, -- degrees an enemy projectile is bent aside when it flies through
		Cooldown = 8, -- PLACEHOLDER (W-029); counted from when the wall goes away
		Damage = 0,
		WindUp = 0.3, -- PLACEHOLDER
		Duration = 4,
		Distance = 7,
		Width = 14,
		Height = 9,
		Thickness = 2,
		TouchRange = 1.5,
		EffectEvery = 0.4,
	},
	Bubble = {
		DisplayName = "Bubble",
		Icon = "🫧",
		Category = "Attack",
		Form = "Bolt",
		Source = "RightHand",
		Pose = "Bolt",
		Element = "Water",
		Effect = "Soaked",
		LookScale = 1.7, -- a big floating bubble
		Cooldown = 10, -- PLACEHOLDER (W-029)
		WindUp = 0.35, -- PLACEHOLDER
		Damage = 4, -- PLACEHOLDER
		Speed = 55, -- slow-ish: it floats
		Range = 70,
		HitRadius = 2,
		Trap = { Time = 2, Lift = 4 }, -- held floating, can't move; a hit pops it. PLACEHOLDER
		Reaction = "Flinch",
	},
	Waterfall = {
		DisplayName = "Waterfall",
		Icon = "🌊",
		Category = "Attack",
		Form = "Wall",
		Source = "Ground",
		Advance = { Speed = 16, Time = 1.2, Shove = 1.5, Up = 6, Damage = 6 }, -- W-039: slides forward, shoving people; W-040: hurts whoever it hits (once per cast). PLACEHOLDER (Q-W41)
		Crash = { Fall = 0.35, Reach = 9, Damage = 10, Push = 45, Up = 25, Ragdoll = 1, Tumble = "Flip" }, -- W-040: at the end it rears up and falls forward onto whoever is in front. PLACEHOLDER
		Pose = "Wall",
		Element = "Water",
		Solid = false, -- you can walk through it...
		TouchEffects = { "Soaked", "Slow" }, -- ...but get Soaked and slowed
		Douse = true, -- puts out Fire projectiles flying through it
		Cooldown = 9, -- PLACEHOLDER (W-029); counted from when the wall goes away
		Damage = 0,
		WindUp = 0.3, -- PLACEHOLDER
		Duration = 5,
		Distance = 7,
		Width = 14,
		Height = 10,
		Thickness = 2,
		TouchRange = 0.5,
		EffectEvery = 1,
	},
	-- ===== Batch 2f: the last plain Early combos (Wizard Combo Spells §3). PLACEHOLDER numbers. =====
	Earthquake = {
		DisplayName = "Earthquake",
		Icon = "🪨",
		Category = "Attack",
		Form = "Slam",
		Source = "Ground",
		Element = "Earth",
		Effect = "Launch", -- thrown up into the air
		Cooldown = 10, -- PLACEHOLDER (W-029)
		Damage = 12, -- PLACEHOLDER
		WindUp = 0.5, -- PLACEHOLDER
		HopSpeed = 38,
		Radius = 17,
		Knockback = { Push = 30, Up = 45, Ragdoll = 1.5, Tumble = "Flip", PushTime = 0 },
		Reaction = "Flinch",
		EdgeForce = 0.5,
	},
	WaveSlam = {
		DisplayName = "Wave Slam",
		Icon = "🌊",
		Category = "Attack",
		Form = "Slam",
		Source = "Ground",
		Element = "Water",
		Effect = "Soaked",
		Cooldown = 10, -- PLACEHOLDER (W-029)
		Damage = 11, -- PLACEHOLDER
		WindUp = 0.5, -- PLACEHOLDER
		HopSpeed = 38,
		Radius = 17,
		Knockback = { Push = 60, Up = 35, Ragdoll = 1.5, Tumble = "Spin", PushTime = 0 },
		Reaction = "Flinch",
		EdgeForce = 0.5,
	},
	WaterWhip = {
		DisplayName = "Water Whip",
		Icon = "💧",
		Category = "Attack",
		Form = "Bolt",
		Source = "RightHand",
		Look = "Hook",
		Pose = "Hook",
		Element = "Water",
		Effect = "Soaked",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.25, -- PLACEHOLDER
		Damage = 6, -- PLACEHOLDER
		Speed = 140,
		Range = 60,
		HitRadius = 1.6,
		Pull = { StopAt = 5 },
		Knockback = { Push = 75, Up = 4, Ragdoll = 0, Tumble = "Blast", PushTime = 0.4 },
		Reaction = "Yank",
	},
	StoneWall = {
		DisplayName = "Stone Wall",
		Icon = "🧱",
		Category = "Attack",
		Form = "Wall",
		Source = "Ground",
		Advance = { Speed = 16, Time = 1.2, Shove = 1.5, Up = 6, Damage = 6 }, -- W-039: slides forward, shoving people; W-040: hurts whoever it hits (once per cast). PLACEHOLDER (Q-W41)
		Crash = { Fall = 0.35, Reach = 9, Damage = 10, Push = 45, Up = 25, Ragdoll = 1, Tumble = "Flip" }, -- W-040: at the end it rears up and falls forward onto whoever is in front. PLACEHOLDER
		Pose = "Wall",
		Element = "Earth",
		Effect = "Launch", -- anyone standing where it bursts up is thrown into the air (Q-W40)
		RiseHit = true,
		Cooldown = 9, -- PLACEHOLDER (W-029); counted from when the wall goes away
		Damage = 6, -- only on the rise. PLACEHOLDER
		WindUp = 0.35, -- PLACEHOLDER
		Duration = 5,
		Distance = 7,
		Width = 14,
		Height = 9,
		Thickness = 2,
		TouchRange = 1,
		Knockback = { Push = 20, Up = 20, Ragdoll = 1.2, Tumble = "Flip", PushTime = 0 },
		Reaction = "Flinch",
	},
	FlameBeam = {
		DisplayName = "Flame Beam",
		Icon = "🔥",
		Category = "Attack",
		Form = "Beam",
		Source = "BothHands",
		Pose = "Beam",
		Element = "Fire",
		Effect = "Burn",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		Damage = 3, -- per tick, + Burn. PLACEHOLDER
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		BeamTime = 1.5, -- seconds the beam fires
		Ticks = 6, -- hits spread over BeamTime
		Range = 60,
		Radius = 1.4,
		Knockback = { Push = 18, Up = 2, Ragdoll = 0, Tumble = "Blast", PushTime = 0.12 },
		Reaction = "Burn",
	},
	FreezeRay = {
		DisplayName = "Freeze Ray",
		Icon = "❄️",
		Category = "Attack",
		Form = "Beam",
		Source = "RightHand",
		Pose = "Beam",
		Element = "Frost",
		Effect = "Slow",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		Damage = 3, -- per tick, + Slow. PLACEHOLDER
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		BeamTime = 1.5, -- seconds the beam fires
		Ticks = 6, -- hits spread over BeamTime
		Range = 60,
		Radius = 1.4,
		Knockback = { Push = 12, Up = 0, Ragdoll = 0, Tumble = "Blast", PushTime = 0.12 },
		Reaction = "Frozen",
	},
	JetStream = {
		DisplayName = "Jet Stream",
		Icon = "🌪️",
		Category = "Attack",
		Form = "Beam",
		Source = "BothHands",
		Pose = "Beam",
		Element = "Wind",
		Effect = "Knockback",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		Damage = 3, -- per tick, + Knockback. PLACEHOLDER
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		BeamTime = 1.5, -- seconds the beam fires
		Ticks = 6, -- hits spread over BeamTime
		Range = 60,
		Radius = 1.4,
		Knockback = { Push = 18, Up = 2, Ragdoll = 0, Tumble = "Spin", PushTime = 0.12 },
		Reaction = "Stagger",
	},
	SpikeLine = {
		DisplayName = "Spike Line",
		Icon = "🪨",
		Category = "Attack",
		Form = "Beam",
		Source = "RightHand", -- a Beam: its hit line starts at the hand. Ground once its hit check follows the floor
		Pose = "Beam",
		Element = "Earth",
		Effect = "Launch",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		Damage = 3, -- per tick, + Launch. PLACEHOLDER
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		BeamTime = 1.5, -- seconds the beam fires
		Ticks = 6, -- hits spread over BeamTime
		Range = 60,
		Radius = 1.4,
		Knockback = { Push = 18, Up = 2, Ragdoll = 0, Tumble = "Flip", PushTime = 0.12 },
		Reaction = "Flinch",
		-- the beam is a line of stone spikes bursting out of the ground along it (look only)
	},
	WaterJet = {
		DisplayName = "Water Jet",
		Icon = "💦",
		Category = "Attack",
		Form = "Beam",
		Source = "BothHands",
		Pose = "Beam",
		Element = "Water",
		Effect = "Soaked",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		Damage = 3, -- per tick, + Soaked. PLACEHOLDER
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		BeamTime = 1.5, -- seconds the beam fires
		Ticks = 6, -- hits spread over BeamTime
		Range = 60,
		Radius = 1.4,
		Knockback = { Push = 22, Up = 2, Ragdoll = 0, Tumble = "Spin", PushTime = 0.12 },
		Reaction = "Stagger",
	},
	BoulderRoll = {
		DisplayName = "Boulder Roll",
		Icon = "🪨",
		Category = "Attack",
		Form = "Bolt",
		Source = "BothHands",
		Look = "Orb",
		Pose = "Orb",
		Element = "Earth",
		Effect = "Launch",
		Roll = true, -- rolls along the ground instead of flying (its name). PLACEHOLDER (Q-W43)
		Cooldown = 8, -- PLACEHOLDER (W-029)
		Damage = 13, -- at the centre of the blast, + Launch. PLACEHOLDER
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		Speed = 45,
		Range = 110,
		HitRadius = 2.6,
		Explode = { Radius = 10, EdgeForce = 0.45 },
		Knockback = { Push = 55, Up = 35, Ragdoll = 1.5, Tumble = "Flip", PushTime = 0 },
		Reaction = "Flinch",
	},
	BlazeDash = {
		DisplayName = "Blaze Dash",
		Icon = "🔥",
		Category = "Attack",
		Form = "Dash",
		Source = "Feet",
		Pose = "Dash",
		Element = "Fire",
		Effect = "Burn",
		Cooldown = 7, -- PLACEHOLDER (W-029)
		Damage = 10, -- + Burn. PLACEHOLDER
		WindUp = 0.2, -- PLACEHOLDER (W-037)
		Distance = 26,
		DashTime = 0.28,
		HitRadius = 4,
		Knockback = { Push = 55, Up = 30, Ragdoll = 1.25, Tumble = "Roll", PushTime = 0 },
		Reaction = "Burn",
		-- leaves a line of fire behind you (Combo Spells twist): anyone standing in it starts burning. PLACEHOLDER
		Trail = { Kind = "Fire", Time = 3, Width = 4, Every = 1 },
	},
	IceSlide = {
		DisplayName = "Ice Slide",
		Icon = "🛷",
		Category = "Attack",
		Form = "Dash",
		Source = "Feet",
		Pose = "Dash",
		Element = "Frost",
		Effect = "Slow",
		Cooldown = 7, -- PLACEHOLDER (W-029)
		Damage = 10, -- + Slow. PLACEHOLDER
		WindUp = 0.2, -- PLACEHOLDER (W-037)
		Distance = 26,
		DashTime = 0.28,
		HitRadius = 4,
		Knockback = { Push = 45, Up = 15, Ragdoll = 0, Tumble = "Roll", PushTime = 0.2 },
		Reaction = "Frozen",
		-- leaves a slippery ice trail behind you (Combo Spells twist): anyone on it slides (their own computer). PLACEHOLDER
		Trail = { Kind = "Ice", Time = 4, Width = 5, Grip = 0.04 },
	},
	GaleDash = {
		DisplayName = "Gale Dash",
		Icon = "💨",
		Category = "Attack",
		Form = "Dash",
		Source = "Feet",
		Pose = "Dash",
		Element = "Wind",
		Effect = "Knockback",
		Cooldown = 7, -- PLACEHOLDER (W-029)
		Damage = 9, -- + Knockback. PLACEHOLDER
		WindUp = 0.2, -- PLACEHOLDER (W-037)
		Distance = 26,
		DashTime = 0.28,
		HitRadius = 4,
		Knockback = { Push = 55, Up = 30, Ragdoll = 1.25, Tumble = "Spin", PushTime = 0 },
		Reaction = "Stagger",
	},
	WaveRide = {
		DisplayName = "Wave Ride",
		Icon = "🌊",
		Category = "Attack",
		Form = "Dash",
		Source = "Feet",
		Pose = "Dash",
		Element = "Water",
		Effect = "Soaked",
		Cooldown = 7, -- PLACEHOLDER (W-029)
		Damage = 10, -- + Soaked. PLACEHOLDER
		WindUp = 0.2, -- PLACEHOLDER (W-037)
		Distance = 26,
		DashTime = 0.28,
		HitRadius = 4,
		Knockback = { Push = 50, Up = 25, Ragdoll = 1.25, Tumble = "Spin", PushTime = 0 },
		Reaction = "Stagger",
	},
	Burrow = {
		DisplayName = "Burrow",
		Icon = "🕳️",
		Category = "Attack",
		Form = "Dash",
		Source = "Feet",
		Pose = "Dash",
		Element = "Earth",
		Effect = "Launch",
		-- Combo Spells twist: you go underground and pop up under the aimed spot, launching anyone there.
		-- While underground you can't be hit. PLACEHOLDER numbers
		Burrow = { Range = 40, Time = 0.7, Radius = 6 },
		Cooldown = 9, -- PLACEHOLDER (W-029)
		Damage = 12, -- + Launch. PLACEHOLDER
		WindUp = 0.25, -- PLACEHOLDER (W-037)
		Distance = 0,
		DashTime = 0.7,
		HitRadius = 0,
		Knockback = { Push = 15, Up = 30, Ragdoll = 1.25, Tumble = "Flip", PushTime = 0 },
		Reaction = "Flinch",
	},
	-- ===== Batch 2i: the Lightning combos (Mid stage; Lightning Strikes is Rain = Late, later). PLACEHOLDER numbers. =====
	Thunderbolt = {
		DisplayName = "Thunderbolt",
		Icon = "⚡",
		Category = "Attack",
		Form = "Bolt",
		Source = "RightHand",
		Element = "Lightning",
		Effect = "Shock",
		Cooldown = 6, -- PLACEHOLDER (W-029)
		Damage = 10, -- + Shock. PLACEHOLDER
		WindUp = 0.3, -- PLACEHOLDER (W-037)
		Speed = 190, -- the fastest bolt: lightning
		Range = 170,
		HitRadius = 2,
		Knockback = { Push = 35, Up = 12, Ragdoll = 0, Tumble = "Blast", PushTime = 0.15 }, -- a jolt, stays standing
		Reaction = "Shock",
	},
	ThunderSlam = {
		DisplayName = "Thunder Slam",
		Icon = "🌩️",
		Category = "Attack",
		Form = "Slam",
		Source = "RightFist",
		Element = "Lightning",
		Effect = "Shock",
		Cooldown = 10, -- PLACEHOLDER (W-029)
		Damage = 11, -- + Shock. PLACEHOLDER
		WindUp = 0.5, -- PLACEHOLDER (W-037)
		HopSpeed = 38,
		Radius = 17,
		Knockback = { Push = 45, Up = 35, Ragdoll = 1, Tumble = "Blast", PushTime = 0 },
		Reaction = "Shock",
		EdgeForce = 0.5,
	},
	LightningBeam = {
		DisplayName = "Lightning Beam",
		Icon = "⚡",
		Category = "Attack",
		Form = "Beam",
		Source = "RightHand",
		Pose = "Beam",
		Element = "Lightning",
		Effect = "Shock",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		Damage = 3, -- per tick, + Shock (once per Shock.Immune). PLACEHOLDER
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		BeamTime = 1.5,
		Ticks = 6,
		Range = 60,
		Radius = 1.4,
		Knockback = { Push = 14, Up = 2, Ragdoll = 0, Tumble = "Blast", PushTime = 0.1 },
		Reaction = "Shock",
	},
	BallLightning = {
		DisplayName = "Ball Lightning",
		Icon = "🔮",
		Category = "Attack",
		Form = "Bolt",
		Source = "RightHand",
		Look = "Orb",
		Pose = "Orb",
		Element = "Lightning",
		Effect = "Shock",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		Damage = 12, -- at the centre of the blast, + Shock. PLACEHOLDER
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		Speed = 32, -- slow, so it has time to zap people on the way
		Range = 100,
		HitRadius = 2.6,
		Explode = { Radius = 10, EdgeForce = 0.45 },
		Knockback = { Push = 50, Up = 30, Ragdoll = 1.25, Tumble = "Blast", PushTime = 0 },
		Reaction = "Shock",
		-- Combo Spells twist: "zaps players it passes near": a bolt leaps to the nearest body within Reach every
		-- Every s (each body at most every Again s), for Damage + Shock. PLACEHOLDER
		Zap = {
			Every = 0.35,
			Reach = 12,
			Again = 0.9,
			Damage = 4,
			Knock = { Push = 12, Up = 6, Ragdoll = 0, Tumble = "Blast", PushTime = 0.1 },
		},
	},
	ElectricFence = {
		DisplayName = "Electric Fence",
		Icon = "🧱",
		Category = "Attack",
		Form = "Wall",
		Source = "Ground",
		Advance = { Speed = 16, Time = 1.2, Shove = 1.5, Up = 6, Damage = 6 }, -- W-039/W-040, like every wall. PLACEHOLDER (Q-W41)
		Crash = { Fall = 0.35, Reach = 9, Damage = 10, Push = 45, Up = 25, Ragdoll = 1, Tumble = "Flip" }, -- W-040: falls forward at the end. PLACEHOLDER
		Pose = "Wall",
		Element = "Lightning",
		Effect = "Shock", -- anyone touching the fence is shocked (Shock.Immune stops a stun-lock)
		Cooldown = 9, -- PLACEHOLDER (W-029)
		Damage = 0,
		WindUp = 0.3, -- PLACEHOLDER (W-037)
		Duration = 4,
		Distance = 7,
		Width = 14,
		Height = 9,
		Thickness = 1,
		TouchRange = 2,
		EffectEvery = 1,
	},
	ShockWhip = {
		DisplayName = "Shock Whip",
		Icon = "⚡",
		Category = "Attack",
		Form = "Bolt",
		Source = "RightHand",
		Look = "Hook",
		Pose = "Hook",
		Element = "Lightning",
		Effect = "Shock",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.25, -- PLACEHOLDER (W-037)
		Damage = 6, -- PLACEHOLDER
		Speed = 160,
		Range = 60,
		HitRadius = 1.6,
		Pull = { StopAt = 5 },
		Knockback = { Push = 75, Up = 4, Ragdoll = 0, Tumble = "Blast", PushTime = 0.4 },
		Reaction = "Shock",
	},
	LightningDash = {
		DisplayName = "Lightning Dash",
		Icon = "⚡",
		Category = "Attack",
		Form = "Dash",
		Source = "Feet",
		Pose = "Dash",
		Element = "Lightning",
		Effect = "Shock",
		Cooldown = 7, -- PLACEHOLDER (W-029)
		Damage = 10, -- + Shock. PLACEHOLDER
		WindUp = 0.15, -- PLACEHOLDER (W-037)
		Distance = 30, -- a little further and faster than the other dashes: a lightning zip
		DashTime = 0.18,
		HitRadius = 4,
		Knockback = { Push = 40, Up = 18, Ragdoll = 0, Tumble = "Blast", PushTime = 0.15 },
		Reaction = "Shock",
	},
	-- ===== Phase E: the Shadow row (Uncommon, Late stage; Wizard Combo Spells §3). Each is its Form's shape in
	-- Shadow's look and adds Blind. Every number is a PLACEHOLDER (W-015) copied from the same Form's siblings. =====
	ShadowBolt = {
		DisplayName = "Shadow Bolt",
		Icon = "🌑",
		Category = "Attack",
		Form = "Bolt",
		Source = "RightHand",
		Element = "Shadow",
		Effect = "Blind",
		Cooldown = 6, -- PLACEHOLDER (W-029)
		Damage = 10, -- + Blind. PLACEHOLDER
		WindUp = 0.3, -- PLACEHOLDER (W-037)
		Speed = 150,
		Range = 170,
		HitRadius = 2.1,
		Knockback = { Push = 35, Up = 10, Ragdoll = 0, Tumble = "Blast", PushTime = 0.2 }, -- a shove, stays up (blinded)
		Reaction = "Stagger",
	},
	ShadowBurst = {
		DisplayName = "Shadow Burst",
		Icon = "🌑",
		Category = "Attack",
		Form = "Slam",
		Source = "Ground",
		Element = "Shadow",
		Effect = "Blind",
		Cooldown = 10, -- PLACEHOLDER (W-029)
		Damage = 11, -- + Blind. PLACEHOLDER
		WindUp = 0.5, -- PLACEHOLDER (W-037)
		HopSpeed = 38,
		Radius = 17,
		Knockback = { Push = 50, Up = 35, Ragdoll = 1.25, Tumble = "Blast", PushTime = 0 },
		Reaction = "Stagger",
		EdgeForce = 0.5,
	},
	VoidBeam = {
		DisplayName = "Void Beam",
		Icon = "🌑",
		Category = "Attack",
		Form = "Beam",
		Source = "BothHands",
		Pose = "Beam",
		Element = "Shadow",
		Effect = "Blind",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		Damage = 3, -- per tick, + Blind. PLACEHOLDER
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		BeamTime = 1.5,
		Ticks = 6,
		Range = 60,
		Radius = 1.4,
		Knockback = { Push = 16, Up = 2, Ragdoll = 0, Tumble = "Blast", PushTime = 0.12 },
		Reaction = "Stagger",
	},
	DarkOrb = {
		DisplayName = "Dark Orb",
		Icon = "🌑",
		Category = "Attack",
		Form = "Bolt",
		Source = "RightHand",
		Look = "Orb",
		Pose = "Orb",
		Element = "Shadow",
		Effect = "Blind",
		Cooldown = 8, -- PLACEHOLDER (W-029)
		Damage = 12, -- at the centre of the blast, + Blind. PLACEHOLDER
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		Speed = 45,
		Range = 110,
		HitRadius = 2.6,
		Explode = { Radius = 10, EdgeForce = 0.45 },
		Knockback = { Push = 55, Up = 35, Ragdoll = 1.5, Tumble = "Blast", PushTime = 0 },
		Reaction = "Flinch",
	},
	ShadowVeil = {
		DisplayName = "Shadow Veil",
		Icon = "🌑",
		Category = "Attack",
		Form = "Wall",
		Source = "Ground",
		Advance = { Speed = 16, Time = 1.2, Shove = 1.5, Up = 6, Damage = 6 }, -- W-039/W-040, like every wall. PLACEHOLDER (Q-W41)
		Crash = { Fall = 0.35, Reach = 9, Damage = 10, Push = 45, Up = 25, Ragdoll = 1, Tumble = "Flip" }, -- W-040: falls forward at the end. PLACEHOLDER
		Pose = "Wall",
		Element = "Shadow",
		Effect = "Blind", -- anyone touching the veil is blinded (and the advance and the crash blind too)
		Cooldown = 9, -- PLACEHOLDER (W-029); counted from when the wall goes away
		Damage = 0,
		WindUp = 0.3, -- PLACEHOLDER (W-037)
		Duration = 4,
		Distance = 7,
		Width = 14,
		Height = 9,
		Thickness = 1.2,
		TouchRange = 2,
		EffectEvery = 1,
	},
	Nightfall = {
		DisplayName = "Nightfall",
		Icon = "🌑",
		Category = "Attack",
		Form = "Rain",
		Source = "RightHand",
		Element = "Shadow",
		Effect = "Blind",
		Cooldown = 10, -- PLACEHOLDER (W-029)
		Damage = 5, -- per shard, + Blind. PLACEHOLDER
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		Range = 75,
		Warning = 0.8, -- seconds the spot darkens before the first shard lands (so it can be dodged)
		Radius = 9,
		Drops = 8,
		DropGap = 0.09,
		FallTime = 0.25,
		DropRadius = 3.5,
		MaxHitsEach = 3,
		Knockback = { Push = 10, Up = 8, Ragdoll = 0, Tumble = "Blast", PushTime = 0.12 },
		Reaction = "Flinch",
	},
	ShadowGrab = {
		DisplayName = "Shadow Grab",
		Icon = "🌑",
		Category = "Attack",
		Form = "Bolt",
		Source = "RightHand",
		Look = "Hook",
		Pose = "Hook",
		Element = "Shadow",
		Effect = "Blind",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.25, -- PLACEHOLDER (W-037)
		Damage = 6, -- PLACEHOLDER
		Speed = 140,
		Range = 60,
		HitRadius = 1.6,
		Pull = { StopAt = 5 },
		Knockback = { Push = 75, Up = 4, Ragdoll = 0, Tumble = "Blast", PushTime = 0.4 },
		Reaction = "Yank",
	},
	ShadowStep = {
		DisplayName = "Shadow Step",
		Icon = "🌑",
		Category = "Attack",
		Form = "Dash",
		Source = "Feet",
		Pose = "Dash",
		Element = "Shadow",
		Effect = "Blind",
		-- Combo Spells twist: "teleport forward and turn invisible for a moment". The caster sinks into shadow, is
		-- moved Step.Distance studs ahead at once (stopped short of walls), and stays invisible to everyone else for
		-- Step.Invisible s. Anyone within HitRadius of the line jumped over is hit (+ Blind), like any dash.
		-- Invisible = can't be seen, NOT can't be hit (the notes don't say; open question). PLACEHOLDER numbers
		Step = { Distance = 28, Invisible = 1.5 },
		Cooldown = 8, -- PLACEHOLDER (W-029)
		Damage = 8, -- + Blind. PLACEHOLDER
		WindUp = 0.2, -- PLACEHOLDER (W-037)
		Distance = 0, -- the body isn't pushed (it is moved at once by the server: Step)
		DashTime = 0.15, -- seconds the caster is gone between the two points
		HitRadius = 4,
		Knockback = { Push = 35, Up = 12, Ragdoll = 0, Tumble = "Roll", PushTime = 0.15 },
		Reaction = "Stagger",
	},
	-- ===== Phase E: the Light row (Light + Form, Uncommon; Wizard Combo Spells §3). Each is its Form's shape in
	-- Light's look and adds Heal (the caster gets a small part of the damage back, Effects.Heal). Every number is a
	-- PLACEHOLDER (W-015) copied from the same Form's siblings unless noted. =====
	LightArrow = {
		DisplayName = "Light Arrow",
		Icon = "🏹",
		Category = "Attack",
		Form = "Bolt",
		Source = "RightHand", -- loosed off the open right palm from a bow of light (CastPose "LightArrow")
		Element = "Light",
		Effect = "Heal",
		Cooldown = 6, -- PLACEHOLDER (W-029)
		Damage = 10, -- + Heal. PLACEHOLDER
		WindUp = 0.35, -- PLACEHOLDER (W-037)
		Speed = 185, -- an arrow: one of the fastest bolts. PLACEHOLDER
		Range = 180,
		HitRadius = 1.8,
		Knockback = { Push = 35, Up = 10, Ragdoll = 0, Tumble = "Blast", PushTime = 0.15 }, -- a jolt, stays standing
		Reaction = "Flinch",
	},
	RadiantSlam = {
		DisplayName = "Radiant Slam",
		Icon = "☀️",
		Category = "Attack",
		Form = "Slam",
		Source = "Ground",
		Element = "Light",
		Effect = "Heal",
		Cooldown = 10, -- PLACEHOLDER (W-029)
		Damage = 11, -- + Heal. PLACEHOLDER
		WindUp = 0.5, -- PLACEHOLDER (W-037)
		HopSpeed = 38,
		Radius = 17,
		Knockback = { Push = 45, Up = 40, Ragdoll = 1.25, Tumble = "Flip", PushTime = 0 },
		Reaction = "Stagger",
		EdgeForce = 0.5,
	},
	Sunray = {
		DisplayName = "Sunray",
		Icon = "🔆",
		Category = "Attack",
		Form = "Beam",
		Source = "BothHands", -- a shaft of sunlight focused between both palms
		Pose = "Beam",
		Element = "Light",
		Effect = "Heal",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		Damage = 3, -- per tick, + Heal. PLACEHOLDER
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		BeamTime = 1.5,
		Ticks = 6,
		Range = 60,
		Radius = 1.4,
		Knockback = { Push = 16, Up = 2, Ragdoll = 0, Tumble = "Blast", PushTime = 0.12 },
		Reaction = "Stagger",
	},
	StarOrb = {
		DisplayName = "Star Orb",
		Icon = "🌟",
		Category = "Attack",
		Form = "Bolt",
		Source = "BothHands", -- a small star cupped between both palms, then pushed off
		Look = "Orb",
		Pose = "Orb",
		Element = "Light",
		Effect = "Heal",
		Cooldown = 8, -- PLACEHOLDER (W-029)
		Damage = 12, -- at the centre of the blast, + Heal. PLACEHOLDER
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		Speed = 45,
		Range = 110,
		HitRadius = 2.6,
		Explode = { Radius = 10, EdgeForce = 0.45 },
		Knockback = { Push = 55, Up = 35, Ragdoll = 1.25, Tumble = "Blast", PushTime = 0 },
		Reaction = "Stagger",
	},
	LightBarrier = {
		DisplayName = "Light Barrier",
		Icon = "🧱",
		Category = "Attack",
		Form = "Wall",
		Source = "Ground",
		Advance = { Speed = 16, Time = 1.2, Shove = 1.5, Up = 6, Damage = 6 }, -- W-039/W-040, like every wall. PLACEHOLDER (Q-W41)
		Crash = { Fall = 0.35, Reach = 9, Damage = 10, Push = 45, Up = 25, Ragdoll = 1, Tumble = "Flip" }, -- W-040: falls forward at the end. PLACEHOLDER
		Pose = "Wall",
		Element = "Light",
		Effect = "Heal", -- the advance and the crash hits heal the caster a little (touching it does nothing)
		-- Combo Spells twist: "heals you a little while you stand behind it": the caster gets Heal HP every Every s
		-- while on their own side of the wall, within its width, up to Depth studs back (Forms/Wall.luau). PLACEHOLDER
		Shelter = { Heal = 2, Every = 1, Depth = 30 },
		Cooldown = 9, -- PLACEHOLDER (W-029)
		Damage = 0,
		WindUp = 0.3, -- PLACEHOLDER (W-037)
		Duration = 4,
		Distance = 7,
		Width = 14,
		Height = 9,
		Thickness = 1.2,
		TouchRange = 2,
		EffectEvery = 1,
	},
	Starfall = {
		DisplayName = "Starfall",
		Icon = "🌠",
		Category = "Attack",
		Form = "Rain",
		Source = "RightHand", -- the open palm raised to the sky (CastPose "Starfall")
		Element = "Light",
		Effect = "Heal",
		Cooldown = 10, -- PLACEHOLDER (W-029)
		Damage = 5, -- PLACEHOLDER: per star, + Heal
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		Range = 75,
		Warning = 0.8, -- seconds the area glows before the first star lands (so it can be dodged)
		Radius = 9,
		Drops = 8,
		DropGap = 0.09,
		FallTime = 0.25,
		DropRadius = 3.5,
		MaxHitsEach = 3,
		Knockback = { Push = 10, Up = 8, Ragdoll = 0, Tumble = "Blast", PushTime = 0.12 },
		Reaction = "Flinch",
	},
	LightTether = {
		DisplayName = "Light Tether",
		Icon = "🪢",
		Category = "Attack",
		Form = "Bolt",
		Source = "RightHand",
		Look = "Hook",
		Pose = "Hook",
		Element = "Light",
		Effect = "Heal",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.25, -- PLACEHOLDER (W-037)
		Damage = 6, -- PLACEHOLDER
		Speed = 150,
		Range = 60,
		HitRadius = 1.6,
		Pull = { StopAt = 5 },
		Knockback = { Push = 75, Up = 4, Ragdoll = 0, Tumble = "Blast", PushTime = 0.4 }, -- pull speed; stays standing
		Reaction = "Yank",
	},
	Blink = {
		DisplayName = "Blink",
		Icon = "✨",
		Category = "Attack",
		Form = "Dash",
		Source = "Feet",
		Pose = "Dash",
		Element = "Light",
		Effect = "Heal",
		Cooldown = 7, -- PLACEHOLDER (W-029)
		Damage = 9, -- + Heal. PLACEHOLDER
		WindUp = 0.15, -- PLACEHOLDER (W-037)
		-- a plain dash (the notes give Blink no twist), only very fast: the body flashes into light at the start and
		-- reappears at the end. PLACEHOLDER
		Distance = 28,
		DashTime = 0.14,
		HitRadius = 4,
		Knockback = { Push = 40, Up = 16, Ragdoll = 0, Tumble = "Blast", PushTime = 0.15 },
		Reaction = "Stagger",
	},
	-- ===== Rare: Earth / Water / Shadow / Light Reactions (Wizard Combo Spells §4, rows 23-28). Each is cast alone
	-- as its own signature spell in its own Element (Elements above). The notes give only the one-line description,
	-- so the shape is an existing Form (said per spell) and EVERY number is a PLACEHOLDER (W-015). A second effect
	-- goes in ExtraEffects (HitService applies it after a real hit). =====
	-- Mud (Earth + Water): "a sticky mud splash that slows heavily" (Slow, Soaked). A cone of mud flung from both
	-- hands (the Push Form, like Splash); StrongSlow is the "heavily" (Effects.StrongSlow), plus Soaked.
	Mud = {
		DisplayName = "Mud",
		Icon = "🟤",
		Category = "Attack",
		Form = "Push",
		Source = "BothHands", -- a heavy ball of mud scooped up between both hands and heaved forward
		Look = "Mud", -- drawn by Fx/Mud.luau (init.luau pushLook)
		Pose = "Mud",
		Element = "Mud",
		Effect = "StrongSlow",
		ExtraEffects = { "Soaked" },
		Cooldown = 8, -- PLACEHOLDER (W-029)
		Damage = 7, -- PLACEHOLDER
		WindUp = 0.4, -- PLACEHOLDER (W-037)
		Range = 22, -- studs in front of the caster
		ConeAngle = 70,
		Knockback = { Push = 22, Up = 6, Ragdoll = 0, Tumble = "Blast", PushTime = 0.15 }, -- a heavy slap, stays up
		Reaction = "Soaked",
		FarForce = 0.6,
	},
	-- Sinkhole (Earth + Shadow): "the ground opens and the target gets stuck" (Root). The Pillar Form at the aimed
	-- spot: a dark crack warning, then the ground caves in; everyone on it takes a little damage and is Rooted (feet
	-- stuck, can still cast: Effects.Root). No Knockback: stuck, not thrown.
	Sinkhole = {
		DisplayName = "Sinkhole",
		Icon = "🕳️",
		Category = "Attack",
		Form = "Pillar",
		Source = "Ground",
		Pose = "Sinkhole",
		Element = "Sinkhole",
		Effect = "Root",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		Damage = 9, -- PLACEHOLDER
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		Range = 60, -- furthest spot (studs, flat) it can be aimed at
		Warning = 0.6, -- seconds the ground cracks before it caves in (so it can be dodged)
		Radius = 5.5, -- studs around the spot that are caught
		Reaction = "Flinch",
	},
	-- Crystal (Earth + Light): "sharp shining crystals shoot up; high damage" (Heal). The Pillar Form at the aimed
	-- spot: a cluster of gold crystals bursts out of the ground; high damage, and the caster heals a share (Heal).
	Crystal = {
		DisplayName = "Crystal",
		Icon = "💎",
		Category = "Attack",
		Form = "Pillar",
		Source = "Ground",
		Pose = "Crystal",
		Element = "Crystal",
		Effect = "Heal",
		Cooldown = 10, -- PLACEHOLDER (W-029)
		Damage = 18, -- "high damage" (Rock Pillar 12). PLACEHOLDER
		WindUp = 0.5, -- PLACEHOLDER (W-037)
		Range = 65,
		Warning = 0.55, -- seconds the ground glows before the crystals burst out
		Radius = 5,
		Knockback = { Push = 20, Up = 45, Ragdoll = 1.25, Tumble = "Flip", PushTime = 0 }, -- thrown up off the crystals
		Reaction = "Flinch",
	},
	-- Ink (Water + Shadow): "a black ink splash" (Blind, Slow). A glob of ink thrown from the palm (the Bolt Form
	-- with Explode, like an orb) that bursts into a splash: everyone in it is Blinded and Slowed.
	Ink = {
		DisplayName = "Ink",
		Icon = "🖋️",
		Category = "Attack",
		Form = "Bolt",
		Source = "RightHand", -- a wobbling glob of ink held in the palm and thrown
		Pose = "Ink",
		Element = "Ink",
		Effect = "Blind",
		ExtraEffects = { "Slow" },
		Cooldown = 9, -- PLACEHOLDER (W-029)
		Damage = 10, -- at the centre of the splash, + Blind + Slow. PLACEHOLDER
		WindUp = 0.4, -- PLACEHOLDER (W-037)
		Speed = 80, -- a heavy glob: slower than a bolt, faster than an orb
		Range = 110,
		HitRadius = 2.2,
		Explode = { Radius = 9, EdgeForce = 0.5 }, -- the splash
		Knockback = { Push = 35, Up = 12, Ragdoll = 0, Tumble = "Blast", PushTime = 0.2 }, -- a shove, stays up (blinded)
		Reaction = "Stagger",
	},
	-- Healing Spring (Water + Light): "a glowing spring; you heal a little while standing in it" (Heal). The Pillar
	-- Form at the aimed spot (short range, so you can put it at your feet): the spring bursts up (a small hit, Heal),
	-- then its glowing pool stays and heals the caster a little while they stand in it (Spring, Forms/Pillar.luau).
	HealingSpring = {
		DisplayName = "Healing Spring",
		Icon = "⛲",
		Category = "Attack",
		Form = "Pillar",
		Source = "Ground",
		Pose = "HealingSpring",
		Element = "HealingSpring",
		Effect = "Heal",
		Spring = { Time = 5, Every = 1, Heal = 3, Radius = 6 }, -- 3 HP a second for 5 s at most (W-034). PLACEHOLDER
		Cooldown = 10, -- PLACEHOLDER (W-029)
		Damage = 6, -- the burst. PLACEHOLDER
		WindUp = 0.4, -- PLACEHOLDER (W-037)
		Range = 30, -- PLACEHOLDER: short, the spring is for you
		Warning = 0.4,
		Radius = 6, -- the pool (the burst hits inside it)
		Knockback = { Push = 25, Up = 35, Ragdoll = 0, Tumble = "Spin", PushTime = 0.2 }, -- tossed off the spring
		Reaction = "Soaked",
	},
	-- Eclipse (Shadow + Light): "the area goes dark, then bursts with light" (Blind, big damage). The Pillar Form at
	-- the aimed spot with a long warning: darkness falls over a wide circle (the warning, so it can be escaped), then a
	-- ring of light bursts out of it: big damage and Blind.
	Eclipse = {
		DisplayName = "Eclipse",
		Icon = "🌘",
		Category = "Attack",
		Form = "Pillar",
		Source = "BothHands", -- a dark sun held up between both hands
		Pose = "Eclipse",
		Element = "Eclipse",
		Effect = "Blind",
		Cooldown = 10, -- PLACEHOLDER (W-029)
		Damage = 22, -- "big damage". PLACEHOLDER
		WindUp = 0.6, -- PLACEHOLDER (W-037)
		Range = 70,
		Warning = 1.0, -- seconds of darkness before the light bursts (so it can be escaped). PLACEHOLDER
		Radius = 11,
		Knockback = { Push = 55, Up = 35, Ragdoll = 1.5, Tumble = "Blast", PushTime = 0 },
		Reaction = "Stagger",
	},
	-- ===== Rare: Techniques 8-14 (Form + Form, cast in Arcane; Wizard Combo Spells §5). Each is its own shape and
	-- look (W-038); the server shapes are in src/server/Forms (Ram reuses Dash with EndSlam). Every number
	-- PLACEHOLDER (W-015); cooldowns 5-10 s (W-029). =====
	-- Slam + Beam: "A crack races along the ground in a line, then bursts" (Forms/Fissure.luau)
	Fissure = {
		DisplayName = "Fissure",
		Icon = "〰️",
		Category = "Attack",
		Form = "Fissure",
		Source = "Ground",
		Pose = "Fissure",
		Element = "Arcane",
		Cooldown = 8, -- PLACEHOLDER (W-029)
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		Damage = 16, -- PLACEHOLDER: everyone on the line when it bursts
		Length = 42, -- studs the crack can run. PLACEHOLDER
		Speed = 70, -- studs/s the crack races (the warning: ~0.6 s for the full line). PLACEHOLDER
		BurstDelay = 0.15, -- seconds between the crack reaching its end and the burst. PLACEHOLDER
		Width = 5, -- studs: how wide the burst hits (full width). PLACEHOLDER
		Knockback = { Push = 22, Up = 75, Ragdoll = 1.5, Tumble = "Flip", PushTime = 0 }, -- thrown up off the line
		Reaction = "Flinch",
	},
	-- Slam + Orb: "An orb that bounces and slams the ground each bounce" (Forms/BounceBomb.luau)
	BounceBomb = {
		DisplayName = "Bounce Bomb",
		Icon = "💣",
		Category = "Attack",
		Form = "BounceBomb",
		Source = "RightHand",
		Pose = "BounceBomb",
		Element = "Arcane",
		Cooldown = 8, -- PLACEHOLDER (W-029)
		WindUp = 0.4, -- PLACEHOLDER (W-037)
		Damage = 8, -- PLACEHOLDER: per bounce
		Bounces = 3, -- slams per cast. PLACEHOLDER
		FirstHop = 12, -- studs from the palm to the first landing. PLACEHOLDER
		HopLength = 13, -- studs between landings. PLACEHOLDER
		HopHeight = 6, -- studs each hop rises. PLACEHOLDER
		HopTime = 0.42, -- seconds per hop. PLACEHOLDER
		Radius = 7, -- studs around each landing. PLACEHOLDER
		EdgeForce = 0.5, -- force at the edge of a landing
		MaxHitsEach = 2, -- most bounces that can hit one player. PLACEHOLDER
		Knockback = { Push = 35, Up = 45, Ragdoll = 1.25, Tumble = "Flip", PushTime = 0 },
		Reaction = "Flinch",
	},
	-- Slam + Wall: "Walls rise in a ring around you" (Forms/Fortress.luau). Walls advance and crash (W-039, W-040).
	Fortress = {
		DisplayName = "Fortress",
		Icon = "🏰",
		Category = "Attack",
		Form = "Fortress",
		Source = "Ground",
		Pose = "Fortress",
		Element = "Arcane",
		Cooldown = 9, -- PLACEHOLDER (W-029); counted from when the walls go away
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		Damage = 0,
		Count = 6, -- wall segments in the ring
		StartRadius = 4, -- studs: where the ring bursts up. PLACEHOLDER
		Radius = 10, -- studs: where it stands after advancing. PLACEHOLDER
		Height = 8, -- PLACEHOLDER
		Thickness = 1.2,
		Duration = 4, -- seconds it stands. PLACEHOLDER
		Advance = { Time = 0.35, Push = 45, Up = 10, Damage = 8 }, -- W-039/W-040: widens, shoving outward and hurting once. PLACEHOLDER (Q-W41)
		Crash = { Fall = 0.35, Reach = 8, Damage = 10, Push = 45, Up = 25, Ragdoll = 1, Tumble = "Flip" }, -- W-040: falls outward. PLACEHOLDER
	},
	-- Slam + Rain: "Jump high and crash down where you aim" (Forms/LeapSlam.luau)
	LeapSlam = {
		DisplayName = "Leap Slam",
		Icon = "☄️",
		Category = "Attack",
		Form = "LeapSlam",
		Source = "Ground",
		Pose = "LeapSlam",
		Element = "Arcane",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.35, -- PLACEHOLDER (W-037)
		Damage = 16, -- PLACEHOLDER
		Range = 45, -- furthest spot (studs, flat) it can land on. PLACEHOLDER
		LeapTime = 0.75, -- seconds in the air (the landing spot glows meanwhile). PLACEHOLDER
		LeapHeight = 16, -- studs over the straight line at the top of the arc. PLACEHOLDER
		Busy = 0.75, -- = LeapTime: can't cast anything else mid-air
		Radius = 12, -- PLACEHOLDER
		EdgeForce = 0.5,
		Knockback = { Push = 50, Up = 65, Ragdoll = 1.75, Tumble = "Flip", PushTime = 0 },
		Reaction = "Flinch",
	},
	-- Slam + Hook: "Pull everyone nearby in, then slam" (Forms/Crush.luau; the Hook's pull, no damage)
	Crush = {
		DisplayName = "Crush",
		Icon = "🗜️",
		Category = "Attack",
		Form = "Crush",
		Source = "BothHands",
		Pose = "Crush",
		Element = "Arcane",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.4, -- PLACEHOLDER (W-037)
		Damage = 15, -- PLACEHOLDER: the slam
		Pull = { Radius = 20, Time = 0.45, StopAt = 3.5, Up = 6 }, -- PLACEHOLDER
		Busy = 0.45, -- = Pull.Time: can't cast anything else while pulling
		Radius = 9, -- the slam. PLACEHOLDER
		EdgeForce = 0.6,
		Knockback = { Push = 35, Up = 70, Ragdoll = 1.5, Tumble = "Flip", PushTime = 0 },
		Reaction = "Flinch",
	},
	-- Slam + Dash: "Charge forward and slam at the end" (Forms/Dash.luau with EndSlam)
	Ram = {
		DisplayName = "Ram",
		Icon = "🐏",
		Category = "Attack",
		Form = "Dash",
		Source = "Feet",
		Pose = "Ram",
		Element = "Arcane",
		Cooldown = 8, -- PLACEHOLDER (W-029)
		WindUp = 0.3, -- PLACEHOLDER (W-037)
		Damage = 6, -- PLACEHOLDER: anyone run into on the way (shoved aside, stays standing)
		Distance = 30, -- PLACEHOLDER
		DashTime = 0.4, -- PLACEHOLDER
		HitRadius = 4,
		Knockback = { Push = 45, Up = 14, Ragdoll = 0, Tumble = "Roll", PushTime = 0.2 },
		EndSlam = { Radius = 10, Damage = 14, EdgeForce = 0.5, Push = 50, Up = 60, Ragdoll = 1.5, Tumble = "Flip" }, -- PLACEHOLDER
		Reaction = "Stagger",
	},
	-- Beam + Orb: "A floating orb that fires short beams around it" (Forms/LaserOrb.luau)
	LaserOrb = {
		DisplayName = "Laser Orb",
		Icon = "💠",
		Category = "Attack",
		Form = "LaserOrb",
		Source = "RightHand",
		Pose = "LaserOrb",
		Element = "Arcane",
		Cooldown = 8, -- PLACEHOLDER (W-029); counted from when the orb goes away
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		Damage = 4, -- PLACEHOLDER: per beam that touches you
		Speed = 40, -- studs/s it floats out. PLACEHOLDER
		Range = 40, -- furthest it floats. PLACEHOLDER
		Hover = 3, -- studs over the ground (body height). PLACEHOLDER
		Duration = 4, -- seconds it hangs there firing. PLACEHOLDER
		Every = 0.5, -- seconds between pulses. PLACEHOLDER
		Beams = 3, -- beams per pulse, evenly spread. PLACEHOLDER
		Turn = 40, -- degrees the beams turn each pulse. PLACEHOLDER
		BeamLength = 18, -- PLACEHOLDER
		BeamRadius = 1.5, -- studs: how fat a beam is for hitting
		Knockback = { Push = 14, Up = 4, Ragdoll = 0, Tumble = "Blast", PushTime = 0.12 }, -- a jolt, stays standing
		Reaction = "Stagger",
	},
	-- ===== Rare: Techniques 15-21 (Form + Form, cast in Arcane; Wizard Combo Spells §5 rows 15-21). Each is its own
	-- shape and look (W-038); server shapes in src/server/Forms (Laser Gate = Wall + Gate, Lance = Dash + Lance).
	-- Every number PLACEHOLDER (W-015); cooldowns 5-10 s (W-029). =====
	-- Beam + Wall: "A gate of beams that hurts anyone walking through" (Forms/Wall.luau + Forms/LaserGate.luau)
	LaserGate = {
		DisplayName = "Laser Gate",
		Icon = "⛩️",
		Category = "Attack",
		Form = "Wall",
		Source = "Ground",
		Pose = "LaserGate",
		Element = "Arcane",
		Solid = false, -- people and spells pass through it; the beams bite whoever is inside
		Gate = { Damage = 5, Every = 0.5, Depth = 1.5, Push = 30, Up = 8 }, -- PLACEHOLDER: a bite at most every 0.5 s, pushed back out
		Advance = { Speed = 12, Time = 0.8, Shove = 1, Up = 4, Damage = 0 }, -- W-039: slides forward first (the beams do the hurting). PLACEHOLDER (Q-W41)
		Crash = { Fall = 0.3, Reach = 8, Damage = 10, Push = 40, Up = 20, Ragdoll = 1, Tumble = "Flip" }, -- W-040: the beams snap forward at the end. PLACEHOLDER
		Cooldown = 9, -- PLACEHOLDER (W-029); counted from when the gate goes away
		Damage = 0,
		WindUp = 0.4, -- PLACEHOLDER (W-037)
		Duration = 4, -- seconds it stands. PLACEHOLDER
		Distance = 8, -- studs in front of the caster. PLACEHOLDER
		Width = 14, -- PLACEHOLDER
		Height = 8, -- PLACEHOLDER
		Thickness = 0.6,
		Reaction = "Shock",
	},
	-- Beam + Rain: "A beam from the sky that you steer for a moment" (Forms/SkyBeam.luau)
	SkyBeam = {
		DisplayName = "Sky Beam",
		Icon = "🔆",
		Category = "Attack",
		Form = "SkyBeam",
		Source = "RightHand",
		Pose = "SkyBeam",
		Element = "Arcane",
		Cooldown = 10, -- PLACEHOLDER (W-029)
		WindUp = 0.5, -- PLACEHOLDER (W-037)
		Damage = 4, -- PLACEHOLDER: per tick in the beam
		Range = 60, -- furthest spot (studs, flat) from the caster, also while steering. PLACEHOLDER
		Warning = 0.6, -- seconds the rune glows before the beam strikes (so it can be dodged). PLACEHOLDER
		BeamTime = 2.5, -- seconds it burns and can be steered. PLACEHOLDER
		Tick = 0.3, -- seconds between hits. PLACEHOLDER
		Radius = 4, -- studs around the beam's spot that it hits. PLACEHOLDER
		SteerSpeed = 14, -- studs/s the spot slides toward where you aim. PLACEHOLDER
		Busy = 3.1, -- = Warning + BeamTime: can't cast anything else while steering
		Knockback = { Push = 10, Up = 4, Ragdoll = 0, Tumble = "Blast", PushTime = 0.1 }, -- a jolt per tick, stays standing
		Reaction = "Stagger",
	},
	-- Beam + Hook: "A beam that slowly drags the target to you" (Forms/TractorBeam.luau; Hook-style pull)
	TractorBeam = {
		DisplayName = "Tractor Beam",
		Icon = "🧲",
		Category = "Attack",
		Form = "TractorBeam",
		Source = "BothHands",
		Pose = "TractorBeam",
		Element = "Arcane",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.4, -- PLACEHOLDER (W-037)
		Damage = 3, -- PLACEHOLDER: when caught, then every DamageEvery while held
		Range = 50, -- PLACEHOLDER
		Radius = 1.4, -- studs: how fat the beam is for catching
		BeamTime = 2, -- most seconds it holds and drags. PLACEHOLDER
		Busy = 2, -- = BeamTime: can't cast anything else while dragging
		Tick = 0.1, -- seconds between drag shoves
		DragSpeed = 16, -- studs/s ("slowly": Arcane Hook yanks at 75). PLACEHOLDER
		StopAt = 6, -- studs in front of the caster where the drag stops and holds them (owner 2026-12-10). PLACEHOLDER
		DamageEvery = 0.5, -- PLACEHOLDER
		MissTime = 0.35, -- seconds a beam that caught nothing stays out
		Knockback = { Push = 10, Up = 2, Ragdoll = 0, Tumble = "Blast", PushTime = 0.1 }, -- (unused: the drag moves them)
		Reaction = "Yank",
	},
	-- Beam + Dash: "Dash forward with a beam pointed ahead" (Forms/Dash.luau with Lance -> Forms/Lance.luau)
	Lance = {
		DisplayName = "Lance",
		Icon = "🗡️",
		Category = "Attack",
		Form = "Dash",
		Source = "RightHand",
		Pose = "Lance",
		Element = "Arcane",
		Cooldown = 8, -- PLACEHOLDER (W-029)
		WindUp = 0.35, -- PLACEHOLDER (W-037)
		Damage = 12, -- PLACEHOLDER: anyone the beam or the body passes, once
		Distance = 30, -- studs travelled. PLACEHOLDER
		DashTime = 0.35, -- PLACEHOLDER
		HitRadius = 4, -- studs either side of the body's path
		Lance = { Reach = 12, Width = 2 }, -- the beam held this far ahead, this fat for hitting. PLACEHOLDER
		Knockback = { Push = 55, Up = 25, Ragdoll = 1.25, Tumble = "Roll", PushTime = 0 }, -- thrown forward and aside
		Reaction = "Flinch",
	},
	-- Orb + Wall: "A bubble around you that stops spells for a moment" (Forms/Dome.luau + DeflectService). Still an
	-- attack-slot spell (W-034)
	Dome = {
		DisplayName = "Dome",
		Icon = "🫧",
		Category = "Attack",
		Form = "Dome",
		Source = "Chest",
		Pose = "Dome",
		Element = "Arcane",
		Cooldown = 10, -- PLACEHOLDER (W-029); counted from when the dome opens
		WindUp = 0.3, -- PLACEHOLDER (W-037)
		Damage = 0, -- the notes give it no damage
		Radius = 7, -- studs round the caster. PLACEHOLDER
		Duration = 2.5, -- seconds it stands ("for a moment"). PLACEHOLDER
	},
	-- Orb + Rain: "One huge orb falls from the sky" (Forms/GiantDrop.luau)
	GiantDrop = {
		DisplayName = "Giant Drop",
		Icon = "🌕",
		Category = "Attack",
		Form = "GiantDrop",
		Source = "BothHands",
		Pose = "GiantDrop",
		Element = "Arcane",
		Cooldown = 10, -- PLACEHOLDER (W-029)
		WindUp = 0.5, -- PLACEHOLDER (W-037)
		Damage = 22, -- PLACEHOLDER: at the centre
		Range = 60, -- furthest spot (studs, flat). PLACEHOLDER
		Warning = 1, -- seconds the rune glows and the orb gathers before it falls (so it can be dodged). PLACEHOLDER
		FallTime = 0.45, -- seconds it falls. PLACEHOLDER
		Radius = 13, -- PLACEHOLDER
		EdgeForce = 0.45, -- force at the edge
		Knockback = { Push = 60, Up = 55, Ragdoll = 1.75, Tumble = "Flip", PushTime = 0 },
		Reaction = "Flinch",
	},
	-- Orb + Hook: "An orb that pulls nearby players into it" (Forms/Vortex.luau; the Pull effect)
	Vortex = {
		DisplayName = "Vortex",
		Icon = "🌀",
		Category = "Attack",
		Form = "Vortex",
		Source = "RightHand",
		Pose = "Vortex",
		Element = "Arcane",
		Cooldown = 9, -- PLACEHOLDER (W-029); counted from when the orb goes away
		WindUp = 0.4, -- PLACEHOLDER (W-037)
		Damage = 3, -- PLACEHOLDER: every DamageEvery seconds inside the core
		Speed = 35, -- studs/s it flies (slow). PLACEHOLDER
		Range = 45, -- PLACEHOLDER
		HitRadius = 1.5, -- studs: it stops on a wall or a body this close
		Duration = 2.5, -- seconds it hangs and pulls. PLACEHOLDER
		PullRadius = 16, -- PLACEHOLDER
		CoreRadius = 3.5, -- PLACEHOLDER
		PullSpeed = 18, -- studs/s (Effects.Pull is 22). PLACEHOLDER
		Swirl = 0.35, -- part of PullSpeed spent circling the orb. PLACEHOLDER
		DamageEvery = 0.5, -- PLACEHOLDER
		Knockback = { Push = 8, Up = 2, Ragdoll = 0, Tumble = "Blast", PushTime = 0.1 }, -- (unused: the pull moves them)
		Reaction = "Stagger",
	},
	Block = {
		DisplayName = "Block",
		Icon = "🛡️",
		Category = "Defence", -- own category, never in an attack slot (W-008)
		Form = "Deflect", -- a timed wave of wind, not a held shield (W-032)
		Source = "BothHands",
		Element = "Wind", -- looks like a push of air (W-031)
		Slot = "Defence",
		Cooldown = 8, -- PLACEHOLDER (W-025, W-029); counted from when the wave ends
		Duration = 0.75, -- PLACEHOLDER (owner: 0.5-1 s); seconds the wave flies and deflects
		WaveSpeed = 24, -- studs/s the wave flies forward (so it travels ~18 studs)
		WaveStart = 2.5, -- studs in front of the body where it starts
		WaveRadius = 5, -- studs; how big the wave is for catching spells
		Arc = 120, -- degrees in front: Gust/Slam from inside this arc are deflected too
	},
	-- ===== Rare: Frost Reactions (Wizard Combo Spells §4, rows 8-13). Each is cast alone as its "Cast alone" line
	-- says, in its own Element (Elements above), with that row's effects (the second one in ExtraEffects: HitService
	-- applies it after a real hit). The notes give only the one-line description, so EVERY number is a PLACEHOLDER
	-- (W-015); cooldowns 5-10 s (W-029). =====
	-- Crystal Shock (Frost + Lightning): "ice crystals pop up and shock anyone who touches them" (Slow, Shock).
	-- Form "IceField" (server/Forms/IceField.luau, Field "Crystals"): after a short warning a cluster of crystals
	-- bursts out of the aimed spot (whoever stands on it takes Damage) and stands for Duration s; touching a crystal
	-- hurts (TouchDamage), slows and shocks. The crystals are only drawn; they aren't solid.
	CrystalShock = {
		DisplayName = "Crystal Shock",
		Icon = "💎",
		Category = "Attack",
		Form = "IceField",
		Field = "Crystals",
		Source = "RightHand", -- crystal seeds crackling in the palm, flung at the spot (CastPose "CrystalShock")
		Element = "CrystalShock",
		Effect = "Slow",
		ExtraEffects = { "Shock" },
		Cooldown = 9, -- PLACEHOLDER (W-029); counted from when the crystals go away
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		Damage = 7, -- the burst under you. PLACEHOLDER
		TouchDamage = 4, -- each shock from a standing crystal. PLACEHOLDER
		Range = 60, -- furthest spot (studs, flat) it can be aimed at
		Warning = 0.45, -- seconds the ground frosts and crackles before the crystals burst up (so it can be dodged)
		Radius = 8, -- studs: the area the crystals stand in
		Crystals = 7, -- how many
		CrystalReach = 2.6, -- studs from a crystal's foot that count as touching it
		TouchEvery = 1, -- seconds between two shocks on the same person (Shock.Immune also stops a stun-lock)
		Duration = 4, -- seconds the crystals stand
		Knockback = { Push = 16, Up = 8, Ragdoll = 0, Tumble = "Blast", PushTime = 0.12 }, -- a jolt, stays standing
		Reaction = "Shock",
	},
	-- Blizzard (Frost + Wind): "a snowstorm area that slows heavily" (Strong Slow = Effects.StrongSlow). Form
	-- "IceField" (Field "Storm"): a whirling snowstorm stands on the aimed spot for Duration s; everyone inside takes
	-- a little Damage every TickEvery s and is slowed heavily (it keeps renewing while they stay in it).
	Blizzard = {
		DisplayName = "Blizzard",
		Icon = "🌨️",
		Category = "Attack",
		Form = "IceField",
		Field = "Storm",
		Source = "BothHands", -- both hands whirl the storm up overhead, then fling it at the spot (CastPose "Blizzard")
		Element = "Blizzard",
		Effect = "StrongSlow",
		Cooldown = 10, -- PLACEHOLDER (W-029); counted from when the storm ends
		WindUp = 0.5, -- PLACEHOLDER (W-037)
		Damage = 2, -- per tick inside the storm. PLACEHOLDER
		Range = 60,
		Warning = 0.5, -- seconds the snow swirls in before the storm hits
		Radius = 12,
		Height = 14, -- studs high
		Duration = 4.5, -- seconds the storm stands
		TickEvery = 0.5,
		Knockback = { Push = 3, Up = 0, Ragdoll = 0, Tumble = "Spin", PushTime = 0.08 }, -- buffeted (when not carried)
		-- owner 2026-12-10: whoever the storm bites is swept up and whirled round in it, limp, then thrown out
		-- (Forms/WindCarry.luau). PLACEHOLDER
		Carry = { Time = 1.6, Rise = 9, Orbit = 7, Spin = 4, Pull = 5, Ragdoll = 1.5, Throw = 35, ThrowUp = 18 },
		Reaction = "Frozen",
	},
	-- Glacier (Frost + Earth): "huge ice spikes burst from the ground" (Launch, Slow). The Pillar Form (like Rock
	-- Pillar: a warning under the aimed spot, then it bursts and launches everyone on it), much bigger and in ice;
	-- drawn by Fx/Glacier.luau (Fx/Earth.luau PillarOwn).
	Glacier = {
		DisplayName = "Glacier",
		Icon = "🏔️",
		Category = "Attack",
		Form = "Pillar",
		Source = "Ground", -- both palms slammed on the ground, then heaved up (CastPose "Glacier")
		Element = "Glacier",
		Effect = "Launch",
		ExtraEffects = { "Slow" },
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.55, -- PLACEHOLDER (W-037)
		Damage = 14, -- PLACEHOLDER
		Range = 65,
		Warning = 0.55, -- seconds the ground cracks and frosts before the spikes burst (so it can be dodged)
		Radius = 6.5, -- studs around the spot that get launched
		Knockback = { Push = 12, Up = 40, Ragdoll = 1.5, Tumble = "Flip", PushTime = 0 }, -- + Launch's Up 55
		Reaction = "Frozen",
	},
	-- Freeze (Frost + Water): "the target is frozen solid in a block of ice" (Freeze). The Zap Form: after the
	-- charge, freezing water lashes out to whoever stands nearest the aim (within SnapRadius, Range, a clear line)
	-- and they are frozen (Effects.Freeze, the W-041 crystals over the body). Look Fx/FreezeBlock.luau (Fx/Zap.luau
	-- ZapOwn; the id Freeze is the SpellBook's, the status keeps Fx/Freeze.luau).
	Freeze = {
		DisplayName = "Freeze",
		Icon = "🧊",
		Category = "Attack",
		Form = "Zap",
		Source = "BothHands", -- a ball of water gathered between both palms, thrust at the target (CastPose "FreezeBlock")
		Pose = "FreezeBlock",
		Element = "Freeze",
		Effect = "Freeze",
		Cooldown = 10, -- PLACEHOLDER (W-029)
		WindUp = 0.5, -- PLACEHOLDER (W-037)
		Damage = 6, -- PLACEHOLDER
		Range = 40, -- studs: furthest it reaches
		SnapRadius = 6, -- studs: a target this close to the aim is caught even if you missed a little
		-- no Knockback: a push would carry the body out of the ice (Freeze anchors it where it stands)
		Reaction = "Frozen",
	},
	-- Frostbite (Frost + Shadow): "a cold dark mist that hurts more the longer you stay" (Slow, Blind). Form
	-- "IceField" (Field "Mist"): a dark freezing mist stands on the aimed spot for Duration s; every TickEvery s
	-- everyone inside is hit for Damage + Ramp x (ticks they have already stayed in a row), at most MaxDamage, and is
	-- slowed and blinded (a new Blind restarts its timer). Stepping out resets the count.
	Frostbite = {
		DisplayName = "Frostbite",
		Icon = "🥶",
		Category = "Attack",
		Form = "IceField",
		Field = "Mist",
		Source = "BothHands", -- cupped hands at the mouth, a dark cold breath blown out (CastPose "Frostbite")
		Element = "Frostbite",
		Effect = "Slow",
		ExtraEffects = { "Blind" },
		Cooldown = 10, -- PLACEHOLDER (W-029); counted from when the mist goes away
		WindUp = 0.5, -- PLACEHOLDER (W-037)
		Damage = 1, -- the first tick. PLACEHOLDER
		Ramp = 1, -- + this much for every tick already stayed in a row. PLACEHOLDER
		MaxDamage = 5, -- most one tick can do. PLACEHOLDER
		Range = 55,
		Warning = 0.4, -- seconds the mist takes to roll out over the spot
		Radius = 10,
		Height = 9,
		Duration = 5,
		TickEvery = 0.5,
		Knockback = { Push = 2, Up = 0, Ragdoll = 0, Tumble = "Blast", PushTime = 0.06 }, -- no real push
		Reaction = "Frozen",
	},
	-- Prism (Frost + Light): "an ice crystal that splits into several light beams" (Slow, Heal). Form "Prism"
	-- (server/Forms/Prism.luau): a crystal is flung from the palm and hangs Distance studs ahead; light gathers in it
	-- (Warning), then it splits into Beams light beams fanned FanAngle degrees wide that fire for BeamTime s. Each
	-- tick a beam hits the first body along it (once per tick per body even if two beams cross it): Damage, Slow, and
	-- the caster heals a small share of it (Effects.Heal, W-034). Walls stop beams; the caster can move meanwhile.
	Prism = {
		DisplayName = "Prism",
		Icon = "🔷",
		Category = "Attack",
		Form = "Prism",
		Source = "RightHand", -- a crystal grows on the open palm and is flicked forward (CastPose "Prism")
		Element = "Prism",
		Effect = "Heal",
		ExtraEffects = { "Slow" },
		Cooldown = 10, -- PLACEHOLDER (W-029)
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		Damage = 4, -- per beam tick. PLACEHOLDER
		Distance = 9, -- studs ahead of the palm the crystal hangs (less if a wall is closer)
		Travel = 0.2, -- seconds the crystal flies from the palm
		Warning = 0.3, -- seconds light gathers in it before it splits (so it can be dodged)
		Beams = 5,
		FanAngle = 60, -- degrees, full width of the fan
		BeamRange = 45, -- studs from the crystal
		BeamRadius = 1.1, -- studs: how fat a beam is for hitting
		BeamTime = 1.2, -- seconds the beams fire
		Ticks = 4, -- hits spread over BeamTime
		Knockback = { Push = 10, Up = 2, Ragdoll = 0, Tumble = "Blast", PushTime = 0.1 }, -- a shove per tick
		Reaction = "Stagger",
	},
	-- ===== Rare: Fire Reactions (Element + Element, Wizard Combo Spells §4 rows 1-7). Each is cast alone as its
	-- signature spell ("Cast alone") with its effects; a Reaction is its own Element (Elements above). Every number
	-- is a PLACEHOLDER (W-015), copied from the nearest Uncommon of the same Form and made a little stronger. =====
	-- Steam (Fire + Frost): "A hot cloud that hides players inside and burns a little" (Blind, Burn). The Cloud Form
	-- thrown from both hands: bursting open it scalds and blinds whoever is inside; while it stands it hides them
	-- (a white fog on their own screen, no darkness) and re-lights a small Burn on them every Tick.Every seconds.
	Steam = {
		DisplayName = "Steam",
		Icon = "♨️",
		Category = "Attack",
		Form = "Cloud",
		Source = "BothHands",
		Pose = "Steam",
		Element = "Steam",
		Effect = "Burn",
		ExtraEffects = { "Blind" }, -- the burst blinds (Effects.Blind)
		Cooldown = 9, -- PLACEHOLDER (W-029)
		Damage = 6, -- PLACEHOLDER: the scald when it bursts open
		WindUp = 0.45, -- charge time (W-037). PLACEHOLDER
		Range = 55, -- furthest spot (studs, flat) it can be thrown to
		Travel = 0.35, -- seconds the steam takes to fly from the hands to the spot
		Radius = 12, -- studs around the spot it covers. PLACEHOLDER
		Height = 12,
		Duration = 5, -- seconds it stays. PLACEHOLDER
		Vision = false, -- (Cloud option) no Shadow darkness inside: Fx/Steam.luau draws a white fog instead
		Tick = { Every = 1, Effect = "Burn" }, -- (Cloud option) "burns a little" while you stay inside. PLACEHOLDER
		Knockback = { Push = 14, Up = 4, Ragdoll = 0, Tumble = "Blast", PushTime = 0.15 }, -- a shove, no knockdown
		Reaction = "Burn",
	},
	-- Plasma (Fire + Lightning): "A crackling ball that burns and shocks on impact" (Burn, Shock). An orb (Bolt Form,
	-- Look Orb) thrown from the right palm; it explodes where it hits.
	Plasma = {
		DisplayName = "Plasma",
		Icon = "🔆",
		Category = "Attack",
		Form = "Bolt",
		Source = "RightHand",
		Look = "Orb",
		Pose = "Plasma",
		Element = "Plasma",
		Effect = "Burn",
		ExtraEffects = { "Shock" },
		Cooldown = 8, -- PLACEHOLDER (W-029)
		Damage = 14, -- at the centre of the blast, + Burn and Shock. PLACEHOLDER
		WindUp = 0.5, -- charge time (W-037). PLACEHOLDER
		Speed = 60, -- a little faster than Blaze Orb. PLACEHOLDER
		Range = 120,
		HitRadius = 2.4,
		Explode = { Radius = 9, EdgeForce = 0.5 },
		Knockback = { Push = 55, Up = 34, Ragdoll = 1.25, Tumble = "Blast", PushTime = 0 },
		Reaction = "Shock",
	},
	-- Firestorm (Fire + Wind): "A spinning wall of fire wind that pushes outward" (Burn, Knockback). The Slam Form:
	-- a ring-shaped wall of spinning fire wind rises round the caster and races outward (RingSpeed: each body is hit
	-- when the wall reaches it). Our reading of the note: a wall *around you* pushing outward (open question).
	Firestorm = {
		DisplayName = "Firestorm",
		Icon = "🌪️",
		Category = "Attack",
		Form = "Slam",
		Source = "Ground",
		Pose = "Firestorm",
		Element = "Firestorm",
		Effect = "Knockback",
		ExtraEffects = { "Burn" },
		Cooldown = 10, -- PLACEHOLDER (W-029)
		Damage = 12, -- PLACEHOLDER: + Burn
		WindUp = 0.6, -- charge time (W-037). PLACEHOLDER
		HopSpeed = 12, -- a small lift as the wizard spins up (not a jump)
		Radius = 20, -- PLACEHOLDER
		RingSpeed = 42, -- (Slam option) studs/s the wall races outward. PLACEHOLDER
		Knockback = { Push = 50, Up = 26, Ragdoll = 1.25, Tumble = "Spin", PushTime = 0 },
		Reaction = "Burn",
		EdgeForce = 0.6,
	},
	-- Lava (Fire + Earth): "A lava pool that burns anyone standing in it" (Strong Burn). New Form "Pool"
	-- (server/Forms/Pool.luau): a glob of lava lobbed from both hands splashes on the spot (Damage + Strong Burn),
	-- then the pool stays Duration seconds and re-lights a Strong Burn on anyone standing in it every TickEvery s.
	Lava = {
		DisplayName = "Lava",
		Icon = "🌋",
		Category = "Attack",
		Form = "Pool",
		Source = "BothHands",
		Pose = "Lava",
		Element = "Lava",
		Effect = "StrongBurn",
		Cooldown = 10, -- PLACEHOLDER (W-029); counted after the pool is gone
		Damage = 8, -- the splash. PLACEHOLDER
		WindUp = 0.5, -- charge time (W-037). PLACEHOLDER
		Range = 50, -- furthest spot (studs, flat). PLACEHOLDER
		Travel = 0.55, -- seconds the glob is in the air
		Radius = 8, -- studs. PLACEHOLDER
		Duration = 4, -- seconds the pool stays. PLACEHOLDER
		TickEvery = 0.5, -- how often standing in it re-lights the burn
		TickEffect = "StrongBurn",
		Knockback = { Push = 12, Up = 12, Ragdoll = 0, Tumble = "Blast", PushTime = 0.15 }, -- a splash, no knockdown
		Reaction = "Burn",
	},
	-- Geyser (Fire + Water): "Boiling water bursts up under the target" (Launch, Burn). The Pillar Form: the ground
	-- under the aimed spot hisses and bubbles (the warning), then a column of boiling water erupts and launches.
	Geyser = {
		DisplayName = "Geyser",
		Icon = "⛲",
		Category = "Attack",
		Form = "Pillar",
		Source = "Ground",
		Pose = "Geyser",
		Element = "Geyser",
		Effect = "Launch", -- (+ Effects.Launch's Up on top of the push below)
		ExtraEffects = { "Burn" },
		Cooldown = 9, -- PLACEHOLDER (W-029)
		Damage = 12, -- PLACEHOLDER
		WindUp = 0.45, -- charge time (W-037). PLACEHOLDER
		Range = 70,
		Warning = 0.55, -- seconds the ground bubbles before it erupts (dodgeable). PLACEHOLDER
		Radius = 5,
		Knockback = { Push = 8, Up = 40, Ragdoll = 1.5, Tumble = "Flip", PushTime = 0 },
		Reaction = "Soaked",
	},
	-- Dark Flame (Fire + Shadow): "Black-purple fire that burns for longer" (Long Burn). The note gives no shape, so
	-- it uses Fire's own cast-alone shape (Flame Burst's Stream): black-violet fire poured from the right palm.
	DarkFlame = {
		DisplayName = "Dark Flame",
		Icon = "🟣",
		Category = "Attack",
		Form = "Stream",
		Source = "RightHand",
		Pose = "DarkFlame",
		Element = "DarkFlame",
		Effect = "LongBurn",
		Cooldown = 8, -- PLACEHOLDER (W-029)
		WindUp = 0.45, -- charge time (W-037). PLACEHOLDER
		StreamTime = 0.9, -- seconds the flames pour out
		Ticks = 5,
		Damage = 3, -- per tick, + Long Burn. PLACEHOLDER
		Range = 22,
		ConeAngle = 40,
		Knockback = { Push = 14, Up = 4, Ragdoll = 0, Tumble = "Blast", PushTime = 0.15 }, -- a shove per tick, no knockdown
		Reaction = "Burn",
	},
	-- Solar Flare (Fire + Light): "A huge bright fire burst around you" (Burn, Blind). The Flash Form (bursts from
	-- the chest) without Flash's heal (Heal is Light + Form only; this Reaction's effects are Burn and Blind).
	SolarFlare = {
		DisplayName = "Solar Flare",
		Icon = "☀️",
		Category = "Attack",
		Form = "Flash",
		Source = "Chest",
		Pose = "SolarFlare",
		Element = "SolarFlare",
		Effect = "Burn",
		ExtraEffects = { "Blind" },
		Cooldown = 10, -- PLACEHOLDER (W-029)
		Damage = 12, -- PLACEHOLDER
		WindUp = 0.65, -- a longer charge for a huge burst (W-037). PLACEHOLDER
		Radius = 22, -- "huge": Flash is 15. PLACEHOLDER
		Knockback = { Push = 60, Up = 26, Ragdoll = 1.25, Tumble = "Blast", PushTime = 0 },
		Reaction = "Burn",
	},
	-- ===== Rare: Techniques 1-7 (Form + Form, cast in Arcane; Wizard Combo Spells §5 rows 1-7). Each is its own shape
	-- and look (W-038). Server: Mortar / Volley = Forms/Lob, Turret = Forms/Turret (+ Forms/Shot), Rapid Fire /
	-- Cluster Bomb / Harpoon = Forms/Bolt (options Burst / Cluster / Pull), Comet = Forms/Dash (option Comet,
	-- Forms/Comet). Every number PLACEHOLDER (W-015); cooldowns 5-10 s (W-029). =====
	-- Bolt + Slam: "A lobbed shot that pounds the ground where it lands" (Forms/Lob: one heavy shell)
	Mortar = {
		DisplayName = "Mortar",
		Icon = "🧨",
		Category = "Attack",
		Form = "Lob",
		Source = "BothHands",
		Pose = "Mortar",
		Element = "Arcane",
		Cooldown = 8, -- PLACEHOLDER (W-029)
		WindUp = 0.5, -- PLACEHOLDER (W-037)
		Damage = 16, -- PLACEHOLDER: at the centre of the landing
		Range = 70, -- furthest spot (studs, flat) it can be lobbed to. PLACEHOLDER
		FlightTime = 0.95, -- seconds in the air (the landing spot is marked meanwhile, so it can be dodged). PLACEHOLDER
		Apex = 14, -- studs over the straight line at the top of the arc. PLACEHOLDER
		HitRadius = 1.2, -- studs: how fat the shell is when it hits a wall or a body on the way
		Radius = 10, -- studs around the landing it pounds. PLACEHOLDER
		EdgeForce = 0.45, -- force at the edge of the landing
		Knockback = { Push = 45, Up = 60, Ragdoll = 1.5, Tumble = "Flip", PushTime = 0 },
		Reaction = "Flinch",
	},
	-- Bolt + Beam: "A quick stream of small bolts" (Forms/Bolt with Burst)
	RapidFire = {
		DisplayName = "Rapid Fire",
		Icon = "⏩",
		Category = "Attack",
		Form = "Bolt",
		Source = "BothHands", -- the bolts pour out of both open palms in turn (owner 2026-12-10: no gun, from the hands)
		Pose = "RapidFire",
		Element = "Arcane",
		Cooldown = 8, -- PLACEHOLDER (W-029)
		WindUp = 0.3, -- PLACEHOLDER (W-037)
		Damage = 3, -- PLACEHOLDER: per bolt
		Speed = 170, -- studs/s
		Range = 120,
		HitRadius = 1.0,
		Burst = { Count = 8, Gap = 0.09, Spread = 3 }, -- bolts, seconds apart, degrees of scatter. PLACEHOLDER
		Busy = 0.63, -- = (Count - 1) * Gap: can't cast anything else while it fires
		Knockback = { Push = 10, Up = 3, Ragdoll = 0, Tumble = "Blast", PushTime = 0.08 }, -- a jolt per bolt, stays up
		Reaction = "Stagger",
	},
	-- Bolt + Orb: "An orb that bursts into bolts flying outward" (Forms/Bolt with Explode + Cluster, Forms/Cluster)
	ClusterBomb = {
		DisplayName = "Cluster Bomb",
		Icon = "🎇",
		Category = "Attack",
		Form = "Bolt",
		Source = "RightHand",
		Pose = "ClusterBomb",
		Element = "Arcane",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		Damage = 10, -- PLACEHOLDER: the orb's blast (centre)
		Speed = 55, -- slow, like an orb
		Range = 90,
		HitRadius = 2.2,
		Explode = { Radius = 7, EdgeForce = 0.5 }, -- PLACEHOLDER
		-- the bolts it bursts into: count, speed, how far they fly, how fat, how much they tip up, damage each, most
		-- of them that can hit one player, their own push. PLACEHOLDER
		Cluster = {
			Count = 8,
			Speed = 75,
			Range = 22,
			HitRadius = 0.8,
			Rise = 0.12,
			Damage = 4,
			MaxHitsEach = 2,
			Knock = { Push = 16, Up = 8, Ragdoll = 0, Tumble = "Blast", PushTime = 0.1 },
		},
		Knockback = { Push = 45, Up = 35, Ragdoll = 1.25, Tumble = "Blast", PushTime = 0 },
		Reaction = "Flinch",
	},
	-- Bolt + Wall: "A small tower that shoots bolts at nearby players" (Forms/Turret + Forms/Shot)
	Turret = {
		DisplayName = "Turret",
		Icon = "🗼",
		Category = "Attack",
		Form = "Turret",
		Source = "Ground",
		Pose = "Turret",
		Element = "Arcane",
		Cooldown = 9, -- PLACEHOLDER (W-029); counted from when the tower goes away
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		Damage = 4, -- PLACEHOLDER: per bolt
		Distance = 6, -- studs in front of the caster it rises. PLACEHOLDER
		Duration = 5, -- seconds it stands. PLACEHOLDER
		-- eye height over the ground, how far it sees, seconds between shots, first shot after rising, bolt speed,
		-- bolt fatness, how much it leads a running target (0..1). PLACEHOLDER
		Turret = { Height = 3.9, Range = 35, Every = 0.6, FirstShot = 0.5, Speed = 110, HitRadius = 0.9, Lead = 0.6 },
		Knockback = { Push = 12, Up = 4, Ragdoll = 0, Tumble = "Blast", PushTime = 0.1 }, -- a jolt, stays up
		Reaction = "Stagger",
	},
	-- Bolt + Rain: "A fan of bolts arcing down on the aimed area" (Forms/Lob with Volley)
	Volley = {
		DisplayName = "Volley",
		Icon = "🏹",
		Category = "Attack",
		Form = "Lob",
		Source = "RightHand",
		Pose = "Volley",
		Element = "Arcane",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		Damage = 6, -- PLACEHOLDER: per bolt
		Range = 75, -- furthest spot (studs, flat). PLACEHOLDER
		FlightTime = 0.8, -- seconds each bolt is in the air. PLACEHOLDER
		Apex = 12, -- studs. PLACEHOLDER
		HitRadius = 0.8,
		Radius = 4, -- studs round each landing. PLACEHOLDER
		EdgeForce = 0.6,
		MaxHitsEach = 2, -- most bolts that can hit one player. PLACEHOLDER
		Volley = { Count = 7, Stagger = 0.06, Width = 12, Depth = 2.5 }, -- bolts, s apart, fan width, jitter. PLACEHOLDER
		Knockback = { Push = 14, Up = 10, Ragdoll = 0, Tumble = "Blast", PushTime = 0.12 },
		Reaction = "Flinch",
	},
	-- Bolt + Hook: "A long-range hook" (Forms/Bolt with Pull: Hook's pull, much further and faster)
	Harpoon = {
		DisplayName = "Harpoon",
		Icon = "🔱",
		Category = "Attack",
		Form = "Bolt",
		Source = "RightHand",
		Pose = "Harpoon",
		Element = "Arcane",
		Cooldown = 10, -- PLACEHOLDER (W-029)
		WindUp = 0.4, -- PLACEHOLDER (W-037)
		Damage = 8, -- PLACEHOLDER
		Speed = 190,
		Range = 120, -- "long-range": Arcane Hook is 60. PLACEHOLDER
		HitRadius = 1.4,
		Pull = { StopAt = 5 }, -- pulled until this many studs in front of the caster
		Knockback = { Push = 100, Up = 6, Ragdoll = 0, Tumble = "Blast", PushTime = 0.7 }, -- pull speed; stays standing
		Reaction = "Yank",
	},
	-- Bolt + Dash: "You fly forward as a bolt and explode at the end" (Forms/Dash with Comet, Forms/Comet)
	Comet = {
		DisplayName = "Comet",
		Icon = "🌠",
		Category = "Attack",
		Form = "Dash",
		Source = "Feet",
		Pose = "Comet",
		Element = "Arcane",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.35, -- PLACEHOLDER (W-037)
		Damage = 14, -- PLACEHOLDER: the blast (the flight itself hits nobody)
		Distance = 34, -- PLACEHOLDER
		DashTime = 0.38, -- PLACEHOLDER
		HitRadius = 4,
		Comet = { Radius = 10, EdgeForce = 0.45 }, -- the blast where it ends. PLACEHOLDER
		Knockback = { Push = 55, Up = 50, Ragdoll = 1.5, Tumble = "Flip", PushTime = 0 },
		Reaction = "Flinch",
	},
	-- ===== Rare: Lightning / Wind Reactions (Wizard Combo Spells §4, rows 14-22). Each is cast alone as its "Cast
	-- alone" line says, in its own Element (Elements above), with that row's effects (Knockback goes in Effect so
	-- HitService makes the push harder; a second effect goes in ExtraEffects). Pull, Speed and the chaining Shock
	-- are new effects owned here (StatusService.pull / Speed, server/Forms/Chain.luau Chain.jump). The notes give
	-- only the one-line description, so EVERY number is a PLACEHOLDER (W-015); cooldowns 5-10 s (W-029). =====
	-- Storm (Lightning + Wind): "a thundercloud that follows the target and strikes" (Shock, Knockback). Form "Storm"
	-- (server/Forms/Storm.luau): a thundercloud forms over the body nearest the aim and drifts after it for Duration
	-- s; every StrikeEvery s lightning hits the ground under it (StrikeRadius): Damage, a hard push, Shock.
	Storm = {
		DisplayName = "Storm",
		Icon = "⛈️",
		Category = "Attack",
		Form = "Storm",
		Pose = "Storm",
		Source = "BothHands", -- wind and current whirled between the raised hands, flung up into the sky
		Element = "Storm",
		Effect = "Knockback",
		ExtraEffects = { "Shock" },
		Cooldown = 10, -- PLACEHOLDER (W-029); counted from when the cloud is gone
		WindUp = 0.5, -- PLACEHOLDER (W-037)
		Damage = 7, -- each strike. PLACEHOLDER
		Range = 70, -- studs: the target must be this close to the caster
		SnapRadius = 12, -- studs: the body nearest the aim within this is the one the cloud follows
		Height = 22, -- studs above the ground the cloud hangs
		Duration = 4, -- seconds the cloud lives
		FollowSpeed = 9, -- studs/s it drifts after the target (slower than running, so it can be outrun)
		FirstStrike = 0.9, -- seconds before the first strike (time to see it coming)
		StrikeEvery = 1.1, -- seconds between strikes
		StrikeRadius = 5, -- studs round the spot under the cloud that a strike hits
		Knockback = { Push = 26, Up = 14, Ragdoll = 0, Tumble = "Blast", PushTime = 0.18 }, -- x Knockback.Scale
		Reaction = "Shock",
	},
	-- Magnet (Lightning + Earth): "pulls nearby players together" (Pull). Form "Magnet" (server/Forms/Magnet.luau):
	-- a charged lodestone is hurled at the aimed spot; for PullTime s it drags everyone within Radius toward it
	-- (Effects Pull with these numbers), then it snaps: everyone within SnapRadius takes Damage and a jolt.
	Magnet = {
		DisplayName = "Magnet",
		Icon = "🧲",
		Category = "Attack",
		Form = "Magnet",
		Pose = "Magnet",
		Source = "BothHands", -- a lodestone pulled together out of grit and current between both palms
		Element = "Magnet",
		Effect = "Pull",
		Cooldown = 10, -- PLACEHOLDER (W-029)
		WindUp = 0.5, -- PLACEHOLDER (W-037)
		Damage = 8, -- the snap at the end (the notes give Magnet no damage: open question). PLACEHOLDER
		Range = 55,
		Travel = 0.45, -- seconds the stone flies
		Radius = 14, -- studs: everyone this close is pulled
		PullTime = 1.4, -- seconds the pull lasts
		PullSpeed = 20, -- studs/s at most
		StopAt = 3, -- studs from the stone they stop (they crowd round it, never through it)
		SnapRadius = 6, -- studs: hit by the snap
		Knockback = { Push = 14, Up = 10, Ragdoll = 0, Tumble = "Blast", PushTime = 0.12 }, -- a jolt
		Reaction = "Shock",
	},
	-- Chain Shock (Lightning + Water): "lightning that jumps between nearby players" (Shock, chains). Form "Chain"
	-- (server/Forms/Chain.luau): lightning strikes the body nearest the aim at once, then jumps body to body
	-- (Chain: Jumps, Reach, JumpDelay; each jump deals Damage x Falloff^n). Each body is hit once.
	ChainShock = {
		DisplayName = "Chain Shock",
		Icon = "🔗",
		Category = "Attack",
		Form = "Chain",
		Pose = "ChainShock",
		Source = "RightHand", -- a ball of charged water in the palm, flung open-handed
		Element = "ChainShock",
		Effect = "Shock",
		Cooldown = 8, -- PLACEHOLDER (W-029)
		WindUp = 0.4, -- PLACEHOLDER (W-037)
		Damage = 9, -- the first body. PLACEHOLDER
		Range = 50, -- studs
		SnapRadius = 7, -- a body this close to the aim is hit even if you missed a little
		Chain = { Jumps = 3, Reach = 16, JumpDelay = 0.12, Damage = 9, Falloff = 0.8 }, -- PLACEHOLDER
		Knockback = { Push = 10, Up = 6, Ragdoll = 0, Tumble = "Blast", PushTime = 0.1 }, -- a jolt
		Reaction = "Shock",
	},
	-- Black Thunder (Lightning + Shadow): "a dark mark appears, then lightning strikes it after a delay" (Shock,
	-- Blind). Form "Mark" (server/Forms/Mark.luau): a dark mark on the aimed spot; Delay s later black lightning
	-- strikes it: everyone within Radius takes Damage, is knocked down, Shocked and Blinded.
	BlackThunder = {
		DisplayName = "Black Thunder",
		Icon = "🌩️",
		Category = "Attack",
		Form = "Mark",
		Pose = "BlackThunder",
		Source = "RightHand", -- a knot of black current in the palm, pointed down at the spot
		Element = "BlackThunder",
		Effect = "Shock",
		ExtraEffects = { "Blind" },
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		Damage = 18, -- a big hit: it can be dodged. PLACEHOLDER
		Range = 65,
		Delay = 1.1, -- seconds between the mark and the strike (time to get out)
		Radius = 6.5,
		Knockback = { Push = 18, Up = 30, Ragdoll = 1.25, Tumble = "Blast", PushTime = 0 },
		Reaction = "Shock",
	},
	-- Laser (Lightning + Light): "an instant, long, thin beam; high damage, no effect". Form "Laser"
	-- (server/Forms/Laser.luau): after the charge one razor-thin beam fires instantly to the first body or wall on the
	-- line (Range). No status effect: its effect is the high Damage.
	Laser = {
		DisplayName = "Laser",
		Icon = "🔆",
		Category = "Attack",
		Form = "Laser",
		Pose = "Laser",
		Source = "RightHand", -- light gathered to a needle point at the pointing fingertips
		Element = "Laser",
		Cooldown = 8, -- PLACEHOLDER (W-029)
		WindUp = 0.55, -- a slightly longer aim for an instant hit (W-037). PLACEHOLDER
		Damage = 22, -- "high damage". PLACEHOLDER
		Range = 160, -- "long". PLACEHOLDER
		Radius = 0.6, -- studs: how thick the hit line is
		Knockback = { Push = 12, Up = 4, Ragdoll = 0, Tumble = "Blast", PushTime = 0.1 }, -- a jolt
		Reaction = "Stagger",
	},
	-- Sandstorm (Wind + Earth): "a sand cloud that blinds and pushes" (Blind, Knockback). Form "Swirl", Mode "Gusts"
	-- (server/Forms/Swirl.luau): the sand cloud rolls out to the spot (Travel); whoever is inside when it lands is
	-- hit and pushed out; for Duration s it gusts every Gust.Every s (Gust.Damage, a smaller push, Blind again).
	Sandstorm = {
		DisplayName = "Sandstorm",
		Icon = "🏜️",
		Category = "Attack",
		Form = "Swirl",
		Mode = "Gusts",
		Pose = "Sandstorm",
		Source = "BothHands", -- sand whirled up between the hands and swept out
		Element = "Sandstorm",
		Effect = "Knockback",
		ExtraEffects = { "Blind" },
		Cooldown = 10, -- PLACEHOLDER (W-029); counted from when the cloud settles
		WindUp = 0.5, -- PLACEHOLDER (W-037)
		Damage = 6, -- when it lands. PLACEHOLDER
		Range = 50,
		Travel = 0.5, -- seconds it rolls out
		Radius = 11,
		Height = 12,
		Duration = 3.5, -- seconds it stays
		-- owner 2026-12-10 ("stuff like blizzard"): whoever the landing hits is swept up and whirled round in the
		-- storm, limp, then thrown out (Forms/WindCarry.luau). PLACEHOLDER
		Carry = { Time = 1.4, Rise = 8, Orbit = 6, Spin = 4.5, Pull = 5, Ragdoll = 1.5, Throw = 35, ThrowUp = 16 },
		Gust = { Every = 1, Damage = 2, Push = 12, Up = 3, PushTime = 0.12 }, -- (Blind flashes a body once a second at most)
		Knockback = { Push = 24, Up = 8, Ragdoll = 0, Tumble = "Spin", PushTime = 0.15 },
		Reaction = "Stagger",
	},
	-- Hurricane (Wind + Water): "a big swirl that pulls players in, then throws them out" (Soaked, Knockback). Form
	-- "Swirl", Mode "PullThrow": the swirl forms on the spot (Travel), drags everyone within Radius round and in
	-- for PullTime s (Pull with Spin), then bursts: everyone within ThrowRadius takes Damage, is thrown out, Soaked.
	Hurricane = {
		DisplayName = "Hurricane",
		Icon = "🌀",
		Category = "Attack",
		Form = "Swirl",
		Mode = "PullThrow",
		Pose = "Hurricane",
		Source = "BothHands", -- water and wind spun between both hands, then thrown down at the spot
		Element = "Hurricane",
		Effect = "Knockback",
		ExtraEffects = { "Soaked" },
		Cooldown = 10, -- PLACEHOLDER (W-029)
		WindUp = 0.5, -- PLACEHOLDER (W-037)
		Damage = 12, -- the burst. PLACEHOLDER
		Range = 55,
		Travel = 0.4,
		Radius = 15, -- studs: pulled in from this far
		Height = 14,
		PullTime = 1.6, -- seconds it pulls
		PullSpeed = 18,
		StopAt = 2.5,
		Spin = 0.7, -- 0..1: how much sideways spin is mixed into the pull
		ThrowRadius = 7, -- studs: thrown out by the burst
		-- owner 2026-12-10: caught bodies (Damage when caught) fly round inside the funnel, limp, until the burst
		-- throws them out (Forms/WindCarry.luau; Time = what is left of PullTime). PLACEHOLDER
		Carry = { Rise = 10, Orbit = 4, Spin = 6, Pull = 6, Ragdoll = 1.25, Throw = 45, ThrowUp = 30 },
		Knockback = { Push = 40, Up = 34, Ragdoll = 1.25, Tumble = "Spin", PushTime = 0 },
		Reaction = "Soaked",
	},
	-- Smoke (Wind + Shadow): "a smoke screen; you're hidden inside it" (Blind). Form "Screen"
	-- (server/Forms/Screen.luau): thick smoke rolls out round the caster's feet and stands for Duration s; the caster
	-- is hidden while inside it (others can't see them, they can still be hit); anyone else inside is Blinded (again
	-- every BlindEvery s). No damage, no push.
	Smoke = {
		DisplayName = "Smoke",
		Icon = "💨",
		Category = "Attack",
		Form = "Screen",
		Pose = "Smoke",
		Source = "Feet", -- slammed down at the caster's own feet
		Element = "Smoke",
		Effect = "Blind",
		Cooldown = 10, -- PLACEHOLDER (W-029); counted from when the smoke clears
		WindUp = 0.35, -- PLACEHOLDER (W-037)
		Damage = 0, -- it hides and blinds, no damage
		Radius = 10,
		Height = 9,
		Duration = 5,
		BlindEvery = 1, -- seconds (Blind flashes a body once a second at most)
		Reaction = "Flinch",
	},
	-- Aurora (Wind + Light): "glowing ribbons around you that speed you up" (Speed). Form "Aura"
	-- (server/Forms/Aura.luau): the caster walks faster for Effects.Speed.Time s (Effects.Speed). Hits nobody.
	Aurora = {
		DisplayName = "Aurora",
		Icon = "🌌",
		Category = "Attack",
		Form = "Aura",
		Pose = "Aurora",
		Source = "Chest", -- ribbons of light unfurl from the body
		Element = "Aurora",
		Effect = "Speed",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.4, -- PLACEHOLDER (W-037)
		Damage = 0, -- it only speeds you up
		Reaction = "Flinch",
	},
	-- ===== Rare: Techniques 22-28 (Form + Form, cast in Arcane; Wizard Combo Spells §5 rows 22-28). Each is its own
	-- shape and look (W-038). Rolling Orb and Bomber Run are Dashes (Bomber Run: option Bombs, Forms/BomberRun),
	-- Pin is a Hook bolt (option Pin, Forms/Pin), Bulldozer is a Wall with a long advance (W-039/W-040); Cage, Sky
	-- Lift and Grapple have their own server shapes (Forms/Cage, SkyLift, Grapple). Every number PLACEHOLDER (W-015);
	-- cooldowns 5-10 s (W-029). =====
	-- Orb + Dash: "You roll forward inside an orb, knocking players aside" (Forms/Dash: the plain dash path hits)
	RollingOrb = {
		DisplayName = "Rolling Orb",
		Icon = "🔵",
		Category = "Attack",
		Form = "Dash",
		Source = "Chest",
		Pose = "RollingOrb",
		Element = "Arcane",
		Cooldown = 8, -- PLACEHOLDER (W-029)
		WindUp = 0.35, -- PLACEHOLDER (W-037)
		Damage = 12, -- PLACEHOLDER: anyone the orb rolls into
		Distance = 34, -- studs rolled. PLACEHOLDER
		DashTime = 0.55, -- seconds (a roll: slower than Arcane Dash). PLACEHOLDER
		HitRadius = 4.5, -- studs either side of the path (the orb is wider than a body). PLACEHOLDER
		Knockback = { Push = 65, Up = 35, Ragdoll = 1.25, Tumble = "Roll", PushTime = 0 }, -- knocked aside and down
		Reaction = "Flinch",
	},
	-- Wall + Rain: "Walls drop from the sky around the target" (Forms/Cage.luau). W-040: they topple inward at the end.
	Cage = {
		DisplayName = "Cage",
		Icon = "🧱",
		Category = "Attack",
		Form = "Cage",
		Source = "RightHand",
		Pose = "Cage",
		Element = "Arcane",
		Cooldown = 9, -- PLACEHOLDER (W-029); counted from when the walls go away
		WindUp = 0.4, -- PLACEHOLDER (W-037)
		Damage = 10, -- PLACEHOLDER: when the walls land (under a wall: thrown out; inside: shaken, stays boxed in)
		Range = 60, -- furthest spot (studs, flat). PLACEHOLDER
		Warning = 0.8, -- seconds the square glows before the walls fall (so it can be dodged). PLACEHOLDER
		Height = 9, -- PLACEHOLDER
		Duration = 3, -- seconds the walls stand. PLACEHOLDER
		Cage = {
			Snap = 6, -- snaps onto an enemy this close (studs, flat) to the aim. PLACEHOLDER
			Half = 5, -- studs from the middle to each wall (a 10 x 10 box). PLACEHOLDER
			Thickness = 1, -- PLACEHOLDER
			Fall = 0.3, -- seconds the walls take to drop out of the sky. PLACEHOLDER
			Crash = { Fall = 0.35, Damage = 10, Push = 30, Up = 40, Ragdoll = 1.25, Tumble = "Flip" }, -- W-040. PLACEHOLDER
		},
		Knockback = { Push = 40, Up = 18, Ragdoll = 0, Tumble = "Blast", PushTime = 0.2 }, -- the landing: a shove, no knockdown
		Reaction = "Stagger",
	},
	-- Wall + Hook: "Pull the target and slam them into a wall" (Forms/Bolt with Pull + option Pin, Forms/Pin.luau)
	Pin = {
		DisplayName = "Pin",
		Icon = "📌",
		Category = "Attack",
		Form = "Bolt",
		Source = "RightHand",
		Look = "Hook",
		Pose = "Pin",
		Element = "Arcane",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.3, -- PLACEHOLDER (W-037)
		Damage = 4, -- PLACEHOLDER: the hook's bite (the slam into the wall is Pin.Damage)
		Speed = 140,
		Range = 55, -- PLACEHOLDER
		HitRadius = 1.6,
		Pull = { StopAt = 4 }, -- pulled toward the caster; the wall rises in the way
		Pin = {
			WallAt = 6, -- studs in front of the caster the wall rises (just behind the victim if they are closer). PLACEHOLDER
			Width = 6, -- PLACEHOLDER
			Height = 7, -- PLACEHOLDER
			Thickness = 1.2,
			WallTime = 1.6, -- seconds the wall stands before it shatters. PLACEHOLDER
			Damage = 12, -- the slam into the wall. PLACEHOLDER
			Bounce = 18, -- studs/s thrown back off the wall. PLACEHOLDER
			Up = 14, -- PLACEHOLDER
			Ragdoll = 1.5, -- crumples at its foot (W-030). PLACEHOLDER
		},
		Knockback = { Push = 75, Up = 4, Ragdoll = 0, Tumble = "Blast", PushTime = 0.4 }, -- pull speed; stays standing
		Reaction = "Yank",
	},
	-- Wall + Dash: "A wall that moves forward, pushing everyone" (Forms/Wall: a long, fast Advance, W-039/W-040)
	Bulldozer = {
		DisplayName = "Bulldozer",
		Icon = "🚜",
		Category = "Attack",
		Form = "Wall",
		Source = "Ground",
		Pose = "Bulldozer",
		Element = "Arcane",
		Cooldown = 9, -- PLACEHOLDER (W-029); counted from when the wall goes away
		WindUp = 0.4, -- PLACEHOLDER (W-037)
		Damage = 0,
		Distance = 5, -- studs in front of the caster it rises. PLACEHOLDER
		Width = 12, -- PLACEHOLDER
		Height = 7, -- PLACEHOLDER
		Thickness = 1.5,
		Duration = 2.2, -- seconds from rising to the crash (it drives for Advance.Time of that). PLACEHOLDER
		Advance = { Speed = 22, Time = 1.6, Shove = 1.3, Up = 6, Damage = 10 }, -- ~35 studs, carrying people along. PLACEHOLDER (Q-W41)
		Crash = { Fall = 0.35, Reach = 8, Damage = 10, Push = 50, Up = 30, Ragdoll = 1.25, Tumble = "Flip" }, -- W-040. PLACEHOLDER
	},
	-- Rain + Hook: "Pull the target up into the air" (Forms/SkyLift.luau)
	SkyLift = {
		DisplayName = "Sky Lift",
		Icon = "🪝",
		Category = "Attack",
		Form = "SkyLift",
		Source = "RightHand",
		Pose = "SkyLift",
		Element = "Arcane",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.4, -- PLACEHOLDER (W-037)
		Damage = 10, -- PLACEHOLDER: the grab
		Range = 60, -- furthest spot (studs, flat). PLACEHOLDER
		Warning = 0.7, -- seconds the rune glows before the claw drops (so it can be dodged). PLACEHOLDER
		Radius = 5, -- studs: who the claw grabs. PLACEHOLDER
		Lift = {
			Snap = 6, -- snaps onto an enemy this close (studs, flat) to the aim. PLACEHOLDER
			Height = 14, -- studs hauled up. PLACEHOLDER
			Time = 0.45, -- seconds going up. PLACEHOLDER
			Hold = 0.5, -- seconds hanging up there. PLACEHOLDER
			Spin = 6, -- radians/s the body turns while hanging
			Drop = 40, -- studs/s thrown down when let go. PLACEHOLDER
		},
		Knockback = { Push = 0, Up = 0, Ragdoll = 1.5, Tumble = "Flip", PushTime = 0 }, -- down after landing (W-030)
		Reaction = "Yank",
	},
	-- Rain + Dash: "Dash forward while bolts rain down behind you" (Forms/Dash with option Bombs, Forms/BomberRun.luau)
	BomberRun = {
		DisplayName = "Bomber Run",
		Icon = "💥",
		Category = "Attack",
		Form = "Dash",
		Source = "Feet",
		Pose = "BomberRun",
		Element = "Arcane",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.3, -- PLACEHOLDER (W-037)
		Damage = 6, -- PLACEHOLDER: per bolt
		Distance = 32, -- PLACEHOLDER
		DashTime = 0.5, -- PLACEHOLDER
		HitRadius = 4, -- (the body hits nobody: the bolts do)
		Bombs = {
			Drops = 6, -- bolts per run. PLACEHOLDER
			Every = 0.08, -- seconds between bolts. PLACEHOLDER
			Delay = 0.05, -- seconds after the run starts before the first. PLACEHOLDER
			Behind = 3, -- studs behind the caster they are called down. PLACEHOLDER
			Spread = 3, -- studs left / right of the path. PLACEHOLDER
			Fall = 0.35, -- seconds a bolt takes to fall (its mark glows meanwhile). PLACEHOLDER
			Radius = 4, -- studs round each landing. PLACEHOLDER
			MaxHitsEach = 2, -- most bolts that can hit one player. PLACEHOLDER
		},
		Knockback = { Push = 20, Up = 30, Ragdoll = 0, Tumble = "Blast", PushTime = 0.15 }, -- a jolt up, stays standing
		Reaction = "Flinch",
	},
	-- Hook + Dash: "Pull yourself to the spot you aim at" (Forms/Grapple.luau)
	Grapple = {
		DisplayName = "Grapple",
		Icon = "⚓",
		Category = "Attack",
		Form = "Grapple",
		Source = "RightHand",
		Pose = "Grapple",
		Element = "Arcane",
		Cooldown = 8, -- PLACEHOLDER (W-029)
		WindUp = 0.25, -- PLACEHOLDER (W-037)
		Damage = 8, -- PLACEHOLDER: anyone the body rushes into on the way
		Range = 50, -- PLACEHOLDER
		HitRadius = 3.5,
		Busy = 1, -- the claw's flight + the pull: can't cast anything else meanwhile. PLACEHOLDER
		Grapple = {
			HookSpeed = 160, -- studs/s the claw flies. PLACEHOLDER
			StopShort = 2.5, -- studs off a wall it stops. PLACEHOLDER
			StandHeight = 3, -- studs over a floor it lands at (hip height)
			PullSpeed = 70, -- studs/s the body is pulled. PLACEHOLDER
			MinPullTime = 0.15,
			MaxPullTime = 0.7, -- PLACEHOLDER
			Carry = 0.25, -- part of the pull speed kept for a moment after arriving (a short slide)
		},
		Knockback = { Push = 40, Up = 20, Ragdoll = 0, Tumble = "Roll", PushTime = 0.2 }, -- shoved aside, stays standing
		Reaction = "Stagger",
	},
	-- ===== Epic pilot: Reaction bolts / orbs (Reaction + Form, Wizard Combo Spells §6: the Form's shape with the
	-- Reaction's look and effects; Spell Progression: "New behaviour and 2 effects"). Each uses its Reaction's Element
	-- (colours) and its own look module Fx/<id>.luau. The new behaviour of each is our proposal (owner to approve):
	-- Plasma Bolt bursts in a tight plasma blast, Steam Orb leaves a steam cloud, Glacier Slam's spikes race outward,
	-- Chain Shock Beam chains off whoever it holds, Mud Hook's catch splatters mud on those nearby. Every number is a
	-- PLACEHOLDER (W-015); cooldowns 5-10 s (W-029). =====
	-- Plasma Bolt (Fire + Lightning + Bolt): "fast, dodgeable projectile, made of Plasma" (Burn, Shock). A fast bolt
	-- (Bolt Form) that bursts in a TIGHT plasma blast where it hits (Explode, much smaller than Plasma's orb).
	PlasmaBolt = {
		DisplayName = "Plasma Bolt",
		Icon = "🔆",
		Category = "Attack",
		Form = "Bolt",
		Source = "RightHand",
		Pose = "PlasmaBolt",
		Element = "Plasma",
		Effect = "Burn",
		ExtraEffects = { "Shock" },
		Cooldown = 7, -- PLACEHOLDER (W-029)
		Damage = 13, -- at the centre of the burst (a direct hit), + Burn and Shock. PLACEHOLDER
		WindUp = 0.4, -- PLACEHOLDER (W-037)
		Speed = 170, -- fast but dodgeable (Thunderbolt 190, Fireball 140). PLACEHOLDER
		Range = 170,
		HitRadius = 2.1,
		Explode = { Radius = 5, EdgeForce = 0.4 }, -- the tight plasma burst round the hit. PLACEHOLDER
		Knockback = { Push = 50, Up = 24, Ragdoll = 1.25, Tumble = "Blast", PushTime = 0 },
		Reaction = "Shock",
	},
	-- Steam Orb (Fire + Frost + Orb): "slow big ball, explodes on impact, made of Steam" (Blind, Burn). A slow, big
	-- orb (Bolt Form, Look Orb, Explode); where it bursts a cloud of scalding steam stays (option Linger,
	-- Forms/Linger.luau): anyone inside is burned again every Linger.Every s and sees a white fog (Steam's own trick).
	SteamOrb = {
		DisplayName = "Steam Orb",
		Icon = "♨️",
		Category = "Attack",
		Form = "Bolt",
		Source = "RightHand",
		Look = "Orb",
		Pose = "SteamOrb",
		Element = "Steam",
		Effect = "Burn",
		ExtraEffects = { "Blind" },
		Cooldown = 9, -- PLACEHOLDER (W-029)
		Damage = 13, -- at the centre of the blast, + Burn and Blind. PLACEHOLDER
		WindUp = 0.5, -- PLACEHOLDER (W-037)
		Speed = 40, -- slow (Blaze Orb 45). PLACEHOLDER
		Range = 110,
		HitRadius = 3.2, -- a big ball. PLACEHOLDER
		Explode = { Radius = 11, EdgeForce = 0.45 }, -- PLACEHOLDER
		Linger = { Radius = 7, Height = 8, Duration = 3.5, Every = 1, Effect = "Burn" }, -- the steam left behind. PLACEHOLDER
		Knockback = { Push = 50, Up = 32, Ragdoll = 1.25, Tumble = "Blast", PushTime = 0 },
		Reaction = "Burn",
	},
	-- Glacier Slam (Frost + Earth + Slam): "ground pound around you, made of Glacier" (Launch, Slow). The Slam Form; the
	-- blow sends a ring of glacier spikes bursting out of the ground and racing outward (option RingSpeed: each body is
	-- hit when the ice reaches it), launching whoever it reaches.
	GlacierSlam = {
		DisplayName = "Glacier Slam",
		Icon = "🏔️",
		Category = "Attack",
		Form = "Slam",
		Source = "Ground",
		Pose = "GlacierSlam",
		Element = "Glacier",
		Effect = "Launch",
		ExtraEffects = { "Slow" },
		Cooldown = 10, -- PLACEHOLDER (W-029)
		Damage = 13, -- PLACEHOLDER
		WindUp = 0.55, -- PLACEHOLDER (W-037)
		HopSpeed = 38,
		Radius = 18,
		RingSpeed = 45, -- studs/s the ring of spikes races out (0.4 s to the edge). PLACEHOLDER
		Knockback = { Push = 30, Up = 28, Ragdoll = 1.5, Tumble = "Flip", PushTime = 0 }, -- + Launch's Up 55
		Reaction = "Frozen",
		EdgeForce = 0.5,
	},
	-- Chain Shock Beam (Lightning + Water + Beam): "straight beam held ~1.5 s, made of Chain Shock" (Shock, chains). The
	-- Beam Form; whoever the beam holds is a conductor: lightning jumps from them on to the bodies near them (option
	-- Chain on Forms/Beam.luau, using Chain Shock's Chain.jump), at most once every Chain.Every s.
	ChainShockBeam = {
		DisplayName = "Chain Shock Beam",
		Icon = "🔗",
		Category = "Attack",
		Form = "Beam",
		Source = "RightHand",
		Pose = "ChainShockBeam",
		Element = "ChainShock",
		Effect = "Shock",
		Cooldown = 10, -- PLACEHOLDER (W-029)
		Damage = 3, -- per beam tick, + Shock (once per Shock.Immune). PLACEHOLDER
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		BeamTime = 1.5, -- seconds held (the design's "~1.5 s")
		Ticks = 6,
		Range = 55,
		Radius = 1.4,
		Chain = { Every = 0.5, Jumps = 2, Reach = 14, JumpDelay = 0.1, Damage = 4, Falloff = 0.8 }, -- PLACEHOLDER
		Knockback = { Push = 12, Up = 2, Ragdoll = 0, Tumble = "Blast", PushTime = 0.1 },
		Reaction = "Shock",
	},
	-- Mud Hook (Earth + Water + Hook): "grabs a target and pulls them to you, made of Mud" (Slow, Soaked). A hand of mud
	-- on a rope of mud (Bolt Form, Look Hook, Pull) drags the target to a stop StopAt studs in front of you; when it
	-- catches, the mud bursts (option Splatter, Forms/Splatter.luau) and splashes everyone right next to the target.
	-- Slow is Mud's heavy slow (Effects.StrongSlow, the caked legs look).
	MudHook = {
		DisplayName = "Mud Hook",
		Icon = "🟤",
		Category = "Attack",
		Form = "Bolt",
		Source = "RightHand",
		Look = "Hook",
		Pose = "MudHook",
		Element = "Mud",
		Effect = "StrongSlow",
		ExtraEffects = { "Soaked" },
		Cooldown = 9, -- PLACEHOLDER (W-029)
		Damage = 7, -- PLACEHOLDER
		WindUp = 0.3, -- PLACEHOLDER (W-037)
		Speed = 120, -- a heavy hand of mud: slower than the other hooks (140). PLACEHOLDER
		Range = 55,
		HitRadius = 1.8,
		Pull = { StopAt = 6 }, -- stops 6 studs in front of the caster (like Tractor Beam), never on him
		Splatter = { Radius = 6, Damage = 4, Push = 18, Up = 6 }, -- PLACEHOLDER
		Knockback = { Push = 70, Up = 4, Ragdoll = 0, Tumble = "Blast", PushTime = 0.4 }, -- pull speed; stays standing
		Reaction = "Yank",
	},
	-- ===== Epic pilot: Element techniques 2 (Element + Technique, Wizard Combo Spells §6: "the Technique in that
	-- Element", adding the Element's effect; Wizard Spell Progression: Epic = "new behaviour and 2 effects": the
	-- Technique's own effect + the Element's). Each looks like itself (W-038): Fx/<id>.luau. Every number
	-- PLACEHOLDER (W-015); cooldowns 5-10 s (W-029). The new behaviours are proposals for the owner to approve. =====
	-- Dash + Earth + Wall: "Wall that moves forward, pushing everyone, in Earth. Adds Launch." (Forms/Wall with a long
	-- Advance like Bulldozer). A rampart of rock ploughs forward carrying everyone along (push), and the instant it
	-- stops it heaves over and erupts: everyone in front is thrown up into the air (Launch on the crash).
	EarthBulldozer = {
		DisplayName = "Earth Bulldozer",
		Icon = "🪨",
		Category = "Attack",
		Form = "Wall",
		Source = "Ground",
		Pose = "EarthBulldozer",
		Element = "Earth",
		Effect = "Launch", -- the crash throws everyone in front up (StatusService.shapeHit); the drive only pushes
		TouchEffects = {}, -- touching it gives nothing (Launch comes only from the crash)
		TouchRange = 0,
		EffectEvery = 1,
		Cooldown = 10, -- PLACEHOLDER (W-029); counted from when the wall goes away
		WindUp = 0.5, -- PLACEHOLDER (W-037)
		Damage = 0,
		Distance = 5, -- studs in front of the caster it rises. PLACEHOLDER
		Width = 13, -- PLACEHOLDER
		Height = 7, -- PLACEHOLDER
		Thickness = 2,
		Duration = 2.2, -- (a sliding wall falls the instant it stops: it lives Advance.Time)
		Advance = { Speed = 20, Time = 1.7, Shove = 1.35, Up = 6, Damage = 12 }, -- ~34 studs, carrying people. PLACEHOLDER
		Crash = { Fall = 0.4, Reach = 9, Damage = 14, Push = 40, Up = 25, Ragdoll = 1.25, Tumble = "Flip" }, -- + Launch. PLACEHOLDER
		Knockback = { Push = 40, Up = 25, Ragdoll = 1.25, Tumble = "Flip", PushTime = 0.2 },
		Reaction = "Flinch",
	},
	-- Hook + Orb + Wind: "Orb that pulls nearby players into it, in Wind. Adds Knockback." (Forms/Vortex, option
	-- Carry). A ball of wound-up wind hangs where it stops and drags everyone in (Pull); whoever reaches its eye is
	-- hit, swept up limp and whirled round it in the air (Forms/WindCarry, owner: wind really carries people), then
	-- flung out when it ends (Knockback makes the throw harder).
	WindVortex = {
		DisplayName = "Wind Vortex",
		Icon = "🌪️",
		Category = "Attack",
		Form = "Vortex",
		Source = "RightHand",
		Pose = "WindVortex",
		Element = "Wind",
		Effect = "Knockback", -- the throw out of the whirl is 60% harder (Effects.Knockback)
		Cooldown = 10, -- PLACEHOLDER (W-029); counted from when the orb goes away
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		Damage = 6, -- PLACEHOLDER: once, when it catches you in its eye (then you are carried: no more damage)
		Speed = 32, -- studs/s it flies. PLACEHOLDER
		Range = 45, -- PLACEHOLDER
		HitRadius = 1.5,
		Duration = 3, -- seconds it hangs, pulls and whirls. PLACEHOLDER
		PullRadius = 18, -- PLACEHOLDER
		CoreRadius = 4, -- the eye: caught and carried in here. PLACEHOLDER
		PullSpeed = 20, -- PLACEHOLDER
		Swirl = 0.5, -- more circling than the Arcane Vortex (a whirlwind). PLACEHOLDER
		DamageEvery = 0.3, -- how often the eye checks for someone to catch
		Carry = { Rise = 3, Orbit = 4.5, Spin = 5, Pull = 5, Ragdoll = 1.5, Throw = 32, ThrowUp = 18 }, -- PLACEHOLDER
		Knockback = { Push = 8, Up = 2, Ragdoll = 0, Tumble = "Blast", PushTime = 0.1 }, -- (unused: the wind moves them)
		Reaction = "Stagger",
	},
	-- Light + Orb + Wall: "Bubble around you that stops spells for a moment, in Light. Adds Heal." (Forms/Dome +
	-- DeflectService, option StopHeal). The Dome fully protects its owner (W-046); every spell it stops heals its
	-- owner a little (W-034: small heals only, capped per dome).
	LightDome = {
		DisplayName = "Light Dome",
		Icon = "🌞",
		Category = "Attack",
		Form = "Dome",
		Source = "Chest",
		Pose = "LightDome",
		Element = "Light",
		Effect = "Heal", -- given by StopHeal (the dome hits nobody)
		Cooldown = 10, -- PLACEHOLDER (W-029); counted from when the dome opens
		WindUp = 0.35, -- PLACEHOLDER (W-037)
		Damage = 0,
		Radius = 7.5, -- PLACEHOLDER
		Duration = 3, -- PLACEHOLDER
		StopHeal = { Heal = 3, Every = 0.3, Max = 12 }, -- HP per spell stopped, at most every 0.3 s, 12 per dome. PLACEHOLDER
	},
	-- Beam + Dash + Fire: "Dash forward with a beam pointed ahead, in Fire. Adds Burn." (Forms/Dash with Lance, option
	-- Trail). A lance of fire held ahead; everyone it runs through is hit and set alight, and the path is left burning
	-- for a moment (Blaze Dash's fire trail: walking through it burns).
	FireLance = {
		DisplayName = "Fire Lance",
		Icon = "🔥",
		Category = "Attack",
		Form = "Dash",
		Source = "RightHand",
		Pose = "FireLance",
		Element = "Fire",
		Effect = "Burn",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.4, -- PLACEHOLDER (W-037)
		Damage = 14, -- PLACEHOLDER: anyone the lance or the body passes, once
		Distance = 32, -- PLACEHOLDER
		DashTime = 0.35, -- PLACEHOLDER
		HitRadius = 4,
		Lance = { Reach = 13, Width = 2.2 }, -- PLACEHOLDER
		Trail = { Kind = "Fire", Time = 2.5, Width = 3, Every = 0.5 }, -- the burning path. PLACEHOLDER
		Knockback = { Push = 55, Up = 25, Ragdoll = 1.25, Tumble = "Roll", PushTime = 0 },
		Reaction = "Flinch",
	},
	-- Frost + Rain + Wall: "Walls drop from the sky around the target, in Frost. Adds Slow." (Forms/Cage, option
	-- Chill). Walls of ice crystals stab down round the target (lid and floor, W-046); inside, the cold slows you again
	-- every second; at the end the ice shatters in on whoever is still there.
	FrostCage = {
		DisplayName = "Frost Cage",
		Icon = "🧊",
		Category = "Attack",
		Form = "Cage",
		Source = "RightHand",
		Pose = "FrostCage",
		Element = "Frost",
		Effect = "Slow",
		Cooldown = 10, -- PLACEHOLDER (W-029); counted from when the walls go away
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		Damage = 10, -- PLACEHOLDER: when the walls land
		Range = 60, -- PLACEHOLDER
		Warning = 0.8, -- PLACEHOLDER
		Height = 9, -- PLACEHOLDER
		Duration = 3, -- PLACEHOLDER
		Cage = {
			Snap = 6, -- PLACEHOLDER
			Half = 5, -- PLACEHOLDER
			Thickness = 1.2,
			Fall = 0.3, -- PLACEHOLDER
			Chill = { Every = 1 }, -- Slow given again every second inside. PLACEHOLDER
			Crash = { Fall = 0.3, Damage = 12, Push = 30, Up = 40, Ragdoll = 1.25, Tumble = "Flip" }, -- PLACEHOLDER
		},
		Knockback = { Push = 40, Up = 18, Ragdoll = 0, Tumble = "Blast", PushTime = 0.2 },
		Reaction = "Stagger",
	},
	-- ===== Epic pilot: Element techniques 1 (Element + Technique, Wizard Combo Spells §6: "the Technique in that
	-- Element", adding the Element's effect; Spell Progression: Epic = "New behaviour and 2 effects"). Each uses its
	-- Rare Technique's server Form with a small Epic option, the Element's look and effect, and a second effect.
	-- The second effect and the new behaviour are PROPOSALS (the notes don't spell them out); every number is a
	-- PLACEHOLDER (W-015); cooldowns 5-10 s (W-029). Looks: Fx/<id>.luau. =====
	-- Bolt + Fire + Slam: "Lobbed shot that pounds the ground where it lands, in Fire. Adds Burn." Mortar (Forms/Lob)
	-- as a shell of molten rock. Effects: Launch (the pound throws bodies up, Effects.Launch) + Burn. New behaviour
	-- (PROPOSAL): it leaves a burning crater for Crater.Duration s; walking through it keeps you burning (Forms/Crater).
	FireMortar = {
		DisplayName = "Fire Mortar",
		Icon = "☄️",
		Category = "Attack",
		Form = "Lob",
		Source = "BothHands",
		Pose = "FireMortar",
		Element = "Fire",
		Effect = "Launch", -- (part of the hit: StatusService.shapeHit)
		ExtraEffects = { "Burn" },
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.55, -- PLACEHOLDER (W-037)
		Damage = 18, -- PLACEHOLDER: at the centre of the landing (Mortar 16)
		Range = 70, -- PLACEHOLDER
		FlightTime = 1.0, -- PLACEHOLDER (the landing is marked meanwhile, so it can be dodged)
		Apex = 16, -- PLACEHOLDER
		HitRadius = 1.4,
		Radius = 11, -- PLACEHOLDER (Mortar 10)
		EdgeForce = 0.45,
		Crater = { Radius = 6, Duration = 3, TickEvery = 0.5, TickEffect = "Burn" }, -- PLACEHOLDER
		Knockback = { Push = 40, Up = 30, Ragdoll = 1.5, Tumble = "Flip", PushTime = 0 }, -- + Launch's Up 55
		Reaction = "Flinch",
	},
	-- Bolt + Frost + Hook: "Long-range hook, in Frost. Adds Slow." Harpoon (Forms/Bolt with Pull) as a harpoon of ice
	-- on a frozen chain. Effects: Slow + Root (PROPOSAL: on arrival the victim's feet freeze to the ground in front
	-- of the caster). New behaviour (PROPOSAL): it REELS the victim in steadily (Forms/Reel) instead of one long
	-- shove, so the victim always stops Pull.StopAt studs in front of the caster, never on him.
	FrostHarpoon = {
		DisplayName = "Frost Harpoon",
		Icon = "🧊",
		Category = "Attack",
		Form = "Bolt",
		Source = "RightHand",
		Pose = "FrostHarpoon",
		Element = "Frost",
		Effect = "Slow",
		Cooldown = 10, -- PLACEHOLDER (W-029)
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		Damage = 10, -- PLACEHOLDER (Harpoon 8)
		Speed = 180,
		Range = 120, -- "long-range" (Harpoon 120). PLACEHOLDER
		HitRadius = 1.4,
		Pull = { StopAt = 6 }, -- stops 6 studs in front of the caster (like Tractor Beam), never on him
		Reel = { Speed = 75, Time = 2.2, Tick = 0.06, Arrive = "Root" }, -- studs/s, most seconds, s per shove. PLACEHOLDER
		Knockback = { Push = 75, Up = 6, Ragdoll = 0, Tumble = "Blast", PushTime = 0.7 }, -- (the Reel does the moving)
		Reaction = "Yank",
	},
	-- Bolt + Lightning + Orb: "Orb that bursts into bolts flying outward, in Lightning. Adds Shock." Cluster Bomb
	-- (Forms/Bolt Explode + Cluster) as a ball of storm. Effects: Shock + chaining Shock. New behaviour (PROPOSAL):
	-- every lightning bolt that hits a body jumps on to the next body nearby (Cluster.Chain, Forms/Chain).
	LightningClusterBomb = {
		DisplayName = "Lightning Cluster Bomb",
		Icon = "⚡",
		Category = "Attack",
		Form = "Bolt",
		Source = "RightHand",
		Pose = "LightningClusterBomb",
		Element = "Lightning",
		Effect = "Shock",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		Damage = 12, -- PLACEHOLDER: the orb's blast (centre)
		Speed = 58, -- slow, like an orb
		Range = 90,
		HitRadius = 2.2,
		Explode = { Radius = 8, EdgeForce = 0.5 }, -- PLACEHOLDER
		-- the lightning bolts it bursts into (see ClusterBomb) and, new, the jump each one makes after a hit
		Cluster = {
			Count = 10,
			Speed = 95,
			Range = 24,
			HitRadius = 0.9,
			Rise = 0.1,
			Damage = 4,
			MaxHitsEach = 2,
			Knock = { Push = 14, Up = 8, Ragdoll = 0, Tumble = "Blast", PushTime = 0.1 },
			Chain = {
				Jumps = 1,
				Reach = 14,
				JumpDelay = 0.08,
				Damage = 4,
				Falloff = 1,
				Knock = { Push = 8, Up = 4, Ragdoll = 0, Tumble = "Blast", PushTime = 0.08 },
			},
		},
		Knockback = { Push = 45, Up = 35, Ragdoll = 1.25, Tumble = "Blast", PushTime = 0 },
		Reaction = "Shock",
	},
	-- Bolt + Wall + Water: "Small tower that shoots bolts at nearby players, in Water. Adds Soaked." Turret
	-- (Forms/Turret) as a tall spire of water (owner: the Arcane tower was small). Effects: Knockback (the water
	-- jets shove hard, Effects.Knockback) + Soaked. New behaviour (PROPOSAL): when its time is up the spire collapses
	-- in a wave round its foot (Collapse: everyone within Radius is hit, pushed out and Soaked).
	WaterTurret = {
		DisplayName = "Water Turret",
		Icon = "⛲",
		Category = "Attack",
		Form = "Turret",
		Source = "Ground",
		Pose = "WaterTurret",
		Element = "Water",
		Effect = "Knockback", -- (part of the hit: StatusService.shapeHit)
		ExtraEffects = { "Soaked" },
		Cooldown = 10, -- PLACEHOLDER (W-029); counted from when the spire goes away
		WindUp = 0.5, -- PLACEHOLDER (W-037)
		Damage = 5, -- PLACEHOLDER: per jet (Turret 4)
		Distance = 7, -- PLACEHOLDER
		Duration = 5, -- PLACEHOLDER
		-- eye (top of the spire) height, sight range, s between shots, first shot, jet speed, fatness, lead. PLACEHOLDER
		Turret = { Height = 6.6, Range = 38, Every = 0.55, FirstShot = 0.6, Speed = 115, HitRadius = 1.0, Lead = 0.6 },
		Collapse = {
			Radius = 9,
			Damage = 8,
			Knock = { Push = 34, Up = 22, Ragdoll = 1, Tumble = "Spin", PushTime = 0 },
		},
		Knockback = { Push = 12, Up = 4, Ragdoll = 0, Tumble = "Blast", PushTime = 0.12 }, -- a shove, stays up
		Reaction = "Stagger",
	},
	-- Beam + Bolt + Shadow: "Quick stream of small bolts, in Shadow. Adds Blind." Rapid Fire (Forms/Bolt with Burst)
	-- as shadow bolts poured from alternating palms. Effects: Blind + Slow (PROPOSAL). New behaviour (PROPOSAL): the
	-- stream ends with one big void bolt from both palms that knocks the target down (Burst.Finisher).
	ShadowRapidFire = {
		DisplayName = "Shadow Rapid Fire",
		Icon = "🌑",
		Category = "Attack",
		Form = "Bolt",
		Source = "BothHands",
		Pose = "ShadowRapidFire",
		Element = "Shadow",
		Effect = "Blind",
		ExtraEffects = { "Slow" },
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.35, -- PLACEHOLDER (W-037)
		Damage = 3, -- PLACEHOLDER: per small bolt
		Speed = 165,
		Range = 120,
		HitRadius = 1.0,
		-- bolts, s apart, degrees of scatter; the finisher: extra pause before it, its damage, fatness, push. PLACEHOLDER
		Burst = {
			Count = 9,
			Gap = 0.08,
			Spread = 3,
			Finisher = {
				Pause = 0.18,
				Damage = 8,
				HitRadius = 1.8,
				Knock = { Push = 50, Up = 26, Ragdoll = 1.25, Tumble = "Blast", PushTime = 0 },
			},
		},
		Busy = 0.82, -- = (Count - 1) * Gap + Finisher.Pause: can't cast anything else while it fires
		Knockback = { Push = 10, Up = 3, Ragdoll = 0, Tumble = "Blast", PushTime = 0.08 }, -- a jolt per bolt, stays up
		Reaction = "Stagger",
	},
	-- ===== Epic pilot: Reaction areas / moves (Reaction + Form, Wizard Combo Spells §6: "the Form's shape with the
	-- Reaction's look and effect"; Wizard Spell Progression: Epic = "New behaviour and 2 effects"). Each uses its
	-- Form's server code with the Reaction's colours (Elements above) and effects; the "new behaviour" carries the
	-- Reaction's own behaviour into the Form's shape and is a PROPOSAL for the owner to approve. Every number is a
	-- PLACEHOLDER (W-015); cooldowns 5-10 s (W-029). Looks: Fx/<spell id>.luau. =====
	-- Lava Wall (Earth + Fire + Wall): "Wall that stops spells and players, made of Lava. Effect: Strong Burn." A wall
	-- of molten rock under a cooling black crust bursts up, slides forward (W-039, hurting whoever it runs into) and
	-- crashes the instant it stops (W-046). New behaviour (Lava's pool): where it crashes, the molten rock lies as a
	-- burning lava spill for Crash.Spill.Time s (Forms/MoltenSpill.luau). Touching it, being crushed by it or standing
	-- in the spill gives Strong Burn.
	LavaWall = {
		DisplayName = "Lava Wall",
		Icon = "🌋",
		Category = "Attack",
		Form = "Wall",
		Source = "Ground",
		Pose = "LavaWall",
		Element = "Lava",
		Effect = "StrongBurn",
		Advance = { Speed = 14, Time = 1.3, Shove = 1.5, Up = 6, Damage = 8 }, -- slower and heavier than Fire Wall. PLACEHOLDER
		Crash = {
			Fall = 0.4, -- PLACEHOLDER
			Reach = 10, -- PLACEHOLDER
			Damage = 14, -- PLACEHOLDER
			Push = 45,
			Up = 25,
			Ragdoll = 1,
			Tumble = "Flip",
			Spill = { Time = 3, Every = 0.5, Effect = "StrongBurn" }, -- the lava spill it leaves. PLACEHOLDER
		},
		Cooldown = 10, -- PLACEHOLDER (W-029); counted from when the wall falls
		Damage = 0,
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		Duration = 4, -- (a sliding wall falls when it stops: Advance.Time)
		Distance = 7,
		Width = 16, -- PLACEHOLDER
		Height = 10, -- PLACEHOLDER
		Thickness = 2,
		TouchRange = 2,
		EffectEvery = 1,
	},
	-- Storm Rain (Lightning + Wind + Rain): "Falls on the aimed spot after a warning, made of Storm. Effect: Shock,
	-- Knockback." A slate thundercloud boils up over the aimed circle (the warning), then lightning strikes rain out
	-- of it, each with a gust of wind. New behaviour (Storm's hunting cloud): each strike has a Seek.Chance to lock
	-- onto the body nearest its spot that is still inside the circle (Forms/SeekRain.luau); leave the circle and it
	-- can't follow.
	StormRain = {
		DisplayName = "Storm Rain",
		Icon = "⛈️",
		Category = "Attack",
		Form = "Rain",
		Source = "BothHands", -- the storm whirled between the raised hands and flung up into the sky
		Pose = "StormRain",
		Element = "Storm",
		Effect = "Knockback",
		ExtraEffects = { "Shock" },
		Cooldown = 10, -- PLACEHOLDER (W-029)
		Damage = 8, -- per strike. PLACEHOLDER
		WindUp = 0.55, -- PLACEHOLDER (W-037)
		Range = 75,
		Warning = 1.0, -- PLACEHOLDER
		Radius = 11, -- PLACEHOLDER
		Drops = 6, -- strikes. PLACEHOLDER
		DropGap = 0.28,
		FallTime = 0.05, -- lightning: near instant
		DropRadius = 4, -- PLACEHOLDER
		MaxHitsEach = 2,
		Seek = { Chance = 0.6, Reach = 1.5 }, -- PLACEHOLDER
		Knockback = { Push = 24, Up = 12, Ragdoll = 0, Tumble = "Blast", PushTime = 0.15 }, -- x Knockback.Scale
		Reaction = "Shock",
	},
	-- Sandstorm Dash (Dash + Earth + Wind): "Zip forward, hitting anyone in the path, made of Sandstorm. Effect: Blind,
	-- Knockback." The caster rides a rolling wall of sand. New behaviour (Sandstorm's cloud): whoever it hits is
	-- swept up limp into the wind and whirled round, then thrown out (Carry, Forms/WindCarry.luau, W-046), and it
	-- leaves a blinding sand trail behind: anyone standing in it is Blinded (Trail.Effect).
	SandstormDash = {
		DisplayName = "Sandstorm Dash",
		Icon = "🏜️",
		Category = "Attack",
		Form = "Dash",
		Source = "Feet",
		Pose = "SandstormDash",
		Element = "Sandstorm",
		Effect = "Knockback",
		ExtraEffects = { "Blind" },
		Cooldown = 8, -- PLACEHOLDER (W-029)
		Damage = 10, -- PLACEHOLDER
		WindUp = 0.25, -- PLACEHOLDER (W-037)
		Distance = 30, -- PLACEHOLDER
		DashTime = 0.32,
		HitRadius = 4.5,
		Carry = { Time = 1.1, Rise = 7, Orbit = 4, Spin = 5, Pull = 5, Ragdoll = 1.25, Throw = 30, ThrowUp = 14 }, -- PLACEHOLDER
		Trail = { Kind = "Sand", Effect = "Blind", Time = 3, Width = 6, Every = 1 }, -- PLACEHOLDER
		Knockback = { Push = 45, Up = 20, Ragdoll = 1.25, Tumble = "Spin", PushTime = 0 }, -- (when it can't carry)
		Reaction = "Stagger",
	},
	-- Eclipse Bolt (Bolt + Light + Shadow): "Fast, dodgeable projectile, made of Eclipse. Effect: Blind, big damage."
	-- A small black sun in a white-gold corona, thrown from the palm. New behaviour (Eclipse's "goes dark, then
	-- bursts with light"): where it strikes, darkness hangs for AfterBurst.Delay s, then bursts with light, hitting
	-- and Blinding the others near it (Forms/AfterBurst.luau). The world dim stays short (owner).
	EclipseBolt = {
		DisplayName = "Eclipse Bolt",
		Icon = "🌘",
		Category = "Attack",
		Form = "Bolt",
		Source = "RightHand",
		Pose = "EclipseBolt",
		Element = "Eclipse",
		Effect = "Blind",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		Damage = 24, -- "big damage" (Eclipse 22). PLACEHOLDER
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		Speed = 165, -- fast, but visible and dodgeable (Q-W02). PLACEHOLDER
		Range = 170,
		HitRadius = 2,
		AfterBurst = {
			Delay = 0.45, -- PLACEHOLDER
			Radius = 8, -- PLACEHOLDER
			Damage = 6, -- PLACEHOLDER
			Knock = { Push = 20, Up = 8, Ragdoll = 0, Tumble = "Blast", PushTime = 0.15 },
		},
		Knockback = { Push = 50, Up = 22, Ragdoll = 1.25, Tumble = "Blast", PushTime = 0 },
		Reaction = "Stagger",
	},
	-- Crystal Slam (Earth + Light + Slam): "Ground pound around you, made of Crystal. Effect: Heal." The caster hops
	-- and drives both fists into the ground. New behaviour (Crystal's "crystals shoot up"): a ring of quartz bursts out
	-- of the ground and races outward (RingSpeed, Forms/Slam.luau), hitting each body when it reaches it; the caster
	-- heals a small share of the damage (Heal, W-034).
	CrystalSlam = {
		DisplayName = "Crystal Slam",
		Icon = "💎",
		Category = "Attack",
		Form = "Slam",
		Source = "Ground",
		Pose = "CrystalSlam",
		Element = "Crystal",
		Effect = "Heal",
		Cooldown = 10, -- PLACEHOLDER (W-029)
		Damage = 14, -- PLACEHOLDER
		WindUp = 0.55, -- PLACEHOLDER (W-037)
		HopSpeed = 40,
		Radius = 18, -- PLACEHOLDER
		RingSpeed = 45, -- studs/s the crystal wave races out (reaches the edge in 0.4 s). PLACEHOLDER
		Knockback = { Push = 30, Up = 48, Ragdoll = 1.25, Tumble = "Flip", PushTime = 0 }, -- thrown up off the quartz
		Reaction = "Flinch",
		EdgeForce = 0.55,
	},
	-- ===== Epic wave 1: Lava =====
	-- Lava + Form (Earth + Fire + Form, Wizard Combo Spells §6: "the Form's shape, made of Lava"; W-048). The design
	-- gives Lava one effect (Strong Burn), so the new behaviour carries the second-effect weight: every Lava spell
	-- leaves MOLTEN GROUND behind (Lava's own pool, as Lava Wall's spill), and standing in it re-lights Strong Burn.
	-- Options used: Bolt Linger (also without Explode now), Slam Crater, Beam Molten / Bolt Molten (new, small:
	-- Forms/MoltenTrail.luau), Dash Trail with Effect. Looks: Fx/<spell id>.luau + the shared Fx/MoltenKit.luau.
	-- Every number PLACEHOLDER (W-015); cooldowns 5-10 s (W-029). The molten leftovers are proposals (owner).
	-- Lava Bolt (Bolt + Earth + Fire): "fast, dodgeable projectile, made of Lava". A heavy glob of magma in a cracking
	-- crust, thrown from the palm; where it strikes (a body or the ground) it splashes into a small molten puddle
	-- that burns whoever stands in it (Linger without Explode).
	LavaBolt = {
		DisplayName = "Lava Bolt",
		Icon = "🌋",
		Category = "Attack",
		Form = "Bolt",
		Source = "RightHand",
		Pose = "LavaBolt",
		Element = "Lava",
		Effect = "StrongBurn",
		Cooldown = 7, -- PLACEHOLDER (W-029)
		Damage = 11, -- PLACEHOLDER (Fireball 9), + Strong Burn
		WindUp = 0.4, -- PLACEHOLDER (W-037)
		Speed = 130, -- fast but heavy (Fireball 140). PLACEHOLDER
		Range = 160,
		HitRadius = 2.2,
		Linger = { Radius = 4, Height = 5, Duration = 3, Every = 0.5, Effect = "StrongBurn" }, -- the molten puddle. PLACEHOLDER
		Knockback = { Push = 45, Up = 22, Ragdoll = 1.25, Tumble = "Blast", PushTime = 0 },
		Reaction = "Burn",
	},
	-- Lava Slam (Slam + Earth + Fire): "ground pound around you, made of Lava". The caster hops and drives both fists
	-- into the ground: it splits open in molten cracks, lava bursts up in a ring and everyone around is thrown;
	-- then a pool of lava wells up round the caster's feet for Crater.Duration s (option Crater, Forms/Crater.luau).
	LavaSlam = {
		DisplayName = "Lava Slam",
		Icon = "🌋",
		Category = "Attack",
		Form = "Slam",
		Source = "Ground",
		Pose = "LavaSlam",
		Element = "Lava",
		Effect = "StrongBurn",
		Cooldown = 10, -- PLACEHOLDER (W-029)
		Damage = 12, -- PLACEHOLDER (Flame Ring 11)
		WindUp = 0.55, -- PLACEHOLDER (W-037)
		HopSpeed = 38,
		Radius = 17, -- PLACEHOLDER
		Crater = { Radius = 8, Duration = 3, TickEvery = 0.5, TickEffect = "StrongBurn" }, -- the lava pool. PLACEHOLDER
		Knockback = { Push = 50, Up = 50, Ragdoll = 1.5, Tumble = "Flip", PushTime = 0 },
		Reaction = "Burn",
		EdgeForce = 0.5,
	},
	-- Lava Beam (Beam + Earth + Fire): "straight beam held ~1.5 s, made of Lava". A pouring stream of molten rock from
	-- both palms; lava drips off it the whole way and spreads into a burning strip on the ground under it (option
	-- Molten, Forms/MoltenTrail.luau), which stays Molten.Time s.
	LavaBeam = {
		DisplayName = "Lava Beam",
		Icon = "🌋",
		Category = "Attack",
		Form = "Beam",
		Source = "BothHands",
		Pose = "LavaBeam",
		Element = "Lava",
		Effect = "StrongBurn",
		Cooldown = 10, -- PLACEHOLDER (W-029)
		Damage = 3, -- per tick, + Strong Burn (once per its own timer). PLACEHOLDER
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		BeamTime = 1.5, -- seconds held (the design's "~1.5 s")
		Ticks = 6,
		Range = 55, -- PLACEHOLDER
		Radius = 1.5,
		Molten = { Time = 3, Width = 3.5, Every = 0.5, Effect = "StrongBurn", Grow = 0.6 }, -- the strip under it. PLACEHOLDER
		Knockback = { Push = 18, Up = 2, Ragdoll = 0, Tumble = "Blast", PushTime = 0.12 },
		Reaction = "Burn",
	},
	-- Lava Orb (Orb + Earth + Fire): "slow big ball, explodes on impact, made of Lava". A slow molten boulder heaved
	-- with both hands, its crust cracking as it rolls through the air; it bursts in a blast of molten rock and leaves
	-- a wide lava pool where it burst (Explode + Linger, like Steam Orb's cloud).
	LavaOrb = {
		DisplayName = "Lava Orb",
		Icon = "🌋",
		Category = "Attack",
		Form = "Bolt",
		Source = "BothHands",
		Look = "Orb",
		Pose = "LavaOrb",
		Element = "Lava",
		Effect = "StrongBurn",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		Damage = 13, -- at the centre of the blast, + Strong Burn. PLACEHOLDER
		WindUp = 0.5, -- PLACEHOLDER (W-037)
		Speed = 40, -- slow (Blaze Orb 45). PLACEHOLDER
		Range = 110,
		HitRadius = 3, -- a big ball. PLACEHOLDER
		Explode = { Radius = 11, EdgeForce = 0.45 }, -- PLACEHOLDER
		Linger = { Radius = 7, Height = 5, Duration = 4, Every = 0.5, Effect = "StrongBurn" }, -- the lava pool. PLACEHOLDER
		Knockback = { Push = 60, Up = 38, Ragdoll = 1.5, Tumble = "Blast", PushTime = 0 },
		Reaction = "Burn",
	},
	-- Lava Hook (Hook + Earth + Fire): "grabs a target and pulls them to you, made of Lava". A claw of cooling basalt
	-- on a rope of molten rock grabs the target and drags them to a stop Pull.StopAt studs in front of the caster;
	-- they are dragged through a streak of lava that stays and burns (option Molten, Forms/MoltenTrail.drag).
	LavaHook = {
		DisplayName = "Lava Hook",
		Icon = "🌋",
		Category = "Attack",
		Form = "Bolt",
		Source = "RightHand",
		Look = "Hook",
		Pose = "LavaHook",
		Element = "Lava",
		Effect = "StrongBurn",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		Damage = 7, -- PLACEHOLDER
		WindUp = 0.3, -- PLACEHOLDER (W-037)
		Speed = 130, -- PLACEHOLDER
		Range = 55,
		HitRadius = 1.8,
		Pull = { StopAt = 6 }, -- stops 6 studs in front of the caster, never on him
		Molten = { Time = 2.5, Width = 3, Every = 0.5, Effect = "StrongBurn" }, -- the drag streak. PLACEHOLDER
		Knockback = { Push = 70, Up = 4, Ragdoll = 0, Tumble = "Blast", PushTime = 0.4 }, -- pull speed; stays standing
		Reaction = "Yank",
	},
	-- Lava Dash (Dash + Earth + Fire): "zip forward, hitting anyone in the path, made of Lava". The caster bursts
	-- forward in a surge of molten rock, hitting everyone in the path; the path is left as a river of lava for
	-- Trail.Time s that burns whoever stands in it (Dash Trail with Effect, like Blaze Dash's fire line).
	LavaDash = {
		DisplayName = "Lava Dash",
		Icon = "🌋",
		Category = "Attack",
		Form = "Dash",
		Source = "Feet",
		Pose = "LavaDash",
		Element = "Lava",
		Effect = "StrongBurn",
		Cooldown = 8, -- PLACEHOLDER (W-029)
		Damage = 11, -- PLACEHOLDER (Blaze Dash 10)
		WindUp = 0.25, -- PLACEHOLDER (W-037)
		Distance = 28, -- PLACEHOLDER
		DashTime = 0.32,
		HitRadius = 4.2,
		Trail = { Kind = "Lava", Effect = "StrongBurn", Time = 3, Width = 4.5, Every = 0.5 }, -- PLACEHOLDER
		Knockback = { Push = 55, Up = 30, Ragdoll = 1.25, Tumble = "Roll", PushTime = 0 },
		Reaction = "Burn",
	},
	-- ===== Epic wave 1: Firestorm =====
	-- Firestorm (Fire + Wind) + a Form (Wizard Combo Spells §6: "the Form's shape with the Reaction's look and
	-- effects"; Epic = "New behaviour and 2 effects", W-048). Effects: Knockback (the hit pushes harder) + Burn, as
	-- the Rare Firestorm. Colours: Elements.Firestorm (deep orange flame whipped into grey ash). Each "new behaviour"
	-- carries Firestorm's own "spinning fire wind that pushes outward" into the Form with an option the pilot already
	-- built; each is a PROPOSAL for the owner. Fire Tornado (Firestorm + Orb) is Legendary: not here. Every number is
	-- a PLACEHOLDER (W-015); cooldowns 5-10 s (W-029). Looks: Fx/<spell id>.luau.
	-- Firestorm Bolt (Bolt + Fire + Wind): a spinning ball of fire wind thrown from the palm. New behaviour: where it
	-- strikes, a fire whirl spins up for AfterBurst.Delay s (the warning), then blows outward, hitting and pushing
	-- the others near it (option AfterBurst, Forms/AfterBurst.luau).
	FirestormBolt = {
		DisplayName = "Firestorm Bolt",
		Icon = "🔥",
		Category = "Attack",
		Form = "Bolt",
		Source = "RightHand",
		Pose = "FirestormBolt",
		Element = "Firestorm",
		Effect = "Knockback",
		ExtraEffects = { "Burn" },
		Cooldown = 8, -- PLACEHOLDER (W-029)
		Damage = 12, -- PLACEHOLDER
		WindUp = 0.4, -- PLACEHOLDER (W-037)
		Speed = 150, -- fast but dodgeable. PLACEHOLDER
		Range = 160,
		HitRadius = 2,
		AfterBurst = {
			Delay = 0.4, -- PLACEHOLDER
			Radius = 9, -- PLACEHOLDER
			Damage = 5, -- PLACEHOLDER
			Knock = { Push = 30, Up = 14, Ragdoll = 0.75, Tumble = "Spin", PushTime = 0 }, -- (x Knockback.Scale)
		},
		Knockback = { Push = 45, Up = 20, Ragdoll = 1.25, Tumble = "Spin", PushTime = 0 },
		Reaction = "Burn",
	},
	-- Firestorm Slam (Fire + Slam + Wind): the caster hops and drives both fists down; a column of spinning fire
	-- erupts round them and a blast of fire wind rolls out. New behaviour: everyone the blast reaches is caught in a
	-- whirl of fire wind where they stand, lifted limp, whirled round and thrown outward (option Carry on the Slam
	-- Form, Forms/WindCarry.luau, the W-046 wind rule) instead of the plain shove.
	FirestormSlam = {
		DisplayName = "Firestorm Slam",
		Icon = "🌪️",
		Category = "Attack",
		Form = "Slam",
		Source = "Ground",
		Pose = "FirestormSlam",
		Element = "Firestorm",
		Effect = "Knockback",
		ExtraEffects = { "Burn" },
		Cooldown = 10, -- PLACEHOLDER (W-029)
		Damage = 12, -- PLACEHOLDER
		WindUp = 0.55, -- PLACEHOLDER (W-037)
		HopSpeed = 36,
		Radius = 16, -- PLACEHOLDER
		Carry = { Time = 1, Rise = 8, Orbit = 3.5, Spin = 6, Pull = 5, Ragdoll = 1.25, Throw = 38, ThrowUp = 16 }, -- PLACEHOLDER
		Knockback = { Push = 45, Up = 24, Ragdoll = 1.25, Tumble = "Spin", PushTime = 0 }, -- (when it can't carry)
		Reaction = "Burn",
		EdgeForce = 0.6,
	},
	-- Firestorm Beam (Beam + Fire + Wind): a roaring jet of spinning fire wind held from the palm, shoving whoever it
	-- holds. New behaviour: the fire wind spills off the held body and leaps on to the nearest bodies, blowing them
	-- outward (option Chain on the Beam Form, Forms/Chain.luau), at most once every Chain.Every s.
	FirestormBeam = {
		DisplayName = "Firestorm Beam",
		Icon = "🔥",
		Category = "Attack",
		Form = "Beam",
		Source = "RightHand",
		Pose = "FirestormBeam",
		Element = "Firestorm",
		Effect = "Knockback",
		ExtraEffects = { "Burn" },
		Cooldown = 10, -- PLACEHOLDER (W-029)
		Damage = 3, -- per beam tick. PLACEHOLDER
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		BeamTime = 1.5, -- seconds held (the design's "~1.5 s")
		Ticks = 6,
		Range = 50,
		Radius = 1.6,
		Chain = {
			Every = 0.5,
			Jumps = 2,
			Reach = 12,
			JumpDelay = 0.08,
			Damage = 4,
			Falloff = 0.8,
			Knock = { Push = 26, Up = 10, Ragdoll = 0, Tumble = "Blast", PushTime = 0.15 }, -- (x Knockback.Scale)
		}, -- PLACEHOLDER
		Knockback = { Push = 14, Up = 3, Ragdoll = 0, Tumble = "Blast", PushTime = 0.12 }, -- a shove per tick
		Reaction = "Burn",
	},
	-- Firestorm Wall (Fire + Wall + Wind): a wall of spinning fire wind rises, rolls forward (W-039, shoving and
	-- hurting whoever it runs into; touching it burns) and ends the instant it stops (W-046). New behaviour: instead
	-- of falling over, it blows apart in a ring of fire wind that hits and throws everyone within Crash.Burst studs
	-- outward (the Wall's Crash.Burst option, as Ice Wall's).
	FirestormWall = {
		DisplayName = "Firestorm Wall",
		Icon = "🔥",
		Category = "Attack",
		Form = "Wall",
		Source = "Ground",
		Pose = "FirestormWall",
		Element = "Firestorm",
		Effect = "Knockback",
		ExtraEffects = { "Burn" },
		TouchEffects = { "Burn" }, -- touching the wall sets you alight
		Advance = { Speed = 16, Time = 1.3, Shove = 1.6, Up = 8, Damage = 7 }, -- PLACEHOLDER
		Crash = { Fall = 0.2, Burst = 11, Damage = 12, Push = 32, Up = 18, Ragdoll = 1, Tumble = "Spin" }, -- PLACEHOLDER
		Cooldown = 10, -- PLACEHOLDER (W-029); counted from when the wall goes
		Damage = 0,
		WindUp = 0.4, -- PLACEHOLDER (W-037)
		Duration = 4, -- (a sliding wall ends when it stops: Advance.Time)
		Distance = 7,
		Width = 15, -- PLACEHOLDER
		Height = 10, -- PLACEHOLDER
		Thickness = 2,
		TouchRange = 2,
		EffectEvery = 1,
	},
	-- Firestorm Rain (Fire + Rain + Wind): a ring of fire wind spins up over the aimed circle (the warning), then
	-- spinning fire whirls drop out of it one after another, each blowing bodies outward from where it lands. New
	-- behaviour: when the last whirl lands, the fire wind keeps spinning low over the circle for Linger.Duration s and
	-- burns anyone inside again every Linger.Every s (option Linger on the Rain Form, Forms/Linger.luau).
	FirestormRain = {
		DisplayName = "Firestorm Rain",
		Icon = "🔥",
		Category = "Attack",
		Form = "Rain",
		Source = "BothHands",
		Pose = "FirestormRain",
		Element = "Firestorm",
		Effect = "Knockback",
		ExtraEffects = { "Burn" },
		Cooldown = 10, -- PLACEHOLDER (W-029)
		Damage = 7, -- per whirl. PLACEHOLDER
		WindUp = 0.55, -- PLACEHOLDER (W-037)
		Range = 75,
		Warning = 1.0, -- PLACEHOLDER
		Radius = 11, -- PLACEHOLDER
		Drops = 7, -- PLACEHOLDER
		DropGap = 0.22,
		FallTime = 0.35,
		DropRadius = 4, -- PLACEHOLDER
		MaxHitsEach = 2,
		Linger = { Radius = 10, Height = 9, Duration = 3, Every = 1, Effect = "Burn" }, -- PLACEHOLDER
		Knockback = { Push = 26, Up = 12, Ragdoll = 0, Tumble = "Blast", PushTime = 0.15 }, -- x Knockback.Scale
		Reaction = "Burn",
	},
	-- Firestorm Hook (Fire + Hook + Wind): a lasso of spinning fire wind on a whipping rope of flame drags the target
	-- to a stop Pull.StopAt studs in front of the caster. New behaviour: the catch bursts in a gust of fire wind that
	-- blows the bodies right next to the victim outward (option Splatter, Forms/Splatter.luau).
	FirestormHook = {
		DisplayName = "Firestorm Hook",
		Icon = "🔥",
		Category = "Attack",
		Form = "Bolt",
		Source = "RightHand",
		Look = "Hook",
		Pose = "FirestormHook",
		Element = "Firestorm",
		Effect = "Knockback",
		ExtraEffects = { "Burn" },
		Cooldown = 9, -- PLACEHOLDER (W-029)
		Damage = 7, -- PLACEHOLDER
		WindUp = 0.3, -- PLACEHOLDER (W-037)
		Speed = 145,
		Range = 58,
		HitRadius = 1.9,
		Pull = { StopAt = 6 }, -- stops 6 studs in front of the caster, never on him
		Splatter = { Radius = 7, Damage = 4, Push = 24, Up = 9 }, -- (x Knockback.Scale) PLACEHOLDER
		Knockback = { Push = 75, Up = 4, Ragdoll = 0, Tumble = "Blast", PushTime = 0.4 }, -- pull speed; stays standing
		Reaction = "Yank",
	},
	-- Firestorm Dash (Dash + Fire + Wind): the caster rides a spinning column of fire wind. New behaviour: whoever
	-- it hits is swept up limp into the fire wind, whirled round and thrown out (Carry, Forms/WindCarry.luau, W-046),
	-- and it leaves a strip of burning ground behind (Trail Kind "Fire": anyone standing in it burns).
	FirestormDash = {
		DisplayName = "Firestorm Dash",
		Icon = "🔥",
		Category = "Attack",
		Form = "Dash",
		Source = "Feet",
		Pose = "FirestormDash",
		Element = "Firestorm",
		Effect = "Knockback",
		ExtraEffects = { "Burn" },
		Cooldown = 8, -- PLACEHOLDER (W-029)
		Damage = 10, -- PLACEHOLDER
		WindUp = 0.25, -- PLACEHOLDER (W-037)
		Distance = 30, -- PLACEHOLDER
		DashTime = 0.32,
		HitRadius = 4.5,
		Carry = { Time = 1, Rise = 7, Orbit = 4, Spin = 6, Pull = 5, Ragdoll = 1.25, Throw = 32, ThrowUp = 14 }, -- PLACEHOLDER
		Trail = { Kind = "Fire", Time = 3, Width = 5, Every = 1 }, -- PLACEHOLDER
		Knockback = { Push = 45, Up = 20, Ragdoll = 1.25, Tumble = "Spin", PushTime = 0 }, -- (when it can't carry)
		Reaction = "Stagger",
	},
	-- ===== Epic wave 1: Plasma =====
	-- Plasma (Fire + Lightning) carried into each Form (Wizard Combo Spells §6: the Form's shape with the Reaction's
	-- look and effects, Burn + Shock; W-048: + one new behaviour from Plasma). Plasma's own behaviour is "a crackling
	-- ball that burns and shocks ON IMPACT": a blast, arcs jumping off it, heat left behind. Each new behaviour reuses a
	-- server option the pilot built (AfterBurst, Chain, Zap, Crash.Burst, Linger, Splatter, EndSlam); all are
	-- PROPOSALS for the owner. Every number is a PLACEHOLDER (W-015); cooldowns 5-10 s (W-029). Looks: Fx/<id>.luau
	-- with the family's shared pieces in Fx/PlasmaKit.luau. =====
	-- Plasma Slam (Fire + Lightning + Slam): "Ground pound around you, made of Plasma" (Burn, Shock). The Slam Form.
	-- New behaviour (Plasma Bolt's collapse-and-second-pop, AfterBurst on Forms/Slam.luau): the plasma left in the
	-- crater sucks back in for AfterBurst.Delay s, then bursts a second time (AfterBurst.Radius) on whoever is still near.
	PlasmaSlam = {
		DisplayName = "Plasma Slam",
		Icon = "🔆",
		Category = "Attack",
		Form = "Slam",
		Source = "Ground",
		Pose = "PlasmaSlam",
		Element = "Plasma",
		Effect = "Burn",
		ExtraEffects = { "Shock" },
		Cooldown = 10, -- PLACEHOLDER (W-029)
		Damage = 12, -- PLACEHOLDER
		WindUp = 0.55, -- PLACEHOLDER (W-037)
		HopSpeed = 38,
		Radius = 16, -- PLACEHOLDER
		Knockback = { Push = 35, Up = 40, Ragdoll = 1.25, Tumble = "Blast", PushTime = 0 },
		Reaction = "Shock",
		EdgeForce = 0.5,
		AfterBurst = {
			Delay = 0.45, -- the collapse before the second pop. PLACEHOLDER
			Radius = 9, -- PLACEHOLDER
			Damage = 6, -- PLACEHOLDER
			Knock = { Push = 22, Up = 10, Ragdoll = 0, Tumble = "Blast", PushTime = 0.15 },
		},
	},
	-- Plasma Beam (Beam + Fire + Lightning): "Straight beam held ~1.5 s, made of Plasma" (Burn, Shock). The Beam Form.
	-- New behaviour (Plasma's arcs, option Chain on Forms/Beam.luau): whoever the beam holds crackles, and every
	-- Chain.Every s an arc of plasma leaps off them to ONE body near them (a shorter, single jump than Chain Shock Beam).
	PlasmaBeam = {
		DisplayName = "Plasma Beam",
		Icon = "🔆",
		Category = "Attack",
		Form = "Beam",
		Source = "RightHand",
		Pose = "PlasmaBeam",
		Element = "Plasma",
		Effect = "Burn",
		ExtraEffects = { "Shock" },
		Cooldown = 10, -- PLACEHOLDER (W-029)
		Damage = 3, -- per beam tick, + Burn and Shock (each once per its immunity). PLACEHOLDER
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		BeamTime = 1.5, -- seconds held (the design's "~1.5 s")
		Ticks = 6,
		Range = 55,
		Radius = 1.5,
		Chain = { Every = 0.5, Jumps = 1, Reach = 10, JumpDelay = 0.08, Damage = 4, Falloff = 1 }, -- PLACEHOLDER
		Knockback = { Push = 12, Up = 2, Ragdoll = 0, Tumble = "Blast", PushTime = 0.1 },
		Reaction = "Shock",
	},
	-- Plasma Orb (Fire + Lightning + Orb): "Slow big ball, explodes on impact, made of Plasma" (Burn, Shock). A slow,
	-- big orb (Bolt Form, Look Orb, Explode) held between both palms and shoved forward. New behaviour (Plasma's
	-- crackle, option Zap on Forms/Bolt.luau): while it rolls through the air, arcs of plasma lash out from it to the
	-- nearest body within Zap.Reach (each body at most every Zap.Again s), then it explodes where it hits.
	PlasmaOrb = {
		DisplayName = "Plasma Orb",
		Icon = "🔆",
		Category = "Attack",
		Form = "Bolt",
		Source = "BothHands",
		Look = "Orb",
		Pose = "PlasmaOrb",
		Element = "Plasma",
		Effect = "Burn",
		ExtraEffects = { "Shock" },
		Cooldown = 10, -- PLACEHOLDER (W-029)
		Damage = 14, -- at the centre of the blast, + Burn and Shock. PLACEHOLDER
		WindUp = 0.55, -- PLACEHOLDER (W-037)
		Speed = 36, -- slow (Plasma 60, Ball Lightning 32). PLACEHOLDER
		Range = 110,
		HitRadius = 3.2, -- a big ball. PLACEHOLDER
		Explode = { Radius = 11, EdgeForce = 0.45 }, -- PLACEHOLDER
		Zap = {
			Every = 0.4, -- PLACEHOLDER
			Reach = 11, -- PLACEHOLDER
			Again = 1, -- PLACEHOLDER
			Damage = 3, -- PLACEHOLDER
			Knock = { Push = 10, Up = 5, Ragdoll = 0, Tumble = "Blast", PushTime = 0.1 },
		},
		Knockback = { Push = 55, Up = 34, Ragdoll = 1.25, Tumble = "Blast", PushTime = 0 },
		Reaction = "Shock",
	},
	-- Plasma Wall (Fire + Lightning + Wall): "Wall that stops spells and players, made of Plasma" (Burn, Shock). A
	-- crackling curtain of plasma bursts up, slides forward (W-039, hurting whoever it runs into; touching it burns)
	-- and the instant it stops (W-046) it does not topple: new behaviour (Plasma's blast, option Crash.Burst on
	-- Forms/Wall.luau) it collapses into itself and DETONATES, hitting everyone within Crash.Burst studs.
	PlasmaWall = {
		DisplayName = "Plasma Wall",
		Icon = "🔆",
		Category = "Attack",
		Form = "Wall",
		Source = "Ground",
		Pose = "PlasmaWall",
		Element = "Plasma",
		Effect = "Burn",
		ExtraEffects = { "Shock" },
		TouchEffects = { "Burn" }, -- touching it burns; its advance and its blast also Shock (HitService)
		Advance = { Speed = 15, Time = 1.2, Shove = 1.5, Up = 6, Damage = 6 }, -- PLACEHOLDER
		Crash = { Fall = 0.2, Burst = 10, Damage = 12, Push = 40, Up = 26, Ragdoll = 1.25, Tumble = "Blast" }, -- PLACEHOLDER
		Cooldown = 10, -- PLACEHOLDER (W-029); counted from when the wall goes away
		Damage = 0,
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		Duration = 4, -- (a sliding wall ends when it stops: Advance.Time)
		Distance = 7,
		Width = 14, -- PLACEHOLDER
		Height = 9, -- PLACEHOLDER
		Thickness = 1.5,
		TouchRange = 2,
		EffectEvery = 1,
	},
	-- Plasma Rain (Fire + Lightning + Rain): "Falls on the aimed spot after a warning, made of Plasma" (Burn, Shock). A
	-- knot of plasma flung up over the aimed circle (the warning), then globes of plasma rain down and burst. New
	-- behaviour (Plasma's heat, option Linger on Forms/Rain.luau -> Forms/Linger.luau): after the last drop the circle
	-- stays a crackling, scorched field for Linger.Duration s; anyone standing in it is burned again every Linger.Every s.
	PlasmaRain = {
		DisplayName = "Plasma Rain",
		Icon = "🔆",
		Category = "Attack",
		Form = "Rain",
		Source = "BothHands",
		Pose = "PlasmaRain",
		Element = "Plasma",
		Effect = "Burn",
		ExtraEffects = { "Shock" },
		Cooldown = 10, -- PLACEHOLDER (W-029)
		Damage = 7, -- per drop. PLACEHOLDER
		WindUp = 0.55, -- PLACEHOLDER (W-037)
		Range = 75,
		Warning = 1.0, -- PLACEHOLDER
		Radius = 11, -- PLACEHOLDER
		Drops = 7, -- PLACEHOLDER
		DropGap = 0.2,
		FallTime = 0.22, -- plasma globes falling steeply from the knot. PLACEHOLDER
		DropRadius = 4, -- PLACEHOLDER
		MaxHitsEach = 2,
		Linger = { Radius = 11, Height = 7, Duration = 3, Every = 1, Effect = "Burn" }, -- the field left behind. PLACEHOLDER
		Knockback = { Push = 20, Up = 14, Ragdoll = 0, Tumble = "Blast", PushTime = 0.15 }, -- PLACEHOLDER
		Reaction = "Shock",
	},
	-- Plasma Hook (Fire + Hook + Lightning): "Grabs a target and pulls them to you, made of Plasma" (Burn, Shock). A
	-- claw of plasma on a crackling arc-tether (Bolt Form, Look Hook, Pull) drags the target to a stop StopAt studs in
	-- front of you. New behaviour (Plasma's discharge, option Splatter, Forms/Splatter.luau): when the claw catches,
	-- the plasma discharges round the victim, burning and shocking everyone right next to them.
	PlasmaHook = {
		DisplayName = "Plasma Hook",
		Icon = "🔆",
		Category = "Attack",
		Form = "Bolt",
		Source = "RightHand",
		Look = "Hook",
		Pose = "PlasmaHook",
		Element = "Plasma",
		Effect = "Burn",
		ExtraEffects = { "Shock" },
		Cooldown = 9, -- PLACEHOLDER (W-029)
		Damage = 7, -- PLACEHOLDER
		WindUp = 0.3, -- PLACEHOLDER (W-037)
		Speed = 140, -- PLACEHOLDER
		Range = 55,
		HitRadius = 1.8,
		Pull = { StopAt = 6 }, -- stops 6 studs in front of the caster, never on him (W-046)
		Splatter = { Radius = 7, Damage = 4, Push = 18, Up = 8 }, -- the discharge round the catch. PLACEHOLDER
		Knockback = { Push = 70, Up = 4, Ragdoll = 0, Tumble = "Blast", PushTime = 0.4 }, -- pull speed; stays standing
		Reaction = "Yank",
	},
	-- Plasma Dash (Dash + Fire + Lightning): "Zip forward, hitting anyone in the path, made of Plasma" (Burn, Shock).
	-- The caster streaks forward wrapped in plasma, burning and shocking whoever the path touches. New behaviour
	-- (Plasma's blast, option EndSlam with Fx = "PlasmaDash", Forms/TechniqueKit.endSlam): where the dash ends the
	-- plasma detonates round the caster (EndSlam.Radius), never hurting him (W-046).
	PlasmaDash = {
		DisplayName = "Plasma Dash",
		Icon = "🔆",
		Category = "Attack",
		Form = "Dash",
		Source = "Feet",
		Pose = "PlasmaDash",
		Element = "Plasma",
		Effect = "Burn",
		ExtraEffects = { "Shock" },
		Cooldown = 8, -- PLACEHOLDER (W-029)
		Damage = 8, -- anyone the path touches. PLACEHOLDER
		WindUp = 0.3, -- PLACEHOLDER (W-037)
		Distance = 30, -- PLACEHOLDER
		DashTime = 0.3,
		HitRadius = 4,
		Knockback = { Push = 40, Up = 12, Ragdoll = 0, Tumble = "Blast", PushTime = 0.2 },
		EndSlam = {
			Radius = 9, -- PLACEHOLDER
			Damage = 12, -- PLACEHOLDER
			EdgeForce = 0.5,
			Push = 45,
			Up = 40,
			Ragdoll = 1.25,
			Tumble = "Blast",
			Fx = "PlasmaDash", -- the blast is drawn by Fx/PlasmaDash.luau (SpellStep "slam")
		},
		Reaction = "Shock",
	},
	-- ===== Epic wave 1: Steam =====
	-- Steam (Fire + Frost) + each Form (Wizard Combo Spells §6: the Form's shape with Steam's look and effects, Burn
	-- + Blind; W-048: plus one new behaviour carried over from Steam's "hot cloud that hides players inside and burns
	-- a little"). Pilot: Steam Orb. Looks: Fx/<id>.luau with shared pieces in Fx/SteamKit.luau. Every number is a
	-- PLACEHOLDER (W-015); cooldowns 5-10 s (W-029). The new behaviours are PROPOSALS for the owner to approve.
	-- Steam Bolt (Fire + Frost + Bolt): a fast dart of superheated steam. New behaviour: where it strikes a small
	-- pocket of scalding steam stays (Linger without Explode, Forms/Linger.luau): Burn again every second inside.
	SteamBolt = {
		DisplayName = "Steam Bolt",
		Icon = "💨",
		Category = "Attack",
		Form = "Bolt",
		Source = "RightHand",
		Pose = "SteamBolt",
		Element = "Steam",
		Effect = "Burn",
		ExtraEffects = { "Blind" },
		Cooldown = 7, -- PLACEHOLDER (W-029)
		Damage = 10, -- + Burn and Blind. PLACEHOLDER
		WindUp = 0.35, -- PLACEHOLDER (W-037)
		Speed = 150, -- fast but dodgeable (Fireball 140). PLACEHOLDER
		Range = 170,
		HitRadius = 2,
		Linger = { Radius = 4.5, Height = 7, Duration = 2.5, Every = 1, Effect = "Burn" }, -- the steam pocket. PLACEHOLDER
		Knockback = { Push = 45, Up = 20, Ragdoll = 1.25, Tumble = "Blast", PushTime = 0 },
		Reaction = "Burn",
	},
	-- Steam Slam (Fire + Frost + Slam): the ground under the caster bursts like a boiler. New behaviour: a rolling wall
	-- of scalding steam races OUT over the floor (option RingSpeed, Forms/Slam.luau): each body is hit when the steam
	-- reaches it (slower than Glacier Slam's ice: steam billows).
	SteamSlam = {
		DisplayName = "Steam Slam",
		Icon = "♨️",
		Category = "Attack",
		Form = "Slam",
		Source = "Ground",
		Pose = "SteamSlam",
		Element = "Steam",
		Effect = "Burn",
		ExtraEffects = { "Blind" },
		Cooldown = 10, -- PLACEHOLDER (W-029)
		Damage = 12, -- PLACEHOLDER
		WindUp = 0.5, -- PLACEHOLDER (W-037)
		HopSpeed = 38,
		Radius = 17, -- PLACEHOLDER
		RingSpeed = 30, -- studs/s the steam rolls out (0.57 s to the edge). PLACEHOLDER
		Knockback = { Push = 40, Up = 40, Ragdoll = 1.25, Tumble = "Flip", PushTime = 0 },
		Reaction = "Burn",
		EdgeForce = 0.5,
	},
	-- Steam Beam (Fire + Frost + Beam): a roaring jet of superheated steam from between the palms. New behaviour: the
	-- steam piles up where the beam strikes and stays there as a burning cloud after the beam ends (option Linger on
	-- Forms/Beam.luau, at the last point it struck).
	SteamBeam = {
		DisplayName = "Steam Beam",
		Icon = "🌫️",
		Category = "Attack",
		Form = "Beam",
		Source = "BothHands",
		Pose = "SteamBeam",
		Element = "Steam",
		Effect = "Burn",
		ExtraEffects = { "Blind" },
		Cooldown = 10, -- PLACEHOLDER (W-029)
		Damage = 3, -- per beam tick, + Burn and Blind. PLACEHOLDER
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		BeamTime = 1.5, -- seconds held (the design's "~1.5 s")
		Ticks = 6,
		Range = 55,
		Radius = 1.6,
		Linger = { Radius = 6, Height = 7, Duration = 3, Every = 1, Effect = "Burn" }, -- the piled-up steam. PLACEHOLDER
		Knockback = { Push = 16, Up = 2, Ragdoll = 0, Tumble = "Blast", PushTime = 0.12 },
		Reaction = "Burn",
	},
	-- Steam Wall (Fire + Frost + Wall): a curtain of roaring steam blasted up out of a row of vents; it slides forward
	-- (W-039) and crashes the instant it stops (W-046). Touching it burns and blinds. New behaviour: where it crashes
	-- the steam lies on the strip as a scalding bank for Crash.Spill.Time s (Crash.Spill, Forms/MoltenSpill.luau).
	SteamWall = {
		DisplayName = "Steam Wall",
		Icon = "🧱",
		Category = "Attack",
		Form = "Wall",
		Source = "Ground",
		Pose = "SteamWall",
		Element = "Steam",
		Effect = "Burn",
		ExtraEffects = { "Blind" }, -- (the crash hit)
		TouchEffects = { "Burn", "Blind" }, -- anyone touching the wall
		Advance = { Speed = 16, Time = 1.2, Shove = 1.5, Up = 6, Damage = 6 }, -- PLACEHOLDER
		Crash = {
			Fall = 0.35, -- PLACEHOLDER
			Reach = 9, -- PLACEHOLDER
			Damage = 10, -- PLACEHOLDER
			Push = 40,
			Up = 22,
			Ragdoll = 1,
			Tumble = "Flip",
			Spill = { Time = 3, Every = 1, Effect = "Burn" }, -- the steam bank it leaves. PLACEHOLDER
		},
		Cooldown = 9, -- PLACEHOLDER (W-029); counted from when the wall falls
		Damage = 0,
		WindUp = 0.4, -- PLACEHOLDER (W-037)
		Duration = 4, -- (a sliding wall falls when it stops: Advance.Time)
		Distance = 7,
		Width = 15, -- PLACEHOLDER
		Height = 9, -- PLACEHOLDER
		Thickness = 1.6,
		TouchRange = 2,
		EffectEvery = 1,
	},
	-- Steam Rain (Fire + Frost + Rain): a boiling cloud over the aimed circle pours scalding rain. New behaviour: when
	-- the rain stops, the steam it made settles over the circle as a burning fog for Linger.Duration s (option Linger
	-- on Forms/Rain.luau, as Plasma Rain's field).
	SteamRain = {
		DisplayName = "Steam Rain",
		Icon = "🌧️",
		Category = "Attack",
		Form = "Rain",
		Source = "BothHands",
		Pose = "SteamRain",
		Element = "Steam",
		Effect = "Burn",
		ExtraEffects = { "Blind" },
		Cooldown = 10, -- PLACEHOLDER (W-029)
		Damage = 7, -- per drop, + Burn and Blind. PLACEHOLDER
		WindUp = 0.5, -- PLACEHOLDER (W-037)
		Range = 75,
		Warning = 1.0, -- PLACEHOLDER
		Radius = 10, -- PLACEHOLDER
		Drops = 6, -- PLACEHOLDER
		DropGap = 0.2,
		FallTime = 0.3,
		DropRadius = 4, -- PLACEHOLDER
		MaxHitsEach = 2,
		Linger = { Radius = 10, Height = 7, Duration = 3, Every = 1, Effect = "Burn" }, -- the fog left behind. PLACEHOLDER
		Knockback = { Push = 16, Up = 10, Ragdoll = 0, Tumble = "Blast", PushTime = 0.15 },
		Reaction = "Burn",
	},
	-- Steam Hook (Fire + Frost + Hook): a knot of pressurised steam on a hissing rope (Bolt Form, Look Hook, Pull)
	-- drags the target to a stop StopAt studs in front of the caster. New behaviour: when it catches, the knot bursts
	-- like a valve and scalds everyone right next to the target (option Splatter, Forms/Splatter.luau).
	SteamHook = {
		DisplayName = "Steam Hook",
		Icon = "🪝",
		Category = "Attack",
		Form = "Bolt",
		Source = "RightHand",
		Look = "Hook",
		Pose = "SteamHook",
		Element = "Steam",
		Effect = "Burn",
		ExtraEffects = { "Blind" },
		Cooldown = 9, -- PLACEHOLDER (W-029)
		Damage = 6, -- PLACEHOLDER
		WindUp = 0.3, -- PLACEHOLDER (W-037)
		Speed = 130, -- PLACEHOLDER
		Range = 55,
		HitRadius = 1.8,
		Pull = { StopAt = 6 }, -- stops 6 studs in front of the caster, never on him
		Splatter = { Radius = 6, Damage = 4, Push = 16, Up = 6 }, -- the valve burst. PLACEHOLDER
		Knockback = { Push = 70, Up = 4, Ragdoll = 0, Tumble = "Blast", PushTime = 0.4 }, -- pull speed; stays standing
		Reaction = "Yank",
	},
	-- Steam Dash (Fire + Frost + Dash): the caster is shot forward on a jet of steam, scalding anyone in the path.
	-- New behaviour: a bank of scalding steam hangs along the path for Trail.Time s and burns whoever stands in it
	-- (Trail with Effect, Forms/Dash.luau; the white fog inside is drawn on each player's own screen).
	SteamDash = {
		DisplayName = "Steam Dash",
		Icon = "🚂",
		Category = "Attack",
		Form = "Dash",
		Source = "Feet",
		Pose = "SteamDash",
		Element = "Steam",
		Effect = "Burn",
		ExtraEffects = { "Blind" },
		Cooldown = 8, -- PLACEHOLDER (W-029)
		Damage = 10, -- PLACEHOLDER
		WindUp = 0.25, -- PLACEHOLDER (W-037)
		Distance = 28, -- PLACEHOLDER
		DashTime = 0.3,
		HitRadius = 4.5,
		Trail = { Kind = "Steam", Effect = "Burn", Time = 3, Width = 6, Every = 1 }, -- PLACEHOLDER
		Knockback = { Push = 50, Up = 24, Ragdoll = 1.25, Tumble = "Roll", PushTime = 0 },
		Reaction = "Burn",
	},
	-- ===== Epic wave 2: Geyser =====
	-- Geyser (Fire + Water) + each Form (Wizard Combo Spells §6: the Form's shape with Geyser's look and effects,
	-- Launch + Burn, as the Rare Geyser; W-048: + one new behaviour carried over from Geyser's own "boiling water
	-- bursts up under the target"). Each new behaviour reuses a server option the pilot built (AfterBurst,
	-- RingSpeed, Linger, Crash.Burst, Seek, Splatter, EndSlam; Geyser Beam adds AfterBurst to Forms/Beam.luau).
	-- All are PROPOSALS for the owner. Looks: Fx/<id>.luau with the family's shared pieces in Fx/GeyserKit.luau.
	-- Every number is a PLACEHOLDER (W-015); cooldowns 5-10 s (W-029). Launch = Effects.Launch's Up on top.
	-- Geyser Bolt (Bolt + Fire + Water): a ball of boiling water thrown from the palm. New behaviour: where it
	-- strikes, the ground boils for AfterBurst.Delay s (the warning), then a geyser bursts up there, launching and
	-- scalding the others standing on it (option AfterBurst, Forms/AfterBurst.luau).
	GeyserBolt = {
		DisplayName = "Geyser Bolt",
		Icon = "⛲",
		Category = "Attack",
		Form = "Bolt",
		Source = "RightHand",
		Pose = "GeyserBolt",
		Element = "Geyser",
		Effect = "Launch",
		ExtraEffects = { "Burn" },
		Cooldown = 8, -- PLACEHOLDER (W-029)
		Damage = 11, -- PLACEHOLDER
		WindUp = 0.4, -- PLACEHOLDER (W-037)
		Speed = 145, -- fast but dodgeable. PLACEHOLDER
		Range = 170,
		HitRadius = 2,
		AfterBurst = {
			Delay = 0.5, -- the ground boils before it erupts (dodgeable). PLACEHOLDER
			Radius = 6, -- PLACEHOLDER
			Damage = 6, -- PLACEHOLDER
			Knock = { Push = 8, Up = 30, Ragdoll = 1.25, Tumble = "Flip", PushTime = 0 }, -- + Launch
		},
		Knockback = { Push = 30, Up = 28, Ragdoll = 1.25, Tumble = "Flip", PushTime = 0 }, -- + Launch
		Reaction = "Soaked",
	},
	-- Geyser Slam (Fire + Slam + Water): the caster drives both palms into the ground and it erupts. New behaviour:
	-- a ring of geysers bursts up racing OUT over the floor (option RingSpeed, Forms/Slam.luau): each body is
	-- launched the moment the eruptions reach it.
	GeyserSlam = {
		DisplayName = "Geyser Slam",
		Icon = "⛲",
		Category = "Attack",
		Form = "Slam",
		Source = "Ground",
		Pose = "GeyserSlam",
		Element = "Geyser",
		Effect = "Launch",
		ExtraEffects = { "Burn" },
		Cooldown = 10, -- PLACEHOLDER (W-029)
		Damage = 12, -- PLACEHOLDER
		WindUp = 0.55, -- PLACEHOLDER (W-037)
		HopSpeed = 38,
		Radius = 16, -- PLACEHOLDER
		RingSpeed = 26, -- studs/s the ring of geysers races out (0.6 s to the edge). PLACEHOLDER
		Knockback = { Push = 22, Up = 30, Ragdoll = 1.5, Tumble = "Flip", PushTime = 0 }, -- + Launch
		Reaction = "Soaked",
		EdgeForce = 0.5,
	},
	-- Geyser Beam (Beam + Fire + Water): a roaring jet of boiling water from between the palms. New behaviour: the
	-- boiling water pools where the beam last struck; when the beam ends that spot boils for AfterBurst.Delay s and
	-- then bursts up as a geyser, launching whoever stands on it (option AfterBurst on Forms/Beam.luau, new).
	GeyserBeam = {
		DisplayName = "Geyser Beam",
		Icon = "⛲",
		Category = "Attack",
		Form = "Beam",
		Source = "BothHands",
		Pose = "GeyserBeam",
		Element = "Geyser",
		Effect = "Launch",
		ExtraEffects = { "Burn" },
		Cooldown = 10, -- PLACEHOLDER (W-029)
		Damage = 3, -- per beam tick. PLACEHOLDER
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		BeamTime = 1.5, -- seconds held (the design's "~1.5 s")
		Ticks = 6,
		Range = 55,
		Radius = 1.6,
		AfterBurst = {
			Delay = 0.5, -- PLACEHOLDER
			Radius = 6, -- PLACEHOLDER
			Damage = 8, -- PLACEHOLDER
			Knock = { Push = 6, Up = 30, Ragdoll = 1.25, Tumble = "Flip", PushTime = 0 }, -- + Launch
		},
		Knockback = { Push = 14, Up = 4, Ragdoll = 0, Tumble = "Blast", PushTime = 0.12 },
		Reaction = "Soaked",
	},
	-- Geyser Orb (Orb + Fire + Water): a slow, heavy ball of churning boiling water heaved with both hands; it bursts
	-- in a fountain where it hits. New behaviour: the burst leaves a boiling hot spring on the ground for
	-- Linger.Duration s that scalds whoever stands in it (Explode + Linger, Forms/Linger.luau).
	GeyserOrb = {
		DisplayName = "Geyser Orb",
		Icon = "⛲",
		Category = "Attack",
		Form = "Bolt",
		Source = "BothHands",
		Look = "Orb",
		Pose = "GeyserOrb",
		Element = "Geyser",
		Effect = "Launch",
		ExtraEffects = { "Burn" },
		Cooldown = 9, -- PLACEHOLDER (W-029)
		Damage = 13, -- at the centre of the blast. PLACEHOLDER
		WindUp = 0.5, -- PLACEHOLDER (W-037)
		Speed = 42, -- slow. PLACEHOLDER
		Range = 110,
		HitRadius = 3, -- a big ball. PLACEHOLDER
		Explode = { Radius = 11, EdgeForce = 0.45 }, -- PLACEHOLDER
		Linger = { Radius = 7, Height = 5, Duration = 3.5, Every = 1, Effect = "Burn" }, -- the hot spring. PLACEHOLDER
		Knockback = { Push = 40, Up = 30, Ragdoll = 1.5, Tumble = "Flip", PushTime = 0 }, -- + Launch
		Reaction = "Soaked",
	},
	-- Geyser Wall (Fire + Wall + Water): a curtain of boiling water roaring up out of a row of vents; it slides
	-- forward (W-039, shoving whoever it runs into; touching it burns) and ends the instant it stops (W-046). New
	-- behaviour: instead of falling over, every vent erupts at once as it stops, launching everyone within
	-- Crash.Burst studs (the Wall's Crash.Burst option).
	GeyserWall = {
		DisplayName = "Geyser Wall",
		Icon = "⛲",
		Category = "Attack",
		Form = "Wall",
		Source = "Ground",
		Pose = "GeyserWall",
		Element = "Geyser",
		Effect = "Launch", -- (the crash: StatusService.shapeHit)
		ExtraEffects = { "Burn" },
		TouchEffects = { "Burn" }, -- touching the boiling curtain burns
		Advance = { Speed = 15, Time = 1.2, Shove = 1.5, Up = 8, Damage = 6 }, -- PLACEHOLDER
		Crash = { Fall = 0.25, Burst = 10, Damage = 12, Push = 18, Up = 40, Ragdoll = 1.5, Tumble = "Flip" }, -- PLACEHOLDER
		Cooldown = 10, -- PLACEHOLDER (W-029); counted from when the wall goes
		Damage = 0,
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		Duration = 4, -- (a sliding wall ends when it stops: Advance.Time)
		Distance = 7,
		Width = 14, -- PLACEHOLDER
		Height = 10, -- PLACEHOLDER
		Thickness = 1.6,
		TouchRange = 2,
		EffectEvery = 1,
	},
	-- Geyser Rain (Fire + Rain + Water): the ground over the aimed circle starts to boil (the warning), then geysers
	-- burst up out of it one after another and their boiling water rains back down. New behaviour: each geyser has a
	-- Seek.Chance to burst up right under the body nearest its spot inside the circle (option Seek, Forms/SeekRain).
	GeyserRain = {
		DisplayName = "Geyser Rain",
		Icon = "⛲",
		Category = "Attack",
		Form = "Rain",
		Source = "BothHands",
		Pose = "GeyserRain",
		Element = "Geyser",
		Effect = "Launch",
		ExtraEffects = { "Burn" },
		Cooldown = 10, -- PLACEHOLDER (W-029)
		Damage = 8, -- per geyser. PLACEHOLDER
		WindUp = 0.55, -- PLACEHOLDER (W-037)
		Range = 75,
		Warning = 1.0, -- PLACEHOLDER
		Radius = 10, -- PLACEHOLDER
		Drops = 6, -- PLACEHOLDER
		DropGap = 0.25,
		FallTime = 0, -- a geyser bursts up at once (no fall)
		DropRadius = 3.5, -- PLACEHOLDER
		MaxHitsEach = 1, -- Launch knocks you down: the down-shield covers the rest
		Seek = { Chance = 0.6, Reach = 1.5 }, -- PLACEHOLDER
		Knockback = { Push = 8, Up = 30, Ragdoll = 1.25, Tumble = "Flip", PushTime = 0 }, -- + Launch
		Reaction = "Soaked",
	},
	-- Geyser Hook (Fire + Hook + Water): a knot of boiling water on a rope of water drags the target to a stop
	-- Pull.StopAt studs in front of the caster. New behaviour: where it catches, boiling water bursts up out of the
	-- ground round the victim, throwing up those right next to them (option Splatter, Forms/Splatter.luau).
	GeyserHook = {
		DisplayName = "Geyser Hook",
		Icon = "🪝",
		Category = "Attack",
		Form = "Bolt",
		Source = "RightHand",
		Look = "Hook",
		Pose = "GeyserHook",
		Element = "Geyser",
		Effect = "Launch", -- pulled in and thrown up (as Earth's hook)
		ExtraEffects = { "Burn" },
		Cooldown = 9, -- PLACEHOLDER (W-029)
		Damage = 7, -- PLACEHOLDER
		WindUp = 0.3, -- PLACEHOLDER (W-037)
		Speed = 135, -- PLACEHOLDER
		Range = 55,
		HitRadius = 1.8,
		Pull = { StopAt = 6 }, -- stops 6 studs in front of the caster, never on him
		Splatter = { Radius = 6, Damage = 5, Push = 8, Up = 34 }, -- the burst round the catch. PLACEHOLDER
		Knockback = { Push = 70, Up = 4, Ragdoll = 0, Tumble = "Blast", PushTime = 0.4 }, -- pull speed
		Reaction = "Yank",
	},
	-- Geyser Dash (Fire + Dash + Water): the caster is shot forward riding a jet of boiling water, scalding anyone in
	-- the path. New behaviour: where the dash ends, a ring of geysers bursts up round the caster, launching everyone
	-- within EndSlam.Radius, never the caster (option EndSlam with Fx = "GeyserDash", Forms/TechniqueKit.endSlam).
	GeyserDash = {
		DisplayName = "Geyser Dash",
		Icon = "⛲",
		Category = "Attack",
		Form = "Dash",
		Source = "Feet",
		Pose = "GeyserDash",
		Element = "Geyser",
		Effect = "Launch",
		ExtraEffects = { "Burn" },
		Cooldown = 8, -- PLACEHOLDER (W-029)
		Damage = 8, -- anyone the path touches. PLACEHOLDER
		WindUp = 0.3, -- PLACEHOLDER (W-037)
		Distance = 30, -- PLACEHOLDER
		DashTime = 0.3,
		HitRadius = 4.5,
		Knockback = { Push = 40, Up = 12, Ragdoll = 0, Tumble = "Blast", PushTime = 0.2 },
		EndSlam = {
			Radius = 8, -- PLACEHOLDER
			Damage = 11, -- PLACEHOLDER
			EdgeForce = 0.5,
			Push = 15,
			Up = 40,
			Ragdoll = 1.5,
			Tumble = "Flip",
			Fx = "GeyserDash", -- the eruption is drawn by Fx/GeyserDash.luau (SpellStep "slam")
		},
		Reaction = "Soaked",
	},
	-- ===== Epic wave 2: Crystal Shock =====
	-- Crystal Shock (Frost + Lightning) carried into each Form (Wizard Combo Spells §6: the Form's shape with Crystal
	-- Shock's look and effects, Slow + Shock; W-048: + one new behaviour from Crystal Shock). Crystal Shock's own
	-- behaviour is "ice crystals pop up and shock anyone who touches them", so every spell of the family leaves charged
	-- ice crystals that stand for Crystals.Duration s and shock whoever touches one (option Crystals, server
	-- Forms/ShockCrystals.luau: TouchDamage + Slow + Shock, at most once every TouchEvery s per body, a small jolt
	-- off the crystal, never the caster). Each Form grows them its own way (Crystals.Shape): a cluster where the bolt
	-- strikes, a ring round the slam, a row under the beam, shards thrown out by the orb, a row where the wall
	-- shatters, one where each rain shard lands, on the hooked body, a trail behind the dash. All are PROPOSALS for
	-- the owner. Every number is a PLACEHOLDER (W-015); cooldowns 5-10 s (W-029). Looks: Fx/<id>.luau with the
	-- family's shared pieces in Fx/CrystalShockKit.luau.
	-- Crystal Shock Bolt (Bolt + Frost + Lightning): a spear-point of charged ice shot from the palm. New behaviour:
	-- where it strikes a small cluster of shock crystals bursts up and stands (Crystals, Shape "cluster").
	CrystalShockBolt = {
		DisplayName = "Crystal Shock Bolt",
		Icon = "💎",
		Category = "Attack",
		Form = "Bolt",
		Source = "RightHand",
		Pose = "CrystalShockBolt",
		Element = "CrystalShock",
		Effect = "Slow",
		ExtraEffects = { "Shock" },
		Cooldown = 7, -- PLACEHOLDER (W-029)
		Damage = 10, -- + Slow and Shock. PLACEHOLDER
		WindUp = 0.35, -- PLACEHOLDER (W-037)
		Speed = 150, -- fast but dodgeable. PLACEHOLDER
		Range = 170,
		HitRadius = 2,
		Crystals = {
			Shape = "cluster",
			Count = 3, -- PLACEHOLDER
			Spread = 2.6, -- studs from the strike to the outer crystals. PLACEHOLDER
			Reach = 2.4, -- studs from a crystal's foot that count as touching it. PLACEHOLDER
			Duration = 3.5, -- PLACEHOLDER
			TouchDamage = 4, -- PLACEHOLDER
			TouchEvery = 1,
			Knock = { Push = 14, Up = 6, Ragdoll = 0, Tumble = "Blast", PushTime = 0.1 },
		},
		Knockback = { Push = 45, Up = 18, Ragdoll = 1.25, Tumble = "Blast", PushTime = 0 },
		Reaction = "Shock",
	},
	-- Crystal Shock Slam (Frost + Lightning + Slam): the ground round the caster freezes and discharges. New behaviour:
	-- a moment after the blow, a ring of shock crystals punches up round the caster at Crystals.Ring studs and stands
	-- (Crystals, Shape "ring"): a fence of charged ice whoever comes back in must cross.
	CrystalShockSlam = {
		DisplayName = "Crystal Shock Slam",
		Icon = "💎",
		Category = "Attack",
		Form = "Slam",
		Source = "Ground",
		Pose = "CrystalShockSlam",
		Element = "CrystalShock",
		Effect = "Slow",
		ExtraEffects = { "Shock" },
		Cooldown = 10, -- PLACEHOLDER (W-029)
		Damage = 12, -- PLACEHOLDER
		WindUp = 0.5, -- PLACEHOLDER (W-037)
		HopSpeed = 38,
		Radius = 16, -- PLACEHOLDER
		Knockback = { Push = 38, Up = 36, Ragdoll = 1.25, Tumble = "Blast", PushTime = 0 },
		Reaction = "Shock",
		EdgeForce = 0.5,
		Crystals = {
			Shape = "ring",
			Count = 8, -- PLACEHOLDER
			Ring = 9, -- studs from the caster. PLACEHOLDER
			Delay = 0.25, -- seconds after the blow they punch up. PLACEHOLDER
			Reach = 2.4, -- PLACEHOLDER
			Duration = 4, -- PLACEHOLDER
			TouchDamage = 4, -- PLACEHOLDER
			TouchEvery = 1,
			Knock = { Push = 14, Up = 6, Ragdoll = 0, Tumble = "Blast", PushTime = 0.1 },
		},
	},
	-- Crystal Shock Beam (Beam + Frost + Lightning): a held beam of ice-blue current from the palm. New behaviour: on
	-- its first moment, frost races along the ground under it and a row of shock crystals erupts from Crystals.Start
	-- studs ahead to under where it ends, and stands after the beam (Crystals, Shape "line").
	CrystalShockBeam = {
		DisplayName = "Crystal Shock Beam",
		Icon = "💎",
		Category = "Attack",
		Form = "Beam",
		Source = "RightHand",
		Pose = "CrystalShockBeam",
		Element = "CrystalShock",
		Effect = "Slow",
		ExtraEffects = { "Shock" },
		Cooldown = 10, -- PLACEHOLDER (W-029)
		Damage = 3, -- per beam tick, + Slow and Shock. PLACEHOLDER
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		BeamTime = 1.5, -- seconds held (the design's "~1.5 s")
		Ticks = 6,
		Range = 55,
		Radius = 1.5,
		Crystals = {
			Shape = "line",
			Start = 6, -- studs ahead of the hand where the row starts (never on the caster). PLACEHOLDER
			Spacing = 6, -- studs between crystals. PLACEHOLDER
			Count = 8, -- at most. PLACEHOLDER
			Reach = 2.2, -- PLACEHOLDER
			Duration = 4.5, -- from the beam's first moment (it is held 1.5 s). PLACEHOLDER
			TouchDamage = 4, -- PLACEHOLDER
			TouchEvery = 1,
			Knock = { Push = 14, Up = 6, Ragdoll = 0, Tumble = "Blast", PushTime = 0.1 },
		},
		Knockback = { Push = 12, Up = 2, Ragdoll = 0, Tumble = "Blast", PushTime = 0.1 },
		Reaction = "Shock",
	},
	-- Crystal Shock Orb (Frost + Lightning + Orb): a slow, big geode of charged ice crystals held between both palms
	-- and shoved forward (Bolt Form, Look Orb, Explode). New behaviour: when it explodes its crystals are thrown out
	-- and stick in the ground round the blast as shock crystals (Crystals, Shape "scatter"; the middle stays clear).
	CrystalShockOrb = {
		DisplayName = "Crystal Shock Orb",
		Icon = "💎",
		Category = "Attack",
		Form = "Bolt",
		Source = "BothHands",
		Look = "Orb",
		Pose = "CrystalShockOrb",
		Element = "CrystalShock",
		Effect = "Slow",
		ExtraEffects = { "Shock" },
		Cooldown = 10, -- PLACEHOLDER (W-029)
		Damage = 14, -- at the centre of the blast, + Slow and Shock. PLACEHOLDER
		WindUp = 0.55, -- PLACEHOLDER (W-037)
		Speed = 36, -- slow. PLACEHOLDER
		Range = 110,
		HitRadius = 3.2, -- PLACEHOLDER
		Explode = { Radius = 11, EdgeForce = 0.45 }, -- PLACEHOLDER
		Crystals = {
			Shape = "scatter",
			Count = 6, -- PLACEHOLDER
			Spread = 7, -- studs from the blast. PLACEHOLDER
			Reach = 2.4, -- PLACEHOLDER
			Duration = 4, -- PLACEHOLDER
			TouchDamage = 4, -- PLACEHOLDER
			TouchEvery = 1,
			Knock = { Push = 14, Up = 6, Ragdoll = 0, Tumble = "Blast", PushTime = 0.1 },
		},
		Knockback = { Push = 55, Up = 34, Ragdoll = 1.25, Tumble = "Blast", PushTime = 0 },
		Reaction = "Shock",
	},
	-- Crystal Shock Wall (Frost + Lightning + Wall): a wall of charged ice crystals bursts up, slides forward (W-039,
	-- hurting whoever it runs into; touching it slows and shocks) and the instant it stops (W-046) it shatters in a
	-- discharge (Crash.Burst, like Ice Wall). New behaviour: a row of shock crystals stays standing where it shattered
	-- (Crystals, Shape "row").
	CrystalShockWall = {
		DisplayName = "Crystal Shock Wall",
		Icon = "💎",
		Category = "Attack",
		Form = "Wall",
		Source = "Ground",
		Pose = "CrystalShockWall",
		Element = "CrystalShock",
		Effect = "Slow",
		ExtraEffects = { "Shock" },
		TouchEffects = { "Slow", "Shock" }, -- anyone touching the wall
		Advance = { Speed = 15, Time = 1.2, Shove = 1.5, Up = 6, Damage = 6 }, -- PLACEHOLDER
		Crash = { Fall = 0.15, Burst = 10, Damage = 11, Push = 32, Up = 20, Ragdoll = 0, Tumble = "Blast" }, -- PLACEHOLDER
		Crystals = {
			Shape = "row",
			Count = 5, -- PLACEHOLDER
			Delay = 0.15, -- = Crash.Fall: they stand as it shatters
			Reach = 2.4, -- PLACEHOLDER
			Duration = 4, -- PLACEHOLDER
			TouchDamage = 4, -- PLACEHOLDER
			TouchEvery = 1,
			Knock = { Push = 14, Up = 6, Ragdoll = 0, Tumble = "Blast", PushTime = 0.1 },
		},
		Cooldown = 10, -- PLACEHOLDER (W-029); counted from when the wall goes away
		Damage = 0,
		WindUp = 0.4, -- PLACEHOLDER (W-037)
		Duration = 4, -- (a sliding wall shatters when it stops: Advance.Time)
		Distance = 7,
		Width = 14, -- PLACEHOLDER
		Height = 9, -- PLACEHOLDER
		Thickness = 1.6,
		TouchRange = 2,
		EffectEvery = 1,
	},
	-- Crystal Shock Rain (Frost + Lightning + Rain): a crackling knot of ice-blue current over the aimed circle (the
	-- warning), then shards of charged ice are struck down out of it like lightning. New behaviour: every shard stays
	-- standing where it lands as a shock crystal (Crystals, Shape "drop"), so the circle fills with them.
	CrystalShockRain = {
		DisplayName = "Crystal Shock Rain",
		Icon = "💎",
		Category = "Attack",
		Form = "Rain",
		Source = "BothHands",
		Pose = "CrystalShockRain",
		Element = "CrystalShock",
		Effect = "Slow",
		ExtraEffects = { "Shock" },
		Cooldown = 10, -- PLACEHOLDER (W-029)
		Damage = 7, -- per shard. PLACEHOLDER
		WindUp = 0.55, -- PLACEHOLDER (W-037)
		Range = 75,
		Warning = 1.0, -- PLACEHOLDER
		Radius = 10, -- PLACEHOLDER
		Drops = 6, -- PLACEHOLDER
		DropGap = 0.2,
		FallTime = 0.2, -- struck down fast, like a bolt. PLACEHOLDER
		DropRadius = 3.5, -- PLACEHOLDER
		MaxHitsEach = 2,
		Crystals = {
			Shape = "drop",
			Reach = 2.2, -- PLACEHOLDER
			Duration = 3.5, -- each shard's, from when it lands. PLACEHOLDER
			TouchDamage = 3, -- PLACEHOLDER
			TouchEvery = 1, -- (shared by every shard of the cast)
			Knock = { Push = 12, Up = 5, Ragdoll = 0, Tumble = "Blast", PushTime = 0.1 },
		},
		Knockback = { Push = 16, Up = 10, Ragdoll = 0, Tumble = "Blast", PushTime = 0.15 },
		Reaction = "Shock",
	},
	-- Crystal Shock Hook (Frost + Hook + Lightning): a three-pronged claw of charged ice on a frozen line crackling with
	-- current (Bolt Form, Look Hook, Pull) drags the target to a stop StopAt studs in front of the caster. New
	-- behaviour: shock crystals grow out of the caught body for Crystals.Duration s (Crystals, Shape "body"): anyone
	-- else who touches that body is shocked (the body itself isn't hurt again by them; never the caster).
	CrystalShockHook = {
		DisplayName = "Crystal Shock Hook",
		Icon = "💎",
		Category = "Attack",
		Form = "Bolt",
		Source = "RightHand",
		Look = "Hook",
		Pose = "CrystalShockHook",
		Element = "CrystalShock",
		Effect = "Slow",
		ExtraEffects = { "Shock" },
		Cooldown = 9, -- PLACEHOLDER (W-029)
		Damage = 7, -- PLACEHOLDER
		WindUp = 0.3, -- PLACEHOLDER (W-037)
		Speed = 135, -- PLACEHOLDER
		Range = 55,
		HitRadius = 1.8,
		Pull = { StopAt = 6 }, -- stops 6 studs in front of the caster, never on him (W-046)
		Crystals = {
			Shape = "body",
			Reach = 4, -- studs from the caught body's middle that count as touching it. PLACEHOLDER
			Duration = 3, -- PLACEHOLDER
			TouchDamage = 4, -- PLACEHOLDER
			TouchEvery = 1,
			Knock = { Push = 16, Up = 6, Ragdoll = 0, Tumble = "Blast", PushTime = 0.1 },
		},
		Knockback = { Push = 70, Up = 4, Ragdoll = 0, Tumble = "Blast", PushTime = 0.4 }, -- pull speed; stays standing
		Reaction = "Yank",
	},
	-- Crystal Shock Dash (Dash + Frost + Lightning): the caster streaks forward as a bolt of ice-blue current over a
	-- line of frost, slowing and shocking whoever the path touches. New behaviour: behind him shock crystals spring up
	-- along the path and stand (Crystals, Shape "trail"; none within Gap studs of where he stops).
	CrystalShockDash = {
		DisplayName = "Crystal Shock Dash",
		Icon = "💎",
		Category = "Attack",
		Form = "Dash",
		Source = "Feet",
		Pose = "CrystalShockDash",
		Element = "CrystalShock",
		Effect = "Slow",
		ExtraEffects = { "Shock" },
		Cooldown = 8, -- PLACEHOLDER (W-029)
		Damage = 8, -- anyone the path touches. PLACEHOLDER
		WindUp = 0.3, -- PLACEHOLDER (W-037)
		Distance = 30, -- PLACEHOLDER
		DashTime = 0.3,
		HitRadius = 4,
		Crystals = {
			Shape = "trail",
			Spacing = 6, -- PLACEHOLDER
			Count = 5, -- at most. PLACEHOLDER
			Gap = 4, -- studs before where he stops with no crystal. PLACEHOLDER
			Reach = 2.2, -- PLACEHOLDER
			Duration = 3.5, -- PLACEHOLDER
			TouchDamage = 4, -- PLACEHOLDER
			TouchEvery = 1,
			Knock = { Push = 14, Up = 6, Ragdoll = 0, Tumble = "Blast", PushTime = 0.1 },
		},
		Knockback = { Push = 40, Up = 12, Ragdoll = 0, Tumble = "Blast", PushTime = 0.2 },
		Reaction = "Shock",
	},
	-- ===== Epic wave 2: Solar Flare =====
	-- Solar Flare (Fire + Light: "a huge bright fire burst around you", Burn + Blind) carried into each Form (Wizard
	-- Combo Spells §6: the Form's shape with the Reaction's look and effects; W-048: + one new behaviour from Solar
	-- Flare's own burst). Every behaviour is a server option already built (Splatter, RingSpeed, Chain, Zap, Crash.Burst,
	-- Seek, AfterBurst, EndSlam), each used once so the family stays varied; all are PROPOSALS for the owner. Blind is
	-- the victim's own screen (StatusService / ShadowVision); the looks keep flashes short and local (never a white-out).
	-- Every number is a PLACEHOLDER (W-015); cooldowns 5-10 s (W-029). Looks: Fx/<id>.luau + Fx/SolarKit.luau.
	-- Solar Flare Bolt (Bolt + Fire + Light): a thrown sun-dart with a comet tail. New behaviour: when it strikes a
	-- body, a flare bursts off them and scorches and blinds the others right next to them (option Splatter).
	SolarFlareBolt = {
		DisplayName = "Solar Flare Bolt",
		Icon = "☀️",
		Category = "Attack",
		Form = "Bolt",
		Source = "RightHand",
		Pose = "SolarFlareBolt",
		Element = "SolarFlare",
		Effect = "Burn",
		ExtraEffects = { "Blind" },
		Cooldown = 7, -- PLACEHOLDER (W-029)
		Damage = 10, -- + Burn and Blind. PLACEHOLDER
		WindUp = 0.35, -- PLACEHOLDER (W-037)
		Speed = 150, -- fast but dodgeable (Fireball 140). PLACEHOLDER
		Range = 170,
		HitRadius = 2,
		Splatter = { Radius = 7, Damage = 4, Push = 16, Up = 8 }, -- the flare off the struck body. PLACEHOLDER
		Knockback = { Push = 45, Up = 20, Ragdoll = 1.25, Tumble = "Blast", PushTime = 0 },
		Reaction = "Burn",
	},
	-- Solar Flare Slam (Fire + Light + Slam): a sun held over the head and driven into the ground. New behaviour: the
	-- flare races OUT over the floor as a ring of sun-fire (option RingSpeed, Forms/Slam.luau): each body is hit when
	-- the front reaches it; faster and wider than Steam Slam's steam.
	SolarFlareSlam = {
		DisplayName = "Solar Flare Slam",
		Icon = "☀️",
		Category = "Attack",
		Form = "Slam",
		Source = "Ground",
		Pose = "SolarFlareSlam",
		Element = "SolarFlare",
		Effect = "Burn",
		ExtraEffects = { "Blind" },
		Cooldown = 10, -- PLACEHOLDER (W-029)
		Damage = 12, -- PLACEHOLDER
		WindUp = 0.55, -- PLACEHOLDER (W-037)
		HopSpeed = 38,
		Radius = 18, -- "huge": a little wider than the other slams. PLACEHOLDER
		RingSpeed = 50, -- studs/s the flare front races out (0.36 s to the edge). PLACEHOLDER
		Knockback = { Push = 40, Up = 36, Ragdoll = 1.25, Tumble = "Blast", PushTime = 0 },
		Reaction = "Burn",
		EdgeForce = 0.5,
	},
	-- Solar Flare Beam (Beam + Fire + Light): a column of focused sunlight from a small sun between the palms. New
	-- behaviour: rays of sun-fire leap off the held body to the bodies near it (option Chain, Forms/Chain.luau), two
	-- jumps, weaker each jump.
	SolarFlareBeam = {
		DisplayName = "Solar Flare Beam",
		Icon = "☀️",
		Category = "Attack",
		Form = "Beam",
		Source = "BothHands",
		Pose = "SolarFlareBeam",
		Element = "SolarFlare",
		Effect = "Burn",
		ExtraEffects = { "Blind" },
		Cooldown = 10, -- PLACEHOLDER (W-029)
		Damage = 3, -- per beam tick, + Burn and Blind (each once per its immunity). PLACEHOLDER
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		BeamTime = 1.5, -- seconds held (the design's "~1.5 s")
		Ticks = 6,
		Range = 55,
		Radius = 1.6,
		Chain = { Every = 0.6, Jumps = 2, Reach = 10, JumpDelay = 0.1, Damage = 4, Falloff = 0.75 }, -- PLACEHOLDER
		Knockback = { Push = 12, Up = 2, Ragdoll = 0, Tumble = "Blast", PushTime = 0.1 },
		Reaction = "Burn",
	},
	-- Solar Flare Orb (Fire + Light + Orb): a slow little sun heaved with both hands (Bolt Form, Look Orb, Explode).
	-- New behaviour: while it flies, rays of sun-fire lash out from it at the nearest body within Zap.Reach (each body
	-- at most every Zap.Again s; option Zap, Forms/Bolt.luau), then it bursts as a big flare where it hits.
	SolarFlareOrb = {
		DisplayName = "Solar Flare Orb",
		Icon = "☀️",
		Category = "Attack",
		Form = "Bolt",
		Source = "BothHands",
		Look = "Orb",
		Pose = "SolarFlareOrb",
		Element = "SolarFlare",
		Effect = "Burn",
		ExtraEffects = { "Blind" },
		Cooldown = 10, -- PLACEHOLDER (W-029)
		Damage = 14, -- at the centre of the blast, + Burn and Blind. PLACEHOLDER
		WindUp = 0.55, -- PLACEHOLDER (W-037)
		Speed = 36, -- slow. PLACEHOLDER
		Range = 110,
		HitRadius = 3.2, -- a big ball. PLACEHOLDER
		Explode = { Radius = 12, EdgeForce = 0.45 }, -- PLACEHOLDER
		Zap = {
			Every = 0.5, -- PLACEHOLDER
			Reach = 10, -- PLACEHOLDER
			Again = 1.2, -- PLACEHOLDER
			Damage = 3, -- PLACEHOLDER
			Knock = { Push = 10, Up = 5, Ragdoll = 0, Tumble = "Blast", PushTime = 0.1 },
		},
		Knockback = { Push = 55, Up = 34, Ragdoll = 1.25, Tumble = "Blast", PushTime = 0 },
		Reaction = "Burn",
	},
	-- Solar Flare Wall (Fire + Light + Wall): a curtain of gold sun-fire with prominences along its top; it slides
	-- forward (W-039, hurting whoever it runs into; touching it burns) and the instant it stops (W-046) it does not
	-- topple: new behaviour (option Crash.Burst, Forms/Wall.luau) it FLARES OUT, hitting everyone within Crash.Burst.
	SolarFlareWall = {
		DisplayName = "Solar Flare Wall",
		Icon = "☀️",
		Category = "Attack",
		Form = "Wall",
		Source = "Ground",
		Pose = "SolarFlareWall",
		Element = "SolarFlare",
		Effect = "Burn",
		ExtraEffects = { "Blind" },
		TouchEffects = { "Burn" }, -- touching it burns; its advance and its flare also Blind (HitService)
		Advance = { Speed = 15, Time = 1.2, Shove = 1.5, Up = 6, Damage = 6 }, -- PLACEHOLDER
		Crash = { Fall = 0.25, Burst = 11, Damage = 12, Push = 42, Up = 28, Ragdoll = 1.25, Tumble = "Blast" }, -- PLACEHOLDER
		Cooldown = 10, -- PLACEHOLDER (W-029); counted from when the wall goes away
		Damage = 0,
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		Duration = 4, -- (a sliding wall ends when it stops: Advance.Time)
		Distance = 7,
		Width = 14, -- PLACEHOLDER
		Height = 9, -- PLACEHOLDER
		Thickness = 1.5,
		TouchRange = 2,
		EffectEvery = 1,
	},
	-- Solar Flare Rain (Fire + Light + Rain): a small sun flung up over the aimed circle (the warning) spits lances of
	-- sun-fire down at it. New behaviour: its flares HUNT whoever stands inside the circle (option Seek,
	-- Forms/SeekRain.luau: each strike has a Seek.Chance to lock onto the nearest body still inside; leave the circle
	-- and it can't follow).
	SolarFlareRain = {
		DisplayName = "Solar Flare Rain",
		Icon = "☀️",
		Category = "Attack",
		Form = "Rain",
		Source = "BothHands",
		Pose = "SolarFlareRain",
		Element = "SolarFlare",
		Effect = "Burn",
		ExtraEffects = { "Blind" },
		Cooldown = 10, -- PLACEHOLDER (W-029)
		Damage = 7, -- per strike. PLACEHOLDER
		WindUp = 0.55, -- PLACEHOLDER (W-037)
		Range = 75,
		Warning = 1.0, -- PLACEHOLDER
		Radius = 11, -- PLACEHOLDER
		Drops = 6, -- strikes. PLACEHOLDER
		DropGap = 0.25,
		FallTime = 0.12, -- a lance of sun-fire: quick. PLACEHOLDER
		DropRadius = 4, -- PLACEHOLDER
		MaxHitsEach = 2,
		Seek = { Chance = 0.5, Reach = 1.5 }, -- PLACEHOLDER
		Knockback = { Push = 20, Up = 12, Ragdoll = 0, Tumble = "Blast", PushTime = 0.15 }, -- PLACEHOLDER
		Reaction = "Burn",
	},
	-- Solar Flare Hook (Fire + Hook + Light): a white-gold claw on a rope of sun-fire (Bolt Form, Look Hook, Pull)
	-- drags the target to a stop StopAt studs in front of the caster. New behaviour: where the claw caught, a little sun
	-- swells for AfterBurst.Delay s (a warning), then flares, hitting the OTHERS still near that spot (option
	-- AfterBurst, Forms/AfterBurst.luau; the yanked victim is already gone and is never hit twice).
	SolarFlareHook = {
		DisplayName = "Solar Flare Hook",
		Icon = "☀️",
		Category = "Attack",
		Form = "Bolt",
		Source = "RightHand",
		Look = "Hook",
		Pose = "SolarFlareHook",
		Element = "SolarFlare",
		Effect = "Burn",
		ExtraEffects = { "Blind" },
		Cooldown = 9, -- PLACEHOLDER (W-029)
		Damage = 6, -- PLACEHOLDER
		WindUp = 0.3, -- PLACEHOLDER (W-037)
		Speed = 140, -- PLACEHOLDER
		Range = 55,
		HitRadius = 1.8,
		Pull = { StopAt = 6 }, -- stops 6 studs in front of the caster, never on him (W-046)
		AfterBurst = {
			Delay = 0.5, -- the warning before the flare. PLACEHOLDER
			Radius = 7, -- PLACEHOLDER
			Damage = 5, -- PLACEHOLDER
			Knock = { Push = 22, Up = 10, Ragdoll = 0, Tumble = "Blast", PushTime = 0.15 },
		},
		Knockback = { Push = 70, Up = 4, Ragdoll = 0, Tumble = "Blast", PushTime = 0.4 }, -- pull speed; stays standing
		Reaction = "Yank",
	},
	-- Solar Flare Dash (Dash + Fire + Light): the caster streaks forward as sunfire, burning whoever the path touches.
	-- New behaviour (the Reaction's own "huge bright fire burst around you", option EndSlam with Fx =
	-- "SolarFlareDash", Forms/TechniqueKit.endSlam): where the dash ends, a flare goes off round the caster
	-- (EndSlam.Radius), never hurting him (W-046).
	SolarFlareDash = {
		DisplayName = "Solar Flare Dash",
		Icon = "☀️",
		Category = "Attack",
		Form = "Dash",
		Source = "Feet",
		Pose = "SolarFlareDash",
		Element = "SolarFlare",
		Effect = "Burn",
		ExtraEffects = { "Blind" },
		Cooldown = 8, -- PLACEHOLDER (W-029)
		Damage = 8, -- anyone the path touches. PLACEHOLDER
		WindUp = 0.3, -- PLACEHOLDER (W-037)
		Distance = 30, -- PLACEHOLDER
		DashTime = 0.3,
		HitRadius = 4,
		Knockback = { Push = 40, Up = 12, Ragdoll = 0, Tumble = "Blast", PushTime = 0.2 },
		EndSlam = {
			Radius = 10, -- PLACEHOLDER
			Damage = 12, -- PLACEHOLDER
			EdgeForce = 0.5,
			Push = 45,
			Up = 38,
			Ragdoll = 1.25,
			Tumble = "Blast",
			Fx = "SolarFlareDash", -- the flare is drawn by Fx/SolarFlareDash.luau (SpellStep "slam")
		},
		Reaction = "Burn",
	},
	-- ===== Epic wave 2: Dark Flame =====
	-- Dark Flame (Fire + Shadow, "black-purple fire that burns for longer") + each Form (Wizard Combo Spells §6: the
	-- Form's shape with the Reaction's look and effect; W-048: plus one new behaviour from the Reaction). The design
	-- gives Dark Flame one effect (Long Burn), so the new behaviour carries the second-effect weight. To keep the
	-- family varied, the behaviours are mixed: fire that clings and flares later (Bolt), a slow crawling ring (Slam),
	-- fire that spreads body to body (Beam, Hook), black flames left burning (Orb, Dash), a wall that bursts into
	-- flame (Wall), fire that hunts (Rain). All reuse built options; the only new bit is AfterBurst.Follow (Bolt).
	-- Looks: Fx/<spell id>.luau + the shared Fx/DarkFlameKit.luau. Every number is a PLACEHOLDER (W-015); cooldowns
	-- 5-10 s (W-029). The new behaviours are PROPOSALS for the owner to approve.
	-- Dark Flame Bolt (Bolt + Fire + Shadow): a fast knot of black fire with a comet tail. New behaviour: the black fire
	-- CLINGS to the body it strikes and keeps burning on it; AfterBurst.Delay s later it flares up off that body
	-- (wherever it has got to), setting alight everyone else within AfterBurst.Radius (option AfterBurst with Follow,
	-- Forms/AfterBurst.luau). On the ground it clings to the spot instead.
	DarkFlameBolt = {
		DisplayName = "Dark Flame Bolt",
		Icon = "🟣",
		Category = "Attack",
		Form = "Bolt",
		Source = "RightHand",
		Pose = "DarkFlameBolt",
		Element = "DarkFlame",
		Effect = "LongBurn",
		Cooldown = 8, -- PLACEHOLDER (W-029)
		Damage = 10, -- + Long Burn. PLACEHOLDER
		WindUp = 0.4, -- PLACEHOLDER (W-037)
		Speed = 145, -- fast but dodgeable. PLACEHOLDER
		Range = 160,
		HitRadius = 2,
		AfterBurst = {
			Follow = true, -- flares from the struck body where it is by then (new, Epic wave 2)
			Delay = 1, -- PLACEHOLDER
			Radius = 7, -- PLACEHOLDER
			Damage = 5, -- PLACEHOLDER
			Knock = { Push = 16, Up = 8, Ragdoll = 0, Tumble = "Blast", PushTime = 0.15 },
		},
		Knockback = { Push = 45, Up = 20, Ragdoll = 1.25, Tumble = "Blast", PushTime = 0 },
		Reaction = "Burn",
	},
	-- Dark Flame Slam (Fire + Shadow + Slam): both fists driven into the floor. New behaviour: a ring of black fire
	-- CRAWLS slowly outward over the floor (option RingSpeed, Forms/Slam.luau): each body is hit when the fire reaches
	-- it, so a quick player at the edge can run out of it.
	DarkFlameSlam = {
		DisplayName = "Dark Flame Slam",
		Icon = "🟣",
		Category = "Attack",
		Form = "Slam",
		Source = "Ground",
		Pose = "DarkFlameSlam",
		Element = "DarkFlame",
		Effect = "LongBurn",
		Cooldown = 10, -- PLACEHOLDER (W-029)
		Damage = 12, -- PLACEHOLDER
		WindUp = 0.55, -- PLACEHOLDER (W-037)
		HopSpeed = 38,
		Radius = 16, -- PLACEHOLDER
		RingSpeed = 18, -- studs/s the black fire crawls out (0.9 s to the edge). PLACEHOLDER
		Knockback = { Push = 38, Up = 34, Ragdoll = 1.25, Tumble = "Flip", PushTime = 0 },
		Reaction = "Burn",
		EdgeForce = 0.55,
	},
	-- Dark Flame Beam (Beam + Fire + Shadow): a torrent of black fire pushed out from between both palms. New
	-- behaviour: the black fire SPREADS off the held body and leaps on to the nearest bodies, setting them alight
	-- (option Chain on Forms/Beam.luau, Forms/Chain.luau), at most once every Chain.Every s.
	DarkFlameBeam = {
		DisplayName = "Dark Flame Beam",
		Icon = "🟣",
		Category = "Attack",
		Form = "Beam",
		Source = "BothHands",
		Pose = "DarkFlameBeam",
		Element = "DarkFlame",
		Effect = "LongBurn",
		Cooldown = 10, -- PLACEHOLDER (W-029)
		Damage = 3, -- per beam tick, + Long Burn. PLACEHOLDER
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		BeamTime = 1.5, -- seconds held (the design's "~1.5 s")
		Ticks = 6,
		Range = 52,
		Radius = 1.6,
		Chain = {
			Every = 0.5,
			Jumps = 2,
			Reach = 10,
			JumpDelay = 0.12,
			Damage = 4,
			Falloff = 0.8,
			Knock = { Push = 10, Up = 4, Ragdoll = 0, Tumble = "Blast", PushTime = 0.1 }, -- (x Knockback.Scale)
		}, -- PLACEHOLDER
		Knockback = { Push = 14, Up = 2, Ragdoll = 0, Tumble = "Blast", PushTime = 0.12 }, -- a shove per tick
		Reaction = "Burn",
	},
	-- Dark Flame Orb (Orb + Fire + Shadow): a slow, swollen sun of black fire heaved with both hands. It bursts on
	-- impact (Explode). New behaviour: black flames keep BURNING on the ground where it burst for Linger.Duration s and
	-- re-light Long Burn on whoever stands in them (option Linger, Forms/Linger.luau).
	DarkFlameOrb = {
		DisplayName = "Dark Flame Orb",
		Icon = "🟣",
		Category = "Attack",
		Form = "Bolt",
		Source = "BothHands",
		Look = "Orb",
		Pose = "DarkFlameOrb",
		Element = "DarkFlame",
		Effect = "LongBurn",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		Damage = 13, -- at the centre of the blast, + Long Burn. PLACEHOLDER
		WindUp = 0.5, -- PLACEHOLDER (W-037)
		Speed = 42, -- slow. PLACEHOLDER
		Range = 110,
		HitRadius = 3, -- a big ball. PLACEHOLDER
		Explode = { Radius = 10, EdgeForce = 0.45 }, -- PLACEHOLDER
		Linger = { Radius = 7, Height = 6, Duration = 4, Every = 1, Effect = "LongBurn" }, -- the black flames. PLACEHOLDER
		Knockback = { Push = 55, Up = 34, Ragdoll = 1.5, Tumble = "Blast", PushTime = 0 },
		Reaction = "Burn",
	},
	-- Dark Flame Wall (Fire + Shadow + Wall): a tall curtain of black fire on a violet seam rises, slides forward
	-- (W-039, hurting whoever it runs into; touching it gives Long Burn) and ends the instant it stops (W-046). New
	-- behaviour: instead of falling over it COLLAPSES into a burst of black fire that sets everyone within
	-- Crash.Burst studs alight (the Wall's Crash.Burst option, as Ice Wall's).
	DarkFlameWall = {
		DisplayName = "Dark Flame Wall",
		Icon = "🟣",
		Category = "Attack",
		Form = "Wall",
		Source = "Ground",
		Pose = "DarkFlameWall",
		Element = "DarkFlame",
		Effect = "LongBurn",
		TouchEffects = { "LongBurn" }, -- touching the wall sets you alight
		Advance = { Speed = 15, Time = 1.3, Shove = 1.5, Up = 6, Damage = 7 }, -- PLACEHOLDER
		Crash = { Fall = 0.25, Burst = 10, Damage = 11, Push = 28, Up = 16, Ragdoll = 1, Tumble = "Flip" }, -- PLACEHOLDER
		Cooldown = 10, -- PLACEHOLDER (W-029); counted from when the wall goes
		Damage = 0,
		WindUp = 0.4, -- PLACEHOLDER (W-037)
		Duration = 4, -- (a sliding wall ends when it stops: Advance.Time)
		Distance = 7,
		Width = 15, -- PLACEHOLDER
		Height = 10, -- PLACEHOLDER
		Thickness = 2,
		TouchRange = 2,
		EffectEvery = 1,
	},
	-- Dark Flame Rain (Fire + Rain + Shadow): a thin crown of black fire turns high over the aimed circle (the warning;
	-- no cloud, so nobody is hidden), then comets of black fire drop out of it. New behaviour (shadow fire that
	-- HUNTS): each comet has a Seek.Chance to lock onto the body nearest its spot that is still inside the circle
	-- (option Seek, Forms/SeekRain.luau); leave the circle and it can't follow.
	DarkFlameRain = {
		DisplayName = "Dark Flame Rain",
		Icon = "🟣",
		Category = "Attack",
		Form = "Rain",
		Source = "BothHands",
		Pose = "DarkFlameRain",
		Element = "DarkFlame",
		Effect = "LongBurn",
		Cooldown = 10, -- PLACEHOLDER (W-029)
		Damage = 7, -- per comet, + Long Burn. PLACEHOLDER
		WindUp = 0.55, -- PLACEHOLDER (W-037)
		Range = 75,
		Warning = 1.0, -- PLACEHOLDER
		Radius = 10, -- PLACEHOLDER
		Drops = 6, -- PLACEHOLDER
		DropGap = 0.25,
		FallTime = 0.1, -- the comet's fall (short: the server hits as it lands)
		DropRadius = 4, -- PLACEHOLDER
		MaxHitsEach = 2,
		Seek = { Chance = 0.5, Reach = 1.5 }, -- PLACEHOLDER
		Knockback = { Push = 18, Up = 10, Ragdoll = 0, Tumble = "Blast", PushTime = 0.15 }, -- x Knockback.Scale
		Reaction = "Burn",
	},
	-- Dark Flame Hook (Fire + Hook + Shadow): a black claw burning with black fire, on a rope of black fire, drags the
	-- target to a stop Pull.StopAt studs in front of the caster. New behaviour: when it catches, the black fire
	-- SPREADS off the victim to the bodies right next to them, setting them alight (option Splatter,
	-- Forms/Splatter.luau).
	DarkFlameHook = {
		DisplayName = "Dark Flame Hook",
		Icon = "🟣",
		Category = "Attack",
		Form = "Bolt",
		Source = "RightHand",
		Look = "Hook",
		Pose = "DarkFlameHook",
		Element = "DarkFlame",
		Effect = "LongBurn",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		Damage = 6, -- PLACEHOLDER
		WindUp = 0.3, -- PLACEHOLDER (W-037)
		Speed = 130, -- PLACEHOLDER
		Range = 55,
		HitRadius = 1.9,
		Pull = { StopAt = 6 }, -- stops 6 studs in front of the caster, never on him
		Splatter = { Radius = 6, Damage = 4, Push = 14, Up = 6 }, -- the fire spreading. PLACEHOLDER
		Knockback = { Push = 70, Up = 4, Ragdoll = 0, Tumble = "Blast", PushTime = 0.4 }, -- pull speed; stays standing
		Reaction = "Yank",
	},
	-- Dark Flame Dash (Dash + Fire + Shadow): the caster bursts into black fire and streaks forward, hitting everyone
	-- in the path. New behaviour: the path is left BURNING with black fire for Trail.Time s; anyone standing in it
	-- catches Long Burn (Trail with Effect, Forms/Dash.luau).
	DarkFlameDash = {
		DisplayName = "Dark Flame Dash",
		Icon = "🟣",
		Category = "Attack",
		Form = "Dash",
		Source = "Feet",
		Pose = "DarkFlameDash",
		Element = "DarkFlame",
		Effect = "LongBurn",
		Cooldown = 8, -- PLACEHOLDER (W-029)
		Damage = 10, -- PLACEHOLDER
		WindUp = 0.25, -- PLACEHOLDER (W-037)
		Distance = 28, -- PLACEHOLDER
		DashTime = 0.3,
		HitRadius = 4.5,
		Trail = { Kind = "DarkFlame", Effect = "LongBurn", Time = 3.5, Width = 5, Every = 1 }, -- PLACEHOLDER
		Knockback = { Push = 50, Up = 22, Ragdoll = 1.25, Tumble = "Roll", PushTime = 0 },
		Reaction = "Burn",
	},
	-- ===== Epic wave 3: Blizzard =====
	-- Blizzard (Frost + Wind) carried into each Form (Wizard Combo Spells §6: the Form's shape with Blizzard's look and
	-- effect, Strong Slow; W-048: + one new behaviour from Blizzard's "snowstorm area that slows heavily"). The design
	-- gives one effect only, so each spell's own behaviour carries the weight, and they are kept different: a squall
	-- burst round the struck body (Bolt), a whirlwind that sweeps bodies up (Slam), snow drifting off the beam onto
	-- everyone near it (Beam), a storm ball that drags bodies in (Orb), a snowdrift where the wall collapses (Wall), a
	-- storm that follows the caught body (Hook), a lane of driving snow behind the dash (Dash). All PROPOSALS for the
	-- owner. Snow is always see-through driven snow with wind streaks, never a white mass that hides bodies. Every
	-- number is a PLACEHOLDER (W-015); cooldowns 5-10 s (W-029). Looks: Fx/<id>.luau with shared pieces in
	-- Fx/BlizzardKit.luau.
	-- Blizzard Bolt (Bolt + Frost + Wind): a fast spinning knot of driven snow in a ring of wind. New behaviour: when it
	-- strikes a body, it bursts in a squall that shoves and slows everyone right next to them (option Splatter,
	-- Forms/Splatter.luau).
	BlizzardBolt = {
		DisplayName = "Blizzard Bolt",
		Icon = "🌨️",
		Category = "Attack",
		Form = "Bolt",
		Source = "RightHand",
		Pose = "BlizzardBolt",
		Element = "Blizzard",
		Effect = "StrongSlow",
		Cooldown = 7, -- PLACEHOLDER (W-029)
		Damage = 10, -- + Strong Slow. PLACEHOLDER
		WindUp = 0.35, -- PLACEHOLDER (W-037)
		Speed = 150, -- fast but dodgeable. PLACEHOLDER
		Range = 170,
		HitRadius = 2,
		Splatter = { Radius = 7, Damage = 4, Push = 26, Up = 6 }, -- the squall burst. PLACEHOLDER
		Knockback = { Push = 45, Up = 16, Ragdoll = 1.25, Tumble = "Spin", PushTime = 0 },
		Reaction = "Frozen",
	},
	-- Blizzard Slam (Frost + Slam + Wind): the caster hops and drives both palms down; a whirlwind of snow bursts up
	-- round them. New behaviour: everyone the blast reaches is swept up limp into the snow whirl, whirled round and
	-- thrown out (option Carry on the Slam Form, Forms/WindCarry.luau, the owner's wind rule).
	BlizzardSlam = {
		DisplayName = "Blizzard Slam",
		Icon = "🌨️",
		Category = "Attack",
		Form = "Slam",
		Source = "Ground",
		Pose = "BlizzardSlam",
		Element = "Blizzard",
		Effect = "StrongSlow",
		Cooldown = 10, -- PLACEHOLDER (W-029)
		Damage = 12, -- PLACEHOLDER
		WindUp = 0.5, -- PLACEHOLDER (W-037)
		HopSpeed = 36,
		Radius = 15, -- PLACEHOLDER
		Carry = { Time = 1.2, Rise = 9, Orbit = 4, Spin = 5, Pull = 5, Ragdoll = 1.25, Throw = 34, ThrowUp = 16 }, -- PLACEHOLDER
		Knockback = { Push = 40, Up = 26, Ragdoll = 1.25, Tumble = "Spin", PushTime = 0 }, -- (when it can't carry)
		Reaction = "Frozen",
		EdgeForce = 0.55,
	},
	-- Blizzard Beam (Beam + Frost + Wind): a held gale of driving snow blasted from the palm. New behaviour: snow
	-- blown off the beam settles on everyone standing within Drift.Radius studs of it, slowing them too, not just the
	-- body it strikes (option Drift, Forms/Beam.luau).
	BlizzardBeam = {
		DisplayName = "Blizzard Beam",
		Icon = "🌨️",
		Category = "Attack",
		Form = "Beam",
		Source = "RightHand",
		Pose = "BlizzardBeam",
		Element = "Blizzard",
		Effect = "StrongSlow",
		Cooldown = 10, -- PLACEHOLDER (W-029)
		Damage = 3, -- per beam tick, + Strong Slow. PLACEHOLDER
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		BeamTime = 1.5, -- seconds held (the design's "~1.5 s")
		Ticks = 6,
		Range = 55,
		Radius = 1.6,
		Drift = { Radius = 5, Every = 1 }, -- PLACEHOLDER
		Knockback = { Push = 18, Up = 2, Ragdoll = 0, Tumble = "Blast", PushTime = 0.12 }, -- the gale shoves
		Reaction = "Frozen",
	},
	-- Blizzard Orb (Frost + Orb + Wind): a slow, big ball of whirling storm (Bolt Form, Look Orb, Explode). New
	-- behaviour: while it rolls along, it drags standing bodies within Suck.Radius in toward it and slows them, then
	-- bursts (option Suck, Forms/Bolt.luau).
	BlizzardOrb = {
		DisplayName = "Blizzard Orb",
		Icon = "🌨️",
		Category = "Attack",
		Form = "Bolt",
		Source = "BothHands",
		Look = "Orb",
		Pose = "BlizzardOrb",
		Element = "Blizzard",
		Effect = "StrongSlow",
		Cooldown = 10, -- PLACEHOLDER (W-029)
		Damage = 14, -- at the centre of the blast, + Strong Slow. PLACEHOLDER
		WindUp = 0.55, -- PLACEHOLDER (W-037)
		Speed = 32, -- slow. PLACEHOLDER
		Range = 100,
		HitRadius = 3.2, -- PLACEHOLDER
		Explode = { Radius = 11, EdgeForce = 0.45 }, -- PLACEHOLDER
		Suck = { Radius = 12, Pull = 14, Every = 1 }, -- studs, studs/s, s. PLACEHOLDER
		Knockback = { Push = 50, Up = 30, Ragdoll = 1.25, Tumble = "Spin", PushTime = 0 },
		Reaction = "Frozen",
	},
	-- Blizzard Wall (Frost + Wall + Wind): a wall of driving snow whirled up out of the ground; it slides forward
	-- (W-039) and collapses the instant it stops (W-046). Touching it slows heavily. New behaviour: where it collapses
	-- the snow lies as a deep drift for Crash.Spill.Time s; wading through it keeps you slowed (Crash.Spill,
	-- Forms/MoltenSpill.luau).
	BlizzardWall = {
		DisplayName = "Blizzard Wall",
		Icon = "🌨️",
		Category = "Attack",
		Form = "Wall",
		Source = "Ground",
		Pose = "BlizzardWall",
		Element = "Blizzard",
		Effect = "StrongSlow",
		TouchEffects = { "StrongSlow" }, -- anyone touching the wall
		Advance = { Speed = 15, Time = 1.2, Shove = 1.5, Up = 6, Damage = 6 }, -- PLACEHOLDER
		Crash = {
			Fall = 0.3, -- PLACEHOLDER
			Reach = 8, -- PLACEHOLDER
			Damage = 10, -- PLACEHOLDER
			Push = 36,
			Up = 18,
			Ragdoll = 1,
			Tumble = "Spin",
			Spill = { Time = 3.5, Every = 1, Effect = "StrongSlow" }, -- the snowdrift. PLACEHOLDER
		},
		Cooldown = 9, -- PLACEHOLDER (W-029); counted from when the wall falls
		Damage = 0,
		WindUp = 0.4, -- PLACEHOLDER (W-037)
		Duration = 4, -- (a sliding wall falls when it stops: Advance.Time)
		Distance = 7,
		Width = 15, -- PLACEHOLDER
		Height = 9, -- PLACEHOLDER
		Thickness = 1.6,
		TouchRange = 2,
		EffectEvery = 1,
	},
	-- Blizzard Hook (Frost + Hook + Wind): a hooked claw of packed ice on a rope of whirling wind (Bolt Form, Look Hook,
	-- Pull) drags the target to a stop StopAt studs in front of the caster. New behaviour: the caught body is wrapped
	-- in its own small snowstorm for Whiteout.Time s, which keeps slowing it and whoever comes within Whiteout.Radius of
	-- it (option Whiteout, Forms/Whiteout.luau).
	BlizzardHook = {
		DisplayName = "Blizzard Hook",
		Icon = "🌨️",
		Category = "Attack",
		Form = "Bolt",
		Source = "RightHand",
		Look = "Hook",
		Pose = "BlizzardHook",
		Element = "Blizzard",
		Effect = "StrongSlow",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		Damage = 6, -- PLACEHOLDER
		WindUp = 0.3, -- PLACEHOLDER (W-037)
		Speed = 130, -- PLACEHOLDER
		Range = 55,
		HitRadius = 1.9,
		Pull = { StopAt = 6 }, -- stops 6 studs in front of the caster, never on him (W-046)
		Whiteout = { Time = 3.5, Every = 1, Radius = 5 }, -- PLACEHOLDER
		Knockback = { Push = 70, Up = 4, Ragdoll = 0, Tumble = "Blast", PushTime = 0.4 }, -- pull speed; stays standing
		Reaction = "Yank",
	},
	-- Blizzard Dash (Dash + Frost + Wind): the caster is blown forward inside a gust of driving snow, hitting anyone in
	-- the path. New behaviour: a lane of driving snow keeps blowing along the path for Trail.Time s and slows heavily
	-- whoever stands in it (Trail with Effect, Forms/Dash.luau).
	BlizzardDash = {
		DisplayName = "Blizzard Dash",
		Icon = "🌨️",
		Category = "Attack",
		Form = "Dash",
		Source = "Feet",
		Pose = "BlizzardDash",
		Element = "Blizzard",
		Effect = "StrongSlow",
		Cooldown = 8, -- PLACEHOLDER (W-029)
		Damage = 9, -- PLACEHOLDER
		WindUp = 0.25, -- PLACEHOLDER (W-037)
		Distance = 28, -- PLACEHOLDER
		DashTime = 0.3,
		HitRadius = 4.5,
		Trail = { Kind = "Snow", Effect = "StrongSlow", Time = 3.5, Width = 6, Every = 1 }, -- PLACEHOLDER
		Knockback = { Push = 45, Up = 18, Ragdoll = 1.25, Tumble = "Spin", PushTime = 0 },
		Reaction = "Frozen",
	},
	-- ===== Epic wave 3: Glacier =====
	-- Glacier (Frost + Earth: "huge ice spikes burst from the ground", Launch + Slow) carried into each Form (Wizard
	-- Combo Spells §6: the Form's shape with Glacier's look and effects; W-048: + one new behaviour from Glacier's own
	-- eruption). Each Form makes the spikes burst its own way: one giant spike where the bolt struck (AfterBurst), a
	-- row racing out under the beam when it ends (Spikes, new: Forms/GlacierSpikes.luau), a crown of spikes and a
	-- frozen field where the orb bursts (Explode + Linger Slow), a wall of spikes that launches whoever it bursts up
	-- under (RiseHit) and bursts outward as it stops (Crash.Burst), giant icicles hunting bodies in the circle (Seek),
	-- spikes erupting under the hooked body (Splatter), spikes chasing the dash along its path (Spikes "trail").
	-- All are PROPOSALS for the owner. Looks: Fx/<id>.luau with the family's shared pieces in Fx/GlacierKit.luau
	-- (glacier ice: blue-white and see-through, rock and dirt thrown up at the foot). Every number is a PLACEHOLDER
	-- (W-015); cooldowns 5-10 s (W-029). Launch = Effects.Launch's Up on top.
	-- Glacier Bolt (Bolt + Frost + Earth): a spearhead of glacier ice thrown from the palm. New behaviour: where it
	-- strikes, the ground frosts and trembles for AfterBurst.Delay s (the warning), then ONE giant glacier spike bursts
	-- up there, launching the others standing on it (option AfterBurst, Forms/AfterBurst.luau).
	GlacierBolt = {
		DisplayName = "Glacier Bolt",
		Icon = "🏔️",
		Category = "Attack",
		Form = "Bolt",
		Source = "RightHand",
		Pose = "GlacierBolt",
		Element = "Glacier",
		Effect = "Launch",
		ExtraEffects = { "Slow" },
		Cooldown = 8, -- PLACEHOLDER (W-029)
		Damage = 11, -- PLACEHOLDER
		WindUp = 0.4, -- PLACEHOLDER (W-037)
		Speed = 140, -- fast but dodgeable. PLACEHOLDER
		Range = 170,
		HitRadius = 2,
		AfterBurst = {
			Delay = 0.45, -- the ground frosts and trembles before the spike bursts (dodgeable). PLACEHOLDER
			Radius = 5.5, -- PLACEHOLDER
			Damage = 7, -- PLACEHOLDER
			Knock = { Push = 6, Up = 34, Ragdoll = 1.25, Tumble = "Flip", PushTime = 0 }, -- + Launch
		},
		Knockback = { Push = 30, Up = 24, Ragdoll = 1.25, Tumble = "Flip", PushTime = 0 }, -- + Launch
		Reaction = "Frozen",
	},
	-- Glacier Beam (Beam + Frost + Earth): a freezing torrent of ice blasted from both palms, frosting the ground
	-- under it. New behaviour: when the beam ends, a row of glacier spikes bursts up along the ground under its whole
	-- length, racing out from the caster, launching whoever stands on the line (option Spikes, new:
	-- Forms/GlacierSpikes.luau; never the caster).
	GlacierBeam = {
		DisplayName = "Glacier Beam",
		Icon = "🏔️",
		Category = "Attack",
		Form = "Beam",
		Source = "BothHands",
		Pose = "GlacierBeam",
		Element = "Glacier",
		Effect = "Launch",
		ExtraEffects = { "Slow" },
		Cooldown = 10, -- PLACEHOLDER (W-029)
		Damage = 3, -- per beam tick. PLACEHOLDER
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		BeamTime = 1.5, -- seconds held (the design's "~1.5 s")
		Ticks = 6,
		Range = 55,
		Radius = 1.6,
		Spikes = {
			Start = 5, -- studs ahead of the hands where the row starts (never on the caster). PLACEHOLDER
			Spacing = 5, -- studs between spike clusters. PLACEHOLDER
			Count = 10, -- at most. PLACEHOLDER
			Delay = 0.3, -- seconds after the beam ends the first one bursts (the frost line is the warning). PLACEHOLDER
			Gap = 0.06, -- seconds between one cluster and the next (the row races out). PLACEHOLDER
			Reach = 3, -- studs round each cluster that are launched. PLACEHOLDER
			Damage = 7, -- PLACEHOLDER
			Knock = { Push = 8, Up = 30, Ragdoll = 1.25, Tumble = "Flip", PushTime = 0 }, -- + Launch
		},
		Knockback = { Push = 12, Up = 2, Ragdoll = 0, Tumble = "Blast", PushTime = 0.1 },
		Reaction = "Frozen",
	},
	-- Glacier Orb (Orb + Frost + Earth): a slow, heavy boulder of glacier ice bristling with spikes, heaved with both
	-- hands (Bolt Form, Look Orb, Explode). It bursts into a crown of glacier spikes thrusting out of the ground. New
	-- behaviour: the burst leaves a frozen field for Linger.Duration s that slows whoever stands on it (Explode +
	-- Linger, Forms/Linger.luau).
	GlacierOrb = {
		DisplayName = "Glacier Orb",
		Icon = "🏔️",
		Category = "Attack",
		Form = "Bolt",
		Source = "BothHands",
		Look = "Orb",
		Pose = "GlacierOrb",
		Element = "Glacier",
		Effect = "Launch",
		ExtraEffects = { "Slow" },
		Cooldown = 9, -- PLACEHOLDER (W-029)
		Damage = 13, -- at the centre of the blast. PLACEHOLDER
		WindUp = 0.5, -- PLACEHOLDER (W-037)
		Speed = 38, -- slow. PLACEHOLDER
		Range = 110,
		HitRadius = 3.2, -- a big boulder. PLACEHOLDER
		Explode = { Radius = 11, EdgeForce = 0.45 }, -- PLACEHOLDER
		Linger = { Radius = 8, Height = 5, Duration = 3.5, Every = 1, Effect = "Slow" }, -- the frozen field. PLACEHOLDER
		Knockback = { Push = 38, Up = 30, Ragdoll = 1.5, Tumble = "Flip", PushTime = 0 }, -- + Launch
		Reaction = "Frozen",
	},
	-- Glacier Wall (Frost + Wall + Earth): a rampart of glacier spikes bursts out of the ground, slides forward (W-039,
	-- shoving whoever it runs into; touching it slows) and the instant it stops (W-046) it bursts apart outward
	-- (Crash.Burst). New behaviour: whoever stands where the spikes burst up is launched (RiseHit, like Stone Wall).
	GlacierWall = {
		DisplayName = "Glacier Wall",
		Icon = "🏔️",
		Category = "Attack",
		Form = "Wall",
		Source = "Ground",
		Pose = "GlacierWall",
		Element = "Glacier",
		Effect = "Launch", -- the rise (RiseHit) and the crash (StatusService.shapeHit)
		ExtraEffects = { "Slow" },
		RiseHit = true,
		TouchEffects = { "Slow" }, -- anyone touching the ice
		Advance = { Speed = 14, Time = 1.2, Shove = 1.5, Up = 6, Damage = 6 }, -- PLACEHOLDER
		Crash = { Fall = 0.2, Burst = 9, Damage = 11, Push = 14, Up = 36, Ragdoll = 1.5, Tumble = "Flip" }, -- PLACEHOLDER
		Cooldown = 10, -- PLACEHOLDER (W-029); counted from when the wall goes
		Damage = 7, -- only on the rise. PLACEHOLDER
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		Duration = 4, -- (a sliding wall bursts when it stops: Advance.Time)
		Distance = 7,
		Width = 14, -- PLACEHOLDER
		Height = 9, -- PLACEHOLDER
		Thickness = 2,
		TouchRange = 2,
		EffectEvery = 1,
		Knockback = { Push = 14, Up = 26, Ragdoll = 1.25, Tumble = "Flip", PushTime = 0 }, -- the rise. + Launch
		Reaction = "Frozen",
	},
	-- Glacier Rain (Frost + Rain + Earth): a freezing haze gathers over the aimed circle and frost spreads under it
	-- (the warning), then giant icicles crash down out of it one after another; each drives into the ground and a ring
	-- of glacier spikes bursts up round it. New behaviour: each icicle has a Seek.Chance to hunt the body nearest its
	-- spot inside the circle (option Seek, Forms/SeekRain.luau).
	GlacierRain = {
		DisplayName = "Glacier Rain",
		Icon = "🏔️",
		Category = "Attack",
		Form = "Rain",
		Source = "BothHands",
		Pose = "GlacierRain",
		Element = "Glacier",
		Effect = "Launch",
		ExtraEffects = { "Slow" },
		Cooldown = 10, -- PLACEHOLDER (W-029)
		Damage = 8, -- per icicle. PLACEHOLDER
		WindUp = 0.55, -- PLACEHOLDER (W-037)
		Range = 75,
		Warning = 1.0, -- PLACEHOLDER
		Radius = 10, -- PLACEHOLDER
		Drops = 5, -- PLACEHOLDER
		DropGap = 0.3,
		FallTime = 0, -- the server hits as the icicle lands (the look drops it in ~0.1 s)
		DropRadius = 3.5, -- PLACEHOLDER
		MaxHitsEach = 1, -- Launch knocks you down: the down-shield covers the rest
		Seek = { Chance = 0.6, Reach = 1.5 }, -- PLACEHOLDER
		Knockback = { Push = 10, Up = 30, Ragdoll = 1.25, Tumble = "Flip", PushTime = 0 }, -- + Launch
		Reaction = "Frozen",
	},
	-- Glacier Hook (Frost + Hook + Earth): a claw of glacier ice on a frozen line drags the target to a stop
	-- Pull.StopAt studs in front of the caster. New behaviour: where it catches, glacier spikes burst up out of the
	-- ground under the victim (tearing them loose), throwing up those right next to them (option Splatter,
	-- Forms/Splatter.luau).
	GlacierHook = {
		DisplayName = "Glacier Hook",
		Icon = "🪝",
		Category = "Attack",
		Form = "Bolt",
		Source = "RightHand",
		Look = "Hook",
		Pose = "GlacierHook",
		Element = "Glacier",
		Effect = "Launch", -- pulled in and thrown up (as Earth's hook)
		ExtraEffects = { "Slow" },
		Cooldown = 9, -- PLACEHOLDER (W-029)
		Damage = 7, -- PLACEHOLDER
		WindUp = 0.3, -- PLACEHOLDER (W-037)
		Speed = 135, -- PLACEHOLDER
		Range = 55,
		HitRadius = 1.8,
		Pull = { StopAt = 6 }, -- stops 6 studs in front of the caster, never on him
		Splatter = { Radius = 6, Damage = 5, Push = 8, Up = 34 }, -- the spikes round the catch. PLACEHOLDER
		Knockback = { Push = 70, Up = 4, Ragdoll = 0, Tumble = "Blast", PushTime = 0.4 }, -- pull speed
		Reaction = "Yank",
	},
	-- Glacier Dash (Dash + Frost + Earth): the caster skates forward over a sheet of ice that freezes under his feet,
	-- hitting anyone in the path. New behaviour: behind him a row of glacier spikes bursts up along the path, chasing
	-- him, launching whoever is still on it (option Spikes, Kind "trail", Forms/GlacierSpikes.luau; none within
	-- Spikes.StopShort studs of where he stops).
	GlacierDash = {
		DisplayName = "Glacier Dash",
		Icon = "🏔️",
		Category = "Attack",
		Form = "Dash",
		Source = "Feet",
		Pose = "GlacierDash",
		Element = "Glacier",
		Effect = "Launch",
		ExtraEffects = { "Slow" },
		Cooldown = 8, -- PLACEHOLDER (W-029)
		Damage = 8, -- anyone the path touches. PLACEHOLDER
		WindUp = 0.3, -- PLACEHOLDER (W-037)
		Distance = 30, -- PLACEHOLDER
		DashTime = 0.3,
		HitRadius = 4,
		Spikes = {
			Spacing = 4.5, -- studs between spike clusters. PLACEHOLDER
			Count = 7, -- at most. PLACEHOLDER
			StopShort = 5, -- studs before where he stops with no spikes (nothing bursts up on the caster). PLACEHOLDER
			Delay = 0.08, -- seconds after he lands the first one bursts (at the start of the path). PLACEHOLDER
			Gap = 0.05, -- the row chases him. PLACEHOLDER
			Reach = 3, -- PLACEHOLDER
			Damage = 6, -- PLACEHOLDER
			Knock = { Push = 6, Up = 30, Ragdoll = 1.25, Tumble = "Flip", PushTime = 0 }, -- + Launch
		},
		Knockback = { Push = 40, Up = 12, Ragdoll = 0, Tumble = "Blast", PushTime = 0.2 },
		Reaction = "Frozen",
	},
	-- ===== Epic wave 3: Freeze =====
	-- Freeze (Frost + Water) + each Form (Wizard Combo Spells §6: the Form's shape with Freeze's look and effect,
	-- Freeze, as the Rare Freeze: "the target is frozen solid in a block of ice"; W-048: + one new behaviour carried
	-- over from Freeze). The Freeze itself is untouched: StatusService anchors the body for Effects.Freeze.Time, then
	-- it can't be frozen again for Effects.Freeze.Immune (a frozen or immune body still takes the hit). Every frozen
	-- body shows the game's Freeze look (Fx/Freeze.luau, W-041: jagged crystals, never a block). Knockbacks are small
	-- shoves with no ragdoll (a ragdolled body can't be frozen, and the freeze stops the shove anyway). The new
	-- behaviours are varied and all PROPOSALS for the owner: a shatter (Bolt: AfterBurst Follow), a racing freeze front
	-- (Slam: RingSpeed), the freeze jumping on (Beam: Chain), a frozen puddle (Orb: Explode + Linger Freeze), hunting
	-- icicles (Rain: Seek), the frozen body dragged in ice and all, bowling into others (Hook: IceDrag, new,
	-- Forms/IceDrag.luau), a frozen streak (Dash: Trail Effect Freeze). Looks: Fx/<id>.luau with the family's shared
	-- pieces in Fx/FreezeKit.luau. Every number is a PLACEHOLDER (W-015); cooldowns 5-10 s (W-029).
	-- Freeze Bolt (Bolt + Frost + Water): a dart of freezing water hardening into ice as it flies. New behaviour: the
	-- body it freezes shatters when the freeze ends: its crystals burst off into flying shards that hit and freeze those
	-- standing next to it (AfterBurst with Follow, its Delay = the freeze's time; a bolt that hit the ground shatters
	-- its frozen splash there).
	FreezeBolt = {
		DisplayName = "Freeze Bolt",
		Icon = "🧊",
		Category = "Attack",
		Form = "Bolt",
		Source = "RightHand",
		Pose = "FreezeBolt",
		Element = "Freeze",
		Effect = "Freeze",
		Cooldown = 8, -- PLACEHOLDER (W-029)
		Damage = 10, -- PLACEHOLDER
		WindUp = 0.4, -- PLACEHOLDER (W-037)
		Speed = 140, -- fast but dodgeable. PLACEHOLDER
		Range = 160,
		HitRadius = 1.8,
		AfterBurst = {
			Delay = Spells.Effects.Freeze.Time, -- the shatter comes as the freeze ends
			Follow = true, -- it bursts from the frozen body itself (which it never hits again)
			Radius = 7, -- PLACEHOLDER
			Damage = 6, -- PLACEHOLDER
			Knock = { Push = 14, Up = 6, Ragdoll = 0, Tumble = "Blast", PushTime = 0.12 },
		},
		Knockback = { Push = 10, Up = 2, Ragdoll = 0, Tumble = "Blast", PushTime = 0.1 },
		Reaction = "Frozen",
	},
	-- Freeze Slam (Frost + Slam + Water): the caster slams both palms down and a sheet of water floods out over the
	-- floor, flash-freezing as it goes. New behaviour: the freezing front RACES OUT (option RingSpeed, Forms/Slam.luau):
	-- each body is frozen the moment the ice reaches it (dodgeable at the edge).
	FreezeSlam = {
		DisplayName = "Freeze Slam",
		Icon = "🧊",
		Category = "Attack",
		Form = "Slam",
		Source = "Ground",
		Pose = "FreezeSlam",
		Element = "Freeze",
		Effect = "Freeze",
		Cooldown = 10, -- PLACEHOLDER (W-029)
		Damage = 10, -- PLACEHOLDER
		WindUp = 0.55, -- PLACEHOLDER (W-037)
		HopSpeed = 38,
		Radius = 15, -- PLACEHOLDER
		RingSpeed = 22, -- studs/s the freezing front races out (0.7 s to the edge). PLACEHOLDER
		Knockback = { Push = 10, Up = 4, Ragdoll = 0, Tumble = "Blast", PushTime = 0.1 },
		Reaction = "Frozen",
		EdgeForce = 0.5,
	},
	-- Freeze Beam (Beam + Frost + Water): a jet of freezing water from both palms that turns to ice where it lands.
	-- New behaviour: from a body the beam freezes, the frost creeps on along the floor to the nearest other body within
	-- Chain.Reach and freezes it too (option Chain, Forms/Chain.luau; at most once every Chain.Every s).
	FreezeBeam = {
		DisplayName = "Freeze Beam",
		Icon = "🧊",
		Category = "Attack",
		Form = "Beam",
		Source = "BothHands",
		Pose = "FreezeBeam",
		Element = "Freeze",
		Effect = "Freeze",
		Cooldown = 10, -- PLACEHOLDER (W-029)
		Damage = 3, -- per beam tick. PLACEHOLDER
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		BeamTime = 1.5, -- seconds held (the design's "~1.5 s")
		Ticks = 6,
		Range = 55,
		Radius = 1.6,
		Chain = { Every = 0.75, Jumps = 1, Reach = 12, JumpDelay = 0.25, Damage = 5, Falloff = 1 }, -- PLACEHOLDER
		Knockback = { Push = 6, Up = 1, Ragdoll = 0, Tumble = "Blast", PushTime = 0.1 },
		Reaction = "Frozen",
	},
	-- Freeze Orb (Orb + Frost + Water): a slow, heavy globe of freezing water with ice crusting over it; it bursts in
	-- a freezing splash. New behaviour: the splash leaves a FROZEN PUDDLE on the ground for Linger.Duration s that
	-- freezes whoever steps in (Explode + Linger with Effect Freeze, Forms/Linger.luau; Freeze's own immunity means a
	-- body can't be kept frozen: it gets Effects.Freeze.Immune s to walk out).
	FreezeOrb = {
		DisplayName = "Freeze Orb",
		Icon = "🧊",
		Category = "Attack",
		Form = "Bolt",
		Source = "BothHands",
		Look = "Orb",
		Pose = "FreezeOrb",
		Element = "Freeze",
		Effect = "Freeze",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		Damage = 12, -- at the centre of the blast. PLACEHOLDER
		WindUp = 0.5, -- PLACEHOLDER (W-037)
		Speed = 42, -- slow. PLACEHOLDER
		Range = 110,
		HitRadius = 3, -- a big ball. PLACEHOLDER
		Explode = { Radius = 10, EdgeForce = 0.45 }, -- PLACEHOLDER
		Linger = { Radius = 7, Height = 4, Duration = 4, Every = 0.4, Effect = "Freeze" }, -- the frozen puddle. PLACEHOLDER
		Knockback = { Push = 12, Up = 4, Ragdoll = 0, Tumble = "Blast", PushTime = 0.1 },
		Reaction = "Frozen",
	},
	-- Freeze Rain (Frost + Rain + Water): a freezing cloud gathers over the aimed circle (the warning), then icicles
	-- spear down out of it one after another, freezing whoever they strike. New behaviour: each icicle has a
	-- Seek.Chance to drop right onto the body nearest its spot inside the circle (option Seek, Forms/SeekRain.luau).
	FreezeRain = {
		DisplayName = "Freeze Rain",
		Icon = "🧊",
		Category = "Attack",
		Form = "Rain",
		Source = "BothHands",
		Pose = "FreezeRain",
		Element = "Freeze",
		Effect = "Freeze",
		Cooldown = 10, -- PLACEHOLDER (W-029)
		Damage = 8, -- per icicle. PLACEHOLDER
		WindUp = 0.55, -- PLACEHOLDER (W-037)
		Range = 75,
		Warning = 1.0, -- PLACEHOLDER
		Radius = 10, -- PLACEHOLDER
		Drops = 7, -- PLACEHOLDER
		DropGap = 0.22,
		FallTime = 0, -- an icicle spears down at once (drawn falling in a tenth of a second)
		DropRadius = 3, -- PLACEHOLDER
		MaxHitsEach = 2, -- (a frozen body can't be re-frozen until Effects.Freeze.Immune has passed)
		Seek = { Chance = 0.5, Reach = 1.5 }, -- PLACEHOLDER
		Knockback = { Push = 6, Up = 0, Ragdoll = 0, Tumble = "Blast", PushTime = 0.1 },
		Reaction = "Frozen",
	},
	-- Freeze Hook (Frost + Hook + Water): a claw of ice on a rope of freezing water. The catch freezes the body where it
	-- stands, so the hook can't shove it: the frozen body is DRAGGED in, crystals and all, to a stop Pull.StopAt
	-- studs in front of the caster (option IceDrag, new, Forms/IceDrag.luau; the drag ends before the freeze does). New
	-- behaviour: the sliding block bowls into anyone in its way, hitting and freezing them (IceDrag.Bump).
	FreezeHook = {
		DisplayName = "Freeze Hook",
		Icon = "🪝",
		Category = "Attack",
		Form = "Bolt",
		Source = "RightHand",
		Look = "Hook",
		Pose = "FreezeHook",
		Element = "Freeze",
		Effect = "Freeze",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		Damage = 7, -- PLACEHOLDER
		WindUp = 0.3, -- PLACEHOLDER (W-037)
		Speed = 135, -- PLACEHOLDER
		Range = 55,
		HitRadius = 1.8,
		Pull = { StopAt = 6 }, -- stops 6 studs in front of the caster, never on him
		IceDrag = { Speed = 45, Bump = 3.5, Damage = 5, Push = 14 }, -- PLACEHOLDER
		-- (the pull's shove: only moves a body that wasn't frozen; PushTime also holds the rope while it drags)
		Knockback = { Push = 50, Up = 4, Ragdoll = 0, Tumble = "Blast", PushTime = 1.1 },
		Reaction = "Yank",
	},
	-- Freeze Dash (Frost + Dash + Water): the caster skims forward on a rush of water that freezes under him, freezing
	-- anyone in the path. New behaviour: the path stays a FROZEN STREAK for Trail.Time s; stepping on it freezes you
	-- (Trail with Effect Freeze, Forms/Dash.luau; Freeze's immunity gives a frozen body time to step off).
	FreezeDash = {
		DisplayName = "Freeze Dash",
		Icon = "🧊",
		Category = "Attack",
		Form = "Dash",
		Source = "Feet",
		Pose = "FreezeDash",
		Element = "Freeze",
		Effect = "Freeze",
		Cooldown = 8, -- PLACEHOLDER (W-029)
		Damage = 8, -- anyone the path touches. PLACEHOLDER
		WindUp = 0.3, -- PLACEHOLDER (W-037)
		Distance = 30, -- PLACEHOLDER
		DashTime = 0.3,
		HitRadius = 4.5,
		Trail = { Kind = "Freeze", Effect = "Freeze", Time = 3.5, Width = 4, Every = 0.4 }, -- PLACEHOLDER
		Knockback = { Push = 12, Up = 4, Ragdoll = 0, Tumble = "Blast", PushTime = 0.1 },
		Reaction = "Frozen",
	},
	-- ===== Epic wave 3: Frostbite =====
	-- Frostbite (Frost + Shadow, "a cold dark mist that hurts more the longer you stay"; Slow + Blind) + each Form
	-- (Wizard Combo Spells §6: the Form's shape with the Reaction's look and effects; W-048: plus one new behaviour from
	-- the Reaction). Every new behaviour reuses the Rare's own mechanic (Forms/IceField "Mist": Damage + Ramp x bites
	-- already taken in a row, at most MaxDamage, reset when you get away; the Rare's numbers 1 / 1 / 5 every 0.5 s),
	-- carried into each shape in a different way: a mist that clings to the struck body (Bolt), the cold hanging round
	-- the caster (Slam), a beam that bites harder the longer it holds you (Beam), a mist standing where the orb burst
	-- (Orb), a bank of mist that keeps rolling forward after the wall falls (Wall), shards that bite harder the longer
	-- you stand in the circle (Rain), a slow cold reel that bites as it drags (Hook), a strip of mist on the path
	-- (Dash). All in Forms/FrostbiteMist.luau (options Mist, Ramp, Reel.Bite). Looks: Fx/<spell id>.luau + the shared
	-- Fx/FrostbiteKit.luau. Every number is a PLACEHOLDER (W-015), copied from the Rare and the Dark Flame Epics;
	-- cooldowns 5-10 s (W-029). The new behaviours are PROPOSALS for the owner to approve.
	-- Frostbite Bolt (Bolt + Frost + Shadow): a fast knot of cold darkness with a pale ice edge. New behaviour: the mist
	-- CLINGS to the body it strikes for Mist.Duration s and moves with it; every Mist.Every s it bites everyone within
	-- Mist.Radius of that body (the struck body too), harder the longer they stay in it (option Mist, Shape "cling").
	-- On the ground it stays on the spot. A shove, not a knock-down, so the mist can bite (a downed body can't be).
	FrostbiteBolt = {
		DisplayName = "Frostbite Bolt",
		Icon = "🥶",
		Category = "Attack",
		Form = "Bolt",
		Source = "RightHand",
		Pose = "FrostbiteBolt",
		Element = "Frostbite",
		Effect = "Slow",
		ExtraEffects = { "Blind" },
		Cooldown = 8, -- PLACEHOLDER (W-029)
		Damage = 10, -- PLACEHOLDER
		WindUp = 0.4, -- PLACEHOLDER (W-037)
		Speed = 145, -- fast but dodgeable. PLACEHOLDER
		Range = 160,
		HitRadius = 2,
		Mist = {
			Shape = "cling",
			Radius = 4,
			Height = 8,
			Duration = 3,
			Every = 0.5,
			Damage = 1,
			Ramp = 1,
			MaxDamage = 5,
		}, -- PLACEHOLDER
		Knockback = { Push = 30, Up = 8, Ragdoll = 0, Tumble = "Blast", PushTime = 0.15 },
		Reaction = "Frozen",
	},
	-- Frostbite Slam (Frost + Shadow + Slam): both fists driven into the floor; a freezing dark mist blasts out over the
	-- circle. New behaviour: the cold CLINGS ROUND THE CASTER for Mist.Duration s and moves with him; anyone within
	-- Mist.Radius of him is bitten every Mist.Every s, harder the longer they stay near (option Mist, Shape "aura").
	FrostbiteSlam = {
		DisplayName = "Frostbite Slam",
		Icon = "🥶",
		Category = "Attack",
		Form = "Slam",
		Source = "Ground",
		Pose = "FrostbiteSlam",
		Element = "Frostbite",
		Effect = "Slow",
		ExtraEffects = { "Blind" },
		Cooldown = 10, -- PLACEHOLDER (W-029)
		Damage = 12, -- PLACEHOLDER
		WindUp = 0.55, -- PLACEHOLDER (W-037)
		HopSpeed = 38,
		Radius = 16, -- PLACEHOLDER
		Mist = {
			Shape = "aura",
			Radius = 8,
			Height = 8,
			Duration = 4,
			Every = 0.5,
			Damage = 1,
			Ramp = 1,
			MaxDamage = 5,
		}, -- PLACEHOLDER
		Knockback = { Push = 38, Up = 34, Ragdoll = 1.25, Tumble = "Flip", PushTime = 0 },
		Reaction = "Frozen",
		EdgeForce = 0.55,
	},
	-- Frostbite Beam (Beam + Frost + Shadow): a stream of cold darkness on a pale ice core, pushed out from both palms.
	-- New behaviour: the longer it HOLDS the same body, the harder it bites: Damage + Ramp x ticks already held, at most
	-- MaxDamage; losing the body starts the count again (option Ramp on Forms/Beam.luau). A small shove per tick, so
	-- the body stays on the beam if it doesn't move.
	FrostbiteBeam = {
		DisplayName = "Frostbite Beam",
		Icon = "🥶",
		Category = "Attack",
		Form = "Beam",
		Source = "BothHands",
		Pose = "FrostbiteBeam",
		Element = "Frostbite",
		Effect = "Slow",
		ExtraEffects = { "Blind" },
		Cooldown = 10, -- PLACEHOLDER (W-029)
		Damage = 3, -- the first tick on a body. PLACEHOLDER
		Ramp = 1, -- + this much for every tick it has already held that body. PLACEHOLDER
		MaxDamage = 7, -- most one tick can do. PLACEHOLDER
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		BeamTime = 1.5, -- seconds held (the design's "~1.5 s")
		Ticks = 6,
		Range = 52,
		Radius = 1.6,
		Knockback = { Push = 8, Up = 1, Ragdoll = 0, Tumble = "Blast", PushTime = 0.1 }, -- a small shove per tick
		Reaction = "Frozen",
	},
	-- Frostbite Orb (Orb + Frost + Shadow): a slow, swollen ball of churning cold darkness heaved with both hands; it
	-- bursts on impact (Explode). New behaviour: the Rare's mist STANDS where it burst for Mist.Duration s and bites
	-- whoever stays in it, harder the longer they stay (option Mist, Shape "cloud"). The blast shoves rather than
	-- knocks down, so the mist can bite.
	FrostbiteOrb = {
		DisplayName = "Frostbite Orb",
		Icon = "🥶",
		Category = "Attack",
		Form = "Bolt",
		Source = "BothHands",
		Look = "Orb",
		Pose = "FrostbiteOrb",
		Element = "Frostbite",
		Effect = "Slow",
		ExtraEffects = { "Blind" },
		Cooldown = 9, -- PLACEHOLDER (W-029)
		Damage = 13, -- at the centre of the blast. PLACEHOLDER
		WindUp = 0.5, -- PLACEHOLDER (W-037)
		Speed = 42, -- slow. PLACEHOLDER
		Range = 110,
		HitRadius = 3, -- a big ball. PLACEHOLDER
		Explode = { Radius = 10, EdgeForce = 0.45 }, -- PLACEHOLDER
		Mist = {
			Shape = "cloud",
			Radius = 8,
			Height = 8,
			Duration = 4,
			Every = 0.5,
			Damage = 1,
			Ramp = 1,
			MaxDamage = 5,
		}, -- PLACEHOLDER
		Knockback = { Push = 30, Up = 14, Ragdoll = 0, Tumble = "Blast", PushTime = 0.15 },
		Reaction = "Frozen",
	},
	-- Frostbite Wall (Frost + Shadow + Wall): a wall of dark ice spires wrapped in cold dark mist rises, slides forward
	-- (W-039, hurting whoever it runs into; touching it gives Slow + Blind) and crashes the instant it stops (W-046).
	-- New behaviour: it breaks into a BANK OF MIST the wall's width and Mist.Depth deep that keeps rolling forward at
	-- Mist.Drift studs/s for Mist.Duration s, biting whoever it rolls over, harder the longer they stay in it (option
	-- Mist, Shape "bank").
	FrostbiteWall = {
		DisplayName = "Frostbite Wall",
		Icon = "🥶",
		Category = "Attack",
		Form = "Wall",
		Source = "Ground",
		Pose = "FrostbiteWall",
		Element = "Frostbite",
		Effect = "Slow",
		ExtraEffects = { "Blind" }, -- (the advance and the crash)
		TouchEffects = { "Slow", "Blind" }, -- touching the wall
		Advance = { Speed = 15, Time = 1.3, Shove = 1.5, Up = 6, Damage = 7 }, -- PLACEHOLDER
		Crash = { Fall = 0.3, Reach = 8, Damage = 10, Push = 30, Up = 16, Ragdoll = 1, Tumble = "Flip" }, -- PLACEHOLDER
		Mist = {
			Shape = "bank",
			Depth = 6, -- studs deep (the wall's width wide)
			Drift = 4, -- studs/s it keeps rolling forward
			Height = 7,
			Duration = 3,
			Every = 0.5,
			Damage = 1,
			Ramp = 1,
			MaxDamage = 5,
		}, -- PLACEHOLDER
		Cooldown = 10, -- PLACEHOLDER (W-029); counted from when the wall goes
		Damage = 0,
		WindUp = 0.4, -- PLACEHOLDER (W-037)
		Duration = 4, -- (a sliding wall ends when it stops: Advance.Time)
		Distance = 7,
		Width = 15, -- PLACEHOLDER
		Height = 10, -- PLACEHOLDER
		Thickness = 2,
		TouchRange = 2,
		EffectEvery = 1,
	},
	-- Frostbite Rain (Frost + Rain + Shadow): a ring of cold dark mist turns high over the aimed circle (the warning; no
	-- cloud, so nobody is hidden), then shards of black ice drop out of it. New behaviour: each shard bites harder the
	-- longer the body it hits has STOOD IN THE CIRCLE: Damage + Ramp x (drops it has already stood through), at most
	-- MaxDamage; stepping out starts the count again (option Ramp on Forms/Rain.luau).
	FrostbiteRain = {
		DisplayName = "Frostbite Rain",
		Icon = "🥶",
		Category = "Attack",
		Form = "Rain",
		Source = "BothHands",
		Pose = "FrostbiteRain",
		Element = "Frostbite",
		Effect = "Slow",
		ExtraEffects = { "Blind" },
		Cooldown = 10, -- PLACEHOLDER (W-029)
		Damage = 5, -- a shard on someone who just stepped in. PLACEHOLDER
		Ramp = 1, -- + this much for every drop they have already stood through. PLACEHOLDER
		MaxDamage = 9, -- most one shard can do. PLACEHOLDER
		WindUp = 0.55, -- PLACEHOLDER (W-037)
		Range = 75,
		Warning = 1.0, -- PLACEHOLDER
		Radius = 10, -- PLACEHOLDER
		Drops = 8, -- PLACEHOLDER
		DropGap = 0.25,
		FallTime = 0.3,
		DropRadius = 4, -- PLACEHOLDER
		MaxHitsEach = 3, -- PLACEHOLDER
		Knockback = { Push = 12, Up = 6, Ragdoll = 0, Tumble = "Blast", PushTime = 0.12 },
		Reaction = "Frozen",
	},
	-- Frostbite Hook (Frost + Hook + Shadow): a claw of black ice on a line of cold darkness with a pale ice core. New
	-- behaviour: it reels the caught body in SLOWLY (Reel, Forms/Reel.luau; it stops Pull.StopAt studs in front of the
	-- caster, never on him), and while it drags, every Reel.Bite.Every s the cold line bites it, harder each time
	-- (option Reel.Bite): the further away you were caught, the more it hurts.
	FrostbiteHook = {
		DisplayName = "Frostbite Hook",
		Icon = "🥶",
		Category = "Attack",
		Form = "Bolt",
		Source = "RightHand",
		Look = "Hook",
		Pose = "FrostbiteHook",
		Element = "Frostbite",
		Effect = "Slow",
		ExtraEffects = { "Blind" },
		Cooldown = 9, -- PLACEHOLDER (W-029)
		Damage = 6, -- PLACEHOLDER
		WindUp = 0.3, -- PLACEHOLDER (W-037)
		Speed = 130, -- PLACEHOLDER
		Range = 55,
		HitRadius = 1.9,
		Pull = { StopAt = 6 }, -- stops 6 studs in front of the caster, never on him
		Reel = {
			Speed = 22, -- studs/s: slow, so the cold has time to bite. PLACEHOLDER
			Time = 2.6, -- the most seconds it drags
			Tick = 0.06,
			Bite = { Every = 0.4, Damage = 1, Ramp = 1, MaxDamage = 5 }, -- PLACEHOLDER
		},
		Knockback = { Push = 70, Up = 4, Ragdoll = 0, Tumble = "Blast", PushTime = 0.6 }, -- (the Reel does the moving)
		Reaction = "Yank",
	},
	-- Frostbite Dash (Dash + Frost + Shadow): the caster dissolves into a streak of cold dark mist and shoots forward,
	-- hitting everyone in the path. New behaviour: the path stays a STRIP OF MIST Mist.Width wide for Mist.Duration s
	-- that bites whoever stands in it, harder the longer they stay (option Mist, Shape "strip"). A shove aside, not a
	-- knock-down, so those hit are left standing in it.
	FrostbiteDash = {
		DisplayName = "Frostbite Dash",
		Icon = "🥶",
		Category = "Attack",
		Form = "Dash",
		Source = "Feet",
		Pose = "FrostbiteDash",
		Element = "Frostbite",
		Effect = "Slow",
		ExtraEffects = { "Blind" },
		Cooldown = 8, -- PLACEHOLDER (W-029)
		Damage = 10, -- PLACEHOLDER
		WindUp = 0.25, -- PLACEHOLDER (W-037)
		Distance = 28, -- PLACEHOLDER
		DashTime = 0.3,
		HitRadius = 4.5,
		Mist = {
			Shape = "strip",
			Width = 5,
			Height = 7,
			Duration = 3.5,
			Every = 0.5,
			Damage = 1,
			Ramp = 1,
			MaxDamage = 5,
		}, -- PLACEHOLDER
		Knockback = { Push = 20, Up = 8, Ragdoll = 0, Tumble = "Roll", PushTime = 0.15 },
		Reaction = "Frozen",
	},
	-- ===== Epic wave 4: Chain Shock =====
	-- Chain Shock (Lightning + Water) carried into each Form (Wizard Combo Spells §6: the Form's shape with Chain
	-- Shock's look and effect, Shock; W-048: + one new behaviour from Chain Shock). Chain Shock's own behaviour is
	-- "lightning that jumps between nearby players", so every spell of the family chains, each in its OWN way (option
	-- Conduct, server Forms/Conduct.luau, Conduct.Shape): jumps that grow (Bolt), a loop out of the caster and back
	-- (Slam), a charged puddle that conducts into everyone in it (Orb), a fan of arcs off the crashing wall (Wall), the
	-- hooked body as a conductor (Hook), lightning racing back down the dash path (Dash). Chain Shock Beam (the pilot)
	-- uses the Beam's Chain option. All are PROPOSALS for the owner. Every number is a PLACEHOLDER (W-015); cooldowns
	-- 5-10 s (W-029). The first hits only jolt (Ragdoll 0) so the chain can still pass through those bodies, except the
	-- Orb's blast. Looks: Fx/<id>.luau with the family's shared pieces in Fx/ChainShockKit.luau.
	-- Chain Shock Bolt (Bolt + Lightning + Water): a knot of charged water flung from the palm. New behaviour: from
	-- what it strikes (a body, or its splash on the ground) lightning jumps body to body, and every jump reaches
	-- farther and hits harder than the last (Conduct, Shape "grow": Reach x Grow^n, Damage x Rise^n).
	ChainShockBolt = {
		DisplayName = "Chain Shock Bolt",
		Icon = "🔗",
		Category = "Attack",
		Form = "Bolt",
		Source = "RightHand",
		Pose = "ChainShockBolt",
		Element = "ChainShock",
		Effect = "Shock",
		Cooldown = 7, -- PLACEHOLDER (W-029)
		Damage = 10, -- + Shock. PLACEHOLDER
		WindUp = 0.35, -- PLACEHOLDER (W-037)
		Speed = 150, -- fast but dodgeable. PLACEHOLDER
		Range = 170,
		HitRadius = 2,
		Conduct = {
			Shape = "grow",
			Jumps = 3, -- PLACEHOLDER
			Reach = 9, -- studs, the first jump. PLACEHOLDER
			Grow = 1.4, -- each jump reaches this much farther (9, 12.6, 17.6). PLACEHOLDER
			Damage = 5, -- the first jump. PLACEHOLDER
			Rise = 1.25, -- each jump hits this much harder (5, 6, 8). PLACEHOLDER
			JumpDelay = 0.14, -- PLACEHOLDER
			Knock = { Push = 12, Up = 6, Ragdoll = 0, Tumble = "Blast", PushTime = 0.1 },
		},
		Knockback = { Push = 35, Up = 12, Ragdoll = 0, Tumble = "Blast", PushTime = 0.12 }, -- a jolt
		Reaction = "Shock",
	},
	-- Chain Shock Slam (Lightning + Slam + Water): the caster drives both palms into the floor and a sheet of charged
	-- water bursts out round him. New behaviour: the current then runs out of his feet, round every body inside the
	-- circle (nearest first) and back into him, a closed loop, Laps times (Conduct, Shape "loop"; the caster is never
	-- hurt, each pass through a body is a small jolt).
	ChainShockSlam = {
		DisplayName = "Chain Shock Slam",
		Icon = "🔗",
		Category = "Attack",
		Form = "Slam",
		Source = "Ground",
		Pose = "ChainShockSlam",
		Element = "ChainShock",
		Effect = "Shock",
		Cooldown = 10, -- PLACEHOLDER (W-029)
		Damage = 10, -- PLACEHOLDER
		WindUp = 0.5, -- PLACEHOLDER (W-037)
		HopSpeed = 38,
		Radius = 15, -- PLACEHOLDER
		Knockback = { Push = 26, Up = 18, Ragdoll = 0, Tumble = "Blast", PushTime = 0.15 }, -- thrown, not downed
		Reaction = "Shock",
		EdgeForce = 0.5,
		Conduct = {
			Shape = "loop",
			Radius = 18, -- studs round the caster the loop reaches (a little past the slam: they were pushed). PLACEHOLDER
			Laps = 2, -- PLACEHOLDER
			Damage = 3, -- each pass through a body. PLACEHOLDER
			MaxBodies = 6,
			Delay = 0.2, -- after the blow. PLACEHOLDER
			LinkDelay = 0.07, -- between jumps. PLACEHOLDER
			LapDelay = 0.3, -- PLACEHOLDER
			Knock = { Push = 6, Up = 4, Ragdoll = 0, Tumble = "Blast", PushTime = 0.08 },
		},
	},
	-- Chain Shock Orb (Lightning + Orb + Water): a slow, big ball of churning charged water held between both palms and
	-- shoved forward (Bolt Form, Look Orb, Explode). New behaviour: it bursts into a wide puddle of charged water that
	-- stays Conduct.Duration s; every Conduct.Every s the puddle discharges into everyone standing in it at once
	-- (Conduct, Shape "puddle").
	ChainShockOrb = {
		DisplayName = "Chain Shock Orb",
		Icon = "🔗",
		Category = "Attack",
		Form = "Bolt",
		Source = "BothHands",
		Look = "Orb",
		Pose = "ChainShockOrb",
		Element = "ChainShock",
		Effect = "Shock",
		Cooldown = 10, -- PLACEHOLDER (W-029)
		Damage = 13, -- at the centre of the blast, + Shock. PLACEHOLDER
		WindUp = 0.55, -- PLACEHOLDER (W-037)
		Speed = 36, -- slow. PLACEHOLDER
		Range = 110,
		HitRadius = 3.2, -- PLACEHOLDER
		Explode = { Radius = 10, EdgeForce = 0.45 }, -- PLACEHOLDER
		Conduct = {
			Shape = "puddle",
			Radius = 9, -- PLACEHOLDER
			Duration = 4, -- PLACEHOLDER
			Every = 0.8, -- PLACEHOLDER
			Damage = 3, -- each discharge. PLACEHOLDER
			Knock = { Push = 4, Up = 7, Ragdoll = 0, Tumble = "Blast", PushTime = 0.08 },
		},
		Knockback = { Push = 50, Up = 30, Ragdoll = 1.25, Tumble = "Blast", PushTime = 0 },
		Reaction = "Shock",
	},
	-- Chain Shock Wall (Lightning + Wall + Water): a standing wall of charged water bursts up, slides forward (W-039,
	-- hurting whoever it runs into; touching it shocks) and the instant it stops (W-046) it crashes forward as a wave
	-- (Crash.Reach). New behaviour: as it crashes its current leaps out to up to Conduct.Arcs bodies at once that the
	-- wave did not reach, and from each of them on to one more (Conduct, Shape "fan").
	ChainShockWall = {
		DisplayName = "Chain Shock Wall",
		Icon = "🔗",
		Category = "Attack",
		Form = "Wall",
		Source = "Ground",
		Pose = "ChainShockWall",
		Element = "ChainShock",
		Effect = "Shock",
		TouchEffects = { "Shock" }, -- anyone touching the wall
		Advance = { Speed = 15, Time = 1.2, Shove = 1.5, Up = 6, Damage = 6 }, -- PLACEHOLDER
		Crash = { Fall = 0.3, Reach = 7, Damage = 10, Push = 30, Up = 16, Ragdoll = 0, Tumble = "Blast" }, -- PLACEHOLDER
		Conduct = {
			Shape = "fan",
			Delay = 0.3, -- = Crash.Fall: as the wave lands
			Reach = 22, -- studs from the wall's middle. PLACEHOLDER
			Arcs = 3, -- bodies at once. PLACEHOLDER
			Damage = 7, -- PLACEHOLDER
			JumpReach = 12, -- the one jump on from each. PLACEHOLDER
			JumpDelay = 0.12,
			Falloff = 0.7, -- the jump on hits 70 %. PLACEHOLDER
			Knock = { Push = 12, Up = 6, Ragdoll = 0, Tumble = "Blast", PushTime = 0.1 },
		},
		Cooldown = 10, -- PLACEHOLDER (W-029); counted from when the wall goes away
		Damage = 0,
		WindUp = 0.4, -- PLACEHOLDER (W-037)
		Duration = 4, -- (a sliding wall crashes when it stops: Advance.Time)
		Distance = 7,
		Width = 14, -- PLACEHOLDER
		Height = 9, -- PLACEHOLDER
		Thickness = 1.6,
		TouchRange = 2,
		EffectEvery = 1,
	},
	-- Chain Shock Hook (Hook + Lightning + Water): a knot of charged water on a crackling rope of water (Bolt Form, Look
	-- Hook, Pull) drags the target to a stop StopAt studs in front of the caster. New behaviour: the hooked body becomes
	-- a conductor for Conduct.Duration s: every Conduct.Every s an arc leaps off it into the nearest other body within
	-- Conduct.Reach (each at most once every Conduct.Again s; never the caster) (Conduct, Shape "body").
	ChainShockHook = {
		DisplayName = "Chain Shock Hook",
		Icon = "🔗",
		Category = "Attack",
		Form = "Bolt",
		Source = "RightHand",
		Look = "Hook",
		Pose = "ChainShockHook",
		Element = "ChainShock",
		Effect = "Shock",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		Damage = 7, -- PLACEHOLDER
		WindUp = 0.3, -- PLACEHOLDER (W-037)
		Speed = 140, -- PLACEHOLDER
		Range = 55,
		HitRadius = 1.8,
		Pull = { StopAt = 6 }, -- stops 6 studs in front of the caster, never on him (W-046)
		Conduct = {
			Shape = "body",
			Duration = 3, -- from the catch. PLACEHOLDER
			Every = 0.4, -- PLACEHOLDER
			Again = 1, -- the same body at most once a second. PLACEHOLDER
			Reach = 10, -- PLACEHOLDER
			Damage = 4, -- PLACEHOLDER
			Knock = { Push = 14, Up = 6, Ragdoll = 0, Tumble = "Blast", PushTime = 0.1 },
		},
		Knockback = { Push = 70, Up = 4, Ragdoll = 0, Tumble = "Blast", PushTime = 0.4 }, -- pull speed; stays standing
		Reaction = "Yank",
	},
	-- Chain Shock Dash (Dash + Lightning + Water): the caster skims forward on a sheet of charged water, shocking
	-- whoever the path touches. New behaviour: a moment after he stops, the lightning races back down the wet path
	-- from where he started to his feet, jumping into everyone within Conduct.Reach of it on the way, once each
	-- (Conduct, Shape "path").
	ChainShockDash = {
		DisplayName = "Chain Shock Dash",
		Icon = "🔗",
		Category = "Attack",
		Form = "Dash",
		Source = "Feet",
		Pose = "ChainShockDash",
		Element = "ChainShock",
		Effect = "Shock",
		Cooldown = 8, -- PLACEHOLDER (W-029)
		Damage = 8, -- anyone the path touches. PLACEHOLDER
		WindUp = 0.3, -- PLACEHOLDER (W-037)
		Distance = 30, -- PLACEHOLDER
		DashTime = 0.3,
		HitRadius = 4,
		Conduct = {
			Shape = "path",
			Delay = 0.2, -- after the dash. PLACEHOLDER
			Speed = 110, -- studs/s down the path. PLACEHOLDER
			Reach = 6, -- studs from the path. PLACEHOLDER
			Damage = 6, -- PLACEHOLDER
			Knock = { Push = 12, Up = 8, Ragdoll = 0, Tumble = "Blast", PushTime = 0.1 },
		},
		Knockback = { Push = 36, Up = 10, Ragdoll = 0, Tumble = "Blast", PushTime = 0.2 },
		Reaction = "Shock",
	},
	-- ===== Epic wave 4: Magnet =====
	-- Magnet (Lightning + Earth: "pulls nearby players together", Pull) carried into each Form (Wizard Combo Spells §6:
	-- the Form's shape with Magnet's look and effect; W-048: + one new behaviour from Magnet's own pull). The design
	-- gives Magnet one effect only, so each Form pulls its own way (Forms/MagnetField.luau, all PROPOSALS for the
	-- owner): the struck body becomes a magnet the others clash into (Bolt, Magnetise), dragged in to the caster then
	-- thrown out (Slam, Repulse), a field line that stays and drags people onto it (Beam, FieldLine), a lodestone wall
	-- that drags those in front into its face (Wall, Attract), lodestones that stay planted and pull (Rain, Stones),
	-- the bodies near the catch dragged along after it (Hook, Wake), dragged along in the dasher's wake (Dash, Drag).
	-- Effect "Pull" on the hit itself does nothing extra (StatusService.apply has no Pull): the pulls above are it.
	-- Looks: Fx/<id>.luau with the family's pieces in Fx/MagnetKit.luau (dark lodestone iron, iron filings and grit
	-- dragged over the ground, thin soft blue-white field arcs). Every number is a PLACEHOLDER (W-015); cooldowns
	-- 5-10 s (W-029).
	-- Magnet Bolt (Bolt + Lightning + Earth): a slug of dark lodestone wrapped in thin current, thrown from the palm.
	-- New behaviour: the body it strikes is magnetised for Magnetise.Time s: everyone within Magnetise.Radius of it is
	-- dragged toward it and clashes into it (Damage + a jolt for both; each body once).
	MagnetBolt = {
		DisplayName = "Magnet Bolt",
		Icon = "🧲",
		Category = "Attack",
		Form = "Bolt",
		Source = "RightHand",
		Pose = "MagnetBolt",
		Element = "Magnet",
		Effect = "Pull",
		Cooldown = 8, -- PLACEHOLDER (W-029)
		Damage = 10, -- PLACEHOLDER
		WindUp = 0.4, -- PLACEHOLDER (W-037)
		Speed = 130, -- fast but dodgeable. PLACEHOLDER
		Range = 160,
		HitRadius = 1.8,
		Magnetise = {
			Time = 1.6, -- seconds the struck body stays a magnet. PLACEHOLDER
			Radius = 13, -- studs round it that are dragged in. PLACEHOLDER
			Speed = 22, -- studs/s at most. PLACEHOLDER
			Clash = 3.5, -- studs: this close they crash together. PLACEHOLDER
			Damage = 6, -- the clash, both bodies. PLACEHOLDER
			Knock = { Push = 18, Up = 10, Ragdoll = 0, Tumble = "Blast", PushTime = 0.12 }, -- bounced apart
		},
		Knockback = { Push = 8, Up = 4, Ragdoll = 0, Tumble = "Blast", PushTime = 0.1 }, -- stays on its feet
		Reaction = "Shock",
	},
	-- Magnet Slam (Slam + Lightning + Earth): both fists drive into the ground, a jolt of current runs out over the
	-- floor. New behaviour: everyone within Repulse.Radius is dragged in to the caster for Repulse.Time s (iron grit
	-- racing inward), then the field flips: everyone within Repulse.Blast is hit and thrown outward (option Repulse).
	MagnetSlam = {
		DisplayName = "Magnet Slam",
		Icon = "🧲",
		Category = "Attack",
		Form = "Slam",
		Source = "Ground",
		Pose = "MagnetSlam",
		Element = "Magnet",
		Effect = "Pull",
		Cooldown = 10, -- PLACEHOLDER (W-029)
		Damage = 5, -- the first jolt. PLACEHOLDER
		WindUp = 0.5, -- PLACEHOLDER (W-037)
		HopSpeed = 38,
		Radius = 10, -- the first jolt. PLACEHOLDER
		EdgeForce = 0.6,
		Repulse = {
			Radius = 18, -- studs: dragged in. PLACEHOLDER
			Time = 0.9, -- seconds of the pull. PLACEHOLDER
			Speed = 26, -- PLACEHOLDER
			StopAt = 4, -- studs from the caster they stop (never on him)
			Blast = 8, -- studs: thrown out. PLACEHOLDER
			Damage = 10, -- PLACEHOLDER
			Knock = { Push = 55, Up = 26, Ragdoll = 1.25, Tumble = "Blast", PushTime = 0 },
		},
		Knockback = { Push = 4, Up = 6, Ragdoll = 0, Tumble = "Blast", PushTime = 0.1 }, -- a jolt, not a throw
		Reaction = "Shock",
	},
	-- Magnet Beam (Beam + Lightning + Earth): a stream of current dragging iron grit along it, from both palms. New
	-- behaviour: when it ends, its field line stays on the ground under it for FieldLine.Time s and drags anyone
	-- within FieldLine.Reach sideways onto the line (option FieldLine).
	MagnetBeam = {
		DisplayName = "Magnet Beam",
		Icon = "🧲",
		Category = "Attack",
		Form = "Beam",
		Source = "BothHands",
		Pose = "MagnetBeam",
		Element = "Magnet",
		Effect = "Pull",
		Cooldown = 10, -- PLACEHOLDER (W-029)
		Damage = 3, -- per beam tick. PLACEHOLDER
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		BeamTime = 1.5, -- seconds held (the design's "~1.5 s")
		Ticks = 6,
		Range = 55,
		Radius = 1.6,
		FieldLine = {
			Start = 4, -- studs ahead of the hands where the line starts. PLACEHOLDER
			Time = 2.2, -- seconds it stays. PLACEHOLDER
			Reach = 7, -- studs either side that are dragged onto it. PLACEHOLDER
			Speed = 14, -- PLACEHOLDER
		},
		Knockback = { Push = 6, Up = 2, Ragdoll = 0, Tumble = "Blast", PushTime = 0.1 },
		Reaction = "Shock",
	},
	-- Magnet Wall (Wall + Lightning + Earth): a rampart of dark lodestone slabs heaves out of the ground, slides
	-- forward (W-039, shoving whoever it runs into) and the instant it stops (W-046) falls forward on them. New
	-- behaviour: while it slides, anyone up to Attract.Reach studs in front of its face is dragged toward it (into the
	-- shove and the fall) (option Attract).
	MagnetWall = {
		DisplayName = "Magnet Wall",
		Icon = "🧲",
		Category = "Attack",
		Form = "Wall",
		Source = "Ground",
		Pose = "MagnetWall",
		Element = "Magnet",
		Effect = "Pull",
		TouchEffects = {}, -- (touching it does nothing extra: the drag is the Pull)
		Attract = { Reach = 14, Speed = 16 }, -- PLACEHOLDER
		Advance = { Speed = 13, Time = 1.3, Shove = 1.4, Up = 5, Damage = 6 }, -- PLACEHOLDER
		Crash = { Fall = 0.35, Reach = 9, Damage = 12, Push = 30, Up = 20, Ragdoll = 1.5, Tumble = "Flip" }, -- PLACEHOLDER
		Cooldown = 10, -- PLACEHOLDER (W-029); counted from when the wall goes
		Damage = 6,
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		Duration = 4, -- (a sliding wall falls when it stops: Advance.Time)
		Distance = 7,
		Width = 14, -- PLACEHOLDER
		Height = 8, -- PLACEHOLDER
		Thickness = 2,
		TouchRange = 2,
		EffectEvery = 1,
		Knockback = { Push = 20, Up = 10, Ragdoll = 0, Tumble = "Blast", PushTime = 0.15 },
		Reaction = "Shock",
	},
	-- Magnet Rain (Rain + Lightning + Earth): after the warning, chunks of dark lodestone crash down out of the sky,
	-- trailing current. New behaviour: each stays planted for Stones.Time s and drags the bodies near it, each body to
	-- its nearest stone (option Stones).
	MagnetRain = {
		DisplayName = "Magnet Rain",
		Icon = "🧲",
		Category = "Attack",
		Form = "Rain",
		Source = "BothHands",
		Pose = "MagnetRain",
		Element = "Magnet",
		Effect = "Pull",
		Cooldown = 10, -- PLACEHOLDER (W-029)
		Damage = 7, -- per stone. PLACEHOLDER
		WindUp = 0.55, -- PLACEHOLDER (W-037)
		Range = 75,
		Warning = 1.0, -- PLACEHOLDER
		Radius = 10, -- PLACEHOLDER
		Drops = 5, -- PLACEHOLDER
		DropGap = 0.3,
		FallTime = 0.3, -- seconds a stone takes to come down (the server hits as it lands)
		DropRadius = 3.5, -- PLACEHOLDER
		MaxHitsEach = 2, -- PLACEHOLDER
		Stones = {
			Time = 2.4, -- seconds each stone stays planted. PLACEHOLDER
			Reach = 8, -- studs round it that are dragged. PLACEHOLDER
			Speed = 15, -- PLACEHOLDER
			StopAt = 2.5, -- studs from it they stop. PLACEHOLDER
		},
		Knockback = { Push = 10, Up = 8, Ragdoll = 0, Tumble = "Blast", PushTime = 0.12 }, -- stays standing (to be pulled)
		Reaction = "Shock",
	},
	-- Magnet Hook (Hook + Lightning + Earth): a claw of dark lodestone on a line of current drags the target to a stop
	-- Pull.StopAt studs in front of the caster. New behaviour: everyone within Wake.Radius of the caught body is
	-- dragged along after it for Wake.Time s, stopping Wake.StopAt studs from it (option Wake).
	MagnetHook = {
		DisplayName = "Magnet Hook",
		Icon = "🪝",
		Category = "Attack",
		Form = "Bolt",
		Source = "RightHand",
		Look = "Hook",
		Pose = "MagnetHook",
		Element = "Magnet",
		Effect = "Pull",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		Damage = 7, -- PLACEHOLDER
		WindUp = 0.3, -- PLACEHOLDER (W-037)
		Speed = 135, -- PLACEHOLDER
		Range = 55,
		HitRadius = 1.8,
		Pull = { StopAt = 6 }, -- stops 6 studs in front of the caster, never on him
		Wake = { Radius = 9, Time = 1.1, Speed = 26, StopAt = 3 }, -- PLACEHOLDER
		Knockback = { Push = 70, Up = 4, Ragdoll = 0, Tumble = "Blast", PushTime = 0.4 }, -- pull speed
		Reaction = "Yank",
	},
	-- Magnet Dash (Dash + Lightning + Earth): the caster is hurled forward along a streak of current, iron grit
	-- dragged up behind him, hitting anyone in the path. New behaviour: when he stops, everyone within Drag.Reach of
	-- the path is dragged after him for Drag.Time s, stopping Drag.StopAt studs short (option Drag).
	MagnetDash = {
		DisplayName = "Magnet Dash",
		Icon = "🧲",
		Category = "Attack",
		Form = "Dash",
		Source = "Feet",
		Pose = "MagnetDash",
		Element = "Magnet",
		Effect = "Pull",
		Cooldown = 8, -- PLACEHOLDER (W-029)
		Damage = 7, -- anyone the path touches. PLACEHOLDER
		WindUp = 0.3, -- PLACEHOLDER (W-037)
		Distance = 30, -- PLACEHOLDER
		DashTime = 0.3,
		HitRadius = 4,
		Drag = { Reach = 9, Time = 1, Speed = 24, StopAt = 4 }, -- PLACEHOLDER
		Knockback = { Push = 14, Up = 6, Ragdoll = 0, Tumble = "Blast", PushTime = 0.12 }, -- small: they are pulled after
		Reaction = "Shock",
	},
	-- ===== Epic wave 4: Storm =====
	-- Storm (Lightning + Wind: "a thundercloud that follows the target and strikes", Shock + Knockback) carried into
	-- each Form (Wizard Combo Spells §6: the Form's shape with Storm's look and effects; W-048: + one new behaviour from
	-- Storm). Storm Rain (the pilot) is above. The behaviours are kept different: a little thundercloud that tails the
	-- struck body (Bolt), a ring of storm wind racing out that sweeps bodies up (Slam), a thunderhead that gathers over
	-- where the beam holds and strikes when it ends (Beam), lightning that seeks the bodies the orb passes (Orb), a wall
	-- of storm wind that scoops up whoever it reaches (Wall), a lasso of wind that whirls the catch through the air to
	-- you (Hook), strikes chasing the dash down its path (Dash). The wind spells lift whoever they catch, limp, whirl
	-- them round and throw them out (W-046, Forms/WindCarry.luau). All PROPOSALS for the owner. The cloud is always a
	-- dark see-through storm cloud lit from inside by its lightning, never an opaque mass over a body or the caster.
	-- Every number is a PLACEHOLDER (W-015); cooldowns 5-10 s (W-029). Looks: Fx/<id>.luau with the family's shared
	-- pieces in Fx/StormKit.luau (Fx/Storm.luau's palette and strike).
	-- Storm Bolt (Bolt + Lightning + Wind): a fast spinning knot of thundercloud with lightning inside it. New behaviour:
	-- where it strikes a body, a small thundercloud boils up over that body, tails it for Follow.Duration s and strikes
	-- the ground under it every Follow.StrikeEvery s (option Follow, Forms/StormFollow.luau). The bolt itself only
	-- shoves (Ragdoll 0), so the cloud's strikes can still land.
	StormBolt = {
		DisplayName = "Storm Bolt",
		Icon = "⛈️",
		Category = "Attack",
		Form = "Bolt",
		Source = "RightHand",
		Pose = "StormBolt",
		Element = "Storm",
		Effect = "Knockback",
		ExtraEffects = { "Shock" },
		Cooldown = 8, -- PLACEHOLDER (W-029)
		Damage = 10, -- PLACEHOLDER
		WindUp = 0.4, -- PLACEHOLDER (W-037)
		Speed = 150, -- fast but dodgeable. PLACEHOLDER
		Range = 160,
		HitRadius = 2,
		Follow = {
			Height = 15, -- studs over the ground. PLACEHOLDER
			Duration = 2.4, -- seconds the cloud lives (two strikes). PLACEHOLDER
			FollowSpeed = 10, -- studs/s (slower than running: it can be outrun). PLACEHOLDER
			FirstStrike = 0.8, -- PLACEHOLDER
			StrikeEvery = 1, -- PLACEHOLDER
			StrikeRadius = 4.5, -- PLACEHOLDER
			Damage = 5, -- each strike. PLACEHOLDER
			Knock = { Push = 22, Up = 12, Ragdoll = 0, Tumble = "Blast", PushTime = 0.15 }, -- (x Knockback.Scale)
		},
		Knockback = { Push = 32, Up = 10, Ragdoll = 0, Tumble = "Blast", PushTime = 0.18 }, -- a hard shove, stays up
		Reaction = "Shock",
	},
	-- Storm Slam (Lightning + Slam + Wind): the caster leaps and drives both fists down; lightning cracks down onto him
	-- out of a clear sky and a ring of storm wind races outward along the floor. New behaviour: the ring travels
	-- (RingSpeed studs/s) and every body it reaches is swept up limp into it, whirled round and thrown outward (options
	-- RingSpeed + Carry on the Slam Form, Forms/WindCarry.luau, W-046).
	StormSlam = {
		DisplayName = "Storm Slam",
		Icon = "⛈️",
		Category = "Attack",
		Form = "Slam",
		Source = "Ground",
		Pose = "StormSlam",
		Element = "Storm",
		Effect = "Knockback",
		ExtraEffects = { "Shock" },
		Cooldown = 10, -- PLACEHOLDER (W-029)
		Damage = 11, -- PLACEHOLDER
		WindUp = 0.5, -- PLACEHOLDER (W-037)
		HopSpeed = 36,
		Radius = 16, -- PLACEHOLDER
		RingSpeed = 34, -- studs/s the storm ring races out. PLACEHOLDER
		Carry = { Time = 1.1, Rise = 8, Orbit = 3.5, Spin = 6, Pull = 5, Ragdoll = 1.25, Throw = 34, ThrowUp = 16 }, -- PLACEHOLDER
		Knockback = { Push = 42, Up = 22, Ragdoll = 1.25, Tumble = "Spin", PushTime = 0 }, -- (when it can't carry)
		Reaction = "Shock",
		EdgeForce = 0.6,
	},
	-- Storm Beam (Beam + Lightning + Wind): a held channel of lightning wrapped in a howling gale, shoving whoever it
	-- holds. New behaviour: a thunderhead gathers over the spot the beam strikes while it holds; when the beam ends it
	-- waits AfterBurst.Delay s (the warning), then strikes there, hitting everyone within AfterBurst.Radius (option
	-- AfterBurst on the Beam Form, Forms/AfterBurst.luau; nothing gathers if the beam struck nothing).
	StormBeam = {
		DisplayName = "Storm Beam",
		Icon = "⛈️",
		Category = "Attack",
		Form = "Beam",
		Source = "RightHand",
		Pose = "StormBeam",
		Element = "Storm",
		Effect = "Knockback",
		ExtraEffects = { "Shock" },
		Cooldown = 10, -- PLACEHOLDER (W-029)
		Damage = 3, -- per beam tick. PLACEHOLDER
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		BeamTime = 1.5, -- seconds held (the design's "~1.5 s")
		Ticks = 6,
		Range = 55,
		Radius = 1.6,
		AfterBurst = {
			Delay = 0.5, -- PLACEHOLDER
			Radius = 8, -- PLACEHOLDER
			Damage = 9, -- PLACEHOLDER
			Knock = { Push = 30, Up = 18, Ragdoll = 0.75, Tumble = "Spin", PushTime = 0 }, -- (x Knockback.Scale)
		},
		Knockback = { Push = 16, Up = 3, Ragdoll = 0, Tumble = "Blast", PushTime = 0.12 }, -- the gale shoves
		Reaction = "Shock",
	},
	-- Storm Orb (Lightning + Orb + Wind): a slow, big ball of churning thundercloud (Bolt Form, Look Orb, Explode). New
	-- behaviour: as it rolls along, lightning seeks out the nearest body within Zap.Reach and strikes it (each body at
	-- most every Zap.Again s; option Zap on Forms/Bolt.luau), then it bursts in a thunderclap where it hits.
	StormOrb = {
		DisplayName = "Storm Orb",
		Icon = "⛈️",
		Category = "Attack",
		Form = "Bolt",
		Source = "BothHands",
		Look = "Orb",
		Pose = "StormOrb",
		Element = "Storm",
		Effect = "Knockback",
		ExtraEffects = { "Shock" },
		Cooldown = 10, -- PLACEHOLDER (W-029)
		Damage = 14, -- at the centre of the blast. PLACEHOLDER
		WindUp = 0.55, -- PLACEHOLDER (W-037)
		Speed = 30, -- slow. PLACEHOLDER
		Range = 100,
		HitRadius = 3.2, -- PLACEHOLDER
		Explode = { Radius = 11, EdgeForce = 0.45 }, -- PLACEHOLDER
		Zap = {
			Every = 0.35, -- PLACEHOLDER
			Reach = 13, -- PLACEHOLDER
			Again = 1.1, -- PLACEHOLDER
			Damage = 4, -- PLACEHOLDER
			Knock = { Push = 16, Up = 7, Ragdoll = 0, Tumble = "Blast", PushTime = 0.12 },
		},
		Knockback = { Push = 50, Up = 28, Ragdoll = 1.25, Tumble = "Spin", PushTime = 0 },
		Reaction = "Shock",
	},
	-- Storm Wall (Lightning + Wall + Wind): a wall of storm wind whirled up out of the ground, lightning crawling through
	-- it; it slides forward (W-039) and falls the instant it stops (W-046). Touching it shocks. New behaviour: the
	-- first time it reaches someone its wind sweeps them up limp, whirls them round just ahead of where it will stop
	-- and throws them out forward (option Advance.Carry on the Wall Form, Forms/WindCarry.luau).
	StormWall = {
		DisplayName = "Storm Wall",
		Icon = "⛈️",
		Category = "Attack",
		Form = "Wall",
		Source = "Ground",
		Pose = "StormWall",
		Element = "Storm",
		Effect = "Knockback",
		ExtraEffects = { "Shock" },
		TouchEffects = { "Shock" }, -- anyone touching the wall
		Advance = {
			Speed = 15, -- PLACEHOLDER
			Time = 1.3, -- PLACEHOLDER
			Shove = 1.5,
			Up = 6,
			Damage = 6, -- PLACEHOLDER
			Carry = { Time = 1, Rise = 8, Orbit = 3, Spin = 6, Pull = 5, Ragdoll = 1.25, Throw = 28, ThrowUp = 14 }, -- PLACEHOLDER
		},
		Crash = { Fall = 0.3, Reach = 8, Damage = 10, Push = 36, Up = 18, Ragdoll = 1, Tumble = "Spin" }, -- PLACEHOLDER
		Cooldown = 9, -- PLACEHOLDER (W-029); counted from when the wall falls
		Damage = 0,
		WindUp = 0.4, -- PLACEHOLDER (W-037)
		Duration = 4, -- (a sliding wall falls when it stops: Advance.Time)
		Distance = 7,
		Width = 15, -- PLACEHOLDER
		Height = 10, -- PLACEHOLDER
		Thickness = 1.6,
		TouchRange = 2,
		EffectEvery = 1,
	},
	-- Storm Hook (Lightning + Hook + Wind): a lasso of whirling wind with a knot of lightning for a head (Bolt Form, Look
	-- Hook, Pull). New behaviour: whoever it catches is swept up limp into the wind, flown in through the air, whirled
	-- round Pull.StopAt studs in front of the caster (never on him) and dropped there (option WindPull on
	-- Forms/Bolt.luau, Forms/WindCarry.luau, W-046). A body the wind can't lift is pulled in standing, as other hooks.
	StormHook = {
		DisplayName = "Storm Hook",
		Icon = "⛈️",
		Category = "Attack",
		Form = "Bolt",
		Source = "RightHand",
		Look = "Hook",
		Pose = "StormHook",
		Element = "Storm",
		Effect = "Knockback",
		ExtraEffects = { "Shock" },
		Cooldown = 9, -- PLACEHOLDER (W-029)
		Damage = 7, -- PLACEHOLDER
		WindUp = 0.3, -- PLACEHOLDER (W-037)
		Speed = 140,
		Range = 56,
		HitRadius = 1.9,
		Pull = { StopAt = 7 }, -- the whirl's centre: 7 studs in front of the caster, never on him
		WindPull = { Time = 1.2, Rise = 7, Orbit = 2.5, Spin = 7, Pull = 3, Ragdoll = 1, Throw = 6, ThrowUp = 6 }, -- PLACEHOLDER
		Knockback = { Push = 75, Up = 4, Ragdoll = 0, Tumble = "Blast", PushTime = 0.5 }, -- (when it can't lift: pull speed)
		Reaction = "Yank",
	},
	-- Storm Dash (Dash + Lightning + Wind): the caster rides a gust with lightning crawling round him. Whoever it hits is
	-- swept up limp into the wind, whirled round and thrown out (Carry, Forms/WindCarry.luau, W-046). New behaviour: when
	-- he lands, lightning strikes come down along his path one after another from where he started, chasing him, and
	-- hit whoever stands on it (the Spikes row option, Forms/GlacierSpikes.luau, drawn as lightning strikes; it stops
	-- Spikes.StopShort studs before where he stopped, so it never strikes the caster).
	StormDash = {
		DisplayName = "Storm Dash",
		Icon = "⛈️",
		Category = "Attack",
		Form = "Dash",
		Source = "Feet",
		Pose = "StormDash",
		Element = "Storm",
		Effect = "Knockback",
		ExtraEffects = { "Shock" },
		Cooldown = 8, -- PLACEHOLDER (W-029)
		Damage = 9, -- PLACEHOLDER
		WindUp = 0.25, -- PLACEHOLDER (W-037)
		Distance = 30, -- PLACEHOLDER
		DashTime = 0.3,
		HitRadius = 4.5,
		Carry = { Time = 1, Rise = 7, Orbit = 3.5, Spin = 6, Pull = 5, Ragdoll = 1.25, Throw = 30, ThrowUp = 14 }, -- PLACEHOLDER
		Spikes = {
			Spacing = 6, -- studs between strikes. PLACEHOLDER
			Count = 5, -- PLACEHOLDER
			Delay = 0.3, -- s before the first. PLACEHOLDER
			Gap = 0.12, -- s between strikes. PLACEHOLDER
			Reach = 4.5, -- PLACEHOLDER
			Damage = 6, -- PLACEHOLDER
			StopShort = 5,
			Knock = { Push = 22, Up = 14, Ragdoll = 0, Tumble = "Blast", PushTime = 0.15 }, -- (x Knockback.Scale)
		},
		Knockback = { Push = 45, Up = 20, Ragdoll = 1.25, Tumble = "Spin", PushTime = 0 }, -- (when it can't carry)
		Reaction = "Shock",
	},
	-- ===== Epic wave 4: Prism =====
	-- Prism (Frost + Light, "an ice crystal that splits into several light beams"; Slow + Heal) + each Form (Wizard
	-- Combo Spells §6: the Form's shape with the Reaction's look and effects; W-048: + one new behaviour from the
	-- Reaction). Heal is the Rare's own rule, unchanged: Effect = "Heal" makes HitService give the CASTER a small share
	-- of every hit's damage back (Effects.Heal, W-034); enemies are never healed. Every behaviour splits light in its
	-- own way: a fan out of the strike (Bolt), turning spokes like a lighthouse (Slam), the beam refracting body to
	-- body (Beam: Chain), rays leaping off the flying crystal ball (Orb: Zap), a wall throwing beams at those in front
	-- (Wall), shafts of light hunting bodies in the circle (Rain: Seek), a burst of light shards off the caught body
	-- (Hook: Splatter), split copies of the dash beside the path (Dash). New ones are in Forms/PrismSplit.luau (option
	-- Split). Looks: Fx/<id>.luau + the shared Fx/PrismKit.luau. Every number is a PLACEHOLDER (W-015); cooldowns 5-10 s
	-- (W-029). The new behaviours are PROPOSALS for the owner to approve.
	-- Prism Bolt (Bolt + Frost + Light): a spinning shard of clear ice with white light caught inside. New behaviour:
	-- where it strikes, its light SPLITS into a fan of Split.Beams thin beams: on through a struck body (along the
	-- flight) or bounced back off a wall / the floor; each hits the first other body along it (option Split).
	PrismBolt = {
		DisplayName = "Prism Bolt",
		Icon = "🔷",
		Category = "Attack",
		Form = "Bolt",
		Source = "RightHand",
		Pose = "PrismBolt",
		Element = "Prism",
		Effect = "Heal",
		ExtraEffects = { "Slow" },
		Cooldown = 8, -- PLACEHOLDER (W-029)
		Damage = 9, -- PLACEHOLDER
		WindUp = 0.4, -- PLACEHOLDER (W-037)
		Speed = 145, -- fast but dodgeable. PLACEHOLDER
		Range = 160,
		HitRadius = 1.8,
		Split = {
			Beams = 3,
			FanAngle = 50, -- degrees, full width of the fan
			Range = 26, -- studs each beam reaches. PLACEHOLDER
			Radius = 1.1, -- how fat a beam is for hitting
			Delay = 0.08, -- seconds after the strike
			Damage = 4, -- PLACEHOLDER
			Knock = { Push = 12, Up = 4, Ragdoll = 0, Tumble = "Blast", PushTime = 0.1 },
		},
		Knockback = { Push = 30, Up = 8, Ragdoll = 0, Tumble = "Blast", PushTime = 0.15 },
		Reaction = "Stagger",
	},
	-- Prism Slam (Frost + Light + Slam): both palms slammed down; a ring of ice and light bursts out over the floor and
	-- a clear crystal rises over the caster. New behaviour: the crystal throws Split.Beams beams of light out level all
	-- round, reaching Split.Range (past the slam), turning Split.Turn degrees over Split.Time s like a lighthouse; each
	-- hits the first body along it, once per body (option Split, PrismSplit.spokes).
	PrismSlam = {
		DisplayName = "Prism Slam",
		Icon = "🔷",
		Category = "Attack",
		Form = "Slam",
		Source = "Ground",
		Pose = "PrismSlam",
		Element = "Prism",
		Effect = "Heal",
		ExtraEffects = { "Slow" },
		Cooldown = 10, -- PLACEHOLDER (W-029)
		Damage = 11, -- PLACEHOLDER
		WindUp = 0.5, -- PLACEHOLDER (W-037)
		HopSpeed = 38,
		Radius = 13, -- PLACEHOLDER
		Split = {
			Beams = 4,
			Range = 26, -- PLACEHOLDER
			Radius = 1.2,
			Height = 2.5, -- studs over the floor the beams run (chest height)
			Turn = 90, -- degrees they turn. PLACEHOLDER
			Time = 1.2, -- seconds they turn. PLACEHOLDER
			Ticks = 6,
			Damage = 4, -- PLACEHOLDER
			Knock = { Push = 14, Up = 4, Ragdoll = 0, Tumble = "Blast", PushTime = 0.1 },
		},
		Knockback = { Push = 36, Up = 30, Ragdoll = 1.25, Tumble = "Blast", PushTime = 0 },
		Reaction = "Stagger",
		EdgeForce = 0.5,
	},
	-- Prism Beam (Beam + Frost + Light): light poured from both palms into a clear crystal held before them, coming out
	-- as one hard white beam with faint cold and warm fringes. New behaviour: from a body it hits, the light REFRACTS on
	-- to the nearest other body within Chain.Reach, and on again (option Chain, Forms/Chain.luau; at most once every
	-- Chain.Every s).
	PrismBeam = {
		DisplayName = "Prism Beam",
		Icon = "🔷",
		Category = "Attack",
		Form = "Beam",
		Source = "BothHands",
		Pose = "PrismBeam",
		Element = "Prism",
		Effect = "Heal",
		ExtraEffects = { "Slow" },
		Cooldown = 10, -- PLACEHOLDER (W-029)
		Damage = 3, -- per beam tick. PLACEHOLDER
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		BeamTime = 1.5, -- seconds held (the design's "~1.5 s")
		Ticks = 6,
		Range = 55,
		Radius = 1.5,
		Chain = { Every = 0.75, Jumps = 2, Reach = 13, JumpDelay = 0.15, Damage = 3, Falloff = 0.8 }, -- PLACEHOLDER
		Knockback = { Push = 8, Up = 1, Ragdoll = 0, Tumble = "Blast", PushTime = 0.1 },
		Reaction = "Stagger",
	},
	-- Prism Orb (Orb + Frost + Light): a slow geode of clear ice crystals with a white sun caught in its heart, heaved
	-- with both hands; it bursts on impact (Explode). New behaviour: while it flies, light splits off it in thin rays
	-- that leap to bodies it passes (option Zap: every Zap.Every s, the nearest body within Zap.Reach).
	PrismOrb = {
		DisplayName = "Prism Orb",
		Icon = "🔷",
		Category = "Attack",
		Form = "Bolt",
		Source = "BothHands",
		Look = "Orb",
		Pose = "PrismOrb",
		Element = "Prism",
		Effect = "Heal",
		ExtraEffects = { "Slow" },
		Cooldown = 10, -- PLACEHOLDER (W-029)
		Damage = 13, -- at the centre of the blast. PLACEHOLDER
		WindUp = 0.5, -- PLACEHOLDER (W-037)
		Speed = 40, -- slow. PLACEHOLDER
		Range = 110,
		HitRadius = 3, -- a big ball. PLACEHOLDER
		Explode = { Radius = 10, EdgeForce = 0.45 }, -- PLACEHOLDER
		Zap = {
			Every = 0.45, -- PLACEHOLDER
			Reach = 11, -- PLACEHOLDER
			Again = 1, -- PLACEHOLDER
			Damage = 3, -- PLACEHOLDER
			Knock = { Push = 10, Up = 3, Ragdoll = 0, Tumble = "Blast", PushTime = 0.1 },
		},
		Knockback = { Push = 50, Up = 30, Ragdoll = 1.25, Tumble = "Blast", PushTime = 0 },
		Reaction = "Stagger",
	},
	-- Prism Wall (Frost + Light + Wall): a row of clear ice crystals with light running up inside them bursts up, slides
	-- forward (W-039, hurting whoever it runs into; touching it slows) and the instant it stops (W-046) it shatters
	-- (Crash.Burst, like Ice Wall). New behaviour: while it stands, every Split.Every s it throws one beam of light from
	-- its face at the nearest body in front of it (within Split.Range and Split.Angle degrees, clear line) (option
	-- Split, PrismSplit.wall).
	PrismWall = {
		DisplayName = "Prism Wall",
		Icon = "🔷",
		Category = "Attack",
		Form = "Wall",
		Source = "Ground",
		Pose = "PrismWall",
		Element = "Prism",
		Effect = "Heal",
		ExtraEffects = { "Slow" }, -- (the advance, the crash and the beams)
		TouchEffects = { "Slow" }, -- touching the wall (no damage, so nothing to heal from)
		Advance = { Speed = 15, Time = 1.3, Shove = 1.5, Up = 6, Damage = 6 }, -- PLACEHOLDER
		Crash = { Fall = 0.15, Burst = 9, Damage = 9, Push = 30, Up = 16, Ragdoll = 0, Tumble = "Blast" }, -- PLACEHOLDER
		Split = {
			Every = 0.35, -- PLACEHOLDER
			Range = 30, -- PLACEHOLDER
			Angle = 70, -- degrees either side of its facing
			Damage = 3, -- PLACEHOLDER
			Knock = { Push = 10, Up = 3, Ragdoll = 0, Tumble = "Blast", PushTime = 0.1 },
		},
		Cooldown = 10, -- PLACEHOLDER (W-029); counted from when the wall goes
		Damage = 0,
		WindUp = 0.4, -- PLACEHOLDER (W-037)
		Duration = 4, -- (a sliding wall ends when it stops: Advance.Time)
		Distance = 7,
		Width = 14, -- PLACEHOLDER
		Height = 9, -- PLACEHOLDER
		Thickness = 1.6,
		TouchRange = 2,
		EffectEvery = 1,
	},
	-- Prism Rain (Frost + Light + Rain): a clear crystal hangs high over the aimed circle gathering light (the
	-- warning), then splits it into shafts of light that stab down one after another. New behaviour: each shaft has a
	-- Seek.Chance to bend onto the body nearest its spot inside the circle (option Seek, Forms/SeekRain.luau).
	PrismRain = {
		DisplayName = "Prism Rain",
		Icon = "🔷",
		Category = "Attack",
		Form = "Rain",
		Source = "BothHands",
		Pose = "PrismRain",
		Element = "Prism",
		Effect = "Heal",
		ExtraEffects = { "Slow" },
		Cooldown = 10, -- PLACEHOLDER (W-029)
		Damage = 7, -- per shaft. PLACEHOLDER
		WindUp = 0.55, -- PLACEHOLDER (W-037)
		Range = 75,
		Warning = 1.0, -- PLACEHOLDER
		Radius = 10, -- PLACEHOLDER
		Drops = 7, -- PLACEHOLDER
		DropGap = 0.22,
		FallTime = 0, -- light: it strikes at once
		DropRadius = 3, -- PLACEHOLDER
		MaxHitsEach = 2,
		Seek = { Chance = 0.5, Reach = 1.5 }, -- PLACEHOLDER
		Knockback = { Push = 10, Up = 4, Ragdoll = 0, Tumble = "Blast", PushTime = 0.1 },
		Reaction = "Stagger",
	},
	-- Prism Hook (Frost + Hook + Light): a hooked shard of clear ice on a thread of light drags the target to a stop
	-- Pull.StopAt studs in front of the caster (W-046). New behaviour: the catch shatters the shard and its light bursts
	-- out in splinters that hit everyone else within Splatter.Radius of the caught body (option Splatter).
	PrismHook = {
		DisplayName = "Prism Hook",
		Icon = "🔷",
		Category = "Attack",
		Form = "Bolt",
		Source = "RightHand",
		Look = "Hook",
		Pose = "PrismHook",
		Element = "Prism",
		Effect = "Heal",
		ExtraEffects = { "Slow" },
		Cooldown = 9, -- PLACEHOLDER (W-029)
		Damage = 7, -- PLACEHOLDER
		WindUp = 0.3, -- PLACEHOLDER (W-037)
		Speed = 135, -- PLACEHOLDER
		Range = 55,
		HitRadius = 1.8,
		Pull = { StopAt = 6 }, -- stops 6 studs in front of the caster, never on him
		Splatter = { Radius = 7, Damage = 4, Push = 16, Up = 5 }, -- PLACEHOLDER
		Knockback = { Push = 70, Up = 4, Ragdoll = 0, Tumble = "Blast", PushTime = 0.4 }, -- pull speed; stays standing
		Reaction = "Yank",
	},
	-- Prism Dash (Dash + Frost + Light): the caster flashes forward as a streak of white light over a line of frost,
	-- hitting anyone in the path. New behaviour: the light SPLITS as he goes: Split.Beams copies of the streak run
	-- beside his path at +/- Split.Angle degrees, the same length, hitting anyone near them that the dash missed
	-- (option Split, PrismSplit.dash).
	PrismDash = {
		DisplayName = "Prism Dash",
		Icon = "🔷",
		Category = "Attack",
		Form = "Dash",
		Source = "Feet",
		Pose = "PrismDash",
		Element = "Prism",
		Effect = "Heal",
		ExtraEffects = { "Slow" },
		Cooldown = 8, -- PLACEHOLDER (W-029)
		Damage = 8, -- anyone the path touches. PLACEHOLDER
		WindUp = 0.3, -- PLACEHOLDER (W-037)
		Distance = 30, -- PLACEHOLDER
		DashTime = 0.3,
		HitRadius = 4,
		Split = {
			Beams = 2, -- one each side
			Angle = 16, -- degrees off the path. PLACEHOLDER
			Radius = 2.5, -- PLACEHOLDER
			Damage = 5, -- PLACEHOLDER
			Knock = { Push = 16, Up = 6, Ragdoll = 0, Tumble = "Blast", PushTime = 0.12 },
		},
		Knockback = { Push = 30, Up = 10, Ragdoll = 0, Tumble = "Blast", PushTime = 0.15 },
		Reaction = "Stagger",
	},
	-- ===== Epic batch 1 (2026-12-12, test of 3 for the owner; Docs/EPIC_BUILD_GUIDE.md). Owner: names a normal player
	-- understands, effects that fit what the spell is; Light and Shadow are the priciest Elements, so their crafts
	-- may be stronger and bigger. Each draws itself in Fx/<spell id>.luau (OwnSteps). ShopDesc = the shop's text. =====
	-- Fire + Push + Rain (SpellBook "Fire Leap Slam"). Wrapped in fire, the caster leaps and crashes down like a
	-- meteor; the landing leaves a burning crater for a few seconds (Forms/LeapSlam option Crater).
	FireLeapSlam = {
		DisplayName = "Meteor Leap",
		ShopDesc = "Leap into the air wrapped in fire and crash down like a meteor. Leaves a burning crater. Adds Burn.",
		Icon = "☄️",
		Category = "Attack",
		Form = "LeapSlam",
		Source = "Ground",
		Pose = "LeapSlam",
		Element = "Fire",
		Effect = "Burn",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.4, -- PLACEHOLDER (W-037)
		Damage = 18, -- PLACEHOLDER (Leap Slam 16)
		Range = 45, -- PLACEHOLDER
		LeapTime = 0.8, -- PLACEHOLDER
		LeapHeight = 18, -- PLACEHOLDER
		Busy = 0.8, -- = LeapTime
		Radius = 13, -- PLACEHOLDER
		EdgeForce = 0.5,
		Crater = { Radius = 7, Duration = 3.5, TickEvery = 0.5, TickEffect = "Burn" }, -- PLACEHOLDER
		Knockback = { Push = 50, Up = 65, Ragdoll = 1.75, Tumble = "Flip", PushTime = 0 },
		Reaction = "Burn",
	},
	-- Hook + Orb + Shadow (SpellBook "Shadow Vortex"). A ball of pure darkness hangs where it stops and drags
	-- everyone in; whoever reaches its middle is swallowed (limp, whirled inside the dark, screen black) and spat
	-- out blinded when it ends (Forms/Vortex option Carry + ThrowEffect). Shadow is the priciest Element: bigger pull.
	ShadowVortex = {
		DisplayName = "Void Vortex",
		ShopDesc = "Throw a ball of darkness that sucks everyone in. Anyone it swallows is spat out blinded. Adds Blind.",
		Icon = "🕳️",
		Category = "Attack",
		Form = "Vortex",
		Source = "RightHand",
		Pose = "Vortex",
		Element = "Shadow",
		Effect = "Blind",
		Cooldown = 10, -- PLACEHOLDER (W-029); counted from when the orb goes away
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		Damage = 9, -- PLACEHOLDER: once, when it swallows you
		Speed = 32, -- PLACEHOLDER
		Range = 45, -- PLACEHOLDER
		HitRadius = 1.5,
		Duration = 3.2, -- PLACEHOLDER
		PullRadius = 22, -- PLACEHOLDER (Vortex 16, Wind Vortex 18)
		CoreRadius = 4, -- PLACEHOLDER
		PullSpeed = 22, -- PLACEHOLDER
		Swirl = 0.4, -- PLACEHOLDER
		DamageEvery = 0.3, -- how often the middle checks for someone to swallow
		Carry = {
			Rise = 0.5,
			Orbit = 1.2,
			Spin = 7,
			Pull = 6,
			Ragdoll = 1.5,
			Throw = 38,
			ThrowUp = 20,
			ThrowEffect = "Blind",
		}, -- PLACEHOLDER
		Knockback = { Push = 8, Up = 2, Ragdoll = 0, Tumble = "Blast", PushTime = 0.1 }, -- (unused: the void moves them)
		Reaction = "Stagger",
	},
	-- Beam + Light + Rain (SpellBook "Light Sky Beam"). A wide beam of holy light pours down from a glowing halo in the
	-- sky; you steer it, each hit heals you a little (Heal), and when it ends it slams down in one blinding flash that
	-- throws people back and whites out their screen (Forms/SkyBeam option FinalBlast, Dazzle). Light is the second
	-- priciest Element: wider beam and the final blast.
	LightSkyBeam = {
		DisplayName = "Heaven's Ray",
		ShopDesc = "Call down a beam of holy light from the sky and steer it. Every hit heals you, and it ends in a blinding blast. Adds Heal.",
		Icon = "🌟",
		Category = "Attack",
		Form = "SkyBeam",
		Source = "RightHand",
		Pose = "SkyBeam",
		Element = "Light",
		Effect = "Heal",
		Cooldown = 11, -- PLACEHOLDER (W-029)
		WindUp = 0.5, -- PLACEHOLDER (W-037)
		Damage = 4, -- PLACEHOLDER: per tick in the beam
		Range = 60, -- PLACEHOLDER
		Warning = 0.7, -- PLACEHOLDER
		BeamTime = 2.8, -- PLACEHOLDER
		Tick = 0.3, -- PLACEHOLDER
		Radius = 5.5, -- PLACEHOLDER (Sky Beam 4)
		SteerSpeed = 15, -- PLACEHOLDER
		Busy = 3.5, -- = Warning + BeamTime
		FinalBlast = {
			Radius = 11, -- PLACEHOLDER
			Damage = 12, -- PLACEHOLDER
			EdgeForce = 0.5,
			Effect = "Dazzle",
			Knock = { Push = 55, Up = 45, Ragdoll = 1.5, Tumble = "Flip", PushTime = 0 },
		},
		Knockback = { Push = 10, Up = 4, Ragdoll = 0, Tumble = "Blast", PushTime = 0.1 }, -- a jolt per tick
		Reaction = "Stagger",
	},
	-- ===== Epic batch 2 (2026-12-12): the Fire family, 10 spells (owner approved the 3-spell test). Each draws itself
	-- in Fx/<spell id>.luau (OwnSteps) reusing the approved fire looks (Fireball, Fire Whip, Fire Mortar, Blaze Dash).
	-- Every number PLACEHOLDER. =====
	-- Beam + Fire + Strike (SpellBook "Fire Rapid Fire"): a stream of small fireballs from both palms, then one big one.
	FireRapidFire = {
		DisplayName = "Fireball Barrage",
		ShopDesc = "Fire a quick stream of small fireballs from both hands, then one big fireball. Adds Burn.",
		Icon = "🔥",
		Category = "Attack",
		Form = "Bolt",
		Source = "BothHands",
		Pose = "RapidFire",
		Element = "Fire",
		Effect = "Burn",
		Cooldown = 8, -- PLACEHOLDER (W-029)
		WindUp = 0.3, -- PLACEHOLDER (W-037)
		Damage = 3, -- PLACEHOLDER: per small fireball
		Speed = 160,
		Range = 120,
		HitRadius = 1.0,
		Burst = {
			Count = 8,
			Gap = 0.09,
			Spread = 3,
			Finisher = {
				Pause = 0.18,
				Damage = 9,
				HitRadius = 1.8,
				Knock = { Push = 50, Up = 26, Ragdoll = 1.25, Tumble = "Blast", PushTime = 0 },
			},
		}, -- PLACEHOLDER
		Busy = 0.81, -- = (Count - 1) * Gap + Finisher.Pause
		Knockback = { Push = 10, Up = 3, Ragdoll = 0, Tumble = "Blast", PushTime = 0.08 },
		Reaction = "Burn",
	},
	-- Fire + Hook + Strike (SpellBook "Fire Harpoon"): a long rope of fire that pulls the target in; the caught
	-- body bursts into flame and burns those next to it (Bolt option Splatter).
	FireHarpoon = {
		DisplayName = "Flame Harpoon",
		ShopDesc = "Throw a long rope of fire that drags your target to you. They burst into flames and burn anyone next to them. Adds Burn.",
		Icon = "🔥",
		Category = "Attack",
		Form = "Bolt",
		Source = "RightHand",
		Pose = "Harpoon",
		Element = "Fire",
		Effect = "Burn",
		Cooldown = 10, -- PLACEHOLDER (W-029)
		WindUp = 0.4, -- PLACEHOLDER (W-037)
		Damage = 8, -- PLACEHOLDER
		Speed = 190,
		Range = 110, -- PLACEHOLDER
		HitRadius = 1.4,
		Pull = { StopAt = 5 },
		Splatter = { Radius = 7, Damage = 5, Push = 22, Up = 10 }, -- PLACEHOLDER
		Knockback = { Push = 100, Up = 6, Ragdoll = 0, Tumble = "Blast", PushTime = 0.7 }, -- pull speed
		Reaction = "Yank",
	},
	-- Fire + Rain + Strike (SpellBook "Fire Volley"): a fan of small molten rocks rains down on the aimed area.
	FireVolley = {
		DisplayName = "Fire Rain",
		ShopDesc = "Throw a fan of burning rocks into the air that rain down on the spot you aim at. Adds Burn.",
		Icon = "🔥",
		Category = "Attack",
		Form = "Lob",
		Source = "RightHand",
		Pose = "Volley",
		Element = "Fire",
		Effect = "Burn",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		Damage = 6, -- PLACEHOLDER: per rock
		Range = 75,
		FlightTime = 0.85, -- PLACEHOLDER
		Apex = 14, -- PLACEHOLDER
		HitRadius = 0.8,
		Radius = 4.5, -- PLACEHOLDER
		EdgeForce = 0.6,
		MaxHitsEach = 2,
		Volley = { Count = 7, Stagger = 0.07, Width = 13, Depth = 3 }, -- PLACEHOLDER
		Knockback = { Push = 16, Up = 12, Ragdoll = 0, Tumble = "Blast", PushTime = 0.12 },
		Reaction = "Burn",
	},
	-- Fire + Orb + Rain (SpellBook "Fire Giant Drop"): a huge fireball falls from the sky and leaves a lake of fire.
	FireGiantDrop = {
		DisplayName = "Giant Fireball",
		ShopDesc = "Call a huge fireball down from the sky. It explodes where it lands and leaves the ground burning. Adds Burn.",
		Icon = "🔥",
		Category = "Attack",
		Form = "GiantDrop",
		Source = "BothHands",
		Pose = "GiantDrop",
		Element = "Fire",
		Effect = "Burn",
		Cooldown = 11, -- PLACEHOLDER (W-029)
		WindUp = 0.5, -- PLACEHOLDER (W-037)
		Damage = 22, -- PLACEHOLDER
		Range = 60,
		Warning = 1, -- PLACEHOLDER
		FallTime = 0.5, -- PLACEHOLDER
		Radius = 14, -- PLACEHOLDER
		EdgeForce = 0.45,
		Crater = { Radius = 9, Duration = 4, TickEvery = 0.5, TickEffect = "Burn" }, -- PLACEHOLDER
		Knockback = { Push = 60, Up = 55, Ragdoll = 1.75, Tumble = "Flip", PushTime = 0 },
		Reaction = "Burn",
	},
	-- Beam + Fire + Rain (SpellBook "Fire Sky Beam"): a column of fire from the sky that you steer; the ground it
	-- sweeps keeps burning (SkyBeam option Crater: a burning patch every few studs).
	FireSkyBeam = {
		DisplayName = "Pillar of Flame",
		ShopDesc = "Call down a pillar of fire from the sky and steer it. The ground it touches keeps burning. Adds Burn.",
		Icon = "🔥",
		Category = "Attack",
		Form = "SkyBeam",
		Source = "RightHand",
		Pose = "SkyBeam",
		Element = "Fire",
		Effect = "Burn",
		Cooldown = 10, -- PLACEHOLDER (W-029)
		WindUp = 0.5, -- PLACEHOLDER (W-037)
		Damage = 4, -- PLACEHOLDER: per tick
		Range = 60,
		Warning = 0.6, -- PLACEHOLDER
		BeamTime = 2.5, -- PLACEHOLDER
		Tick = 0.3,
		Radius = 4.5, -- PLACEHOLDER
		SteerSpeed = 14,
		Busy = 3.1, -- = Warning + BeamTime
		Crater = { Radius = 3.5, Duration = 3, TickEvery = 0.5, TickEffect = "Burn" }, -- PLACEHOLDER
		Knockback = { Push = 10, Up = 4, Ragdoll = 0, Tumble = "Blast", PushTime = 0.1 },
		Reaction = "Burn",
	},
	-- Fire + Hook + Orb (SpellBook "Fire Vortex"): a whirling ball of fire pulls everyone in, then leaves a pool of
	-- fire where it ends (Vortex option Crater).
	FireVortex = {
		DisplayName = "Inferno Vortex",
		ShopDesc = "Throw a whirling ball of fire that pulls everyone in, then leaves a pool of fire behind. Adds Burn.",
		Icon = "🔥",
		Category = "Attack",
		Form = "Vortex",
		Source = "RightHand",
		Pose = "Vortex",
		Element = "Fire",
		Effect = "Burn",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.4, -- PLACEHOLDER (W-037)
		Damage = 3, -- PLACEHOLDER: every DamageEvery s in the core
		Speed = 35,
		Range = 45,
		HitRadius = 1.5,
		Duration = 2.5, -- PLACEHOLDER
		PullRadius = 16,
		CoreRadius = 3.5,
		PullSpeed = 18,
		Swirl = 0.45,
		DamageEvery = 0.5,
		Crater = { Radius = 7, Duration = 3, TickEvery = 0.5, TickEffect = "Burn" }, -- PLACEHOLDER
		Knockback = { Push = 8, Up = 2, Ragdoll = 0, Tumble = "Blast", PushTime = 0.1 },
		Reaction = "Burn",
	},
	-- Dash + Fire + Push (SpellBook "Fire Ram"): a flaming charge that leaves a burning path and ends in a fire blast.
	FireRam = {
		DisplayName = "Blazing Charge",
		ShopDesc = "Charge forward wrapped in fire, leaving a burning path, and end with a fiery blast. Adds Burn.",
		Icon = "🔥",
		Category = "Attack",
		Form = "Dash",
		Source = "Feet",
		Pose = "Ram",
		Element = "Fire",
		Effect = "Burn",
		Cooldown = 8, -- PLACEHOLDER (W-029)
		WindUp = 0.3, -- PLACEHOLDER (W-037)
		Damage = 6, -- PLACEHOLDER
		Distance = 30,
		DashTime = 0.4,
		HitRadius = 4,
		Knockback = { Push = 45, Up = 14, Ragdoll = 0, Tumble = "Roll", PushTime = 0.2 },
		EndSlam = { Radius = 10, Damage = 14, EdgeForce = 0.5, Push = 50, Up = 60, Ragdoll = 1.5, Tumble = "Flip" }, -- PLACEHOLDER
		Trail = { Kind = "Fire", Time = 3, Width = 4, Every = 1 }, -- PLACEHOLDER
		Reaction = "Burn",
	},
	-- Dash + Fire + Rain (SpellBook "Fire Bomber Run"): dash forward while firebombs fall behind you, each leaving a
	-- small fire (Forms/BomberRun + Crater).
	FireBomberRun = {
		DisplayName = "Firebomb Run",
		ShopDesc = "Dash forward while firebombs fall behind you. Each one explodes and leaves a small fire. Adds Burn.",
		Icon = "🔥",
		Category = "Attack",
		Form = "Dash",
		Source = "Feet",
		Pose = "BomberRun",
		Element = "Fire",
		Effect = "Burn",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.3, -- PLACEHOLDER (W-037)
		Damage = 6, -- PLACEHOLDER: per bomb
		Distance = 32,
		DashTime = 0.5,
		HitRadius = 4,
		Bombs = {
			Drops = 6,
			Every = 0.08,
			Delay = 0.05,
			Behind = 3,
			Spread = 3,
			Fall = 0.35,
			Radius = 4,
			MaxHitsEach = 2,
		}, -- PLACEHOLDER
		Crater = { Radius = 3, Duration = 2.5, TickEvery = 0.5, TickEffect = "Burn" }, -- PLACEHOLDER
		Knockback = { Push = 20, Up = 30, Ragdoll = 0, Tumble = "Blast", PushTime = 0.15 },
		Reaction = "Burn",
	},
	-- Fire + Orb + Push (SpellBook "Fire Bounce Bomb"): a fireball that slams the ground each bounce, growing bigger and
	-- hotter every time (BounceBomb option Grow).
	FireBounceBomb = {
		DisplayName = "Bouncing Fireball",
		ShopDesc = "Bowl a fireball that bounces along the ground, exploding on every bounce and growing bigger each time. Adds Burn.",
		Icon = "🔥",
		Category = "Attack",
		Form = "BounceBomb",
		Source = "RightHand",
		Pose = "BounceBomb",
		Element = "Fire",
		Effect = "Burn",
		Cooldown = 8, -- PLACEHOLDER (W-029)
		WindUp = 0.4, -- PLACEHOLDER (W-037)
		Damage = 8, -- PLACEHOLDER: per bounce
		Bounces = 3,
		FirstHop = 12,
		HopLength = 13,
		HopHeight = 6,
		HopTime = 0.42,
		Radius = 6, -- PLACEHOLDER: the first bounce
		Grow = 0.3, -- each bounce 30% wider than the first. PLACEHOLDER
		EdgeForce = 0.5,
		MaxHitsEach = 2,
		Knockback = { Push = 35, Up = 45, Ragdoll = 1.25, Tumble = "Flip", PushTime = 0 },
		Reaction = "Burn",
	},
	-- Fire + Push + Wall (SpellBook "Fire Fortress"): walls of fire burst up in a ring round you, shove outward and
	-- burn whoever they touch, then fall outward in a burst of flame (Forms/Fortress).
	FireFortress = {
		DisplayName = "Ring of Fire",
		ShopDesc = "Walls of fire burst up in a ring around you, pushing and burning everyone they touch. Adds Burn.",
		Icon = "🔥",
		Category = "Attack",
		Form = "Fortress",
		Source = "Ground",
		Pose = "Fortress",
		Element = "Fire",
		Effect = "Burn",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		Damage = 0,
		Count = 6,
		StartRadius = 4,
		Radius = 10,
		Height = 8,
		Thickness = 1.2,
		Duration = 4, -- PLACEHOLDER
		Advance = { Time = 0.35, Push = 45, Up = 10, Damage = 8 }, -- PLACEHOLDER
		Crash = { Fall = 0.35, Reach = 8, Damage = 10, Push = 45, Up = 25, Ragdoll = 1, Tumble = "Flip" }, -- PLACEHOLDER
	},
	-- ===== Epic batch 3 (2026-12-12): the rest of the Fire family (10 of the 14 left). Each draws itself in
	-- Fx/<spell id>.luau (OwnSteps): the base Technique's look in fire colours plus a fire layer, or an approved fire
	-- look (Fire Wall, Fireball, Blaze Dash, Fire Mortar). Every number PLACEHOLDER. =====
	-- Fire + Orb + Strike (SpellBook "Fire Cluster Bomb"): a fireball that bursts into small fireballs.
	FireClusterBomb = {
		DisplayName = "Cluster Fireball",
		ShopDesc = "Throw a big fireball that bursts into a ring of small fireballs flying outward. Adds Burn.",
		Icon = "🔥",
		Category = "Attack",
		Form = "Bolt",
		Source = "RightHand",
		Pose = "ClusterBomb",
		Element = "Fire",
		Effect = "Burn",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		Damage = 11, -- PLACEHOLDER: the big blast (centre)
		Speed = 55,
		Range = 90,
		HitRadius = 2.2,
		Explode = { Radius = 8, EdgeForce = 0.5 }, -- PLACEHOLDER
		Cluster = {
			Count = 10,
			Speed = 75,
			Range = 24,
			HitRadius = 0.9,
			Rise = 0.12,
			Damage = 4,
			MaxHitsEach = 2,
			Knock = { Push = 16, Up = 8, Ragdoll = 0, Tumble = "Blast", PushTime = 0.1 },
		}, -- PLACEHOLDER
		Knockback = { Push = 45, Up = 35, Ragdoll = 1.25, Tumble = "Blast", PushTime = 0 },
		Reaction = "Burn",
	},
	-- Fire + Strike + Wall (SpellBook "Fire Turret"): a tower with a burning eye that shoots fireballs.
	FireTurret = {
		DisplayName = "Flame Tower",
		ShopDesc = "Raise a tower with a burning eye that shoots fireballs at nearby enemies. Adds Burn.",
		Icon = "🔥",
		Category = "Attack",
		Form = "Turret",
		Source = "Ground",
		Pose = "Turret",
		Element = "Fire",
		Effect = "Burn",
		Cooldown = 9, -- PLACEHOLDER (W-029); counted from when the tower goes away
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		Damage = 4, -- PLACEHOLDER: per fireball
		Distance = 6,
		Duration = 5.5, -- PLACEHOLDER
		Turret = { Height = 3.9, Range = 38, Every = 0.55, FirstShot = 0.5, Speed = 100, HitRadius = 1.1, Lead = 0.6 }, -- PLACEHOLDER
		Knockback = { Push = 14, Up = 6, Ragdoll = 0, Tumble = "Blast", PushTime = 0.1 },
		Reaction = "Burn",
	},
	-- Beam + Fire + Push (SpellBook "Fire Fissure"): a crack of lava, then a line of fire that keeps burning
	-- (Fissure option Crater).
	FireFissure = {
		DisplayName = "Lava Crack",
		ShopDesc = "A glowing crack races along the ground, then erupts in a line of fire that keeps burning. Adds Burn.",
		Icon = "🔥",
		Category = "Attack",
		Form = "Fissure",
		Source = "Ground",
		Pose = "Fissure",
		Element = "Fire",
		Effect = "Burn",
		Cooldown = 8, -- PLACEHOLDER (W-029)
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		Damage = 16, -- PLACEHOLDER
		Length = 42,
		Speed = 70,
		BurstDelay = 0.15,
		Width = 5,
		Crater = { Radius = 3, Duration = 3, TickEvery = 0.5, TickEffect = "Burn" }, -- PLACEHOLDER
		Knockback = { Push = 22, Up = 75, Ragdoll = 1.5, Tumble = "Flip", PushTime = 0 },
		Reaction = "Burn",
	},
	-- Fire + Hook + Push (SpellBook "Fire Crush"): ropes of fire pull everyone in, a fire slam, a burning crater.
	FireCrush = {
		DisplayName = "Inferno Crush",
		ShopDesc = "Pull everyone nearby in with ropes of fire, then slam the ground in a fiery blast that leaves it burning. Adds Burn.",
		Icon = "🔥",
		Category = "Attack",
		Form = "Crush",
		Source = "BothHands",
		Pose = "Crush",
		Element = "Fire",
		Effect = "Burn",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.4, -- PLACEHOLDER (W-037)
		Damage = 15, -- PLACEHOLDER
		Pull = { Radius = 20, Time = 0.45, StopAt = 3.5, Up = 6 },
		Busy = 0.45,
		Radius = 9,
		EdgeForce = 0.6,
		Crater = { Radius = 7, Duration = 3, TickEvery = 0.5, TickEffect = "Burn" }, -- PLACEHOLDER
		Knockback = { Push = 35, Up = 70, Ragdoll = 1.5, Tumble = "Flip", PushTime = 0 },
		Reaction = "Burn",
	},
	-- Beam + Fire + Wall (SpellBook "Fire Laser Gate"): a curtain of fire you can walk through, but it burns.
	FireLaserGate = {
		DisplayName = "Gate of Fire",
		ShopDesc = "Raise a curtain of fire. Anyone who walks through it is burned and pushed back. Adds Burn.",
		Icon = "🔥",
		Category = "Attack",
		Form = "Wall",
		Source = "Ground",
		Pose = "LaserGate",
		Element = "Fire",
		Effect = "Burn", -- anyone touching it starts burning (Forms/Wall touch effects)
		TouchRange = 2, -- studs from the wall that count as touching it
		EffectEvery = 1, -- seconds before the same player can be set alight again
		Solid = false,
		Gate = { Damage = 5, Every = 0.5, Depth = 1.5, Push = 30, Up = 8 }, -- PLACEHOLDER
		Advance = { Speed = 12, Time = 0.8, Shove = 1, Up = 4, Damage = 0 }, -- PLACEHOLDER (Q-W41)
		Crash = { Fall = 0.3, Reach = 8, Damage = 10, Push = 40, Up = 20, Ragdoll = 1, Tumble = "Flip" }, -- PLACEHOLDER
		Cooldown = 9, -- PLACEHOLDER (W-029)
		Damage = 0,
		WindUp = 0.4, -- PLACEHOLDER (W-037)
		Duration = 4.5, -- PLACEHOLDER
		Distance = 8,
		Width = 14,
		Height = 8,
		Thickness = 0.6,
		Reaction = "Burn",
	},
	-- Beam + Fire + Hook (SpellBook "Fire Tractor Beam"): a beam of fire that drags the target to you.
	FireTractorBeam = {
		DisplayName = "Flame Tether",
		ShopDesc = "Catch an enemy with a beam of fire and slowly drag them to you while they burn. Adds Burn.",
		Icon = "🔥",
		Category = "Attack",
		Form = "TractorBeam",
		Source = "BothHands",
		Pose = "TractorBeam",
		Element = "Fire",
		Effect = "Burn",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.4, -- PLACEHOLDER (W-037)
		Damage = 3, -- PLACEHOLDER: when caught, then every DamageEvery
		Range = 50,
		Radius = 1.6,
		BeamTime = 2,
		Busy = 2,
		Tick = 0.1,
		DragSpeed = 16,
		StopAt = 6,
		DamageEvery = 0.5,
		MissTime = 0.35,
		Knockback = { Push = 10, Up = 2, Ragdoll = 0, Tumble = "Blast", PushTime = 0.1 },
		Reaction = "Yank",
	},
	-- Fire + Orb + Wall (SpellBook "Fire Dome"): a dome of fire that stops spells and burns whoever touches it
	-- (Dome option Crater following the caster).
	FireDome = {
		DisplayName = "Fire Dome",
		ShopDesc = "Surround yourself with a dome of fire that stops spells and burns anyone who touches it. Adds Burn.",
		Icon = "🔥",
		Category = "Attack",
		Form = "Dome",
		Source = "Chest",
		Pose = "Dome",
		Element = "Fire",
		Effect = "Burn",
		Cooldown = 10, -- PLACEHOLDER (W-029)
		WindUp = 0.3, -- PLACEHOLDER (W-037)
		Damage = 0,
		Radius = 7,
		Duration = 2.5, -- PLACEHOLDER
		Crater = { Radius = 8, Duration = 2.5, TickEvery = 0.5, TickEffect = "Burn" }, -- = Radius + 1, Duration. PLACEHOLDER
	},
	-- Dash + Fire + Orb (SpellBook "Fire Rolling Orb"): roll inside a giant fireball, leaving a line of fire.
	FireRollingOrb = {
		DisplayName = "Rolling Fireball",
		ShopDesc = "Roll forward inside a giant fireball, knocking players aside and leaving a trail of fire. Adds Burn.",
		Icon = "🔥",
		Category = "Attack",
		Form = "Dash",
		Source = "Chest",
		Pose = "RollingOrb",
		Element = "Fire",
		Effect = "Burn",
		Cooldown = 8, -- PLACEHOLDER (W-029)
		WindUp = 0.35, -- PLACEHOLDER (W-037)
		Damage = 12, -- PLACEHOLDER
		Distance = 34,
		DashTime = 0.55,
		HitRadius = 4.5,
		Trail = { Kind = "Fire", Time = 3, Width = 4.5, Every = 1 }, -- PLACEHOLDER
		Knockback = { Push = 65, Up = 35, Ragdoll = 1.25, Tumble = "Roll", PushTime = 0 },
		Reaction = "Burn",
	},
	-- Dash + Fire + Wall (SpellBook "Fire Bulldozer"): a wall of fire that rolls forward, carrying everyone along.
	FireBulldozer = {
		DisplayName = "Fire Wave",
		ShopDesc = "Send a wall of fire rolling forward, pushing and burning everyone in its way. Adds Burn.",
		Icon = "🔥",
		Category = "Attack",
		Form = "Wall",
		Source = "Ground",
		Pose = "Bulldozer",
		Element = "Fire",
		Effect = "Burn", -- anyone touching it starts burning (Forms/Wall touch effects)
		TouchRange = 2, -- studs from the wall that count as touching it
		EffectEvery = 1, -- seconds before the same player can be set alight again
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.4, -- PLACEHOLDER (W-037)
		Damage = 0,
		Distance = 5,
		Width = 12,
		Height = 7,
		Thickness = 1.5,
		Duration = 2.2,
		Advance = { Speed = 22, Time = 1.6, Shove = 1.3, Up = 6, Damage = 10 }, -- PLACEHOLDER (Q-W41)
		Crash = { Fall = 0.35, Reach = 8, Damage = 10, Push = 50, Up = 30, Ragdoll = 1.25, Tumble = "Flip" }, -- PLACEHOLDER
	},
	-- Dash + Fire + Hook (SpellBook "Fire Grapple"): a burning hook pulls you to the spot; you land in a fire burst
	-- (Grapple option ArriveBlast).
	FireGrapple = {
		DisplayName = "Flame Grapple",
		ShopDesc = "Throw a burning hook, pull yourself to it and land in a burst of fire. Adds Burn.",
		Icon = "🔥",
		Category = "Attack",
		Form = "Grapple",
		Source = "RightHand",
		Pose = "Grapple",
		Element = "Fire",
		Effect = "Burn",
		Cooldown = 8, -- PLACEHOLDER (W-029)
		WindUp = 0.25, -- PLACEHOLDER (W-037)
		Damage = 8, -- PLACEHOLDER: anyone the body rushes into
		Range = 50,
		HitRadius = 3.5,
		Busy = 1,
		Grapple = {
			HookSpeed = 160,
			StopShort = 2.5,
			StandHeight = 3,
			PullSpeed = 70,
			MinPullTime = 0.15,
			MaxPullTime = 0.7,
			Carry = 0.25,
		},
		ArriveBlast = {
			Radius = 8,
			Damage = 9,
			EdgeForce = 0.5,
			Knock = { Push = 40, Up = 35, Ragdoll = 1, Tumble = "Blast", PushTime = 0 },
		}, -- PLACEHOLDER
		Knockback = { Push = 40, Up = 20, Ragdoll = 0, Tumble = "Roll", PushTime = 0.2 },
		Reaction = "Burn",
	},
	-- ===== Epic batch 4 (2026-12-13): the last 4 Fire + the first 6 Frost. Same pattern as batch 3: each draws itself
	-- in Fx/<spell id>.luau (OwnSteps), the base Technique's look in the Element's colours plus an Element layer
	-- (Fx/FireEpic.luau, Fx/FrostEpic.luau). Every number PLACEHOLDER. =====
	-- Beam + Fire + Orb (SpellBook "Fire Laser Orb"): a spinning fire orb that sprays jets of flame round it, then
	-- bursts (LaserOrb option EndBlast).
	FireLaserOrb = {
		DisplayName = "Spinning Fire Orb",
		ShopDesc = "Send out a spinning ball of fire that sprays jets of flame all around it, then bursts. Adds Burn.",
		Icon = "🔥",
		Category = "Attack",
		Form = "LaserOrb",
		Source = "RightHand",
		Pose = "LaserOrb",
		Element = "Fire",
		Effect = "Burn",
		Cooldown = 9, -- PLACEHOLDER (W-029); counted from when the orb goes away
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		Damage = 4, -- PLACEHOLDER: per jet that touches you
		Speed = 40,
		Range = 40,
		Hover = 3,
		Duration = 4, -- PLACEHOLDER
		Every = 0.5, -- PLACEHOLDER
		Beams = 3, -- PLACEHOLDER
		Turn = 40,
		BeamLength = 16, -- PLACEHOLDER
		BeamRadius = 1.6,
		EndBlast = {
			Radius = 9,
			Damage = 10,
			EdgeForce = 0.5,
			Knock = { Push = 45, Up = 35, Ragdoll = 1.25, Tumble = "Blast", PushTime = 0 },
		}, -- PLACEHOLDER
		Knockback = { Push = 14, Up = 4, Ragdoll = 0, Tumble = "Blast", PushTime = 0.12 },
		Reaction = "Burn",
	},
	-- Fire + Rain + Wall (SpellBook "Fire Cage"): walls of fire drop around the target; inside keeps burning (Chill).
	FireCage = {
		DisplayName = "Flame Cage",
		ShopDesc = "Walls of fire drop from the sky around your target and trap them. Anyone inside keeps burning. Adds Burn.",
		Icon = "🔥",
		Category = "Attack",
		Form = "Cage",
		Source = "RightHand",
		Pose = "Cage",
		Element = "Fire",
		Effect = "Burn",
		Cooldown = 10, -- PLACEHOLDER (W-029); counted from when the walls go away
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		Damage = 10, -- PLACEHOLDER: when the walls land
		Range = 60, -- PLACEHOLDER
		Warning = 0.8, -- PLACEHOLDER
		Height = 9, -- PLACEHOLDER
		Duration = 3, -- PLACEHOLDER
		Cage = {
			Snap = 6, -- PLACEHOLDER
			Half = 5, -- PLACEHOLDER
			Thickness = 1.2,
			Fall = 0.3, -- PLACEHOLDER
			Chill = { Every = 1 }, -- Burn given again every second inside. PLACEHOLDER
			Crash = { Fall = 0.3, Damage = 12, Push = 30, Up = 40, Ragdoll = 1.25, Tumble = "Flip" }, -- PLACEHOLDER
		},
		Knockback = { Push = 40, Up = 18, Ragdoll = 0, Tumble = "Blast", PushTime = 0.2 },
		Reaction = "Burn",
	},
	-- Fire + Hook + Wall (SpellBook "Fire Pin"): a fire hook drags the target into a wall of fire; the ground where
	-- they crumple keeps burning (Pin + Crater).
	FirePin = {
		DisplayName = "Fire Wall Slam",
		ShopDesc = "Hook your target with fire and slam them into a wall of flames. The ground there keeps burning. Adds Burn.",
		Icon = "🔥",
		Category = "Attack",
		Form = "Bolt",
		Source = "RightHand",
		Look = "Hook",
		Pose = "Pin",
		Element = "Fire",
		Effect = "Burn",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.3, -- PLACEHOLDER (W-037)
		Damage = 4, -- PLACEHOLDER: the hook's bite
		Speed = 140,
		Range = 55, -- PLACEHOLDER
		HitRadius = 1.6,
		Pull = { StopAt = 4 },
		Pin = {
			WallAt = 6, -- PLACEHOLDER
			Width = 6, -- PLACEHOLDER
			Height = 7, -- PLACEHOLDER
			Thickness = 1.2,
			WallTime = 1.6, -- PLACEHOLDER
			Damage = 12, -- PLACEHOLDER
			Bounce = 18, -- PLACEHOLDER
			Up = 14, -- PLACEHOLDER
			Ragdoll = 1.5, -- PLACEHOLDER
		},
		Crater = { Radius = 5, Duration = 3.5, TickEvery = 0.5, TickEffect = "Burn" }, -- PLACEHOLDER
		Knockback = { Push = 75, Up = 4, Ragdoll = 0, Tumble = "Blast", PushTime = 0.4 },
		Reaction = "Yank",
	},
	-- Fire + Hook + Rain (SpellBook "Fire Sky Lift"): a geyser of fire bursts out of the ground and throws the target
	-- up into the air; the spot keeps burning when they land back in it (SkyLift + Crater).
	FireSkyLift = {
		DisplayName = "Flame Geyser",
		ShopDesc = "A geyser of fire bursts from the ground under your target and throws them into the air. The spot keeps burning. Adds Burn.",
		Icon = "🔥",
		Category = "Attack",
		Form = "SkyLift",
		Source = "RightHand",
		Pose = "SkyLift",
		Element = "Fire",
		Effect = "Burn",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.4, -- PLACEHOLDER (W-037)
		Damage = 10, -- PLACEHOLDER: the grab
		Range = 60, -- PLACEHOLDER
		Warning = 0.7, -- PLACEHOLDER
		Radius = 5, -- PLACEHOLDER
		Lift = {
			Snap = 6, -- PLACEHOLDER
			Height = 14, -- PLACEHOLDER
			Time = 0.45, -- PLACEHOLDER
			Hold = 0.5, -- PLACEHOLDER
			Spin = 6,
			Drop = 40, -- PLACEHOLDER
		},
		Crater = { Radius = 5, Duration = 3.5, TickEvery = 0.5, TickEffect = "Burn" }, -- PLACEHOLDER
		Knockback = { Push = 0, Up = 0, Ragdoll = 1.5, Tumble = "Flip", PushTime = 0 },
		Reaction = "Yank",
	},
	-- Frost + Push + Strike (SpellBook "Frost Mortar"): a lobbed ice bomb that pounds the ground and leaves a patch of
	-- ice that keeps slowing (Lob + Crater, TickEffect Slow).
	FrostMortar = {
		DisplayName = "Ice Mortar",
		ShopDesc = "Lob a heavy ball of ice that smashes into the ground and leaves a patch of ice that slows. Adds Slow.",
		Icon = "🧊",
		Category = "Attack",
		Form = "Lob",
		Source = "BothHands",
		Pose = "Mortar",
		Element = "Frost",
		Effect = "Slow",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.5, -- PLACEHOLDER (W-037)
		Damage = 16, -- PLACEHOLDER
		Range = 70, -- PLACEHOLDER
		FlightTime = 0.95, -- PLACEHOLDER
		Apex = 15, -- PLACEHOLDER
		HitRadius = 1.3,
		Radius = 10, -- PLACEHOLDER
		EdgeForce = 0.45,
		Crater = { Radius = 7, Duration = 3.5, TickEvery = 0.5, TickEffect = "Slow" }, -- PLACEHOLDER
		Knockback = { Push = 45, Up = 55, Ragdoll = 1.5, Tumble = "Flip", PushTime = 0 },
		Reaction = "Flinch",
	},
	-- Beam + Frost + Strike (SpellBook "Frost Rapid Fire"): a stream of icicles, then one big icicle (Burst.Finisher).
	FrostRapidFire = {
		DisplayName = "Icicle Barrage",
		ShopDesc = "Fire a quick stream of icicles from both hands, then one big icicle. Adds Slow.",
		Icon = "🧊",
		Category = "Attack",
		Form = "Bolt",
		Source = "BothHands",
		Pose = "RapidFire",
		Element = "Frost",
		Effect = "Slow",
		Cooldown = 8, -- PLACEHOLDER (W-029)
		WindUp = 0.3, -- PLACEHOLDER (W-037)
		Damage = 3, -- PLACEHOLDER: per small icicle
		Speed = 170,
		Range = 120,
		HitRadius = 1.0,
		Burst = {
			Count = 8,
			Gap = 0.09,
			Spread = 3,
			Finisher = {
				Pause = 0.18,
				Damage = 9,
				HitRadius = 1.8,
				Knock = { Push = 50, Up = 26, Ragdoll = 1.25, Tumble = "Blast", PushTime = 0 },
			},
		}, -- PLACEHOLDER
		Busy = 0.81, -- = (Count - 1) * Gap + Finisher.Pause
		Knockback = { Push = 10, Up = 3, Ragdoll = 0, Tumble = "Blast", PushTime = 0.08 },
		Reaction = "Stagger",
	},
	-- Frost + Rain + Strike (SpellBook "Frost Volley"): a fan of icicles arcing down on the aimed area.
	FrostVolley = {
		DisplayName = "Icicle Rain",
		ShopDesc = "Throw a fan of icicles into the air that rain down on the spot you aim at. Adds Slow.",
		Icon = "🧊",
		Category = "Attack",
		Form = "Lob",
		Source = "RightHand",
		Pose = "Volley",
		Element = "Frost",
		Effect = "Slow",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		Damage = 6, -- PLACEHOLDER: per icicle
		Range = 75,
		FlightTime = 0.8, -- PLACEHOLDER
		Apex = 13, -- PLACEHOLDER
		HitRadius = 0.8,
		Radius = 4.5, -- PLACEHOLDER
		EdgeForce = 0.6,
		MaxHitsEach = 2,
		Volley = { Count = 8, Stagger = 0.06, Width = 13, Depth = 3 }, -- PLACEHOLDER
		Knockback = { Push = 14, Up = 10, Ragdoll = 0, Tumble = "Blast", PushTime = 0.12 },
		Reaction = "Flinch",
	},
	-- Dash + Frost + Strike (SpellBook "Frost Comet"): fly forward as an ice comet and explode at the end, leaving a
	-- frozen path that slows (Dash Comet + Trail, Kind Snow, Effect Slow).
	FrostComet = {
		DisplayName = "Ice Comet",
		ShopDesc = "Fly forward as an ice comet and explode where you stop, leaving a frozen path that slows. Adds Slow.",
		Icon = "🧊",
		Category = "Attack",
		Form = "Dash",
		Source = "Feet",
		Pose = "Comet",
		Element = "Frost",
		Effect = "Slow",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.35, -- PLACEHOLDER (W-037)
		Damage = 14, -- PLACEHOLDER: the blast
		Distance = 34, -- PLACEHOLDER
		DashTime = 0.38, -- PLACEHOLDER
		HitRadius = 4,
		Comet = { Radius = 10, EdgeForce = 0.45 }, -- PLACEHOLDER
		Trail = { Kind = "Snow", Effect = "Slow", Time = 3.5, Width = 5, Every = 1 }, -- PLACEHOLDER
		Knockback = { Push = 55, Up = 50, Ragdoll = 1.5, Tumble = "Flip", PushTime = 0 },
		Reaction = "Flinch",
	},
	-- Frost + Push + Wall (SpellBook "Frost Fortress"): ice walls burst up in a ring; when they fall they shatter into
	-- icicles flying outward (Fortress option Cluster).
	FrostFortress = {
		DisplayName = "Ice Fortress",
		ShopDesc = "Walls of ice burst up in a ring around you. When they fall they shatter into icicles that fly outward. Adds Slow.",
		Icon = "🧊",
		Category = "Attack",
		Form = "Fortress",
		Source = "Ground",
		Pose = "Fortress",
		Element = "Frost",
		Effect = "Slow",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		Damage = 0,
		Count = 6,
		StartRadius = 4,
		Radius = 10,
		Height = 8,
		Thickness = 1.2,
		Duration = 4, -- PLACEHOLDER
		Advance = { Time = 0.35, Push = 45, Up = 10, Damage = 8 }, -- PLACEHOLDER
		Crash = { Fall = 0.35, Reach = 8, Damage = 10, Push = 45, Up = 25, Ragdoll = 1, Tumble = "Flip" }, -- PLACEHOLDER
		Cluster = {
			Count = 12,
			Speed = 80,
			Range = 26,
			HitRadius = 0.9,
			Rise = 0.05,
			Damage = 4,
			MaxHitsEach = 2,
			Knock = { Push = 16, Up = 8, Ragdoll = 0, Tumble = "Blast", PushTime = 0.1 },
		}, -- PLACEHOLDER
	},
	-- Frost + Push + Rain (SpellBook "Frost Leap Slam"): leap and crash down; the crash sends a row of ice spikes
	-- racing on ahead (LeapSlam option Spikes, Forms/GlacierSpikes).
	FrostLeapSlam = {
		DisplayName = "Frozen Leap",
		ShopDesc = "Leap high and crash down in a burst of ice that sends a row of ice spikes racing ahead. Adds Slow.",
		Icon = "🧊",
		Category = "Attack",
		Form = "LeapSlam",
		Source = "Ground",
		Pose = "LeapSlam",
		Element = "Frost",
		Effect = "Slow",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.4, -- PLACEHOLDER (W-037)
		Damage = 16, -- PLACEHOLDER
		Range = 45, -- PLACEHOLDER
		LeapTime = 0.8, -- PLACEHOLDER
		LeapHeight = 17, -- PLACEHOLDER
		Busy = 0.8, -- = LeapTime
		Radius = 12, -- PLACEHOLDER
		EdgeForce = 0.5,
		Spikes = {
			Start = 5,
			Spacing = 4.5,
			Count = 6,
			Delay = 0.15,
			Gap = 0.07,
			Reach = 3,
			Damage = 6,
			Knock = { Push = 8, Up = 28, Ragdoll = 1, Tumble = "Flip", PushTime = 0 },
		}, -- PLACEHOLDER
		Knockback = { Push = 50, Up = 65, Ragdoll = 1.75, Tumble = "Flip", PushTime = 0 },
		Reaction = "Flinch",
	},
	-- ===== Epic batch 5 (2026-12-13): 10 more Frost. Each draws itself in Fx/<spell id>.luau (OwnSteps): the base
	-- Technique's look in frost colours plus a frost layer (Fx/FrostEpic.luau). Every twist reuses an existing option.
	-- Every number PLACEHOLDER. =====
	-- Frost + Strike + Wall (SpellBook "Frost Turret"): an ice tower that shoots icicles, then shatters, hitting anyone
	-- close (Turret option Collapse).
	FrostTurret = {
		DisplayName = "Ice Tower",
		ShopDesc = "Raise a tower of ice that shoots icicles at nearby enemies, then shatters, hitting anyone close. Adds Slow.",
		Icon = "🧊",
		Category = "Attack",
		Form = "Turret",
		Source = "Ground",
		Pose = "Turret",
		Element = "Frost",
		Effect = "Slow",
		Cooldown = 9, -- PLACEHOLDER (W-029); counted from when the tower goes away
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		Damage = 4, -- PLACEHOLDER: per icicle
		Distance = 6,
		Duration = 5.5, -- PLACEHOLDER
		Turret = { Height = 3.9, Range = 38, Every = 0.55, FirstShot = 0.5, Speed = 110, HitRadius = 1.0, Lead = 0.6 }, -- PLACEHOLDER
		Collapse = {
			Radius = 9,
			Damage = 8,
			Knock = { Push = 34, Up = 22, Ragdoll = 1, Tumble = "Flip", PushTime = 0 },
		}, -- PLACEHOLDER
		Knockback = { Push = 12, Up = 4, Ragdoll = 0, Tumble = "Blast", PushTime = 0.1 },
		Reaction = "Stagger",
	},
	-- Beam + Frost + Push (SpellBook "Frost Fissure"): a frost crack races along the ground and bursts, leaving a line
	-- of ice that slows (Fissure option Crater, TickEffect Slow).
	FrostFissure = {
		DisplayName = "Ice Crack",
		ShopDesc = "A crack of frost races along the ground, then bursts into ice and leaves a line of ice that slows. Adds Slow.",
		Icon = "🧊",
		Category = "Attack",
		Form = "Fissure",
		Source = "Ground",
		Pose = "Fissure",
		Element = "Frost",
		Effect = "Slow",
		Cooldown = 8, -- PLACEHOLDER (W-029)
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		Damage = 15, -- PLACEHOLDER
		Length = 42,
		Speed = 70,
		BurstDelay = 0.15,
		Width = 5,
		Crater = { Radius = 3, Duration = 3.5, TickEvery = 0.5, TickEffect = "Slow" }, -- PLACEHOLDER
		Knockback = { Push = 22, Up = 70, Ragdoll = 1.5, Tumble = "Flip", PushTime = 0 },
		Reaction = "Flinch",
	},
	-- Frost + Hook + Push (SpellBook "Frost Crush"): chains of ice pull everyone in, an ice slam, frozen ground (Crater).
	FrostCrush = {
		DisplayName = "Ice Crush",
		ShopDesc = "Pull everyone nearby in with chains of ice, then slam the ground and freeze it so it slows. Adds Slow.",
		Icon = "🧊",
		Category = "Attack",
		Form = "Crush",
		Source = "BothHands",
		Pose = "Crush",
		Element = "Frost",
		Effect = "Slow",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.4, -- PLACEHOLDER (W-037)
		Damage = 15, -- PLACEHOLDER
		Pull = { Radius = 20, Time = 0.45, StopAt = 3.5, Up = 6 },
		Busy = 0.45,
		Radius = 9,
		EdgeForce = 0.6,
		Crater = { Radius = 7, Duration = 3.5, TickEvery = 0.5, TickEffect = "Slow" }, -- PLACEHOLDER
		Knockback = { Push = 35, Up = 70, Ragdoll = 1.5, Tumble = "Flip", PushTime = 0 },
		Reaction = "Flinch",
	},
	-- Beam + Frost + Wall (SpellBook "Frost Laser Gate"): a curtain of freezing mist you can walk through, but it
	-- slows you and pushes you back.
	FrostLaserGate = {
		DisplayName = "Frozen Gate",
		ShopDesc = "Raise a curtain of freezing frost. Anyone who walks through it is slowed and pushed back. Adds Slow.",
		Icon = "🧊",
		Category = "Attack",
		Form = "Wall",
		Source = "Ground",
		Pose = "LaserGate",
		Element = "Frost",
		Effect = "Slow", -- anyone touching it is slowed (Forms/Wall touch effects)
		TouchRange = 2,
		EffectEvery = 1,
		Solid = false,
		Gate = { Damage = 5, Every = 0.5, Depth = 1.5, Push = 30, Up = 8 }, -- PLACEHOLDER
		Advance = { Speed = 12, Time = 0.8, Shove = 1, Up = 4, Damage = 0 }, -- PLACEHOLDER (Q-W41)
		Crash = { Fall = 0.3, Reach = 8, Damage = 10, Push = 40, Up = 20, Ragdoll = 1, Tumble = "Flip" }, -- PLACEHOLDER
		Cooldown = 9, -- PLACEHOLDER (W-029)
		Damage = 0,
		WindUp = 0.4, -- PLACEHOLDER (W-037)
		Duration = 4.5, -- PLACEHOLDER
		Distance = 8,
		Width = 14,
		Height = 8,
		Thickness = 0.6,
		Reaction = "Frozen",
	},
	-- Beam + Frost + Hook (SpellBook "Frost Tractor Beam"): a freezing beam that drags the target to you.
	FrostTractorBeam = {
		DisplayName = "Ice Tether",
		ShopDesc = "Catch an enemy with a freezing beam and slowly drag them to you while they freeze. Adds Slow.",
		Icon = "🧊",
		Category = "Attack",
		Form = "TractorBeam",
		Source = "BothHands",
		Pose = "TractorBeam",
		Element = "Frost",
		Effect = "Slow",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.4, -- PLACEHOLDER (W-037)
		Damage = 3, -- PLACEHOLDER: when caught, then every DamageEvery
		Range = 50,
		Radius = 1.6,
		BeamTime = 2,
		Busy = 2,
		Tick = 0.1,
		DragSpeed = 16,
		StopAt = 6,
		DamageEvery = 0.5,
		MissTime = 0.35,
		Knockback = { Push = 10, Up = 2, Ragdoll = 0, Tumble = "Blast", PushTime = 0.1 },
		Reaction = "Yank",
	},
	-- Frost + Orb + Wall (SpellBook "Frost Dome"): a dome of ice that stops spells; the ground round it freezes and
	-- slows anyone close (Dome option Crater following the caster).
	FrostDome = {
		DisplayName = "Ice Dome",
		ShopDesc = "Surround yourself with a dome of ice that stops spells. The ground around it freezes and slows anyone close. Adds Slow.",
		Icon = "🧊",
		Category = "Attack",
		Form = "Dome",
		Source = "Chest",
		Pose = "Dome",
		Element = "Frost",
		Effect = "Slow",
		Cooldown = 10, -- PLACEHOLDER (W-029)
		WindUp = 0.3, -- PLACEHOLDER (W-037)
		Damage = 0,
		Radius = 7,
		Duration = 2.5, -- PLACEHOLDER
		Crater = { Radius = 9, Duration = 2.5, TickEvery = 0.5, TickEffect = "Slow" }, -- PLACEHOLDER
	},
	-- Dash + Frost + Orb (SpellBook "Frost Rolling Orb"): roll inside a giant snowball, leaving a snowy path that slows.
	FrostRollingOrb = {
		DisplayName = "Giant Snowball",
		ShopDesc = "Roll forward inside a giant snowball, knocking players aside and leaving a snowy path that slows. Adds Slow.",
		Icon = "🧊",
		Category = "Attack",
		Form = "Dash",
		Source = "Chest",
		Pose = "RollingOrb",
		Element = "Frost",
		Effect = "Slow",
		Cooldown = 8, -- PLACEHOLDER (W-029)
		WindUp = 0.35, -- PLACEHOLDER (W-037)
		Damage = 12, -- PLACEHOLDER
		Distance = 34,
		DashTime = 0.55,
		HitRadius = 4.5,
		Trail = { Kind = "Snow", Effect = "Slow", Time = 3.5, Width = 5, Every = 1 }, -- PLACEHOLDER
		Knockback = { Push = 65, Up = 35, Ragdoll = 1.25, Tumble = "Roll", PushTime = 0 },
		Reaction = "Flinch",
	},
	-- Dash + Frost + Wall (SpellBook "Frost Bulldozer"): a wall of ice that drives forward, carrying everyone along.
	FrostBulldozer = {
		DisplayName = "Ice Wave",
		ShopDesc = "Send a wall of ice sliding forward, pushing everyone in its way and slowing them. Adds Slow.",
		Icon = "🧊",
		Category = "Attack",
		Form = "Wall",
		Source = "Ground",
		Pose = "Bulldozer",
		Element = "Frost",
		Effect = "Slow",
		TouchRange = 2,
		EffectEvery = 1,
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.4, -- PLACEHOLDER (W-037)
		Damage = 0,
		Distance = 5,
		Width = 12,
		Height = 7,
		Thickness = 1.5,
		Duration = 2.2,
		Advance = { Speed = 22, Time = 1.6, Shove = 1.3, Up = 6, Damage = 10 }, -- PLACEHOLDER (Q-W41)
		Crash = { Fall = 0.35, Reach = 8, Damage = 10, Push = 50, Up = 30, Ragdoll = 1.25, Tumble = "Flip" }, -- PLACEHOLDER
	},
	-- Dash + Frost + Hook (SpellBook "Frost Grapple"): an ice hook pulls you to the spot; you land in an ice burst
	-- (Grapple option ArriveBlast).
	FrostGrapple = {
		DisplayName = "Ice Grapple",
		ShopDesc = "Throw an ice hook, pull yourself to it and land in a burst of ice. Adds Slow.",
		Icon = "🧊",
		Category = "Attack",
		Form = "Grapple",
		Source = "RightHand",
		Pose = "Grapple",
		Element = "Frost",
		Effect = "Slow",
		Cooldown = 8, -- PLACEHOLDER (W-029)
		WindUp = 0.25, -- PLACEHOLDER (W-037)
		Damage = 8, -- PLACEHOLDER
		Range = 50,
		HitRadius = 3.5,
		Busy = 1,
		Grapple = {
			HookSpeed = 160,
			StopShort = 2.5,
			StandHeight = 3,
			PullSpeed = 70,
			MinPullTime = 0.15,
			MaxPullTime = 0.7,
			Carry = 0.25,
		},
		ArriveBlast = {
			Radius = 8,
			Damage = 9,
			EdgeForce = 0.5,
			Knock = { Push = 40, Up = 35, Ragdoll = 1, Tumble = "Blast", PushTime = 0 },
		}, -- PLACEHOLDER
		Knockback = { Push = 40, Up = 20, Ragdoll = 0, Tumble = "Roll", PushTime = 0.2 },
		Reaction = "Flinch",
	},
	-- Beam + Frost + Orb (SpellBook "Frost Laser Orb"): a spinning ice orb that fires freezing beams round it, then
	-- shatters (LaserOrb option EndBlast).
	FrostLaserOrb = {
		DisplayName = "Spinning Ice Orb",
		ShopDesc = "Send out a spinning ball of ice that fires freezing beams all around it, then shatters. Adds Slow.",
		Icon = "🧊",
		Category = "Attack",
		Form = "LaserOrb",
		Source = "RightHand",
		Pose = "LaserOrb",
		Element = "Frost",
		Effect = "Slow",
		Cooldown = 9, -- PLACEHOLDER (W-029); counted from when the orb goes away
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		Damage = 4, -- PLACEHOLDER: per beam
		Speed = 40,
		Range = 40,
		Hover = 3,
		Duration = 4, -- PLACEHOLDER
		Every = 0.5, -- PLACEHOLDER
		Beams = 3, -- PLACEHOLDER
		Turn = 40,
		BeamLength = 17, -- PLACEHOLDER
		BeamRadius = 1.5,
		EndBlast = {
			Radius = 9,
			Damage = 10,
			EdgeForce = 0.5,
			Knock = { Push = 45, Up = 35, Ragdoll = 1.25, Tumble = "Blast", PushTime = 0 },
		}, -- PLACEHOLDER
		Knockback = { Push = 14, Up = 4, Ragdoll = 0, Tumble = "Blast", PushTime = 0.12 },
		Reaction = "Stagger",
	},
	-- ===== Epic batch 6 (2026-12-13): the last 9 Frost (Frost family done) + the first Earth. Each draws itself in
	-- Fx/<spell id>.luau (OwnSteps): the base Technique's look in the Element's colours plus an Element layer. Every
	-- twist reuses an existing option. Every number PLACEHOLDER. =====
	-- Frost + Orb + Push (SpellBook "Frost Bounce Bomb"): an ice bomb that bounces, bursting bigger each bounce (Grow).
	FrostBounceBomb = {
		DisplayName = "Bouncing Ice Bomb",
		ShopDesc = "Bowl a ball of ice that bounces along the ground, bursting on every bounce and growing bigger each time. Adds Slow.",
		Icon = "🧊",
		Category = "Attack",
		Form = "BounceBomb",
		Source = "RightHand",
		Pose = "BounceBomb",
		Element = "Frost",
		Effect = "Slow",
		Cooldown = 8, -- PLACEHOLDER (W-029)
		WindUp = 0.4, -- PLACEHOLDER (W-037)
		Damage = 8, -- PLACEHOLDER: per bounce
		Bounces = 3,
		FirstHop = 12,
		HopLength = 13,
		HopHeight = 6,
		HopTime = 0.42,
		Radius = 6, -- PLACEHOLDER: the first bounce
		Grow = 0.3, -- PLACEHOLDER
		EdgeForce = 0.5,
		MaxHitsEach = 2,
		Knockback = { Push = 35, Up = 45, Ragdoll = 1.25, Tumble = "Flip", PushTime = 0 },
		Reaction = "Flinch",
	},
	-- Dash + Frost + Push (SpellBook "Frost Ram"): charge forward and slam; ice spikes burst up along the path behind
	-- (Dash EndSlam + Spikes, Forms/GlacierSpikes).
	FrostRam = {
		DisplayName = "Ice Charge",
		ShopDesc = "Charge forward and slam at the end, while ice spikes burst up along the path behind you. Adds Slow.",
		Icon = "🧊",
		Category = "Attack",
		Form = "Dash",
		Source = "Feet",
		Pose = "Ram",
		Element = "Frost",
		Effect = "Slow",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.3, -- PLACEHOLDER (W-037)
		Damage = 6, -- PLACEHOLDER
		Distance = 30,
		DashTime = 0.4,
		HitRadius = 4,
		Knockback = { Push = 45, Up = 14, Ragdoll = 0, Tumble = "Roll", PushTime = 0.2 },
		EndSlam = { Radius = 10, Damage = 14, EdgeForce = 0.5, Push = 50, Up = 60, Ragdoll = 1.5, Tumble = "Flip" }, -- PLACEHOLDER
		Spikes = {
			Spacing = 4.5,
			Count = 6,
			StopShort = 6,
			Delay = 0.1,
			Gap = 0.05,
			Reach = 3,
			Damage = 6,
			Knock = { Push = 6, Up = 28, Ragdoll = 1, Tumble = "Flip", PushTime = 0 },
		}, -- PLACEHOLDER
		Reaction = "Flinch",
	},
	-- Beam + Frost + Rain (SpellBook "Frost Sky Beam"): a freezing beam from the sky you steer; the ground it touches
	-- freezes and slows (SkyBeam + Crater).
	FrostSkyBeam = {
		DisplayName = "Frozen Sky Beam",
		ShopDesc = "Call down a freezing beam from the sky and steer it. The ground it touches freezes and slows. Adds Slow.",
		Icon = "🧊",
		Category = "Attack",
		Form = "SkyBeam",
		Source = "RightHand",
		Pose = "SkyBeam",
		Element = "Frost",
		Effect = "Slow",
		Cooldown = 10, -- PLACEHOLDER (W-029)
		WindUp = 0.5, -- PLACEHOLDER (W-037)
		Damage = 4, -- PLACEHOLDER: per tick
		Range = 60,
		Warning = 0.6, -- PLACEHOLDER
		BeamTime = 2.5, -- PLACEHOLDER
		Tick = 0.3,
		Radius = 4.5, -- PLACEHOLDER
		SteerSpeed = 14,
		Busy = 3.1, -- = Warning + BeamTime
		Crater = { Radius = 3.5, Duration = 3, TickEvery = 0.5, TickEffect = "Slow" }, -- PLACEHOLDER
		Knockback = { Push = 10, Up = 4, Ragdoll = 0, Tumble = "Blast", PushTime = 0.1 },
		Reaction = "Frozen",
	},
	-- Beam + Dash + Frost (SpellBook "Frost Lance"): dash with an ice lance held ahead, leaving a snowy path that slows.
	FrostLance = {
		DisplayName = "Ice Lance",
		ShopDesc = "Dash forward with a lance of ice held out in front, leaving a snowy path that slows. Adds Slow.",
		Icon = "🧊",
		Category = "Attack",
		Form = "Dash",
		Source = "RightHand",
		Pose = "Lance",
		Element = "Frost",
		Effect = "Slow",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.4, -- PLACEHOLDER (W-037)
		Damage = 14, -- PLACEHOLDER
		Distance = 32, -- PLACEHOLDER
		DashTime = 0.35, -- PLACEHOLDER
		HitRadius = 4,
		Lance = { Reach = 13, Width = 2.2 }, -- PLACEHOLDER
		Trail = { Kind = "Snow", Effect = "Slow", Time = 3, Width = 4, Every = 1 }, -- PLACEHOLDER
		Knockback = { Push = 55, Up = 25, Ragdoll = 1.25, Tumble = "Roll", PushTime = 0 },
		Reaction = "Flinch",
	},
	-- Frost + Orb + Rain (SpellBook "Frost Giant Drop"): an iceberg falls from the sky and leaves a frozen lake
	-- (GiantDrop + Crater).
	FrostGiantDrop = {
		DisplayName = "Falling Iceberg",
		ShopDesc = "Drop a huge iceberg from the sky. It smashes where it lands and leaves a patch of ice that slows. Adds Slow.",
		Icon = "🧊",
		Category = "Attack",
		Form = "GiantDrop",
		Source = "BothHands",
		Pose = "GiantDrop",
		Element = "Frost",
		Effect = "Slow",
		Cooldown = 11, -- PLACEHOLDER (W-029)
		WindUp = 0.5, -- PLACEHOLDER (W-037)
		Damage = 22, -- PLACEHOLDER
		Range = 60,
		Warning = 1, -- PLACEHOLDER
		FallTime = 0.5, -- PLACEHOLDER
		Radius = 14, -- PLACEHOLDER
		EdgeForce = 0.45,
		Crater = { Radius = 9, Duration = 4, TickEvery = 0.5, TickEffect = "Slow" }, -- PLACEHOLDER
		Knockback = { Push = 60, Up = 55, Ragdoll = 1.75, Tumble = "Flip", PushTime = 0 },
		Reaction = "Flinch",
	},
	-- Frost + Hook + Orb (SpellBook "Frost Vortex"): a whirling ball of snow that pulls everyone in, then leaves a
	-- patch of ice (Vortex + Crater).
	FrostVortex = {
		DisplayName = "Freezing Whirlwind",
		ShopDesc = "Throw a whirling ball of snow that pulls everyone in, then leaves a patch of ice that slows. Adds Slow.",
		Icon = "🧊",
		Category = "Attack",
		Form = "Vortex",
		Source = "RightHand",
		Pose = "Vortex",
		Element = "Frost",
		Effect = "Slow",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.4, -- PLACEHOLDER (W-037)
		Damage = 3, -- PLACEHOLDER: every DamageEvery s in the core
		Speed = 35,
		Range = 45,
		HitRadius = 1.5,
		Duration = 2.5, -- PLACEHOLDER
		PullRadius = 16,
		CoreRadius = 3.5,
		PullSpeed = 18,
		Swirl = 0.45,
		DamageEvery = 0.5,
		Crater = { Radius = 7, Duration = 3, TickEvery = 0.5, TickEffect = "Slow" }, -- PLACEHOLDER
		Knockback = { Push = 8, Up = 2, Ragdoll = 0, Tumble = "Blast", PushTime = 0.1 },
		Reaction = "Frozen",
	},
	-- Frost + Hook + Wall (SpellBook "Frost Pin"): an ice hook drags the target into a wall of ice; the ground there
	-- freezes (Pin + Crater).
	FrostPin = {
		DisplayName = "Ice Wall Slam",
		ShopDesc = "Hook your target with ice and slam them into a wall of ice. The ground there freezes and slows. Adds Slow.",
		Icon = "🧊",
		Category = "Attack",
		Form = "Bolt",
		Source = "RightHand",
		Look = "Hook",
		Pose = "Pin",
		Element = "Frost",
		Effect = "Slow",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.3, -- PLACEHOLDER (W-037)
		Damage = 4, -- PLACEHOLDER: the hook's bite
		Speed = 140,
		Range = 55, -- PLACEHOLDER
		HitRadius = 1.6,
		Pull = { StopAt = 4 },
		Pin = {
			WallAt = 6, -- PLACEHOLDER
			Width = 6, -- PLACEHOLDER
			Height = 7, -- PLACEHOLDER
			Thickness = 1.2,
			WallTime = 1.6, -- PLACEHOLDER
			Damage = 12, -- PLACEHOLDER
			Bounce = 18, -- PLACEHOLDER
			Up = 14, -- PLACEHOLDER
			Ragdoll = 1.5, -- PLACEHOLDER
		},
		Crater = { Radius = 5, Duration = 3.5, TickEvery = 0.5, TickEffect = "Slow" }, -- PLACEHOLDER
		Knockback = { Push = 75, Up = 4, Ragdoll = 0, Tumble = "Blast", PushTime = 0.4 },
		Reaction = "Yank",
	},
	-- Frost + Hook + Rain (SpellBook "Frost Sky Lift"): a pillar of ice bursts up under the target and lifts them into
	-- the air; the spot stays frozen (SkyLift + Crater).
	FrostSkyLift = {
		DisplayName = "Ice Pillar",
		ShopDesc = "A pillar of ice bursts up under your target and lifts them into the air. The spot stays frozen and slows. Adds Slow.",
		Icon = "🧊",
		Category = "Attack",
		Form = "SkyLift",
		Source = "RightHand",
		Pose = "SkyLift",
		Element = "Frost",
		Effect = "Slow",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.4, -- PLACEHOLDER (W-037)
		Damage = 10, -- PLACEHOLDER: the grab
		Range = 60, -- PLACEHOLDER
		Warning = 0.7, -- PLACEHOLDER
		Radius = 5, -- PLACEHOLDER
		Lift = {
			Snap = 6, -- PLACEHOLDER
			Height = 14, -- PLACEHOLDER
			Time = 0.45, -- PLACEHOLDER
			Hold = 0.5, -- PLACEHOLDER
			Spin = 6,
			Drop = 40, -- PLACEHOLDER
		},
		Crater = { Radius = 5, Duration = 3.5, TickEvery = 0.5, TickEffect = "Slow" }, -- PLACEHOLDER
		Knockback = { Push = 0, Up = 0, Ragdoll = 1.5, Tumble = "Flip", PushTime = 0 },
		Reaction = "Yank",
	},
	-- Dash + Frost + Rain (SpellBook "Frost Bomber Run"): dash while ice bombs fall behind; each leaves a small patch of
	-- ice (Dash Bombs + Crater).
	FrostBomberRun = {
		DisplayName = "Ice Bomb Run",
		ShopDesc = "Dash forward while ice bombs fall behind you. Each one smashes and leaves a small patch of ice that slows. Adds Slow.",
		Icon = "🧊",
		Category = "Attack",
		Form = "Dash",
		Source = "Feet",
		Pose = "BomberRun",
		Element = "Frost",
		Effect = "Slow",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.3, -- PLACEHOLDER (W-037)
		Damage = 6, -- PLACEHOLDER: per bomb
		Distance = 32,
		DashTime = 0.5,
		HitRadius = 4,
		Bombs = {
			Drops = 6,
			Every = 0.08,
			Delay = 0.05,
			Behind = 3,
			Spread = 3,
			Fall = 0.35,
			Radius = 4,
			MaxHitsEach = 2,
		}, -- PLACEHOLDER
		Crater = { Radius = 3, Duration = 2.5, TickEvery = 0.5, TickEffect = "Slow" }, -- PLACEHOLDER
		Knockback = { Push = 20, Up = 30, Ragdoll = 0, Tumble = "Blast", PushTime = 0.15 },
		Reaction = "Flinch",
	},
	-- Dash + Earth + Orb (SpellBook "Earth Rolling Orb"): roll forward inside a boulder and crash at the end, throwing
	-- everyone near up into the air (Dash EndSlam; Effect Launch, Earth's effect).
	EarthRollingOrb = {
		DisplayName = "Boulder Rush",
		ShopDesc = "Roll forward inside a huge boulder, knocking players aside, then crash and throw everyone near into the air. Adds Launch.",
		Icon = "🪨",
		Category = "Attack",
		Form = "Dash",
		Source = "Chest",
		Pose = "RollingOrb",
		Element = "Earth",
		Effect = "Launch",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.35, -- PLACEHOLDER (W-037)
		Damage = 10, -- PLACEHOLDER
		Distance = 34,
		DashTime = 0.55,
		HitRadius = 4.5,
		EndSlam = { Radius = 10, Damage = 12, EdgeForce = 0.5, Push = 35, Up = 55, Ragdoll = 1.5, Tumble = "Flip" }, -- PLACEHOLDER
		Knockback = { Push = 60, Up = 30, Ragdoll = 1.25, Tumble = "Roll", PushTime = 0 },
		Reaction = "Flinch",
	},
	-- ===== Epic batch 7 (2026-12-13): 20 Earth. Earth's effect is Launch (every hit throws the body up; it is a hit
	-- shape, not a status), so the twists are extra hits drawn as rock. Each draws itself in Fx/<spell id>.luau
	-- (OwnSteps) with the shared Fx/EarthEpic kit. Copied from the approved Fire / Frost twin; every number PLACEHOLDER. =====
	-- Earth + Mortar (Earth + Push + Strike): a heavy boulder lobbed in an arc (Lob).
	EarthMortar = {
		DisplayName = "Boulder Mortar",
		ShopDesc = "Lob a heavy boulder that smashes into the ground and throws everyone near it into the air. Adds Launch.",
		Icon = "🪨",
		Category = "Attack",
		Form = "Lob",
		Source = "BothHands",
		Pose = "Mortar",
		Element = "Earth",
		Effect = "Launch",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.5, -- PLACEHOLDER (W-037)
		Damage = 16, -- PLACEHOLDER
		Range = 70, -- PLACEHOLDER
		FlightTime = 0.95, -- PLACEHOLDER
		Apex = 15, -- PLACEHOLDER
		HitRadius = 1.3,
		Radius = 10, -- PLACEHOLDER
		EdgeForce = 0.45,
		Knockback = { Push = 45, Up = 55, Ragdoll = 1.5, Tumble = "Flip", PushTime = 0 },
		Reaction = "Flinch",
	},
	-- Earth + Rapid Fire: a burst of rocks and a big finisher (Bolt Burst + Finisher).
	EarthRapidFire = {
		DisplayName = "Rock Barrage",
		ShopDesc = "Fire a quick stream of small rocks, ending with one big boulder. Adds Launch.",
		Icon = "🪨",
		Category = "Attack",
		Form = "Bolt",
		Source = "BothHands",
		Pose = "RapidFire",
		Element = "Earth",
		Effect = "Launch",
		Cooldown = 8, -- PLACEHOLDER (W-029)
		WindUp = 0.3, -- PLACEHOLDER (W-037)
		Damage = 3, -- PLACEHOLDER: per small icicle
		Speed = 170,
		Range = 120,
		HitRadius = 1.0,
		Burst = {
			Count = 8,
			Gap = 0.09,
			Spread = 3,
			Finisher = {
				Pause = 0.18,
				Damage = 9,
				HitRadius = 1.8,
				Knock = { Push = 50, Up = 26, Ragdoll = 1.25, Tumble = "Blast", PushTime = 0 },
			},
		}, -- PLACEHOLDER
		Busy = 0.81, -- = (Count - 1) * Gap + Finisher.Pause
		Knockback = { Push = 10, Up = 3, Ragdoll = 0, Tumble = "Blast", PushTime = 0.08 },
		Reaction = "Stagger",
	},
	-- Earth + Cluster Bomb: a boulder that bursts into rock shots (Bolt Explode + Cluster).
	EarthClusterBomb = {
		DisplayName = "Cluster Boulder",
		ShopDesc = "Throw a boulder that bursts into a spray of rocks flying outward. Adds Launch.",
		Icon = "🪨",
		Category = "Attack",
		Form = "Bolt",
		Source = "RightHand",
		Pose = "ClusterBomb",
		Element = "Earth",
		Effect = "Launch",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		Damage = 11, -- PLACEHOLDER: the big blast (centre)
		Speed = 55,
		Range = 90,
		HitRadius = 2.2,
		Explode = { Radius = 8, EdgeForce = 0.5 }, -- PLACEHOLDER
		Cluster = {
			Count = 10,
			Speed = 75,
			Range = 24,
			HitRadius = 0.9,
			Rise = 0.12,
			Damage = 4,
			MaxHitsEach = 2,
			Knock = { Push = 16, Up = 8, Ragdoll = 0, Tumble = "Blast", PushTime = 0.1 },
		}, -- PLACEHOLDER
		Knockback = { Push = 45, Up = 35, Ragdoll = 1.25, Tumble = "Blast", PushTime = 0 },
		Reaction = "Flinch",
	},
	-- Earth + Turret: a stone tower; when it ends it crumbles and hits anyone near (Turret + Collapse).
	EarthTurret = {
		DisplayName = "Stone Tower",
		ShopDesc = "Raise a stone tower that throws rocks at nearby players, then crumbles and hits anyone close. Adds Launch.",
		Icon = "🪨",
		Category = "Attack",
		Form = "Turret",
		Source = "Ground",
		Pose = "Turret",
		Element = "Earth",
		Effect = "Launch",
		Cooldown = 9, -- PLACEHOLDER (W-029); counted from when the tower goes away
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		Damage = 4, -- PLACEHOLDER: per icicle
		Distance = 6,
		Duration = 5.5, -- PLACEHOLDER
		Turret = { Height = 3.9, Range = 38, Every = 0.55, FirstShot = 0.5, Speed = 110, HitRadius = 1.0, Lead = 0.6 }, -- PLACEHOLDER
		Collapse = {
			Radius = 9,
			Damage = 8,
			Knock = { Push = 34, Up = 22, Ragdoll = 1, Tumble = "Flip", PushTime = 0 },
		}, -- PLACEHOLDER
		Knockback = { Push = 12, Up = 4, Ragdoll = 0, Tumble = "Blast", PushTime = 0.1 },
		Reaction = "Stagger",
	},
	-- Earth + Volley: rocks arcing down on the aimed area (Rain Volley).
	EarthVolley = {
		DisplayName = "Rock Shower",
		ShopDesc = "Throw a fan of rocks that arc down on the spot you aim at. Adds Launch.",
		Icon = "🪨",
		Category = "Attack",
		Form = "Lob",
		Source = "RightHand",
		Pose = "Volley",
		Element = "Earth",
		Effect = "Launch",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		Damage = 6, -- PLACEHOLDER: per icicle
		Range = 75,
		FlightTime = 0.8, -- PLACEHOLDER
		Apex = 13, -- PLACEHOLDER
		HitRadius = 0.8,
		Radius = 4.5, -- PLACEHOLDER
		EdgeForce = 0.6,
		MaxHitsEach = 2,
		Volley = { Count = 8, Stagger = 0.06, Width = 13, Depth = 3 }, -- PLACEHOLDER
		Knockback = { Push = 14, Up = 10, Ragdoll = 0, Tumble = "Blast", PushTime = 0.12 },
		Reaction = "Flinch",
	},
	-- Earth + Harpoon: a long-range stone hook (Bolt Pull).
	EarthHarpoon = {
		DisplayName = "Stone Harpoon",
		ShopDesc = "Throw a long stone harpoon that drags your target to you. Adds Launch.",
		Icon = "🪨",
		Category = "Attack",
		Form = "Bolt",
		Source = "RightHand",
		Pose = "Harpoon",
		Element = "Earth",
		Effect = "Launch",
		Cooldown = 10, -- PLACEHOLDER (W-029)
		WindUp = 0.4, -- PLACEHOLDER (W-037)
		Damage = 8, -- PLACEHOLDER
		Speed = 190,
		Range = 110, -- PLACEHOLDER
		HitRadius = 1.4,
		Pull = { StopAt = 5 },
		Knockback = { Push = 100, Up = 6, Ragdoll = 0, Tumble = "Blast", PushTime = 0.7 }, -- pull speed
		Reaction = "Yank",
	},
	-- Earth + Comet: fly as a meteor and crash (Dash Comet).
	EarthComet = {
		DisplayName = "Meteor Dash",
		ShopDesc = "Fly forward as a meteor and crash with a huge blast that throws everyone into the air. Adds Launch.",
		Icon = "🪨",
		Category = "Attack",
		Form = "Dash",
		Source = "Feet",
		Pose = "Comet",
		Element = "Earth",
		Effect = "Launch",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.35, -- PLACEHOLDER (W-037)
		Damage = 14, -- PLACEHOLDER: the blast
		Distance = 34, -- PLACEHOLDER
		DashTime = 0.38, -- PLACEHOLDER
		HitRadius = 4,
		Comet = { Radius = 10, EdgeForce = 0.45 }, -- PLACEHOLDER
		Knockback = { Push = 55, Up = 50, Ragdoll = 1.5, Tumble = "Flip", PushTime = 0 },
		Reaction = "Flinch",
	},
	-- Earth + Fissure: a crack that bursts into stone spikes (Fissure).
	EarthFissure = {
		DisplayName = "Earth Crack",
		ShopDesc = "A crack races along the ground, then stone spikes burst up all along it. Adds Launch.",
		Icon = "🪨",
		Category = "Attack",
		Form = "Fissure",
		Source = "Ground",
		Pose = "Fissure",
		Element = "Earth",
		Effect = "Launch",
		Cooldown = 8, -- PLACEHOLDER (W-029)
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		Damage = 16, -- PLACEHOLDER
		Length = 42,
		Speed = 70,
		BurstDelay = 0.15,
		Width = 5,
		Knockback = { Push = 22, Up = 75, Ragdoll = 1.5, Tumble = "Flip", PushTime = 0 },
		Reaction = "Flinch",
	},
	-- Earth + Bounce Bomb: a bouncing boulder (BounceBomb).
	EarthBounceBomb = {
		DisplayName = "Bouncing Boulder",
		ShopDesc = "Bowl a boulder that bounces along the ground, smashing on every bounce and growing bigger each time. Adds Launch.",
		Icon = "🪨",
		Category = "Attack",
		Form = "BounceBomb",
		Source = "RightHand",
		Pose = "BounceBomb",
		Element = "Earth",
		Effect = "Launch",
		Cooldown = 8, -- PLACEHOLDER (W-029)
		WindUp = 0.4, -- PLACEHOLDER (W-037)
		Damage = 8, -- PLACEHOLDER: per bounce
		Bounces = 3,
		FirstHop = 12,
		HopLength = 13,
		HopHeight = 6,
		HopTime = 0.42,
		Radius = 6, -- PLACEHOLDER: the first bounce
		Grow = 0.3, -- PLACEHOLDER
		EdgeForce = 0.5,
		MaxHitsEach = 2,
		Knockback = { Push = 35, Up = 45, Ragdoll = 1.25, Tumble = "Flip", PushTime = 0 },
		Reaction = "Flinch",
	},
	-- Earth + Crush: pull in, then a rock slam (Crush).
	EarthCrush = {
		DisplayName = "Earth Crush",
		ShopDesc = "Pull everyone nearby in, then slam the ground and throw them all into the air. Adds Launch.",
		Icon = "🪨",
		Category = "Attack",
		Form = "Crush",
		Source = "BothHands",
		Pose = "Crush",
		Element = "Earth",
		Effect = "Launch",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.4, -- PLACEHOLDER (W-037)
		Damage = 15, -- PLACEHOLDER
		Pull = { Radius = 20, Time = 0.45, StopAt = 3.5, Up = 6 },
		Busy = 0.45,
		Radius = 9,
		EdgeForce = 0.6,
		Knockback = { Push = 35, Up = 70, Ragdoll = 1.5, Tumble = "Flip", PushTime = 0 },
		Reaction = "Flinch",
	},
	-- Earth + Ram: charge, slam, stone spikes along the path (Dash EndSlam + Spikes).
	EarthRam = {
		DisplayName = "Rock Charge",
		ShopDesc = "Charge forward and slam at the end, while stone spikes burst up along the path behind you. Adds Launch.",
		Icon = "🪨",
		Category = "Attack",
		Form = "Dash",
		Source = "Feet",
		Pose = "Ram",
		Element = "Earth",
		Effect = "Launch",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.3, -- PLACEHOLDER (W-037)
		Damage = 6, -- PLACEHOLDER
		Distance = 30,
		DashTime = 0.4,
		HitRadius = 4,
		Knockback = { Push = 45, Up = 14, Ragdoll = 0, Tumble = "Roll", PushTime = 0.2 },
		EndSlam = { Radius = 10, Damage = 14, EdgeForce = 0.5, Push = 50, Up = 60, Ragdoll = 1.5, Tumble = "Flip" }, -- PLACEHOLDER
		Spikes = {
			Spacing = 4.5,
			Count = 6,
			StopShort = 6,
			Delay = 0.1,
			Gap = 0.05,
			Reach = 3,
			Damage = 6,
			Knock = { Push = 6, Up = 28, Ragdoll = 1, Tumble = "Flip", PushTime = 0 },
		}, -- PLACEHOLDER
		Reaction = "Flinch",
	},
	-- Earth + Laser Orb: a rock orb spinning beams, bursting at the end (LaserOrb + EndBlast).
	EarthLaserOrb = {
		DisplayName = "Spinning Rock Orb",
		ShopDesc = "Throw a floating rock orb that fires short beams around it, then bursts. Adds Launch.",
		Icon = "🪨",
		Category = "Attack",
		Form = "LaserOrb",
		Source = "RightHand",
		Pose = "LaserOrb",
		Element = "Earth",
		Effect = "Launch",
		Cooldown = 9, -- PLACEHOLDER (W-029); counted from when the orb goes away
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		Damage = 4, -- PLACEHOLDER: per jet that touches you
		Speed = 40,
		Range = 40,
		Hover = 3,
		Duration = 4, -- PLACEHOLDER
		Every = 0.5, -- PLACEHOLDER
		Beams = 3, -- PLACEHOLDER
		Turn = 40,
		BeamLength = 16, -- PLACEHOLDER
		BeamRadius = 1.6,
		EndBlast = {
			Radius = 9,
			Damage = 10,
			EdgeForce = 0.5,
			Knock = { Push = 45, Up = 35, Ragdoll = 1.25, Tumble = "Blast", PushTime = 0 },
		}, -- PLACEHOLDER
		Knockback = { Push = 14, Up = 4, Ragdoll = 0, Tumble = "Blast", PushTime = 0.12 },
		Reaction = "Flinch",
	},
	-- Earth + Laser Gate: a gate of beams (Wall Solid=false + Gate).
	EarthLaserGate = {
		DisplayName = "Stone Gate",
		ShopDesc = "Raise a gate of glowing beams. Anyone walking through is thrown back into the air. Adds Launch.",
		Icon = "🪨",
		Category = "Attack",
		Form = "Wall",
		Source = "Ground",
		Pose = "LaserGate",
		Element = "Earth",
		Effect = "Launch", -- every beam bite throws the body up (HitService); touching gives nothing
		TouchEffects = {},
		TouchRange = 0,
		EffectEvery = 1,
		Solid = false,
		Gate = { Damage = 5, Every = 0.5, Depth = 1.5, Push = 30, Up = 8 }, -- PLACEHOLDER
		Advance = { Speed = 12, Time = 0.8, Shove = 1, Up = 4, Damage = 0 }, -- PLACEHOLDER (Q-W41)
		Crash = { Fall = 0.3, Reach = 8, Damage = 10, Push = 40, Up = 20, Ragdoll = 1, Tumble = "Flip" }, -- PLACEHOLDER
		Cooldown = 9, -- PLACEHOLDER (W-029)
		Damage = 0,
		WindUp = 0.4, -- PLACEHOLDER (W-037)
		Duration = 4.5, -- PLACEHOLDER
		Distance = 8,
		Width = 14,
		Height = 8,
		Thickness = 0.6,
		Reaction = "Flinch",
	},
	-- Earth + Sky Beam: a beam from the sky you steer (SkyBeam).
	EarthSkyBeam = {
		DisplayName = "Quake Beam",
		ShopDesc = "Call down a shaking beam from the sky and steer it. The ground under it cracks and throws people up. Adds Launch.",
		Icon = "🪨",
		Category = "Attack",
		Form = "SkyBeam",
		Source = "RightHand",
		Pose = "SkyBeam",
		Element = "Earth",
		Effect = "Launch",
		Cooldown = 10, -- PLACEHOLDER (W-029)
		WindUp = 0.5, -- PLACEHOLDER (W-037)
		Damage = 4, -- PLACEHOLDER: per tick
		Range = 60,
		Warning = 0.6, -- PLACEHOLDER
		BeamTime = 2.5, -- PLACEHOLDER
		Tick = 0.3,
		Radius = 4.5, -- PLACEHOLDER
		SteerSpeed = 14,
		Busy = 3.1, -- = Warning + BeamTime
		Knockback = { Push = 10, Up = 4, Ragdoll = 0, Tumble = "Blast", PushTime = 0.1 },
		Reaction = "Flinch",
	},
	-- Earth + Tractor Beam (TractorBeam).
	EarthTractorBeam = {
		DisplayName = "Stone Tether",
		ShopDesc = "A beam that grabs your target and slowly drags them to you. Adds Launch.",
		Icon = "🪨",
		Category = "Attack",
		Form = "TractorBeam",
		Source = "BothHands",
		Pose = "TractorBeam",
		Element = "Earth",
		Effect = "Launch",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.4, -- PLACEHOLDER (W-037)
		Damage = 3, -- PLACEHOLDER: when caught, then every DamageEvery
		Range = 50,
		Radius = 1.6,
		BeamTime = 2,
		Busy = 2,
		Tick = 0.1,
		DragSpeed = 16,
		StopAt = 6,
		DamageEvery = 0.5,
		MissTime = 0.35,
		Knockback = { Push = 10, Up = 2, Ragdoll = 0, Tumble = "Blast", PushTime = 0.1 },
		Reaction = "Yank",
	},
	-- Earth + Lance: dash with a stone lance ahead (Dash Lance).
	EarthLance = {
		DisplayName = "Stone Lance",
		ShopDesc = "Dash forward with a lance of stone held out in front, throwing aside anyone in the way. Adds Launch.",
		Icon = "🪨",
		Category = "Attack",
		Form = "Dash",
		Source = "RightHand",
		Pose = "Lance",
		Element = "Earth",
		Effect = "Launch",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.4, -- PLACEHOLDER (W-037)
		Damage = 14, -- PLACEHOLDER: anyone the lance or the body passes, once
		Distance = 32, -- PLACEHOLDER
		DashTime = 0.35, -- PLACEHOLDER
		HitRadius = 4,
		Lance = { Reach = 13, Width = 2.2 }, -- PLACEHOLDER
		Knockback = { Push = 55, Up = 25, Ragdoll = 1.25, Tumble = "Roll", PushTime = 0 },
		Reaction = "Flinch",
	},
	-- Earth + Dome: a stone shield (Dome). Launch has no shield form: no Crater (Launch is a hit shape, not a status).
	EarthDome = {
		DisplayName = "Stone Dome",
		ShopDesc = "Raise a dome of stone around you that stops spells for a moment.",
		Icon = "🪨",
		Category = "Attack",
		Form = "Dome",
		Source = "Chest",
		Pose = "Dome",
		Element = "Earth",
		Cooldown = 10, -- PLACEHOLDER (W-029)
		WindUp = 0.3, -- PLACEHOLDER (W-037)
		Damage = 0,
		Radius = 7,
		Duration = 2.5, -- PLACEHOLDER
	},
	-- Earth + Giant Drop: a giant boulder falls (GiantDrop).
	EarthGiantDrop = {
		DisplayName = "Falling Boulder",
		ShopDesc = "Drop a giant boulder from the sky. It smashes where it lands and throws everyone near into the air. Adds Launch.",
		Icon = "🪨",
		Category = "Attack",
		Form = "GiantDrop",
		Source = "BothHands",
		Pose = "GiantDrop",
		Element = "Earth",
		Effect = "Launch",
		Cooldown = 11, -- PLACEHOLDER (W-029)
		WindUp = 0.5, -- PLACEHOLDER (W-037)
		Damage = 22, -- PLACEHOLDER
		Range = 60,
		Warning = 1, -- PLACEHOLDER
		FallTime = 0.5, -- PLACEHOLDER
		Radius = 14, -- PLACEHOLDER
		EdgeForce = 0.45,
		Knockback = { Push = 60, Up = 55, Ragdoll = 1.75, Tumble = "Flip", PushTime = 0 },
		Reaction = "Flinch",
	},
	-- Earth + Vortex: a whirl of rocks that pulls in (Vortex).
	EarthVortex = {
		DisplayName = "Rock Tornado",
		ShopDesc = "Throw a whirling ball of rocks that pulls everyone in, then bursts and throws them up. Adds Launch.",
		Icon = "🪨",
		Category = "Attack",
		Form = "Vortex",
		Source = "RightHand",
		Pose = "Vortex",
		Element = "Earth",
		Effect = "Launch",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.4, -- PLACEHOLDER (W-037)
		Damage = 3, -- PLACEHOLDER: every DamageEvery s in the core
		Speed = 35,
		Range = 45,
		HitRadius = 1.5,
		Duration = 2.5, -- PLACEHOLDER
		PullRadius = 16,
		CoreRadius = 3.5,
		PullSpeed = 18,
		Swirl = 0.45,
		DamageEvery = 0.5,
		Knockback = { Push = 8, Up = 2, Ragdoll = 0, Tumble = "Blast", PushTime = 0.1 },
		Reaction = "Flinch",
	},
	-- Earth + Cage: stone walls drop round the target (Cage).
	EarthCage = {
		DisplayName = "Stone Cage",
		ShopDesc = "Stone walls drop from the sky around your target and trap them, then crash down. Adds Launch.",
		Icon = "🪨",
		Category = "Attack",
		Form = "Cage",
		Source = "RightHand",
		Pose = "Cage",
		Element = "Earth",
		Effect = "Launch",
		Cooldown = 10, -- PLACEHOLDER (W-029); counted from when the walls go away
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		Damage = 10, -- PLACEHOLDER: when the walls land
		Range = 60, -- PLACEHOLDER
		Warning = 0.8, -- PLACEHOLDER
		Height = 9, -- PLACEHOLDER
		Duration = 3, -- PLACEHOLDER
		Cage = {
			Snap = 6, -- PLACEHOLDER
			Half = 5, -- PLACEHOLDER
			Thickness = 1.2,
			Fall = 0.3, -- PLACEHOLDER
			Crash = { Fall = 0.3, Damage = 12, Push = 30, Up = 40, Ragdoll = 1.25, Tumble = "Flip" }, -- PLACEHOLDER
		},
		Knockback = { Push = 40, Up = 18, Ragdoll = 0, Tumble = "Blast", PushTime = 0.2 },
		Reaction = "Flinch",
	},
	-- ===== Epic batch 8 (2026-12-13): the last 4 Earth (Earth family done) + 16 Water. Water's effect Soaked is a status,
	-- so its twists leave puddles (Forms/Crater TickEffect Soaked), like Frost's ice. Drawn with Fx/EarthEpic and the
	-- new Fx/WaterEpic kit. Copied from the approved Frost / Fire twin; every number PLACEHOLDER. =====
	-- Earth + Pin (Bolt Pin).
	EarthPin = {
		DisplayName = "Stone Wall Slam",
		ShopDesc = "Hook your target and slam them into a wall of stone that bursts out of the ground. Adds Launch.",
		Icon = "🪨",
		Category = "Attack",
		Form = "Bolt",
		Source = "RightHand",
		Look = "Hook",
		Pose = "Pin",
		Element = "Earth",
		Effect = "Launch",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.3, -- PLACEHOLDER (W-037)
		Damage = 4, -- PLACEHOLDER: the hook's bite
		Speed = 140,
		Range = 55, -- PLACEHOLDER
		HitRadius = 1.6,
		Pull = { StopAt = 4 },
		Pin = {
			WallAt = 6, -- PLACEHOLDER
			Width = 6, -- PLACEHOLDER
			Height = 7, -- PLACEHOLDER
			Thickness = 1.2,
			WallTime = 1.6, -- PLACEHOLDER
			Damage = 12, -- PLACEHOLDER
			Bounce = 18, -- PLACEHOLDER
			Up = 14, -- PLACEHOLDER
			Ragdoll = 1.5, -- PLACEHOLDER
		},
		Knockback = { Push = 75, Up = 4, Ragdoll = 0, Tumble = "Blast", PushTime = 0.4 },
		Reaction = "Yank",
	},
	-- Earth + Sky Lift (SkyLift).
	EarthSkyLift = {
		DisplayName = "Rising Rock",
		ShopDesc = "A huge rock bursts up under your target and carries them high into the air. Adds Launch.",
		Icon = "🪨",
		Category = "Attack",
		Form = "SkyLift",
		Source = "RightHand",
		Pose = "SkyLift",
		Element = "Earth",
		Effect = "Launch",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.4, -- PLACEHOLDER (W-037)
		Damage = 10, -- PLACEHOLDER: the grab
		Range = 60, -- PLACEHOLDER
		Warning = 0.7, -- PLACEHOLDER
		Radius = 5, -- PLACEHOLDER
		Lift = {
			Snap = 6, -- PLACEHOLDER
			Height = 14, -- PLACEHOLDER
			Time = 0.45, -- PLACEHOLDER
			Hold = 0.5, -- PLACEHOLDER
			Spin = 6,
			Drop = 40, -- PLACEHOLDER
		},
		Knockback = { Push = 0, Up = 0, Ragdoll = 1.5, Tumble = "Flip", PushTime = 0 },
		Reaction = "Yank",
	},
	-- Earth + Bomber Run (Dash Bombs).
	EarthBomberRun = {
		DisplayName = "Rock Bomb Run",
		ShopDesc = "Dash forward while rocks fall behind you and smash into the ground. Adds Launch.",
		Icon = "🪨",
		Category = "Attack",
		Form = "Dash",
		Source = "Feet",
		Pose = "BomberRun",
		Element = "Earth",
		Effect = "Launch",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.3, -- PLACEHOLDER (W-037)
		Damage = 6, -- PLACEHOLDER: per bomb
		Distance = 32,
		DashTime = 0.5,
		HitRadius = 4,
		Bombs = {
			Drops = 6,
			Every = 0.08,
			Delay = 0.05,
			Behind = 3,
			Spread = 3,
			Fall = 0.35,
			Radius = 4,
			MaxHitsEach = 2,
		}, -- PLACEHOLDER
		Knockback = { Push = 20, Up = 30, Ragdoll = 0, Tumble = "Blast", PushTime = 0.15 },
		Reaction = "Flinch",
	},
	-- Earth + Grapple (Grapple + ArriveBlast).
	EarthGrapple = {
		DisplayName = "Stone Grapple",
		ShopDesc = "Throw a stone hook, pull yourself to it and land in a burst of rock. Adds Launch.",
		Icon = "🪨",
		Category = "Attack",
		Form = "Grapple",
		Source = "RightHand",
		Pose = "Grapple",
		Element = "Earth",
		Effect = "Launch",
		Cooldown = 8, -- PLACEHOLDER (W-029)
		WindUp = 0.25, -- PLACEHOLDER (W-037)
		Damage = 8, -- PLACEHOLDER
		Range = 50,
		HitRadius = 3.5,
		Busy = 1,
		Grapple = {
			HookSpeed = 160,
			StopShort = 2.5,
			StandHeight = 3,
			PullSpeed = 70,
			MinPullTime = 0.15,
			MaxPullTime = 0.7,
			Carry = 0.25,
		},
		ArriveBlast = {
			Radius = 8,
			Damage = 9,
			EdgeForce = 0.5,
			Knock = { Push = 40, Up = 35, Ragdoll = 1, Tumble = "Blast", PushTime = 0 },
		}, -- PLACEHOLDER
		Knockback = { Push = 40, Up = 20, Ragdoll = 0, Tumble = "Roll", PushTime = 0.2 },
		Reaction = "Flinch",
	},
	-- Water + Mortar: lobbed, a splash and a soaking puddle (Lob + Crater).
	WaterMortar = {
		DisplayName = "Water Bomb",
		ShopDesc = "Lob a heavy ball of water that splashes down and leaves a puddle that keeps you soaked. Adds Soaked.",
		Icon = "💧",
		Category = "Attack",
		Form = "Lob",
		Source = "BothHands",
		Pose = "Mortar",
		Element = "Water",
		Effect = "Soaked",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.5, -- PLACEHOLDER (W-037)
		Damage = 16, -- PLACEHOLDER
		Range = 70, -- PLACEHOLDER
		FlightTime = 0.95, -- PLACEHOLDER
		Apex = 15, -- PLACEHOLDER
		HitRadius = 1.3,
		Radius = 10, -- PLACEHOLDER
		EdgeForce = 0.45,
		Crater = { Radius = 7, Duration = 3.5, TickEvery = 0.5, TickEffect = "Soaked" }, -- PLACEHOLDER
		Knockback = { Push = 45, Up = 55, Ragdoll = 1.5, Tumble = "Flip", PushTime = 0 },
		Reaction = "Soaked",
	},
	-- Water + Rapid Fire (Bolt Burst + Finisher).
	WaterRapidFire = {
		DisplayName = "Water Barrage",
		ShopDesc = "Fire a quick stream of water shots, ending with one big blast of water. Adds Soaked.",
		Icon = "💧",
		Category = "Attack",
		Form = "Bolt",
		Source = "BothHands",
		Pose = "RapidFire",
		Element = "Water",
		Effect = "Soaked",
		Cooldown = 8, -- PLACEHOLDER (W-029)
		WindUp = 0.3, -- PLACEHOLDER (W-037)
		Damage = 3, -- PLACEHOLDER: per small icicle
		Speed = 170,
		Range = 120,
		HitRadius = 1.0,
		Burst = {
			Count = 8,
			Gap = 0.09,
			Spread = 3,
			Finisher = {
				Pause = 0.18,
				Damage = 9,
				HitRadius = 1.8,
				Knock = { Push = 50, Up = 26, Ragdoll = 1.25, Tumble = "Blast", PushTime = 0 },
			},
		}, -- PLACEHOLDER
		Busy = 0.81, -- = (Count - 1) * Gap + Finisher.Pause
		Knockback = { Push = 10, Up = 3, Ragdoll = 0, Tumble = "Blast", PushTime = 0.08 },
		Reaction = "Stagger",
	},
	-- Water + Cluster Bomb (Bolt Explode + Cluster).
	WaterClusterBomb = {
		DisplayName = "Splash Bomb",
		ShopDesc = "Throw a ball of water that bursts into a spray of water shots flying outward. Adds Soaked.",
		Icon = "💧",
		Category = "Attack",
		Form = "Bolt",
		Source = "RightHand",
		Pose = "ClusterBomb",
		Element = "Water",
		Effect = "Soaked",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		Damage = 11, -- PLACEHOLDER: the big blast (centre)
		Speed = 55,
		Range = 90,
		HitRadius = 2.2,
		Explode = { Radius = 8, EdgeForce = 0.5 }, -- PLACEHOLDER
		Cluster = {
			Count = 10,
			Speed = 75,
			Range = 24,
			HitRadius = 0.9,
			Rise = 0.12,
			Damage = 4,
			MaxHitsEach = 2,
			Knock = { Push = 16, Up = 8, Ragdoll = 0, Tumble = "Blast", PushTime = 0.1 },
		}, -- PLACEHOLDER
		Knockback = { Push = 45, Up = 35, Ragdoll = 1.25, Tumble = "Blast", PushTime = 0 },
		Reaction = "Soaked",
	},
	-- Water + Volley (Rain Volley).
	WaterVolley = {
		DisplayName = "Splash Shower",
		ShopDesc = "Throw a fan of water balls that arc down and splash on the spot you aim at. Adds Soaked.",
		Icon = "💧",
		Category = "Attack",
		Form = "Lob",
		Source = "RightHand",
		Pose = "Volley",
		Element = "Water",
		Effect = "Soaked",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		Damage = 6, -- PLACEHOLDER: per icicle
		Range = 75,
		FlightTime = 0.8, -- PLACEHOLDER
		Apex = 13, -- PLACEHOLDER
		HitRadius = 0.8,
		Radius = 4.5, -- PLACEHOLDER
		EdgeForce = 0.6,
		MaxHitsEach = 2,
		Volley = { Count = 8, Stagger = 0.06, Width = 13, Depth = 3 }, -- PLACEHOLDER
		Knockback = { Push = 14, Up = 10, Ragdoll = 0, Tumble = "Blast", PushTime = 0.12 },
		Reaction = "Soaked",
	},
	-- Water + Harpoon (Bolt Pull).
	WaterHarpoon = {
		DisplayName = "Water Harpoon",
		ShopDesc = "Throw a long harpoon of water that drags your target to you. Adds Soaked.",
		Icon = "💧",
		Category = "Attack",
		Form = "Bolt",
		Source = "RightHand",
		Pose = "Harpoon",
		Element = "Water",
		Effect = "Soaked",
		Cooldown = 10, -- PLACEHOLDER (W-029)
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		Damage = 10, -- PLACEHOLDER (Harpoon 8)
		Speed = 180,
		Range = 120, -- "long-range" (Harpoon 120). PLACEHOLDER
		HitRadius = 1.4,
		Pull = { StopAt = 5 }, -- pulled until this many studs in front of the caster
		Knockback = { Push = 100, Up = 6, Ragdoll = 0, Tumble = "Blast", PushTime = 0.7 }, -- pull speed; stays standing
		Reaction = "Yank",
	},
	-- Water + Comet: fly as a wave, crash, puddles on the path (Dash Comet + Trail Water).
	WaterComet = {
		DisplayName = "Tidal Dash",
		ShopDesc = "Fly forward as a rushing wave and crash in a big splash, leaving a trail of puddles. Adds Soaked.",
		Icon = "💧",
		Category = "Attack",
		Form = "Dash",
		Source = "Feet",
		Pose = "Comet",
		Element = "Water",
		Effect = "Soaked",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.35, -- PLACEHOLDER (W-037)
		Damage = 14, -- PLACEHOLDER: the blast
		Distance = 34, -- PLACEHOLDER
		DashTime = 0.38, -- PLACEHOLDER
		HitRadius = 4,
		Comet = { Radius = 10, EdgeForce = 0.45 }, -- PLACEHOLDER
		Trail = { Kind = "Water", Effect = "Soaked", Time = 3.5, Width = 5, Every = 1 }, -- PLACEHOLDER
		Knockback = { Push = 55, Up = 50, Ragdoll = 1.5, Tumble = "Flip", PushTime = 0 },
		Reaction = "Soaked",
	},
	-- Water + Fissure: geysers along the crack, puddles (Fissure + Crater).
	WaterFissure = {
		DisplayName = "Geyser Crack",
		ShopDesc = "A crack races along the ground, then water geysers burst up all along it and leave puddles. Adds Soaked.",
		Icon = "💧",
		Category = "Attack",
		Form = "Fissure",
		Source = "Ground",
		Pose = "Fissure",
		Element = "Water",
		Effect = "Soaked",
		Cooldown = 8, -- PLACEHOLDER (W-029)
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		Damage = 15, -- PLACEHOLDER
		Length = 42,
		Speed = 70,
		BurstDelay = 0.15,
		Width = 5,
		Crater = { Radius = 3, Duration = 3.5, TickEvery = 0.5, TickEffect = "Soaked" }, -- PLACEHOLDER
		Knockback = { Push = 22, Up = 70, Ragdoll = 1.5, Tumble = "Flip", PushTime = 0 },
		Reaction = "Soaked",
	},
	-- Water + Bounce Bomb (BounceBomb).
	WaterBounceBomb = {
		DisplayName = "Bouncing Water Ball",
		ShopDesc = "Bowl a ball of water that bounces along the ground, splashing on every bounce and growing bigger each time. Adds Soaked.",
		Icon = "💧",
		Category = "Attack",
		Form = "BounceBomb",
		Source = "RightHand",
		Pose = "BounceBomb",
		Element = "Water",
		Effect = "Soaked",
		Cooldown = 8, -- PLACEHOLDER (W-029)
		WindUp = 0.4, -- PLACEHOLDER (W-037)
		Damage = 8, -- PLACEHOLDER: per bounce
		Bounces = 3,
		FirstHop = 12,
		HopLength = 13,
		HopHeight = 6,
		HopTime = 0.42,
		Radius = 6, -- PLACEHOLDER: the first bounce
		Grow = 0.3, -- PLACEHOLDER
		EdgeForce = 0.5,
		MaxHitsEach = 2,
		Knockback = { Push = 35, Up = 45, Ragdoll = 1.25, Tumble = "Flip", PushTime = 0 },
		Reaction = "Soaked",
	},
	-- Water + Fortress: water walls that crash into a Cluster of shots (Fortress + Cluster).
	WaterFortress = {
		DisplayName = "Water Fortress",
		ShopDesc = "Walls of water rise in a ring around you, then crash outward in a burst of water shots. Adds Soaked.",
		Icon = "💧",
		Category = "Attack",
		Form = "Fortress",
		Source = "Ground",
		Pose = "Fortress",
		Element = "Water",
		Effect = "Soaked",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		Damage = 0,
		Count = 6,
		StartRadius = 4,
		Radius = 10,
		Height = 8,
		Thickness = 1.2,
		Duration = 4, -- PLACEHOLDER
		Advance = { Time = 0.35, Push = 45, Up = 10, Damage = 8 }, -- PLACEHOLDER
		Crash = { Fall = 0.35, Reach = 8, Damage = 10, Push = 45, Up = 25, Ragdoll = 1, Tumble = "Flip" }, -- PLACEHOLDER
		Cluster = {
			Count = 12,
			Speed = 80,
			Range = 26,
			HitRadius = 0.9,
			Rise = 0.05,
			Damage = 4,
			MaxHitsEach = 2,
			Knock = { Push = 16, Up = 8, Ragdoll = 0, Tumble = "Blast", PushTime = 0.1 },
		}, -- PLACEHOLDER
	},
	-- Water + Leap Slam: the slam sends water spouts racing ahead (LeapSlam + Spikes).
	WaterLeapSlam = {
		DisplayName = "Splash Leap",
		ShopDesc = "Jump high and crash down in a huge splash that sends a row of water spouts racing ahead. Adds Soaked.",
		Icon = "💧",
		Category = "Attack",
		Form = "LeapSlam",
		Source = "Ground",
		Pose = "LeapSlam",
		Element = "Water",
		Effect = "Soaked",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.4, -- PLACEHOLDER (W-037)
		Damage = 16, -- PLACEHOLDER
		Range = 45, -- PLACEHOLDER
		LeapTime = 0.8, -- PLACEHOLDER
		LeapHeight = 17, -- PLACEHOLDER
		Busy = 0.8, -- = LeapTime
		Radius = 12, -- PLACEHOLDER
		EdgeForce = 0.5,
		Spikes = {
			Start = 5,
			Spacing = 4.5,
			Count = 6,
			Delay = 0.15,
			Gap = 0.07,
			Reach = 3,
			Damage = 6,
			Knock = { Push = 8, Up = 28, Ragdoll = 1, Tumble = "Flip", PushTime = 0 },
		}, -- PLACEHOLDER
		Knockback = { Push = 50, Up = 65, Ragdoll = 1.75, Tumble = "Flip", PushTime = 0 },
		Reaction = "Soaked",
	},
	-- Water + Crush: pull in, splash, a soaking puddle (Crush + Crater).
	WaterCrush = {
		DisplayName = "Water Crush",
		ShopDesc = "Pull everyone nearby in, then slam the ground in a big splash that leaves a puddle. Adds Soaked.",
		Icon = "💧",
		Category = "Attack",
		Form = "Crush",
		Source = "BothHands",
		Pose = "Crush",
		Element = "Water",
		Effect = "Soaked",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.4, -- PLACEHOLDER (W-037)
		Damage = 15, -- PLACEHOLDER
		Pull = { Radius = 20, Time = 0.45, StopAt = 3.5, Up = 6 },
		Busy = 0.45,
		Radius = 9,
		EdgeForce = 0.6,
		Crater = { Radius = 7, Duration = 3.5, TickEvery = 0.5, TickEffect = "Soaked" }, -- PLACEHOLDER
		Knockback = { Push = 35, Up = 70, Ragdoll = 1.5, Tumble = "Flip", PushTime = 0 },
		Reaction = "Soaked",
	},
	-- Water + Ram: charge, slam, water spouts along the path (Dash EndSlam + Spikes).
	WaterRam = {
		DisplayName = "Wave Charge",
		ShopDesc = "Charge forward and slam at the end, while water spouts burst up along the path behind you. Adds Soaked.",
		Icon = "💧",
		Category = "Attack",
		Form = "Dash",
		Source = "Feet",
		Pose = "Ram",
		Element = "Water",
		Effect = "Soaked",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.3, -- PLACEHOLDER (W-037)
		Damage = 6, -- PLACEHOLDER
		Distance = 30,
		DashTime = 0.4,
		HitRadius = 4,
		Knockback = { Push = 45, Up = 14, Ragdoll = 0, Tumble = "Roll", PushTime = 0.2 },
		EndSlam = { Radius = 10, Damage = 14, EdgeForce = 0.5, Push = 50, Up = 60, Ragdoll = 1.5, Tumble = "Flip" }, -- PLACEHOLDER
		Spikes = {
			Spacing = 4.5,
			Count = 6,
			StopShort = 6,
			Delay = 0.1,
			Gap = 0.05,
			Reach = 3,
			Damage = 6,
			Knock = { Push = 6, Up = 28, Ragdoll = 1, Tumble = "Flip", PushTime = 0 },
		}, -- PLACEHOLDER
		Reaction = "Soaked",
	},
	-- Water + Laser Orb (LaserOrb + EndBlast).
	WaterLaserOrb = {
		DisplayName = "Spinning Water Orb",
		ShopDesc = "Throw a floating water orb that sprays jets of water around it, then bursts in a splash. Adds Soaked.",
		Icon = "💧",
		Category = "Attack",
		Form = "LaserOrb",
		Source = "RightHand",
		Pose = "LaserOrb",
		Element = "Water",
		Effect = "Soaked",
		Cooldown = 9, -- PLACEHOLDER (W-029); counted from when the orb goes away
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		Damage = 4, -- PLACEHOLDER: per beam
		Speed = 40,
		Range = 40,
		Hover = 3,
		Duration = 4, -- PLACEHOLDER
		Every = 0.5, -- PLACEHOLDER
		Beams = 3, -- PLACEHOLDER
		Turn = 40,
		BeamLength = 17, -- PLACEHOLDER
		BeamRadius = 1.5,
		EndBlast = {
			Radius = 9,
			Damage = 10,
			EdgeForce = 0.5,
			Knock = { Push = 45, Up = 35, Ragdoll = 1.25, Tumble = "Blast", PushTime = 0 },
		}, -- PLACEHOLDER
		Knockback = { Push = 14, Up = 4, Ragdoll = 0, Tumble = "Blast", PushTime = 0.12 },
		Reaction = "Stagger",
	},
	-- Water + Laser Gate (Wall Solid=false + Gate; touching soaks).
	WaterLaserGate = {
		DisplayName = "Water Gate",
		ShopDesc = "Raise a gate of water jets. Anyone walking through is soaked and pushed back. Adds Soaked.",
		Icon = "💧",
		Category = "Attack",
		Form = "Wall",
		Source = "Ground",
		Pose = "LaserGate",
		Element = "Water",
		Effect = "Soaked",
		TouchRange = 2,
		EffectEvery = 1,
		Solid = false,
		Gate = { Damage = 5, Every = 0.5, Depth = 1.5, Push = 30, Up = 8 }, -- PLACEHOLDER
		Advance = { Speed = 12, Time = 0.8, Shove = 1, Up = 4, Damage = 0 }, -- PLACEHOLDER (Q-W41)
		Crash = { Fall = 0.3, Reach = 8, Damage = 10, Push = 40, Up = 20, Ragdoll = 1, Tumble = "Flip" }, -- PLACEHOLDER
		Cooldown = 9, -- PLACEHOLDER (W-029)
		Damage = 0,
		WindUp = 0.4, -- PLACEHOLDER (W-037)
		Duration = 4.5, -- PLACEHOLDER
		Distance = 8,
		Width = 14,
		Height = 8,
		Thickness = 0.6,
		Reaction = "Soaked",
	},
	-- Water + Sky Beam: a steerable waterfall leaving puddles (SkyBeam + Crater).
	WaterSkyBeam = {
		DisplayName = "Sky Waterfall",
		ShopDesc = "Call down a waterfall from the sky and steer it. It leaves puddles that keep you soaked. Adds Soaked.",
		Icon = "💧",
		Category = "Attack",
		Form = "SkyBeam",
		Source = "RightHand",
		Pose = "SkyBeam",
		Element = "Water",
		Effect = "Soaked",
		Cooldown = 10, -- PLACEHOLDER (W-029)
		WindUp = 0.5, -- PLACEHOLDER (W-037)
		Damage = 4, -- PLACEHOLDER: per tick
		Range = 60,
		Warning = 0.6, -- PLACEHOLDER
		BeamTime = 2.5, -- PLACEHOLDER
		Tick = 0.3,
		Radius = 4.5, -- PLACEHOLDER
		SteerSpeed = 14,
		Busy = 3.1, -- = Warning + BeamTime
		Crater = { Radius = 3.5, Duration = 3, TickEvery = 0.5, TickEffect = "Soaked" }, -- PLACEHOLDER
		Knockback = { Push = 10, Up = 4, Ragdoll = 0, Tumble = "Blast", PushTime = 0.1 },
		Reaction = "Soaked",
	},
	-- Water + Tractor Beam (TractorBeam).
	WaterTractorBeam = {
		DisplayName = "Water Tether",
		ShopDesc = "A stream of water grabs your target and slowly drags them to you. Adds Soaked.",
		Icon = "💧",
		Category = "Attack",
		Form = "TractorBeam",
		Source = "BothHands",
		Pose = "TractorBeam",
		Element = "Water",
		Effect = "Soaked",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.4, -- PLACEHOLDER (W-037)
		Damage = 3, -- PLACEHOLDER: when caught, then every DamageEvery
		Range = 50,
		Radius = 1.6,
		BeamTime = 2,
		Busy = 2,
		Tick = 0.1,
		DragSpeed = 16,
		StopAt = 6,
		DamageEvery = 0.5,
		MissTime = 0.35,
		Knockback = { Push = 10, Up = 2, Ragdoll = 0, Tumble = "Blast", PushTime = 0.1 },
		Reaction = "Yank",
	},
	-- ===== Epic batch 9 (2026-12-13): the last 10 Water (Water family done) + the first 10 Wind (cheapest Element not
	-- yet built). Wind's Knockback shapes the hit (StatusService.shapeHit), not a status, so Wind twists are copied from
	-- the approved Earth twin (no Crater); Water from the Frost twin (puddles). Drawn with Fx/WaterEpic and the new
	-- Fx/WindEpic kit. Every number PLACEHOLDER. =====
	-- Water + Lance (Dash Lance + Trail Water).
	WaterLance = {
		DisplayName = "Water Lance",
		ShopDesc = "Dash forward behind a spear of water, leaving a trail of puddles that keep you soaked. Adds Soaked.",
		Icon = "💧",
		Category = "Attack",
		Form = "Dash",
		Source = "RightHand",
		Pose = "Lance",
		Element = "Water",
		Effect = "Soaked",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.4, -- PLACEHOLDER (W-037)
		Damage = 14, -- PLACEHOLDER
		Distance = 32, -- PLACEHOLDER
		DashTime = 0.35, -- PLACEHOLDER
		HitRadius = 4,
		Lance = { Reach = 13, Width = 2.2 }, -- PLACEHOLDER
		Trail = { Kind = "Water", Effect = "Soaked", Time = 3, Width = 4, Every = 1 }, -- PLACEHOLDER
		Knockback = { Push = 55, Up = 25, Ragdoll = 1.25, Tumble = "Roll", PushTime = 0 },
		Reaction = "Soaked",
	},
	-- Water + Dome (Dome + Crater: the ground inside soaks, like Frost Dome's ice).
	WaterDome = {
		DisplayName = "Bubble Dome",
		ShopDesc = "A big bubble of water forms around you and stops spells for a moment. The ground inside stays soaked. Adds Soaked.",
		Icon = "💧",
		Category = "Attack",
		Form = "Dome",
		Source = "Chest",
		Pose = "Dome",
		Element = "Water",
		Effect = "Soaked",
		Cooldown = 10, -- PLACEHOLDER (W-029)
		WindUp = 0.3, -- PLACEHOLDER (W-037)
		Damage = 0,
		Radius = 7,
		Duration = 2.5, -- PLACEHOLDER
		Crater = { Radius = 9, Duration = 2.5, TickEvery = 0.5, TickEffect = "Soaked" }, -- PLACEHOLDER
	},
	-- Water + Giant Drop (GiantDrop + Crater).
	WaterGiantDrop = {
		DisplayName = "Giant Water Drop",
		ShopDesc = "One huge ball of water falls from the sky and bursts in a giant splash, leaving a puddle. Adds Soaked.",
		Icon = "💧",
		Category = "Attack",
		Form = "GiantDrop",
		Source = "BothHands",
		Pose = "GiantDrop",
		Element = "Water",
		Effect = "Soaked",
		Cooldown = 11, -- PLACEHOLDER (W-029)
		WindUp = 0.5, -- PLACEHOLDER (W-037)
		Damage = 22, -- PLACEHOLDER
		Range = 60,
		Warning = 1, -- PLACEHOLDER
		FallTime = 0.5, -- PLACEHOLDER
		Radius = 14, -- PLACEHOLDER
		EdgeForce = 0.45,
		Crater = { Radius = 9, Duration = 4, TickEvery = 0.5, TickEffect = "Soaked" }, -- PLACEHOLDER
		Knockback = { Push = 60, Up = 55, Ragdoll = 1.75, Tumble = "Flip", PushTime = 0 },
		Reaction = "Soaked",
	},
	-- Water + Rolling Orb (Dash RollingOrb).
	WaterRollingOrb = {
		DisplayName = "Rolling Bubble",
		ShopDesc = "Roll forward inside a big bubble of water, knocking players aside. Adds Soaked.",
		Icon = "💧",
		Category = "Attack",
		Form = "Dash",
		Source = "Chest",
		Pose = "RollingOrb",
		Element = "Water",
		Effect = "Soaked",
		Cooldown = 8, -- PLACEHOLDER (W-029)
		WindUp = 0.35, -- PLACEHOLDER (W-037)
		Damage = 12, -- PLACEHOLDER
		Distance = 34,
		DashTime = 0.55,
		HitRadius = 4.5,
		Trail = { Kind = "Water", Effect = "Soaked", Time = 3.5, Width = 5, Every = 1 }, -- PLACEHOLDER
		Knockback = { Push = 65, Up = 35, Ragdoll = 1.25, Tumble = "Roll", PushTime = 0 },
		Reaction = "Soaked",
	},
	-- Water + Cage (Cage).
	WaterCage = {
		DisplayName = "Water Cage",
		ShopDesc = "Walls of water crash down from the sky around your target and trap them. Adds Soaked.",
		Icon = "💧",
		Category = "Attack",
		Form = "Cage",
		Source = "RightHand",
		Pose = "Cage",
		Element = "Water",
		Effect = "Soaked",
		Cooldown = 10, -- PLACEHOLDER (W-029); counted from when the walls go away
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		Damage = 10, -- PLACEHOLDER: when the walls land
		Range = 60, -- PLACEHOLDER
		Warning = 0.8, -- PLACEHOLDER
		Height = 9, -- PLACEHOLDER
		Duration = 3, -- PLACEHOLDER
		Cage = {
			Snap = 6, -- PLACEHOLDER
			Half = 5, -- PLACEHOLDER
			Thickness = 1.2,
			Fall = 0.3, -- PLACEHOLDER
			Chill = { Every = 1 }, -- Soaked given again every second inside. PLACEHOLDER
			Crash = { Fall = 0.3, Damage = 12, Push = 30, Up = 40, Ragdoll = 1.25, Tumble = "Flip" }, -- PLACEHOLDER
		},
		Knockback = { Push = 40, Up = 18, Ragdoll = 0, Tumble = "Blast", PushTime = 0.2 },
		Reaction = "Stagger",
	},
	-- Water + Pin (Bolt Pin + Crater).
	WaterPin = {
		DisplayName = "Water Wall Slam",
		ShopDesc = "Hook your target and slam them into a wall of water that bursts out of the ground. Adds Soaked.",
		Icon = "💧",
		Category = "Attack",
		Form = "Bolt",
		Source = "RightHand",
		Look = "Hook",
		Pose = "Pin",
		Element = "Water",
		Effect = "Soaked",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.3, -- PLACEHOLDER (W-037)
		Damage = 4, -- PLACEHOLDER: the hook's bite
		Speed = 140,
		Range = 55, -- PLACEHOLDER
		HitRadius = 1.6,
		Pull = { StopAt = 4 },
		Pin = {
			WallAt = 6, -- PLACEHOLDER
			Width = 6, -- PLACEHOLDER
			Height = 7, -- PLACEHOLDER
			Thickness = 1.2,
			WallTime = 1.6, -- PLACEHOLDER
			Damage = 12, -- PLACEHOLDER
			Bounce = 18, -- PLACEHOLDER
			Up = 14, -- PLACEHOLDER
			Ragdoll = 1.5, -- PLACEHOLDER
		},
		Crater = { Radius = 5, Duration = 3.5, TickEvery = 0.5, TickEffect = "Soaked" }, -- PLACEHOLDER
		Knockback = { Push = 75, Up = 4, Ragdoll = 0, Tumble = "Blast", PushTime = 0.4 },
		Reaction = "Yank",
	},
	-- Water + Bulldozer (WallMove).
	WaterBulldozer = {
		DisplayName = "Tidal Wave",
		ShopDesc = "A huge wave rolls forward, pushing everyone in front of it. Adds Soaked.",
		Icon = "💧",
		Category = "Attack",
		Form = "Wall",
		Source = "Ground",
		Pose = "Bulldozer",
		Element = "Water",
		Effect = "Soaked",
		TouchRange = 2,
		EffectEvery = 1,
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.4, -- PLACEHOLDER (W-037)
		Damage = 0,
		Distance = 5,
		Width = 12,
		Height = 7,
		Thickness = 1.5,
		Duration = 2.2,
		Advance = { Speed = 22, Time = 1.6, Shove = 1.3, Up = 6, Damage = 10 }, -- PLACEHOLDER (Q-W41)
		Crash = { Fall = 0.35, Reach = 8, Damage = 10, Push = 50, Up = 30, Ragdoll = 1.25, Tumble = "Flip" }, -- PLACEHOLDER
	},
	-- Water + Sky Lift (SkyLift + Crater).
	WaterSkyLift = {
		DisplayName = "Geyser Lift",
		ShopDesc = "A geyser bursts up under your target and throws them high into the air. Adds Soaked.",
		Icon = "💧",
		Category = "Attack",
		Form = "SkyLift",
		Source = "RightHand",
		Pose = "SkyLift",
		Element = "Water",
		Effect = "Soaked",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.4, -- PLACEHOLDER (W-037)
		Damage = 10, -- PLACEHOLDER: the grab
		Range = 60, -- PLACEHOLDER
		Warning = 0.7, -- PLACEHOLDER
		Radius = 5, -- PLACEHOLDER
		Lift = {
			Snap = 6, -- PLACEHOLDER
			Height = 14, -- PLACEHOLDER
			Time = 0.45, -- PLACEHOLDER
			Hold = 0.5, -- PLACEHOLDER
			Spin = 6,
			Drop = 40, -- PLACEHOLDER
		},
		Crater = { Radius = 5, Duration = 3.5, TickEvery = 0.5, TickEffect = "Soaked" }, -- PLACEHOLDER
		Knockback = { Push = 0, Up = 0, Ragdoll = 1.5, Tumble = "Flip", PushTime = 0 },
		Reaction = "Yank",
	},
	-- Water + Bomber Run (Dash Bombs + Crater).
	WaterBomberRun = {
		DisplayName = "Water Bomb Run",
		ShopDesc = "Dash forward while water bombs fall behind you and splash into puddles. Adds Soaked.",
		Icon = "💧",
		Category = "Attack",
		Form = "Dash",
		Source = "Feet",
		Pose = "BomberRun",
		Element = "Water",
		Effect = "Soaked",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.3, -- PLACEHOLDER (W-037)
		Damage = 6, -- PLACEHOLDER: per bomb
		Distance = 32,
		DashTime = 0.5,
		HitRadius = 4,
		Bombs = {
			Drops = 6,
			Every = 0.08,
			Delay = 0.05,
			Behind = 3,
			Spread = 3,
			Fall = 0.35,
			Radius = 4,
			MaxHitsEach = 2,
		}, -- PLACEHOLDER
		Crater = { Radius = 3, Duration = 2.5, TickEvery = 0.5, TickEffect = "Soaked" }, -- PLACEHOLDER
		Knockback = { Push = 20, Up = 30, Ragdoll = 0, Tumble = "Blast", PushTime = 0.15 },
		Reaction = "Soaked",
	},
	-- Water + Grapple (Grapple + ArriveBlast).
	WaterGrapple = {
		DisplayName = "Water Grapple",
		ShopDesc = "Throw a water hook, pull yourself to it and land in a big splash. Adds Soaked.",
		Icon = "💧",
		Category = "Attack",
		Form = "Grapple",
		Source = "RightHand",
		Pose = "Grapple",
		Element = "Water",
		Effect = "Soaked",
		Cooldown = 8, -- PLACEHOLDER (W-029)
		WindUp = 0.25, -- PLACEHOLDER (W-037)
		Damage = 8, -- PLACEHOLDER
		Range = 50,
		HitRadius = 3.5,
		Busy = 1,
		Grapple = {
			HookSpeed = 160,
			StopShort = 2.5,
			StandHeight = 3,
			PullSpeed = 70,
			MinPullTime = 0.15,
			MaxPullTime = 0.7,
			Carry = 0.25,
		},
		ArriveBlast = {
			Radius = 8,
			Damage = 9,
			EdgeForce = 0.5,
			Knock = { Push = 40, Up = 35, Ragdoll = 1, Tumble = "Blast", PushTime = 0 },
		}, -- PLACEHOLDER
		Knockback = { Push = 40, Up = 20, Ragdoll = 0, Tumble = "Roll", PushTime = 0.2 },
		Reaction = "Soaked",
	},
	-- Wind + Mortar (Lob).
	WindMortar = {
		DisplayName = "Wind Bomb",
		ShopDesc = "Lob a ball of wind that bursts where it lands, blowing everyone away and leaving a whirlwind. Adds Knockback.",
		Icon = "💨",
		Category = "Attack",
		Form = "Lob",
		Source = "BothHands",
		Pose = "Mortar",
		Element = "Wind",
		Effect = "Knockback",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.5, -- PLACEHOLDER (W-037)
		Damage = 16, -- PLACEHOLDER
		Range = 70, -- PLACEHOLDER
		FlightTime = 0.95, -- PLACEHOLDER
		Apex = 15, -- PLACEHOLDER
		HitRadius = 1.3,
		Radius = 10, -- PLACEHOLDER
		EdgeForce = 0.45,
		Knockback = { Push = 45, Up = 55, Ragdoll = 1.5, Tumble = "Flip", PushTime = 0 },
		Reaction = "Stagger",
	},
	-- Wind + Rapid Fire (Bolt Burst + Finisher).
	WindRapidFire = {
		DisplayName = "Air Barrage",
		ShopDesc = "Fire a quick stream of air blasts, ending with one big gust that blows players away. Adds Knockback.",
		Icon = "💨",
		Category = "Attack",
		Form = "Bolt",
		Source = "BothHands",
		Pose = "RapidFire",
		Element = "Wind",
		Effect = "Knockback",
		Cooldown = 8, -- PLACEHOLDER (W-029)
		WindUp = 0.3, -- PLACEHOLDER (W-037)
		Damage = 3, -- PLACEHOLDER: per small icicle
		Speed = 170,
		Range = 120,
		HitRadius = 1.0,
		Burst = {
			Count = 8,
			Gap = 0.09,
			Spread = 3,
			Finisher = {
				Pause = 0.18,
				Damage = 9,
				HitRadius = 1.8,
				Knock = { Push = 50, Up = 26, Ragdoll = 1.25, Tumble = "Blast", PushTime = 0 },
			},
		}, -- PLACEHOLDER
		Busy = 0.81, -- = (Count - 1) * Gap + Finisher.Pause
		Knockback = { Push = 10, Up = 3, Ragdoll = 0, Tumble = "Blast", PushTime = 0.08 },
		Reaction = "Stagger",
	},
	-- Wind + Cluster Bomb (Bolt Explode + Cluster).
	WindClusterBomb = {
		DisplayName = "Gust Bomb",
		ShopDesc = "Throw a ball of wind that bursts into wind blades flying outward. Adds Knockback.",
		Icon = "💨",
		Category = "Attack",
		Form = "Bolt",
		Source = "RightHand",
		Pose = "ClusterBomb",
		Element = "Wind",
		Effect = "Knockback",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		Damage = 11, -- PLACEHOLDER: the big blast (centre)
		Speed = 55,
		Range = 90,
		HitRadius = 2.2,
		Explode = { Radius = 8, EdgeForce = 0.5 }, -- PLACEHOLDER
		Cluster = {
			Count = 10,
			Speed = 75,
			Range = 24,
			HitRadius = 0.9,
			Rise = 0.12,
			Damage = 4,
			MaxHitsEach = 2,
			Knock = { Push = 16, Up = 8, Ragdoll = 0, Tumble = "Blast", PushTime = 0.1 },
		}, -- PLACEHOLDER
		Knockback = { Push = 45, Up = 35, Ragdoll = 1.25, Tumble = "Blast", PushTime = 0 },
		Reaction = "Stagger",
	},
	-- Wind + Turret (Turret + Collapse).
	WindTurret = {
		DisplayName = "Whirlwind Tower",
		ShopDesc = "Build a spinning whirlwind that shoots wind blades at nearby players. Adds Knockback.",
		Icon = "💨",
		Category = "Attack",
		Form = "Turret",
		Source = "Ground",
		Pose = "Turret",
		Element = "Wind",
		Effect = "Knockback",
		Cooldown = 9, -- PLACEHOLDER (W-029); counted from when the tower goes away
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		Damage = 4, -- PLACEHOLDER: per icicle
		Distance = 6,
		Duration = 5.5, -- PLACEHOLDER
		Turret = { Height = 3.9, Range = 38, Every = 0.55, FirstShot = 0.5, Speed = 110, HitRadius = 1.0, Lead = 0.6 }, -- PLACEHOLDER
		Collapse = {
			Radius = 9,
			Damage = 8,
			Knock = { Push = 34, Up = 22, Ragdoll = 1, Tumble = "Flip", PushTime = 0 },
		}, -- PLACEHOLDER
		Knockback = { Push = 12, Up = 4, Ragdoll = 0, Tumble = "Blast", PushTime = 0.1 },
		Reaction = "Stagger",
	},
	-- Wind + Volley (Rain Volley).
	WindVolley = {
		DisplayName = "Gust Shower",
		ShopDesc = "Throw a fan of wind balls that arc down and burst on the spot you aim at. Adds Knockback.",
		Icon = "💨",
		Category = "Attack",
		Form = "Lob",
		Source = "RightHand",
		Pose = "Volley",
		Element = "Wind",
		Effect = "Knockback",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		Damage = 6, -- PLACEHOLDER: per icicle
		Range = 75,
		FlightTime = 0.8, -- PLACEHOLDER
		Apex = 13, -- PLACEHOLDER
		HitRadius = 0.8,
		Radius = 4.5, -- PLACEHOLDER
		EdgeForce = 0.6,
		MaxHitsEach = 2,
		Volley = { Count = 8, Stagger = 0.06, Width = 13, Depth = 3 }, -- PLACEHOLDER
		Knockback = { Push = 14, Up = 10, Ragdoll = 0, Tumble = "Blast", PushTime = 0.12 },
		Reaction = "Stagger",
	},
	-- Wind + Harpoon (Bolt Pull).
	WindHarpoon = {
		DisplayName = "Wind Harpoon",
		ShopDesc = "Throw a long harpoon of wind that drags your target to you. Adds Knockback.",
		Icon = "💨",
		Category = "Attack",
		Form = "Bolt",
		Source = "RightHand",
		Pose = "Harpoon",
		Element = "Wind",
		Effect = "Knockback",
		Cooldown = 10, -- PLACEHOLDER (W-029)
		WindUp = 0.4, -- PLACEHOLDER (W-037)
		Damage = 8, -- PLACEHOLDER
		Speed = 190,
		Range = 110, -- PLACEHOLDER
		HitRadius = 1.4,
		Pull = { StopAt = 5 },
		Knockback = { Push = 100, Up = 6, Ragdoll = 0, Tumble = "Blast", PushTime = 0.7 }, -- pull speed
		Reaction = "Yank",
	},
	-- Wind + Comet (Dash Comet).
	WindComet = {
		DisplayName = "Storm Dash",
		ShopDesc = "Fly forward as a rushing gust and burst at the end, blowing everyone away. Adds Knockback.",
		Icon = "💨",
		Category = "Attack",
		Form = "Dash",
		Source = "Feet",
		Pose = "Comet",
		Element = "Wind",
		Effect = "Knockback",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.35, -- PLACEHOLDER (W-037)
		Damage = 14, -- PLACEHOLDER: the blast
		Distance = 34, -- PLACEHOLDER
		DashTime = 0.38, -- PLACEHOLDER
		HitRadius = 4,
		Comet = { Radius = 10, EdgeForce = 0.45 }, -- PLACEHOLDER
		Knockback = { Push = 55, Up = 50, Ragdoll = 1.5, Tumble = "Flip", PushTime = 0 },
		Reaction = "Stagger",
	},
	-- Wind + Fissure (Fissure).
	WindFissure = {
		DisplayName = "Gust Crack",
		ShopDesc = "A crack races along the ground, then gusts of wind burst up all along it. Adds Knockback.",
		Icon = "💨",
		Category = "Attack",
		Form = "Fissure",
		Source = "Ground",
		Pose = "Fissure",
		Element = "Wind",
		Effect = "Knockback",
		Cooldown = 8, -- PLACEHOLDER (W-029)
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		Damage = 16, -- PLACEHOLDER
		Length = 42,
		Speed = 70,
		BurstDelay = 0.15,
		Width = 5,
		Knockback = { Push = 22, Up = 75, Ragdoll = 1.5, Tumble = "Flip", PushTime = 0 },
		Reaction = "Stagger",
	},
	-- Wind + Bounce Bomb (BounceBomb).
	WindBounceBomb = {
		DisplayName = "Bouncing Gust Ball",
		ShopDesc = "Bowl a ball of wind that bounces along, bursting on every bounce and growing bigger each time. Adds Knockback.",
		Icon = "💨",
		Category = "Attack",
		Form = "BounceBomb",
		Source = "RightHand",
		Pose = "BounceBomb",
		Element = "Wind",
		Effect = "Knockback",
		Cooldown = 8, -- PLACEHOLDER (W-029)
		WindUp = 0.4, -- PLACEHOLDER (W-037)
		Damage = 8, -- PLACEHOLDER: per bounce
		Bounces = 3,
		FirstHop = 12,
		HopLength = 13,
		HopHeight = 6,
		HopTime = 0.42,
		Radius = 6, -- PLACEHOLDER: the first bounce
		Grow = 0.3, -- PLACEHOLDER
		EdgeForce = 0.5,
		MaxHitsEach = 2,
		Knockback = { Push = 35, Up = 45, Ragdoll = 1.25, Tumble = "Flip", PushTime = 0 },
		Reaction = "Stagger",
	},
	-- Wind + Fortress (Fortress + Cluster).
	WindFortress = {
		DisplayName = "Wind Fortress",
		ShopDesc = "Walls of wind rise in a ring around you, then burst outward in a spray of wind blades. Adds Knockback.",
		Icon = "💨",
		Category = "Attack",
		Form = "Fortress",
		Source = "Ground",
		Pose = "Fortress",
		Element = "Wind",
		Effect = "Knockback",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		Damage = 0,
		Count = 6,
		StartRadius = 4,
		Radius = 10,
		Height = 8,
		Thickness = 1.2,
		Duration = 4, -- PLACEHOLDER
		Advance = { Time = 0.35, Push = 45, Up = 10, Damage = 8 }, -- PLACEHOLDER
		Crash = { Fall = 0.35, Reach = 8, Damage = 10, Push = 45, Up = 25, Ragdoll = 1, Tumble = "Flip" }, -- PLACEHOLDER
		Cluster = {
			Count = 12,
			Speed = 80,
			Range = 26,
			HitRadius = 0.9,
			Rise = 0.05,
			Damage = 4,
			MaxHitsEach = 2,
			Knock = { Push = 16, Up = 8, Ragdoll = 0, Tumble = "Blast", PushTime = 0.1 },
		}, -- PLACEHOLDER
	},
	-- ===== Epic batch 10 (2026-12-13): the last 17 Wind (Wind family done) + the first 3 Lightning. Both copy the
	-- approved Earth twin (no Crater): Knockback only shapes hits, and Shock has an immunity window (no stun-lock), so
	-- neither may stay on the ground. Drawn with Fx/WindEpic and the new Fx/LightningEpic. Every number PLACEHOLDER. =====
	-- Wind + Leap Slam (LeapSlam + Spikes).
	WindLeapSlam = {
		DisplayName = "Tornado Leap",
		ShopDesc = "Jump high and crash down in a blast of wind that sends a row of gusts racing ahead. Adds Knockback.",
		Icon = "💨",
		Category = "Attack",
		Form = "LeapSlam",
		Source = "Ground",
		Pose = "LeapSlam",
		Element = "Wind",
		Effect = "Knockback",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.4, -- PLACEHOLDER (W-037)
		Damage = 16, -- PLACEHOLDER
		Range = 45, -- PLACEHOLDER
		LeapTime = 0.8, -- PLACEHOLDER
		LeapHeight = 17, -- PLACEHOLDER
		Busy = 0.8, -- = LeapTime
		Radius = 12, -- PLACEHOLDER
		EdgeForce = 0.5,
		Spikes = {
			Start = 5,
			Spacing = 4.5,
			Count = 6,
			Delay = 0.15,
			Gap = 0.07,
			Reach = 3,
			Damage = 6,
			Knock = { Push = 8, Up = 28, Ragdoll = 1, Tumble = "Flip", PushTime = 0 },
		}, -- PLACEHOLDER
		Knockback = { Push = 50, Up = 65, Ragdoll = 1.75, Tumble = "Flip", PushTime = 0 },
		Reaction = "Stagger",
	},
	-- Wind + Crush (Crush).
	WindCrush = {
		DisplayName = "Wind Crush",
		ShopDesc = "Pull everyone nearby in with a whirlwind, then blast them away. Adds Knockback.",
		Icon = "💨",
		Category = "Attack",
		Form = "Crush",
		Source = "BothHands",
		Pose = "Crush",
		Element = "Wind",
		Effect = "Knockback",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.4, -- PLACEHOLDER (W-037)
		Damage = 15, -- PLACEHOLDER
		Pull = { Radius = 20, Time = 0.45, StopAt = 3.5, Up = 6 },
		Busy = 0.45,
		Radius = 9,
		EdgeForce = 0.6,
		Knockback = { Push = 35, Up = 70, Ragdoll = 1.5, Tumble = "Flip", PushTime = 0 },
		Reaction = "Stagger",
	},
	-- Wind + Ram (Dash EndSlam + Spikes).
	WindRam = {
		DisplayName = "Gale Charge",
		ShopDesc = "Charge forward and slam at the end, while gusts burst up along the path behind you. Adds Knockback.",
		Icon = "💨",
		Category = "Attack",
		Form = "Dash",
		Source = "Feet",
		Pose = "Ram",
		Element = "Wind",
		Effect = "Knockback",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.3, -- PLACEHOLDER (W-037)
		Damage = 6, -- PLACEHOLDER
		Distance = 30,
		DashTime = 0.4,
		HitRadius = 4,
		Knockback = { Push = 45, Up = 14, Ragdoll = 0, Tumble = "Roll", PushTime = 0.2 },
		EndSlam = { Radius = 10, Damage = 14, EdgeForce = 0.5, Push = 50, Up = 60, Ragdoll = 1.5, Tumble = "Flip" }, -- PLACEHOLDER
		Spikes = {
			Spacing = 4.5,
			Count = 6,
			StopShort = 6,
			Delay = 0.1,
			Gap = 0.05,
			Reach = 3,
			Damage = 6,
			Knock = { Push = 6, Up = 28, Ragdoll = 1, Tumble = "Flip", PushTime = 0 },
		}, -- PLACEHOLDER
		Reaction = "Stagger",
	},
	-- Wind + Laser Orb (LaserOrb + EndBlast).
	WindLaserOrb = {
		DisplayName = "Spinning Wind Orb",
		ShopDesc = "Throw a floating whirlwind that fires blasts of wind around it, then bursts. Adds Knockback.",
		Icon = "💨",
		Category = "Attack",
		Form = "LaserOrb",
		Source = "RightHand",
		Pose = "LaserOrb",
		Element = "Wind",
		Effect = "Knockback",
		Cooldown = 9, -- PLACEHOLDER (W-029); counted from when the orb goes away
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		Damage = 4, -- PLACEHOLDER: per jet that touches you
		Speed = 40,
		Range = 40,
		Hover = 3,
		Duration = 4, -- PLACEHOLDER
		Every = 0.5, -- PLACEHOLDER
		Beams = 3, -- PLACEHOLDER
		Turn = 40,
		BeamLength = 16, -- PLACEHOLDER
		BeamRadius = 1.6,
		EndBlast = {
			Radius = 9,
			Damage = 10,
			EdgeForce = 0.5,
			Knock = { Push = 45, Up = 35, Ragdoll = 1.25, Tumble = "Blast", PushTime = 0 },
		}, -- PLACEHOLDER
		Knockback = { Push = 14, Up = 4, Ragdoll = 0, Tumble = "Blast", PushTime = 0.12 },
		Reaction = "Stagger",
	},
	-- Wind + Laser Gate (Wall Solid=false + Gate).
	WindLaserGate = {
		DisplayName = "Wind Gate",
		ShopDesc = "Raise a gate of roaring wind. Anyone walking through is blown back. Adds Knockback.",
		Icon = "💨",
		Category = "Attack",
		Form = "Wall",
		Source = "Ground",
		Pose = "LaserGate",
		Element = "Wind",
		Effect = "Knockback",
		TouchEffects = {},
		TouchRange = 0,
		EffectEvery = 1,
		Solid = false,
		Gate = { Damage = 5, Every = 0.5, Depth = 1.5, Push = 30, Up = 8 }, -- PLACEHOLDER
		Advance = { Speed = 12, Time = 0.8, Shove = 1, Up = 4, Damage = 0 }, -- PLACEHOLDER (Q-W41)
		Crash = { Fall = 0.3, Reach = 8, Damage = 10, Push = 40, Up = 20, Ragdoll = 1, Tumble = "Flip" }, -- PLACEHOLDER
		Cooldown = 9, -- PLACEHOLDER (W-029)
		Damage = 0,
		WindUp = 0.4, -- PLACEHOLDER (W-037)
		Duration = 4.5, -- PLACEHOLDER
		Distance = 8,
		Width = 14,
		Height = 8,
		Thickness = 0.6,
		Reaction = "Stagger",
	},
	-- Wind + Sky Beam (SkyBeam).
	WindSkyBeam = {
		DisplayName = "Sky Tornado",
		ShopDesc = "Call down a beam of wind from the sky and steer it, blowing everyone away. Adds Knockback.",
		Icon = "💨",
		Category = "Attack",
		Form = "SkyBeam",
		Source = "RightHand",
		Pose = "SkyBeam",
		Element = "Wind",
		Effect = "Knockback",
		Cooldown = 10, -- PLACEHOLDER (W-029)
		WindUp = 0.5, -- PLACEHOLDER (W-037)
		Damage = 4, -- PLACEHOLDER: per tick
		Range = 60,
		Warning = 0.6, -- PLACEHOLDER
		BeamTime = 2.5, -- PLACEHOLDER
		Tick = 0.3,
		Radius = 4.5, -- PLACEHOLDER
		SteerSpeed = 14,
		Busy = 3.1, -- = Warning + BeamTime
		Knockback = { Push = 10, Up = 4, Ragdoll = 0, Tumble = "Blast", PushTime = 0.1 },
		Reaction = "Stagger",
	},
	-- Wind + Tractor Beam (TractorBeam).
	WindTractorBeam = {
		DisplayName = "Wind Tether",
		ShopDesc = "A stream of wind grabs your target and slowly drags them to you. Adds Knockback.",
		Icon = "💨",
		Category = "Attack",
		Form = "TractorBeam",
		Source = "BothHands",
		Pose = "TractorBeam",
		Element = "Wind",
		Effect = "Knockback",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.4, -- PLACEHOLDER (W-037)
		Damage = 3, -- PLACEHOLDER: when caught, then every DamageEvery
		Range = 50,
		Radius = 1.6,
		BeamTime = 2,
		Busy = 2,
		Tick = 0.1,
		DragSpeed = 16,
		StopAt = 6,
		DamageEvery = 0.5,
		MissTime = 0.35,
		Knockback = { Push = 10, Up = 2, Ragdoll = 0, Tumble = "Blast", PushTime = 0.1 },
		Reaction = "Yank",
	},
	-- Wind + Lance (Dash Lance).
	WindLance = {
		DisplayName = "Wind Lance",
		ShopDesc = "Dash forward behind a spear of wind, blasting anyone in your path. Adds Knockback.",
		Icon = "💨",
		Category = "Attack",
		Form = "Dash",
		Source = "RightHand",
		Pose = "Lance",
		Element = "Wind",
		Effect = "Knockback",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.4, -- PLACEHOLDER (W-037)
		Damage = 14, -- PLACEHOLDER: anyone the lance or the body passes, once
		Distance = 32, -- PLACEHOLDER
		DashTime = 0.35, -- PLACEHOLDER
		HitRadius = 4,
		Lance = { Reach = 13, Width = 2.2 }, -- PLACEHOLDER
		Knockback = { Push = 55, Up = 25, Ragdoll = 1.25, Tumble = "Roll", PushTime = 0 },
		Reaction = "Stagger",
	},
	-- Wind + Dome (Dome; a shield deals no hits, so no Knockback).
	WindDome = {
		DisplayName = "Wind Dome",
		ShopDesc = "A spinning dome of wind forms around you and stops spells for a moment.",
		Icon = "💨",
		Category = "Attack",
		Form = "Dome",
		Source = "Chest",
		Pose = "Dome",
		Element = "Wind",
		Cooldown = 10, -- PLACEHOLDER (W-029)
		WindUp = 0.3, -- PLACEHOLDER (W-037)
		Damage = 0,
		Radius = 7,
		Duration = 2.5, -- PLACEHOLDER
	},
	-- Wind + Giant Drop (GiantDrop).
	WindGiantDrop = {
		DisplayName = "Falling Cyclone",
		ShopDesc = "One huge ball of wind falls from the sky and bursts, blowing everyone away. Adds Knockback.",
		Icon = "💨",
		Category = "Attack",
		Form = "GiantDrop",
		Source = "BothHands",
		Pose = "GiantDrop",
		Element = "Wind",
		Effect = "Knockback",
		Cooldown = 11, -- PLACEHOLDER (W-029)
		WindUp = 0.5, -- PLACEHOLDER (W-037)
		Damage = 22, -- PLACEHOLDER
		Range = 60,
		Warning = 1, -- PLACEHOLDER
		FallTime = 0.5, -- PLACEHOLDER
		Radius = 14, -- PLACEHOLDER
		EdgeForce = 0.45,
		Knockback = { Push = 60, Up = 55, Ragdoll = 1.75, Tumble = "Flip", PushTime = 0 },
		Reaction = "Stagger",
	},
	-- Wind + Rolling Orb (Dash RollingOrb).
	WindRollingOrb = {
		DisplayName = "Rolling Whirlwind",
		ShopDesc = "Roll forward inside a spinning whirlwind, knocking players aside. Adds Knockback.",
		Icon = "💨",
		Category = "Attack",
		Form = "Dash",
		Source = "Chest",
		Pose = "RollingOrb",
		Element = "Wind",
		Effect = "Knockback",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.35, -- PLACEHOLDER (W-037)
		Damage = 10, -- PLACEHOLDER
		Distance = 34,
		DashTime = 0.55,
		HitRadius = 4.5,
		EndSlam = { Radius = 10, Damage = 12, EdgeForce = 0.5, Push = 35, Up = 55, Ragdoll = 1.5, Tumble = "Flip" }, -- PLACEHOLDER
		Knockback = { Push = 60, Up = 30, Ragdoll = 1.25, Tumble = "Roll", PushTime = 0 },
		Reaction = "Stagger",
	},
	-- Wind + Cage (Cage).
	WindCage = {
		DisplayName = "Wind Cage",
		ShopDesc = "Walls of wind crash down from the sky around your target and trap them. Adds Knockback.",
		Icon = "💨",
		Category = "Attack",
		Form = "Cage",
		Source = "RightHand",
		Pose = "Cage",
		Element = "Wind",
		Effect = "Knockback",
		Cooldown = 10, -- PLACEHOLDER (W-029); counted from when the walls go away
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		Damage = 10, -- PLACEHOLDER: when the walls land
		Range = 60, -- PLACEHOLDER
		Warning = 0.8, -- PLACEHOLDER
		Height = 9, -- PLACEHOLDER
		Duration = 3, -- PLACEHOLDER
		Cage = {
			Snap = 6, -- PLACEHOLDER
			Half = 5, -- PLACEHOLDER
			Thickness = 1.2,
			Fall = 0.3, -- PLACEHOLDER
			Crash = { Fall = 0.3, Damage = 12, Push = 30, Up = 40, Ragdoll = 1.25, Tumble = "Flip" }, -- PLACEHOLDER
		},
		Knockback = { Push = 40, Up = 18, Ragdoll = 0, Tumble = "Blast", PushTime = 0.2 },
		Reaction = "Stagger",
	},
	-- Wind + Pin (Bolt Pin).
	WindPin = {
		DisplayName = "Wind Wall Slam",
		ShopDesc = "Hook your target and slam them into a wall of wind. Adds Knockback.",
		Icon = "💨",
		Category = "Attack",
		Form = "Bolt",
		Source = "RightHand",
		Look = "Hook",
		Pose = "Pin",
		Element = "Wind",
		Effect = "Knockback",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.3, -- PLACEHOLDER (W-037)
		Damage = 4, -- PLACEHOLDER: the hook's bite
		Speed = 140,
		Range = 55, -- PLACEHOLDER
		HitRadius = 1.6,
		Pull = { StopAt = 4 },
		Pin = {
			WallAt = 6, -- PLACEHOLDER
			Width = 6, -- PLACEHOLDER
			Height = 7, -- PLACEHOLDER
			Thickness = 1.2,
			WallTime = 1.6, -- PLACEHOLDER
			Damage = 12, -- PLACEHOLDER
			Bounce = 18, -- PLACEHOLDER
			Up = 14, -- PLACEHOLDER
			Ragdoll = 1.5, -- PLACEHOLDER
		},
		Knockback = { Push = 75, Up = 4, Ragdoll = 0, Tumble = "Blast", PushTime = 0.4 },
		Reaction = "Yank",
	},
	-- Wind + Bulldozer (WallMove; no touch effect: Knockback only shapes hits).
	WindBulldozer = {
		DisplayName = "Gale Wall",
		ShopDesc = "A wall of wind rolls forward, pushing everyone in front of it. Adds Knockback.",
		Icon = "💨",
		Category = "Attack",
		Form = "Wall",
		Source = "Ground",
		Pose = "Bulldozer",
		Element = "Wind",
		Effect = "Knockback",
		TouchEffects = {},
		TouchRange = 0,
		EffectEvery = 1,
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.4, -- PLACEHOLDER (W-037)
		Damage = 0,
		Distance = 5,
		Width = 12,
		Height = 7,
		Thickness = 1.5,
		Duration = 2.2,
		Advance = { Speed = 22, Time = 1.6, Shove = 1.3, Up = 6, Damage = 10 }, -- PLACEHOLDER (Q-W41)
		Crash = { Fall = 0.35, Reach = 8, Damage = 10, Push = 50, Up = 30, Ragdoll = 1.25, Tumble = "Flip" }, -- PLACEHOLDER
	},
	-- Wind + Sky Lift (SkyLift).
	WindSkyLift = {
		DisplayName = "Tornado Lift",
		ShopDesc = "A tornado grabs your target and throws them high into the air. Adds Knockback.",
		Icon = "💨",
		Category = "Attack",
		Form = "SkyLift",
		Source = "RightHand",
		Pose = "SkyLift",
		Element = "Wind",
		Effect = "Knockback",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.4, -- PLACEHOLDER (W-037)
		Damage = 10, -- PLACEHOLDER: the grab
		Range = 60, -- PLACEHOLDER
		Warning = 0.7, -- PLACEHOLDER
		Radius = 5, -- PLACEHOLDER
		Lift = {
			Snap = 6, -- PLACEHOLDER
			Height = 14, -- PLACEHOLDER
			Time = 0.45, -- PLACEHOLDER
			Hold = 0.5, -- PLACEHOLDER
			Spin = 6,
			Drop = 40, -- PLACEHOLDER
		},
		Knockback = { Push = 0, Up = 0, Ragdoll = 1.5, Tumble = "Flip", PushTime = 0 },
		Reaction = "Yank",
	},
	-- Wind + Bomber Run (Dash Bombs).
	WindBomberRun = {
		DisplayName = "Gust Bomb Run",
		ShopDesc = "Dash forward while wind bombs fall behind you and burst. Adds Knockback.",
		Icon = "💨",
		Category = "Attack",
		Form = "Dash",
		Source = "Feet",
		Pose = "BomberRun",
		Element = "Wind",
		Effect = "Knockback",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.3, -- PLACEHOLDER (W-037)
		Damage = 6, -- PLACEHOLDER: per bomb
		Distance = 32,
		DashTime = 0.5,
		HitRadius = 4,
		Bombs = {
			Drops = 6,
			Every = 0.08,
			Delay = 0.05,
			Behind = 3,
			Spread = 3,
			Fall = 0.35,
			Radius = 4,
			MaxHitsEach = 2,
		}, -- PLACEHOLDER
		Knockback = { Push = 20, Up = 30, Ragdoll = 0, Tumble = "Blast", PushTime = 0.15 },
		Reaction = "Stagger",
	},
	-- Wind + Grapple (Grapple + ArriveBlast).
	WindGrapple = {
		DisplayName = "Wind Grapple",
		ShopDesc = "Throw a hook of wind, pull yourself to it and land in a blast of wind. Adds Knockback.",
		Icon = "💨",
		Category = "Attack",
		Form = "Grapple",
		Source = "RightHand",
		Pose = "Grapple",
		Element = "Wind",
		Effect = "Knockback",
		Cooldown = 8, -- PLACEHOLDER (W-029)
		WindUp = 0.25, -- PLACEHOLDER (W-037)
		Damage = 8, -- PLACEHOLDER
		Range = 50,
		HitRadius = 3.5,
		Busy = 1,
		Grapple = {
			HookSpeed = 160,
			StopShort = 2.5,
			StandHeight = 3,
			PullSpeed = 70,
			MinPullTime = 0.15,
			MaxPullTime = 0.7,
			Carry = 0.25,
		},
		ArriveBlast = {
			Radius = 8,
			Damage = 9,
			EdgeForce = 0.5,
			Knock = { Push = 40, Up = 35, Ragdoll = 1, Tumble = "Blast", PushTime = 0 },
		}, -- PLACEHOLDER
		Knockback = { Push = 40, Up = 20, Ragdoll = 0, Tumble = "Roll", PushTime = 0.2 },
		Reaction = "Stagger",
	},
	-- Lightning + Mortar (Lob).
	LightningMortar = {
		DisplayName = "Thunder Bomb",
		ShopDesc = "Lob a ball of lightning that strikes where it lands. Adds Shock.",
		Icon = "⚡",
		Category = "Attack",
		Form = "Lob",
		Source = "BothHands",
		Pose = "Mortar",
		Element = "Lightning",
		Effect = "Shock",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.5, -- PLACEHOLDER (W-037)
		Damage = 16, -- PLACEHOLDER
		Range = 70, -- PLACEHOLDER
		FlightTime = 0.95, -- PLACEHOLDER
		Apex = 15, -- PLACEHOLDER
		HitRadius = 1.3,
		Radius = 10, -- PLACEHOLDER
		EdgeForce = 0.45,
		Knockback = { Push = 45, Up = 55, Ragdoll = 1.5, Tumble = "Flip", PushTime = 0 },
		Reaction = "Shock",
	},
	-- Lightning + Turret (Turret + Collapse).
	LightningTurret = {
		DisplayName = "Tesla Tower",
		ShopDesc = "Build a crackling tower that zaps nearby players with sparks. Adds Shock.",
		Icon = "⚡",
		Category = "Attack",
		Form = "Turret",
		Source = "Ground",
		Pose = "Turret",
		Element = "Lightning",
		Effect = "Shock",
		Cooldown = 9, -- PLACEHOLDER (W-029); counted from when the tower goes away
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		Damage = 4, -- PLACEHOLDER: per icicle
		Distance = 6,
		Duration = 5.5, -- PLACEHOLDER
		Turret = { Height = 3.9, Range = 38, Every = 0.55, FirstShot = 0.5, Speed = 110, HitRadius = 1.0, Lead = 0.6 }, -- PLACEHOLDER
		Collapse = {
			Radius = 9,
			Damage = 8,
			Knock = { Push = 34, Up = 22, Ragdoll = 1, Tumble = "Flip", PushTime = 0 },
		}, -- PLACEHOLDER
		Knockback = { Push = 12, Up = 4, Ragdoll = 0, Tumble = "Blast", PushTime = 0.1 },
		Reaction = "Stagger",
	},
	-- Lightning + Volley (Rain Volley).
	LightningVolley = {
		DisplayName = "Spark Shower",
		ShopDesc = "Throw a fan of lightning balls that arc down and strike the spot you aim at. Adds Shock.",
		Icon = "⚡",
		Category = "Attack",
		Form = "Lob",
		Source = "RightHand",
		Pose = "Volley",
		Element = "Lightning",
		Effect = "Shock",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		Damage = 6, -- PLACEHOLDER: per icicle
		Range = 75,
		FlightTime = 0.8, -- PLACEHOLDER
		Apex = 13, -- PLACEHOLDER
		HitRadius = 0.8,
		Radius = 4.5, -- PLACEHOLDER
		EdgeForce = 0.6,
		MaxHitsEach = 2,
		Volley = { Count = 8, Stagger = 0.06, Width = 13, Depth = 3 }, -- PLACEHOLDER
		Knockback = { Push = 14, Up = 10, Ragdoll = 0, Tumble = "Blast", PushTime = 0.12 },
		Reaction = "Shock",
	},
	-- ===== Epic batch 11 (2026-12-13, owner: 40 per batch): the last 23 Lightning (Lightning family done) + the first 17
	-- Light. Both copy the approved Earth twin where there is one (no Crater: Shock has an immunity window, Heal goes to the
	-- caster), the Frost twin minus its Crater otherwise. Drawn with Fx/LightningEpic and the new Fx/LightEpic. Every
	-- number PLACEHOLDER. =====
	-- Lightning + Harpoon.
	LightningHarpoon = {
		DisplayName = "Thunder Harpoon",
		ShopDesc = "Throw a crackling harpoon of lightning that drags your target to you. Adds Shock.",
		Icon = "⚡",
		Category = "Attack",
		Form = "Bolt",
		Source = "RightHand",
		Pose = "Harpoon",
		Element = "Lightning",
		Effect = "Shock",
		Cooldown = 10, -- PLACEHOLDER (W-029)
		WindUp = 0.4, -- PLACEHOLDER (W-037)
		Damage = 8, -- PLACEHOLDER
		Speed = 190,
		Range = 110, -- PLACEHOLDER
		HitRadius = 1.4,
		Pull = { StopAt = 5 },
		Knockback = { Push = 100, Up = 6, Ragdoll = 0, Tumble = "Blast", PushTime = 0.7 }, -- pull speed
		Reaction = "Yank",
	},
	-- Lightning + Comet.
	LightningComet = {
		DisplayName = "Thunder Dash",
		ShopDesc = "Fly forward as a bolt of lightning and strike down at the end. Adds Shock.",
		Icon = "⚡",
		Category = "Attack",
		Form = "Dash",
		Source = "Feet",
		Pose = "Comet",
		Element = "Lightning",
		Effect = "Shock",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.35, -- PLACEHOLDER (W-037)
		Damage = 14, -- PLACEHOLDER: the blast
		Distance = 34, -- PLACEHOLDER
		DashTime = 0.38, -- PLACEHOLDER
		HitRadius = 4,
		Comet = { Radius = 10, EdgeForce = 0.45 }, -- PLACEHOLDER
		Knockback = { Push = 55, Up = 50, Ragdoll = 1.5, Tumble = "Flip", PushTime = 0 },
		Reaction = "Shock",
	},
	-- Lightning + Fissure.
	LightningFissure = {
		DisplayName = "Thunder Crack",
		ShopDesc = "A crack races along the ground, then lightning strikes all along it. Adds Shock.",
		Icon = "⚡",
		Category = "Attack",
		Form = "Fissure",
		Source = "Ground",
		Pose = "Fissure",
		Element = "Lightning",
		Effect = "Shock",
		Cooldown = 8, -- PLACEHOLDER (W-029)
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		Damage = 16, -- PLACEHOLDER
		Length = 42,
		Speed = 70,
		BurstDelay = 0.15,
		Width = 5,
		Knockback = { Push = 22, Up = 75, Ragdoll = 1.5, Tumble = "Flip", PushTime = 0 },
		Reaction = "Shock",
	},
	-- Lightning + BounceBomb.
	LightningBounceBomb = {
		DisplayName = "Bouncing Thunder Ball",
		ShopDesc = "Bowl a ball of lightning that bounces along, striking on every bounce and growing bigger. Adds Shock.",
		Icon = "⚡",
		Category = "Attack",
		Form = "BounceBomb",
		Source = "RightHand",
		Pose = "BounceBomb",
		Element = "Lightning",
		Effect = "Shock",
		Cooldown = 8, -- PLACEHOLDER (W-029)
		WindUp = 0.4, -- PLACEHOLDER (W-037)
		Damage = 8, -- PLACEHOLDER: per bounce
		Bounces = 3,
		FirstHop = 12,
		HopLength = 13,
		HopHeight = 6,
		HopTime = 0.42,
		Radius = 6, -- PLACEHOLDER: the first bounce
		Grow = 0.3, -- PLACEHOLDER
		EdgeForce = 0.5,
		MaxHitsEach = 2,
		Knockback = { Push = 35, Up = 45, Ragdoll = 1.25, Tumble = "Flip", PushTime = 0 },
		Reaction = "Shock",
	},
	-- Lightning + Fortress.
	LightningFortress = {
		DisplayName = "Thunder Fortress",
		ShopDesc = "Walls of lightning rise in a ring around you, then burst outward in a spray of sparks. Adds Shock.",
		Icon = "⚡",
		Category = "Attack",
		Form = "Fortress",
		Source = "Ground",
		Pose = "Fortress",
		Element = "Lightning",
		Effect = "Shock",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		Damage = 0,
		Count = 6,
		StartRadius = 4,
		Radius = 10,
		Height = 8,
		Thickness = 1.2,
		Duration = 4, -- PLACEHOLDER
		Advance = { Time = 0.35, Push = 45, Up = 10, Damage = 8 }, -- PLACEHOLDER
		Crash = { Fall = 0.35, Reach = 8, Damage = 10, Push = 45, Up = 25, Ragdoll = 1, Tumble = "Flip" }, -- PLACEHOLDER
		Cluster = {
			Count = 12,
			Speed = 80,
			Range = 26,
			HitRadius = 0.9,
			Rise = 0.05,
			Damage = 4,
			MaxHitsEach = 2,
			Knock = { Push = 16, Up = 8, Ragdoll = 0, Tumble = "Blast", PushTime = 0.1 },
		}, -- PLACEHOLDER
	},
	-- Lightning + LeapSlam.
	LightningLeapSlam = {
		DisplayName = "Thunder Leap",
		ShopDesc = "Jump high and crash down like a lightning bolt, sending a row of strikes racing ahead. Adds Shock.",
		Icon = "⚡",
		Category = "Attack",
		Form = "LeapSlam",
		Source = "Ground",
		Pose = "LeapSlam",
		Element = "Lightning",
		Effect = "Shock",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.4, -- PLACEHOLDER (W-037)
		Damage = 16, -- PLACEHOLDER
		Range = 45, -- PLACEHOLDER
		LeapTime = 0.8, -- PLACEHOLDER
		LeapHeight = 17, -- PLACEHOLDER
		Busy = 0.8, -- = LeapTime
		Radius = 12, -- PLACEHOLDER
		EdgeForce = 0.5,
		Spikes = {
			Start = 5,
			Spacing = 4.5,
			Count = 6,
			Delay = 0.15,
			Gap = 0.07,
			Reach = 3,
			Damage = 6,
			Knock = { Push = 8, Up = 28, Ragdoll = 1, Tumble = "Flip", PushTime = 0 },
		}, -- PLACEHOLDER
		Knockback = { Push = 50, Up = 65, Ragdoll = 1.75, Tumble = "Flip", PushTime = 0 },
		Reaction = "Shock",
	},
	-- Lightning + Crush.
	LightningCrush = {
		DisplayName = "Thunder Crush",
		ShopDesc = "Pull everyone nearby in, then call down a huge lightning strike. Adds Shock.",
		Icon = "⚡",
		Category = "Attack",
		Form = "Crush",
		Source = "BothHands",
		Pose = "Crush",
		Element = "Lightning",
		Effect = "Shock",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.4, -- PLACEHOLDER (W-037)
		Damage = 15, -- PLACEHOLDER
		Pull = { Radius = 20, Time = 0.45, StopAt = 3.5, Up = 6 },
		Busy = 0.45,
		Radius = 9,
		EdgeForce = 0.6,
		Knockback = { Push = 35, Up = 70, Ragdoll = 1.5, Tumble = "Flip", PushTime = 0 },
		Reaction = "Shock",
	},
	-- Lightning + Ram.
	LightningRam = {
		DisplayName = "Thunder Charge",
		ShopDesc = "Charge forward and slam at the end, while lightning strikes along the path behind you. Adds Shock.",
		Icon = "⚡",
		Category = "Attack",
		Form = "Dash",
		Source = "Feet",
		Pose = "Ram",
		Element = "Lightning",
		Effect = "Shock",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.3, -- PLACEHOLDER (W-037)
		Damage = 6, -- PLACEHOLDER
		Distance = 30,
		DashTime = 0.4,
		HitRadius = 4,
		Knockback = { Push = 45, Up = 14, Ragdoll = 0, Tumble = "Roll", PushTime = 0.2 },
		EndSlam = { Radius = 10, Damage = 14, EdgeForce = 0.5, Push = 50, Up = 60, Ragdoll = 1.5, Tumble = "Flip" }, -- PLACEHOLDER
		Spikes = {
			Spacing = 4.5,
			Count = 6,
			StopShort = 6,
			Delay = 0.1,
			Gap = 0.05,
			Reach = 3,
			Damage = 6,
			Knock = { Push = 6, Up = 28, Ragdoll = 1, Tumble = "Flip", PushTime = 0 },
		}, -- PLACEHOLDER
		Reaction = "Shock",
	},
	-- Lightning + LaserOrb.
	LightningLaserOrb = {
		DisplayName = "Spinning Thunder Orb",
		ShopDesc = "Throw a floating ball of lightning that zaps everyone around it, then explodes. Adds Shock.",
		Icon = "⚡",
		Category = "Attack",
		Form = "LaserOrb",
		Source = "RightHand",
		Pose = "LaserOrb",
		Element = "Lightning",
		Effect = "Shock",
		Cooldown = 9, -- PLACEHOLDER (W-029); counted from when the orb goes away
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		Damage = 4, -- PLACEHOLDER: per jet that touches you
		Speed = 40,
		Range = 40,
		Hover = 3,
		Duration = 4, -- PLACEHOLDER
		Every = 0.5, -- PLACEHOLDER
		Beams = 3, -- PLACEHOLDER
		Turn = 40,
		BeamLength = 16, -- PLACEHOLDER
		BeamRadius = 1.6,
		EndBlast = {
			Radius = 9,
			Damage = 10,
			EdgeForce = 0.5,
			Knock = { Push = 45, Up = 35, Ragdoll = 1.25, Tumble = "Blast", PushTime = 0 },
		}, -- PLACEHOLDER
		Knockback = { Push = 14, Up = 4, Ragdoll = 0, Tumble = "Blast", PushTime = 0.12 },
		Reaction = "Shock",
	},
	-- Lightning + LaserGate.
	LightningLaserGate = {
		DisplayName = "Thunder Gate",
		ShopDesc = "Raise a gate of crackling lightning. Anyone walking through gets zapped. Adds Shock.",
		Icon = "⚡",
		Category = "Attack",
		Form = "Wall",
		Source = "Ground",
		Pose = "LaserGate",
		Element = "Lightning",
		Effect = "Shock",
		TouchRange = 2,
		EffectEvery = 1,
		Solid = false,
		Gate = { Damage = 5, Every = 0.5, Depth = 1.5, Push = 30, Up = 8 }, -- PLACEHOLDER
		Advance = { Speed = 12, Time = 0.8, Shove = 1, Up = 4, Damage = 0 }, -- PLACEHOLDER (Q-W41)
		Crash = { Fall = 0.3, Reach = 8, Damage = 10, Push = 40, Up = 20, Ragdoll = 1, Tumble = "Flip" }, -- PLACEHOLDER
		Cooldown = 9, -- PLACEHOLDER (W-029)
		Damage = 0,
		WindUp = 0.4, -- PLACEHOLDER (W-037)
		Duration = 4.5, -- PLACEHOLDER
		Distance = 8,
		Width = 14,
		Height = 8,
		Thickness = 0.6,
		Reaction = "Shock",
	},
	-- Lightning + SkyBeam.
	LightningSkyBeam = {
		DisplayName = "Storm Beam",
		ShopDesc = "Call down a beam of lightning from the sky and steer it. Adds Shock.",
		Icon = "⚡",
		Category = "Attack",
		Form = "SkyBeam",
		Source = "RightHand",
		Pose = "SkyBeam",
		Element = "Lightning",
		Effect = "Shock",
		Cooldown = 10, -- PLACEHOLDER (W-029)
		WindUp = 0.5, -- PLACEHOLDER (W-037)
		Damage = 4, -- PLACEHOLDER: per tick
		Range = 60,
		Warning = 0.6, -- PLACEHOLDER
		BeamTime = 2.5, -- PLACEHOLDER
		Tick = 0.3,
		Radius = 4.5, -- PLACEHOLDER
		SteerSpeed = 14,
		Busy = 3.1, -- = Warning + BeamTime
		Knockback = { Push = 10, Up = 4, Ragdoll = 0, Tumble = "Blast", PushTime = 0.1 },
		Reaction = "Shock",
	},
	-- Lightning + TractorBeam.
	LightningTractorBeam = {
		DisplayName = "Thunder Tether",
		ShopDesc = "A crackling beam of lightning grabs your target and slowly drags them to you. Adds Shock.",
		Icon = "⚡",
		Category = "Attack",
		Form = "TractorBeam",
		Source = "BothHands",
		Pose = "TractorBeam",
		Element = "Lightning",
		Effect = "Shock",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.4, -- PLACEHOLDER (W-037)
		Damage = 3, -- PLACEHOLDER: when caught, then every DamageEvery
		Range = 50,
		Radius = 1.6,
		BeamTime = 2,
		Busy = 2,
		Tick = 0.1,
		DragSpeed = 16,
		StopAt = 6,
		DamageEvery = 0.5,
		MissTime = 0.35,
		Knockback = { Push = 10, Up = 2, Ragdoll = 0, Tumble = "Blast", PushTime = 0.1 },
		Reaction = "Yank",
	},
	-- Lightning + Lance.
	LightningLance = {
		DisplayName = "Thunder Lance",
		ShopDesc = "Dash forward behind a spear of lightning, zapping anyone in your path. Adds Shock.",
		Icon = "⚡",
		Category = "Attack",
		Form = "Dash",
		Source = "RightHand",
		Pose = "Lance",
		Element = "Lightning",
		Effect = "Shock",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.4, -- PLACEHOLDER (W-037)
		Damage = 14, -- PLACEHOLDER: anyone the lance or the body passes, once
		Distance = 32, -- PLACEHOLDER
		DashTime = 0.35, -- PLACEHOLDER
		HitRadius = 4,
		Lance = { Reach = 13, Width = 2.2 }, -- PLACEHOLDER
		Knockback = { Push = 55, Up = 25, Ragdoll = 1.25, Tumble = "Roll", PushTime = 0 },
		Reaction = "Shock",
	},
	-- Lightning + Dome.
	LightningDome = {
		DisplayName = "Thunder Dome",
		ShopDesc = "A crackling dome of lightning forms around you and stops spells for a moment.",
		Icon = "⚡",
		Category = "Attack",
		Form = "Dome",
		Source = "Chest",
		Pose = "Dome",
		Element = "Lightning",
		Cooldown = 10, -- PLACEHOLDER (W-029)
		WindUp = 0.3, -- PLACEHOLDER (W-037)
		Damage = 0,
		Radius = 7,
		Duration = 2.5, -- PLACEHOLDER
	},
	-- Lightning + GiantDrop.
	LightningGiantDrop = {
		DisplayName = "Falling Thunderball",
		ShopDesc = "One huge ball of lightning falls from the sky and explodes in a storm of strikes. Adds Shock.",
		Icon = "⚡",
		Category = "Attack",
		Form = "GiantDrop",
		Source = "BothHands",
		Pose = "GiantDrop",
		Element = "Lightning",
		Effect = "Shock",
		Cooldown = 11, -- PLACEHOLDER (W-029)
		WindUp = 0.5, -- PLACEHOLDER (W-037)
		Damage = 22, -- PLACEHOLDER
		Range = 60,
		Warning = 1, -- PLACEHOLDER
		FallTime = 0.5, -- PLACEHOLDER
		Radius = 14, -- PLACEHOLDER
		EdgeForce = 0.45,
		Knockback = { Push = 60, Up = 55, Ragdoll = 1.75, Tumble = "Flip", PushTime = 0 },
		Reaction = "Shock",
	},
	-- Lightning + Vortex.
	LightningVortex = {
		DisplayName = "Thunder Vortex",
		ShopDesc = "Throw a crackling storm that pulls everyone in and zaps them, then explodes. Adds Shock.",
		Icon = "⚡",
		Category = "Attack",
		Form = "Vortex",
		Source = "RightHand",
		Pose = "Vortex",
		Element = "Lightning",
		Effect = "Shock",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.4, -- PLACEHOLDER (W-037)
		Damage = 3, -- PLACEHOLDER: every DamageEvery s in the core
		Speed = 35,
		Range = 45,
		HitRadius = 1.5,
		Duration = 2.5, -- PLACEHOLDER
		PullRadius = 16,
		CoreRadius = 3.5,
		PullSpeed = 18,
		Swirl = 0.45,
		DamageEvery = 0.5,
		Knockback = { Push = 8, Up = 2, Ragdoll = 0, Tumble = "Blast", PushTime = 0.1 },
		Reaction = "Shock",
	},
	-- Lightning + RollingOrb.
	LightningRollingOrb = {
		DisplayName = "Rolling Thunderball",
		ShopDesc = "Roll forward inside a ball of lightning, zapping players aside. Adds Shock.",
		Icon = "⚡",
		Category = "Attack",
		Form = "Dash",
		Source = "Chest",
		Pose = "RollingOrb",
		Element = "Lightning",
		Effect = "Shock",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.35, -- PLACEHOLDER (W-037)
		Damage = 10, -- PLACEHOLDER
		Distance = 34,
		DashTime = 0.55,
		HitRadius = 4.5,
		EndSlam = { Radius = 10, Damage = 12, EdgeForce = 0.5, Push = 35, Up = 55, Ragdoll = 1.5, Tumble = "Flip" }, -- PLACEHOLDER
		Knockback = { Push = 60, Up = 30, Ragdoll = 1.25, Tumble = "Roll", PushTime = 0 },
		Reaction = "Shock",
	},
	-- Lightning + Cage.
	LightningCage = {
		DisplayName = "Thunder Cage",
		ShopDesc = "Walls of lightning crash down from the sky around your target and trap them. Adds Shock.",
		Icon = "⚡",
		Category = "Attack",
		Form = "Cage",
		Source = "RightHand",
		Pose = "Cage",
		Element = "Lightning",
		Effect = "Shock",
		Cooldown = 10, -- PLACEHOLDER (W-029); counted from when the walls go away
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		Damage = 10, -- PLACEHOLDER: when the walls land
		Range = 60, -- PLACEHOLDER
		Warning = 0.8, -- PLACEHOLDER
		Height = 9, -- PLACEHOLDER
		Duration = 3, -- PLACEHOLDER
		Cage = {
			Snap = 6, -- PLACEHOLDER
			Half = 5, -- PLACEHOLDER
			Thickness = 1.2,
			Fall = 0.3, -- PLACEHOLDER
			Crash = { Fall = 0.3, Damage = 12, Push = 30, Up = 40, Ragdoll = 1.25, Tumble = "Flip" }, -- PLACEHOLDER
		},
		Knockback = { Push = 40, Up = 18, Ragdoll = 0, Tumble = "Blast", PushTime = 0.2 },
		Reaction = "Shock",
	},
	-- Lightning + Pin.
	LightningPin = {
		DisplayName = "Thunder Wall Slam",
		ShopDesc = "Hook your target and slam them into a wall of lightning. Adds Shock.",
		Icon = "⚡",
		Category = "Attack",
		Form = "Bolt",
		Source = "RightHand",
		Look = "Hook",
		Pose = "Pin",
		Element = "Lightning",
		Effect = "Shock",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.3, -- PLACEHOLDER (W-037)
		Damage = 4, -- PLACEHOLDER: the hook's bite
		Speed = 140,
		Range = 55, -- PLACEHOLDER
		HitRadius = 1.6,
		Pull = { StopAt = 4 },
		Pin = {
			WallAt = 6, -- PLACEHOLDER
			Width = 6, -- PLACEHOLDER
			Height = 7, -- PLACEHOLDER
			Thickness = 1.2,
			WallTime = 1.6, -- PLACEHOLDER
			Damage = 12, -- PLACEHOLDER
			Bounce = 18, -- PLACEHOLDER
			Up = 14, -- PLACEHOLDER
			Ragdoll = 1.5, -- PLACEHOLDER
		},
		Knockback = { Push = 75, Up = 4, Ragdoll = 0, Tumble = "Blast", PushTime = 0.4 },
		Reaction = "Yank",
	},
	-- Lightning + Bulldozer.
	LightningBulldozer = {
		DisplayName = "Thunder Wall",
		ShopDesc = "A crackling wall of lightning rolls forward, pushing and zapping everyone in front of it. Adds Shock.",
		Icon = "⚡",
		Category = "Attack",
		Form = "Wall",
		Source = "Ground",
		Pose = "Bulldozer",
		Element = "Lightning",
		Effect = "Shock",
		TouchRange = 2,
		EffectEvery = 1,
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.4, -- PLACEHOLDER (W-037)
		Damage = 0,
		Distance = 5,
		Width = 12,
		Height = 7,
		Thickness = 1.5,
		Duration = 2.2,
		Advance = { Speed = 22, Time = 1.6, Shove = 1.3, Up = 6, Damage = 10 }, -- PLACEHOLDER (Q-W41)
		Crash = { Fall = 0.35, Reach = 8, Damage = 10, Push = 50, Up = 30, Ragdoll = 1.25, Tumble = "Flip" }, -- PLACEHOLDER
	},
	-- Lightning + SkyLift.
	LightningSkyLift = {
		DisplayName = "Thunder Lift",
		ShopDesc = "A bolt of lightning grabs your target and throws them high into the air. Adds Shock.",
		Icon = "⚡",
		Category = "Attack",
		Form = "SkyLift",
		Source = "RightHand",
		Pose = "SkyLift",
		Element = "Lightning",
		Effect = "Shock",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.4, -- PLACEHOLDER (W-037)
		Damage = 10, -- PLACEHOLDER: the grab
		Range = 60, -- PLACEHOLDER
		Warning = 0.7, -- PLACEHOLDER
		Radius = 5, -- PLACEHOLDER
		Lift = {
			Snap = 6, -- PLACEHOLDER
			Height = 14, -- PLACEHOLDER
			Time = 0.45, -- PLACEHOLDER
			Hold = 0.5, -- PLACEHOLDER
			Spin = 6,
			Drop = 40, -- PLACEHOLDER
		},
		Knockback = { Push = 0, Up = 0, Ragdoll = 1.5, Tumble = "Flip", PushTime = 0 },
		Reaction = "Yank",
	},
	-- Lightning + BomberRun.
	LightningBomberRun = {
		DisplayName = "Thunder Bomb Run",
		ShopDesc = "Dash forward while lightning strikes down behind you. Adds Shock.",
		Icon = "⚡",
		Category = "Attack",
		Form = "Dash",
		Source = "Feet",
		Pose = "BomberRun",
		Element = "Lightning",
		Effect = "Shock",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.3, -- PLACEHOLDER (W-037)
		Damage = 6, -- PLACEHOLDER: per bomb
		Distance = 32,
		DashTime = 0.5,
		HitRadius = 4,
		Bombs = {
			Drops = 6,
			Every = 0.08,
			Delay = 0.05,
			Behind = 3,
			Spread = 3,
			Fall = 0.35,
			Radius = 4,
			MaxHitsEach = 2,
		}, -- PLACEHOLDER
		Knockback = { Push = 20, Up = 30, Ragdoll = 0, Tumble = "Blast", PushTime = 0.15 },
		Reaction = "Shock",
	},
	-- Lightning + Grapple.
	LightningGrapple = {
		DisplayName = "Thunder Grapple",
		ShopDesc = "Throw a lightning hook, pull yourself to it and land in a lightning strike. Adds Shock.",
		Icon = "⚡",
		Category = "Attack",
		Form = "Grapple",
		Source = "RightHand",
		Pose = "Grapple",
		Element = "Lightning",
		Effect = "Shock",
		Cooldown = 8, -- PLACEHOLDER (W-029)
		WindUp = 0.25, -- PLACEHOLDER (W-037)
		Damage = 8, -- PLACEHOLDER
		Range = 50,
		HitRadius = 3.5,
		Busy = 1,
		Grapple = {
			HookSpeed = 160,
			StopShort = 2.5,
			StandHeight = 3,
			PullSpeed = 70,
			MinPullTime = 0.15,
			MaxPullTime = 0.7,
			Carry = 0.25,
		},
		ArriveBlast = {
			Radius = 8,
			Damage = 9,
			EdgeForce = 0.5,
			Knock = { Push = 40, Up = 35, Ragdoll = 1, Tumble = "Blast", PushTime = 0 },
		}, -- PLACEHOLDER
		Knockback = { Push = 40, Up = 20, Ragdoll = 0, Tumble = "Roll", PushTime = 0.2 },
		Reaction = "Shock",
	},
	-- Light + Mortar.
	LightMortar = {
		DisplayName = "Holy Bomb",
		ShopDesc = "Lob a ball of holy light that bursts where it lands. Every hit heals you a little.",
		Icon = "✨",
		Category = "Attack",
		Form = "Lob",
		Source = "BothHands",
		Pose = "Mortar",
		Element = "Light",
		Effect = "Heal",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.5, -- PLACEHOLDER (W-037)
		Damage = 16, -- PLACEHOLDER
		Range = 70, -- PLACEHOLDER
		FlightTime = 0.95, -- PLACEHOLDER
		Apex = 15, -- PLACEHOLDER
		HitRadius = 1.3,
		Radius = 10, -- PLACEHOLDER
		EdgeForce = 0.45,
		Knockback = { Push = 45, Up = 55, Ragdoll = 1.5, Tumble = "Flip", PushTime = 0 },
		Reaction = "Stagger",
	},
	-- Light + RapidFire.
	LightRapidFire = {
		DisplayName = "Light Barrage",
		ShopDesc = "Fire a quick stream of light arrows, ending with one huge arrow. Every hit heals you a little.",
		Icon = "✨",
		Category = "Attack",
		Form = "Bolt",
		Source = "BothHands",
		Pose = "RapidFire",
		Element = "Light",
		Effect = "Heal",
		Cooldown = 8, -- PLACEHOLDER (W-029)
		WindUp = 0.3, -- PLACEHOLDER (W-037)
		Damage = 3, -- PLACEHOLDER: per small icicle
		Speed = 170,
		Range = 120,
		HitRadius = 1.0,
		Burst = {
			Count = 8,
			Gap = 0.09,
			Spread = 3,
			Finisher = {
				Pause = 0.18,
				Damage = 9,
				HitRadius = 1.8,
				Knock = { Push = 50, Up = 26, Ragdoll = 1.25, Tumble = "Blast", PushTime = 0 },
			},
		}, -- PLACEHOLDER
		Busy = 0.81, -- = (Count - 1) * Gap + Finisher.Pause
		Knockback = { Push = 10, Up = 3, Ragdoll = 0, Tumble = "Blast", PushTime = 0.08 },
		Reaction = "Stagger",
	},
	-- Light + ClusterBomb.
	LightClusterBomb = {
		DisplayName = "Starburst Bomb",
		ShopDesc = "Throw a ball of light that bursts into golden stars flying outward. Every hit heals you a little.",
		Icon = "✨",
		Category = "Attack",
		Form = "Bolt",
		Source = "RightHand",
		Pose = "ClusterBomb",
		Element = "Light",
		Effect = "Heal",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		Damage = 11, -- PLACEHOLDER: the big blast (centre)
		Speed = 55,
		Range = 90,
		HitRadius = 2.2,
		Explode = { Radius = 8, EdgeForce = 0.5 }, -- PLACEHOLDER
		Cluster = {
			Count = 10,
			Speed = 75,
			Range = 24,
			HitRadius = 0.9,
			Rise = 0.12,
			Damage = 4,
			MaxHitsEach = 2,
			Knock = { Push = 16, Up = 8, Ragdoll = 0, Tumble = "Blast", PushTime = 0.1 },
		}, -- PLACEHOLDER
		Knockback = { Push = 45, Up = 35, Ragdoll = 1.25, Tumble = "Blast", PushTime = 0 },
		Reaction = "Stagger",
	},
	-- Light + Turret.
	LightTurret = {
		DisplayName = "Holy Tower",
		ShopDesc = "Build a glowing tower of light that shoots golden stars at nearby players. Every hit heals you a little.",
		Icon = "✨",
		Category = "Attack",
		Form = "Turret",
		Source = "Ground",
		Pose = "Turret",
		Element = "Light",
		Effect = "Heal",
		Cooldown = 9, -- PLACEHOLDER (W-029); counted from when the tower goes away
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		Damage = 4, -- PLACEHOLDER: per icicle
		Distance = 6,
		Duration = 5.5, -- PLACEHOLDER
		Turret = { Height = 3.9, Range = 38, Every = 0.55, FirstShot = 0.5, Speed = 110, HitRadius = 1.0, Lead = 0.6 }, -- PLACEHOLDER
		Collapse = {
			Radius = 9,
			Damage = 8,
			Knock = { Push = 34, Up = 22, Ragdoll = 1, Tumble = "Flip", PushTime = 0 },
		}, -- PLACEHOLDER
		Knockback = { Push = 12, Up = 4, Ragdoll = 0, Tumble = "Blast", PushTime = 0.1 },
		Reaction = "Stagger",
	},
	-- Light + Volley.
	LightVolley = {
		DisplayName = "Star Shower",
		ShopDesc = "Throw a fan of light balls that arc down on the spot you aim at. Every hit heals you a little.",
		Icon = "✨",
		Category = "Attack",
		Form = "Lob",
		Source = "RightHand",
		Pose = "Volley",
		Element = "Light",
		Effect = "Heal",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		Damage = 6, -- PLACEHOLDER: per icicle
		Range = 75,
		FlightTime = 0.8, -- PLACEHOLDER
		Apex = 13, -- PLACEHOLDER
		HitRadius = 0.8,
		Radius = 4.5, -- PLACEHOLDER
		EdgeForce = 0.6,
		MaxHitsEach = 2,
		Volley = { Count = 8, Stagger = 0.06, Width = 13, Depth = 3 }, -- PLACEHOLDER
		Knockback = { Push = 14, Up = 10, Ragdoll = 0, Tumble = "Blast", PushTime = 0.12 },
		Reaction = "Stagger",
	},
	-- Light + Harpoon.
	LightHarpoon = {
		DisplayName = "Light Harpoon",
		ShopDesc = "Throw a long harpoon of light that drags your target to you. Every hit heals you a little.",
		Icon = "✨",
		Category = "Attack",
		Form = "Bolt",
		Source = "RightHand",
		Pose = "Harpoon",
		Element = "Light",
		Effect = "Heal",
		Cooldown = 10, -- PLACEHOLDER (W-029)
		WindUp = 0.4, -- PLACEHOLDER (W-037)
		Damage = 8, -- PLACEHOLDER
		Speed = 190,
		Range = 110, -- PLACEHOLDER
		HitRadius = 1.4,
		Pull = { StopAt = 5 },
		Knockback = { Push = 100, Up = 6, Ragdoll = 0, Tumble = "Blast", PushTime = 0.7 }, -- pull speed
		Reaction = "Yank",
	},
	-- Light + Comet.
	LightComet = {
		DisplayName = "Holy Dash",
		ShopDesc = "Fly forward as a beam of light and burst at the end. Every hit heals you a little.",
		Icon = "✨",
		Category = "Attack",
		Form = "Dash",
		Source = "Feet",
		Pose = "Comet",
		Element = "Light",
		Effect = "Heal",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.35, -- PLACEHOLDER (W-037)
		Damage = 14, -- PLACEHOLDER: the blast
		Distance = 34, -- PLACEHOLDER
		DashTime = 0.38, -- PLACEHOLDER
		HitRadius = 4,
		Comet = { Radius = 10, EdgeForce = 0.45 }, -- PLACEHOLDER
		Knockback = { Push = 55, Up = 50, Ragdoll = 1.5, Tumble = "Flip", PushTime = 0 },
		Reaction = "Stagger",
	},
	-- Light + Fissure.
	LightFissure = {
		DisplayName = "Holy Crack",
		ShopDesc = "A crack races along the ground, then pillars of light burst up all along it. Every hit heals you a little.",
		Icon = "✨",
		Category = "Attack",
		Form = "Fissure",
		Source = "Ground",
		Pose = "Fissure",
		Element = "Light",
		Effect = "Heal",
		Cooldown = 8, -- PLACEHOLDER (W-029)
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		Damage = 16, -- PLACEHOLDER
		Length = 42,
		Speed = 70,
		BurstDelay = 0.15,
		Width = 5,
		Knockback = { Push = 22, Up = 75, Ragdoll = 1.5, Tumble = "Flip", PushTime = 0 },
		Reaction = "Stagger",
	},
	-- Light + BounceBomb.
	LightBounceBomb = {
		DisplayName = "Bouncing Sun",
		ShopDesc = "Bowl a ball of light that bounces along, bursting on every bounce and growing bigger. Every hit heals you a little.",
		Icon = "✨",
		Category = "Attack",
		Form = "BounceBomb",
		Source = "RightHand",
		Pose = "BounceBomb",
		Element = "Light",
		Effect = "Heal",
		Cooldown = 8, -- PLACEHOLDER (W-029)
		WindUp = 0.4, -- PLACEHOLDER (W-037)
		Damage = 8, -- PLACEHOLDER: per bounce
		Bounces = 3,
		FirstHop = 12,
		HopLength = 13,
		HopHeight = 6,
		HopTime = 0.42,
		Radius = 6, -- PLACEHOLDER: the first bounce
		Grow = 0.3, -- PLACEHOLDER
		EdgeForce = 0.5,
		MaxHitsEach = 2,
		Knockback = { Push = 35, Up = 45, Ragdoll = 1.25, Tumble = "Flip", PushTime = 0 },
		Reaction = "Stagger",
	},
	-- Light + Fortress.
	LightFortress = {
		DisplayName = "Holy Fortress",
		ShopDesc = "Walls of light rise in a ring around you, then burst outward in a spray of golden stars. Every hit heals you a little.",
		Icon = "✨",
		Category = "Attack",
		Form = "Fortress",
		Source = "Ground",
		Pose = "Fortress",
		Element = "Light",
		Effect = "Heal",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		Damage = 0,
		Count = 6,
		StartRadius = 4,
		Radius = 10,
		Height = 8,
		Thickness = 1.2,
		Duration = 4, -- PLACEHOLDER
		Advance = { Time = 0.35, Push = 45, Up = 10, Damage = 8 }, -- PLACEHOLDER
		Crash = { Fall = 0.35, Reach = 8, Damage = 10, Push = 45, Up = 25, Ragdoll = 1, Tumble = "Flip" }, -- PLACEHOLDER
		Cluster = {
			Count = 12,
			Speed = 80,
			Range = 26,
			HitRadius = 0.9,
			Rise = 0.05,
			Damage = 4,
			MaxHitsEach = 2,
			Knock = { Push = 16, Up = 8, Ragdoll = 0, Tumble = "Blast", PushTime = 0.1 },
		}, -- PLACEHOLDER
	},
	-- Light + LeapSlam.
	LightLeapSlam = {
		DisplayName = "Angel Leap",
		ShopDesc = "Jump high and crash down in a burst of holy light that sends pillars of light racing ahead. Every hit heals you a little.",
		Icon = "✨",
		Category = "Attack",
		Form = "LeapSlam",
		Source = "Ground",
		Pose = "LeapSlam",
		Element = "Light",
		Effect = "Heal",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.4, -- PLACEHOLDER (W-037)
		Damage = 16, -- PLACEHOLDER
		Range = 45, -- PLACEHOLDER
		LeapTime = 0.8, -- PLACEHOLDER
		LeapHeight = 17, -- PLACEHOLDER
		Busy = 0.8, -- = LeapTime
		Radius = 12, -- PLACEHOLDER
		EdgeForce = 0.5,
		Spikes = {
			Start = 5,
			Spacing = 4.5,
			Count = 6,
			Delay = 0.15,
			Gap = 0.07,
			Reach = 3,
			Damage = 6,
			Knock = { Push = 8, Up = 28, Ragdoll = 1, Tumble = "Flip", PushTime = 0 },
		}, -- PLACEHOLDER
		Knockback = { Push = 50, Up = 65, Ragdoll = 1.75, Tumble = "Flip", PushTime = 0 },
		Reaction = "Stagger",
	},
	-- Light + Ram.
	LightRam = {
		DisplayName = "Holy Charge",
		ShopDesc = "Charge forward and slam at the end, while pillars of light strike along the path behind you. Every hit heals you a little.",
		Icon = "✨",
		Category = "Attack",
		Form = "Dash",
		Source = "Feet",
		Pose = "Ram",
		Element = "Light",
		Effect = "Heal",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.3, -- PLACEHOLDER (W-037)
		Damage = 6, -- PLACEHOLDER
		Distance = 30,
		DashTime = 0.4,
		HitRadius = 4,
		Knockback = { Push = 45, Up = 14, Ragdoll = 0, Tumble = "Roll", PushTime = 0.2 },
		EndSlam = { Radius = 10, Damage = 14, EdgeForce = 0.5, Push = 50, Up = 60, Ragdoll = 1.5, Tumble = "Flip" }, -- PLACEHOLDER
		Spikes = {
			Spacing = 4.5,
			Count = 6,
			StopShort = 6,
			Delay = 0.1,
			Gap = 0.05,
			Reach = 3,
			Damage = 6,
			Knock = { Push = 6, Up = 28, Ragdoll = 1, Tumble = "Flip", PushTime = 0 },
		}, -- PLACEHOLDER
		Reaction = "Stagger",
	},
	-- Light + LaserOrb.
	LightLaserOrb = {
		DisplayName = "Spinning Sun Orb",
		ShopDesc = "Throw a floating sun that fires beams of light around it, then bursts. Every hit heals you a little.",
		Icon = "✨",
		Category = "Attack",
		Form = "LaserOrb",
		Source = "RightHand",
		Pose = "LaserOrb",
		Element = "Light",
		Effect = "Heal",
		Cooldown = 9, -- PLACEHOLDER (W-029); counted from when the orb goes away
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		Damage = 4, -- PLACEHOLDER: per jet that touches you
		Speed = 40,
		Range = 40,
		Hover = 3,
		Duration = 4, -- PLACEHOLDER
		Every = 0.5, -- PLACEHOLDER
		Beams = 3, -- PLACEHOLDER
		Turn = 40,
		BeamLength = 16, -- PLACEHOLDER
		BeamRadius = 1.6,
		EndBlast = {
			Radius = 9,
			Damage = 10,
			EdgeForce = 0.5,
			Knock = { Push = 45, Up = 35, Ragdoll = 1.25, Tumble = "Blast", PushTime = 0 },
		}, -- PLACEHOLDER
		Knockback = { Push = 14, Up = 4, Ragdoll = 0, Tumble = "Blast", PushTime = 0.12 },
		Reaction = "Stagger",
	},
	-- Light + LaserGate.
	LightLaserGate = {
		DisplayName = "Light Gate",
		ShopDesc = "Raise a gate of holy light. Anyone walking through is blasted back. Every hit heals you a little.",
		Icon = "✨",
		Category = "Attack",
		Form = "Wall",
		Source = "Ground",
		Pose = "LaserGate",
		Element = "Light",
		Effect = "Heal",
		TouchEffects = {},
		TouchRange = 0,
		EffectEvery = 1,
		Solid = false,
		Gate = { Damage = 5, Every = 0.5, Depth = 1.5, Push = 30, Up = 8 }, -- PLACEHOLDER
		Advance = { Speed = 12, Time = 0.8, Shove = 1, Up = 4, Damage = 0 }, -- PLACEHOLDER (Q-W41)
		Crash = { Fall = 0.3, Reach = 8, Damage = 10, Push = 40, Up = 20, Ragdoll = 1, Tumble = "Flip" }, -- PLACEHOLDER
		Cooldown = 9, -- PLACEHOLDER (W-029)
		Damage = 0,
		WindUp = 0.4, -- PLACEHOLDER (W-037)
		Duration = 4.5, -- PLACEHOLDER
		Distance = 8,
		Width = 14,
		Height = 8,
		Thickness = 0.6,
		Reaction = "Stagger",
	},
	-- Light + TractorBeam.
	LightTractorBeam = {
		DisplayName = "Light Tether",
		ShopDesc = "A beam of light grabs your target and slowly drags them to you. Every hit heals you a little.",
		Icon = "✨",
		Category = "Attack",
		Form = "TractorBeam",
		Source = "BothHands",
		Pose = "TractorBeam",
		Element = "Light",
		Effect = "Heal",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.4, -- PLACEHOLDER (W-037)
		Damage = 3, -- PLACEHOLDER: when caught, then every DamageEvery
		Range = 50,
		Radius = 1.6,
		BeamTime = 2,
		Busy = 2,
		Tick = 0.1,
		DragSpeed = 16,
		StopAt = 6,
		DamageEvery = 0.5,
		MissTime = 0.35,
		Knockback = { Push = 10, Up = 2, Ragdoll = 0, Tumble = "Blast", PushTime = 0.1 },
		Reaction = "Yank",
	},
	-- Light + Lance.
	LightLance = {
		DisplayName = "Holy Lance",
		ShopDesc = "Dash forward behind a spear of light, blasting anyone in your path. Every hit heals you a little.",
		Icon = "✨",
		Category = "Attack",
		Form = "Dash",
		Source = "RightHand",
		Pose = "Lance",
		Element = "Light",
		Effect = "Heal",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.4, -- PLACEHOLDER (W-037)
		Damage = 14, -- PLACEHOLDER: anyone the lance or the body passes, once
		Distance = 32, -- PLACEHOLDER
		DashTime = 0.35, -- PLACEHOLDER
		HitRadius = 4,
		Lance = { Reach = 13, Width = 2.2 }, -- PLACEHOLDER
		Knockback = { Push = 55, Up = 25, Ragdoll = 1.25, Tumble = "Roll", PushTime = 0 },
		Reaction = "Stagger",
	},
	-- Light + GiantDrop.
	LightGiantDrop = {
		DisplayName = "Falling Sun",
		ShopDesc = "One huge sun falls from the sky and bursts in a blinding blast. Every hit heals you a little.",
		Icon = "✨",
		Category = "Attack",
		Form = "GiantDrop",
		Source = "BothHands",
		Pose = "GiantDrop",
		Element = "Light",
		Effect = "Heal",
		Cooldown = 11, -- PLACEHOLDER (W-029)
		WindUp = 0.5, -- PLACEHOLDER (W-037)
		Damage = 22, -- PLACEHOLDER
		Range = 60,
		Warning = 1, -- PLACEHOLDER
		FallTime = 0.5, -- PLACEHOLDER
		Radius = 14, -- PLACEHOLDER
		EdgeForce = 0.45,
		Knockback = { Push = 60, Up = 55, Ragdoll = 1.75, Tumble = "Flip", PushTime = 0 },
		Reaction = "Stagger",
	},
	-- ===== Epic batch 12 (2026-12-13): the last 8 Light (Light done) + all 25 Shadow (Shadow done) + the Black Thunder
	-- family (Lightning + Shadow, 8). Light copies the Earth twin (Frost minus Crater for Vortex / Bulldozer); Shadow
	-- copies the finished Water family (Blind is a status like Soaked: puddles become pools of darkness); Black Thunder
	-- copies the Lightning Element spell of each move (Element BlackThunder, Effect Shock + ExtraEffects Blind).
	-- Every number PLACEHOLDER. =====
	-- Light + Vortex.
	LightVortex = {
		DisplayName = "Holy Vortex",
		ShopDesc = "Throw a swirling sun that pulls everyone in, then bursts in holy light. Every hit heals you a little.",
		Icon = "✨",
		Category = "Attack",
		Form = "Vortex",
		Source = "RightHand",
		Pose = "Vortex",
		Element = "Light",
		Effect = "Heal",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.4, -- PLACEHOLDER (W-037)
		Damage = 3, -- PLACEHOLDER: every DamageEvery s in the core
		Speed = 35,
		Range = 45,
		HitRadius = 1.5,
		Duration = 2.5, -- PLACEHOLDER
		PullRadius = 16,
		CoreRadius = 3.5,
		PullSpeed = 18,
		Swirl = 0.45,
		DamageEvery = 0.5,
		Knockback = { Push = 8, Up = 2, Ragdoll = 0, Tumble = "Blast", PushTime = 0.1 },
		Reaction = "Stagger",
	},
	-- Light + RollingOrb.
	LightRollingOrb = {
		DisplayName = "Rolling Sun",
		ShopDesc = "Roll forward inside a ball of light, knocking players aside. Every hit heals you a little.",
		Icon = "✨",
		Category = "Attack",
		Form = "Dash",
		Source = "Chest",
		Pose = "RollingOrb",
		Element = "Light",
		Effect = "Heal",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.35, -- PLACEHOLDER (W-037)
		Damage = 10, -- PLACEHOLDER
		Distance = 34,
		DashTime = 0.55,
		HitRadius = 4.5,
		EndSlam = { Radius = 10, Damage = 12, EdgeForce = 0.5, Push = 35, Up = 55, Ragdoll = 1.5, Tumble = "Flip" }, -- PLACEHOLDER
		Knockback = { Push = 60, Up = 30, Ragdoll = 1.25, Tumble = "Roll", PushTime = 0 },
		Reaction = "Stagger",
	},
	-- Light + Cage.
	LightCage = {
		DisplayName = "Light Cage",
		ShopDesc = "Walls of light crash down from the sky around your target and trap them. Every hit heals you a little.",
		Icon = "✨",
		Category = "Attack",
		Form = "Cage",
		Source = "RightHand",
		Pose = "Cage",
		Element = "Light",
		Effect = "Heal",
		Cooldown = 10, -- PLACEHOLDER (W-029); counted from when the walls go away
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		Damage = 10, -- PLACEHOLDER: when the walls land
		Range = 60, -- PLACEHOLDER
		Warning = 0.8, -- PLACEHOLDER
		Height = 9, -- PLACEHOLDER
		Duration = 3, -- PLACEHOLDER
		Cage = {
			Snap = 6, -- PLACEHOLDER
			Half = 5, -- PLACEHOLDER
			Thickness = 1.2,
			Fall = 0.3, -- PLACEHOLDER
			Crash = { Fall = 0.3, Damage = 12, Push = 30, Up = 40, Ragdoll = 1.25, Tumble = "Flip" }, -- PLACEHOLDER
		},
		Knockback = { Push = 40, Up = 18, Ragdoll = 0, Tumble = "Blast", PushTime = 0.2 },
		Reaction = "Stagger",
	},
	-- Light + Pin.
	LightPin = {
		DisplayName = "Light Wall Slam",
		ShopDesc = "Hook your target and slam them into a wall of light. Every hit heals you a little.",
		Icon = "✨",
		Category = "Attack",
		Form = "Bolt",
		Source = "RightHand",
		Look = "Hook",
		Pose = "Pin",
		Element = "Light",
		Effect = "Heal",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.3, -- PLACEHOLDER (W-037)
		Damage = 4, -- PLACEHOLDER: the hook's bite
		Speed = 140,
		Range = 55, -- PLACEHOLDER
		HitRadius = 1.6,
		Pull = { StopAt = 4 },
		Pin = {
			WallAt = 6, -- PLACEHOLDER
			Width = 6, -- PLACEHOLDER
			Height = 7, -- PLACEHOLDER
			Thickness = 1.2,
			WallTime = 1.6, -- PLACEHOLDER
			Damage = 12, -- PLACEHOLDER
			Bounce = 18, -- PLACEHOLDER
			Up = 14, -- PLACEHOLDER
			Ragdoll = 1.5, -- PLACEHOLDER
		},
		Knockback = { Push = 75, Up = 4, Ragdoll = 0, Tumble = "Blast", PushTime = 0.4 },
		Reaction = "Yank",
	},
	-- Light + Bulldozer.
	LightBulldozer = {
		DisplayName = "Wall of Light",
		ShopDesc = "A wall of light rolls forward, pushing everyone in front of it. Every hit heals you a little.",
		Icon = "✨",
		Category = "Attack",
		Form = "Wall",
		Source = "Ground",
		Pose = "Bulldozer",
		Element = "Light",
		Effect = "Heal",
		TouchEffects = {},
		TouchRange = 0,
		EffectEvery = 1,
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.4, -- PLACEHOLDER (W-037)
		Damage = 0,
		Distance = 5,
		Width = 12,
		Height = 7,
		Thickness = 1.5,
		Duration = 2.2,
		Advance = { Speed = 22, Time = 1.6, Shove = 1.3, Up = 6, Damage = 10 }, -- PLACEHOLDER (Q-W41)
		Crash = { Fall = 0.35, Reach = 8, Damage = 10, Push = 50, Up = 30, Ragdoll = 1.25, Tumble = "Flip" }, -- PLACEHOLDER
	},
	-- Light + SkyLift.
	LightSkyLift = {
		DisplayName = "Heaven Lift",
		ShopDesc = "A pillar of light grabs your target and throws them high into the air. Every hit heals you a little.",
		Icon = "✨",
		Category = "Attack",
		Form = "SkyLift",
		Source = "RightHand",
		Pose = "SkyLift",
		Element = "Light",
		Effect = "Heal",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.4, -- PLACEHOLDER (W-037)
		Damage = 10, -- PLACEHOLDER: the grab
		Range = 60, -- PLACEHOLDER
		Warning = 0.7, -- PLACEHOLDER
		Radius = 5, -- PLACEHOLDER
		Lift = {
			Snap = 6, -- PLACEHOLDER
			Height = 14, -- PLACEHOLDER
			Time = 0.45, -- PLACEHOLDER
			Hold = 0.5, -- PLACEHOLDER
			Spin = 6,
			Drop = 40, -- PLACEHOLDER
		},
		Knockback = { Push = 0, Up = 0, Ragdoll = 1.5, Tumble = "Flip", PushTime = 0 },
		Reaction = "Yank",
	},
	-- Light + BomberRun.
	LightBomberRun = {
		DisplayName = "Holy Bomb Run",
		ShopDesc = "Dash forward while pillars of light strike down behind you. Every hit heals you a little.",
		Icon = "✨",
		Category = "Attack",
		Form = "Dash",
		Source = "Feet",
		Pose = "BomberRun",
		Element = "Light",
		Effect = "Heal",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.3, -- PLACEHOLDER (W-037)
		Damage = 6, -- PLACEHOLDER: per bomb
		Distance = 32,
		DashTime = 0.5,
		HitRadius = 4,
		Bombs = {
			Drops = 6,
			Every = 0.08,
			Delay = 0.05,
			Behind = 3,
			Spread = 3,
			Fall = 0.35,
			Radius = 4,
			MaxHitsEach = 2,
		}, -- PLACEHOLDER
		Knockback = { Push = 20, Up = 30, Ragdoll = 0, Tumble = "Blast", PushTime = 0.15 },
		Reaction = "Stagger",
	},
	-- Light + Grapple.
	LightGrapple = {
		DisplayName = "Light Grapple",
		ShopDesc = "Throw a hook of light, pull yourself to it and land in a burst of holy light. Every hit heals you a little.",
		Icon = "✨",
		Category = "Attack",
		Form = "Grapple",
		Source = "RightHand",
		Pose = "Grapple",
		Element = "Light",
		Effect = "Heal",
		Cooldown = 8, -- PLACEHOLDER (W-029)
		WindUp = 0.25, -- PLACEHOLDER (W-037)
		Damage = 8, -- PLACEHOLDER
		Range = 50,
		HitRadius = 3.5,
		Busy = 1,
		Grapple = {
			HookSpeed = 160,
			StopShort = 2.5,
			StandHeight = 3,
			PullSpeed = 70,
			MinPullTime = 0.15,
			MaxPullTime = 0.7,
			Carry = 0.25,
		},
		ArriveBlast = {
			Radius = 8,
			Damage = 9,
			EdgeForce = 0.5,
			Knock = { Push = 40, Up = 35, Ragdoll = 1, Tumble = "Blast", PushTime = 0 },
		}, -- PLACEHOLDER
		Knockback = { Push = 40, Up = 20, Ragdoll = 0, Tumble = "Roll", PushTime = 0.2 },
		Reaction = "Stagger",
	},
	-- Shadow + Mortar.
	ShadowMortar = {
		DisplayName = "Shadow Bomb",
		ShopDesc = "Lob a ball of darkness that bursts where it lands and leaves a pool of shadow that keeps you blind. Adds Blind.",
		Icon = "🌑",
		Category = "Attack",
		Form = "Lob",
		Source = "BothHands",
		Pose = "Mortar",
		Element = "Shadow",
		Effect = "Blind",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.5, -- PLACEHOLDER (W-037)
		Damage = 16, -- PLACEHOLDER
		Range = 70, -- PLACEHOLDER
		FlightTime = 0.95, -- PLACEHOLDER
		Apex = 15, -- PLACEHOLDER
		HitRadius = 1.3,
		Radius = 10, -- PLACEHOLDER
		EdgeForce = 0.45,
		Crater = { Radius = 7, Duration = 3.5, TickEvery = 0.5, TickEffect = "Blind" }, -- PLACEHOLDER
		Knockback = { Push = 45, Up = 55, Ragdoll = 1.5, Tumble = "Flip", PushTime = 0 },
		Reaction = "Stagger",
	},
	-- Shadow + ClusterBomb.
	ShadowClusterBomb = {
		DisplayName = "Void Bomb",
		ShopDesc = "Throw a ball of darkness that bursts into shadow shots flying outward. Adds Blind.",
		Icon = "🌑",
		Category = "Attack",
		Form = "Bolt",
		Source = "RightHand",
		Pose = "ClusterBomb",
		Element = "Shadow",
		Effect = "Blind",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		Damage = 11, -- PLACEHOLDER: the big blast (centre)
		Speed = 55,
		Range = 90,
		HitRadius = 2.2,
		Explode = { Radius = 8, EdgeForce = 0.5 }, -- PLACEHOLDER
		Cluster = {
			Count = 10,
			Speed = 75,
			Range = 24,
			HitRadius = 0.9,
			Rise = 0.12,
			Damage = 4,
			MaxHitsEach = 2,
			Knock = { Push = 16, Up = 8, Ragdoll = 0, Tumble = "Blast", PushTime = 0.1 },
		}, -- PLACEHOLDER
		Knockback = { Push = 45, Up = 35, Ragdoll = 1.25, Tumble = "Blast", PushTime = 0 },
		Reaction = "Stagger",
	},
	-- Shadow + Turret.
	ShadowTurret = {
		DisplayName = "Shadow Tower",
		ShopDesc = "Build a dark tower that shoots balls of shadow at nearby players. Adds Blind.",
		Icon = "🌑",
		Category = "Attack",
		Form = "Turret",
		Source = "Ground",
		Pose = "Turret",
		Element = "Shadow",
		Effect = "Blind",
		Cooldown = 9, -- PLACEHOLDER (W-029); counted from when the tower goes away
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		Damage = 4, -- PLACEHOLDER: per icicle
		Distance = 6,
		Duration = 5.5, -- PLACEHOLDER
		Turret = { Height = 3.9, Range = 38, Every = 0.55, FirstShot = 0.5, Speed = 110, HitRadius = 1.0, Lead = 0.6 }, -- PLACEHOLDER
		Collapse = {
			Radius = 9,
			Damage = 8,
			Knock = { Push = 34, Up = 22, Ragdoll = 1, Tumble = "Flip", PushTime = 0 },
		}, -- PLACEHOLDER
		Knockback = { Push = 12, Up = 4, Ragdoll = 0, Tumble = "Blast", PushTime = 0.1 },
		Reaction = "Stagger",
	},
	-- Shadow + Volley.
	ShadowVolley = {
		DisplayName = "Shadow Shower",
		ShopDesc = "Throw a fan of shadow balls that arc down and burst on the spot you aim at. Adds Blind.",
		Icon = "🌑",
		Category = "Attack",
		Form = "Lob",
		Source = "RightHand",
		Pose = "Volley",
		Element = "Shadow",
		Effect = "Blind",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		Damage = 6, -- PLACEHOLDER: per icicle
		Range = 75,
		FlightTime = 0.8, -- PLACEHOLDER
		Apex = 13, -- PLACEHOLDER
		HitRadius = 0.8,
		Radius = 4.5, -- PLACEHOLDER
		EdgeForce = 0.6,
		MaxHitsEach = 2,
		Volley = { Count = 8, Stagger = 0.06, Width = 13, Depth = 3 }, -- PLACEHOLDER
		Knockback = { Push = 14, Up = 10, Ragdoll = 0, Tumble = "Blast", PushTime = 0.12 },
		Reaction = "Stagger",
	},
	-- Shadow + Harpoon.
	ShadowHarpoon = {
		DisplayName = "Shadow Harpoon",
		ShopDesc = "Throw a long harpoon of darkness that drags your target to you. Adds Blind.",
		Icon = "🌑",
		Category = "Attack",
		Form = "Bolt",
		Source = "RightHand",
		Pose = "Harpoon",
		Element = "Shadow",
		Effect = "Blind",
		Cooldown = 10, -- PLACEHOLDER (W-029)
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		Damage = 10, -- PLACEHOLDER (Harpoon 8)
		Speed = 180,
		Range = 120, -- "long-range" (Harpoon 120). PLACEHOLDER
		HitRadius = 1.4,
		Pull = { StopAt = 5 }, -- pulled until this many studs in front of the caster
		Knockback = { Push = 100, Up = 6, Ragdoll = 0, Tumble = "Blast", PushTime = 0.7 }, -- pull speed; stays standing
		Reaction = "Yank",
	},
	-- Shadow + Comet.
	ShadowComet = {
		DisplayName = "Void Dash",
		ShopDesc = "Fly forward as a streak of darkness and burst at the end, leaving a trail of shadow that blinds. Adds Blind.",
		Icon = "🌑",
		Category = "Attack",
		Form = "Dash",
		Source = "Feet",
		Pose = "Comet",
		Element = "Shadow",
		Effect = "Blind",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.35, -- PLACEHOLDER (W-037)
		Damage = 14, -- PLACEHOLDER: the blast
		Distance = 34, -- PLACEHOLDER
		DashTime = 0.38, -- PLACEHOLDER
		HitRadius = 4,
		Comet = { Radius = 10, EdgeForce = 0.45 }, -- PLACEHOLDER
		Trail = { Kind = "Shadow", Effect = "Blind", Time = 3.5, Width = 5, Every = 1 }, -- PLACEHOLDER
		Knockback = { Push = 55, Up = 50, Ragdoll = 1.5, Tumble = "Flip", PushTime = 0 },
		Reaction = "Stagger",
	},
	-- Shadow + Fissure.
	ShadowFissure = {
		DisplayName = "Shadow Crack",
		ShopDesc = "A crack races along the ground, then darkness erupts all along it and leaves pools of shadow. Adds Blind.",
		Icon = "🌑",
		Category = "Attack",
		Form = "Fissure",
		Source = "Ground",
		Pose = "Fissure",
		Element = "Shadow",
		Effect = "Blind",
		Cooldown = 8, -- PLACEHOLDER (W-029)
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		Damage = 15, -- PLACEHOLDER
		Length = 42,
		Speed = 70,
		BurstDelay = 0.15,
		Width = 5,
		Crater = { Radius = 3, Duration = 3.5, TickEvery = 0.5, TickEffect = "Blind" }, -- PLACEHOLDER
		Knockback = { Push = 22, Up = 70, Ragdoll = 1.5, Tumble = "Flip", PushTime = 0 },
		Reaction = "Stagger",
	},
	-- Shadow + BounceBomb.
	ShadowBounceBomb = {
		DisplayName = "Bouncing Void Ball",
		ShopDesc = "Bowl a ball of darkness that bounces along, bursting on every bounce and growing bigger. Adds Blind.",
		Icon = "🌑",
		Category = "Attack",
		Form = "BounceBomb",
		Source = "RightHand",
		Pose = "BounceBomb",
		Element = "Shadow",
		Effect = "Blind",
		Cooldown = 8, -- PLACEHOLDER (W-029)
		WindUp = 0.4, -- PLACEHOLDER (W-037)
		Damage = 8, -- PLACEHOLDER: per bounce
		Bounces = 3,
		FirstHop = 12,
		HopLength = 13,
		HopHeight = 6,
		HopTime = 0.42,
		Radius = 6, -- PLACEHOLDER: the first bounce
		Grow = 0.3, -- PLACEHOLDER
		EdgeForce = 0.5,
		MaxHitsEach = 2,
		Knockback = { Push = 35, Up = 45, Ragdoll = 1.25, Tumble = "Flip", PushTime = 0 },
		Reaction = "Stagger",
	},
	-- Shadow + Fortress.
	ShadowFortress = {
		DisplayName = "Shadow Fortress",
		ShopDesc = "Walls of darkness rise in a ring around you, then burst outward in a spray of shadow shots. Adds Blind.",
		Icon = "🌑",
		Category = "Attack",
		Form = "Fortress",
		Source = "Ground",
		Pose = "Fortress",
		Element = "Shadow",
		Effect = "Blind",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		Damage = 0,
		Count = 6,
		StartRadius = 4,
		Radius = 10,
		Height = 8,
		Thickness = 1.2,
		Duration = 4, -- PLACEHOLDER
		Advance = { Time = 0.35, Push = 45, Up = 10, Damage = 8 }, -- PLACEHOLDER
		Crash = { Fall = 0.35, Reach = 8, Damage = 10, Push = 45, Up = 25, Ragdoll = 1, Tumble = "Flip" }, -- PLACEHOLDER
		Cluster = {
			Count = 12,
			Speed = 80,
			Range = 26,
			HitRadius = 0.9,
			Rise = 0.05,
			Damage = 4,
			MaxHitsEach = 2,
			Knock = { Push = 16, Up = 8, Ragdoll = 0, Tumble = "Blast", PushTime = 0.1 },
		}, -- PLACEHOLDER
	},
	-- Shadow + LeapSlam.
	ShadowLeapSlam = {
		DisplayName = "Void Leap",
		ShopDesc = "Jump high and crash down in a burst of darkness that sends eruptions of shadow racing ahead. Adds Blind.",
		Icon = "🌑",
		Category = "Attack",
		Form = "LeapSlam",
		Source = "Ground",
		Pose = "LeapSlam",
		Element = "Shadow",
		Effect = "Blind",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.4, -- PLACEHOLDER (W-037)
		Damage = 16, -- PLACEHOLDER
		Range = 45, -- PLACEHOLDER
		LeapTime = 0.8, -- PLACEHOLDER
		LeapHeight = 17, -- PLACEHOLDER
		Busy = 0.8, -- = LeapTime
		Radius = 12, -- PLACEHOLDER
		EdgeForce = 0.5,
		Spikes = {
			Start = 5,
			Spacing = 4.5,
			Count = 6,
			Delay = 0.15,
			Gap = 0.07,
			Reach = 3,
			Damage = 6,
			Knock = { Push = 8, Up = 28, Ragdoll = 1, Tumble = "Flip", PushTime = 0 },
		}, -- PLACEHOLDER
		Knockback = { Push = 50, Up = 65, Ragdoll = 1.75, Tumble = "Flip", PushTime = 0 },
		Reaction = "Stagger",
	},
	-- Shadow + Crush.
	ShadowCrush = {
		DisplayName = "Void Crush",
		ShopDesc = "Pull everyone nearby in, then slam the ground in a burst of darkness that leaves a pool of shadow. Adds Blind.",
		Icon = "🌑",
		Category = "Attack",
		Form = "Crush",
		Source = "BothHands",
		Pose = "Crush",
		Element = "Shadow",
		Effect = "Blind",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.4, -- PLACEHOLDER (W-037)
		Damage = 15, -- PLACEHOLDER
		Pull = { Radius = 20, Time = 0.45, StopAt = 3.5, Up = 6 },
		Busy = 0.45,
		Radius = 9,
		EdgeForce = 0.6,
		Crater = { Radius = 7, Duration = 3.5, TickEvery = 0.5, TickEffect = "Blind" }, -- PLACEHOLDER
		Knockback = { Push = 35, Up = 70, Ragdoll = 1.5, Tumble = "Flip", PushTime = 0 },
		Reaction = "Stagger",
	},
	-- Shadow + Ram.
	ShadowRam = {
		DisplayName = "Shadow Charge",
		ShopDesc = "Charge forward and slam at the end, while darkness erupts along the path behind you. Adds Blind.",
		Icon = "🌑",
		Category = "Attack",
		Form = "Dash",
		Source = "Feet",
		Pose = "Ram",
		Element = "Shadow",
		Effect = "Blind",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.3, -- PLACEHOLDER (W-037)
		Damage = 6, -- PLACEHOLDER
		Distance = 30,
		DashTime = 0.4,
		HitRadius = 4,
		Knockback = { Push = 45, Up = 14, Ragdoll = 0, Tumble = "Roll", PushTime = 0.2 },
		EndSlam = { Radius = 10, Damage = 14, EdgeForce = 0.5, Push = 50, Up = 60, Ragdoll = 1.5, Tumble = "Flip" }, -- PLACEHOLDER
		Spikes = {
			Spacing = 4.5,
			Count = 6,
			StopShort = 6,
			Delay = 0.1,
			Gap = 0.05,
			Reach = 3,
			Damage = 6,
			Knock = { Push = 6, Up = 28, Ragdoll = 1, Tumble = "Flip", PushTime = 0 },
		}, -- PLACEHOLDER
		Reaction = "Stagger",
	},
	-- Shadow + LaserOrb.
	ShadowLaserOrb = {
		DisplayName = "Spinning Void Orb",
		ShopDesc = "Throw a floating ball of darkness that fires beams of shadow around it, then bursts. Adds Blind.",
		Icon = "🌑",
		Category = "Attack",
		Form = "LaserOrb",
		Source = "RightHand",
		Pose = "LaserOrb",
		Element = "Shadow",
		Effect = "Blind",
		Cooldown = 9, -- PLACEHOLDER (W-029); counted from when the orb goes away
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		Damage = 4, -- PLACEHOLDER: per beam
		Speed = 40,
		Range = 40,
		Hover = 3,
		Duration = 4, -- PLACEHOLDER
		Every = 0.5, -- PLACEHOLDER
		Beams = 3, -- PLACEHOLDER
		Turn = 40,
		BeamLength = 17, -- PLACEHOLDER
		BeamRadius = 1.5,
		EndBlast = {
			Radius = 9,
			Damage = 10,
			EdgeForce = 0.5,
			Knock = { Push = 45, Up = 35, Ragdoll = 1.25, Tumble = "Blast", PushTime = 0 },
		}, -- PLACEHOLDER
		Knockback = { Push = 14, Up = 4, Ragdoll = 0, Tumble = "Blast", PushTime = 0.12 },
		Reaction = "Stagger",
	},
	-- Shadow + LaserGate.
	ShadowLaserGate = {
		DisplayName = "Shadow Gate",
		ShopDesc = "Raise a gate of darkness. Anyone walking through is blinded and pushed back. Adds Blind.",
		Icon = "🌑",
		Category = "Attack",
		Form = "Wall",
		Source = "Ground",
		Pose = "LaserGate",
		Element = "Shadow",
		Effect = "Blind",
		TouchRange = 2,
		EffectEvery = 1,
		Solid = false,
		Gate = { Damage = 5, Every = 0.5, Depth = 1.5, Push = 30, Up = 8 }, -- PLACEHOLDER
		Advance = { Speed = 12, Time = 0.8, Shove = 1, Up = 4, Damage = 0 }, -- PLACEHOLDER (Q-W41)
		Crash = { Fall = 0.3, Reach = 8, Damage = 10, Push = 40, Up = 20, Ragdoll = 1, Tumble = "Flip" }, -- PLACEHOLDER
		Cooldown = 9, -- PLACEHOLDER (W-029)
		Damage = 0,
		WindUp = 0.4, -- PLACEHOLDER (W-037)
		Duration = 4.5, -- PLACEHOLDER
		Distance = 8,
		Width = 14,
		Height = 8,
		Thickness = 0.6,
		Reaction = "Stagger",
	},
	-- Shadow + SkyBeam.
	ShadowSkyBeam = {
		DisplayName = "Void Beam Strike",
		ShopDesc = "Call down a beam of darkness from the sky and steer it. It leaves pools of shadow that keep you blind. Adds Blind.",
		Icon = "🌑",
		Category = "Attack",
		Form = "SkyBeam",
		Source = "RightHand",
		Pose = "SkyBeam",
		Element = "Shadow",
		Effect = "Blind",
		Cooldown = 10, -- PLACEHOLDER (W-029)
		WindUp = 0.5, -- PLACEHOLDER (W-037)
		Damage = 4, -- PLACEHOLDER: per tick
		Range = 60,
		Warning = 0.6, -- PLACEHOLDER
		BeamTime = 2.5, -- PLACEHOLDER
		Tick = 0.3,
		Radius = 4.5, -- PLACEHOLDER
		SteerSpeed = 14,
		Busy = 3.1, -- = Warning + BeamTime
		Crater = { Radius = 3.5, Duration = 3, TickEvery = 0.5, TickEffect = "Blind" }, -- PLACEHOLDER
		Knockback = { Push = 10, Up = 4, Ragdoll = 0, Tumble = "Blast", PushTime = 0.1 },
		Reaction = "Stagger",
	},
	-- Shadow + TractorBeam.
	ShadowTractorBeam = {
		DisplayName = "Shadow Tether",
		ShopDesc = "A beam of darkness grabs your target and slowly drags them to you. Adds Blind.",
		Icon = "🌑",
		Category = "Attack",
		Form = "TractorBeam",
		Source = "BothHands",
		Pose = "TractorBeam",
		Element = "Shadow",
		Effect = "Blind",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.4, -- PLACEHOLDER (W-037)
		Damage = 3, -- PLACEHOLDER: when caught, then every DamageEvery
		Range = 50,
		Radius = 1.6,
		BeamTime = 2,
		Busy = 2,
		Tick = 0.1,
		DragSpeed = 16,
		StopAt = 6,
		DamageEvery = 0.5,
		MissTime = 0.35,
		Knockback = { Push = 10, Up = 2, Ragdoll = 0, Tumble = "Blast", PushTime = 0.1 },
		Reaction = "Yank",
	},
	-- Shadow + Lance.
	ShadowLance = {
		DisplayName = "Shadow Lance",
		ShopDesc = "Dash forward behind a spear of darkness, leaving a trail of shadow that blinds. Adds Blind.",
		Icon = "🌑",
		Category = "Attack",
		Form = "Dash",
		Source = "RightHand",
		Pose = "Lance",
		Element = "Shadow",
		Effect = "Blind",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.4, -- PLACEHOLDER (W-037)
		Damage = 14, -- PLACEHOLDER
		Distance = 32, -- PLACEHOLDER
		DashTime = 0.35, -- PLACEHOLDER
		HitRadius = 4,
		Lance = { Reach = 13, Width = 2.2 }, -- PLACEHOLDER
		Trail = { Kind = "Shadow", Effect = "Blind", Time = 3, Width = 4, Every = 1 }, -- PLACEHOLDER
		Knockback = { Push = 55, Up = 25, Ragdoll = 1.25, Tumble = "Roll", PushTime = 0 },
		Reaction = "Stagger",
	},
	-- Shadow + Dome.
	ShadowDome = {
		DisplayName = "Shadow Dome",
		ShopDesc = "A dome of darkness forms around you and stops spells for a moment. The ground inside blinds anyone on it. Adds Blind.",
		Icon = "🌑",
		Category = "Attack",
		Form = "Dome",
		Source = "Chest",
		Pose = "Dome",
		Element = "Shadow",
		Effect = "Blind",
		Cooldown = 10, -- PLACEHOLDER (W-029)
		WindUp = 0.3, -- PLACEHOLDER (W-037)
		Damage = 0,
		Radius = 7,
		Duration = 2.5, -- PLACEHOLDER
		Crater = { Radius = 9, Duration = 2.5, TickEvery = 0.5, TickEffect = "Blind" }, -- PLACEHOLDER
	},
	-- Shadow + GiantDrop.
	ShadowGiantDrop = {
		DisplayName = "Falling Void",
		ShopDesc = "One huge ball of darkness falls from the sky and bursts, leaving a pool of shadow. Adds Blind.",
		Icon = "🌑",
		Category = "Attack",
		Form = "GiantDrop",
		Source = "BothHands",
		Pose = "GiantDrop",
		Element = "Shadow",
		Effect = "Blind",
		Cooldown = 11, -- PLACEHOLDER (W-029)
		WindUp = 0.5, -- PLACEHOLDER (W-037)
		Damage = 22, -- PLACEHOLDER
		Range = 60,
		Warning = 1, -- PLACEHOLDER
		FallTime = 0.5, -- PLACEHOLDER
		Radius = 14, -- PLACEHOLDER
		EdgeForce = 0.45,
		Crater = { Radius = 9, Duration = 4, TickEvery = 0.5, TickEffect = "Blind" }, -- PLACEHOLDER
		Knockback = { Push = 60, Up = 55, Ragdoll = 1.75, Tumble = "Flip", PushTime = 0 },
		Reaction = "Stagger",
	},
	-- Shadow + RollingOrb.
	ShadowRollingOrb = {
		DisplayName = "Rolling Void",
		ShopDesc = "Roll forward inside a ball of darkness, knocking players aside and leaving a trail of shadow. Adds Blind.",
		Icon = "🌑",
		Category = "Attack",
		Form = "Dash",
		Source = "Chest",
		Pose = "RollingOrb",
		Element = "Shadow",
		Effect = "Blind",
		Cooldown = 8, -- PLACEHOLDER (W-029)
		WindUp = 0.35, -- PLACEHOLDER (W-037)
		Damage = 12, -- PLACEHOLDER
		Distance = 34,
		DashTime = 0.55,
		HitRadius = 4.5,
		Trail = { Kind = "Shadow", Effect = "Blind", Time = 3.5, Width = 5, Every = 1 }, -- PLACEHOLDER
		Knockback = { Push = 65, Up = 35, Ragdoll = 1.25, Tumble = "Roll", PushTime = 0 },
		Reaction = "Stagger",
	},
	-- Shadow + Cage.
	ShadowCage = {
		DisplayName = "Shadow Cage",
		ShopDesc = "Walls of darkness crash down from the sky around your target and trap them. Anyone inside stays blind. Adds Blind.",
		Icon = "🌑",
		Category = "Attack",
		Form = "Cage",
		Source = "RightHand",
		Pose = "Cage",
		Element = "Shadow",
		Effect = "Blind",
		Cooldown = 10, -- PLACEHOLDER (W-029); counted from when the walls go away
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		Damage = 10, -- PLACEHOLDER: when the walls land
		Range = 60, -- PLACEHOLDER
		Warning = 0.8, -- PLACEHOLDER
		Height = 9, -- PLACEHOLDER
		Duration = 3, -- PLACEHOLDER
		Cage = {
			Snap = 6, -- PLACEHOLDER
			Half = 5, -- PLACEHOLDER
			Thickness = 1.2,
			Fall = 0.3, -- PLACEHOLDER
			Chill = { Every = 1 }, -- Blind given again every second inside. PLACEHOLDER
			Crash = { Fall = 0.3, Damage = 12, Push = 30, Up = 40, Ragdoll = 1.25, Tumble = "Flip" }, -- PLACEHOLDER
		},
		Knockback = { Push = 40, Up = 18, Ragdoll = 0, Tumble = "Blast", PushTime = 0.2 },
		Reaction = "Stagger",
	},
	-- Shadow + Pin.
	ShadowPin = {
		DisplayName = "Shadow Wall Slam",
		ShopDesc = "Hook your target and slam them into a wall of darkness that leaves a pool of shadow. Adds Blind.",
		Icon = "🌑",
		Category = "Attack",
		Form = "Bolt",
		Source = "RightHand",
		Look = "Hook",
		Pose = "Pin",
		Element = "Shadow",
		Effect = "Blind",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.3, -- PLACEHOLDER (W-037)
		Damage = 4, -- PLACEHOLDER: the hook's bite
		Speed = 140,
		Range = 55, -- PLACEHOLDER
		HitRadius = 1.6,
		Pull = { StopAt = 4 },
		Pin = {
			WallAt = 6, -- PLACEHOLDER
			Width = 6, -- PLACEHOLDER
			Height = 7, -- PLACEHOLDER
			Thickness = 1.2,
			WallTime = 1.6, -- PLACEHOLDER
			Damage = 12, -- PLACEHOLDER
			Bounce = 18, -- PLACEHOLDER
			Up = 14, -- PLACEHOLDER
			Ragdoll = 1.5, -- PLACEHOLDER
		},
		Crater = { Radius = 5, Duration = 3.5, TickEvery = 0.5, TickEffect = "Blind" }, -- PLACEHOLDER
		Knockback = { Push = 75, Up = 4, Ragdoll = 0, Tumble = "Blast", PushTime = 0.4 },
		Reaction = "Yank",
	},
	-- Shadow + Bulldozer.
	ShadowBulldozer = {
		DisplayName = "Wave of Darkness",
		ShopDesc = "A huge wave of darkness rolls forward, pushing everyone in front of it. Adds Blind.",
		Icon = "🌑",
		Category = "Attack",
		Form = "Wall",
		Source = "Ground",
		Pose = "Bulldozer",
		Element = "Shadow",
		Effect = "Blind",
		TouchRange = 2,
		EffectEvery = 1,
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.4, -- PLACEHOLDER (W-037)
		Damage = 0,
		Distance = 5,
		Width = 12,
		Height = 7,
		Thickness = 1.5,
		Duration = 2.2,
		Advance = { Speed = 22, Time = 1.6, Shove = 1.3, Up = 6, Damage = 10 }, -- PLACEHOLDER (Q-W41)
		Crash = { Fall = 0.35, Reach = 8, Damage = 10, Push = 50, Up = 30, Ragdoll = 1.25, Tumble = "Flip" }, -- PLACEHOLDER
	},
	-- Shadow + SkyLift.
	ShadowSkyLift = {
		DisplayName = "Shadow Lift",
		ShopDesc = "Darkness erupts under your target and throws them high into the air, leaving a pool of shadow. Adds Blind.",
		Icon = "🌑",
		Category = "Attack",
		Form = "SkyLift",
		Source = "RightHand",
		Pose = "SkyLift",
		Element = "Shadow",
		Effect = "Blind",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.4, -- PLACEHOLDER (W-037)
		Damage = 10, -- PLACEHOLDER: the grab
		Range = 60, -- PLACEHOLDER
		Warning = 0.7, -- PLACEHOLDER
		Radius = 5, -- PLACEHOLDER
		Lift = {
			Snap = 6, -- PLACEHOLDER
			Height = 14, -- PLACEHOLDER
			Time = 0.45, -- PLACEHOLDER
			Hold = 0.5, -- PLACEHOLDER
			Spin = 6,
			Drop = 40, -- PLACEHOLDER
		},
		Crater = { Radius = 5, Duration = 3.5, TickEvery = 0.5, TickEffect = "Blind" }, -- PLACEHOLDER
		Knockback = { Push = 0, Up = 0, Ragdoll = 1.5, Tumble = "Flip", PushTime = 0 },
		Reaction = "Yank",
	},
	-- Shadow + BomberRun.
	ShadowBomberRun = {
		DisplayName = "Shadow Bomb Run",
		ShopDesc = "Dash forward while shadow bombs fall behind you and leave pools of darkness. Adds Blind.",
		Icon = "🌑",
		Category = "Attack",
		Form = "Dash",
		Source = "Feet",
		Pose = "BomberRun",
		Element = "Shadow",
		Effect = "Blind",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.3, -- PLACEHOLDER (W-037)
		Damage = 6, -- PLACEHOLDER: per bomb
		Distance = 32,
		DashTime = 0.5,
		HitRadius = 4,
		Bombs = {
			Drops = 6,
			Every = 0.08,
			Delay = 0.05,
			Behind = 3,
			Spread = 3,
			Fall = 0.35,
			Radius = 4,
			MaxHitsEach = 2,
		}, -- PLACEHOLDER
		Crater = { Radius = 3, Duration = 2.5, TickEvery = 0.5, TickEffect = "Blind" }, -- PLACEHOLDER
		Knockback = { Push = 20, Up = 30, Ragdoll = 0, Tumble = "Blast", PushTime = 0.15 },
		Reaction = "Stagger",
	},
	-- Black Thunder + Bolt (copied from Thunderbolt).
	BlackThunderBolt = {
		DisplayName = "Black Thunder Bolt",
		ShopDesc = "Fire a fast bolt of black lightning. Adds Shock and Blind.",
		Icon = "🌩️",
		Category = "Attack",
		Form = "Bolt",
		Source = "RightHand",
		Element = "BlackThunder",
		Effect = "Shock",
		ExtraEffects = { "Blind" },
		Cooldown = 6, -- PLACEHOLDER (W-029)
		Damage = 10, -- + Shock. PLACEHOLDER
		WindUp = 0.3, -- PLACEHOLDER (W-037)
		Speed = 190, -- the fastest bolt: lightning
		Range = 170,
		HitRadius = 2,
		Knockback = { Push = 35, Up = 12, Ragdoll = 0, Tumble = "Blast", PushTime = 0.15 }, -- a jolt, stays standing
		Reaction = "Shock",
	},
	-- Black Thunder + Slam (copied from ThunderSlam).
	BlackThunderSlam = {
		DisplayName = "Black Thunder Slam",
		ShopDesc = "Slam the ground and call down black lightning all around you. Adds Shock and Blind.",
		Icon = "🌩️",
		Category = "Attack",
		Form = "Slam",
		Source = "RightFist",
		Element = "BlackThunder",
		Effect = "Shock",
		ExtraEffects = { "Blind" },
		Cooldown = 10, -- PLACEHOLDER (W-029)
		Damage = 11, -- + Shock. PLACEHOLDER
		WindUp = 0.5, -- PLACEHOLDER (W-037)
		HopSpeed = 38,
		Radius = 17,
		Knockback = { Push = 45, Up = 35, Ragdoll = 1, Tumble = "Blast", PushTime = 0 },
		Reaction = "Shock",
		EdgeForce = 0.5,
	},
	-- Black Thunder + Beam (copied from LightningBeam).
	BlackThunderBeam = {
		DisplayName = "Black Thunder Beam",
		ShopDesc = "Fire a beam of black lightning, held for a moment. Adds Shock and Blind.",
		Icon = "🌩️",
		Category = "Attack",
		Form = "Beam",
		Source = "RightHand",
		Pose = "Beam",
		Element = "BlackThunder",
		Effect = "Shock",
		ExtraEffects = { "Blind" },
		Cooldown = 9, -- PLACEHOLDER (W-029)
		Damage = 3, -- per tick, + Shock (once per Shock.Immune). PLACEHOLDER
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		BeamTime = 1.5,
		Ticks = 6,
		Range = 60,
		Radius = 1.4,
		Knockback = { Push = 14, Up = 2, Ragdoll = 0, Tumble = "Blast", PushTime = 0.1 },
		Reaction = "Shock",
	},
	-- Black Thunder + Orb (copied from BallLightning).
	BlackThunderOrb = {
		DisplayName = "Black Thunder Orb",
		ShopDesc = "Throw a slow, big ball of black lightning that explodes where it hits. Adds Shock and Blind.",
		Icon = "🌩️",
		Category = "Attack",
		Form = "Bolt",
		Source = "RightHand",
		Look = "Orb",
		Pose = "Orb",
		Element = "BlackThunder",
		Effect = "Shock",
		ExtraEffects = { "Blind" },
		Cooldown = 9, -- PLACEHOLDER (W-029)
		Damage = 12, -- at the centre of the blast, + Shock. PLACEHOLDER
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		Speed = 32, -- slow, so it has time to zap people on the way
		Range = 100,
		HitRadius = 2.6,
		Explode = { Radius = 10, EdgeForce = 0.45 },
		Knockback = { Push = 50, Up = 30, Ragdoll = 1.25, Tumble = "Blast", PushTime = 0 },
		Reaction = "Shock",
		-- Combo Spells twist: "zaps players it passes near": a bolt leaps to the nearest body within Reach every
		-- Every s (each body at most every Again s), for Damage + Shock. PLACEHOLDER
		Zap = {
			Every = 0.35,
			Reach = 12,
			Again = 0.9,
			Damage = 4,
			Knock = { Push = 12, Up = 6, Ragdoll = 0, Tumble = "Blast", PushTime = 0.1 },
		},
	},
	-- Black Thunder + Wall (copied from ElectricFence).
	BlackThunderWall = {
		DisplayName = "Black Thunder Wall",
		ShopDesc = "Raise a wall of black lightning that stops spells and players. Adds Shock and Blind.",
		Icon = "🌩️",
		Category = "Attack",
		Form = "Wall",
		Source = "Ground",
		Advance = { Speed = 16, Time = 1.2, Shove = 1.5, Up = 6, Damage = 6 }, -- W-039/W-040, like every wall. PLACEHOLDER (Q-W41)
		Crash = { Fall = 0.35, Reach = 9, Damage = 10, Push = 45, Up = 25, Ragdoll = 1, Tumble = "Flip" }, -- W-040: falls forward at the end. PLACEHOLDER
		Pose = "Wall",
		Element = "BlackThunder",
		Effect = "Shock",
		ExtraEffects = { "Blind" },
		Cooldown = 9, -- PLACEHOLDER (W-029)
		Damage = 0,
		WindUp = 0.3, -- PLACEHOLDER (W-037)
		Duration = 4,
		Distance = 7,
		Width = 14,
		Height = 9,
		Thickness = 1,
		TouchRange = 2,
		EffectEvery = 1,
	},
	-- Black Thunder + Rain (copied from LightningStrikes).
	BlackThunderRain = {
		DisplayName = "Black Thunder Rain",
		ShopDesc = "Black lightning strikes the spot you aim at after a warning. Adds Shock and Blind.",
		Icon = "🌩️",
		Category = "Attack",
		Form = "Rain",
		Source = "RightHand", -- the open hand raised to the storm, then chopped down (CastPose "LightningStrikes")
		Element = "BlackThunder",
		Effect = "Shock",
		ExtraEffects = { "Blind" },
		Cooldown = 10, -- PLACEHOLDER (W-029)
		Damage = 7, -- per strike, + Shock. PLACEHOLDER
		WindUp = 0.5, -- PLACEHOLDER (W-037)
		Range = 75,
		Warning = 0.8,
		Radius = 9,
		Drops = 5, -- strikes
		DropGap = 0.18,
		FallTime = 0.05, -- lightning: near instant
		DropRadius = 3.5,
		MaxHitsEach = 2,
		Knockback = { Push = 20, Up = 10, Ragdoll = 0, Tumble = "Blast", PushTime = 0.12 },
		Reaction = "Shock",
	},
	-- Black Thunder + Hook (copied from ShockWhip).
	BlackThunderHook = {
		DisplayName = "Black Thunder Hook",
		ShopDesc = "A whip of black lightning grabs your target and pulls them to you. Adds Shock and Blind.",
		Icon = "🌩️",
		Category = "Attack",
		Form = "Bolt",
		Source = "RightHand",
		Look = "Hook",
		Pose = "Hook",
		Element = "BlackThunder",
		Effect = "Shock",
		ExtraEffects = { "Blind" },
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.25, -- PLACEHOLDER (W-037)
		Damage = 6, -- PLACEHOLDER
		Speed = 160,
		Range = 60,
		HitRadius = 1.6,
		Pull = { StopAt = 5 },
		Knockback = { Push = 75, Up = 4, Ragdoll = 0, Tumble = "Blast", PushTime = 0.4 },
		Reaction = "Shock",
	},
	-- Black Thunder + Dash (copied from LightningDash).
	BlackThunderDash = {
		DisplayName = "Black Thunder Dash",
		ShopDesc = "Zip forward as black lightning, hitting anyone in your path. Adds Shock and Blind.",
		Icon = "🌩️",
		Category = "Attack",
		Form = "Dash",
		Source = "Feet",
		Pose = "Dash",
		Element = "BlackThunder",
		Effect = "Shock",
		ExtraEffects = { "Blind" },
		Cooldown = 7, -- PLACEHOLDER (W-029)
		Damage = 10, -- + Shock. PLACEHOLDER
		WindUp = 0.15, -- PLACEHOLDER (W-037)
		Distance = 30, -- a little further and faster than the other dashes: a lightning zip
		DashTime = 0.18,
		HitRadius = 4,
		Knockback = { Push = 40, Up = 18, Ragdoll = 0, Tumble = "Blast", PushTime = 0.15 },
		Reaction = "Shock",
	},
	-- ===== Epic batch 13 (2026-12-13): five two-Element mix families: Laser (Lightning + Light), Sandstorm (Earth +
	-- Wind), Hurricane (Water + Wind), Smoke (Shadow + Wind), Aurora (Light + Wind). Each spell copies the Element spell
	-- of its move (Laser: Light; Hurricane: Water; the rest: Wind) and takes the family's effect from its Rare. Every
	-- number PLACEHOLDER. =====
	-- Laser + Bolt (copied from LightArrow).
	LaserBolt = {
		DisplayName = "Laser Bolt",
		ShopDesc = "Fire a fast bolt of red laser light. Hits extra hard.",
		Icon = "🔆",
		Category = "Attack",
		Form = "Bolt",
		Source = "RightHand", -- loosed off the open right palm from a bow of light (CastPose "LightArrow")
		Element = "Laser",
		Cooldown = 6, -- PLACEHOLDER (W-029)
		Damage = 10, -- Laser: "extra damage" (Rare Laser: high damage, no effect); how much more is not decided. PLACEHOLDER
		WindUp = 0.35, -- PLACEHOLDER (W-037)
		Speed = 185, -- an arrow: one of the fastest bolts. PLACEHOLDER
		Range = 180,
		HitRadius = 1.8,
		Knockback = { Push = 35, Up = 10, Ragdoll = 0, Tumble = "Blast", PushTime = 0.15 }, -- a jolt, stays standing
		Reaction = "Stagger",
	},
	-- Laser + Slam (copied from RadiantSlam).
	LaserSlam = {
		DisplayName = "Laser Slam",
		ShopDesc = "Slam the ground and blast red laser light all around you. Hits extra hard.",
		Icon = "🔆",
		Category = "Attack",
		Form = "Slam",
		Source = "Ground",
		Element = "Laser",
		Cooldown = 10, -- PLACEHOLDER (W-029)
		Damage = 11, -- Laser: "extra damage" (Rare Laser: high damage, no effect); how much more is not decided. PLACEHOLDER
		WindUp = 0.5, -- PLACEHOLDER (W-037)
		HopSpeed = 38,
		Radius = 17,
		Knockback = { Push = 45, Up = 40, Ragdoll = 1.25, Tumble = "Flip", PushTime = 0 },
		Reaction = "Stagger",
		EdgeForce = 0.5,
	},
	-- Laser + Beam (copied from Sunray).
	LaserBeam = {
		DisplayName = "Laser Beam",
		ShopDesc = "Fire a beam of red laser light, held for a moment. Hits extra hard.",
		Icon = "🔆",
		Category = "Attack",
		Form = "Beam",
		Source = "BothHands", -- a shaft of sunlight focused between both palms
		Pose = "Beam",
		Element = "Laser",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		Damage = 3, -- Laser: "extra damage" (Rare Laser: high damage, no effect); how much more is not decided. PLACEHOLDER
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		BeamTime = 1.5,
		Ticks = 6,
		Range = 60,
		Radius = 1.4,
		Knockback = { Push = 16, Up = 2, Ragdoll = 0, Tumble = "Blast", PushTime = 0.12 },
		Reaction = "Stagger",
	},
	-- Laser + Orb (copied from StarOrb).
	LaserOrbEpic = {
		DisplayName = "Laser Ball",
		ShopDesc = "Throw a slow, big ball of red laser light that explodes where it hits. Hits extra hard.",
		Icon = "🔆",
		Category = "Attack",
		Form = "Bolt",
		Source = "BothHands", -- a small star cupped between both palms, then pushed off
		Pose = "Orb",
		Element = "Laser",
		Cooldown = 8, -- PLACEHOLDER (W-029)
		Damage = 12, -- Laser: "extra damage" (Rare Laser: high damage, no effect); how much more is not decided. PLACEHOLDER
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		Speed = 45,
		Range = 110,
		HitRadius = 2.6,
		Explode = { Radius = 10, EdgeForce = 0.45 },
		Knockback = { Push = 55, Up = 35, Ragdoll = 1.25, Tumble = "Blast", PushTime = 0 },
		Reaction = "Stagger",
	},
	-- Laser + Wall (copied from LightBarrier).
	LaserWall = {
		DisplayName = "Laser Wall",
		ShopDesc = "Raise a wall of red laser light that stops spells and players. Hits extra hard.",
		Icon = "🔆",
		Category = "Attack",
		Form = "Wall",
		Source = "Ground",
		Advance = { Speed = 16, Time = 1.2, Shove = 1.5, Up = 6, Damage = 6 }, -- W-039/W-040, like every wall. PLACEHOLDER (Q-W41)
		Crash = { Fall = 0.35, Reach = 9, Damage = 10, Push = 45, Up = 25, Ragdoll = 1, Tumble = "Flip" }, -- W-040: falls forward at the end. PLACEHOLDER
		Pose = "Wall",
		Element = "Laser",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		Damage = 0, -- Laser: "extra damage" (Rare Laser: high damage, no effect); how much more is not decided. PLACEHOLDER
		WindUp = 0.3, -- PLACEHOLDER (W-037)
		Duration = 4,
		Distance = 7,
		Width = 14,
		Height = 9,
		Thickness = 1.2,
		TouchEffects = {}, -- Laser has no effect to give on touch
		TouchRange = 0,
		EffectEvery = 1,
	},
	-- Laser + Rain (copied from Starfall).
	LaserRain = {
		DisplayName = "Laser Rain",
		ShopDesc = "Red laser light rains down on the spot you aim at after a warning. Hits extra hard.",
		Icon = "🔆",
		Category = "Attack",
		Form = "Rain",
		Source = "RightHand", -- the open palm raised to the sky (CastPose "Starfall")
		Element = "Laser",
		Cooldown = 10, -- PLACEHOLDER (W-029)
		Damage = 5, -- Laser: "extra damage" (Rare Laser: high damage, no effect); how much more is not decided. PLACEHOLDER
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		Range = 75,
		Warning = 0.8, -- seconds the area glows before the first star lands (so it can be dodged)
		Radius = 9,
		Drops = 8,
		DropGap = 0.09,
		FallTime = 0.25,
		DropRadius = 3.5,
		MaxHitsEach = 3,
		Knockback = { Push = 10, Up = 8, Ragdoll = 0, Tumble = "Blast", PushTime = 0.12 },
		Reaction = "Stagger",
	},
	-- Laser + Hook (copied from LightTether).
	LaserHook = {
		DisplayName = "Laser Hook",
		ShopDesc = "A whip of red laser light grabs your target and pulls them to you. Hits extra hard.",
		Icon = "🔆",
		Category = "Attack",
		Form = "Bolt",
		Source = "RightHand",
		Pose = "Hook",
		Element = "Laser",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.25, -- PLACEHOLDER (W-037)
		Damage = 6, -- Laser: "extra damage" (Rare Laser: high damage, no effect); how much more is not decided. PLACEHOLDER
		Speed = 150,
		Range = 60,
		HitRadius = 1.6,
		Pull = { StopAt = 5 },
		Knockback = { Push = 75, Up = 4, Ragdoll = 0, Tumble = "Blast", PushTime = 0.4 }, -- pull speed; stays standing
		Reaction = "Stagger",
	},
	-- Laser + Dash (copied from Blink).
	LaserDash = {
		DisplayName = "Laser Dash",
		ShopDesc = "Zip forward in a rush of red laser light, hitting anyone in your path. Hits extra hard.",
		Icon = "🔆",
		Category = "Attack",
		Form = "Dash",
		Source = "Feet",
		Pose = "Dash",
		Element = "Laser",
		Cooldown = 7, -- PLACEHOLDER (W-029)
		Damage = 9, -- Laser: "extra damage" (Rare Laser: high damage, no effect); how much more is not decided. PLACEHOLDER
		WindUp = 0.15, -- PLACEHOLDER (W-037)
		-- a plain dash (the notes give Blink no twist), only very fast: the body flashes into light at the start and
		-- reappears at the end. PLACEHOLDER
		Distance = 28,
		DashTime = 0.14,
		HitRadius = 4,
		Knockback = { Push = 40, Up = 16, Ragdoll = 0, Tumble = "Blast", PushTime = 0.15 },
		Reaction = "Stagger",
	},
	-- Sandstorm + Bolt (copied from AirBlast).
	SandstormBolt = {
		DisplayName = "Sandstorm Bolt",
		ShopDesc = "Fire a fast bolt of whirling sand. Adds Blind and knockback.",
		Icon = "🏜️",
		Category = "Attack",
		Form = "Bolt",
		Source = "RightHand",
		Element = "Sandstorm",
		Effect = "Knockback",
		ExtraEffects = { "Blind" },
		Cooldown = 6, -- PLACEHOLDER (W-029)
		Damage = 10, -- PLACEHOLDER
		WindUp = 0.3, -- charge time: seconds from the key to the release; a hit during it cancels the cast (W-037). PLACEHOLDER
		Speed = 165, -- studs/s
		Range = 170,
		HitRadius = 2.2,
		Knockback = { Push = 50, Up = 22, Ragdoll = 1.25, Tumble = "Spin", PushTime = 0 }, -- x Knockback effect
		Reaction = "Stagger",
	},
	-- Sandstorm + Slam (copied from CycloneSlam).
	SandstormSlam = {
		DisplayName = "Sandstorm Slam",
		ShopDesc = "Slam the ground and blast whirling sand all around you. Adds Blind and knockback.",
		Icon = "🏜️",
		Category = "Attack",
		Form = "Slam",
		Source = "Ground",
		Element = "Sandstorm",
		Effect = "Knockback",
		ExtraEffects = { "Blind" },
		Cooldown = 10, -- PLACEHOLDER (W-029)
		Damage = 13, -- PLACEHOLDER
		WindUp = 0.5, -- charge time: seconds from the key to the release; a hit during it cancels the cast (W-037). PLACEHOLDER
		HopSpeed = 38,
		Radius = 18,
		Knockback = { Push = 55, Up = 45, Ragdoll = 1.75, Tumble = "Spin", PushTime = 0 }, -- x Knockback effect
		Reaction = "Stagger",
		EdgeForce = 0.5,
	},
	-- Sandstorm + Beam (copied from JetStream).
	SandstormBeam = {
		DisplayName = "Sandstorm Beam",
		ShopDesc = "Fire a beam of whirling sand, held for a moment. Adds Blind and knockback.",
		Icon = "🏜️",
		Category = "Attack",
		Form = "Beam",
		Source = "BothHands",
		Pose = "Beam",
		Element = "Sandstorm",
		Effect = "Knockback",
		ExtraEffects = { "Blind" },
		Cooldown = 9, -- PLACEHOLDER (W-029)
		Damage = 3, -- per tick, + Knockback. PLACEHOLDER
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		BeamTime = 1.5, -- seconds the beam fires
		Ticks = 6, -- hits spread over BeamTime
		Range = 60,
		Radius = 1.4,
		Knockback = { Push = 18, Up = 2, Ragdoll = 0, Tumble = "Spin", PushTime = 0.12 },
		Reaction = "Stagger",
	},
	-- Sandstorm + Orb (copied from WindOrb).
	SandstormOrb = {
		DisplayName = "Sandstorm Orb",
		ShopDesc = "Throw a slow, big ball of whirling sand that explodes where it hits. Adds Blind and knockback.",
		Icon = "🏜️",
		Category = "Attack",
		Form = "Bolt",
		Source = "RightHand",
		Pose = "Orb",
		Element = "Sandstorm",
		Effect = "Knockback",
		ExtraEffects = { "Blind" },
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.45, -- PLACEHOLDER
		Damage = 6, -- once, when it catches you. PLACEHOLDER
		Speed = 28, -- slow: a small tornado drifting across the ground
		Range = 50,
		HitRadius = 2.6, -- (only walls and the ground stop it)
		-- catches everyone it touches and carries them along, W-040: limp (ragdolled) and spinning round the funnel
		Carry = { Radius = 4.5, Pull = 6, Lift = 6, Orbit = 2.5, Spin = 14, Rise = 5 },
		Knockback = { Push = 40, Up = 30, Ragdoll = 1, Tumble = "Spin", PushTime = 0 }, -- thrown out at the end
		Reaction = "Stagger",
	},
	-- Sandstorm + Wall (copied from WindWall).
	SandstormWall = {
		DisplayName = "Sandstorm Wall",
		ShopDesc = "Raise a wall of whirling sand that stops spells and players. Adds Blind and knockback.",
		Icon = "🏜️",
		Category = "Attack",
		Form = "Wall",
		Source = "Ground",
		Advance = { Speed = 16, Time = 1.2, Shove = 1.5, Up = 6, Damage = 6 }, -- W-039: slides forward, shoving people; W-040: hurts whoever it hits (once per cast). PLACEHOLDER (Q-W41)
		Crash = { Fall = 0.35, Reach = 9, Damage = 10, Push = 45, Up = 25, Ragdoll = 1, Tumble = "Flip" }, -- W-040: at the end it rears up and falls forward onto whoever is in front. PLACEHOLDER
		Pose = "Wall",
		Element = "Sandstorm",
		Effect = "Knockback",
		ExtraEffects = { "Blind" },
		Solid = false, -- a wall of wind: no solid part
		Repel = { Push = 45, Up = 10, PushTime = 0.25 }, -- pushes away anyone who comes near it
		Bend = 55, -- degrees an enemy projectile is bent aside when it flies through
		Cooldown = 8, -- PLACEHOLDER (W-029); counted from when the wall goes away
		Damage = 0,
		WindUp = 0.3, -- PLACEHOLDER
		Duration = 4,
		Distance = 7,
		Width = 14,
		Height = 9,
		Thickness = 2,
		TouchRange = 1.5,
		EffectEvery = 0.4,
	},
	-- Sandstorm + Rain (copied from Downdraft).
	SandstormRain = {
		DisplayName = "Sandstorm Rain",
		ShopDesc = "Whirling sand rains down on the spot you aim at after a warning. Adds Blind and knockback.",
		Icon = "🏜️",
		Category = "Attack",
		Form = "Rain",
		Source = "BothHands", -- both palms raised, then pressed down hard (CastPose "Downdraft")
		Element = "Sandstorm",
		Effect = "Knockback",
		ExtraEffects = { "Blind" },
		Cooldown = 10, -- PLACEHOLDER (W-029)
		Damage = 6, -- per column. PLACEHOLDER
		WindUp = 0.5, -- PLACEHOLDER (W-037)
		Range = 70,
		Warning = 0.75,
		Radius = 9,
		Drops = 5, -- columns of air
		DropGap = 0.14,
		FallTime = 0.18,
		DropRadius = 4.5,
		MaxHitsEach = 1, -- once flat, the down-shield covers the body anyway
		Knockback = { Push = 4, Up = -45, Ragdoll = 1.5, Tumble = "Flip", PushTime = 0 }, -- slammed flat. PLACEHOLDER
		Reaction = "Stagger",
	},
	-- Sandstorm + Hook (copied from GaleLasso).
	SandstormHook = {
		DisplayName = "Sandstorm Hook",
		ShopDesc = "A whip of whirling sand grabs your target and pulls them to you. Adds Blind and knockback.",
		Icon = "🏜️",
		Category = "Attack",
		Form = "Bolt",
		Source = "RightHand",
		Pose = "Hook",
		Element = "Sandstorm",
		Effect = "Knockback",
		ExtraEffects = { "Blind" },
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.25, -- charge time: seconds from the key to the release; a hit during it cancels the cast (W-037). PLACEHOLDER
		Damage = 5, -- PLACEHOLDER
		Speed = 140,
		Range = 60,
		HitRadius = 1.6,
		Pull = { StopAt = 5 }, -- pulled until this many studs in front of the caster
		Knockback = { Push = 110, Up = 4, Ragdoll = 0, Tumble = "Blast", PushTime = 0.3 }, -- pull speed; stays standing
		Reaction = "Stagger",
	},
	-- Hurricane + Bolt (copied from WaterBullet).
	HurricaneBolt = {
		DisplayName = "Hurricane Bolt",
		ShopDesc = "Fire a fast bolt of storm water. Adds Soaked and knockback.",
		Icon = "🌀",
		Category = "Attack",
		Form = "Bolt",
		Source = "RightHand",
		Element = "Hurricane",
		Effect = "Knockback",
		ExtraEffects = { "Soaked" },
		Cooldown = 5, -- PLACEHOLDER (W-029)
		Damage = 10, -- PLACEHOLDER
		WindUp = 0.3, -- charge time: seconds from the key to the release; a hit during it cancels the cast (W-037). PLACEHOLDER
		Speed = 160,
		Range = 170,
		HitRadius = 2.2,
		Knockback = { Push = 35, Up = 3, Ragdoll = 0, Tumble = "Spin", PushTime = 0.2 }, -- a shove, stays up
		Reaction = "Soaked",
	},
	-- Hurricane + Slam (copied from WaveSlam).
	HurricaneSlam = {
		DisplayName = "Hurricane Slam",
		ShopDesc = "Slam the ground and blast storm water all around you. Adds Soaked and knockback.",
		Icon = "🌀",
		Category = "Attack",
		Form = "Slam",
		Source = "Ground",
		Element = "Hurricane",
		Effect = "Knockback",
		ExtraEffects = { "Soaked" },
		Cooldown = 10, -- PLACEHOLDER (W-029)
		Damage = 11, -- PLACEHOLDER
		WindUp = 0.5, -- PLACEHOLDER
		HopSpeed = 38,
		Radius = 17,
		Knockback = { Push = 60, Up = 35, Ragdoll = 1.5, Tumble = "Spin", PushTime = 0 },
		Reaction = "Soaked",
		EdgeForce = 0.5,
	},
	-- Hurricane + Beam (copied from WaterJet).
	HurricaneBeam = {
		DisplayName = "Hurricane Beam",
		ShopDesc = "Fire a beam of storm water, held for a moment. Adds Soaked and knockback.",
		Icon = "🌀",
		Category = "Attack",
		Form = "Beam",
		Source = "BothHands",
		Pose = "Beam",
		Element = "Hurricane",
		Effect = "Knockback",
		ExtraEffects = { "Soaked" },
		Cooldown = 9, -- PLACEHOLDER (W-029)
		Damage = 3, -- per tick, + Soaked. PLACEHOLDER
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		BeamTime = 1.5, -- seconds the beam fires
		Ticks = 6, -- hits spread over BeamTime
		Range = 60,
		Radius = 1.4,
		Knockback = { Push = 22, Up = 2, Ragdoll = 0, Tumble = "Spin", PushTime = 0.12 },
		Reaction = "Soaked",
	},
	-- Hurricane + Wall (copied from Waterfall).
	HurricaneWall = {
		DisplayName = "Hurricane Wall",
		ShopDesc = "Raise a wall of storm water that stops spells and players. Adds Soaked and knockback.",
		Icon = "🌀",
		Category = "Attack",
		Form = "Wall",
		Source = "Ground",
		Advance = { Speed = 16, Time = 1.2, Shove = 1.5, Up = 6, Damage = 6 }, -- W-039: slides forward, shoving people; W-040: hurts whoever it hits (once per cast). PLACEHOLDER (Q-W41)
		Crash = { Fall = 0.35, Reach = 9, Damage = 10, Push = 45, Up = 25, Ragdoll = 1, Tumble = "Flip" }, -- W-040: at the end it rears up and falls forward onto whoever is in front. PLACEHOLDER
		Pose = "Wall",
		Element = "Hurricane",
		Effect = "Knockback",
		ExtraEffects = { "Soaked" },
		Solid = false, -- you can walk through it...
		TouchEffects = { "Soaked" }, -- ...but get Soaked
		Douse = true, -- puts out Fire projectiles flying through it
		Cooldown = 9, -- PLACEHOLDER (W-029); counted from when the wall goes away
		Damage = 0,
		WindUp = 0.3, -- PLACEHOLDER
		Duration = 5,
		Distance = 7,
		Width = 14,
		Height = 10,
		Thickness = 2,
		TouchRange = 0.5,
		EffectEvery = 1,
	},
	-- Hurricane + Rain (copied from Downpour).
	HurricaneRain = {
		DisplayName = "Hurricane Rain",
		ShopDesc = "Storm water rains down on the spot you aim at after a warning. Adds Soaked and knockback.",
		Icon = "🌀",
		Category = "Attack",
		Form = "Rain",
		Source = "BothHands", -- both arms raised to the cloud, then swept down (CastPose "Downpour")
		Element = "Hurricane",
		Effect = "Knockback",
		ExtraEffects = { "Soaked" },
		Cooldown = 9, -- PLACEHOLDER (W-029)
		Damage = 2, -- per heavy drop, + Soaked. PLACEHOLDER
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		Range = 75,
		Warning = 0.7,
		Radius = 9,
		Drops = 18, -- heavy bursts of rain
		DropGap = 0.06,
		FallTime = 0.25,
		DropRadius = 3,
		MaxHitsEach = 4,
		Knockback = { Push = 4, Up = 0, Ragdoll = 0, Tumble = "Spin", PushTime = 0.08 },
		Reaction = "Soaked",
	},
	-- Hurricane + Hook (copied from WaterWhip).
	HurricaneHook = {
		DisplayName = "Hurricane Hook",
		ShopDesc = "A whip of storm water grabs your target and pulls them to you. Adds Soaked and knockback.",
		Icon = "🌀",
		Category = "Attack",
		Form = "Bolt",
		Source = "RightHand",
		Pose = "Hook",
		Element = "Hurricane",
		Effect = "Knockback",
		ExtraEffects = { "Soaked" },
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.25, -- PLACEHOLDER
		Damage = 6, -- PLACEHOLDER
		Speed = 140,
		Range = 60,
		HitRadius = 1.6,
		Pull = { StopAt = 5 },
		Knockback = { Push = 75, Up = 4, Ragdoll = 0, Tumble = "Blast", PushTime = 0.4 },
		Reaction = "Soaked",
	},
	-- Hurricane + Dash (copied from WaveRide).
	HurricaneDash = {
		DisplayName = "Hurricane Dash",
		ShopDesc = "Zip forward in a rush of storm water, hitting anyone in your path. Adds Soaked and knockback.",
		Icon = "🌀",
		Category = "Attack",
		Form = "Dash",
		Source = "Feet",
		Pose = "Dash",
		Element = "Hurricane",
		Effect = "Knockback",
		ExtraEffects = { "Soaked" },
		Cooldown = 7, -- PLACEHOLDER (W-029)
		Damage = 10, -- + Soaked. PLACEHOLDER
		WindUp = 0.2, -- PLACEHOLDER (W-037)
		Distance = 26,
		DashTime = 0.28,
		HitRadius = 4,
		Knockback = { Push = 50, Up = 25, Ragdoll = 1.25, Tumble = "Spin", PushTime = 0 },
		Reaction = "Soaked",
	},
	-- Smoke + Bolt (copied from AirBlast).
	SmokeBolt = {
		DisplayName = "Smoke Bolt",
		ShopDesc = "Fire a fast bolt of thick smoke. Adds Blind.",
		Icon = "💨",
		Category = "Attack",
		Form = "Bolt",
		Source = "RightHand",
		Element = "Smoke",
		Effect = "Blind",
		Cooldown = 6, -- PLACEHOLDER (W-029)
		Damage = 10, -- PLACEHOLDER
		WindUp = 0.3, -- charge time: seconds from the key to the release; a hit during it cancels the cast (W-037). PLACEHOLDER
		Speed = 165, -- studs/s
		Range = 170,
		HitRadius = 2.2,
		Knockback = { Push = 50, Up = 22, Ragdoll = 1.25, Tumble = "Spin", PushTime = 0 }, -- x Knockback effect
		Reaction = "Flinch",
	},
	-- Smoke + Slam (copied from CycloneSlam).
	SmokeSlam = {
		DisplayName = "Smoke Slam",
		ShopDesc = "Slam the ground and blast thick smoke all around you. Adds Blind.",
		Icon = "💨",
		Category = "Attack",
		Form = "Slam",
		Source = "Ground",
		Element = "Smoke",
		Effect = "Blind",
		Cooldown = 10, -- PLACEHOLDER (W-029)
		Damage = 13, -- PLACEHOLDER
		WindUp = 0.5, -- charge time: seconds from the key to the release; a hit during it cancels the cast (W-037). PLACEHOLDER
		HopSpeed = 38,
		Radius = 18,
		Knockback = { Push = 55, Up = 45, Ragdoll = 1.75, Tumble = "Spin", PushTime = 0 }, -- x Knockback effect
		Reaction = "Flinch",
		EdgeForce = 0.5,
	},
	-- Smoke + Beam (copied from JetStream).
	SmokeBeam = {
		DisplayName = "Smoke Beam",
		ShopDesc = "Fire a beam of thick smoke, held for a moment. Adds Blind.",
		Icon = "💨",
		Category = "Attack",
		Form = "Beam",
		Source = "BothHands",
		Pose = "Beam",
		Element = "Smoke",
		Effect = "Blind",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		Damage = 3, -- per tick, + Knockback. PLACEHOLDER
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		BeamTime = 1.5, -- seconds the beam fires
		Ticks = 6, -- hits spread over BeamTime
		Range = 60,
		Radius = 1.4,
		Knockback = { Push = 18, Up = 2, Ragdoll = 0, Tumble = "Spin", PushTime = 0.12 },
		Reaction = "Flinch",
	},
	-- Smoke + Orb (copied from WindOrb).
	SmokeOrb = {
		DisplayName = "Smoke Orb",
		ShopDesc = "Throw a slow, big ball of thick smoke that explodes where it hits. Adds Blind.",
		Icon = "💨",
		Category = "Attack",
		Form = "Bolt",
		Source = "RightHand",
		Pose = "Orb",
		Element = "Smoke",
		Effect = "Blind",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.45, -- PLACEHOLDER
		Damage = 6, -- once, when it catches you. PLACEHOLDER
		Speed = 28, -- slow: a small tornado drifting across the ground
		Range = 50,
		HitRadius = 2.6, -- (only walls and the ground stop it)
		-- catches everyone it touches and carries them along, W-040: limp (ragdolled) and spinning round the funnel
		Carry = { Radius = 4.5, Pull = 6, Lift = 6, Orbit = 2.5, Spin = 14, Rise = 5 },
		Knockback = { Push = 40, Up = 30, Ragdoll = 1, Tumble = "Spin", PushTime = 0 }, -- thrown out at the end
		Reaction = "Flinch",
	},
	-- Smoke + Wall (copied from WindWall).
	SmokeWall = {
		DisplayName = "Smoke Wall",
		ShopDesc = "Raise a wall of thick smoke that stops spells and players. Adds Blind.",
		Icon = "💨",
		Category = "Attack",
		Form = "Wall",
		Source = "Ground",
		Advance = { Speed = 16, Time = 1.2, Shove = 1.5, Up = 6, Damage = 6 }, -- W-039: slides forward, shoving people; W-040: hurts whoever it hits (once per cast). PLACEHOLDER (Q-W41)
		Crash = { Fall = 0.35, Reach = 9, Damage = 10, Push = 45, Up = 25, Ragdoll = 1, Tumble = "Flip" }, -- W-040: at the end it rears up and falls forward onto whoever is in front. PLACEHOLDER
		Pose = "Wall",
		Element = "Smoke",
		Effect = "Blind",
		Solid = false, -- a wall of wind: no solid part
		Repel = { Push = 45, Up = 10, PushTime = 0.25 }, -- pushes away anyone who comes near it
		Bend = 55, -- degrees an enemy projectile is bent aside when it flies through
		Cooldown = 8, -- PLACEHOLDER (W-029); counted from when the wall goes away
		Damage = 0,
		WindUp = 0.3, -- PLACEHOLDER
		Duration = 4,
		Distance = 7,
		Width = 14,
		Height = 9,
		Thickness = 2,
		TouchRange = 1.5,
		EffectEvery = 0.4,
	},
	-- Smoke + Rain (copied from Downdraft).
	SmokeRain = {
		DisplayName = "Smoke Rain",
		ShopDesc = "Thick smoke rains down on the spot you aim at after a warning. Adds Blind.",
		Icon = "💨",
		Category = "Attack",
		Form = "Rain",
		Source = "BothHands", -- both palms raised, then pressed down hard (CastPose "Downdraft")
		Element = "Smoke",
		Effect = "Blind",
		Cooldown = 10, -- PLACEHOLDER (W-029)
		Damage = 6, -- per column. PLACEHOLDER
		WindUp = 0.5, -- PLACEHOLDER (W-037)
		Range = 70,
		Warning = 0.75,
		Radius = 9,
		Drops = 5, -- columns of air
		DropGap = 0.14,
		FallTime = 0.18,
		DropRadius = 4.5,
		MaxHitsEach = 1, -- once flat, the down-shield covers the body anyway
		Knockback = { Push = 4, Up = -45, Ragdoll = 1.5, Tumble = "Flip", PushTime = 0 }, -- slammed flat. PLACEHOLDER
		Reaction = "Flinch",
	},
	-- Smoke + Hook (copied from GaleLasso).
	SmokeHook = {
		DisplayName = "Smoke Hook",
		ShopDesc = "A whip of thick smoke grabs your target and pulls them to you. Adds Blind.",
		Icon = "💨",
		Category = "Attack",
		Form = "Bolt",
		Source = "RightHand",
		Pose = "Hook",
		Element = "Smoke",
		Effect = "Blind",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.25, -- charge time: seconds from the key to the release; a hit during it cancels the cast (W-037). PLACEHOLDER
		Damage = 5, -- PLACEHOLDER
		Speed = 140,
		Range = 60,
		HitRadius = 1.6,
		Pull = { StopAt = 5 }, -- pulled until this many studs in front of the caster
		Knockback = { Push = 110, Up = 4, Ragdoll = 0, Tumble = "Blast", PushTime = 0.3 }, -- pull speed; stays standing
		Reaction = "Flinch",
	},
	-- Smoke + Dash (copied from GaleDash).
	SmokeDash = {
		DisplayName = "Smoke Dash",
		ShopDesc = "Zip forward in a rush of thick smoke, hitting anyone in your path. Adds Blind.",
		Icon = "💨",
		Category = "Attack",
		Form = "Dash",
		Source = "Feet",
		Pose = "Dash",
		Element = "Smoke",
		Effect = "Blind",
		Cooldown = 7, -- PLACEHOLDER (W-029)
		Damage = 9, -- + Knockback. PLACEHOLDER
		WindUp = 0.2, -- PLACEHOLDER (W-037)
		Distance = 26,
		DashTime = 0.28,
		HitRadius = 4,
		Knockback = { Push = 55, Up = 30, Ragdoll = 1.25, Tumble = "Spin", PushTime = 0 },
		Reaction = "Flinch",
	},
	-- Aurora + Bolt (copied from AirBlast).
	AuroraBolt = {
		DisplayName = "Aurora Bolt",
		ShopDesc = "Fire a fast bolt of glowing aurora light. Every hit makes you run faster.",
		Icon = "🌌",
		Category = "Attack",
		Form = "Bolt",
		Source = "RightHand",
		Element = "Aurora",
		Effect = "Speed",
		Cooldown = 6, -- PLACEHOLDER (W-029)
		Damage = 10, -- PLACEHOLDER
		WindUp = 0.3, -- charge time: seconds from the key to the release; a hit during it cancels the cast (W-037). PLACEHOLDER
		Speed = 165, -- studs/s
		Range = 170,
		HitRadius = 2.2,
		Knockback = { Push = 50, Up = 22, Ragdoll = 1.25, Tumble = "Spin", PushTime = 0 }, -- x Knockback effect
		Reaction = "Flinch",
	},
	-- Aurora + Slam (copied from CycloneSlam).
	AuroraSlam = {
		DisplayName = "Aurora Slam",
		ShopDesc = "Slam the ground and blast glowing aurora light all around you. Every hit makes you run faster.",
		Icon = "🌌",
		Category = "Attack",
		Form = "Slam",
		Source = "Ground",
		Element = "Aurora",
		Effect = "Speed",
		Cooldown = 10, -- PLACEHOLDER (W-029)
		Damage = 13, -- PLACEHOLDER
		WindUp = 0.5, -- charge time: seconds from the key to the release; a hit during it cancels the cast (W-037). PLACEHOLDER
		HopSpeed = 38,
		Radius = 18,
		Knockback = { Push = 55, Up = 45, Ragdoll = 1.75, Tumble = "Spin", PushTime = 0 }, -- x Knockback effect
		Reaction = "Flinch",
		EdgeForce = 0.5,
	},
	-- Aurora + Beam (copied from JetStream).
	AuroraBeam = {
		DisplayName = "Aurora Beam",
		ShopDesc = "Fire a beam of glowing aurora light, held for a moment. Every hit makes you run faster.",
		Icon = "🌌",
		Category = "Attack",
		Form = "Beam",
		Source = "BothHands",
		Pose = "Beam",
		Element = "Aurora",
		Effect = "Speed",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		Damage = 3, -- per tick, + Knockback. PLACEHOLDER
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		BeamTime = 1.5, -- seconds the beam fires
		Ticks = 6, -- hits spread over BeamTime
		Range = 60,
		Radius = 1.4,
		Knockback = { Push = 18, Up = 2, Ragdoll = 0, Tumble = "Spin", PushTime = 0.12 },
		Reaction = "Flinch",
	},
	-- Aurora + Orb (copied from WindOrb).
	AuroraOrb = {
		DisplayName = "Aurora Orb",
		ShopDesc = "Throw a slow, big ball of glowing aurora light that explodes where it hits. Every hit makes you run faster.",
		Icon = "🌌",
		Category = "Attack",
		Form = "Bolt",
		Source = "RightHand",
		Pose = "Orb",
		Element = "Aurora",
		Effect = "Speed",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.45, -- PLACEHOLDER
		Damage = 6, -- once, when it catches you. PLACEHOLDER
		Speed = 28, -- slow: a small tornado drifting across the ground
		Range = 50,
		HitRadius = 2.6, -- (only walls and the ground stop it)
		-- catches everyone it touches and carries them along, W-040: limp (ragdolled) and spinning round the funnel
		Carry = { Radius = 4.5, Pull = 6, Lift = 6, Orbit = 2.5, Spin = 14, Rise = 5 },
		Knockback = { Push = 40, Up = 30, Ragdoll = 1, Tumble = "Spin", PushTime = 0 }, -- thrown out at the end
		Reaction = "Flinch",
	},
	-- Aurora + Wall (copied from WindWall).
	AuroraWall = {
		DisplayName = "Aurora Wall",
		ShopDesc = "Raise a wall of glowing aurora light that stops spells and players. Every hit makes you run faster.",
		Icon = "🌌",
		Category = "Attack",
		Form = "Wall",
		Source = "Ground",
		Advance = { Speed = 16, Time = 1.2, Shove = 1.5, Up = 6, Damage = 6 }, -- W-039: slides forward, shoving people; W-040: hurts whoever it hits (once per cast). PLACEHOLDER (Q-W41)
		Crash = { Fall = 0.35, Reach = 9, Damage = 10, Push = 45, Up = 25, Ragdoll = 1, Tumble = "Flip" }, -- W-040: at the end it rears up and falls forward onto whoever is in front. PLACEHOLDER
		Pose = "Wall",
		Element = "Aurora",
		Effect = "Speed",
		Solid = false, -- a wall of wind: no solid part
		Repel = { Push = 45, Up = 10, PushTime = 0.25 }, -- pushes away anyone who comes near it
		Bend = 55, -- degrees an enemy projectile is bent aside when it flies through
		Cooldown = 8, -- PLACEHOLDER (W-029); counted from when the wall goes away
		Damage = 0,
		WindUp = 0.3, -- PLACEHOLDER
		Duration = 4,
		Distance = 7,
		Width = 14,
		Height = 9,
		Thickness = 2,
		TouchEffects = {}, -- (Speed is for the caster: nobody touching it gets it)
		TouchRange = 1.5,
		EffectEvery = 0.4,
	},
	-- Aurora + Rain (copied from Downdraft).
	AuroraRain = {
		DisplayName = "Aurora Rain",
		ShopDesc = "Glowing aurora light rains down on the spot you aim at after a warning. Every hit makes you run faster.",
		Icon = "🌌",
		Category = "Attack",
		Form = "Rain",
		Source = "BothHands", -- both palms raised, then pressed down hard (CastPose "Downdraft")
		Element = "Aurora",
		Effect = "Speed",
		Cooldown = 10, -- PLACEHOLDER (W-029)
		Damage = 6, -- per column. PLACEHOLDER
		WindUp = 0.5, -- PLACEHOLDER (W-037)
		Range = 70,
		Warning = 0.75,
		Radius = 9,
		Drops = 5, -- columns of air
		DropGap = 0.14,
		FallTime = 0.18,
		DropRadius = 4.5,
		MaxHitsEach = 1, -- once flat, the down-shield covers the body anyway
		Knockback = { Push = 4, Up = -45, Ragdoll = 1.5, Tumble = "Flip", PushTime = 0 }, -- slammed flat. PLACEHOLDER
		Reaction = "Flinch",
	},
	-- Aurora + Hook (copied from GaleLasso).
	AuroraHook = {
		DisplayName = "Aurora Hook",
		ShopDesc = "A whip of glowing aurora light grabs your target and pulls them to you. Every hit makes you run faster.",
		Icon = "🌌",
		Category = "Attack",
		Form = "Bolt",
		Source = "RightHand",
		Pose = "Hook",
		Element = "Aurora",
		Effect = "Speed",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.25, -- charge time: seconds from the key to the release; a hit during it cancels the cast (W-037). PLACEHOLDER
		Damage = 5, -- PLACEHOLDER
		Speed = 140,
		Range = 60,
		HitRadius = 1.6,
		Pull = { StopAt = 5 }, -- pulled until this many studs in front of the caster
		Knockback = { Push = 110, Up = 4, Ragdoll = 0, Tumble = "Blast", PushTime = 0.3 }, -- pull speed; stays standing
		Reaction = "Flinch",
	},
	-- Aurora + Dash (copied from GaleDash).
	AuroraDash = {
		DisplayName = "Aurora Dash",
		ShopDesc = "Zip forward in a rush of glowing aurora light, hitting anyone in your path. Every hit makes you run faster.",
		Icon = "🌌",
		Category = "Attack",
		Form = "Dash",
		Source = "Feet",
		Pose = "Dash",
		Element = "Aurora",
		Effect = "Speed",
		Cooldown = 7, -- PLACEHOLDER (W-029)
		Damage = 9, -- + Knockback. PLACEHOLDER
		WindUp = 0.2, -- PLACEHOLDER (W-037)
		Distance = 26,
		DashTime = 0.28,
		HitRadius = 4,
		Knockback = { Push = 55, Up = 30, Ragdoll = 1.25, Tumble = "Spin", PushTime = 0 },
		Reaction = "Flinch",
	},
	-- ===== Epic batch 14 (2026-12-13): the last six two-Element mix families: Mud (Earth + Water), Sinkhole (Earth +
	-- Shadow), Crystal (Earth + Light), Ink (Shadow + Water), Healing Spring (Light + Water), Eclipse (Light + Shadow).
	-- Each spell copies the Element spell of its move (Mud / Ink / Healing Spring: Water, Orb from Boulder Roll / Dark Orb /
	-- Star Orb; Sinkhole / Crystal: Earth; Eclipse: Shadow) and takes the family's effect from its Rare. Every number
	-- PLACEHOLDER. =====
	-- Mud + Bolt (copied from WaterBullet).
	MudBolt = {
		DisplayName = "Mud Bolt",
		ShopDesc = "Fire a fast bolt of sticky mud. Slows a lot and adds Soaked.",
		Icon = "🟤",
		Category = "Attack",
		Form = "Bolt",
		Source = "RightHand",
		Element = "Mud",
		Effect = "StrongSlow",
		ExtraEffects = { "Soaked" },
		Cooldown = 5, -- PLACEHOLDER (W-029)
		Damage = 10, -- PLACEHOLDER
		WindUp = 0.3, -- charge time: seconds from the key to the release; a hit during it cancels the cast (W-037). PLACEHOLDER
		Speed = 160,
		Range = 170,
		HitRadius = 2.2,
		Knockback = { Push = 35, Up = 3, Ragdoll = 0, Tumble = "Spin", PushTime = 0.2 }, -- a shove, stays up
		Reaction = "Soaked",
	},
	-- Mud + Slam (copied from WaveSlam).
	MudSlam = {
		DisplayName = "Mud Slam",
		ShopDesc = "Slam the ground and blast sticky mud all around you. Slows a lot and adds Soaked.",
		Icon = "🟤",
		Category = "Attack",
		Form = "Slam",
		Source = "Ground",
		Element = "Mud",
		Effect = "StrongSlow",
		ExtraEffects = { "Soaked" },
		Cooldown = 10, -- PLACEHOLDER (W-029)
		Damage = 11, -- PLACEHOLDER
		WindUp = 0.5, -- PLACEHOLDER
		HopSpeed = 38,
		Radius = 17,
		Knockback = { Push = 60, Up = 35, Ragdoll = 1.5, Tumble = "Spin", PushTime = 0 },
		Reaction = "Soaked",
		EdgeForce = 0.5,
	},
	-- Mud + Beam (copied from WaterJet).
	MudBeam = {
		DisplayName = "Mud Beam",
		ShopDesc = "Fire a beam of sticky mud, held for a moment. Slows a lot and adds Soaked.",
		Icon = "🟤",
		Category = "Attack",
		Form = "Beam",
		Source = "BothHands",
		Pose = "Beam",
		Element = "Mud",
		Effect = "StrongSlow",
		ExtraEffects = { "Soaked" },
		Cooldown = 9, -- PLACEHOLDER (W-029)
		Damage = 3, -- per tick,. PLACEHOLDER
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		BeamTime = 1.5, -- seconds the beam fires
		Ticks = 6, -- hits spread over BeamTime
		Range = 60,
		Radius = 1.4,
		Knockback = { Push = 22, Up = 2, Ragdoll = 0, Tumble = "Spin", PushTime = 0.12 },
		Reaction = "Soaked",
	},
	-- Mud + Orb (copied from BoulderRoll).
	MudOrb = {
		DisplayName = "Mud Orb",
		ShopDesc = "Throw a slow, big ball of sticky mud that explodes where it hits. Slows a lot and adds Soaked.",
		Icon = "🟤",
		Category = "Attack",
		Form = "Bolt",
		Source = "BothHands",
		Pose = "Orb",
		Element = "Mud",
		Effect = "StrongSlow",
		ExtraEffects = { "Soaked" },
		Roll = true, -- rolls along the ground instead of flying (its name). PLACEHOLDER (Q-W43)
		Cooldown = 8, -- PLACEHOLDER (W-029)
		Damage = 13, -- at the centre of the blast,. PLACEHOLDER
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		Speed = 45,
		Range = 110,
		HitRadius = 2.6,
		Explode = { Radius = 10, EdgeForce = 0.45 },
		Knockback = { Push = 55, Up = 35, Ragdoll = 1.5, Tumble = "Flip", PushTime = 0 },
		Reaction = "Soaked",
	},
	-- Mud + Wall (copied from Waterfall).
	MudWall = {
		DisplayName = "Mud Wall",
		ShopDesc = "Raise a wall of sticky mud that stops spells and players. Slows a lot and adds Soaked.",
		Icon = "🟤",
		Category = "Attack",
		Form = "Wall",
		Source = "Ground",
		Advance = { Speed = 16, Time = 1.2, Shove = 1.5, Up = 6, Damage = 6 }, -- W-039: slides forward, shoving people; W-040: hurts whoever it hits (once per cast). PLACEHOLDER (Q-W41)
		Crash = { Fall = 0.35, Reach = 9, Damage = 10, Push = 45, Up = 25, Ragdoll = 1, Tumble = "Flip" }, -- W-040: at the end it rears up and falls forward onto whoever is in front. PLACEHOLDER
		Pose = "Wall",
		Element = "Mud",
		Effect = "StrongSlow",
		ExtraEffects = { "Soaked" },
		Solid = false, -- you can walk through it...
		TouchEffects = { "Soaked", "Slow" }, -- ...but get Soaked and slowed
		Douse = true, -- puts out Fire projectiles flying through it
		Cooldown = 9, -- PLACEHOLDER (W-029); counted from when the wall goes away
		Damage = 0,
		WindUp = 0.3, -- PLACEHOLDER
		Duration = 5,
		Distance = 7,
		Width = 14,
		Height = 10,
		Thickness = 2,
		TouchRange = 0.5,
		EffectEvery = 1,
	},
	-- Mud + Rain (copied from Downpour).
	MudRain = {
		DisplayName = "Mud Rain",
		ShopDesc = "Sticky mud rains down on the spot you aim at after a warning. Slows a lot and adds Soaked.",
		Icon = "🟤",
		Category = "Attack",
		Form = "Rain",
		Source = "BothHands", -- both arms raised to the cloud, then swept down (CastPose "Downpour")
		Element = "Mud",
		Effect = "StrongSlow",
		ExtraEffects = { "Soaked" },
		Cooldown = 9, -- PLACEHOLDER (W-029)
		Damage = 2, -- per heavy drop,. PLACEHOLDER
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		Range = 75,
		Warning = 0.7,
		Radius = 9,
		Drops = 18, -- heavy bursts of rain
		DropGap = 0.06,
		FallTime = 0.25,
		DropRadius = 3,
		MaxHitsEach = 4,
		Knockback = { Push = 4, Up = 0, Ragdoll = 0, Tumble = "Spin", PushTime = 0.08 },
		Reaction = "Soaked",
	},
	-- Mud + Dash (copied from WaveRide).
	MudDash = {
		DisplayName = "Mud Dash",
		ShopDesc = "Zip forward in a rush of sticky mud, hitting anyone in your path. Slows a lot and adds Soaked.",
		Icon = "🟤",
		Category = "Attack",
		Form = "Dash",
		Source = "Feet",
		Pose = "Dash",
		Element = "Mud",
		Effect = "StrongSlow",
		ExtraEffects = { "Soaked" },
		Cooldown = 7, -- PLACEHOLDER (W-029)
		Damage = 10, --. PLACEHOLDER
		WindUp = 0.2, -- PLACEHOLDER (W-037)
		Distance = 26,
		DashTime = 0.28,
		HitRadius = 4,
		Knockback = { Push = 50, Up = 25, Ragdoll = 1.25, Tumble = "Spin", PushTime = 0 },
		Reaction = "Soaked",
	},
	-- Sinkhole + Bolt (copied from StoneBullet).
	SinkholeBolt = {
		DisplayName = "Sinkhole Bolt",
		ShopDesc = "Fire a fast bolt of dark sinking earth. Roots your target in place.",
		Icon = "🕳️",
		Category = "Attack",
		Form = "Bolt",
		Source = "RightHand",
		Element = "Sinkhole",
		Effect = "Root",
		Cooldown = 7, -- PLACEHOLDER (W-029)
		Damage = 11, -- PLACEHOLDER
		WindUp = 0.35, -- charge time: seconds from the key to the release; a hit during it cancels the cast (W-037). PLACEHOLDER
		Speed = 135, -- heavy: a little slower than a bolt
		Range = 160,
		HitRadius = 2.2,
		Knockback = { Push = 30, Up = 10, Ragdoll = 1, Tumble = "Flip", PushTime = 0 }, -- effect
		Reaction = "Flinch",
	},
	-- Sinkhole + Slam (copied from Earthquake).
	SinkholeSlam = {
		DisplayName = "Sinkhole Slam",
		ShopDesc = "Slam the ground and blast dark sinking earth all around you. Roots your target in place.",
		Icon = "🕳️",
		Category = "Attack",
		Form = "Slam",
		Source = "Ground",
		Element = "Sinkhole",
		Effect = "Root",
		Cooldown = 10, -- PLACEHOLDER (W-029)
		Damage = 12, -- PLACEHOLDER
		WindUp = 0.5, -- PLACEHOLDER
		HopSpeed = 38,
		Radius = 17,
		Knockback = { Push = 30, Up = 45, Ragdoll = 1.5, Tumble = "Flip", PushTime = 0 },
		Reaction = "Flinch",
		EdgeForce = 0.5,
	},
	-- Sinkhole + Beam (copied from SpikeLine).
	SinkholeBeam = {
		DisplayName = "Sinkhole Beam",
		ShopDesc = "Fire a beam of dark sinking earth, held for a moment. Roots your target in place.",
		Icon = "🕳️",
		Category = "Attack",
		Form = "Beam",
		Source = "RightHand", -- a Beam: its hit line starts at the hand. Ground once its hit check follows the floor
		Pose = "Beam",
		Element = "Sinkhole",
		Effect = "Root",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		Damage = 3, -- per tick,. PLACEHOLDER
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		BeamTime = 1.5, -- seconds the beam fires
		Ticks = 6, -- hits spread over BeamTime
		Range = 60,
		Radius = 1.4,
		Knockback = { Push = 18, Up = 2, Ragdoll = 0, Tumble = "Flip", PushTime = 0.12 },
		Reaction = "Flinch",
		-- the beam is a line of stone spikes bursting out of the ground along it (look only)
	},
	-- Sinkhole + Orb (copied from BoulderRoll).
	SinkholeOrb = {
		DisplayName = "Sinkhole Orb",
		ShopDesc = "Throw a slow, big ball of dark sinking earth that explodes where it hits. Roots your target in place.",
		Icon = "🕳️",
		Category = "Attack",
		Form = "Bolt",
		Source = "BothHands",
		Pose = "Orb",
		Element = "Sinkhole",
		Effect = "Root",
		Roll = true, -- rolls along the ground instead of flying (its name). PLACEHOLDER (Q-W43)
		Cooldown = 8, -- PLACEHOLDER (W-029)
		Damage = 13, -- at the centre of the blast,. PLACEHOLDER
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		Speed = 45,
		Range = 110,
		HitRadius = 2.6,
		Explode = { Radius = 10, EdgeForce = 0.45 },
		Knockback = { Push = 55, Up = 35, Ragdoll = 1.5, Tumble = "Flip", PushTime = 0 },
		Reaction = "Flinch",
	},
	-- Sinkhole + Wall (copied from StoneWall).
	SinkholeWall = {
		DisplayName = "Sinkhole Wall",
		ShopDesc = "Raise a wall of dark sinking earth that stops spells and players. Roots your target in place.",
		Icon = "🕳️",
		Category = "Attack",
		Form = "Wall",
		Source = "Ground",
		Advance = { Speed = 16, Time = 1.2, Shove = 1.5, Up = 6, Damage = 6 }, -- W-039: slides forward, shoving people; W-040: hurts whoever it hits (once per cast). PLACEHOLDER (Q-W41)
		Crash = { Fall = 0.35, Reach = 9, Damage = 10, Push = 45, Up = 25, Ragdoll = 1, Tumble = "Flip" }, -- W-040: at the end it rears up and falls forward onto whoever is in front. PLACEHOLDER
		Pose = "Wall",
		Element = "Sinkhole",
		Effect = "Root",
		RiseHit = true,
		Cooldown = 9, -- PLACEHOLDER (W-029); counted from when the wall goes away
		Damage = 6, -- only on the rise. PLACEHOLDER
		WindUp = 0.35, -- PLACEHOLDER
		Duration = 5,
		Distance = 7,
		Width = 14,
		Height = 9,
		Thickness = 2,
		TouchRange = 1,
		EffectEvery = 1,
		Knockback = { Push = 20, Up = 20, Ragdoll = 1.2, Tumble = "Flip", PushTime = 0 },
		Reaction = "Flinch",
	},
	-- Sinkhole + Rain (copied from Rockfall).
	SinkholeRain = {
		DisplayName = "Sinkhole Rain",
		ShopDesc = "Dark sinking earth rains down on the spot you aim at after a warning. Roots your target in place.",
		Icon = "🕳️",
		Category = "Attack",
		Form = "Rain",
		Source = "RightFist", -- the fist raised, then hammered down (CastPose "Rockfall")
		Element = "Sinkhole",
		Effect = "Root",
		Cooldown = 10, -- PLACEHOLDER (W-029)
		Damage = 8, -- per rock,. PLACEHOLDER
		WindUp = 0.55, -- PLACEHOLDER (W-037)
		Range = 75,
		Warning = 0.9,
		Radius = 9,
		Drops = 5, -- big rocks
		DropGap = 0.2,
		FallTime = 0.5,
		DropRadius = 3.5,
		MaxHitsEach = 1, -- Launch knocks you down: the down-shield covers the rest
		Knockback = { Push = 20, Up = 10, Ragdoll = 1, Tumble = "Flip", PushTime = 0 },
		Reaction = "Flinch",
	},
	-- Sinkhole + Hook (copied from StoneFist).
	SinkholeHook = {
		DisplayName = "Sinkhole Hook",
		ShopDesc = "A whip of dark sinking earth grabs your target and pulls them to you. Roots your target in place.",
		Icon = "🕳️",
		Category = "Attack",
		Form = "Bolt",
		Source = "RightFist",
		Pose = "Hook",
		Element = "Sinkhole",
		Effect = "Root",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.25, -- charge time: seconds from the key to the release; a hit during it cancels the cast (W-037). PLACEHOLDER
		Damage = 7, -- PLACEHOLDER
		Speed = 140,
		Range = 60,
		HitRadius = 1.6,
		Pull = { StopAt = 5 }, -- pulled until this many studs in front of the caster
		Knockback = { Push = 75, Up = 4, Ragdoll = 0, Tumble = "Blast", PushTime = 0.4 }, -- pull speed; stays standing
		Reaction = "Flinch",
	},
	-- Sinkhole + Dash (copied from Burrow).
	SinkholeDash = {
		DisplayName = "Sinkhole Dash",
		ShopDesc = "Zip forward in a rush of dark sinking earth, hitting anyone in your path. Roots your target in place.",
		Icon = "🕳️",
		Category = "Attack",
		Form = "Dash",
		Source = "Feet",
		Pose = "Dash",
		Element = "Sinkhole",
		Effect = "Root",
		-- Combo Spells twist: you go underground and pop up under the aimed spot, launching anyone there.
		-- While underground you can't be hit. PLACEHOLDER numbers
		Burrow = { Range = 40, Time = 0.7, Radius = 6 },
		Cooldown = 9, -- PLACEHOLDER (W-029)
		Damage = 12, --. PLACEHOLDER
		WindUp = 0.25, -- PLACEHOLDER (W-037)
		Distance = 0,
		DashTime = 0.7,
		HitRadius = 0,
		Knockback = { Push = 15, Up = 30, Ragdoll = 1.25, Tumble = "Flip", PushTime = 0 },
		Reaction = "Flinch",
	},
	-- Crystal + Bolt (copied from StoneBullet).
	CrystalBolt = {
		DisplayName = "Crystal Bolt",
		ShopDesc = "Fire a fast bolt of glowing crystal. Every hit heals you a little.",
		Icon = "💎",
		Category = "Attack",
		Form = "Bolt",
		Source = "RightHand",
		Element = "Crystal",
		Effect = "Heal",
		Cooldown = 7, -- PLACEHOLDER (W-029)
		Damage = 11, -- PLACEHOLDER
		WindUp = 0.35, -- charge time: seconds from the key to the release; a hit during it cancels the cast (W-037). PLACEHOLDER
		Speed = 135, -- heavy: a little slower than a bolt
		Range = 160,
		HitRadius = 2.2,
		Knockback = { Push = 30, Up = 10, Ragdoll = 1, Tumble = "Flip", PushTime = 0 }, -- effect
		Reaction = "Flinch",
	},
	-- Crystal + Beam (copied from SpikeLine).
	CrystalBeam = {
		DisplayName = "Crystal Beam",
		ShopDesc = "Fire a beam of glowing crystal, held for a moment. Every hit heals you a little.",
		Icon = "💎",
		Category = "Attack",
		Form = "Beam",
		Source = "RightHand", -- a Beam: its hit line starts at the hand. Ground once its hit check follows the floor
		Pose = "Beam",
		Element = "Crystal",
		Effect = "Heal",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		Damage = 3, -- per tick,. PLACEHOLDER
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		BeamTime = 1.5, -- seconds the beam fires
		Ticks = 6, -- hits spread over BeamTime
		Range = 60,
		Radius = 1.4,
		Knockback = { Push = 18, Up = 2, Ragdoll = 0, Tumble = "Flip", PushTime = 0.12 },
		Reaction = "Flinch",
		-- the beam is a line of stone spikes bursting out of the ground along it (look only)
	},
	-- Crystal + Orb (copied from BoulderRoll).
	CrystalOrb = {
		DisplayName = "Crystal Orb",
		ShopDesc = "Throw a slow, big ball of glowing crystal that explodes where it hits. Every hit heals you a little.",
		Icon = "💎",
		Category = "Attack",
		Form = "Bolt",
		Source = "BothHands",
		Pose = "Orb",
		Element = "Crystal",
		Effect = "Heal",
		Roll = true, -- rolls along the ground instead of flying (its name). PLACEHOLDER (Q-W43)
		Cooldown = 8, -- PLACEHOLDER (W-029)
		Damage = 13, -- at the centre of the blast,. PLACEHOLDER
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		Speed = 45,
		Range = 110,
		HitRadius = 2.6,
		Explode = { Radius = 10, EdgeForce = 0.45 },
		Knockback = { Push = 55, Up = 35, Ragdoll = 1.5, Tumble = "Flip", PushTime = 0 },
		Reaction = "Flinch",
	},
	-- Crystal + Wall (copied from StoneWall).
	CrystalWall = {
		DisplayName = "Crystal Wall",
		ShopDesc = "Raise a wall of glowing crystal that stops spells and players. Every hit heals you a little.",
		Icon = "💎",
		Category = "Attack",
		Form = "Wall",
		Source = "Ground",
		Advance = { Speed = 16, Time = 1.2, Shove = 1.5, Up = 6, Damage = 6 }, -- W-039: slides forward, shoving people; W-040: hurts whoever it hits (once per cast). PLACEHOLDER (Q-W41)
		Crash = { Fall = 0.35, Reach = 9, Damage = 10, Push = 45, Up = 25, Ragdoll = 1, Tumble = "Flip" }, -- W-040: at the end it rears up and falls forward onto whoever is in front. PLACEHOLDER
		Pose = "Wall",
		Element = "Crystal",
		Effect = "Heal",
		RiseHit = true,
		Cooldown = 9, -- PLACEHOLDER (W-029); counted from when the wall goes away
		Damage = 6, -- only on the rise. PLACEHOLDER
		WindUp = 0.35, -- PLACEHOLDER
		Duration = 5,
		Distance = 7,
		Width = 14,
		Height = 9,
		Thickness = 2,
		TouchEffects = {}, -- (Heal is for the caster: touching gives nothing)
		TouchRange = 0,
		EffectEvery = 1,
		Knockback = { Push = 20, Up = 20, Ragdoll = 1.2, Tumble = "Flip", PushTime = 0 },
		Reaction = "Flinch",
	},
	-- Crystal + Rain (copied from Rockfall).
	CrystalRain = {
		DisplayName = "Crystal Rain",
		ShopDesc = "Glowing crystal rains down on the spot you aim at after a warning. Every hit heals you a little.",
		Icon = "💎",
		Category = "Attack",
		Form = "Rain",
		Source = "RightFist", -- the fist raised, then hammered down (CastPose "Rockfall")
		Element = "Crystal",
		Effect = "Heal",
		Cooldown = 10, -- PLACEHOLDER (W-029)
		Damage = 8, -- per rock,. PLACEHOLDER
		WindUp = 0.55, -- PLACEHOLDER (W-037)
		Range = 75,
		Warning = 0.9,
		Radius = 9,
		Drops = 5, -- big rocks
		DropGap = 0.2,
		FallTime = 0.5,
		DropRadius = 3.5,
		MaxHitsEach = 1, -- Launch knocks you down: the down-shield covers the rest
		Knockback = { Push = 20, Up = 10, Ragdoll = 1, Tumble = "Flip", PushTime = 0 },
		Reaction = "Flinch",
	},
	-- Crystal + Hook (copied from StoneFist).
	CrystalHook = {
		DisplayName = "Crystal Hook",
		ShopDesc = "A whip of glowing crystal grabs your target and pulls them to you. Every hit heals you a little.",
		Icon = "💎",
		Category = "Attack",
		Form = "Bolt",
		Source = "RightFist",
		Pose = "Hook",
		Element = "Crystal",
		Effect = "Heal",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.25, -- charge time: seconds from the key to the release; a hit during it cancels the cast (W-037). PLACEHOLDER
		Damage = 7, -- PLACEHOLDER
		Speed = 140,
		Range = 60,
		HitRadius = 1.6,
		Pull = { StopAt = 5 }, -- pulled until this many studs in front of the caster
		Knockback = { Push = 75, Up = 4, Ragdoll = 0, Tumble = "Blast", PushTime = 0.4 }, -- pull speed; stays standing
		Reaction = "Flinch",
	},
	-- Crystal + Dash (copied from Burrow).
	CrystalDash = {
		DisplayName = "Crystal Dash",
		ShopDesc = "Zip forward in a rush of glowing crystal, hitting anyone in your path. Every hit heals you a little.",
		Icon = "💎",
		Category = "Attack",
		Form = "Dash",
		Source = "Feet",
		Pose = "Dash",
		Element = "Crystal",
		Effect = "Heal",
		-- Combo Spells twist: you go underground and pop up under the aimed spot, launching anyone there.
		-- While underground you can't be hit. PLACEHOLDER numbers
		Burrow = { Range = 40, Time = 0.7, Radius = 6 },
		Cooldown = 9, -- PLACEHOLDER (W-029)
		Damage = 12, --. PLACEHOLDER
		WindUp = 0.25, -- PLACEHOLDER (W-037)
		Distance = 0,
		DashTime = 0.7,
		HitRadius = 0,
		Knockback = { Push = 15, Up = 30, Ragdoll = 1.25, Tumble = "Flip", PushTime = 0 },
		Reaction = "Flinch",
	},
	-- Ink + Bolt (copied from WaterBullet).
	InkBolt = {
		DisplayName = "Ink Bolt",
		ShopDesc = "Fire a fast bolt of black ink. Adds Blind and Slow.",
		Icon = "🖋️",
		Category = "Attack",
		Form = "Bolt",
		Source = "RightHand",
		Element = "Ink",
		Effect = "Blind",
		ExtraEffects = { "Slow" },
		Cooldown = 5, -- PLACEHOLDER (W-029)
		Damage = 10, -- PLACEHOLDER
		WindUp = 0.3, -- charge time: seconds from the key to the release; a hit during it cancels the cast (W-037). PLACEHOLDER
		Speed = 160,
		Range = 170,
		HitRadius = 2.2,
		Knockback = { Push = 35, Up = 3, Ragdoll = 0, Tumble = "Spin", PushTime = 0.2 }, -- a shove, stays up
		Reaction = "Stagger",
	},
	-- Ink + Slam (copied from WaveSlam).
	InkSlam = {
		DisplayName = "Ink Slam",
		ShopDesc = "Slam the ground and blast black ink all around you. Adds Blind and Slow.",
		Icon = "🖋️",
		Category = "Attack",
		Form = "Slam",
		Source = "Ground",
		Element = "Ink",
		Effect = "Blind",
		ExtraEffects = { "Slow" },
		Cooldown = 10, -- PLACEHOLDER (W-029)
		Damage = 11, -- PLACEHOLDER
		WindUp = 0.5, -- PLACEHOLDER
		HopSpeed = 38,
		Radius = 17,
		Knockback = { Push = 60, Up = 35, Ragdoll = 1.5, Tumble = "Spin", PushTime = 0 },
		Reaction = "Stagger",
		EdgeForce = 0.5,
	},
	-- Ink + Beam (copied from WaterJet).
	InkBeam = {
		DisplayName = "Ink Beam",
		ShopDesc = "Fire a beam of black ink, held for a moment. Adds Blind and Slow.",
		Icon = "🖋️",
		Category = "Attack",
		Form = "Beam",
		Source = "BothHands",
		Pose = "Beam",
		Element = "Ink",
		Effect = "Blind",
		ExtraEffects = { "Slow" },
		Cooldown = 9, -- PLACEHOLDER (W-029)
		Damage = 3, -- per tick,. PLACEHOLDER
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		BeamTime = 1.5, -- seconds the beam fires
		Ticks = 6, -- hits spread over BeamTime
		Range = 60,
		Radius = 1.4,
		Knockback = { Push = 22, Up = 2, Ragdoll = 0, Tumble = "Spin", PushTime = 0.12 },
		Reaction = "Stagger",
	},
	-- Ink + Orb (copied from DarkOrb).
	InkOrb = {
		DisplayName = "Ink Orb",
		ShopDesc = "Throw a slow, big ball of black ink that explodes where it hits. Adds Blind and Slow.",
		Icon = "🖋️",
		Category = "Attack",
		Form = "Bolt",
		Source = "RightHand",
		Pose = "Orb",
		Element = "Ink",
		Effect = "Blind",
		ExtraEffects = { "Slow" },
		Cooldown = 8, -- PLACEHOLDER (W-029)
		Damage = 12, -- at the centre of the blast,. PLACEHOLDER
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		Speed = 45,
		Range = 110,
		HitRadius = 2.6,
		Explode = { Radius = 10, EdgeForce = 0.45 },
		Knockback = { Push = 55, Up = 35, Ragdoll = 1.5, Tumble = "Blast", PushTime = 0 },
		Reaction = "Stagger",
	},
	-- Ink + Wall (copied from Waterfall).
	InkWall = {
		DisplayName = "Ink Wall",
		ShopDesc = "Raise a wall of black ink that stops spells and players. Adds Blind and Slow.",
		Icon = "🖋️",
		Category = "Attack",
		Form = "Wall",
		Source = "Ground",
		Advance = { Speed = 16, Time = 1.2, Shove = 1.5, Up = 6, Damage = 6 }, -- W-039: slides forward, shoving people; W-040: hurts whoever it hits (once per cast). PLACEHOLDER (Q-W41)
		Crash = { Fall = 0.35, Reach = 9, Damage = 10, Push = 45, Up = 25, Ragdoll = 1, Tumble = "Flip" }, -- W-040: at the end it rears up and falls forward onto whoever is in front. PLACEHOLDER
		Pose = "Wall",
		Element = "Ink",
		Effect = "Blind",
		ExtraEffects = { "Slow" },
		Solid = false, -- you can walk through it...
		TouchEffects = { "Blind", "Slow" }, -- ...but get blinded and slowed in the ink
		Douse = true, -- puts out Fire projectiles flying through it
		Cooldown = 9, -- PLACEHOLDER (W-029); counted from when the wall goes away
		Damage = 0,
		WindUp = 0.3, -- PLACEHOLDER
		Duration = 5,
		Distance = 7,
		Width = 14,
		Height = 10,
		Thickness = 2,
		TouchRange = 0.5,
		EffectEvery = 1,
	},
	-- Ink + Rain (copied from Downpour).
	InkRain = {
		DisplayName = "Ink Rain",
		ShopDesc = "Black ink rains down on the spot you aim at after a warning. Adds Blind and Slow.",
		Icon = "🖋️",
		Category = "Attack",
		Form = "Rain",
		Source = "BothHands", -- both arms raised to the cloud, then swept down (CastPose "Downpour")
		Element = "Ink",
		Effect = "Blind",
		ExtraEffects = { "Slow" },
		Cooldown = 9, -- PLACEHOLDER (W-029)
		Damage = 2, -- per heavy drop,. PLACEHOLDER
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		Range = 75,
		Warning = 0.7,
		Radius = 9,
		Drops = 18, -- heavy bursts of rain
		DropGap = 0.06,
		FallTime = 0.25,
		DropRadius = 3,
		MaxHitsEach = 4,
		Knockback = { Push = 4, Up = 0, Ragdoll = 0, Tumble = "Spin", PushTime = 0.08 },
		Reaction = "Stagger",
	},
	-- Ink + Hook (copied from WaterWhip).
	InkHook = {
		DisplayName = "Ink Hook",
		ShopDesc = "A whip of black ink grabs your target and pulls them to you. Adds Blind and Slow.",
		Icon = "🖋️",
		Category = "Attack",
		Form = "Bolt",
		Source = "RightHand",
		Pose = "Hook",
		Element = "Ink",
		Effect = "Blind",
		ExtraEffects = { "Slow" },
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.25, -- PLACEHOLDER
		Damage = 6, -- PLACEHOLDER
		Speed = 140,
		Range = 60,
		HitRadius = 1.6,
		Pull = { StopAt = 5 },
		Knockback = { Push = 75, Up = 4, Ragdoll = 0, Tumble = "Blast", PushTime = 0.4 },
		Reaction = "Stagger",
	},
	-- Ink + Dash (copied from WaveRide).
	InkDash = {
		DisplayName = "Ink Dash",
		ShopDesc = "Zip forward in a rush of black ink, hitting anyone in your path. Adds Blind and Slow.",
		Icon = "🖋️",
		Category = "Attack",
		Form = "Dash",
		Source = "Feet",
		Pose = "Dash",
		Element = "Ink",
		Effect = "Blind",
		ExtraEffects = { "Slow" },
		Cooldown = 7, -- PLACEHOLDER (W-029)
		Damage = 10, --. PLACEHOLDER
		WindUp = 0.2, -- PLACEHOLDER (W-037)
		Distance = 26,
		DashTime = 0.28,
		HitRadius = 4,
		Knockback = { Push = 50, Up = 25, Ragdoll = 1.25, Tumble = "Spin", PushTime = 0 },
		Reaction = "Stagger",
	},
	-- HealingSpring + Bolt (copied from WaterBullet).
	HealingSpringBolt = {
		DisplayName = "Healing Spring Bolt",
		ShopDesc = "Fire a fast bolt of healing spring water. Every hit heals you a little.",
		Icon = "⛲",
		Category = "Attack",
		Form = "Bolt",
		Source = "RightHand",
		Element = "HealingSpring",
		Effect = "Heal",
		Cooldown = 5, -- PLACEHOLDER (W-029)
		Damage = 10, -- PLACEHOLDER
		WindUp = 0.3, -- charge time: seconds from the key to the release; a hit during it cancels the cast (W-037). PLACEHOLDER
		Speed = 160,
		Range = 170,
		HitRadius = 2.2,
		Knockback = { Push = 35, Up = 3, Ragdoll = 0, Tumble = "Spin", PushTime = 0.2 }, -- a shove, stays up
		Reaction = "Soaked",
	},
	-- HealingSpring + Slam (copied from WaveSlam).
	HealingSpringSlam = {
		DisplayName = "Healing Spring Slam",
		ShopDesc = "Slam the ground and blast healing spring water all around you. Every hit heals you a little.",
		Icon = "⛲",
		Category = "Attack",
		Form = "Slam",
		Source = "Ground",
		Element = "HealingSpring",
		Effect = "Heal",
		Cooldown = 10, -- PLACEHOLDER (W-029)
		Damage = 11, -- PLACEHOLDER
		WindUp = 0.5, -- PLACEHOLDER
		HopSpeed = 38,
		Radius = 17,
		Knockback = { Push = 60, Up = 35, Ragdoll = 1.5, Tumble = "Spin", PushTime = 0 },
		Reaction = "Soaked",
		EdgeForce = 0.5,
	},
	-- HealingSpring + Beam (copied from WaterJet).
	HealingSpringBeam = {
		DisplayName = "Healing Spring Beam",
		ShopDesc = "Fire a beam of healing spring water, held for a moment. Every hit heals you a little.",
		Icon = "⛲",
		Category = "Attack",
		Form = "Beam",
		Source = "BothHands",
		Pose = "Beam",
		Element = "HealingSpring",
		Effect = "Heal",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		Damage = 3, -- per tick,. PLACEHOLDER
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		BeamTime = 1.5, -- seconds the beam fires
		Ticks = 6, -- hits spread over BeamTime
		Range = 60,
		Radius = 1.4,
		Knockback = { Push = 22, Up = 2, Ragdoll = 0, Tumble = "Spin", PushTime = 0.12 },
		Reaction = "Soaked",
	},
	-- HealingSpring + Orb (copied from StarOrb).
	HealingSpringOrb = {
		DisplayName = "Healing Spring Orb",
		ShopDesc = "Throw a slow, big ball of healing spring water that explodes where it hits. Every hit heals you a little.",
		Icon = "⛲",
		Category = "Attack",
		Form = "Bolt",
		Source = "BothHands", -- a small star cupped between both palms, then pushed off
		Pose = "Orb",
		Element = "HealingSpring",
		Effect = "Heal",
		Cooldown = 8, -- PLACEHOLDER (W-029)
		Damage = 12, -- at the centre of the blast,. PLACEHOLDER
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		Speed = 45,
		Range = 110,
		HitRadius = 2.6,
		Explode = { Radius = 10, EdgeForce = 0.45 },
		Knockback = { Push = 55, Up = 35, Ragdoll = 1.25, Tumble = "Blast", PushTime = 0 },
		Reaction = "Soaked",
	},
	-- HealingSpring + Wall (copied from Waterfall).
	HealingSpringWall = {
		DisplayName = "Healing Spring Wall",
		ShopDesc = "Raise a wall of healing spring water that stops spells and players. Every hit heals you a little.",
		Icon = "⛲",
		Category = "Attack",
		Form = "Wall",
		Source = "Ground",
		Advance = { Speed = 16, Time = 1.2, Shove = 1.5, Up = 6, Damage = 6 }, -- W-039: slides forward, shoving people; W-040: hurts whoever it hits (once per cast). PLACEHOLDER (Q-W41)
		Crash = { Fall = 0.35, Reach = 9, Damage = 10, Push = 45, Up = 25, Ragdoll = 1, Tumble = "Flip" }, -- W-040: at the end it rears up and falls forward onto whoever is in front. PLACEHOLDER
		Pose = "Wall",
		Element = "HealingSpring",
		Effect = "Heal",
		Solid = false, -- you can walk through it...
		TouchEffects = {}, -- (Heal is for the caster: touching gives nothing)
		Douse = true, -- puts out Fire projectiles flying through it
		Cooldown = 9, -- PLACEHOLDER (W-029); counted from when the wall goes away
		Damage = 0,
		WindUp = 0.3, -- PLACEHOLDER
		Duration = 5,
		Distance = 7,
		Width = 14,
		Height = 10,
		Thickness = 2,
		TouchRange = 0.5,
		EffectEvery = 1,
	},
	-- HealingSpring + Rain (copied from Downpour).
	HealingSpringRain = {
		DisplayName = "Healing Spring Rain",
		ShopDesc = "Healing spring water rains down on the spot you aim at after a warning. Every hit heals you a little.",
		Icon = "⛲",
		Category = "Attack",
		Form = "Rain",
		Source = "BothHands", -- both arms raised to the cloud, then swept down (CastPose "Downpour")
		Element = "HealingSpring",
		Effect = "Heal",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		Damage = 2, -- per heavy drop,. PLACEHOLDER
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		Range = 75,
		Warning = 0.7,
		Radius = 9,
		Drops = 18, -- heavy bursts of rain
		DropGap = 0.06,
		FallTime = 0.25,
		DropRadius = 3,
		MaxHitsEach = 4,
		Knockback = { Push = 4, Up = 0, Ragdoll = 0, Tumble = "Spin", PushTime = 0.08 },
		Reaction = "Soaked",
	},
	-- HealingSpring + Hook (copied from WaterWhip).
	HealingSpringHook = {
		DisplayName = "Healing Spring Hook",
		ShopDesc = "A whip of healing spring water grabs your target and pulls them to you. Every hit heals you a little.",
		Icon = "⛲",
		Category = "Attack",
		Form = "Bolt",
		Source = "RightHand",
		Pose = "Hook",
		Element = "HealingSpring",
		Effect = "Heal",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.25, -- PLACEHOLDER
		Damage = 6, -- PLACEHOLDER
		Speed = 140,
		Range = 60,
		HitRadius = 1.6,
		Pull = { StopAt = 5 },
		Knockback = { Push = 75, Up = 4, Ragdoll = 0, Tumble = "Blast", PushTime = 0.4 },
		Reaction = "Soaked",
	},
	-- HealingSpring + Dash (copied from WaveRide).
	HealingSpringDash = {
		DisplayName = "Healing Spring Dash",
		ShopDesc = "Zip forward in a rush of healing spring water, hitting anyone in your path. Every hit heals you a little.",
		Icon = "⛲",
		Category = "Attack",
		Form = "Dash",
		Source = "Feet",
		Pose = "Dash",
		Element = "HealingSpring",
		Effect = "Heal",
		Cooldown = 7, -- PLACEHOLDER (W-029)
		Damage = 10, --. PLACEHOLDER
		WindUp = 0.2, -- PLACEHOLDER (W-037)
		Distance = 26,
		DashTime = 0.28,
		HitRadius = 4,
		Knockback = { Push = 50, Up = 25, Ragdoll = 1.25, Tumble = "Spin", PushTime = 0 },
		Reaction = "Soaked",
	},
	-- Eclipse + Slam (copied from ShadowBurst).
	EclipseSlam = {
		DisplayName = "Eclipse Slam",
		ShopDesc = "Slam the ground and blast eclipse light and darkness all around you. Hits extra hard and adds Blind.",
		Icon = "🌘",
		Category = "Attack",
		Form = "Slam",
		Source = "Ground",
		Element = "Eclipse",
		Effect = "Blind",
		Cooldown = 10, -- PLACEHOLDER (W-029)
		Damage = 11, -- Eclipse: "big damage" (Rare Eclipse); how much more is not decided. PLACEHOLDER
		WindUp = 0.5, -- PLACEHOLDER (W-037)
		HopSpeed = 38,
		Radius = 17,
		Knockback = { Push = 50, Up = 35, Ragdoll = 1.25, Tumble = "Blast", PushTime = 0 },
		Reaction = "Stagger",
		EdgeForce = 0.5,
	},
	-- Eclipse + Beam (copied from VoidBeam).
	EclipseBeam = {
		DisplayName = "Eclipse Beam",
		ShopDesc = "Fire a beam of eclipse light and darkness, held for a moment. Hits extra hard and adds Blind.",
		Icon = "🌘",
		Category = "Attack",
		Form = "Beam",
		Source = "BothHands",
		Pose = "Beam",
		Element = "Eclipse",
		Effect = "Blind",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		Damage = 3, -- Eclipse: "big damage" (Rare Eclipse); how much more is not decided. PLACEHOLDER
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		BeamTime = 1.5,
		Ticks = 6,
		Range = 60,
		Radius = 1.4,
		Knockback = { Push = 16, Up = 2, Ragdoll = 0, Tumble = "Blast", PushTime = 0.12 },
		Reaction = "Stagger",
	},
	-- Eclipse + Wall (copied from ShadowVeil).
	EclipseWall = {
		DisplayName = "Eclipse Wall",
		ShopDesc = "Raise a wall of eclipse light and darkness that stops spells and players. Hits extra hard and adds Blind.",
		Icon = "🌘",
		Category = "Attack",
		Form = "Wall",
		Source = "Ground",
		Advance = { Speed = 16, Time = 1.2, Shove = 1.5, Up = 6, Damage = 6 }, -- W-039/W-040, like every wall. PLACEHOLDER (Q-W41)
		Crash = { Fall = 0.35, Reach = 9, Damage = 10, Push = 45, Up = 25, Ragdoll = 1, Tumble = "Flip" }, -- W-040: falls forward at the end. PLACEHOLDER
		Pose = "Wall",
		Element = "Eclipse",
		Effect = "Blind",
		Cooldown = 9, -- PLACEHOLDER (W-029); counted from when the wall goes away
		Damage = 0, -- Eclipse: "big damage" (Rare Eclipse); how much more is not decided. PLACEHOLDER
		WindUp = 0.3, -- PLACEHOLDER (W-037)
		Duration = 4,
		Distance = 7,
		Width = 14,
		Height = 9,
		Thickness = 1.2,
		TouchRange = 2,
		EffectEvery = 1,
	},
	-- Eclipse + Rain (copied from Nightfall).
	EclipseRain = {
		DisplayName = "Eclipse Rain",
		ShopDesc = "Eclipse light and darkness rains down on the spot you aim at after a warning. Hits extra hard and adds Blind.",
		Icon = "🌘",
		Category = "Attack",
		Form = "Rain",
		Source = "RightHand",
		Element = "Eclipse",
		Effect = "Blind",
		Cooldown = 10, -- PLACEHOLDER (W-029)
		Damage = 5, -- Eclipse: "big damage" (Rare Eclipse); how much more is not decided. PLACEHOLDER
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		Range = 75,
		Warning = 0.8, -- seconds the spot darkens before the first shard lands (so it can be dodged)
		Radius = 9,
		Drops = 8,
		DropGap = 0.09,
		FallTime = 0.25,
		DropRadius = 3.5,
		MaxHitsEach = 3,
		Knockback = { Push = 10, Up = 8, Ragdoll = 0, Tumble = "Blast", PushTime = 0.12 },
		Reaction = "Stagger",
	},
	-- Eclipse + Hook (copied from ShadowGrab).
	EclipseHook = {
		DisplayName = "Eclipse Hook",
		ShopDesc = "A whip of eclipse light and darkness grabs your target and pulls them to you. Hits extra hard and adds Blind.",
		Icon = "🌘",
		Category = "Attack",
		Form = "Bolt",
		Source = "RightHand",
		Pose = "Hook",
		Element = "Eclipse",
		Effect = "Blind",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.25, -- PLACEHOLDER (W-037)
		Damage = 6, -- Eclipse: "big damage" (Rare Eclipse); how much more is not decided. PLACEHOLDER
		Speed = 140,
		Range = 60,
		HitRadius = 1.6,
		Pull = { StopAt = 5 },
		Knockback = { Push = 75, Up = 4, Ragdoll = 0, Tumble = "Blast", PushTime = 0.4 },
		Reaction = "Stagger",
	},
	-- Eclipse + Dash (copied from ShadowStep).
	EclipseDash = {
		DisplayName = "Eclipse Dash",
		ShopDesc = "Zip forward in a rush of eclipse light and darkness, hitting anyone in your path. Hits extra hard and adds Blind.",
		Icon = "🌘",
		Category = "Attack",
		Form = "Dash",
		Source = "Feet",
		Pose = "Dash",
		Element = "Eclipse",
		Effect = "Blind",
		-- Combo Spells twist: "teleport forward and turn invisible for a moment". The caster sinks into shadow, is
		-- moved Step.Distance studs ahead at once (stopped short of walls), and stays invisible to everyone else for
		-- Step.Invisible s. Anyone within HitRadius of the line jumped over is hit (+ Blind), like any dash.
		-- Invisible = can't be seen, NOT can't be hit (the notes don't say; open question). PLACEHOLDER numbers
		Step = { Distance = 28, Invisible = 1.5 },
		Cooldown = 8, -- PLACEHOLDER (W-029)
		Damage = 8, -- Eclipse: "big damage" (Rare Eclipse); how much more is not decided. PLACEHOLDER
		WindUp = 0.2, -- PLACEHOLDER (W-037)
		Distance = 0, -- the body isn't pushed (it is moved at once by the server: Step)
		DashTime = 0.15, -- seconds the caster is gone between the two points
		HitRadius = 4,
		Knockback = { Push = 35, Up = 12, Ragdoll = 0, Tumble = "Roll", PushTime = 0.15 },
		Reaction = "Stagger",
	},
	-- ===== Epic batch 15 (2026-12-13): the 16 old Legendary recipe slots built as ordinary Epics (W-062: the new
	-- Legendaries come from Trials, not from normal pieces). Each copies its twin and takes its family's effect.
	-- Every number PLACEHOLDER. =====
	-- Frost + WaterClusterBomb twin (old Legendary slot "IceCluster").
	FrostClusterBomb = {
		DisplayName = "Ice Shard Bomb",
		ShopDesc = "Throw an icy ball that bursts into ice shards flying outward. Adds Slow.",
		Icon = "🧊",
		Category = "Attack",
		Form = "Bolt",
		Source = "RightHand",
		Pose = "ClusterBomb",
		Element = "Frost",
		Effect = "Slow",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		Damage = 11, -- PLACEHOLDER: the big blast (centre)
		Speed = 55,
		Range = 90,
		HitRadius = 2.2,
		Explode = { Radius = 8, EdgeForce = 0.5 }, -- PLACEHOLDER
		Cluster = {
			Count = 10,
			Speed = 75,
			Range = 24,
			HitRadius = 0.9,
			Rise = 0.12,
			Damage = 4,
			MaxHitsEach = 2,
			Knock = { Push = 16, Up = 8, Ragdoll = 0, Tumble = "Blast", PushTime = 0.1 },
		}, -- PLACEHOLDER
		Knockback = { Push = 45, Up = 35, Ragdoll = 1.25, Tumble = "Blast", PushTime = 0 },
		Reaction = "Stagger",
	},
	-- Fire + EarthComet twin (old Legendary slot "PhoenixDive").
	FireComet = {
		DisplayName = "Fireball Dash",
		ShopDesc = "Fly forward as a blazing fireball and explode where you land. Adds Burn.",
		Icon = "🔥",
		Category = "Attack",
		Form = "Dash",
		Source = "Feet",
		Pose = "Comet",
		Element = "Fire",
		Effect = "Burn",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.35, -- PLACEHOLDER (W-037)
		Damage = 14, -- PLACEHOLDER: the blast
		Distance = 34, -- PLACEHOLDER
		DashTime = 0.38, -- PLACEHOLDER
		HitRadius = 4,
		Comet = { Radius = 10, EdgeForce = 0.45 }, -- PLACEHOLDER
		Knockback = { Push = 55, Up = 50, Ragdoll = 1.5, Tumble = "Flip", PushTime = 0 },
		Reaction = "Burn",
	},
	-- Earth + LightningFortress twin (old Legendary slot "StoneFortress").
	EarthFortress = {
		DisplayName = "Rock Fortress",
		ShopDesc = "Rock walls rise in a ring around you, then burst outward in a spray of stones.",
		Icon = "🪨",
		Category = "Attack",
		Form = "Fortress",
		Source = "Ground",
		Pose = "Fortress",
		Element = "Earth",
		Effect = "Launch",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		Damage = 0,
		Count = 6,
		StartRadius = 4,
		Radius = 10,
		Height = 8,
		Thickness = 1.2,
		Duration = 4, -- PLACEHOLDER
		Advance = { Time = 0.35, Push = 45, Up = 10, Damage = 8 }, -- PLACEHOLDER
		Crash = { Fall = 0.35, Reach = 8, Damage = 10, Push = 45, Up = 25, Ragdoll = 1, Tumble = "Flip" }, -- PLACEHOLDER
		Cluster = {
			Count = 12,
			Speed = 80,
			Range = 26,
			HitRadius = 0.9,
			Rise = 0.05,
			Damage = 4,
			MaxHitsEach = 2,
			Knock = { Push = 16, Up = 8, Ragdoll = 0, Tumble = "Blast", PushTime = 0.1 },
		}, -- PLACEHOLDER
	},
	-- Earth + LightningLeapSlam twin (old Legendary slot "EarthshatterLeap").
	EarthLeapSlam = {
		DisplayName = "Boulder Leap",
		ShopDesc = "Jump high and crash down, cracking the ground and sending stone spikes racing ahead.",
		Icon = "🪨",
		Category = "Attack",
		Form = "LeapSlam",
		Source = "Ground",
		Pose = "LeapSlam",
		Element = "Earth",
		Effect = "Launch",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.4, -- PLACEHOLDER (W-037)
		Damage = 16, -- PLACEHOLDER
		Range = 45, -- PLACEHOLDER
		LeapTime = 0.8, -- PLACEHOLDER
		LeapHeight = 17, -- PLACEHOLDER
		Busy = 0.8, -- = LeapTime
		Radius = 12, -- PLACEHOLDER
		EdgeForce = 0.5,
		Spikes = {
			Start = 5,
			Spacing = 4.5,
			Count = 6,
			Delay = 0.15,
			Gap = 0.07,
			Reach = 3,
			Damage = 6,
			Knock = { Push = 8, Up = 28, Ragdoll = 1, Tumble = "Flip", PushTime = 0 },
		}, -- PLACEHOLDER
		Knockback = { Push = 50, Up = 65, Ragdoll = 1.75, Tumble = "Flip", PushTime = 0 },
		Reaction = "Flinch",
	},
	-- Lightning + EarthRapidFire twin (old Legendary slot "MachineZap").
	LightningRapidFire = {
		DisplayName = "Thunder Barrage",
		ShopDesc = "Fire a rapid stream of lightning bolts. Adds Shock.",
		Icon = "⚡",
		Category = "Attack",
		Form = "Bolt",
		Source = "BothHands",
		Pose = "RapidFire",
		Element = "Lightning",
		Effect = "Shock",
		Cooldown = 8, -- PLACEHOLDER (W-029)
		WindUp = 0.3, -- PLACEHOLDER (W-037)
		Damage = 3, -- PLACEHOLDER: per small icicle
		Speed = 170,
		Range = 120,
		HitRadius = 1.0,
		Burst = {
			Count = 8,
			Gap = 0.09,
			Spread = 3,
			Finisher = {
				Pause = 0.18,
				Damage = 9,
				HitRadius = 1.8,
				Knock = { Push = 50, Up = 26, Ragdoll = 1.25, Tumble = "Blast", PushTime = 0 },
			},
		}, -- PLACEHOLDER
		Busy = 0.81, -- = (Count - 1) * Gap + Finisher.Pause
		Knockback = { Push = 10, Up = 3, Ragdoll = 0, Tumble = "Blast", PushTime = 0.08 },
		Reaction = "Shock",
	},
	-- Light + EarthCrush twin (old Legendary slot "SolarCrush").
	LightCrush = {
		DisplayName = "Holy Crush",
		ShopDesc = "Pull everyone nearby in, then slam the ground in a burst of holy light. Every hit heals you a little.",
		Icon = "✨",
		Category = "Attack",
		Form = "Crush",
		Source = "BothHands",
		Pose = "Crush",
		Element = "Light",
		Effect = "Heal",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.4, -- PLACEHOLDER (W-037)
		Damage = 15, -- PLACEHOLDER
		Pull = { Radius = 20, Time = 0.45, StopAt = 3.5, Up = 6 },
		Busy = 0.45,
		Radius = 9,
		EdgeForce = 0.6,
		Knockback = { Push = 35, Up = 70, Ragdoll = 1.5, Tumble = "Flip", PushTime = 0 },
		Reaction = "Stagger",
	},
	-- Water + FrostVortex twin (old Legendary slot "Whirlpool").
	WaterVortex = {
		DisplayName = "Water Vortex",
		ShopDesc = "Throw a swirling ball of water that pulls everyone in, then bursts and leaves a puddle. Adds Soaked.",
		Icon = "💧",
		Category = "Attack",
		Form = "Vortex",
		Source = "RightHand",
		Pose = "Vortex",
		Element = "Water",
		Effect = "Soaked",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.4, -- PLACEHOLDER (W-037)
		Damage = 3, -- PLACEHOLDER: every DamageEvery s in the core
		Speed = 35,
		Range = 45,
		HitRadius = 1.5,
		Duration = 2.5, -- PLACEHOLDER
		PullRadius = 16,
		CoreRadius = 3.5,
		PullSpeed = 18,
		Swirl = 0.45,
		DamageEvery = 0.5,
		Crater = { Radius = 7, Duration = 3, TickEvery = 0.5, TickEffect = "Soaked" }, -- PLACEHOLDER
		Knockback = { Push = 8, Up = 2, Ragdoll = 0, Tumble = "Blast", PushTime = 0.1 },
		Reaction = "Soaked",
	},
	-- Shadow + WaterGrapple twin (old Legendary slot "ShadowGrapple").
	ShadowGrapple = {
		DisplayName = "Shadow Grapple",
		ShopDesc = "Throw a hook of darkness, pull yourself to it and land in a burst of shadow. Adds Blind.",
		Icon = "🌑",
		Category = "Attack",
		Form = "Grapple",
		Source = "RightHand",
		Pose = "Grapple",
		Element = "Shadow",
		Effect = "Blind",
		Cooldown = 8, -- PLACEHOLDER (W-029)
		WindUp = 0.25, -- PLACEHOLDER (W-037)
		Damage = 8, -- PLACEHOLDER
		Range = 50,
		HitRadius = 3.5,
		Busy = 1,
		Grapple = {
			HookSpeed = 160,
			StopShort = 2.5,
			StandHeight = 3,
			PullSpeed = 70,
			MinPullTime = 0.15,
			MaxPullTime = 0.7,
			Carry = 0.25,
		},
		ArriveBlast = {
			Radius = 8,
			Damage = 9,
			EdgeForce = 0.5,
			Knock = { Push = 40, Up = 35, Ragdoll = 1, Tumble = "Blast", PushTime = 0 },
		}, -- PLACEHOLDER
		Knockback = { Push = 40, Up = 20, Ragdoll = 0, Tumble = "Roll", PushTime = 0.2 },
		Reaction = "Stagger",
	},
	-- Firestorm + BlazeOrb twin (old Legendary slot "FireTornado").
	FirestormOrb = {
		DisplayName = "Firestorm Orb",
		ShopDesc = "Throw a slow, big ball of fire wind that explodes where it hits. Adds Burn and knockback.",
		Icon = "🔥",
		Category = "Attack",
		Form = "Bolt",
		Source = "RightHand",
		Pose = "Orb",
		Element = "Firestorm",
		Effect = "Knockback",
		ExtraEffects = { "Burn" },
		Cooldown = 8, -- PLACEHOLDER (W-029)
		Damage = 12, -- at the centre of the blast,. PLACEHOLDER
		WindUp = 0.45, -- charge time: seconds from the key to the release; a hit during it cancels the cast (W-037). PLACEHOLDER
		Speed = 45,
		Range = 110,
		HitRadius = 2.6,
		Explode = { Radius = 10, EdgeForce = 0.45 },
		Knockback = { Push = 60, Up = 40, Ragdoll = 1.5, Tumble = "Blast", PushTime = 0 },
		Reaction = "Burn",
	},
	-- Lava + MeteorShower twin (old Legendary slot "Meteor").
	LavaRain = {
		DisplayName = "Lava Rain",
		ShopDesc = "Burning lava rocks rain down on the spot you aim at after a warning. Adds a strong Burn.",
		Icon = "🌋",
		Category = "Attack",
		Form = "Rain",
		Source = "RightHand", -- a fireball held up and hurled into the sky (CastPose "MeteorShower")
		Element = "Lava",
		Effect = "StrongBurn",
		Cooldown = 10, -- PLACEHOLDER (W-029)
		Damage = 7, -- per meteor,. PLACEHOLDER
		WindUp = 0.5, -- PLACEHOLDER (W-037)
		Range = 75,
		Warning = 0.9, -- seconds of warning before the first meteor lands (PLACEHOLDER)
		Radius = 10,
		Drops = 6, -- meteors
		DropGap = 0.16,
		FallTime = 0.45, -- they come in slanted from high up
		DropRadius = 4,
		MaxHitsEach = 2,
		Knockback = { Push = 18, Up = 14, Ragdoll = 0, Tumble = "Blast", PushTime = 0.15 },
		Reaction = "Burn",
	},
	-- Blizzard + Hailstorm twin (old Legendary slot "Avalanche").
	BlizzardRain = {
		DisplayName = "Blizzard Rain",
		ShopDesc = "A blizzard of snow and ice crashes down on the spot you aim at after a warning. Slows a lot.",
		Icon = "🌨️",
		Category = "Attack",
		Form = "Rain",
		Source = "RightHand", -- the palm raised to the sky (CastPose "Hailstorm")
		Element = "Blizzard",
		Effect = "StrongSlow",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		Damage = 3, -- per hailstone,. PLACEHOLDER
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		Range = 75,
		Warning = 0.7,
		Radius = 9,
		Drops = 14, -- many small stones
		DropGap = 0.06,
		FallTime = 0.3,
		DropRadius = 2.8,
		MaxHitsEach = 4,
		Knockback = { Push = 6, Up = 4, Ragdoll = 0, Tumble = "Blast", PushTime = 0.08 },
		Reaction = "Frozen",
	},
	-- Freeze + IceWall twin (old Legendary slot "IcePrison").
	FreezeWall = {
		DisplayName = "Freeze Wall",
		ShopDesc = "Raise a wall of freezing water that stops spells and players. Adds Freeze.",
		Icon = "🧊",
		Category = "Attack",
		Form = "Wall",
		Source = "Ground",
		Advance = { Speed = 16, Time = 1.2, Shove = 1.5, Up = 6, Damage = 6 }, -- W-039: slides forward, shoving people; W-040: hurts whoever it hits (once per cast). PLACEHOLDER (Q-W41)
		Crash = { Fall = 0.15, Burst = 10, Damage = 12, Push = 30, Up = 20, Ragdoll = 0, Tumble = "Blast" }, -- W-040: at the end it cracks and explodes, hurting and freezing everyone within Burst studs. PLACEHOLDER
		Pose = "Wall",
		Element = "Freeze",
		Effect = "Freeze",
		Cooldown = 9, -- PLACEHOLDER (W-029); counted from when the wall goes away
		Damage = 0,
		WindUp = 0.3, -- charge time: seconds from the key to the release; a hit during it cancels the cast (W-037). PLACEHOLDER
		Duration = 5, -- ice lasts a little longer than fire
		Distance = 7,
		Width = 14,
		Height = 9,
		Thickness = 1.6,
		TouchRange = 2,
		EffectEvery = 1, -- (a frozen player can't be frozen again until Effects.Freeze.Immune has passed)
	},
	-- Magnet + BallLightning twin (old Legendary slot "MagnetOrb").
	MagnetOrb = {
		DisplayName = "Magnet Orb",
		ShopDesc = "Throw a slow, big magnetic ball that explodes where it hits and pulls players in.",
		Icon = "🧲",
		Category = "Attack",
		Form = "Bolt",
		Source = "RightHand",
		Pose = "Orb",
		Element = "Magnet",
		Effect = "Pull",
		Cooldown = 9, -- PLACEHOLDER (W-029)
		Damage = 12, -- at the centre of the blast,. PLACEHOLDER
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		Speed = 32, -- slow, so it has time to zap people on the way
		Range = 100,
		HitRadius = 2.6,
		Explode = { Radius = 10, EdgeForce = 0.45 },
		Knockback = { Push = 50, Up = 30, Ragdoll = 1.25, Tumble = "Blast", PushTime = 0 },
		Reaction = "Shock",
		-- Combo Spells twist: "zaps players it passes near": a bolt leaps to the nearest body within Reach every
		-- Every s (each body at most every Again s), for Damage. PLACEHOLDER
		Zap = {
			Every = 0.35,
			Reach = 12,
			Again = 0.9,
			Damage = 4,
			Knock = { Push = 12, Up = 6, Ragdoll = 0, Tumble = "Blast", PushTime = 0.1 },
		},
	},
	-- ChainShock + LightningStrikes twin (old Legendary slot "Thunderstorm").
	ChainShockRain = {
		DisplayName = "Chain Shock Rain",
		ShopDesc = "Lightning strikes the spot you aim at after a warning and jumps between players. Adds Shock.",
		Icon = "🔗",
		Category = "Attack",
		Form = "Rain",
		Source = "RightHand", -- the open hand raised to the storm, then chopped down (CastPose "LightningStrikes")
		Element = "ChainShock",
		Effect = "Shock",
		Cooldown = 10, -- PLACEHOLDER (W-029)
		Damage = 7, -- per strike,. PLACEHOLDER
		WindUp = 0.5, -- PLACEHOLDER (W-037)
		Range = 75,
		Warning = 0.8,
		Radius = 9,
		Drops = 5, -- strikes
		DropGap = 0.18,
		FallTime = 0.05, -- lightning: near instant
		DropRadius = 3.5,
		MaxHitsEach = 2,
		Knockback = { Push = 20, Up = 10, Ragdoll = 0, Tumble = "Blast", PushTime = 0.12 },
		Reaction = "Shock",
	},
	-- Hurricane + WindOrb twin (old Legendary slot "Waterspout").
	HurricaneOrb = {
		DisplayName = "Hurricane Orb",
		ShopDesc = "Throw a slow, big ball of storm water that explodes where it hits. Adds Soaked and knockback.",
		Icon = "🌀",
		Category = "Attack",
		Form = "Bolt",
		Source = "RightHand",
		Pose = "Orb",
		Element = "Hurricane",
		Effect = "Knockback",
		ExtraEffects = { "Soaked" },
		Cooldown = 9, -- PLACEHOLDER (W-029)
		WindUp = 0.45, -- PLACEHOLDER
		Damage = 6, -- once, when it catches you. PLACEHOLDER
		Speed = 28, -- slow: a small tornado drifting across the ground
		Range = 50,
		HitRadius = 2.6, -- (only walls and the ground stop it)
		-- catches everyone it touches and carries them along, W-040: limp (ragdolled) and spinning round the funnel
		Carry = { Radius = 4.5, Pull = 6, Lift = 6, Orbit = 2.5, Spin = 14, Rise = 5 },
		Knockback = { Push = 40, Up = 30, Ragdoll = 1, Tumble = "Spin", PushTime = 0 }, -- thrown out at the end
		Reaction = "Soaked",
	},
	-- Eclipse + DarkOrb twin (old Legendary slot "BlackHole").
	EclipseOrb = {
		DisplayName = "Eclipse Orb",
		ShopDesc = "Throw a slow, big ball of eclipse light and darkness that explodes where it hits. Adds Blind.",
		Icon = "🌘",
		Category = "Attack",
		Form = "Bolt",
		Source = "RightHand",
		Pose = "Orb",
		Element = "Eclipse",
		Effect = "Blind",
		Cooldown = 8, -- PLACEHOLDER (W-029)
		Damage = 12, -- at the centre of the blast,. PLACEHOLDER
		WindUp = 0.45, -- PLACEHOLDER (W-037)
		Speed = 45,
		Range = 110,
		HitRadius = 2.6,
		Explode = { Radius = 10, EdgeForce = 0.45 },
		Knockback = { Push = 55, Up = 35, Ragdoll = 1.5, Tumble = "Blast", PushTime = 0 },
		Reaction = "Stagger",
	},
}

-- Where a spell is fired from, per Source, relative to the caster's root turned toward the aim: right, up,
-- forward(-). Used by the server for hits and by the caster's client for its prediction, so they match
-- (src/shared/Modules/CastPoint.luau). Measured on the R15 body at the release of the cast poses
-- (client/CastPose.luau), so they sit where the hand/fist really is when the spell leaves it.
Spells.SourceOffsets = {
	RightHand = CFrame.new(0.7, 0.5, -2.8), -- PLACEHOLDER: palm of the arm thrown forward
	BothHands = CFrame.new(0, 0.3, -2.6), -- PLACEHOLDER: between both palms pushed forward
	RightFist = CFrame.new(0.3, 0.2, -2.6), -- PLACEHOLDER: knuckles of a straight punch
	Chest = CFrame.new(0, 0.2, -1.4), -- PLACEHOLDER
	Ground = CFrame.new(0, -2.5, -2), -- PLACEHOLDER: just above the floor in front
	Feet = CFrame.new(0, -2.5, 0), -- PLACEHOLDER: just above the floor under the caster
	Weapon = CFrame.new(0.7, 0.5, -3.4), -- PLACEHOLDER: reserved for conjured weapons
}
-- DEPRECATED (wands removed, W-042): use SourceOffsets / CastPoint. Kept so older code still runs.
Spells.CastOrigin = Spells.SourceOffsets.RightHand

-- Spells every player starts with (W-005).
Spells.Starters = { "Punch", "WindGust", "ForceSlam", "Block" } -- (owned through Config.Shop.StarterElements)

return Spells
