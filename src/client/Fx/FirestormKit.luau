-- Shared pieces of the Firestorm family (Epic wave 1: Firestorm Bolt / Slam / Beam / Wall / Rain / Hook / Dash), so
-- the seven spells read as one family: Firestorm's deep orange flame whipped into grey ash (Config
-- Elements.Firestorm, the Rare look Fx/Firestorm.luau). Each spell still draws its own shape (W-038); this only
-- holds the pieces they share:
--   FK.spinFire(el, o)       the building block: flames (or smoke) on rings round an invisible turning part,
--                            LockedToPart, so they corkscrew as they rise; thin soft Trail ribbons climbing it
--   FK.whirl(el, o)          a fire tornado (a tapering column of turning flame, ash smoke spiralling up its
--                            outside, embers flung off the spin, a heat-lit dust skirt, a thin flame ribbon) that
--                            follows a moving foot point; o.body adds flames licking up a carried body;
--                            handle:stop() / handle:flare()
--   FK.blowOut(c, n, r, ...) fire wind blowing outward from a point over the floor (Firestorm "pushes outward")
--   FK.palmCharge(data, ...) a small fire whirl spinning up on the spell's Source (palm / both hands)
--   FK.hit(point, el, data)  flames and a wind streak ripping past a struck body; it flashes deep orange
-- Look rules (review 2026-12-10): no lattice / ribbon meshes (they read as wire baskets): the spin is real flame
-- carried round; ribbons are thin see-through Trails; the white-hot beat is short; nothing big and bright sits on
-- the caster.

local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Wind = require(script.Parent.Wind)
local FR = require(script.Parent.FireReactions)

local FK = {}

FK.ASH = Color3.fromRGB(120, 108, 98) -- ash and dust whirled up by the wind (mid grey: self-lit dust)
local NEON = Enum.Material.Neon
local PLAIN = Enum.Material.SmoothPlastic

-- ash dust (self-lit mid grey)
function FK.ash(props)
	local p = Kit.flip("DustBurst", {
		Color = ColorSequence.new(FK.ASH),
		LightInfluence = 0,
		LightEmission = 0,
	})
	for k, v in pairs(props or {}) do
		p[k] = v
	end
	return p
end

-- ===== spinning fire (the building block) =====

-- No mesh cage (review 2026-12-10: the old twisting ribbon meshes read as wire baskets). The spin is drawn the way
-- a real fire whirl shows it: an invisible part turns on its own Y axis, and flame emitters on rings of
-- attachments round it are LockedToPart, so every flame is carried round as it rises and traces a spiral. Thin
-- soft Trails climbing round it add a see-through ribbon of flame.
export type Spinner = {
	part: BasePart,
	-- cf: the column's centre (its Y axis is the spin axis); h, w: height and width now; dt: frame time
	place: (cf: CFrame, h: number, w: number, dt: number) -> (),
	off: () -> (), -- stop emitting (the flames already out keep spinning while place() is still called)
	destroy: () -> (),
	emitters: { ParticleEmitter },
}

-- A ring of emitters round the axis. y: height as a fraction of h (-0.5 bottom .. 0.5 top), r: radius as a
-- fraction of w, n: emitters on the ring, props: the emitter (built for this ring; LockedToPart is set here).
export type Ring = { y: number, r: number, n: number, props: any }

-- o: rings ({ Ring }), spin (rad/s), ribbons (count, 0; each band is 0.14 * h tall), alpha (ribbon transparency,
-- 0.62), climb (ribbon trips up the column per second, 1.6), life (safety cleanup, 10 s)
function FK.spinFire(el, o): Spinner
	local part = Common.part({ Size = Vector3.one * 0.2, Transparency = 1 })
	Common.cleanup(part, o.life or 10)
	local spin = o.spin or 11
	local turn = math.random() * 6.28
	local list: { ParticleEmitter } = {}
	local atts: { { att: Attachment, ring: Ring, a: number } } = {}
	for _, ring in ipairs(o.rings) do
		for i = 1, ring.n do
			local att = Instance.new("Attachment")
			att.Parent = part
			local props = table.clone(ring.props)
			props.LockedToPart = true
			table.insert(list, Common.emitter(att, props))
			table.insert(atts, { att = att, ring = ring, a = (i / ring.n) * math.pi * 2 + ring.y * 2 })
		end
	end
	-- the ribbons: a thin band of flame climbing round the column (a Trail between two attachments)
	local ribbons = {}
	for i = 1, o.ribbons or 0 do
		local a0 = Instance.new("Attachment")
		a0.Parent = part
		local a1 = Instance.new("Attachment")
		a1.Parent = part
		local tr = Instance.new("Trail")
		tr.Attachment0, tr.Attachment1 = a0, a1
		tr.Lifetime = 0.4
		tr.MinLength = 0.05
		tr.FaceCamera = false
		tr.LightEmission = 1
		tr.LightInfluence = 0
		tr.Texture = Common.Tex.Swoosh
		tr.TextureMode = Enum.TextureMode.Stretch
		tr.Color = Common.seq(el.Secondary, el.Primary)
		local a = o.alpha or 0.62
		tr.Transparency = Common.nseq({ { 0, 1 }, { 0.08, a }, { 0.5, math.min(a + 0.15, 0.95) }, { 1, 1 } })
		tr.WidthScale = Common.nseq({ { 0, 1 }, { 1, 0.35 } })
		tr.Parent = part
		table.insert(ribbons, { a0 = a0, a1 = a1, tr = tr, phase = (i - 1) / math.max(o.ribbons, 1), last = 2 })
	end
	local climb = o.climb or 1.6 -- ribbon trips up the column per second
	local on = true
	local h: Spinner = {} :: any
	h.part = part
	h.emitters = list
	function h.place(cf: CFrame, hh: number, ww: number, dt: number)
		if not part.Parent then
			return
		end
		turn += spin * dt
		part.CFrame = cf * CFrame.Angles(0, turn, 0)
		for _, it in ipairs(atts) do
			local r = it.ring.r * ww
			it.att.Position = Vector3.new(math.cos(it.a) * r, it.ring.y * hh, math.sin(it.a) * r)
		end
		local t = os.clock()
		for _, rb in ipairs(ribbons) do
			local k = (t * climb + rb.phase) % 1
			-- tapering: wide at the foot, tight at the top; the band climbs and turns faster than the part
			local r = ww * (0.36 - 0.16 * k)
			local a = k * math.pi * 3 * (if spin >= 0 then 1 else -1)
			local y = (-0.5 + k * 0.92) * hh
			local band = hh * 0.14
			rb.a0.Position = Vector3.new(math.cos(a) * r, y, math.sin(a) * r)
			rb.a1.Position = Vector3.new(math.cos(a) * r * 0.92, y + band, math.sin(a) * r * 0.92)
			if k < rb.last then -- back at the foot: start a new band (no streak down the column)
				rb.tr:Clear()
			end
			rb.last = k
		end
	end
	function h.off()
		if not on then
			return
		end
		on = false
		for _, e in ipairs(list) do
			e.Enabled = false
		end
		for _, rb in ipairs(ribbons) do
			rb.tr.Enabled = false
		end
	end
	function h.destroy()
		on = false
		part:Destroy()
	end
	return h
end

-- the flames of a fire whirl, for a ring: size (studs at their widest), rise (studs/s up the axis; negative: down
-- it, e.g. streaming back off a flying ball), life {min,max}, rate (per emitter), light (LightEmission, 0.5)
function FK.whirlFlame(el, size: number, rise: number, life: { number }, rate: number, light: number?)
	return FR.flame({
		Color = Common.seq(el.Secondary, el.Primary, el.Primary:Lerp(el.Dark, 0.45)),
		EmissionDirection = Enum.NormalId.Top,
		SpreadAngle = Vector2.new(10, 10),
		Speed = NumberRange.new(math.min(rise * 0.8, rise * 1.15), math.max(rise * 0.8, rise * 1.15)),
		Size = Common.nseq({ { 0, size * 0.55 }, { 0.25, size }, { 1, size * 0.3 } }),
		Transparency = Common.nseq({ { 0, 0.4 }, { 0.15, 0.1 }, { 0.65, 0.35 }, { 1, 1 } }),
		Lifetime = NumberRange.new(life[1], life[2]),
		Rate = rate,
		LightEmission = light or 0.5,
		RotSpeed = NumberRange.new(-80, 80),
	})
end

-- dark ash smoke spiralling up the outside of a whirl (heat-lit at its foot, grey as it climbs)
function FK.whirlSmoke(el, size: number, rise: number, life: { number }, rate: number)
	return FR.smoke(el.Dark, {
		Color = Common.seq(FK.ASH:Lerp(el.Light, 0.35), el.Dark:Lerp(FK.ASH, 0.55), el.Dark),
		LightInfluence = 0,
		EmissionDirection = Enum.NormalId.Top,
		SpreadAngle = Vector2.new(35, 35),
		Speed = NumberRange.new(rise * 0.8, rise * 1.2),
		Size = Common.nseq({ { 0, size * 0.45 }, { 1, size } }),
		Transparency = Common.nseq({ { 0, 1 }, { 0.15, 0.55 }, { 0.7, 0.7 }, { 1, 1 } }),
		Lifetime = NumberRange.new(life[1], life[2]),
		Rate = rate,
		RotSpeed = NumberRange.new(-60, 60),
	})
end

-- ===== a spinning column of fire wind =====

export type Whirl = { stop: (fast: boolean?) -> (), flare: () -> (), alive: () -> boolean }

-- A fire tornado: a tapering column of real flame turning as it rises, dark ash smoke spiralling up its outside,
-- embers flung off the spin, a heat-lit dust skirt at its foot, a thin see-through ribbon of flame climbing it.
-- o: where() -> Vector3? (the foot; nil ends it), time, height, width, lod, alpha (ribbon transparency, 0.62),
-- grow (s to full size, 0.12), spin (radians/s, 11), ash (smoke, default true), flames (flame rate scale, 1),
-- body (a Model caught in it: flames licking up its torso and legs while it lasts)
function FK.whirl(el, o): Whirl
	local lod = o.lod or 1
	local lo = math.max(lod, 0.4)
	local h0, w0 = o.height or 7, o.width or 5
	local spin = o.spin or 11
	local fl = (o.flames or 1) * lo
	local life = (o.time or 1) + 4
	-- 1. the flame column, tapering: a wide ring of big flames at the foot, a tighter one at mid height, a tight
	--    ring of thin flames near the top; each rises into the next. They turn with the part, so the flames
	--    corkscrew up.
	local nLow = if lod >= 0.75 then 3 else 2
	local nUp = if lod >= 0.75 then 2 else 1
	local core = FK.spinFire(el, {
		spin = spin * 0.75,
		life = life,
		alpha = o.alpha or 0.62,
		ribbons = if lod >= 0.75 then 2 elseif lod >= 0.4 then 1 else 0,
		rings = {
			{ y = -0.46, r = 0.3, n = nLow, props = FK.whirlFlame(el, w0 * 0.42, h0 * 0.8, { 0.45, 0.6 }, 15 * fl) },
			{ y = -0.12, r = 0.22, n = nUp, props = FK.whirlFlame(el, w0 * 0.33, h0 * 0.8, { 0.4, 0.55 }, 14 * fl) },
			{
				y = 0.18,
				r = 0.15,
				n = nUp,
				props = FK.whirlFlame(el, w0 * 0.22, h0 * 0.6, { 0.35, 0.5 }, 11 * fl, 0.45),
			},
		},
	})
	local spinners = { core }
	-- 2. ash smoke spiralling up the outside (turning slower, wider, from mid height to above the top)
	local smoke: Spinner? = nil
	if o.ash ~= false then
		smoke = FK.spinFire(el, {
			spin = spin * 0.4,
			life = life,
			rings = {
				{
					y = 0.05,
					r = 0.4,
					n = if lod >= 0.75 then 3 elseif lod >= 0.5 then 2 else 1,
					props = FK.whirlSmoke(el, w0 * 0.75, h0 * 0.55, { 0.9, 1.3 }, 5 * lo),
				},
			},
		})
		table.insert(spinners, smoke)
	end
	-- 3. embers flung off the spin (an attachment riding the turning part, throwing them along its turn)
	local emberAtt = Instance.new("Attachment")
	emberAtt.Parent = core.part
	local sgn = if spin >= 0 then -1 else 1
	local embers = Common.emitter(
		emberAtt,
		FR.embers(el, {
			Rate = 26 * lod,
			Speed = NumberRange.new(8, 15),
			SpreadAngle = Vector2.new(25, 25),
			EmissionDirection = Enum.NormalId.Top,
			Acceleration = Vector3.new(0, 4, 0),
			Drag = 1.8,
			Lifetime = NumberRange.new(0.5, 0.9),
		})
	)
	-- 4. the dust skirt at its foot, lit warm by the fire, rolling outward
	local dustAtt = Instance.new("Attachment")
	dustAtt.Parent = core.part
	local dust = Common.emitter(
		dustAtt,
		FK.ash({
			Color = Common.seq(FK.ASH:Lerp(el.Light, 0.4), FK.ASH),
			LightEmission = 0.1,
			EmissionDirection = Enum.NormalId.Right,
			SpreadAngle = Vector2.new(180, 8),
			Rate = 14 * lo,
			Speed = NumberRange.new(w0 * 0.9, w0 * 1.6),
			Drag = 2.5,
			Acceleration = Vector3.new(0, 1.5, 0),
			Size = Common.nseq({ { 0, w0 * 0.2 }, { 1, w0 * 0.55 } }),
			Transparency = Common.nseq({ { 0, 1 }, { 0.15, 0.5 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.6, 0.9),
			RotSpeed = NumberRange.new(-150, 150),
		})
	)
	local extra: { ParticleEmitter } = { embers, dust }
	-- 5. a body caught in it: flames licking up its torso and legs (no cage round it)
	if o.body then
		for _, name in ipairs({ "UpperTorso", "LowerTorso", "LeftUpperLeg", "RightUpperLeg", "Torso" }) do
			local p = o.body:FindFirstChild(name)
			if p and p:IsA("BasePart") and (name ~= "LeftUpperLeg" and name ~= "RightUpperLeg" or lod >= 0.5) then
				table.insert(
					extra,
					Common.emitter(
						p,
						FR.flame({
							Color = Common.seq(el.Secondary, el.Primary),
							EmissionDirection = Enum.NormalId.Top,
							SpreadAngle = Vector2.new(20, 20),
							Speed = NumberRange.new(2, 4),
							Acceleration = Vector3.new(0, 6, 0),
							Size = Common.nseq({ { 0, 0.9 }, { 0.3, 1.3 }, { 1, 0.3 } }),
							Transparency = Common.nseq({ { 0, 0.3 }, { 0.2, 0.1 }, { 0.7, 0.4 }, { 1, 1 } }),
							Lifetime = NumberRange.new(0.25, 0.4),
							Rate = 18 * lo,
							LightEmission = 0.5,
						})
					)
				)
			end
		end
	end
	local t0 = os.clock()
	local state = "on" -- "on" | "off" (dying down) | "flare" (blowing apart) | "gone"
	local tEnd = 0
	local last = Vector3.zero
	local function allOff()
		for _, s in ipairs(spinners) do
			s.off()
		end
		for _, e in ipairs(extra) do
			e.Enabled = false
		end
		for i = 3, #extra do -- body licks: gone once their flames have burnt out
			Common.cleanup(extra[i], 0.6)
		end
	end
	Kit.every(function(dt, t)
		if state == "gone" then
			return false
		end
		local foot = if state == "on" then o.where() else last
		if state == "on" and (not foot or t >= (o.time or 1)) then
			state = "off"
			tEnd = t
			foot = foot or last
			allOff()
		end
		last = foot :: Vector3
		local k = math.min(t / (o.grow or 0.12), 1)
		local e = 1 - (1 - k) ^ 2
		local out, widen = 0, 1
		if state ~= "on" then
			out = math.clamp((t - tEnd) / 0.3, 0, 1)
			if state == "flare" then
				widen = 1 + out * 1.4
			end
		end
		-- the flames already out keep turning until they burn out, then it's gone
		if state ~= "on" and t - tEnd > 1.4 then
			state = "gone"
			for _, s in ipairs(spinners) do
				s.destroy()
			end
			return false
		end
		local h = h0 * (0.35 + 0.65 * e) * (if state == "flare" then 1 + out * 0.4 else 1)
		local w = w0 * (0.5 + 0.5 * e) * widen
		local cf = CFrame.new(last + Vector3.new(0, h * 0.5, 0))
		for _, s in ipairs(spinners) do
			s.place(cf, h, w, dt)
		end
		emberAtt.CFrame =
			CFrame.fromMatrix(Vector3.new(w * 0.3, -h * 0.15, 0), Vector3.xAxis, Vector3.new(0, 0.55, sgn).Unit)
		dustAtt.Position = Vector3.new(0, -h * 0.47, 0)
		dust.Rate = if state == "on" then 14 * lo * e else 0
		return true
	end)
	local handle = {}
	function handle.stop(fast: boolean?)
		if state == "on" then
			state = "off"
			tEnd = os.clock() - t0
			if fast then
				tEnd -= 0.15
			end
			allOff()
		end
	end
	-- blows apart: widens, stretches up, a burst of flame and ash thrown off the spin
	function handle.flare()
		if state == "on" or state == "off" then
			state = "flare"
			tEnd = os.clock() - t0
			allOff()
			local mid = last + Vector3.new(0, h0 * 0.45, 0)
			Kit.flipBurst(mid, "FireBurstHD", 8, {
				Color = Common.seq(el.Secondary, el.Primary),
				Size = Common.nseq({ { 0, w0 * 0.35 }, { 1, w0 * 0.7 } }),
				Transparency = Common.nseq({ { 0, 0.1 }, { 0.6, 0.35 }, { 1, 1 } }),
				Speed = NumberRange.new(w0 * 2.5, w0 * 4),
				Drag = 4,
				SpreadAngle = Vector2.new(180, 30),
				EmissionDirection = Enum.NormalId.Right,
				Acceleration = Vector3.new(0, 8, 0),
				Lifetime = NumberRange.new(0.35, 0.5),
				LightEmission = 0.5,
			}, { lod = lod })
			Kit.flipBurst(mid, "SmokeRoll", 5, {
				Color = ColorSequence.new(el.Dark:Lerp(FK.ASH, 0.55)),
				LightEmission = 0,
				LightInfluence = 0,
				Size = Common.nseq({ { 0, w0 * 0.4 }, { 1, w0 * 1.1 } }),
				Transparency = Common.nseq({ { 0, 0.5 }, { 0.6, 0.65 }, { 1, 1 } }),
				Speed = NumberRange.new(w0 * 1.2, w0 * 2),
				Drag = 3,
				SpreadAngle = Vector2.new(180, 40),
				EmissionDirection = Enum.NormalId.Right,
				Acceleration = Vector3.new(0, 4, 0),
				Lifetime = NumberRange.new(0.8, 1.1),
			}, { lod = lod })
		end
	end
	function handle.alive(): boolean
		return state == "on"
	end
	return handle :: any
end

-- ===== fire wind blowing outward over the floor =====

-- center on the floor, n its normal, radius in studs. o: time (s the wave takes, 0.3), star (size, radius * 0.7),
-- crescents (count, 5), sound (true)
function FK.blowOut(center: Vector3, n: Vector3, radius: number, el, budget, o: any?)
	o = o or {}
	local time = o.time or 0.3
	Kit.starFlash(center + n * 1.2, el.Primary, o.star or math.min(radius * 0.7, 8), 2, { core = el.Core })
	local _, low = Common.anchor(CFrame.lookAt(center + n * 0.9, center + n * 2), 2.5)
	-- a skirt of flame rolling outward over the floor, ash smoke rolling behind it
	Kit.flipBurst(low, "FireBurstHD", 12, {
		Color = Common.seq(el.Secondary, el.Primary),
		Size = Common.nseq({ { 0, 2 }, { 1, math.max(radius * 0.3, 2.5) } }),
		Transparency = Common.nseq({ { 0, 0.05 }, { 0.6, 0.3 }, { 1, 1 } }),
		Speed = NumberRange.new(radius / time * 0.8, radius / time),
		Drag = 4,
		SpreadAngle = Vector2.new(180, 6),
		EmissionDirection = Enum.NormalId.Right,
		Acceleration = Vector3.new(0, 4, 0),
		Lifetime = NumberRange.new(0.4, 0.55),
		LightEmission = 0.5,
	}, { budget = budget })
	task.delay(0.06, function()
		Kit.flipBurst(low, "SmokeRoll", 8, {
			Color = ColorSequence.new(el.Dark:Lerp(FK.ASH, 0.55)),
			LightEmission = 0,
			LightInfluence = 0.3,
			Size = Common.nseq({ { 0, 2.5 }, { 1, math.max(radius * 0.5, 4) } }),
			Transparency = Common.nseq({ { 0, 0.45 }, { 0.6, 0.6 }, { 1, 1 } }),
			Speed = NumberRange.new(radius / time * 0.55, radius / time * 0.75),
			Drag = 3,
			SpreadAngle = Vector2.new(180, 8),
			EmissionDirection = Enum.NormalId.Right,
			Acceleration = Vector3.new(0, 3, 0),
			Lifetime = NumberRange.new(0.8, 1.1),
		}, { budget = budget })
	end)
	-- a thin pale ring skimming the floor ahead of it, a ring of air thrown out at waist height
	Wind.ring(Mesh.up(center + n * 0.15, n), 1, radius, time, el.Secondary, 0.25)
	if Mesh.has("GustRing") then
		local s0 = 0.5
		Mesh.play("GustRing", {
			cf = Mesh.up(center + n * 1.3, n),
			scale = Vector3.new(s0, 1.6, s0),
			grow = Vector3.new(radius * 2 / 2.47 / s0, 0.4, radius * 2 / 2.47 / s0),
			time = time * 1.2,
			hold = 0.1,
			color = el.Primary,
			material = NEON,
			alpha = { 0.6, 1 },
		})
	end
	-- crescents of fire wind spun out round it
	Wind.crescentRing(center + n * 1.6, n, o.crescents or 5, math.max(radius * 0.45, 2), {
		el = el,
		color = el.Secondary,
		time = 0.3,
		sweep = 1.2,
		budget = budget,
		minor = true,
		alternate = true,
	})
	-- embers thrown out with the wind
	task.delay(0.035, function()
		Kit.sparks(center + n, 26, {
			el = el,
			dir = n,
			spread = 85,
			speed = { radius * 3, radius * 5.5 },
			life = { 0.2, 0.45 },
			gravity = 25,
			drag = 3,
			budget = budget,
		})
	end)
	Kit.floorLight(center, el.Light, math.min(radius * 1.6, 22), 2, 0.45, { budget = budget })
	if o.sound ~= false then
		Common.sound("GustCast", center)
	end
end

-- a dark spiral scorch on the floor (the wind's path), lying a moment and fading
function FK.scorch(center: Vector3, n: Vector3, radius: number, el, life: number?)
	Mesh.play("Swirl", {
		cf = Mesh.up(center + n * 0.08, n, math.random() * 6),
		scale = Vector3.new(radius * 0.35, 0.3, radius * 0.35),
		time = life or 2.5,
		hold = 0.5,
		color = el.Dark,
		material = PLAIN,
		alpha = { 0.25, 1 },
	})
end

-- ===== the charge: a small fire whirl spinning up on the Source =====

-- o: size (studs across at full charge, 1.2), light (true). Returns { stop(cancelled), at() } or nil.
function FK.palmCharge(data, windUp: number, o: any?)
	o = o or {}
	local char: Model = data.caster
	local p0 = char and Common.castPoint(char, data.spell)
	if not p0 then
		return nil
	end
	local el = Common.element(data.spell)
	local lod = Kit.budget.lod(p0, Kit.isMine(char))
	local size = o.size or 1.2
	local at = p0
	-- a little fire whirl: flames corkscrewing up round the palm, one thin ribbon climbing it (no mesh cage)
	local whirl = FK.spinFire(el, {
		spin = 13,
		life = windUp + 3,
		alpha = 0.55,
		ribbons = if lod >= 0.5 then 1 else 0,
		climb = 2.4,
		rings = {
			{
				y = -0.4,
				r = 0.35,
				n = 2,
				props = FK.whirlFlame(el, size * 0.55, size * 2.4, { 0.25, 0.35 }, 22),
			},
		},
	})
	local core = Common.part({
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * 0.1,
		Color = el.Core,
		Material = NEON,
		Transparency = 0.15,
		CFrame = CFrame.new(p0),
	})
	local _, att = Common.anchor(CFrame.new(p0), windUp + 1.5)
	local pull = Common.emitter(att, { -- ash and embers spiralling in
		Texture = Common.Tex.Specs,
		Color = Common.seq(el.Secondary, FK.ASH),
		LightEmission = 0.6,
		Size = Common.nseq({ { 0, 0.18 }, { 1, 0.05 } }),
		Shape = Enum.ParticleEmitterShape.Sphere,
		ShapeInOut = Enum.ParticleEmitterShapeInOut.InAndOut,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		Speed = NumberRange.new(-9, -6),
		Lifetime = NumberRange.new(0.25, 0.35),
		Rate = 40 * lod,
	})
	local light = if o.light ~= false
		then Kit.floorLight(p0, el.Light, 10, 1.6, 0.4, { grow = windUp, mine = Kit.isMine(char) })
		else nil
	Common.sound("CastCharge", p0)
	Common.sound("GustCast", p0)
	local done = false
	local after = 0 -- frames the stopped whirl keeps turning so its last flames burn out on the spin
	Kit.every(function(dt, t)
		if done then
			after += dt
			if after < 0.4 and char.Parent then
				whirl.place(CFrame.new(at), size * 1.4, size, dt)
				return true
			end
			whirl.destroy()
			return false
		end
		if not char.Parent then
			whirl.destroy()
			return false
		end
		local k = math.clamp(t / math.max(windUp, 0.05), 0, 1)
		local e = 1 - (1 - k) ^ 2
		local p = Common.castPoint(char, data.spell)
		if p then
			at = p
		end
		local s = size * (0.3 + 0.7 * e)
		whirl.place(CFrame.new(at + Vector3.new(0, s * 0.35, 0)), s * 1.4, s, dt)
		for _, em in ipairs(whirl.emitters) do
			em.Rate = 10 + 22 * e
		end
		core.Size = Vector3.one * (0.1 + size * 0.28 * e)
		core.CFrame = CFrame.new(at)
		att.WorldPosition = at
		return true
	end)
	local handle = {}
	function handle.at(): Vector3
		return at
	end
	function handle.stop(cancelled: boolean)
		if done then
			return
		end
		done = true
		whirl.off()
		pull.Enabled = false
		if cancelled then
			Kit.popLight(light, true)
			Kit.fade(core, 0.2, { thin = "XZ" })
			Kit.sparks(at, 10, { el = el, speed = { 8, 16 }, gravity = 40, life = { 0.2, 0.35 }, lod = lod })
			Common.sound("CastFizzle", at)
		else
			Kit.popLight(light)
			core:Destroy()
		end
	end
	return handle
end

-- ===== a struck body =====

-- flames and a wind streak ripping past it along the push; it flashes deep orange (once a second at most)
function FK.hit(point: Vector3, el, data, size: number?)
	local s = size or 1
	local budget = Kit.budget.new(point, Kit.isMine(data and data.caster, data and data.victim))
	local dir: Vector3 = (data and data.dir) or Vector3.zAxis
	if dir.Magnitude < 0.1 then
		dir = Vector3.zAxis
	end
	dir = dir.Unit
	Kit.starFlash(point, el.Primary, 2.6 * s, 2, { pop = false })
	Kit.flipBurst(point, "FireBurstHD", 4, {
		Color = Common.seq(el.Secondary, el.Primary),
		Size = Common.nseq({ { 0, 1.4 * s }, { 1, 3.2 * s } }),
		Speed = NumberRange.new(4, 8),
		Acceleration = Vector3.new(0, 6, 0) + dir * 12,
		Lifetime = NumberRange.new(0.35, 0.5),
	}, { budget = budget })
	Kit.sparks(
		point,
		12,
		{ el = el, dir = dir, spread = 40, speed = { 30, 55 }, life = { 0.15, 0.3 }, budget = budget }
	)
	Kit.slash(CFrame.lookAt(point, point + dir) * CFrame.Angles(0, 0, math.rad(80)), {
		el = el,
		size = 5 * s,
		time = 0.16,
		sweep = 1.2,
	})
	FR.overlay(data and data.victim, el.Primary)
end

return FK
