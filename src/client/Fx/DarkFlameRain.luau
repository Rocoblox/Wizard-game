-- Dark Flame Rain look (Epic wave 2, Fire + Shadow + Rain = a Rain made of Dark Flame, Wizard Combo Spells §6; Long
-- Burn). Server: Forms/Rain.luau -> Forms/SeekRain.luau ("RainCast" for the warning, SpellStep "strike" per drop and
-- "fade"; option Seek: some drops hunt the bodies inside the circle). Colours: Config Elements.DarkFlame; family
-- pieces in Fx/DarkFlameKit.luau. Its own shape (W-038): no cloud (it would hide players): a thin crown of black fire
-- turning high over the circle, dropping comets of black fire that hunt whoever stands under it.
--
-- In plain words, phase by phase:
--   charge   (pose "DarkFlameRain": both hands raised high together over the head) black fire gathers between the
--            raised palms round a pale violet heart.
--   warning  the fire is flung up into the sky (a violet streak); high over the aimed circle a thin crown of black
--            fire on violet spins up (see-through, open in the middle); on the ground a thin violet ring marks the
--            circle and small black flames flicker up along it.
--   strike   (each, from the server) a comet of black fire drops out of the crown onto its spot: a black-fire head on
--            a violet streak. A drop that HUNTS someone first draws a thin violet thread from the crown down to them
--            (the lock-on), then falls along it. Where it lands: a black-fire blast (size ~0.9), violet cracks,
--            black flames that keep burning a moment.
--   fade     the crown gutters out into thin smoke; the ring on the ground thins away.
--   hit      black fire licks off the body; it flashes violet (once a second at most).
--
-- Interface: charge (Fx/Charge.luau OWN), cast (Fx/Rain.luau Own), strike / fade (SpellStep), hit (BodyHit).

local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local DK = require(script.Parent.DarkFlameKit)

local DarkFlameRain = {}

local HIGH = 18 -- how high the crown turns over the circle

local function overHead(char: Model): Vector3?
	local r = char:FindFirstChild("RightHand") :: BasePart?
	local l = char:FindFirstChild("LeftHand") :: BasePart?
	if r and l and r:IsA("BasePart") and l:IsA("BasePart") then
		return (r.Position + l.Position) / 2 + Vector3.new(0, 0.6, 0)
	end
	return Common.castPoint(char, nil)
end

-- ===== charge =====

function DarkFlameRain.charge(data, windUp: number)
	return DK.charge(data, windUp, {
		size = 1.4,
		where = function()
			return overHead(data.caster)
		end,
	})
end

-- ===== the warning: the crown of black fire =====

type Crown = {
	holder: BasePart,
	fire: any,
	ring: BasePart?,
	flicker: ParticleEmitter?,
	center: Vector3,
	ground: Vector3,
	radius: number,
	alive: boolean,
	mine: boolean,
}
local crowns: { [Instance]: Crown } = setmetatable({}, { __mode = "k" }) :: any

function DarkFlameRain.cast(data)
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
	local mine = Kit.isMine(caster)
	local budget = Kit.budget.new(gp, mine)
	local lod = budget.lod
	if crowns[caster] then
		DarkFlameRain.fade({ caster = caster, spell = data.spell })
	end

	-- release: the fire flung up into the sky
	local from = overHead(caster)
	if from then
		Kit.starFlash(from, el.Primary, 4, 2, { pop = false })
		local up = from + Vector3.new(0, 30, 0)
		Mesh.play("RingThin", {
			cf = Mesh.up(from, Vector3.yAxis),
			scale = Vector3.new(0.4, 3, 0.4),
			grow = Vector3.new(3, 0.2, 3),
			time = 0.2,
			hold = 0,
			color = el.Primary,
			alpha = { 0.2, 1 },
		})
		local _, a0 = Common.anchor(CFrame.new(from), 0.6)
		local p1, a1 = Common.anchor(CFrame.new(up), 0.6)
		Common.tween(p1, 0.18, { CFrame = CFrame.new(up + Vector3.new(0, 8, 0)) })
		local beams = Kit.beam(a0, a1, { el = el, color = el.Primary, core = el.Core, width = 0.25, halo = 3 })
		Kit.fade(beams, 0.25, { delay = 0.1 })
		Common.sound("FlameCast", from)
	end
	Common.sound("RainWarn", gp)

	-- the crown: a flat ring of black fire on violet turning high over the circle (open in the middle, see-through)
	local holder = Common.part({
		Size = Vector3.new(r * 1.7, 0.6, r * 1.7),
		CFrame = CFrame.new(center),
		Transparency = 1,
	})
	Common.cleanup(holder, total + 3)
	local fire = DK.burnOn(holder, el, { size = 2.2, rate = r * 7, lod = lod, disc = true, up = 3 })
	for _, e in ipairs(fire.emitters) do
		e.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface -- only the rim of the disc: a ring, open in the middle
		e.Rate = 0
	end
	budget:take("emitters", #fire.emitters)
	-- the circle on the ground: a thin violet ring, small black flames flickering up along it
	local ring = Mesh.clone("RingThin", { Material = Enum.Material.Neon, Color = el.Primary, Transparency = 0.5 })
	if ring then
		local s = ring.Size
		ring.Size = Vector3.new(s.X * r * 0.3, s.Y * 2, s.Z * r * 0.3)
		ring.CFrame = Mesh.up(gp + gn * 0.08, gn)
		Common.tween(ring, 0.25, { Size = Vector3.new(s.X * r, s.Y * 2, s.Z * r) })
		Common.cleanup(ring, total + 1)
	end
	local edge = Common.part({
		Size = Vector3.new(r * 2, 0.3, r * 2),
		CFrame = Mesh.up(gp + gn * 0.2, gn),
		Transparency = 1,
	})
	Common.cleanup(edge, total + 2)
	local flicker = Common.emitter(
		edge,
		DK.black(el, {
			Shape = Enum.ParticleEmitterShape.Cylinder,
			ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
			EmissionDirection = Enum.NormalId.Top,
			Speed = NumberRange.new(1, 2),
			Acceleration = Vector3.new(0, 5, 0),
			Size = Common.nseq({ { 0, 0.6 }, { 0.4, 1.1 }, { 1, 0.2 } }),
			Lifetime = NumberRange.new(0.4, 0.6),
			Rate = r * 2.5 * math.max(lod, 0.4),
		})
	)
	budget:take("emitters", 1)
	Kit.floorLight(gp, el.Light, r * 1.3, 1, total, { budget = budget, grow = warning })

	local c: Crown = {
		holder = holder,
		fire = fire,
		ring = ring,
		flicker = flicker,
		center = center,
		ground = gp,
		radius = r,
		alive = true,
		mine = mine,
	}
	crowns[caster] = c
	-- the crown spins up over the warning: more fire, turning
	local rate = r * 7 * math.max(lod, 0.4)
	Kit.every(function(_dt, t)
		if not c.alive or not holder.Parent then
			return false
		end
		local k = math.clamp(t / math.max(warning, 0.1), 0, 1)
		for i, e in ipairs(fire.emitters) do
			e.Rate = if i <= 2 then rate * (0.3 + 0.7 * k) else rate * 0.15 * k
		end
		holder.CFrame = CFrame.new(center) * CFrame.Angles(0, t * 0.9, 0)
		if ring then
			ring.CFrame = Mesh.up(gp + gn * 0.08, gn, t * 0.5)
		end
		return true
	end)
	task.delay(total + 1, function() -- safety: if the fade never arrives, the crown still ends
		if crowns[caster] == c then
			DarkFlameRain.fade({ caster = caster, spell = data.spell })
		end
	end)
end

-- ===== a strike: a comet of black fire =====

local function comet(from: Vector3, to: Vector3, time: number, el, lod: number)
	-- a pale violet hot heart in a ball of black fire on a deep violet glow; the flames it sheds hang in the air a
	-- moment, so the fall reads as a burning streak even though the drop itself is short (review fix: was too faint)
	local head = Common.part({
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * 0.9,
		Color = el.Core,
		Material = Enum.Material.Neon,
		CFrame = CFrame.lookAt(from, to),
	})
	Common.cleanup(head, time + 1)
	local att = Instance.new("Attachment")
	att.Parent = head
	local k0 = math.max(lod, 0.4)
	local list = {
		Common.emitter(
			att,
			DK.glow(el, {
				Rate = 90,
				Size = Common.nseq({ { 0, 4.5 }, { 1, 2 } }),
				Transparency = Common.nseq({ { 0, 0.35 }, { 1, 1 } }),
				Lifetime = NumberRange.new(0.25, 0.35),
			})
		),
		Common.emitter(
			att,
			DK.violet(el, {
				Rate = 260 * k0,
				Speed = NumberRange.new(0.5, 2),
				SpreadAngle = Vector2.new(180, 180),
				Acceleration = Vector3.new(0, 6, 0),
				Size = Common.nseq({ { 0, 3 }, { 0.5, 2.6 }, { 1, 0.8 } }),
				Lifetime = NumberRange.new(0.35, 0.5),
			})
		),
		Common.emitter(
			att,
			DK.black(el, {
				Rate = 220 * k0,
				Speed = NumberRange.new(0.5, 2),
				SpreadAngle = Vector2.new(180, 180),
				Acceleration = Vector3.new(0, 6, 0),
				Size = Common.nseq({ { 0, 2.3 }, { 0.5, 2 }, { 1, 0.5 } }),
				Lifetime = NumberRange.new(0.3, 0.45),
				ZOffset = 0.3,
			})
		),
	}
	if lod > 0.3 then
		table.insert(
			list,
			Common.emitter(
				att,
				DK.smoke(el, {
					Rate = 40,
					Speed = NumberRange.new(0.3, 1),
					Size = Common.nseq({ { 0, 1.5 }, { 1, 3.5 } }),
					Lifetime = NumberRange.new(0.6, 0.8),
					ZOffset = -1,
				})
			)
		)
	end
	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(1, 0, 0)
	a0.Parent = head
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(-1, 0, 0)
	a1.Parent = head
	local trail = Instance.new("Trail")
	trail.Attachment0, trail.Attachment1 = a0, a1
	trail.Lifetime = 0.35
	trail.LightEmission = 1
	trail.Brightness = 1.5
	trail.Texture = Common.Tex.GlowSoft or Common.Tex.Glow
	trail.Color = Common.seq(el.Core, el.Light, el.Primary)
	trail.Transparency = Common.nseq({ { 0, 0.15 }, { 1, 1 } })
	trail.WidthScale = Common.nseq({ { 0, 1 }, { 1, 0.3 } })
	trail.FaceCamera = true
	trail.Parent = head
	local t0 = os.clock()
	Kit.every(function()
		local k = math.clamp((os.clock() - t0) / math.max(time, 0.02), 0, 1)
		head.CFrame = CFrame.lookAt(from:Lerp(to, k * k), to)
		if k >= 1 then
			for _, e in ipairs(list) do
				e.Enabled = false
			end
			head.Transparency = 1
			return false
		end
		return true
	end)
end

function DarkFlameRain.strike(data)
	local el, spell = Common.element(data.spell)
	local c = crowns[data.caster]
	local look = Kit.findGround(data.point + Vector3.new(0, 3, 0), Vector3.yAxis, 10)
	local gp = if look then look.position else data.point
	local gn = if look then look.normal else Vector3.yAxis
	local mine = Kit.isMine(data.caster, nil)
	for _, h in ipairs(data.hits or {}) do
		mine = mine or Kit.isMine(nil, h.victim)
	end
	local fall: number = spell.FallTime or 0.3
	local lod = Kit.budget.lod(gp, mine)
	-- (the server sends this step after the drop landed: the comet is drawn falling quickly to catch up)
	local crownY = if c then c.center.Y else gp.Y + HIGH
	local a = math.random() * math.pi * 2
	local rim = if c then c.radius * 0.85 else 4
	local top = Vector3.new(gp.X, crownY, gp.Z):Lerp(
		(if c then c.center else Vector3.new(gp.X, crownY, gp.Z)) + Vector3.new(math.cos(a) * rim, 0, math.sin(a) * rim),
		0.5
	)
	local drop = math.min(fall, 0.1) -- (Config FallTime is short: the server hits as the comet lands)
	if data.seeking then
		-- the lock-on: a thin violet thread from the crown down to the one it hunts
		local _, a0 = Common.anchor(CFrame.new(top), drop + 0.4)
		local _, a1 = Common.anchor(CFrame.new(gp + gn * 1.5), drop + 0.4)
		local beams = Kit.beam(a0, a1, { el = el, color = el.Primary, core = el.Secondary, width = 0.08, halo = 3 })
		Kit.fade(beams, 0.25, { delay = drop })
	end
	comet(top, gp + gn * 0.5, drop, el, lod)
	task.delay(drop, function()
		local budget = Kit.budget.new(gp, mine)
		DK.burst(gp, gn, el, budget, { size = 0.9 })
		DK.scorch(gp, gn, 3.5, el, Kit.budget.new(gp, mine), 2.2)
		Common.sound("OrbImpact", gp)
		Common.shake(if mine then 0.25 else 0.1, 0.15, gp, 40)
		-- black flames that keep burning on the spot a moment (look only; the burn is on whoever was hit)
		if lod >= 0.5 then
			local pad = Common.part({
				Size = Vector3.new(2.4, 0.3, 2.4),
				CFrame = Mesh.up(gp + gn * 0.2, gn),
				Transparency = 1,
			})
			Common.cleanup(pad, 3)
			local f =
				DK.burnOn(pad, el, { size = 1.1, rate = 10, lod = lod, embers = false, smoke = false, disc = true })
			task.delay(1.2, f.stop)
		end
	end)
end

-- ===== the end =====

function DarkFlameRain.fade(data)
	local c = crowns[data.caster]
	if not c then
		return
	end
	crowns[data.caster] = nil
	c.alive = false
	c.fire.stop()
	if c.flicker then
		c.flicker.Enabled = false
	end
	if c.ring then
		Kit.fade(c.ring, 0.4, { thin = "XZ" })
	end
	local el = Common.Config.Spells.Elements.DarkFlame
	DK.flipBurst(
		c.center,
		"SmokeRoll",
		5,
		DK.smoke(el, {
			Shape = Enum.ParticleEmitterShape.Sphere,
			SpreadAngle = Vector2.new(180, 15),
			Speed = NumberRange.new(c.radius * 0.4, c.radius * 0.6),
			Drag = 2,
			Size = Common.nseq({ { 0, 2.5 }, { 1, 6 } }),
			Lifetime = NumberRange.new(1, 1.4),
		}),
		{ lod = Kit.budget.lod(c.center, c.mine) }
	)
	Common.cleanup(c.holder, 2)
end

-- ===== a struck body =====

function DarkFlameRain.hit(point: Vector3, el, data)
	DK.hit(point, el, data)
end

return DarkFlameRain
