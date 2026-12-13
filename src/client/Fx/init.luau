-- Receives "draw this" messages from the server and hands them to the right effect.
-- Your own casts are drawn straight away when you press the key (Fx.predict), so they feel
-- instant; the server's copy of your own cast is then skipped.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Common = require(script.Common)
local Bolt = require(script.Bolt)
local PunchFx = require(script.Punch)
local Gust = require(script.Gust)
local Slam = require(script.Slam)
local Block = require(script.Block)
local Flame = require(script.Flame)
local _Shards = require(script.Shards) -- (Ice Shards now draws its own body hits: Fx/IceShards.luau)
local Water = require(script.Water)
local Earth = require(script.Earth)
local Wall = require(script.Wall)
local Zap = require(script.Zap)
local BeamFx = require(script.Beam)
local Dash = require(script.Dash)
local DownShield = require(script.DownShield)
local Shadow = require(script.Shadow)
local LightFx = require(script.Light)
local RainFx = require(script.Rain)
local ElementFx = require(script.ElementFx)
local Charge = require(script.Charge)
local CastPose = require(script.Parent.CastPose)
local HitPose = require(script.Parent.HitPose)

local Config = require(ReplicatedStorage:WaitForChild("Shared").Config)

local Fx = {}

-- Rare Fire Reactions (Phase E wave 2): spells whose Form message (Pillar, Cloud, Flash) and body hits are drawn by
-- their own module, Fx/<spell id>.luau (Stream goes through Flame.cast, Bolt / Slam through their Own tables,
-- Lava's Pool through SpellStep)
local FIRE_REACTIONS =
	{ Steam = true, Plasma = true, Firestorm = true, Lava = true, Geyser = true, DarkFlame = true, SolarFlare = true }
local function fireReaction(spellId: string): any
	return if FIRE_REACTIONS[spellId] then require(script:FindFirstChild(spellId) :: ModuleScript) :: any else nil
end

-- Epic modules that say `OwnSteps = true` draw their spell's SpellStep steps, charge and body hits themselves
local ownCache: { [string]: any } = {}
local function ownModule(spellId: any): any
	if typeof(spellId) ~= "string" then
		return nil
	end
	local cached = ownCache[spellId]
	if cached == nil then
		local m = script:FindFirstChild(spellId)
		local mod = m and m:IsA("ModuleScript") and (require(m) :: any)
		cached = if type(mod) == "table" and mod.OwnSteps then mod else false
		ownCache[spellId] = cached
	end
	return cached or nil
end

-- the module that draws a Push spell (Wind Gust, or Splash)
local function pushLook(spellId: string)
	local spell = Config.Spells.List[spellId]
	if spell and spell.Look == "Mud" then -- Rare Mud (Earth + Water): Fx/Mud.luau
		return require(script.Mud) :: any
	end
	return if spell and spell.Look == "Splash" then Water else Gust
end

-- Rare Earth / Water / Shadow / Light Reactions (Phase E wave 2): body hits drawn by Fx/<spell id>.luau's hit()
-- (Ink's are drawn by its Bolt look)
local EWSL_REACTIONS = { Mud = true, Sinkhole = true, Crystal = true, HealingSpring = true, Eclipse = true }

-- Rare Techniques 15-21 (Phase E wave 2): body hits drawn by Fx/<spell id>.luau's hit() (Dome never hits anyone)
local TECH_15_21 =
	{ LaserGate = true, SkyBeam = true, TractorBeam = true, Lance = true, GiantDrop = true, Vortex = true }
-- Epic pilot, Reaction + Form group 1: body hits drawn by Fx/<spell id>.luau's hit()
local EPIC_PILOT1 = { PlasmaBolt = true, SteamOrb = true, GlacierSlam = true, ChainShockBeam = true, MudHook = true }
-- Epic pilot, Reaction areas / moves: body hits drawn by Fx/<spell id>.luau's hit()
local EPIC_AREAS = { LavaWall = true, StormRain = true, SandstormDash = true, EclipseBolt = true, CrystalSlam = true }
-- Epic pilot, Element techniques 2: body hits drawn by Fx/<spell id>.luau's hit() (Light Dome never hits anyone)
-- (EarthBulldozer draws its own body flashes in up/erupt, so it has no .hit)
local EPIC_TECH_2 = { WindVortex = true, FireLance = true, FrostCage = true }
-- Epic wave 1, Lava: body hits drawn by Fx/<spell id>.luau's hit()
local EPIC_W1_LAVA =
	{ LavaBolt = true, LavaSlam = true, LavaBeam = true, LavaOrb = true, LavaHook = true, LavaDash = true }
-- Epic wave 1, Steam: body hits drawn by Fx/<spell id>.luau's hit()
local EPIC_W1_STEAM = {
	SteamBolt = true,
	SteamSlam = true,
	SteamBeam = true,
	SteamWall = true,
	SteamRain = true,
	SteamHook = true,
	SteamDash = true,
}
-- Epic wave 1, Plasma: body hits drawn by Fx/<spell id>.luau's hit()
local EPIC_W1_PLASMA = {
	PlasmaSlam = true,
	PlasmaBeam = true,
	PlasmaOrb = true,
	PlasmaWall = true,
	PlasmaRain = true,
	PlasmaHook = true,
	PlasmaDash = true,
}
-- Epic wave 1, Firestorm: body hits drawn by Fx/<spell id>.luau's hit()
local EPIC_W1_FIRESTORM = {
	FirestormBolt = true,
	FirestormSlam = true,
	FirestormBeam = true,
	FirestormWall = true,
	FirestormRain = true,
	FirestormHook = true,
	FirestormDash = true,
}
-- Epic wave 2, Solar Flare: body hits drawn by Fx/<spell id>.luau's hit()
local EPIC_W2_SOLARFLARE = {
	SolarFlareBolt = true,
	SolarFlareSlam = true,
	SolarFlareBeam = true,
	SolarFlareOrb = true,
	SolarFlareWall = true,
	SolarFlareRain = true,
	SolarFlareHook = true,
	SolarFlareDash = true,
}
-- Epic wave 2, Crystal Shock: body hits drawn by Fx/<spell id>.luau's hit()
local EPIC_W2_CRYSTALSHOCK = {
	CrystalShockBolt = true,
	CrystalShockSlam = true,
	CrystalShockBeam = true,
	CrystalShockOrb = true,
	CrystalShockWall = true,
	CrystalShockRain = true,
	CrystalShockHook = true,
	CrystalShockDash = true,
}
-- Epic wave 2, Dark Flame: body hits drawn by Fx/<spell id>.luau's hit()
local EPIC_W2_DARKFLAME = {
	DarkFlameBolt = true,
	DarkFlameSlam = true,
	DarkFlameBeam = true,
	DarkFlameOrb = true,
	DarkFlameWall = true,
	DarkFlameRain = true,
	DarkFlameHook = true,
	DarkFlameDash = true,
}

-- Epic wave 2, Geyser: body hits drawn by Fx/<spell id>.luau's hit()
-- Epic wave 3, Blizzard: body hits drawn by Fx/<spell id>.luau's hit()
local EPIC_W3_BLIZZARD = {
	BlizzardBolt = true,
	BlizzardSlam = true,
	BlizzardBeam = true,
	BlizzardOrb = true,
	BlizzardWall = true,
	BlizzardHook = true,
	BlizzardDash = true,
}
local EPIC_W2_GEYSER = {
	GeyserBolt = true,
	GeyserSlam = true,
	GeyserBeam = true,
	GeyserOrb = true,
	GeyserWall = true,
	GeyserRain = true,
	GeyserHook = true,
	GeyserDash = true,
}
-- Epic wave 3, Glacier: body hits drawn by Fx/<spell id>.luau's hit()
local EPIC_W3_GLACIER = {
	GlacierBolt = true,
	GlacierBeam = true,
	GlacierOrb = true,
	GlacierWall = true,
	GlacierRain = true,
	GlacierHook = true,
	GlacierDash = true,
}

-- Epic wave 3, Freeze: body hits drawn by Fx/<spell id>.luau's hit()
local EPIC_W3_FREEZE = {
	FreezeBolt = true,
	FreezeSlam = true,
	FreezeBeam = true,
	FreezeOrb = true,
	FreezeRain = true,
	FreezeHook = true,
	FreezeDash = true,
}

-- Epic wave 3, Frostbite: body hits drawn by Fx/<spell id>.luau's hit()
local EPIC_W3_FROSTBITE = {
	FrostbiteBolt = true,
	FrostbiteSlam = true,
	FrostbiteBeam = true,
	FrostbiteOrb = true,
	FrostbiteWall = true,
	FrostbiteRain = true,
	FrostbiteHook = true,
	FrostbiteDash = true,
}

local player = Players.LocalPlayer
local predicted: { [string]: boolean } = {} -- "Kind:seq" of own casts already drawn

local function mine(data): boolean
	return data.caster == player.Character
end

-- the start of every cast (W-037): the body winds up and the spell grows at its Source (palm, fist..., W-042)
local function charge(data)
	CastPose.play(data.caster, data.spell, data.windUp)
	Charge.start(data)
end

local handlers = {
	CastCharge = function(data)
		if mine(data) and predicted["Charge:" .. data.seq] then
			return
		end
		charge(data)
	end,
	-- a hit cancelled this wizard's charge: it fizzles out on every screen, nothing is released
	CastCancel = function(data)
		Common.cancelCast(data.caster)
		Charge.cancel(data.caster)
		CastPose.cancel(data.caster)
	end,
	MyCastCancelled = function(data)
		Fx.MyCastCancelled:Fire(data)
	end,
	BoltFire = function(data)
		if mine(data) and Bolt.isKnown(data.caster, data.seq) then
			return
		end
		Bolt.fire(data)
	end,
	BoltBend = function(data)
		Bolt.bend(data)
	end,
	BoltEnd = function(data)
		Bolt.finish(data)
	end,
	GustCast = function(data)
		if mine(data) and predicted["Gust:" .. data.seq] then
			return
		end
		pushLook(data.spell).cast(data)
	end,
	SlamCharge = function(data)
		if mine(data) and predicted["Slam:" .. data.seq] then
			return
		end
		Slam.charge(data)
	end,
	SlamImpact = function(data)
		Slam.impact(data)
	end,
	StreamCast = function(data)
		if mine(data) and predicted["Stream:" .. data.seq] then
			return
		end
		local fr = fireReaction(data.spell) -- Dark Flame pours its own black fire (Fx/DarkFlame.luau)
		if fr then
			fr.cast(data)
			return
		end
		Flame.cast(data)
	end,
	PillarCast = function(data)
		local fr = fireReaction(data.spell)
		if fr then
			fr.warn(data)
			return
		end
		Earth.warn(data)
	end,
	PillarRise = function(data)
		local fr = fireReaction(data.spell)
		if fr then
			fr.rise(data)
			return
		end
		Earth.rise(data)
	end,
	-- a combo's lasting effect on a victim (Burn, Slow, Soaked; server: StatusService)
	Status = function(data)
		ElementFx.status(data.victim, data.effect, data.time)
	end,
	CloudCast = function(data)
		local fr = fireReaction(data.spell)
		if fr then
			fr.cast(data)
			return
		end
		Shadow.cast(data)
	end,
	CloudLash = function(data) -- W-040: a tentacle lashes out of the cloud at someone
		Shadow.lash(data)
	end,
	FlashBurst = function(data)
		local fr = fireReaction(data.spell)
		if fr then
			fr.burst(data)
			return
		end
		LightFx.burst(data)
	end,
	RainCast = function(data)
		RainFx.cast(data)
	end,
	WallUp = function(data)
		Wall.up(data)
	end,
	WallCrash = function(data) -- W-040: the wall rears up and falls forward (Ice Wall: explodes)
		Wall.crash(data)
	end,
	ZapCharge = function(data)
		if not (mine(data) and predicted["Zap:" .. data.seq]) then
			Zap.charge(data)
		end
	end,
	ZapStrike = function(data)
		Zap.strike(data)
	end,
	PunchHit = function(data) -- W-054: the swish, and the impact when it lands
		PunchFx.hit(data)
	end,
	BeamCast = function(data)
		if mine(data) and predicted["Beam:" .. data.seq] then
			return
		end
		BeamFx.cast(data)
	end,
	DashCast = function(data)
		if mine(data) and predicted["Dash:" .. data.seq] then
			return
		end
		Dash.cast(data)
	end,
	DashTrail = function(data) -- Blaze Dash's line of fire, Ice Slide's ice
		Dash.trail(data)
	end,
	BurrowDown = function(data) -- Burrow: into the ground...
		Dash.burrowDown(data)
	end,
	OrbZap = function(data) -- Ball Lightning: a bolt leaps from the orb to someone it passes
		-- (an orb with its own look module and a zap() there draws its own: Epic wave 1 Plasma Orb)
		local m = typeof(data.spell) == "string" and script:FindFirstChild(data.spell)
		local own = m and m:IsA("ModuleScript") and (require(m) :: any).zap
		if type(own) == "function" then
			own(data)
			return
		end
		require(script.BallLightning).zap(data)
	end,
	-- a step of a Rare spell drawn by its own module (server Forms/TechniqueKit.send): Fx/<fx>.luau's <step>(data)
	-- An Epic module that sets `OwnSteps = true` (Fx/<spell id>.luau) draws every step of its spell itself, whatever
	-- the Form's fx name is (EPIC_BUILD_GUIDE: one generic rule instead of a hand-kept set per wave).
	SpellStep = function(data)
		local own = ownModule(data.spell)
		if own and type(own[data.step]) == "function" then
			own[data.step](data)
			return
		elseif own then
			return
		end
		local m = typeof(data.fx) == "string" and script:FindFirstChild(data.fx)
		local f = m and m:IsA("ModuleScript") and (require(m) :: any)[data.step]
		if type(f) == "function" then
			f(data)
		end
	end,
	BurrowUp = function(data) -- ...and bursting up under the aimed spot
		Dash.burrowUp(data)
	end,
	BlockUp = function(data)
		if mine(data) and predicted["Block:" .. data.seq] then
			return
		end
		CastPose.play(data.caster, data.spell)
		Block.up(data)
	end,
	Deflected = function(data)
		Block.hit(data)
	end,
	DownShieldHit = function(data)
		DownShield.hit(data)
	end,
	BodyHit = function(data)
		local el = Common.element(data.spell)
		Common.sound("HitBody", data.point)
		if data.spell == "WindGust" then
			Gust.hit(data.point, el, data)
		elseif data.spell == "FlameBurst" then
			Flame.hit(data.point, el, data)
		elseif data.spell == "Splash" then
			Water.hit(data.point, el, data)
		elseif data.spell == "Zap" then
			Zap.hitBody(data.point, el)
		elseif data.spell == "ShadowCloud" then
			Shadow.hit(data.point, el, data)
		elseif data.spell == "Flash" then
			LightFx.hit(data.point, el, data)
		elseif FIRE_REACTIONS[data.spell] then
			fireReaction(data.spell).hit(data.point, el, data)
		elseif
			EWSL_REACTIONS[data.spell]
			or TECH_15_21[data.spell]
			or EPIC_PILOT1[data.spell]
			or EPIC_AREAS[data.spell]
			or EPIC_TECH_2[data.spell]
			or EPIC_W1_LAVA[data.spell]
			or EPIC_W1_STEAM[data.spell]
			or EPIC_W1_PLASMA[data.spell]
			or EPIC_W1_FIRESTORM[data.spell]
			or EPIC_W2_GEYSER[data.spell]
			or EPIC_W3_BLIZZARD[data.spell]
			or EPIC_W3_GLACIER[data.spell]
			or EPIC_W2_DARKFLAME[data.spell]
			or EPIC_W2_SOLARFLARE[data.spell]
			or EPIC_W2_CRYSTALSHOCK[data.spell]
			or EPIC_W3_FREEZE[data.spell]
			or EPIC_W3_FROSTBITE[data.spell]
		then
			(require(script:FindFirstChild(data.spell) :: ModuleScript) :: any).hit(data.point, el, data)
		elseif ownModule(data.spell) and ownModule(data.spell).hit then
			ownModule(data.spell).hit(data.point, el, data)
		end
		-- the body's reaction (a knocked-down body flies instead: RagdollService.spin)
		local spellCfg = Config.Spells.List[data.spell]
		if spellCfg and not data.down then
			HitPose.play(data.victim, spellCfg.Reaction or "Flinch", data.dir)
		end
		if data.victim == player.Character then
			local kb = require(ReplicatedStorage.Shared.Config).Spells.List[data.spell].Knockback
			if kb and kb.Ragdoll > 0 then
				Common.shake(0.6, 0.3)
			end
		end
	end,
}

Fx.MyCastCancelled = Instance.new("BindableEvent") -- SpellInput frees the caster and sets the short cooldown

function Fx.markPredicted(kind: string, seq: number)
	predicted[kind .. ":" .. seq] = true
end

-- Draw the start of your own cast right away (pose + charge at the spell's Source).
function Fx.predictCharge(data)
	predicted["Charge:" .. data.seq] = true
	charge(data)
end

-- Draw your own cast right away. kind: "Bolt" | "Gust" | "Slam" | "Stream" | "Block" | "Zap" | "Beam" | "Dash"
-- (Bolt and Dash are called after the charge by SpellInput; the others draw their own charge and release.)
function Fx.predict(kind: string, data)
	predicted[kind .. ":" .. data.seq] = true
	if kind == "Bolt" then
		Bolt.fire(data)
	elseif kind == "Gust" then
		pushLook(data.spell).cast(data)
	elseif kind == "Zap" then
		Zap.charge(data)
	elseif kind == "Beam" then
		BeamFx.cast(data)
	elseif kind == "Dash" then
		Dash.cast(data)
	elseif kind == "Slam" then
		Slam.charge(data)
	elseif kind == "Stream" then
		local fr = fireReaction(data.spell) -- (Dark Flame)
		if fr then
			fr.cast(data)
		else
			Flame.cast(data)
		end
	elseif kind == "Block" then
		CastPose.play(data.caster, data.spell)
		Block.up(data)
	end
end

function Fx.start()
	DownShield.start()
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	remotes:WaitForChild("SpellFx").OnClientEvent:Connect(function(kind, data)
		local h = handlers[kind]
		if h and type(data) == "table" then
			h(data)
		end
	end)
	remotes:WaitForChild("DamageNumber").OnClientEvent:Connect(function(victim, amount, point)
		Common.damageNumber(victim, amount, point)
	end)
end

return Fx
