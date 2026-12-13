-- Arcane Bolt look: a white-hot core in an electric-blue shell, two trails, crackling lightning,
-- streak sparks and dark wisps; at the hit, shockwave rings, a spray of sparks, lightning lashing
-- out and dark smoke. It knocks the victim down (W-026).
-- Each computer flies the bolt itself along the path the server gave (same speed), and stops it
-- at the first thing it touches; the server's "BoltEnd" message makes sure it ends where the
-- server decided.

local RunService = game:GetService("RunService")

local Common = require(script.Parent.Common)
local ElementFx = require(script.Parent.ElementFx)
local Ground = require(script.Parent.Ground)
local Mesh = require(script.Parent.Mesh)

local Bolt = {}

-- Other drawings for the same projectile (Config "Look"). Each module has:
--   muzzle(origin, dir, el, data), make(origin, dir, el, data) -> part, step(entry, pos, dir, dt),
--   stop(entry, data), impact(data, el, entry), and optionally late(entry, data) for the server's
--   BoltEnd arriving after this computer already ended the projectile.
local Looks = {
	Shard = require(script.Parent.Shards),
	Orb = require(script.Parent.Orb),
	Hook = require(script.Parent.Hook),
	Tornado = require(script.Parent.Tornado),
}
-- Each combo bolt has its own look (W-038), by spell id; these replace the Element dressing completely.
local Own = {
	Fireball = require(script.Parent.Fireball),
	ArcaneBolt = require(script.Parent.ArcaneBolt), -- Arcane (Phase C)
	ArcaneOrb = require(script.Parent.ArcaneOrb), -- Arcane (Phase C)
	ArcaneHook = require(script.Parent.ArcaneHook), -- Arcane (Phase C)
	AirBlast = require(script.Parent.AirBlast),
	StoneBullet = require(script.Parent.StoneBullet),
	WaterBullet = require(script.Parent.WaterBullet),
	Bubble = require(script.Parent.Bubble),
	IceShards = require(script.Parent.IceShards),
	IceSpear = require(script.Parent.IceSpear),
	FireWhip = require(script.Parent.FireWhip),
	WaterWhip = require(script.Parent.WaterWhip),
	IceChain = require(script.Parent.IceChain),
	GaleLasso = require(script.Parent.GaleLasso),
	WindOrb = require(script.Parent.WindOrb), -- Wind (Phase C): its own twister (Tornado.luau kept for others)
	StoneFist = require(script.Parent.StoneFist),
	BlazeOrb = require(script.Parent.BlazeOrb),
	FrostOrb = require(script.Parent.FrostOrb),
	BoulderRoll = require(script.Parent.BoulderRoll),
	Thunderbolt = require(script.Parent.Thunderbolt),
	BallLightning = require(script.Parent.BallLightning),
	ShockWhip = require(script.Parent.ShockWhip),
	ShadowBolt = require(script.Parent.ShadowBolt), -- Shadow (Phase E)
	DarkOrb = require(script.Parent.DarkOrb), -- Shadow (Phase E)
	ShadowGrab = require(script.Parent.ShadowGrab), -- Shadow (Phase E)
	LightArrow = require(script.Parent.LightArrow), -- Light (Phase E)
	StarOrb = require(script.Parent.StarOrb), -- Light (Phase E)
	LightTether = require(script.Parent.LightTether), -- Light (Phase E)
	Ink = require(script.Parent.Ink), -- Rare Reaction Water + Shadow (Phase E wave 2)
	Plasma = require(script.Parent.Plasma), -- Rare Reaction Fire + Lightning (Phase E wave 2)
	Pin = require(script.Parent.Pin), -- Rare Technique Wall + Hook: Arcane Hook's claw; its wall comes by SpellStep
	-- Rare Techniques 1-7 (Phase E wave 2, Arcane): the stream of darts, the bomblet orb, the harpoon on its cable
	RapidFire = require(script.Parent.RapidFire),
	ClusterBomb = require(script.Parent.ClusterBomb),
	Harpoon = require(script.Parent.Harpoon),
	-- Epic pilot, Reaction bolts / orbs: a plasma lance, a pressure vessel of steam, a mud hand on a rope of mud
	PlasmaBolt = require(script.Parent.PlasmaBolt),
	SteamOrb = require(script.Parent.SteamOrb),
	MudHook = require(script.Parent.MudHook),
	-- Epic pilot, Reaction areas / moves: a small black sun in a white-gold corona (its after-burst by SpellStep)
	EclipseBolt = require(script.Parent.EclipseBolt),
	-- Epic pilot, Element techniques 1: an icicle harpoon on a frozen line, a captive thunderstorm, knots of darkness
	FrostHarpoon = require(script.Parent.FrostHarpoon),
	LightningClusterBomb = require(script.Parent.LightningClusterBomb),
	ShadowRapidFire = require(script.Parent.ShadowRapidFire),
	-- Epic wave 1, Lava: a tumbling slug of magma, a molten boulder splitting open, a basalt claw on a molten rope
	LavaBolt = require(script.Parent.LavaBolt),
	LavaOrb = require(script.Parent.LavaOrb),
	LavaHook = require(script.Parent.LavaHook),
	-- Epic wave 1, Steam: a dart of superheated steam, a knot of steam on a hissing rope
	SteamBolt = require(script.Parent.SteamBolt),
	SteamHook = require(script.Parent.SteamHook),
	-- Epic wave 1, Plasma: a sun of plasma in a cage of arcs (its zaps by OrbZap), a plasma claw on an arc-tether
	PlasmaOrb = require(script.Parent.PlasmaOrb),
	PlasmaHook = require(script.Parent.PlasmaHook),
	-- Epic wave 1, Firestorm: a spinning ball of fire wind (its whirl by SpellStep), a lasso of fire wind on a rope of flame
	FirestormBolt = require(script.Parent.FirestormBolt),
	FirestormHook = require(script.Parent.FirestormHook),
	-- Epic wave 2, Solar Flare: a sun-dart with a comet tail, a slow little sun lashing rays, a sun-claw on a rope of
	-- sun-fire (its flare where it caught by SpellStep)
	SolarFlareBolt = require(script.Parent.SolarFlareBolt),
	SolarFlareOrb = require(script.Parent.SolarFlareOrb),
	SolarFlareHook = require(script.Parent.SolarFlareHook),
	-- Epic wave 2, Crystal Shock: a spear-point of charged ice, a geode of quartz, a three-pronged ice claw (their
	-- standing crystals by SpellStep)
	CrystalShockBolt = require(script.Parent.CrystalShockBolt),
	CrystalShockOrb = require(script.Parent.CrystalShockOrb),
	CrystalShockHook = require(script.Parent.CrystalShockHook),
	-- Epic wave 2, Dark Flame: a knot of black fire (its cling and flare by SpellStep), a swollen sun of black fire, a
	-- burning black claw on a rope of black fire
	DarkFlameBolt = require(script.Parent.DarkFlameBolt),
	DarkFlameOrb = require(script.Parent.DarkFlameOrb),
	DarkFlameHook = require(script.Parent.DarkFlameHook),
	-- Epic wave 2, Geyser: a knot of boiling water (its geyser by SpellStep), a churning ball of water that leaves a
	-- hot spring, a knot of boiling water on a rope of water
	GeyserBolt = require(script.Parent.GeyserBolt),
	GeyserOrb = require(script.Parent.GeyserOrb),
	GeyserHook = require(script.Parent.GeyserHook),
	-- Epic wave 3, Glacier: a spearhead of glacier ice (its giant spike by SpellStep), a spiked boulder of ice that
	-- bursts into a crown of spikes and a frozen field, a claw of glacier ice on a frozen line
	GlacierBolt = require(script.Parent.GlacierBolt),
	GlacierOrb = require(script.Parent.GlacierOrb),
	GlacierHook = require(script.Parent.GlacierHook),
	-- Epic wave 3, Blizzard: a knot of storm in wind ribbons (its squall at the catch), a captive storm ball that
	-- sucks snow in, a knot of packed snow on a rope of whirling wind (its whiteout on the caught body)
	BlizzardBolt = require(script.Parent.BlizzardBolt),
	BlizzardOrb = require(script.Parent.BlizzardOrb),
	BlizzardHook = require(script.Parent.BlizzardHook),
	-- Epic wave 3, Freeze: an ice spear head in a knot of freezing water (its shatter by SpellStep), a globe of water
	-- crusting over with ice that leaves a frozen puddle, a fan of ice prongs on a rope of freezing water
	FreezeBolt = require(script.Parent.FreezeBolt),
	FreezeOrb = require(script.Parent.FreezeOrb),
	FreezeHook = require(script.Parent.FreezeHook),
	-- Epic wave 3, Frostbite: a dark ball of cold mist with a pale edge (the mist clings to the struck body by
	-- SpellStep), a churning ball of cold darkness with ice shards inside (its standing mist by SpellStep), a claw of
	-- black ice on a line of cold darkness that bites while it drags
	FrostbiteBolt = require(script.Parent.FrostbiteBolt),
	FrostbiteOrb = require(script.Parent.FrostbiteOrb),
	FrostbiteHook = require(script.Parent.FrostbiteHook),
}

-- bolts being drawn, per caster, per cast number
local active: { [Instance]: { [number]: any } } = setmetatable({}, { __mode = "k" }) :: any

local function getEntry(caster: Instance, seq: number)
	local list = active[caster]
	return list and list[seq]
end

local function setEntry(caster: Instance, seq: number, entry)
	local list = active[caster]
	if not list then
		list = {}
		active[caster] = list
	end
	list[seq] = entry
end

local function impact(point: Vector3, normal: Vector3, el, blocked: boolean?)
	local cf = CFrame.lookAt(point, point + normal)
	Common.flash(point, el.Core, 0.6, 3.2, 0.12, 0.15)
	Common.flash(point, el.Primary, 1.5, 7, 0.22, 0.6)
	local holder, att = Common.anchor(cf, 2.5)
	-- 3D: a spike burst that is there for 3 frames then cuts, a hot shell bursting, a thin shockwave front
	-- racing out across the surface it hit, and a short upright air front
	Mesh.energy("SpikeBurst", { cf = Mesh.up(point, normal), scale = 1.6, grow = 1.5, time = 0.06, cut = true }, el)
	Mesh.energy(
		"Blob",
		{ cf = Mesh.up(point, normal), scale = 0.6, grow = 2.6, time = 0.16, hold = 0, alpha = { 0.2, 1 } },
		el
	)
	Mesh.energy("ThinRing", {
		cf = Mesh.up(point + normal * 0.1, normal),
		scale = Vector3.new(1, 2, 1),
		grow = Vector3.new(5.5, 1, 5.5),
		time = 0.3,
		hold = 0.1,
	}, el)
	Mesh.play("ShockFront", {
		cf = Mesh.up(point, normal),
		scale = Vector3.new(0.8, 3, 0.8),
		grow = Vector3.new(4, 0.6, 4),
		time = 0.25,
		hold = 0,
		color = el.Secondary,
		alpha = { 0.3, 1 },
	})
	Common.ring(att, Common.seq(el.Core, el.Secondary), 2, 16, 0.32, 0)
	task.delay(0.05, function()
		Common.ring(att, Common.seq(el.Primary), 1, 11, 0.38, 0.3)
	end)
	Common.sparks(att, 34, { -- hot streaks spraying off the hit
		Color = Common.seq(el.Core, el.Secondary),
		Size = Common.nseq({ { 0, 0.45 }, { 1, 0 } }),
		Speed = NumberRange.new(35, 70),
		Lifetime = NumberRange.new(0.2, 0.45),
		SpreadAngle = Vector2.new(75, 75),
		EmissionDirection = Enum.NormalId.Front,
		Acceleration = Vector3.new(0, -40, 0),
	})
	Common.burst(att, 4, { -- glow bloom
		Texture = Common.Tex.Glow,
		Color = Common.seq(el.Primary),
		Size = Common.nseq({ { 0, 3 }, { 1, 7 } }),
		Transparency = Common.nseq({ { 0, 0.35 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.25, 0.35),
		SpreadAngle = Vector2.new(180, 180),
	})
	Common.smoke(att, 7, el.Dark, { -- dark energy smoke left behind
		Speed = NumberRange.new(4, 10),
		Size = Common.nseq({ { 0, 2 }, { 1, 6 } }),
		Lifetime = NumberRange.new(0.6, 1),
		EmissionDirection = Enum.NormalId.Front,
		SpreadAngle = Vector2.new(70, 70),
	})
	-- layered detail (reference-pack style): spiky flash, hard ring with a dark twin, shards, specks
	Common.starFlash(att, el.Core, 7, 0.1)
	Common.starFlash(att, el.Primary, 10, 0.16)
	Common.sharpRing(att, el.Secondary, el.Dark, 1, 9, 0.25)
	Common.shards(att, 10, el.Secondary, { Size = Common.nseq({ { 0, 1 }, { 1, 0.15 } }) })
	Common.specks(att, 18, el.Core, el.Dark, { Speed = NumberRange.new(15, 35) })
	-- hitting the floor leaves a small cracked, scorched dent that glows for a moment
	if not blocked and normal.Y > 0.6 then
		local look = Ground.impact(point, normal, 3.2, {
			glow = el.Primary,
			glowCore = el.Core,
			glowTime = 0.7,
			crackScale = 2.2,
			slabs = 6,
			pebbleCount = 5,
			reach = 3,
		})
		if look then
			Ground.scorch(look.position, look.normal, 4)
			Common.rocks(
				att,
				8,
				look.color,
				{ Speed = NumberRange.new(14, 26), Size = Common.nseq({ { 0, 0.6 }, { 1, 0.4 } }) }
			)
		end
	end
	for _ = 1, 5 do -- lightning lashing out from the impact
		local out = (cf * CFrame.Angles(math.random() * 2 - 1, math.random() * 2 - 1, 0)).LookVector
		Common.arc(point, point + out * (3 + math.random() * 4), el.Secondary, 0.14, 0.12, nil, 4)
	end
	Common.light(holder, el.Light, 16, 4, 0.35)
	Common.sound(if blocked then "BlockHit" else "BoltImpact", point, el)
	Common.shake(0.3, 0.2, point, 30)
end

-- A blocked bolt is blown away by the wind (W-031): it glances off and fizzles out.
local function ricochet(point: Vector3, incoming: Vector3, el)
	local back = Vector3.new(-incoming.X, 0, -incoming.Z)
	back = if back.Magnitude > 1e-3 then back.Unit else Vector3.zAxis
	local side = back:Cross(Vector3.yAxis).Unit * (if math.random() < 0.5 then -1 else 1)
	local dir = (back * 0.35 + side * 0.8 + Vector3.new(0, 0.55, 0)).Unit
	local orb = Common.part({
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * 0.8,
		CFrame = CFrame.new(point),
		Color = el.Core,
	})
	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(0, 0.2, 0)
	a0.Parent = orb
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(0, -0.2, 0)
	a1.Parent = orb
	local trail = Instance.new("Trail")
	trail.Attachment0 = a0
	trail.Attachment1 = a1
	trail.Lifetime = 0.15
	trail.FaceCamera = true
	trail.LightEmission = 1
	trail.Color = Common.seq(el.Core, el.Secondary)
	trail.Transparency = Common.nseq({ { 0, 0.1 }, { 1, 1 } })
	trail.WidthScale = Common.nseq({ { 0, 1 }, { 1, 0 } })
	trail.Parent = orb
	Common.flash(point, el.Core, 0.4, 2, 0.1, 0.2)
	local _, att = Common.anchor(CFrame.lookAt(point, point + dir), 1)
	Common.sparks(att, 12, {
		Color = Common.seq(el.Core, el.Secondary),
		Speed = NumberRange.new(20, 40),
		Lifetime = NumberRange.new(0.12, 0.25),
		SpreadAngle = Vector2.new(40, 40),
		EmissionDirection = Enum.NormalId.Front,
	})
	local life, t = 0.35, 0
	local conn
	conn = RunService.RenderStepped:Connect(function(dt)
		t += dt
		orb.CFrame += dir * 55 * dt
		orb.Size = Vector3.one * 0.8 * (1 - t / life)
		if t >= life then
			conn:Disconnect()
			Common.flash(orb.Position, el.Primary, 0.6, 2.2, 0.15, 0.5)
			orb.Transparency = 1
			Common.cleanup(orb, 0.2)
		end
	end)
end

local function makeProjectile(origin: Vector3, dir: Vector3, el)
	local cf = CFrame.lookAt(origin, origin + dir)
	local core = Common.part({ -- white-hot centre
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * 1.3,
		CFrame = cf,
		Color = el.Core,
	})
	local shell = Common.part({ -- tight coloured shell
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * 2,
		CFrame = cf,
		Color = el.Primary,
		Transparency = 0.45,
		Parent = core,
	})
	local function trail(width: number, life: number, color: ColorSequence, transparency: NumberSequence)
		local a0 = Instance.new("Attachment")
		a0.Position = Vector3.new(0, width / 2, 0)
		a0.Parent = core
		local a1 = Instance.new("Attachment")
		a1.Position = Vector3.new(0, -width / 2, 0)
		a1.Parent = core
		local t = Instance.new("Trail")
		t.Attachment0 = a0
		t.Attachment1 = a1
		t.Lifetime = life
		t.FaceCamera = true
		t.LightEmission = 1
		t.Color = color
		t.Transparency = transparency
		t.WidthScale = Common.nseq({ { 0, 1 }, { 1, 0 } })
		t.Parent = core
	end
	trail(0.7, 0.18, Common.seq(el.Core, el.Secondary), Common.nseq({ { 0, 0 }, { 1, 1 } }))
	trail(1.5, 0.22, Common.seq(el.Secondary, el.Primary), Common.nseq({ { 0, 0.5 }, { 1, 1 } }))
	local center = Instance.new("Attachment")
	center.Parent = core
	Common.emitter(center, { -- streak sparks peeling off behind
		Texture = Common.Tex.Square,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Squash = Common.nseq({ { 0, 2.4 }, { 1, 2 } }),
		Rate = 60,
		Color = Common.seq(el.Core, el.Secondary),
		Size = Common.nseq({ { 0, 0.3 }, { 1, 0 } }),
		Speed = NumberRange.new(4, 12),
		Lifetime = NumberRange.new(0.15, 0.3),
		SpreadAngle = Vector2.new(180, 180),
		Drag = 4,
	})
	Common.emitter(center, { -- dark wisps for contrast
		Texture = Common.Tex.Smoke,
		Rate = 30,
		Color = Common.seq(el.Dark),
		LightEmission = 0,
		LightInfluence = 0.3,
		Size = Common.nseq({ { 0, 1.2 }, { 1, 2.6 } }),
		Transparency = Common.nseq({ { 0, 0.55 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.25, 0.4),
		Speed = NumberRange.new(0.5, 2),
		SpreadAngle = Vector2.new(180, 180),
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-150, 150),
	})
	Common.emitter(center, { -- glow halo
		Texture = Common.Tex.Glow,
		Rate = 30,
		Color = Common.seq(el.Primary),
		Size = Common.nseq({ { 0, 4 }, { 1, 5 } }),
		Transparency = Common.nseq({ { 0, 0.45 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.1, 0.15),
		LockedToPart = true,
	})
	-- 3D: twisting energy strands trailing behind the core, and a slowly turning lattice shell around it
	Mesh.energy("HelixStrands", {
		follow = function()
			return if core.Parent and core.Transparency < 1
				then core.CFrame * CFrame.new(0, 0, 1.3) * CFrame.Angles(math.pi / 2, 0, 0)
				else nil
		end,
		scale = Vector3.new(0.75, 0.9, 0.75),
		spin = Vector3.new(0, 18, 0),
		time = 8,
		hold = 1,
		alpha = { 0.1, 0.1 },
		dark = false,
	}, el)
	Mesh.play("OrbShell", {
		follow = function()
			return if core.Parent and core.Transparency < 1 then core.CFrame else nil
		end,
		scale = 0.75,
		spin = Vector3.new(4, 7, 0),
		time = 8,
		hold = 1,
		color = el.Secondary,
		alpha = { 0.35, 0.35 },
	})
	Common.light(core, el.Light, 12, 2)
	return core, shell
end

local function muzzle(origin: Vector3, dir: Vector3, el)
	Common.flash(origin, el.Core, 0.4, 2.2, 0.1, 0.1)
	local _, att = Common.anchor(CFrame.lookAt(origin, origin + dir), 1.2)
	Common.ring(att, Common.seq(el.Secondary, el.Primary), 0.8, 5, 0.18, 0.1)
	Mesh.energy("ThinRing", {
		cf = Mesh.up(origin, dir),
		scale = Vector3.new(0.4, 2, 0.4),
		grow = Vector3.new(4, 1, 4),
		time = 0.18,
		hold = 0,
		dark = false,
	}, el)
	Mesh.energy("SpikeBurst", { cf = Mesh.up(origin, dir), scale = 0.5, time = 0.05, cut = true, dark = false }, el)
	Common.sparks(att, 14, {
		Color = Common.seq(el.Core, el.Secondary),
		Speed = NumberRange.new(20, 40),
		Lifetime = NumberRange.new(0.1, 0.22),
		SpreadAngle = Vector2.new(30, 30),
		EmissionDirection = Enum.NormalId.Front,
	})
	Common.smoke(att, 4, el.Dark, {
		Speed = NumberRange.new(2, 5),
		Size = Common.nseq({ { 0, 1 }, { 1, 3 } }),
		Lifetime = NumberRange.new(0.35, 0.6),
	})
	for _ = 1, 2 do
		local out = (CFrame.lookAt(origin, origin + dir) * CFrame.Angles(math.random() - 0.5, math.random() - 0.5, 0)).LookVector
		Common.arc(origin, origin + out * 2.5, el.Secondary, 0.1, 0.08, nil, 3)
	end
	Common.sound("BoltCast", origin, el)
end

-- An Epic module that says OwnSteps = true and has a bolt look (make) draws its bolts too (EPIC_BUILD_GUIDE)
local ownCache: { [string]: any } = {}
local function ownLook(spellId: string): any
	local c = ownCache[spellId]
	if c == nil then
		local m = Own[spellId]
		if not m then
			local s = script.Parent:FindFirstChild(spellId)
			local mod = s and s:IsA("ModuleScript") and (require(s) :: any)
			m = if type(mod) == "table" and mod.OwnSteps and mod.make then mod else nil
		end
		c = m or false
		ownCache[spellId] = c
	end
	return c or nil
end

-- Start drawing a bolt. data = {caster, spell, origin, dir, seq}
function Bolt.fire(data)
	local el, spell = Common.element(data.spell)
	if getEntry(data.caster, data.seq) then
		return
	end
	local origin, dir = data.origin, data.dir
	local own = ownLook(data.spell)
	local look = own or Looks[spell.Look or ""]
	local core, shell
	if look then
		look.muzzle(origin, dir, el, data)
		core = look.make(origin, dir, el, data)
	else
		muzzle(origin, dir, el)
		core, shell = makeProjectile(origin, dir, el)
	end
	if not own then
		ElementFx.dress(core, spell.Element, el, spell.LookScale) -- the Element's half of a combo (flames, frost...)
	end
	local crackles = spell.Element == "Arcane" or spell.Element == "Lightning"
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { data.caster, Common.Folder }
	local entry = {
		core = core,
		el = el,
		done = false,
		dir = dir,
		look = look,
		caster = data.caster,
		spell = data.spell,
		origin = origin,
	}
	setEntry(data.caster, data.seq, entry)
	local traveled = 0
	local pos = origin
	local spin = 0
	local nextArc = 0
	local ignore = { data.caster, Common.Folder }
	entry.conn = RunService.RenderStepped:Connect(function(dt)
		if entry.bendTo then -- blown aside by a Wind Wall (server "BoltBend")
			pos, dir = entry.bendTo.pos, entry.bendTo.dir
			entry.dir = dir
			entry.bendTo = nil
		end
		local step = math.min(spell.Speed * dt, spell.Range - traveled)
		local hit = workspace:Spherecast(pos, spell.HitRadius * 0.6, dir * step, params)
		if hit and spell.Carry then -- a Wind Orb goes through bodies (it carries them)
			local model = hit.Instance:FindFirstAncestorOfClass("Model")
			if model and model:FindFirstChildOfClass("Humanoid") then
				table.insert(ignore, model)
				params.FilterDescendantsInstances = ignore
				hit = nil
			end
		end
		if hit then
			Bolt.finish({
				caster = data.caster,
				seq = data.seq,
				spell = data.spell,
				point = hit.Position,
				normal = hit.Normal,
			})
			return
		end
		pos += dir * step
		traveled += step
		if look then
			look.step(entry, pos, dir, dt)
			if traveled >= spell.Range - 1e-3 then
				Bolt.finish({
					caster = data.caster,
					seq = data.seq,
					spell = data.spell,
					point = pos,
					normal = -dir,
					fizzle = true,
				})
			end
			return
		end
		spin += dt * 14
		local s = 1 + math.sin(spin) * 0.1
		core.CFrame = CFrame.lookAt(pos, pos + dir)
		shell.CFrame = core.CFrame
		shell.Size = Vector3.one * 2 * s
		nextArc -= dt
		if crackles and nextArc <= 0 then -- electricity crackling around the bolt
			nextArc = 0.06
			local out = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5).Unit
			Common.arc(pos, pos + out * (1.6 + math.random() * 1.4) - dir * 1.5, el.Secondary, 0.09, 0.07, nil, 3)
		end
		if traveled >= spell.Range - 1e-3 then
			Bolt.finish({
				caster = data.caster,
				seq = data.seq,
				spell = data.spell,
				point = pos,
				normal = -dir,
				fizzle = true,
			})
		end
	end)
	task.delay(spell.Range / spell.Speed + 1, function()
		setEntry(data.caster, data.seq, nil)
	end)
end

-- End a bolt (first of: this computer's own hit test, or the server's BoltEnd).
function Bolt.finish(data)
	local entry = getEntry(data.caster, data.seq)
	local el, spell = Common.element(data.spell)
	local own = ownLook(data.spell)
	local look = own or Looks[spell.Look or ""]
	if entry and entry.done then
		if entry.look and entry.look.late then
			entry.look.late(entry, data)
		end
		return -- already ended here
	end
	if entry and look then
		entry.done = true
		entry.conn:Disconnect()
		for _, c in ipairs(entry.core:GetDescendants()) do -- the Element's dressing stops with it
			if c:IsA("ParticleEmitter") then
				c.Enabled = false
			end
		end
		look.stop(entry, data)
	elseif entry then
		entry.done = true
		entry.conn:Disconnect()
		-- let the trail finish instead of vanishing
		local core = entry.core
		for _, c in ipairs(core:GetDescendants()) do
			if c:IsA("ParticleEmitter") or c:IsA("PointLight") then
				c.Enabled = false
			end
		end
		core.Transparency = 1
		local shellPart = core:FindFirstChild("Part") :: BasePart?
		if shellPart then
			shellPart.Transparency = 1
		end
		core.CFrame = CFrame.new(data.point)
		Common.cleanup(core, 0.5)
	else
		-- server ended a bolt we never saw start: mark it so a late BoltFire is ignored
		setEntry(data.caster, data.seq, { done = true })
	end
	if data.outcome == "doused" then -- put out by a Waterfall: a hiss of steam, nothing else
		ElementFx.steam(data.point)
		return
	end
	if data.outcome == "blocked" then
		ricochet(data.point, if entry and entry.dir then entry.dir else -(data.normal or Vector3.zAxis), el)
	elseif look then
		look.impact(data, el, entry)
	elseif data.fizzle then
		Common.flash(data.point, el.Primary, 1, 3, 0.2, 0.6)
	else
		impact(data.point, data.normal or Vector3.yAxis, el, false)
	end
	if data.outcome ~= "blocked" and not data.fizzle and not own then
		ElementFx.impact(data.point, spell.Element, el, 7)
	end
end

-- A Wind Wall bent the bolt aside: carry on from there in the new direction.
function Bolt.bend(data)
	local entry = getEntry(data.caster, data.seq)
	if entry and not entry.done and entry.conn then
		entry.bendTo = { pos = data.pos, dir = data.dir }
	end
	ElementFx.puff(data.pos, "Wind", Common.Config.Spells.Elements.Wind)
end

-- Did this computer already start/end the bolt (used for own casts drawn straight away)?
function Bolt.isKnown(caster: Instance, seq: number)
	return getEntry(caster, seq) ~= nil
end

return Bolt
