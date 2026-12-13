-- Light Tether look (Light + Hook, Source "RightHand", pose "Hook"; Phase E 2026-12-10, look rules in
-- Docs/VfxReference/VFX_OVERHAUL_PLAN.md section 1). No wand: a lasso of sunlight is thrown from the open palm: a
-- loop of light (Blender "HaloRing", white core in a gold rim) on a braided cord of light, which drops over whoever
-- it catches, cinches round their waist and reels them in. Not a chain with a claw (Arcane Hook), a vine, a rope of
-- water or a whip of fire: soft light, two strands twisting round each other.
--
-- In plain words, phase by phase:
--   charge   a small sun on the palm with its corona of needle rays (Radiance.charge, small).
--   throw    a sun-flare at the palm, a thin halo snapping out, streak sparks; the loop flies out turning, wide
--            open, trailing a braid of two thin light strands twisting round each other over a needle-thin white
--            core line and a faint gold glow; lit motes and tiny glints shed along the cord.
--   catch    a 3-frame star on the body, the loop drops over them and cinches tight round the waist (gold, glowing),
--            the victim flashing gold, streak sparks, a halo ring; the cord goes taut (strands pulled straight) and
--            glints run along it while they are reeled in; then it whips back into the palm and goes out under a
--            small star.
--   miss     a small flare and sparks where it hit, motes, then the cord whips back.
-- Interface (Fx/Bolt.luau Own, Fx/Charge.luau OWN): charge / muzzle / make / step / stop / impact / late.

local Common = require(script.Parent.Common)
local HookRig = require(script.Parent.HookRig)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Radiance = require(script.Parent.Radiance)

local LightTether = {}

local WHITE = Radiance.WHITE
local LOOP_R = 1.6 -- loop radius in flight (studs)
local SEGS = 10 -- braid segments per strand

type Rig = {
	loop: any,
	loopTpl: Vector3?,
	strands: { { atts: { Attachment }, beams: { Beam } } },
	a0: Attachment,
	a1: Attachment,
	holder: BasePart,
	el: any,
	spin: number,
	phase: number,
	taut: boolean,
	radius: number,
}
local rigs: { [Instance]: Rig } = setmetatable({}, { __mode = "k" }) :: any

-- ===== charge / throw =====

function LightTether.charge(data, windUp: number)
	return Radiance.charge(data, windUp, { size = 0.25, floor = false })
end

function LightTether.muzzle(origin: Vector3, dir: Vector3, el, data)
	local lod = Kit.budget.lod(origin, Kit.isMine(data and data.caster, nil))
	Radiance.flare(origin, el, 5, { frames = 2, rays = false })
	Radiance.halo(Mesh.up(origin, dir, 0), 0.3, 2, 0.15, el, { color = WHITE, thick = 2 })
	Kit.sparks(origin, 10, { el = el, dir = dir, spread = 25, speed = { 30, 55 }, life = { 0.08, 0.18 }, lod = lod })
	Common.sound("HookCast", origin)
end

-- ===== the loop and its braided cord =====

local function placeLoop(rig: Rig, pos: Vector3, facing: Vector3, radius: number, tilt: number)
	if not rig.loop.tpl then
		return
	end
	local tpl: Vector3 = rig.loop.tpl
	local s = radius / (tpl.X / 2.44)
	-- the loop flies open, facing the way it goes (its flat side across the path), turning
	local cf = CFrame.lookAt(pos, pos + facing)
		* CFrame.Angles(math.pi / 2 - tilt, 0, 0)
		* CFrame.Angles(0, rig.spin, 0)
	rig.loop.place(cf, Vector3.new(tpl.X * s, tpl.Y * 2.5, tpl.Z * s))
end

local function placeCord(rig: Rig, tip: Vector3, back: Vector3)
	rig.holder.CFrame = CFrame.new(tip)
	rig.a0.WorldPosition = tip
	rig.a1.WorldPosition = back
	local len = (back - tip).Magnitude
	local amp = if rig.taut then 0.12 else math.min(0.35 + len * 0.01, 0.6)
	for i, strand in ipairs(rig.strands) do
		local pts = HookRig.rope(tip, back, SEGS, amp, math.max(len / 3, 2), rig.phase + (i - 1) * math.pi, 1)
		for j, a in ipairs(strand.atts) do
			a.WorldPosition = pts[j]
		end
	end
end

function LightTether.make(origin: Vector3, dir: Vector3, el, data)
	local lod = Kit.budget.lod(origin, Kit.isMine(data and data.caster, nil))
	local core =
		Common.part({ Size = Vector3.one * 0.4, CFrame = CFrame.lookAt(origin, origin + dir), Transparency = 1 })
	local loop = Radiance.pair("HaloRing", el, 0, 0.4, 1.15)
	if not loop.tpl then
		loop.destroy()
		loop = Radiance.pair("RingThin", el, 0, 0.4, 1.15)
	end
	for _, p in ipairs({ loop.core, loop.rim }) do
		if p then
			p.Parent = core
		end
	end
	local holder =
		Common.part({ Size = Vector3.one * 0.2, Transparency = 1, CFrame = CFrame.new(origin), Parent = core })
	local a0 = Instance.new("Attachment")
	a0.Parent = holder
	local a1 = Instance.new("Attachment")
	a1.Parent = holder
	-- a needle-thin white core line and a faint gold glow along the cord
	for _, b in ipairs(Kit.beam(a0, a1, { el = el, color = el.Primary, width = 0.08, halo = 8, parent = core })) do
		b.Transparency = NumberSequence.new(math.clamp(b.Transparency.Keypoints[1].Value + 0.15, 0, 1))
	end
	-- the braid: two strands of short beams twisting round each other
	local strands = {}
	for s = 1, (if lod >= 0.5 then 2 else 1) do
		local atts = {}
		for _ = 0, SEGS do
			local a = Instance.new("Attachment")
			a.Parent = holder
			table.insert(atts, a)
		end
		local beams = {}
		for j = 1, SEGS do
			local b = Instance.new("Beam")
			b.Attachment0, b.Attachment1 = atts[j], atts[j + 1]
			b.Width0, b.Width1 = 0.12, 0.12
			b.FaceCamera = true
			b.LightEmission = 1
			b.LightInfluence = 0
			b.Segments = 1
			b.Color = ColorSequence.new(if s == 1 then WHITE else el.Secondary)
			b.Transparency = NumberSequence.new(if s == 1 then 0.05 else 0.2)
			b.Parent = core
			table.insert(beams, b)
		end
		table.insert(strands, { atts = atts, beams = beams })
	end
	-- glow round the loop, lit motes and tiny glints shed behind it
	local att = Instance.new("Attachment")
	att.Parent = core
	Common.emitter(att, {
		Texture = Common.Tex.GlowSoft or Common.Tex.Glow,
		LockedToPart = true,
		Rate = 20,
		Color = Common.seq(el.Secondary, el.Primary),
		LightEmission = 1,
		Size = NumberSequence.new(4.5),
		Transparency = Common.nseq({ { 0, 0.6 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.1, 0.14),
	})
	Common.emitter(att, {
		Texture = Common.Tex.Specs,
		Color = Common.seq(el.Core, el.Secondary),
		LightEmission = 1,
		Size = Common.nseq({ { 0, 0.12 }, { 1, 0 } }),
		Speed = NumberRange.new(0.5, 2),
		SpreadAngle = Vector2.new(180, 180),
		Drag = 2,
		Acceleration = Vector3.new(0, 0.8, 0),
		Lifetime = NumberRange.new(0.5, 0.9),
		Rate = 40 * lod,
	})
	Common.emitter(att, {
		Texture = Common.Tex.StarFlash4 or Common.Tex.Spark4,
		Color = Common.seq(WHITE, el.Secondary),
		LightEmission = 1,
		Size = Common.nseq({ { 0, 0 }, { 0.25, 0.6 }, { 1, 0 } }),
		Lifetime = NumberRange.new(0.15, 0.3),
		Rate = 10 * lod,
	})
	if lod > 0.3 then
		Common.light(core, el.Light, 8, 1)
	end
	rigs[core] = {
		loop = loop,
		loopTpl = loop.tpl,
		strands = strands,
		a0 = a0,
		a1 = a1,
		holder = holder,
		el = el,
		spin = 0,
		phase = 0,
		taut = false,
		radius = LOOP_R,
	}
	return core
end

function LightTether.step(entry, pos: Vector3, dir: Vector3, dt: number)
	local rig = rigs[entry.core]
	entry.origin = entry.origin or pos
	entry.core.CFrame = CFrame.lookAt(pos, pos + dir)
	if not rig then
		return
	end
	rig.spin += dt * 6
	rig.phase += dt * 10
	local tip = HookRig.tip(entry)
	placeLoop(rig, pos, dir, rig.radius, 0.35)
	placeCord(rig, tip, pos - dir * rig.radius)
	entry.nextGlint = (entry.nextGlint or 0) - dt
	if entry.nextGlint <= 0 then -- tiny glints running along the cord
		entry.nextGlint = 0.08
		Kit.starFlash(tip:Lerp(pos, math.random()), WHITE, 0.9, 2, { pop = false, streak = false })
	end
end

-- The loop stops: if it caught someone it is cinched round their waist (Impact draws that) and the cord goes taut
-- while they are reeled in; then it whips back into the palm and goes out under a small star.
function LightTether.stop(entry, data)
	local core = entry.core
	local rig = rigs[core]
	if not rig then
		core:Destroy()
		return
	end
	rig.taut = data.victim ~= nil or entry.victim ~= nil
	local n = 0
	HookRig.stop(entry, data, function(pos: Vector3, facing: Vector3)
		n += 1
		rig.phase += 0.06
		local tip = HookRig.tip(entry)
		local caught = entry.victim and entry.victim:FindFirstChild("HumanoidRootPart") :: BasePart?
		if caught and rig.taut and (caught.Position - pos).Magnitude < 3 then
			rig.loop.alpha(1) -- the cinched loop round the waist is Impact's
			placeCord(rig, tip, caught.Position)
		else
			rig.loop.alpha(0)
			rig.radius = math.max(rig.radius - 0.05, 0.6)
			placeLoop(rig, pos, facing, rig.radius, 0.35)
			placeCord(rig, tip, pos - facing * rig.radius)
		end
		if rig.taut and n % 5 == 0 then -- glints running along the taut cord
			Kit.starFlash(tip:Lerp(pos, math.random()), WHITE, 1.1, 2, { pop = false, streak = false })
		end
	end, function()
		local tip = HookRig.tip(entry)
		Kit.starFlash(tip, rig.el.Secondary, 3, 2, { pop = false, streak = false })
		Radiance.motes(tip, 8, rig.el, { speed = { 1, 3 }, life = { 0.4, 0.8 } })
		for _, c in ipairs(core:GetDescendants()) do
			if c:IsA("ParticleEmitter") or c:IsA("PointLight") or c:IsA("Beam") then
				c.Enabled = false
			end
		end
		rig.loop.destroy()
		rigs[core] = nil
		core:Destroy()
	end)
end

function LightTether.late(entry, data)
	HookRig.late(entry, data)
	if data.victim and not entry.overlaid then
		entry.overlaid = true
		Kit.hitOverlay(data.victim, Common.element(data.spell).Primary)
	end
end

-- ===== the catch =====

function LightTether.impact(data, el, entry)
	if data.fizzle then
		return
	end
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local budget = Kit.budget.new(point, Kit.isMine(data.caster, data.victim))
	if not data.victim then -- miss: a small flare, sparks, motes
		Radiance.flare(point + normal * 0.3, el, 4, { frames = 2, rays = false })
		Kit.sparks(point, 10, {
			el = el,
			dir = normal,
			spread = 70,
			speed = { 20, 40 },
			life = { 0.1, 0.25 },
			gravity = 30,
			budget = budget,
		})
		Radiance.motes(point, 10, el, { speed = { 1, 4 }, life = { 0.6, 1 }, budget = budget })
		return
	end
	Kit.starFlash(point, el.Primary, 8, 3, { core = WHITE })
	if not (entry and entry.overlaid) then
		if entry then
			entry.overlaid = true
		end
		Kit.hitOverlay(data.victim, el.Primary)
	end
	Common.sound("HookGrab", point)
	Kit.floorLight(point, el.Light, 10, 1.6, 0.35, { budget = budget })
	-- the loop drops over them and cinches tight round the waist, glowing, while they are reeled in
	local root = data.victim:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root then
		local loop = Radiance.pair("HaloRing", el, 0, 0.35, 1.12)
		if not loop.tpl then
			loop.destroy()
			loop = Radiance.pair("RingThin", el, 0, 0.35, 1.12)
		end
		local tpl = loop.tpl
		if tpl then
			local hold = Common.Config.Spells.List[data.spell].Knockback.PushTime
			local half = if loop.core and loop.core.Name == "HaloRing" then tpl.X / 2.44 else tpl.X / 2
			Kit.every(function(_dt, t)
				local life = hold + 0.2
				if t >= life or not root.Parent then
					loop.destroy()
					return false
				end
				local k = math.clamp(t / 0.1, 0, 1)
				local e = 1 - (1 - k) ^ 3
				local rad = 2.8 - 1.6 * e
				local fade = math.clamp((t - hold) / 0.2, 0, 1)
				local s = rad / half
				local drop = 1.6 * (1 - e) -- drops over the head onto the waist
				loop.place(
					CFrame.new(root.Position + Vector3.new(0, drop, 0)) * CFrame.Angles(0, t * 3, 0),
					Vector3.new(tpl.X * s, tpl.Y * 3 * (1 - fade * 0.9), tpl.Z * s)
				)
				loop.alpha(fade)
				return true
			end)
		end
	end
	task.delay(0.035, function()
		Radiance.halo(Mesh.up(point, Vector3.yAxis, 0), 0.6, 3.6, 0.22, el, { thick = 2 })
		Kit.sparks(point, 20, {
			el = el,
			dir = normal,
			spread = 70,
			speed = { 25, 50 },
			life = { 0.12, 0.28 },
			gravity = 30,
			budget = budget,
		})
	end)
	Radiance.motes(point, 14, el, { speed = { 2, 5 }, life = { 0.7, 1.2 }, budget = budget })
end

return LightTether
