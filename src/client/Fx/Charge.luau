-- The charge at the wand before every attack spell (W-037). Drawn on every screen for every wizard.
-- In plain words: the spell is *born* at the wand tip. It starts as a speck, energy is pulled into it from all
-- around, rings of light spin around it and tighten, and it swells to full size right as the spell is released
-- (KB "Spell VFX": long readable charge, tiny instant release). The element adds its own detail (embers, frost,
-- sparks, droplets, pebbles lifting off the ground, swirling air). Heavy spells also gather on the ground.
-- If a hit cancels the cast, the charge sputters out instead: the core collapses, sparks drop, a puff of smoke.

local RunService = game:GetService("RunService")

local Common = require(script.Parent.Common)
local Mesh = require(script.Parent.Mesh)

local Charge = {}

-- how big the charge gets (studs across at full charge), by Form; Orb overrides by its Look
local SIZE = {
	Bolt = 1.1,
	Orb = 2.2,
	Push = 1.3,
	Slam = 1.8,
	Stream = 1.2,
	Pillar = 1.4,
	Wall = 1.4,
	Zap = 1,
	Beam = 1.8,
	Dash = 0.9,
}
local GROUND = { Slam = true, Pillar = true, Wall = true }

type Active = { stop: (cancelled: boolean) -> () }
local active: { [Model]: Active } = {}

-- Spells that draw their own charge (overhaul 2026-12-09): module.charge(data, windUp) -> { stop(cancelled) }?
local OWN = {
	Fireball = require(script.Parent.Fireball), -- the fireball forms in the open palm
	-- Frost (Phase C): crystals form on the palm / frost at the feet; Freeze Ray draws its own (returns nil)
	IceShards = require(script.Parent.IceShards),
	IceSpear = require(script.Parent.IceSpear),
	FrostOrb = require(script.Parent.FrostOrb),
	IceChain = require(script.Parent.IceChain),
	IceWall = require(script.Parent.IceWall),
	FreezeRay = require(script.Parent.FreezeRay),
	IceSlide = require(script.Parent.IceSlide),
	-- Arcane (Phase C): each draws its own charge at its Source; ForceSlam's is drawn by Slam.charge
	ArcaneBolt = require(script.Parent.ArcaneBolt),
	ArcaneOrb = require(script.Parent.ArcaneOrb),
	ArcaneHook = require(script.Parent.ArcaneHook),
	ArcaneBeam = require(script.Parent.ArcaneBeam),
	ArcaneRain = require(script.Parent.ArcaneRain),
	ArcaneWall = require(script.Parent.ArcaneWall),
	ArcaneDash = require(script.Parent.ArcaneDash),
	ForceSlam = require(script.Parent.Arcane).NoCharge,
	ShadowCloud = require(script.Parent.Shadow),
	Flash = require(script.Parent.Light),
	-- Lightning (Phase C): current gathers in the palm (Shock.palm); the fence and the dash at their Source
	Zap = require(script.Parent.Zap),
	Thunderbolt = require(script.Parent.Thunderbolt),
	BallLightning = require(script.Parent.BallLightning),
	ShockWhip = require(script.Parent.ShockWhip),
	LightningBeam = require(script.Parent.LightningBeam),
	ElectricFence = require(script.Parent.ElectricFence),
	LightningDash = require(script.Parent.LightningDash),
	-- Fire (Phase C): fire catches at each spell's Source (palm, both palms, ground, feet)
	FlameBurst = require(script.Parent.Flame),
	BlazeOrb = require(script.Parent.BlazeOrb),
	FireWhip = require(script.Parent.FireWhip),
	FlameBeam = require(script.Parent.FlameBeam),
	FlameRing = require(script.Parent.FlameRing), -- also called by Slam.charge: it returns the same charge
	FireWall = require(script.Parent.FireWall),
	BlazeDash = require(script.Parent.BlazeDash),
	-- Wind (Phase C): air gathers at each spell's Source; Jet Stream draws its own (returns nil), Cyclone Slam's
	-- is drawn here only (its Slam.charge call returns nil)
	WindGust = require(script.Parent.Gust),
	AirBlast = require(script.Parent.AirBlast),
	GaleLasso = require(script.Parent.GaleLasso),
	WindOrb = require(script.Parent.WindOrb),
	WindWall = require(script.Parent.WindWall),
	CycloneSlam = require(script.Parent.CycloneSlam),
	JetStream = require(script.Parent.JetStream),
	GaleDash = require(script.Parent.GaleDash),
	-- Water (Phase C): water gathers at each spell's Source (Water.orb in the palm / both hands, welling up out
	-- of the ground for the wall and the dash); Wave Slam's is drawn here only (its Slam.charge call returns nil)
	Splash = require(script.Parent.Splash),
	WaterBullet = require(script.Parent.WaterBullet),
	Bubble = require(script.Parent.Bubble),
	WaterWhip = require(script.Parent.WaterWhip),
	WaterJet = require(script.Parent.WaterJet),
	Waterfall = require(script.Parent.Waterfall),
	WaveSlam = require(script.Parent.WaveSlam),
	WaveRide = require(script.Parent.WaveRide),
	-- Earth (Phase C): molten gold gathers in the hand / both hands, or molten cracks and lifted stones at the
	-- feet (Earth.groundCharge); Earthquake's is drawn by Slam.charge
	RockPillar = require(script.Parent.RockPillar),
	StoneBullet = require(script.Parent.StoneBullet),
	StoneFist = require(script.Parent.StoneFist),
	StoneWall = require(script.Parent.StoneWall),
	SpikeLine = require(script.Parent.SpikeLine),
	BoulderRoll = require(script.Parent.BoulderRoll),
	Burrow = require(script.Parent.Burrow),
	Earthquake = require(script.Parent.Earth).NoCharge,
	-- Shadow (Phase E): darkness gathers at each spell's Source (Fx/Void.luau knot / rift); Shadow Burst's is also
	-- called by Slam.charge: it returns the same charge
	ShadowBolt = require(script.Parent.ShadowBolt),
	ShadowBurst = require(script.Parent.ShadowBurst),
	VoidBeam = require(script.Parent.VoidBeam),
	DarkOrb = require(script.Parent.DarkOrb),
	ShadowVeil = require(script.Parent.ShadowVeil),
	Nightfall = require(script.Parent.Nightfall),
	ShadowGrab = require(script.Parent.ShadowGrab),
	ShadowStep = require(script.Parent.ShadowStep),
	-- Phase E, the Rain column: each element's own charge at its Source, then a call into the sky
	MeteorShower = require(script.Parent.MeteorShower),
	Hailstorm = require(script.Parent.Hailstorm),
	LightningStrikes = require(script.Parent.LightningStrikes),
	Downdraft = require(script.Parent.Downdraft),
	Rockfall = require(script.Parent.Rockfall),
	Downpour = require(script.Parent.Downpour),
	-- Light (Phase E): a small sun forms at each spell's Source (Radiance.charge); the bow of light for Light
	-- Arrow, the line of light for the barrier; Radiant Slam's also called by Slam.charge (same charge returned)
	LightArrow = require(script.Parent.LightArrow),
	RadiantSlam = require(script.Parent.RadiantSlam),
	Sunray = require(script.Parent.Sunray),
	StarOrb = require(script.Parent.StarOrb),
	LightBarrier = require(script.Parent.LightBarrier),
	Starfall = require(script.Parent.Starfall),
	LightTether = require(script.Parent.LightTether),
	Blink = require(script.Parent.Blink),
	-- Rare Reactions Earth / Water / Shadow / Light (Phase E wave 2): mud scooped into both hands, cracks at the
	-- feet (Sinkhole, Crystal + a quartz growing), an ink glob on the palm, water leaping up off the ground, a
	-- dark sun between the raised hands
	Mud = require(script.Parent.Mud),
	Sinkhole = require(script.Parent.Sinkhole),
	Crystal = require(script.Parent.Crystal),
	Ink = require(script.Parent.Ink),
	HealingSpring = require(script.Parent.HealingSpring),
	Eclipse = require(script.Parent.Eclipse),
	-- Rare Reactions Frost (Phase E wave 2): a quartz cluster / a prism crystal growing on the palm, a snow knot
	-- whirled between the raised hands, frost spreading from the palms on the ground, a ball of water freezing
	-- between both hands (Freeze's look is FreezeBlock: Fx/Freeze is the status), a dark cold breath at the mouth
	CrystalShock = require(script.Parent.CrystalShock),
	Blizzard = require(script.Parent.Blizzard),
	Glacier = require(script.Parent.Glacier),
	Freeze = require(script.Parent.FreezeBlock),
	Frostbite = require(script.Parent.Frostbite),
	Prism = require(script.Parent.Prism),
	-- Rare Reactions Fire (Phase E wave 2): fire and frost meeting in a steam knot between the palms, a plasma
	-- ball in the palm, a fire whirl round the body (Firestorm, also called by Slam.charge: same charge returned),
	-- molten rock welling up between the hands, steam and droplets drawn into the palm (Geyser), black fire in
	-- the palm, a small sun at the chest (staged)
	Steam = require(script.Parent.Steam),
	Plasma = require(script.Parent.Plasma),
	Firestorm = require(script.Parent.Firestorm),
	Lava = require(script.Parent.Lava),
	Geyser = require(script.Parent.Geyser),
	DarkFlame = require(script.Parent.DarkFlame),
	SolarFlare = require(script.Parent.SolarFlare),
	-- Rare Techniques 8-14 (Phase E wave 2, Arcane): energy gathering at the feet (Fx/TechniqueFx.groundCharge) for
	-- Fissure, Fortress, Leap Slam and Ram; a rune bomb / a crystal emitter forming in the palm; a charge between
	-- both outstretched hands for Crush
	Fissure = require(script.Parent.Fissure),
	BounceBomb = require(script.Parent.BounceBomb),
	Fortress = require(script.Parent.Fortress),
	LeapSlam = require(script.Parent.LeapSlam),
	Crush = require(script.Parent.Crush),
	Ram = require(script.Parent.Ram),
	LaserOrb = require(script.Parent.LaserOrb),
	-- Rare Techniques 22-28 (Phase E wave 2, Arcane): a knot at the chest with rings closing round the body (Rolling
	-- Orb), a palm knot for the hand casts (Cage, Sky Lift), plus a rune line where the wall will rise (Pin), the
	-- grappling claw forming on the palm (Grapple), energy at the feet with a rune line (Bulldozer) or a rune
	-- opening in the sky (Bomber Run)
	RollingOrb = require(script.Parent.RollingOrb),
	Cage = require(script.Parent.Cage),
	Pin = require(script.Parent.Pin),
	Bulldozer = require(script.Parent.Bulldozer),
	SkyLift = require(script.Parent.SkyLift),
	BomberRun = require(script.Parent.BomberRun),
	Grapple = require(script.Parent.Grapple),
	-- Rare Techniques 1-7 (Phase E wave 2, Arcane): a crystal shell condensing between both palms (Mortar), a
	-- spinning rune barrel (Rapid Fire), bomblets circling a palm heart (Cluster Bomb), energy at the feet with the
	-- tower's rune ahead (Turret), a fan of darts loading behind the hand (Volley), a harpoon head forming on the
	-- palm (Harpoon), energy at the feet and a glow round the body (Comet)
	Mortar = require(script.Parent.Mortar),
	RapidFire = require(script.Parent.RapidFire),
	ClusterBomb = require(script.Parent.ClusterBomb),
	Turret = require(script.Parent.Turret),
	Volley = require(script.Parent.Volley),
	Harpoon = require(script.Parent.Harpoon),
	Comet = require(script.Parent.Comet),
	-- Rare Techniques 15-21 (Phase E wave 2, Arcane): energy at the feet (Laser Gate), a palm raised to the sky (Sky
	-- Beam), a charge between both palms (Tractor Beam), between the raised hands (Giant Drop) or at the chest
	-- (Dome), a spear head growing from the palm (Lance), a spiral whirling over the palm (Vortex)
	LaserGate = require(script.Parent.LaserGate),
	SkyBeam = require(script.Parent.SkyBeam),
	TractorBeam = require(script.Parent.TractorBeam),
	Lance = require(script.Parent.Lance),
	Dome = require(script.Parent.Dome),
	GiantDrop = require(script.Parent.GiantDrop),
	Vortex = require(script.Parent.Vortex),
	-- Rare Lightning / Wind reactions (Phase E wave 2): a cloud-charge between raised hands (Storm), a lodestone
	-- pulled together between the palms (Magnet), charged water on the palm (Chain Shock), a void knot (Black
	-- Thunder), light drawn to a needle point (Laser), sand / water whirled round the hands (Sandstorm, Hurricane),
	-- smoke curling up the legs (Smoke), an aurora vortex tightening on the chest (Aurora)
	Storm = require(script.Parent.Storm),
	Magnet = require(script.Parent.Magnet),
	ChainShock = require(script.Parent.ChainShock),
	BlackThunder = require(script.Parent.BlackThunder),
	Laser = require(script.Parent.Laser),
	Sandstorm = require(script.Parent.Sandstorm),
	Hurricane = require(script.Parent.Hurricane),
	Smoke = require(script.Parent.Smoke),
	Aurora = require(script.Parent.Aurora),
	-- Epic pilot, Reaction + Form (group 1): a plasma spindle along the palm, a ball of steam swelling over the palm,
	-- frost and stones round the feet (also called by Slam.charge: same charge returned), charged water on the
	-- palm, a mud hand forming in the palm
	PlasmaBolt = require(script.Parent.PlasmaBolt),
	SteamOrb = require(script.Parent.SteamOrb),
	GlacierSlam = require(script.Parent.GlacierSlam),
	ChainShockBeam = require(script.Parent.ChainShockBeam),
	MudHook = require(script.Parent.MudHook),
	-- Epic pilot, Element techniques 2: molten cracks and the rise line under the feet, a ball of wound-up wind
	-- over the palm, a small sun at the chest, a flame lance growing out of the palm, cold gathering in the palm
	EarthBulldozer = require(script.Parent.EarthBulldozer),
	WindVortex = require(script.Parent.WindVortex),
	LightDome = require(script.Parent.LightDome),
	FireLance = require(script.Parent.FireLance),
	FrostCage = require(script.Parent.FrostCage),
	-- Epic pilot, Element techniques 1: molten rock crusting over between the palms, an icicle harpoon growing on
	-- the palm, a plasma ball with seeds of lightning, water welling up where the tower will stand, a void knot
	-- on each palm
	FireMortar = require(script.Parent.FireMortar),
	FrostHarpoon = require(script.Parent.FrostHarpoon),
	LightningClusterBomb = require(script.Parent.LightningClusterBomb),
	WaterTurret = require(script.Parent.WaterTurret),
	ShadowRapidFire = require(script.Parent.ShadowRapidFire),
	-- Epic pilot, Reaction areas / moves: the ground splitting where the lava wall will rise, Storm's current and
	-- wind between the raised palms, sand whirling round the feet, a small dark sun in the palm, Crystal's quartz
	-- at the foot with the slam's edge marked
	LavaWall = require(script.Parent.LavaWall),
	StormRain = require(script.Parent.StormRain),
	SandstormDash = require(script.Parent.SandstormDash),
	EclipseBolt = require(script.Parent.EclipseBolt),
	CrystalSlam = require(script.Parent.CrystalSlam),
	-- Epic wave 1, Lava: magma welling in the palm, a molten boulder between the palms, magma cracks and glowing
	-- fists (also called by Slam.charge: same charge returned), magma between the palms, a claw forming in the
	-- palm, the ground splitting under the feet
	LavaBolt = require(script.Parent.LavaBolt),
	LavaOrb = require(script.Parent.LavaOrb),
	LavaSlam = require(script.Parent.LavaSlam),
	LavaBeam = require(script.Parent.LavaBeam),
	LavaHook = require(script.Parent.LavaHook),
	LavaDash = require(script.Parent.LavaDash),
	-- Epic wave 1, Steam: a knot of steam squeezed white-hot in the palm, vents hissing open round the feet (also
	-- called by Slam.charge: same charge returned), the Rare Steam's knot between the palms (beam, rain), vents
	-- along the wall's line, a hissing knot in the palm, vents round the feet
	SteamBolt = require(script.Parent.SteamBolt),
	SteamSlam = require(script.Parent.SteamSlam),
	SteamBeam = require(script.Parent.SteamBeam),
	SteamWall = require(script.Parent.SteamWall),
	SteamRain = require(script.Parent.SteamRain),
	SteamHook = require(script.Parent.SteamHook),
	SteamDash = require(script.Parent.SteamDash),
	-- Epic wave 1, Plasma: plasma balls on the raised fists (also called by Slam.charge), in the palm, between the
	-- palms, on both palms over the seam, over the head, in the clawed palm, on both hands in a sprinter's crouch
	PlasmaSlam = require(script.Parent.PlasmaSlam),
	PlasmaBeam = require(script.Parent.PlasmaBeam),
	PlasmaOrb = require(script.Parent.PlasmaOrb),
	PlasmaWall = require(script.Parent.PlasmaWall),
	PlasmaRain = require(script.Parent.PlasmaRain),
	PlasmaHook = require(script.Parent.PlasmaHook),
	PlasmaDash = require(script.Parent.PlasmaDash),
	-- Epic wave 1, Firestorm: a small fire whirl on the palm / between the raised hands (Bolt, Beam, Hook, Rain), fire wind
	-- spiralling up into the raised fists (Slam; also called by Slam.charge: same charge returned), a glowing seam
	-- where the wall rises, flames whirling round the legs (Dash)
	FirestormBolt = require(script.Parent.FirestormBolt),
	FirestormSlam = require(script.Parent.FirestormSlam),
	FirestormBeam = require(script.Parent.FirestormBeam),
	FirestormWall = require(script.Parent.FirestormWall),
	FirestormRain = require(script.Parent.FirestormRain),
	FirestormHook = require(script.Parent.FirestormHook),
	FirestormDash = require(script.Parent.FirestormDash),
	-- Epic wave 2, Solar Flare: a small sun forming in the palm (Bolt, Hook), between the palms (Beam, Orb), over the
	-- raised fists (Slam; also called by Slam.charge: same charge returned), over the raised hands (Rain), on both
	-- palms over a gold seam (Wall), on both hands in a sprinter's crouch (Dash)
	SolarFlareBolt = require(script.Parent.SolarFlareBolt),
	SolarFlareSlam = require(script.Parent.SolarFlareSlam),
	SolarFlareBeam = require(script.Parent.SolarFlareBeam),
	SolarFlareOrb = require(script.Parent.SolarFlareOrb),
	SolarFlareWall = require(script.Parent.SolarFlareWall),
	SolarFlareRain = require(script.Parent.SolarFlareRain),
	SolarFlareHook = require(script.Parent.SolarFlareHook),
	SolarFlareDash = require(script.Parent.SolarFlareDash),
	-- Epic wave 2, Crystal Shock: a quartz point on the palm (Bolt, Beam, Hook), a geode between the palms (Orb, Rain),
	-- frost veins and crackling on the ground (Slam: also called by Slam.charge, same charge returned; Wall, Dash)
	CrystalShockBolt = require(script.Parent.CrystalShockBolt),
	CrystalShockSlam = require(script.Parent.CrystalShockSlam),
	CrystalShockBeam = require(script.Parent.CrystalShockBeam),
	CrystalShockOrb = require(script.Parent.CrystalShockOrb),
	CrystalShockWall = require(script.Parent.CrystalShockWall),
	CrystalShockRain = require(script.Parent.CrystalShockRain),
	CrystalShockHook = require(script.Parent.CrystalShockHook),
	CrystalShockDash = require(script.Parent.CrystalShockDash),
	-- Epic wave 2, Dark Flame: black fire catching in the palm (Bolt, Hook), between the palms (Beam, Orb), between
	-- the raised hands (Rain), on both raised fists (Slam; also called by Slam.charge: same charge returned), a violet
	-- seam where the wall rises, black flames creeping up the legs (Dash)
	DarkFlameBolt = require(script.Parent.DarkFlameBolt),
	DarkFlameSlam = require(script.Parent.DarkFlameSlam),
	DarkFlameBeam = require(script.Parent.DarkFlameBeam),
	DarkFlameOrb = require(script.Parent.DarkFlameOrb),
	DarkFlameWall = require(script.Parent.DarkFlameWall),
	DarkFlameRain = require(script.Parent.DarkFlameRain),
	DarkFlameHook = require(script.Parent.DarkFlameHook),
	DarkFlameDash = require(script.Parent.DarkFlameDash),
	-- Epic wave 2, Geyser: a ball of boiling water at the palm (Bolt, Hook), between the palms (Beam, Orb), over the
	-- raised hands (Rain); the ground boiling round the feet (Slam: also called by Slam.charge, same charge returned;
	-- Dash) and along the wall's line (Wall)
	GeyserBolt = require(script.Parent.GeyserBolt),
	GeyserSlam = require(script.Parent.GeyserSlam),
	GeyserBeam = require(script.Parent.GeyserBeam),
	GeyserOrb = require(script.Parent.GeyserOrb),
	GeyserWall = require(script.Parent.GeyserWall),
	GeyserRain = require(script.Parent.GeyserRain),
	GeyserHook = require(script.Parent.GeyserHook),
	GeyserDash = require(script.Parent.GeyserDash),
	-- Epic wave 3, Glacier: a glacier shard in the palm (Bolt, Hook), a chunk of glacier ice between the palms (Beam,
	-- Orb) or over the raised hands (Rain); frost creeping over the ground round the feet (Dash) and along the wall's
	-- line (Wall)
	GlacierBolt = require(script.Parent.GlacierBolt),
	GlacierBeam = require(script.Parent.GlacierBeam),
	GlacierOrb = require(script.Parent.GlacierOrb),
	GlacierWall = require(script.Parent.GlacierWall),
	GlacierRain = require(script.Parent.GlacierRain),
	GlacierHook = require(script.Parent.GlacierHook),
	GlacierDash = require(script.Parent.GlacierDash),
	-- Epic wave 3, Blizzard: a knot of snow whirled together in the palm (Bolt, Beam, Hook) or between the hands (Orb);
	-- snow swirling in low over the ground round the feet (Slam: also called by Slam.charge, same charge returned;
	-- Dash) and over the wall's line (Wall)
	BlizzardBolt = require(script.Parent.BlizzardBolt),
	BlizzardSlam = require(script.Parent.BlizzardSlam),
	BlizzardBeam = require(script.Parent.BlizzardBeam),
	BlizzardOrb = require(script.Parent.BlizzardOrb),
	BlizzardWall = require(script.Parent.BlizzardWall),
	BlizzardHook = require(script.Parent.BlizzardHook),
	BlizzardDash = require(script.Parent.BlizzardDash),
	-- Epic wave 3, Freeze: a ball of water that frost needles crystallise round at the palm (Bolt, Hook), between the
	-- palms (Beam, Orb), over the raised hands (Rain); water welling up and freezing round the feet (Slam: also called
	-- by Slam.charge, same charge returned; Dash)
	FreezeBolt = require(script.Parent.FreezeBolt),
	FreezeSlam = require(script.Parent.FreezeSlam),
	FreezeBeam = require(script.Parent.FreezeBeam),
	FreezeOrb = require(script.Parent.FreezeOrb),
	FreezeRain = require(script.Parent.FreezeRain),
	FreezeHook = require(script.Parent.FreezeHook),
	FreezeDash = require(script.Parent.FreezeDash),
	-- Epic wave 3, Frostbite: cold darkness with frost specks drawn in at the palm (Bolt, Hook), between the palms
	-- (Beam, Orb) or over the raised hands (Rain), on both fists (Slam: also called by Slam.charge, same charge
	-- returned); a pale frost line where the wall rises (Wall); dark mist seeping round the feet (Dash)
	FrostbiteBolt = require(script.Parent.FrostbiteBolt),
	FrostbiteSlam = require(script.Parent.FrostbiteSlam),
	FrostbiteBeam = require(script.Parent.FrostbiteBeam),
	FrostbiteOrb = require(script.Parent.FrostbiteOrb),
	FrostbiteWall = require(script.Parent.FrostbiteWall),
	FrostbiteRain = require(script.Parent.FrostbiteRain),
	FrostbiteHook = require(script.Parent.FrostbiteHook),
	FrostbiteDash = require(script.Parent.FrostbiteDash),
}

local function tipCf(char: Model, spellId: string): CFrame?
	local tip = Common.castPoint(char, spellId)
	return tip and CFrame.new(tip)
end

-- element detail around the growing core, called a few times a second while charging
local function flavour(elementName: string, el, tip: Vector3, k: number, char: Model)
	if elementName == "Fire" then
		-- small real flames (simulated fire flipbook) licking up off the tip, growing with the charge
		local _, fAtt = Common.anchor(CFrame.new(tip), 0.8)
		Common.burst(fAtt, 1, {
			Texture = Common.Tex.FireSim,
			FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4,
			FlipbookMode = Enum.ParticleFlipbookMode.OneShot,
			Color = ColorSequence.new(Color3.new(1, 1, 1)),
			LightEmission = 0.8,
			LightInfluence = 0,
			Size = Common.nseq({ { 0, 0.3 + k * 0.5 }, { 1, 0.8 + k * 1.2 } }),
			Transparency = Common.nseq({ { 0, 0.1 }, { 0.7, 0.3 }, { 1, 1 } }),
			Speed = NumberRange.new(1, 2),
			Acceleration = Vector3.new(0, 4, 0),
			Lifetime = NumberRange.new(0.53, 0.6),
			EmissionDirection = Enum.NormalId.Top,
			SpreadAngle = Vector2.new(30, 30),
			Rotation = NumberRange.new(-20, 20),
		})
	elseif elementName == "Frost" then
		local out = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5).Unit
		Mesh.ice("IceShard", { -- frost crystals forming around the tip and drawn into it
			cf = Mesh.along(tip + out * (1.2 - k * 0.6), -out, math.random() * 6),
			scale = Vector3.new(0.8, 0.12 + k * 0.1, 0.8),
			vel = -out * 3,
			time = 0.22,
			hold = 0.5,
			alpha = { 0.1, 1 },
		}, el)
	elseif elementName == "Lightning" or elementName == "Arcane" then
		local out = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5).Unit
		Common.arc(tip + out * (0.9 + math.random() * 0.6), tip, el.Secondary, 0.06, 0.06, nil, 3)
	elseif elementName == "Water" then
		local out = Vector3.new(math.random() - 0.5, math.random() - 0.3, math.random() - 0.5).Unit
		Mesh.water("Blob", {
			cf = CFrame.new(tip + out * 1.3),
			scale = 0.08 + math.random() * 0.06,
			vel = -out * 6,
			time = 0.2,
			hold = 0.6,
			alpha = { 0.1, 1 },
		}, el)
	elseif elementName == "Earth" then
		local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root then -- pebbles torn off the ground and floating up toward the wand
			local a = math.random() * math.pi * 2
			local from = root.Position + Vector3.new(math.cos(a) * 2.5, -2.8, math.sin(a) * 2.5)
			Mesh.rock("Rock" .. math.random(1, 4), {
				cf = CFrame.new(from) * Mesh.randomTurn(),
				scale = 0.12 + math.random() * 0.12,
				vel = (tip - from) * 1.4,
				spin = Vector3.new(4, 6, 2),
				time = 0.4,
				hold = 0.7,
			}, nil)
		end
	elseif elementName == "Wind" then
		Mesh.play("WindArc", {
			cf = CFrame.new(tip) * Mesh.randomTurn(),
			scale = 0.35 + k * 0.3,
			spin = Vector3.new(0, 14, 0),
			grow = 0.5,
			time = 0.22,
			hold = 0.2,
			color = el.Secondary,
			alpha = { 0.5, 1 },
		})
	end
end

-- data = { caster, spell, windUp }
function Charge.start(data)
	local char: Model = data.caster
	local el, spell = Common.element(data.spell)
	local windUp: number = data.windUp or spell.WindUp or 0
	if not char or windUp <= 0.05 then
		return
	end
	if active[char] then
		active[char].stop(false)
	end
	local own = OWN[data.spell]
	if not own then -- an Epic module with OwnSteps draws its own charge too (Fx/init.luau)
		local m = script.Parent:FindFirstChild(data.spell)
		local mod = m and m:IsA("ModuleScript") and (require(m) :: any)
		own = if type(mod) == "table" and mod.OwnSteps and mod.charge then mod else nil
	end
	if own then
		local handle = own.charge(data, windUp)
		if handle then
			local entry: Active
			entry = {
				stop = function(cancelled: boolean)
					if active[char] == entry then
						active[char] = nil
					end
					handle.stop(cancelled)
				end,
			}
			active[char] = entry
			Common.afterCharge(char, windUp, function()
				entry.stop(false)
			end)
		end
		return
	end
	local size = SIZE[spell.Form] or 1.2
	if spell.Look == "Orb" then
		size = SIZE.Orb
	end
	local follow = function(): CFrame?
		return if char.Parent then tipCf(char, data.spell) else nil
	end
	local t0 = os.clock()
	local done = false
	local parts: { MeshPart } = {}
	local function keep(p: MeshPart?)
		if p then
			table.insert(parts, p)
		end
	end

	-- 1. the core: a white-hot speck that swells steadily to full size by the release
	keep(Mesh.energy("Blob", {
		follow = follow,
		scale = size * 0.14,
		grow = 4.2,
		growEase = "linear",
		time = windUp,
		hold = 1,
		alpha = { 0.05, 0.05 },
		dark = false,
	}, el))
	-- 2. two rings of light spinning around the tip and tightening onto it
	for i = 1, 2 do
		keep(Mesh.play("ThinRing", {
			follow = function()
				local cf = follow()
				return cf and cf * CFrame.Angles(i * 1.1, i * 0.7, 0)
			end,
			scale = Vector3.new(size * 1.3, 3, size * 1.3),
			grow = Vector3.new(0.3, 1, 0.3),
			growEase = "linear",
			spin = Vector3.new(0, (if i == 1 then 1 else -1) * 9, 0),
			time = windUp,
			hold = 0.6,
			color = if i == 1 then el.Secondary else el.Primary,
			alpha = { 0.65, 0.2 },
		}))
	end
	-- 3. energy streaks pulled in from all around
	local holder = Common.part({ Size = Vector3.one * 0.2, Transparency = 1, CFrame = follow() or CFrame.new() })
	local att = Instance.new("Attachment")
	att.Parent = holder
	local pull = Common.emitter(att, {
		Texture = Common.Tex.Square,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Squash = Common.nseq({ { 0, 2.6 }, { 1, 2 } }),
		Rate = 40,
		Color = Common.seq(el.Core, el.Secondary),
		Size = Common.nseq({ { 0, 0.16 }, { 1, 0.04 } }),
		Speed = NumberRange.new(-14, -9),
		Shape = Enum.ParticleEmitterShape.Sphere,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		Lifetime = NumberRange.new(0.16),
		LockedToPart = true,
	})
	pull.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
	local light = Common.light(holder, el.Light, 4, 0.3)
	Common.cleanup(holder, windUp + 1)
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	Common.sound("CastCharge", root or holder, el)

	-- 4. heavy spells gather on the ground too: a ring closing in on the feet, dust drawn inwards
	if GROUND[spell.Form] and root then
		local ground = workspace:Raycast(root.Position, Vector3.new(0, -6, 0), RaycastParams.new())
		if ground then
			keep(Mesh.play("ThinRing", {
				cf = Mesh.up(ground.Position + Vector3.new(0, 0.08, 0), ground.Normal),
				scale = Vector3.new(4, 2, 4),
				grow = Vector3.new(0.2, 1, 0.2),
				growEase = "linear",
				spin = Vector3.new(0, 3, 0),
				time = windUp,
				hold = 0.7,
				color = el.Primary,
				alpha = { 0.6, 0.3 },
			}))
		end
	end

	local nextFlavour = 0
	local conn
	conn = RunService.RenderStepped:Connect(function(dt)
		local t = os.clock() - t0
		local k = math.clamp(t / windUp, 0, 1)
		local cf = follow()
		if not cf then
			return
		end
		holder.CFrame = cf
		pull.Rate = 30 + 160 * k
		light.Brightness = 0.3 + 3 * k * k
		light.Range = 4 + 8 * k
		nextFlavour -= dt
		if nextFlavour <= 0 then
			nextFlavour = 0.07 - 0.04 * k
			flavour(spell.Element, el, cf.Position, k, char)
		end
	end)

	local function stop(cancelled: boolean)
		if done then
			return
		end
		done = true
		conn:Disconnect()
		pull.Enabled = false
		active[char] = nil
		local cf = follow()
		for _, p in ipairs(parts) do
			p:Destroy() -- Mesh drops destroyed parts by itself
		end
		if not cf then
			return
		end
		if cancelled then
			-- fizzle: the core collapses, sparks drop out of it, a little puff of dark smoke
			Mesh.energy("Blob", {
				cf = cf,
				scale = size * 0.4,
				grow = 0.1,
				growEase = "in",
				time = 0.14,
				hold = 0.4,
				alpha = { 0.2, 1 },
				dark = false,
			}, el)
			Common.sparks(att, 14, {
				Color = Common.seq(el.Secondary, el.Primary),
				Size = Common.nseq({ { 0, 0.18 }, { 1, 0 } }),
				Speed = NumberRange.new(6, 14),
				Acceleration = Vector3.new(0, -50, 0),
				Lifetime = NumberRange.new(0.25, 0.45),
				SpreadAngle = Vector2.new(180, 180),
			})
			Common.smoke(att, 3, el.Dark, {
				Speed = NumberRange.new(1, 3),
				Size = Common.nseq({ { 0, 0.6 }, { 1, 2.2 } }),
				Lifetime = NumberRange.new(0.4, 0.6),
			})
			Common.tween(light, 0.12, { Brightness = 0 })
			Common.sound("CastFizzle", holder)
		else
			-- release: a 2-frame spike flash and a ring snapping outwards at the tip, the light pops
			local root2 = char:FindFirstChild("HumanoidRootPart") :: BasePart?
			local aim = if root2 then root2.CFrame.LookVector else Vector3.zAxis
			Mesh.energy(
				"SpikeBurst",
				{ cf = Mesh.up(cf.Position, aim), scale = size * 0.7, time = 0.035, cut = true },
				el
			)
			Mesh.energy("ThinRing", {
				cf = Mesh.up(cf.Position, aim),
				scale = Vector3.new(size * 0.4, 2, size * 0.4),
				grow = Vector3.new(5, 1, 5),
				time = 0.18,
				hold = 0,
				dark = false,
			}, el)
			light.Brightness = 6
			Common.tween(light, 0.2, { Brightness = 0 })
		end
	end
	active[char] = { stop = stop }
	Common.afterCharge(char, windUp, function()
		stop(false)
	end)
end

function Charge.cancel(char: Model)
	local a = active[char]
	if a then
		a.stop(true)
	end
end

function Charge.isCharging(char: Model): boolean
	return active[char] ~= nil
end

return Charge
