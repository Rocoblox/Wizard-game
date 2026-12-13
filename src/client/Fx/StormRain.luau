-- Storm Rain look (Epic pilot, Lightning + Wind + Rain = a Rain made of Storm, Wizard Combo Spells §6; Shock +
-- Knockback). Server: Forms/Rain.luau -> Forms/SeekRain.luau ("RainCast" for the warning, SpellStep "strike" per
-- strike and "fade"). Look rules: Phase C/E (Docs/VfxReference/KIT.md). Colours: Config Elements.Storm (steel-blue
-- lightning, pale electric white-blue, slate cloud). Reads as Storm (the slate thundercloud alive with its own wind,
-- Fx/Storm.luau) but is its own spell (W-038): not one small cloud hunting one person, but a wide low storm deck
-- over the whole circle, pouring rain, its lightning running across its belly to whoever stands under it.
--
-- In plain words, phase by phase:
--   charge   (pose "StormRain": both hands raised high, palms up) Storm's charge: current crackling between the
--            palms, a whirl of pale wind ribbons round the hands, tightening.
--   warning  a bolt cracks from the hands up into the sky. Over the aimed circle a wide slate storm deck rolls in
--            low, lit from inside by flickers; a ring of wind spins under it; rain starts falling out of it, thin
--            then heavy; on the ground a thin steel-blue ring marks the circle, dust whirls along it and static
--            crawls over the floor inside.
--   strike   (each, from the server) sheet lightning runs across the deck's belly to above the spot (it "finds"
--            the person it hunts), then the return stroke: a white-hot forked channel straight down, re-striking
--            and thinning; at the ground a star, an electric starburst, (35 ms) a splash, (60 ms) a gust ring with
--            crescents of wind and dust, streak sparks, a shock ring, kicked-up stones, and a Lichtenberg burn that
--            cools and stays. Anyone struck flashes steel-blue with current crawling over them.
--   fade     a last flicker; the rain thins out, the wind unwinds, the deck breaks up and thins away.
--   hit      steel-blue overlay with arcs (Shock.hit), once a second at most per body.
--
-- Interface: StormRain.charge(data, windUp) (Fx/Charge.luau OWN), StormRain.cast(data) (Fx/Rain.luau Own),
-- StormRain.strike / fade (SpellStep), StormRain.hit(point, el, data) (BodyHit via Fx/init.luau).

local Common = require(script.Parent.Common)
local Earth = require(script.Parent.Earth)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Shock = require(script.Parent.Shock)
local Storm = require(script.Parent.Storm)
local Wind = require(script.Parent.Wind)

local StormRain = {}

local CLOUD = Color3.fromRGB(46, 52, 66) -- Storm's slate
local DUST = Color3.fromRGB(196, 190, 176)
local HIGH = 20 -- how high the deck hangs over the circle

local function randomFlat(): Vector3
	local a = math.random() * math.pi * 2
	return Vector3.new(math.cos(a), 0, math.sin(a))
end

type Deck = {
	holder: BasePart,
	belly: Attachment,
	emitters: { ParticleEmitter },
	rain: ParticleEmitter,
	vortex: any,
	rings: { BasePart },
	center: Vector3,
	ground: Vector3,
	radius: number,
	alive: boolean,
	lod: number,
}
local decks: { [Instance]: Deck } = setmetatable({}, { __mode = "k" }) :: any

local function bellyFlash(d: Deck, size: number, at: Vector3?)
	local att = d.belly
	if at then
		att = Instance.new("Attachment")
		att.WorldPosition = at
		att.Parent = d.holder
		task.delay(0.3, function()
			att:Destroy()
		end)
	end
	Common.burst(att, 1, {
		Texture = Common.Tex.GlowSoft or Common.Tex.Glow,
		Color = ColorSequence.new(Shock.ARC),
		LightEmission = 1,
		Size = NumberSequence.new(size),
		Transparency = Common.nseq({ { 0, 0.5 }, { 1, 1 } }),
		Speed = NumberRange.new(0.01),
		Lifetime = NumberRange.new(0.08, 0.12),
	})
end

-- ===== charge: Storm's (current between the raised palms, wind round them) =====

function StormRain.charge(data, windUp: number)
	return Storm.charge(data, windUp)
end

-- ===== the warning: the storm deck rolls in over the circle =====

function StormRain.cast(data)
	local caster: Model = data.caster
	local el, spell = Common.element(data.spell)
	local point: Vector3 = data.point
	local r: number = spell.Radius
	local warning: number = data.warning or spell.Warning
	local total = warning + spell.Drops * (data.gap or spell.DropGap) + 1.5
	local look = Kit.findGround(point + Vector3.new(0, 3, 0), Vector3.yAxis, 12)
	local gp = if look then look.position else point
	local gn = if look then look.normal else Vector3.yAxis
	local center = gp + Vector3.new(0, HIGH, 0)
	local budget = Kit.budget.new(gp, Kit.isMine(caster))
	local lod = budget.lod
	if decks[caster] then
		StormRain.fade({ caster = caster })
	end

	-- release: a bolt from the hands up into the sky
	local from = Common.castPoint(caster, data.spell)
	if from then
		Kit.starFlash(from, el.Primary, 4, 2, { pop = false })
		Shock.bolt(
			from,
			from + Vector3.new((math.random() - 0.5) * 3, 30, (math.random() - 0.5) * 3),
			0.5,
			0.16,
			false,
			el.Primary
		)
		Common.sound("ZapStrike", from)
	end
	Common.sound("CloudCast", gp)
	Common.sound("RainWarn", gp)

	-- the deck: a wide flat layer of boiling slate cloud, dark underside
	local holder = Common.part({
		Size = Vector3.new(r * 2.4, 3, r * 2.4),
		CFrame = CFrame.new(center),
		Transparency = 1,
	})
	Common.cleanup(holder, total + 3)
	local emitters: { ParticleEmitter } = {}
	local body = Common.emitter(holder, {
		Texture = Common.Tex.SmokeSim,
		FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4,
		FlipbookMode = Enum.ParticleFlipbookMode.OneShot,
		Color = Common.seq(CLOUD, el.Dark),
		LightEmission = 0,
		LightInfluence = 0.35,
		Size = Common.nseq({ { 0, r * 0.7 }, { 1, r * 1.2 } }),
		Transparency = Common.nseq({ { 0, 1 }, { 0.2, 0.1 }, { 0.8, 0.2 }, { 1, 1 } }),
		Speed = NumberRange.new(0.5, 1.5),
		SpreadAngle = Vector2.new(180, 20),
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-30, 30),
		Lifetime = NumberRange.new(1.4, 1.8),
		Shape = Enum.ParticleEmitterShape.Box,
		Rate = if lod >= 0.5 then 26 else 12,
	})
	table.insert(emitters, body)
	-- it rolls in from the edge: a burst of cloud blooming out over the circle
	Common.burst(holder, if lod >= 0.5 then 10 else 5, {
		Texture = Common.Tex.SmokeSim,
		FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4,
		FlipbookMode = Enum.ParticleFlipbookMode.OneShot,
		Color = Common.seq(CLOUD, el.Dark),
		LightInfluence = 0.35,
		Size = Common.nseq({ { 0, r * 0.6 }, { 1, r * 1.2 } }),
		Transparency = Common.nseq({ { 0, 0.3 }, { 1, 1 } }),
		Speed = NumberRange.new(10, 16),
		Drag = 4,
		SpreadAngle = Vector2.new(180, 10),
		Lifetime = NumberRange.new(0.9, 1.2),
	})
	local belly = Instance.new("Attachment")
	belly.Position = Vector3.new(0, -1.8, 0)
	belly.Parent = holder
	-- the rain: thin fast streaks out of the whole deck, light at first, heavy once the strikes start
	local rain = Common.emitter(holder, {
		Texture = Common.Tex.Square,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Squash = NumberSequence.new(6),
		Color = Common.seq(el.Secondary, el.Primary),
		LightEmission = 0.3,
		LightInfluence = 0.5,
		Size = NumberSequence.new(0.07),
		Transparency = Common.nseq({ { 0, 0.45 }, { 1, 0.6 } }),
		Speed = NumberRange.new(70, 85),
		Acceleration = Vector3.new(6, 0, 3), -- the wind drives it slant
		EmissionDirection = Enum.NormalId.Bottom,
		SpreadAngle = Vector2.new(4, 4),
		Lifetime = NumberRange.new(HIGH / 80, HIGH / 75),
		Shape = Enum.ParticleEmitterShape.Box,
		Rate = 20 * lod,
	})
	table.insert(emitters, rain)
	budget:take("emitters", #emitters)
	local vortex = Wind.vortex({ n = if lod >= 0.5 then 6 else 3, color = el.Secondary, life = total + 2 })

	-- the circle on the ground: a thin steel-blue ring and a dark twin just outside it
	local rings: { BasePart } = {}
	if Mesh.has("RingThin") then
		local ring = Mesh.clone("RingThin", { Material = Enum.Material.Neon, Color = el.Primary, Transparency = 0.5 })
		local dark =
			Mesh.clone("RingThin", { Material = Enum.Material.SmoothPlastic, Color = el.Dark, Transparency = 0.5 })
		if ring and dark then
			local s = ring.Size
			ring.Size = Vector3.new(s.X * r, s.Y * 2, s.Z * r)
			dark.Size = Vector3.new(s.X * r * 1.05, s.Y * 3, s.Z * r * 1.05)
			ring.CFrame = Mesh.up(gp + gn * 0.08, gn)
			dark.CFrame = Mesh.up(gp + gn * 0.06, gn)
			Common.cleanup(ring, total + 1)
			Common.cleanup(dark, total + 1)
			rings = { ring, dark }
			-- the ring draws itself in: it grows from the middle on the first frames
			ring.Size = Vector3.new(s.X * r * 0.3, s.Y * 2, s.Z * r * 0.3)
			Common.tween(ring, 0.25, { Size = Vector3.new(s.X * r, s.Y * 2, s.Z * r) })
		end
	end
	Kit.floorLight(gp, el.Light, r * 1.3, 1.1, total, { budget = budget, grow = warning })

	local d: Deck = {
		holder = holder,
		belly = belly,
		emitters = emitters,
		rain = rain,
		vortex = vortex,
		rings = rings,
		center = center,
		ground = gp,
		radius = r,
		alive = true,
		lod = lod,
	}
	decks[caster] = d

	-- the warning ramps up: rain gets heavier, the deck flickers more, a gust ring at the end
	task.delay(warning * 0.6, function()
		if d.alive then
			rain.Rate = 60 * math.max(lod, 0.4)
		end
	end)
	task.delay(math.max(warning - 0.12, 0), function()
		if d.alive then
			bellyFlash(d, r * 3)
			Wind.ring(Mesh.up(gp + gn * 0.3, gn), r * 0.3, r * 1.1, 0.4, el.Secondary, 0.35)
		end
	end)
	-- every frame: the wind spins under the deck, sheet lightning crawls through it, static on the floor
	local nextFlicker, nextStatic, nextDust = 0, 0, 0
	Kit.every(function(_dt, t)
		if not d.alive or not holder.Parent then
			return false
		end
		vortex.update(center - Vector3.new(0, 3, 0), r * 0.9, 4, 2.4, 0)
		if rings[1] then
			local cf = Mesh.up(gp + gn * 0.08, gn) * CFrame.Angles(0, t * 0.5, 0)
			rings[1].CFrame = cf
		end
		if t >= nextFlicker then
			nextFlicker = t + 0.08 + math.random() * 0.14
			local a = center + randomFlat() * r * (0.2 + math.random() * 0.9) - Vector3.new(0, math.random(), 0)
			Shock.fork(a, a + randomFlat() * (4 + math.random() * 6), 0.32, Shock.ARC, 0.3, 0.08, true)
			if lod >= 0.5 and math.random() < 0.35 then
				bellyFlash(d, r * (1.2 + math.random()), a)
			end
		end
		if t >= nextStatic then
			nextStatic = t + 0.14 + math.random() * 0.1
			local s = gp + randomFlat() * math.random() * r * 0.9 + Vector3.new(0, 0.1, 0)
			Common.arc(s, s + randomFlat() * (0.8 + math.random()), el.Primary, 0.06, 0.07, nil, 3)
		end
		if t >= nextDust and lod >= 0.5 then
			nextDust = t + 0.35
			local a = math.random() * math.pi * 2
			local p = gp + Vector3.new(math.cos(a) * r, 0.4, math.sin(a) * r)
			local tangent = Vector3.new(-math.sin(a), 0, math.cos(a))
			local _, att = Common.anchor(CFrame.lookAt(p, p + tangent), 1.5)
			Wind.dust(att, 2, DUST, {
				EmissionDirection = Enum.NormalId.Front,
				SpreadAngle = Vector2.new(20, 10),
				Speed = NumberRange.new(8, 12),
				Size = Common.nseq({ { 0, 1.2 }, { 1, 3 } }),
				Lifetime = NumberRange.new(0.5, 0.8),
			}, { budget = budget })
		end
		return true
	end)
	-- safety: if the fade never arrives, the deck still ends
	task.delay(total + 1, function()
		if decks[caster] == d then
			StormRain.fade({ caster = caster })
		end
	end)
end

-- ===== a strike =====

function StormRain.strike(data)
	local el = Common.element(data.spell)
	local d = decks[data.caster]
	local look = Kit.findGround(data.point + Vector3.new(0, 3, 0), Vector3.yAxis, 10)
	local gp = if look then look.position else data.point
	local gn = if look then look.normal else Vector3.yAxis
	local radius: number = data.radius or 4
	local mine = Kit.isMine(data.caster, nil)
	for _, h in ipairs(data.hits or {}) do
		mine = mine or Kit.isMine(nil, h.victim)
	end
	local budget = Kit.budget.new(gp, mine)
	local deckY = if d then d.center.Y else gp.Y + HIGH
	local top = Vector3.new(gp.X, deckY - 1.8, gp.Z) + randomFlat() * 1.2

	-- the hunt: sheet lightning runs across the deck's belly from its middle to above the spot
	if d then
		local mid = d.center - Vector3.new(0, 1.8, 0)
		if (top - mid).Magnitude > 2 then
			Shock.fork(mid, top, 0.4, Shock.ARC, 0.25, 0.1, true)
			Shock.fork(mid + randomFlat(), top + randomFlat(), 0.25, Shock.ARC, 0.4, 0.08, true)
		end
		bellyFlash(d, d.radius * 2.6, top)
	end
	-- the return stroke: white-hot channel, steel-blue rim, re-striking and thinning; forks off it
	local pts = Shock.channel(
		top,
		gp,
		{ width = 1, time = 0.32, every = 0.06, sheath = 1.6, afterglow = 0.28, rim = el.Primary }
	)
	for _ = 1, if budget.lod >= 0.5 then 2 else 1 do
		local f = pts[math.random(2, math.max(2, #pts - 1))] or top:Lerp(gp, 0.5)
		Shock.bolt(
			f,
			f + randomFlat() * (3 + math.random() * 4) - Vector3.new(0, 3 + math.random() * 5, 0),
			0.35,
			0.12,
			false,
			el.Primary
		)
	end
	Kit.starFlash(gp + gn * 1.2, el.Primary, 8, 3)
	Shock.spark(gp + gn, 3, 3, el.Primary)
	Common.sound("ZapStrike", gp)
	if data.index == 1 or data.last then
		Common.sound("GustCast", gp)
	end
	Common.shake(if mine then 0.3 else 0.12, 0.2, gp, 45)
	-- (struck bodies are drawn by BodyHit -> StormRain.hit)
	task.delay(0.035, function()
		Shock.splash(gp + gn * 0.8, 5, budget)
	end)
	task.delay(0.06, function()
		-- the gust: a ring of air blasting outward, crescents of wind, dust
		Wind.ring(Mesh.up(gp + gn * 0.4, gn), 0.8, radius * 2.2, 0.36, el.Secondary, 0.2)
		Wind.crescentRing(gp + gn * 0.9, gn, if budget.lod >= 0.5 then 3 else 2, radius * 0.9, {
			el = el,
			color = Wind.AIR,
			time = 0.26,
			sweep = 1.2,
			budget = budget,
			minor = true,
		})
		Kit.sparks(gp + gn * 0.5, 20, {
			el = el,
			dir = gn,
			spread = 80,
			speed = { 35, 70 },
			life = { 0.18, 0.4 },
			gravity = 60,
			budget = budget,
		})
		Shock.ring(gp, gn, 0.6, radius * 1.2, 0.28, { dark = el.Dark, rim = el.Primary })
		Earth.debris(gp, gn, 2, { look = look, size = { 0.3, 0.7 }, up = { 18, 30 }, budget = budget })
	end)
	Shock.burn(gp, gn, 4, el, { cracks = data.index == 1 or data.last })
	task.delay(0.1, function()
		local _, att = Common.anchor(CFrame.lookAt(gp + gn * 0.4, gp + gn * 2), 2)
		Wind.dust(att, 3, DUST, {
			EmissionDirection = Enum.NormalId.Front,
			SpreadAngle = Vector2.new(80, 80),
			Speed = NumberRange.new(8, 14),
			Size = Common.nseq({ { 0, 1.5 }, { 1, 4 } }),
			Lifetime = NumberRange.new(0.6, 0.9),
		}, { budget = budget })
	end)
end

-- ===== the end =====

function StormRain.fade(data)
	local d = decks[data.caster]
	if not d then
		return
	end
	decks[data.caster] = nil
	d.alive = false
	for _, e in ipairs(d.emitters) do
		e.Enabled = false
	end
	Shock.fork(
		d.center + randomFlat() * d.radius * 0.5,
		d.center + randomFlat() * d.radius,
		0.35,
		Shock.ARC,
		0.25,
		0.1,
		true
	)
	-- the wind unwinds: one last fan of crescents, the ribbons go; the deck breaks up
	Wind.crescentRing(d.ground + Vector3.new(0, 1, 0), Vector3.yAxis, 3, d.radius * 0.8, {
		color = Wind.AIR,
		time = 0.3,
		sweep = -1.1,
		alpha = 0.55,
	})
	d.vortex.stop()
	for _, p in ipairs(d.rings) do
		Kit.fade(p, 0.35, { thin = "XZ" })
	end
	Common.cleanup(d.holder, 2.2)
end

-- ===== a struck body =====

local lastHit: { [Instance]: number } = setmetatable({}, { __mode = "k" }) :: any
function StormRain.hit(_point: Vector3, el, data)
	local victim = data and data.victim
	if not victim then
		return
	end
	local now = os.clock()
	if now - (lastHit[victim] or -10) < 1 then
		return
	end
	lastHit[victim] = now
	Shock.hit(victim, el, { color = el.Primary, star = false })
end

return StormRain
