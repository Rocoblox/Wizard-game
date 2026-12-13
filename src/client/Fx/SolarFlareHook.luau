-- Solar Flare Hook look (Epic wave 2, Hook + Fire + Light: "grabs a target and pulls them to you, made of Solar
-- Flare"; Burn, Blind). Server: Forms/Bolt.luau (Look Hook, Pull StopAt: the victim stops in front of the caster,
-- W-046) with option AfterBurst (Forms/AfterBurst.luau: where the claw caught, a sun swells for AfterBurst.Delay s,
-- then flares, hitting the OTHERS near that spot; the yanked victim is already gone; SpellStep "dark" then "burst").
-- Brief: Docs/VfxReference/EPIC_WAVES_BRIEF.md. Solar Flare's palette and pieces (Fx/SolarKit.luau), its own shape: a
-- white-gold claw on a rope of sun-fire, big and bright enough to read on the dark floor from ~25 studs.
--
-- In plain words, phase by phase:
--   charge   (pose "SolarFlareHook": the right arm drawn back at the shoulder, fingers hooked like a claw, the left
--            hand forward) a small sun forms in the clawed right palm, streaks of light drawn in.
--   release  (the arm whips forward) a short gold star, a thin ring punched forward, sparks and a fire puff.
--   flight   a white-gold claw (HookHead in a gold rim, 2x size) with a small sun at its root, gold fire tongues and
--            embers trailing; behind it the rope: a twisting line of gold fire segments inside a soft orange glow,
--            swinging from the palm.
--   catch    on a body: a short star, the claw clamps on, gold fire on the victim; it drags them in (they stop in
--            front of the caster), the rope flickering harder; then it lets go and snaps back into the palm.
--   dark     (the new behaviour, AfterBurst.Delay s) where the claw caught, a little sun hangs a moment and swells,
--            streaks of light drawn in, its floor light growing: a warning to step away.
--   burst    it flares: a capped star, sun rays, a ring of fire racing out to AfterBurst.Radius, prominences, sparks,
--            a sun scorch (anyone still there burns and is blinded).
--   hit      a struck body: gold fire licks up it for a moment; it flashes sun orange (once a second).
--
-- Interface (Fx/Bolt.luau Own + Fx/Charge.luau OWN): charge / muzzle / make / step / stop / impact / late, dark /
-- burst (SpellStep), hit.

local Common = require(script.Parent.Common)
local HookRig = require(script.Parent.HookRig)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local FR = require(script.Parent.FireReactions)
local SK = require(script.Parent.SolarKit)

local SolarFlareHook = {}

local SEGS = 10
local CLAW = 2 -- HookHead scale (big enough to read at ~25 studs)

-- ===== charge =====

function SolarFlareHook.charge(data, windUp: number)
	return SK.charge(data, windUp, { r1 = 0.45 })
end

-- ===== release =====

function SolarFlareHook.muzzle(origin: Vector3, dir: Vector3, el, data)
	local lod = Kit.budget.lod(origin, Kit.isMine(data and data.caster, nil))
	local _, att = Common.anchor(CFrame.lookAt(origin, origin + dir), 1.5)
	SK.flash(origin, el, 3, 2)
	Mesh.play("RingThin", {
		cf = Mesh.up(origin + dir * 0.8, dir),
		scale = Vector3.new(0.5, 3, 0.5),
		grow = Vector3.new(2.4, 0.2, 2.4),
		time = 0.14,
		hold = 0,
		color = el.Secondary,
		alpha = { 0, 1 },
	})
	Kit.sparks(att, 14, { el = el, dir = dir, spread = 20, speed = { 35, 65 }, life = { 0.08, 0.18 }, lod = lod })
	Common.burst(
		att,
		Kit.budget.count(3, lod),
		FR.burst({
			Color = ColorSequence.new(SK.HOT, el.Primary),
			EmissionDirection = Enum.NormalId.Front,
			SpreadAngle = Vector2.new(15, 15),
			Speed = NumberRange.new(14, 24),
			Drag = 8,
			Size = Common.nseq({ { 0, 1 }, { 1, 1.8 } }),
			Transparency = Common.nseq({ { 0, 0 }, { 0.6, 0.3 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.16, 0.24),
			LightEmission = 0.5,
		})
	)
	Common.sound("HookCast", origin)
	Common.sound("FlameCast", origin)
end

-- ===== flight: the claw on its rope of sun-fire =====

local rigs: { [BasePart]: any } = setmetatable({}, { __mode = "k" }) :: any

function SolarFlareHook.make(origin: Vector3, dir: Vector3, el, data)
	local lod = Kit.budget.lod(origin, Kit.isMine(data and data.caster, nil))
	-- an invisible carrier part (Bolt keeps it as entry.core); the claw and the sun hang off it
	local core =
		Common.part({ Size = Vector3.one * 0.4, CFrame = CFrame.lookAt(origin, origin + dir), Transparency = 1 })
	local head = Mesh.clone("HookHead", { Material = Enum.Material.Neon, Color = el.Core, Transparency = 0 })
	local rim = Mesh.clone("HookHead", { Material = Enum.Material.Neon, Color = el.Primary, Transparency = 0.45 })
	if head then
		head.Size *= CLAW
		head.Parent = core
	end
	if rim then
		rim.Size = (if head then head.Size else rim.Size * CLAW) * 1.2
		rim.Parent = core
	end
	local sun = SK.sun(origin, if head then 0.45 else 0.8, el, { loops = 1, flame = 35 })
	sun.heart.Parent = core
	local att = Instance.new("Attachment")
	att.Parent = core
	Common.emitter(
		att,
		FR.flame({
			Color = Common.seq(el.Secondary, el.Primary),
			Rate = 45 * math.max(lod, 0.5),
			EmissionDirection = Enum.NormalId.Back,
			SpreadAngle = Vector2.new(15, 15),
			Speed = NumberRange.new(3, 6),
			Size = Common.nseq({ { 0, 1.2 }, { 0.5, 0.9 }, { 1, 0.2 } }),
			Transparency = Common.nseq({ { 0, 0.1 }, { 0.6, 0.35 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.14, 0.2),
			LightEmission = 0.5,
		})
	)
	Common.emitter(
		att,
		FR.embers(el, {
			Rate = 20 * lod,
			Speed = NumberRange.new(2, 5),
			SpreadAngle = Vector2.new(180, 180),
			Acceleration = Vector3.new(0, -8, 0),
			Lifetime = NumberRange.new(0.3, 0.6),
		})
	)
	-- the rope: gold fire segments and a soft orange glow line from the palm to the claw
	local holder = Common.part({ Size = Vector3.one * 0.2, Transparency = 1, CFrame = CFrame.new(origin) })
	local a0 = Instance.new("Attachment")
	a0.Parent = holder
	local a1 = Instance.new("Attachment")
	a1.Parent = core
	local glow = Kit.beam(
		a0,
		a1,
		{ color = el.Primary, core = el.Secondary, width = 0.9, soft = "glow", halo = 2.6, alpha = 0.35 }
	)
	local segs = table.create(SEGS)
	for i = 1, SEGS do
		segs[i] = Common.part({
			Size = Vector3.new(0.22, 0.22, 1),
			Color = if i % 3 == 0 then el.Core else el.Secondary,
			Transparency = 1,
		})
	end
	local light = if lod > 0.3 then Common.light(core, el.Light, 10, 1.2) else nil
	rigs[core] = {
		head = head,
		rim = rim,
		sun = sun,
		holder = holder,
		glow = glow,
		segs = segs,
		light = light,
		redraw = 0,
		lod = lod,
	}
	return core
end

local function draw(entry, pos: Vector3, facing: Vector3, hard: boolean?)
	local core = entry.core
	local rig = rigs[core]
	if not rig then
		return
	end
	local t = os.clock()
	local cf = CFrame.lookAt(pos, pos + facing) * CFrame.Angles(0, 0, t * 3)
	core.CFrame = cf
	local hcf = cf * CFrame.Angles(math.pi / 2, 0, 0) * CFrame.new(0, 0.5, 0)
	if rig.head then
		rig.head.CFrame = hcf
	end
	if rig.rim then
		rig.rim.CFrame = hcf
	end
	rig.sun:place(pos - facing * 0.9, if rig.head then 0.45 else 0.8)
	local tip = HookRig.tip(entry)
	rig.holder.CFrame = CFrame.new(tip)
	local root = pos - facing * 1.2
	local len = (root - tip).Magnitude
	rig.redraw -= 1
	if rig.redraw <= 0 then
		rig.redraw = 2
		local n = math.clamp(math.ceil(len / 2.5), 2, SEGS)
		local pts = HookRig.rope(tip, root, n, math.min(len * 0.05, 1.2), 1.5, t * 6, 0.5)
		local prev = pts[1]
		for i = 1, SEGS do
			local seg = rig.segs[i]
			if i <= #pts - 1 then
				local pt = pts[i + 1]
				local sl = (pt - prev).Magnitude
				local w = (if hard then 0.28 else 0.22) * (0.85 + math.random() * 0.3)
				seg.Size = Vector3.new(w, w, sl + w * 0.5)
				seg.CFrame = CFrame.lookAt((prev + pt) / 2, pt)
				seg.Transparency = 0.05 + math.random() * 0.15
				prev = pt
			else
				seg.Transparency = 1
			end
		end
		for i, b in ipairs(rig.glow) do
			local w = (if i == 1 then 1.8 else 2.3) * (0.85 + math.random() * 0.3)
			b.Width0, b.Width1 = w, w
		end
	end
	if rig.light then
		rig.light.Brightness = 0.9 + math.random() * 0.5
	end
	if hard and rig.lod >= 0.5 and math.random() < 0.25 then -- fire flaking off the rope while it drags
		local p = tip:Lerp(root, math.random())
		Kit.sparks(p, 2, { el = entry.el, speed = { 4, 10 }, gravity = 30, life = { 0.15, 0.3 }, lod = rig.lod })
	end
end

function SolarFlareHook.step(entry, pos: Vector3, dir: Vector3, _dt: number)
	draw(entry, pos, dir)
end

function SolarFlareHook.stop(entry, data)
	HookRig.stop(entry, data, function(pos, facing)
		draw(entry, pos, facing, entry.victim ~= nil)
	end, function()
		local core = entry.core
		local rig = rigs[core]
		rigs[core] = nil
		local at = HookRig.tip(entry)
		if rig then
			for _, p in ipairs(rig.segs) do
				p:Destroy()
			end
			rig.sun:off()
			rig.holder:Destroy()
		end
		core:Destroy()
		-- the rope snaps back into the palm with a spark
		SK.flash(at, entry.el, 1.6, 2, { pop = false, streak = false })
		Kit.sparks(at, 10, { el = entry.el, speed = { 8, 18 }, gravity = 40, life = { 0.15, 0.3 } })
	end)
end

-- ===== the catch =====

function SolarFlareHook.late(entry, data)
	HookRig.late(entry, data)
end

function SolarFlareHook.impact(data, el, entry)
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local budget = Kit.budget.new(point, Kit.isMine(data.caster, data.victim))
	if data.fizzle then
		SK.flash(point, el, 2.2, 2, { pop = false })
		Kit.sparks(point, 12, { el = el, speed = { 10, 22 }, gravity = 40, budget = budget })
		return
	end
	SK.flash(point, el, 3.5, 2)
	Common.sound("HookGrab", point)
	Common.sound("BoltImpact", point)
	Common.shake(0.2, 0.15, point, 25)
	if data.victim then
		if entry then
			HookRig.late(entry, data)
		end
		SK.body(data.victim, point, el)
	else
		Kit.sparks(point, 16, { el = el, dir = normal, spread = 70, speed = { 20, 45 }, gravity = 50, budget = budget })
		Kit.groundMark("magma", point, normal, 2.5, { el = el, budget = budget, coolTime = 1.6 })
	end
end

-- ===== the new behaviour: a sun swells where it caught... =====

local spots: { [Instance]: any } = setmetatable({}, { __mode = "k" }) :: any

function SolarFlareHook.dark(data)
	local el = Common.element(data.spell)
	local point: Vector3 = data.point
	local n: Vector3 = data.normal or Vector3.yAxis
	local radius: number = data.radius or 7
	local delay: number = data.delay or 0.5
	local budget = Kit.budget.new(point, Kit.isMine(data.caster))
	local feet, up = FR.ground(point + n * 0.5, 6)
	local at = feet + up * 2.2
	local sun = SK.sun(at, 0.2, el, { loops = 2, flame = 40 })
	local pull = Common.emitter(sun.att, {
		Texture = Common.Tex.Square,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Squash = Common.nseq({ { 0, 3 }, { 1, 2 } }),
		Rate = 40 * budget.lod,
		Color = Common.seq(el.Core, el.Secondary),
		LightEmission = 1,
		Brightness = 2,
		Size = Common.nseq({ { 0, 0.14 }, { 1, 0.04 } }),
		Speed = NumberRange.new(-radius / 0.25, -radius / 0.3),
		Shape = Enum.ParticleEmitterShape.Sphere,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		Lifetime = NumberRange.new(0.22),
		LockedToPart = true,
	})
	pull.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
	local ring = Mesh.clone("RingThin", { Material = Enum.Material.Neon, Color = el.Secondary, Transparency = 0.6 })
	if ring then
		local s = ring.Size
		ring.Size = Vector3.new(s.X * radius, s.Y * 2, s.Z * radius)
		ring.CFrame = Mesh.up(feet + up * 0.08, up)
		Common.cleanup(ring, delay + 1)
	end
	local light = Kit.floorLight(feet, el.Light, radius * 1.4, 2.2, 0.3, { grow = delay, budget = budget })
	Common.sound("CastCharge", at)
	local entry = { sun = sun, ring = ring, light = light }
	if data.caster then
		local old = spots[data.caster]
		if old then
			old.sun:off()
		end
		spots[data.caster] = entry
	end
	local t0 = os.clock()
	Kit.every(function()
		local t = os.clock() - t0
		if t > delay + 0.3 or entry.done then
			return false
		end
		local k = math.clamp(t / delay, 0, 1)
		sun:place(at, 0.2 + 0.7 * k * k)
		pull.Size = Common.nseq({ { 0, 0.1 + 0.08 * k }, { 1, 0.04 } })
		if ring then
			ring.Transparency = 0.6 - 0.25 * k + 0.08 * math.sin(t * 30)
		end
		return true
	end)
	task.delay(delay + 0.4, function() -- safety: the burst never came
		if not entry.done then
			entry.done = true
			sun:off()
			if ring then
				Kit.fade(ring, 0.2, { thin = "XZ" })
			end
		end
	end)
end

-- ===== ...and flares =====

function SolarFlareHook.burst(data)
	local el = Common.element(data.spell)
	local point: Vector3 = data.point
	local n: Vector3 = data.normal or Vector3.yAxis
	local radius: number = data.radius or 7
	local entry = data.caster and spots[data.caster]
	if entry then
		spots[data.caster] = nil
		entry.done = true
		entry.sun:off()
		if entry.ring then
			entry.ring:Destroy()
		end
		Kit.popLight(entry.light)
	end
	local feet, up = FR.ground(point + n * 0.5, 6)
	SK.flare(feet + up * 1.5, up, el, {
		radius = radius,
		size = 1.15,
		mine = Kit.isMine(data.caster),
		shake = 0.35,
		light = entry == nil,
	})
end

-- ===== a struck body (the caught one, and those the flare hits) =====

function SolarFlareHook.hit(point: Vector3, el, data)
	SK.body(data and data.victim, point, el)
end

return SolarFlareHook
