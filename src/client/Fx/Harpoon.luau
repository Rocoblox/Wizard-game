-- Harpoon look (Rare Technique, Bolt + Hook, cast in Arcane, Source "RightHand", pose "Harpoon"; Phase E wave 2).
-- "A long-range hook" (Wizard Combo Spells §5 row 6). Server: Forms/Bolt with Pull (Hook's pull: the victim is
-- dragged to StopAt studs in front of the caster), much faster and twice Arcane Hook's range.
--
-- Charge (Charge.luau OWN -> Harpoon.charge): the arm cocked back over the shoulder like a spear thrower, the left
--   hand pointing at the target; a barbed crystal harpoon head (Blender HarpoonHead) condenses on the palm, point
--   forward, white-hot edges in a cyan rim, two thin rings spinning round its collar, sparks pulled in.
-- Throw: a star and a thin ring at the palm, a cone of force snapping forward, a pair of crescents, sparks; the head
--   flies spinning slowly on its axis, trailing a taut cable of light back to the palm (a white core line, a cyan
--   line round it, a wide soft blue halo, and a second thin line twisting round it like a braid), small rune rings
--   sliding up the cable, arcs crackling along it.
-- Catch: a 3-frame star, the barbs flare white, a thin binding ring snaps tight round the waist, the body flashes
--   blue, an electric splash; the cable goes taut and hums while the victim is reeled in, then whips back into the
--   palm under a small star.
-- Miss: the head bites into the surface (a small gouge, sparks, a crescent), then the cable reels it back.
-- Interface (Fx/Bolt.luau Own, Fx/Charge.luau OWN): charge / muzzle / make / step / stop / impact / late.

local Arcane = require(script.Parent.Arcane)
local Common = require(script.Parent.Common)
local HookRig = require(script.Parent.HookRig)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local TechniqueFx = require(script.Parent.TechniqueFx)

local Harpoon = {}

local WHITE = Arcane.WHITE
local HEAD_LEN = 3.2 -- studs: the head's length

type Rig = {
	head: MeshPart?,
	rim: MeshPart?,
	tpl: Vector3,
	a0: Attachment,
	a1: Attachment,
	holder: BasePart,
	beams: { Beam },
	braid: { Beam },
	runes: { MeshPart },
	el: any,
	spin: number,
	taut: boolean,
	t: number,
}
local rigs: { [Instance]: Rig } = setmetatable({}, { __mode = "k" }) :: any

local function headSize(tpl: Vector3): Vector3
	return tpl * (HEAD_LEN / tpl.Z)
end

-- ===== charge =====

function Harpoon.charge(data, windUp: number)
	local char: Model = data.caster
	local el = Common.element(data.spell)
	local base = Arcane.palmCharge(data, windUp, { size = 0.26, rings = 2, cage = 1.3, gold = false })
	if not base then
		return nil
	end
	local head = Arcane.neon("HarpoonHead", WHITE, 0.6)
	local rim = Arcane.neon("HarpoonHead", el.Secondary, 0.7)
	local tpl = head and head.Size
	local done = false
	Kit.every(function(_dt, t)
		if done then
			return false
		end
		local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not root or not head or not rim or not tpl then
			return true
		end
		local k = math.clamp(t / math.max(windUp, 0.05), 0, 1)
		local p = base.position()
		local s = 0.4 + 0.5 * (1 - (1 - k) ^ 2)
		local cf = CFrame.lookAt(p, p + root.CFrame.LookVector) * CFrame.new(0, 0, -HEAD_LEN * s * 0.4)
		head.Size = headSize(tpl) * s
		head.CFrame = cf * CFrame.Angles(0, 0, t * 3)
		rim.Size = head.Size * 1.12
		rim.CFrame = head.CFrame
		head.Transparency = math.max(0, 0.6 - k * 0.8) -- it condenses: faint first, solid by the throw
		rim.Transparency = 0.7 - 0.25 * k
		return true
	end)
	return {
		stop = function(cancelled: boolean)
			done = true
			if head then
				if cancelled then
					Arcane.shatter(head.Position, 3, el, { speed = { 6, 12 }, scale = 0.4 })
				end
				head:Destroy()
			end
			if rim then
				rim:Destroy()
			end
			base.stop(cancelled)
		end,
		position = base.position,
	}
end

-- ===== throw =====

function Harpoon.muzzle(origin: Vector3, dir: Vector3, el, data)
	local lod = Kit.budget.lod(origin, Kit.isMine(data and data.caster, nil))
	local cf = CFrame.lookAt(origin, origin + dir)
	Kit.starFlash(origin, el.Secondary, 7, 3)
	Arcane.ring(Mesh.up(origin, dir), 0.3, 2.4, 0.16, WHITE, { thick = 2 })
	Mesh.play("PressureCone", {
		cf = Mesh.along(origin + dir * 1.2, dir),
		scale = 0.5,
		grow = Vector3.new(1.8, 2.4, 1.8),
		time = 0.16,
		hold = 0,
		color = el.Secondary,
		alpha = { 0.45, 1 },
	})
	for i = -1, 1, 2 do
		Kit.slash(cf * CFrame.new(i * 0.5, 0, -0.8) * CFrame.Angles(0, 0, i * 0.4) * CFrame.Angles(math.pi / 2, 0, 0), {
			el = el,
			color = el.Secondary,
			size = 2.4,
			time = 0.14,
			hold = 0.1,
			sweep = i * 0.6,
			darkCopy = false,
		})
	end
	Kit.sparks(
		origin,
		14,
		{ el = el, color = el.Secondary, dir = dir, spread = 20, speed = { 45, 80 }, life = { 0.08, 0.2 }, lod = lod }
	)
	Common.sound("HookCast", origin)
end

-- the head and its cable
local function placeRig(rig: Rig, tip: Vector3, headPos: Vector3, facing: Vector3, dt: number)
	rig.t += dt
	local cf = CFrame.lookAt(headPos, headPos + facing) * CFrame.Angles(0, 0, rig.spin)
	if rig.head then
		rig.head.CFrame = cf
	end
	if rig.rim then
		rig.rim.CFrame = cf
	end
	-- the cable runs from the palm to the head's socket
	rig.holder.CFrame = CFrame.new(tip)
	rig.a1.WorldPosition = headPos - facing * (HEAD_LEN * 0.5)
	local len = (rig.a1.WorldPosition - tip).Magnitude
	-- the braid twists round the cable (curve sizes swinging), flat when taut
	local amp = if rig.taut then 0.15 else math.min(len * 0.03, 1.2)
	for i, b in ipairs(rig.braid) do
		local ph = rig.t * 14 + i * math.pi
		b.CurveSize0 = math.sin(ph) * amp * len * 0.08
		b.CurveSize1 = -math.sin(ph) * amp * len * 0.08
	end
	-- rune rings sliding up the cable from the palm to the head
	for i, r in ipairs(rig.runes) do
		local k = ((rig.t * 1.6 + i / #rig.runes) % 1)
		local p = tip:Lerp(rig.a1.WorldPosition, k)
		local d = rig.a1.WorldPosition - tip
		if d.Magnitude > 0.5 then
			r.CFrame = Mesh.up(p, d.Unit, rig.t * 6)
			r.Transparency = 0.2 + 0.8 * math.abs(k - 0.5) * 2
		else
			r.Transparency = 1
		end
	end
end

function Harpoon.make(origin: Vector3, dir: Vector3, el, data)
	local lod = Kit.budget.lod(origin, Kit.isMine(data and data.caster, nil))
	local core =
		Common.part({ Size = Vector3.one * 0.4, CFrame = CFrame.lookAt(origin, origin + dir), Transparency = 1 })
	local head = Arcane.neon("HarpoonHead", WHITE, 0)
	local rim = Arcane.neon("HarpoonHead", el.Secondary, 0.45)
	local tpl = Vector3.new(1, 0.8, HEAD_LEN)
	if head then
		tpl = head.Size
		head.Size = headSize(tpl)
		head.Parent = core
	end
	if rim then
		rim.Size = headSize(tpl) * 1.14
		rim.Parent = core
	end
	if not head then -- no kit: a small white-hot ball
		core.Transparency = 0
		core.Shape = Enum.PartType.Ball
		core.Size = Vector3.one * 0.8
		core.Color = el.Core
	end
	local holder =
		Common.part({ Size = Vector3.one * 0.2, Transparency = 1, CFrame = CFrame.new(origin), Parent = core })
	local a0 = Instance.new("Attachment")
	a0.Parent = holder
	local a1 = Instance.new("Attachment")
	a1.Parent = core
	-- the cable: white core, cyan rim, wide soft halo (Kit.beam "layers": visible on the dark floor)
	local beams = Kit.beam(a0, a1, { el = el, color = el.Secondary, width = 0.14, halo = 6, alpha = 0, parent = core })
	-- the braid: one or two thin cyan lines twisting round the cable
	local braid = {}
	for i = 1, (if lod >= 0.5 then 2 else 1) do
		local b = Instance.new("Beam")
		b.Attachment0, b.Attachment1 = a0, a1
		b.Width0, b.Width1 = 0.08, 0.08
		b.FaceCamera = true
		b.LightEmission = 1
		b.LightInfluence = 0
		b.Segments = 16
		b.Color = ColorSequence.new(if i == 1 then el.Secondary else WHITE)
		b.Transparency = NumberSequence.new(0.2)
		b.Parent = core
		table.insert(braid, b)
	end
	local runes = {}
	for _ = 1, (if lod >= 1 then 3 elseif lod >= 0.5 then 2 else 0) do
		local r = Arcane.neon("RingThin", el.Secondary, 0.3)
		if r then
			r.Size = Vector3.new(0.9, r.Size.Y * 3, 0.9)
			r.Parent = core
			table.insert(runes, r)
		end
	end
	local att = Instance.new("Attachment")
	att.Parent = core
	Common.emitter(att, {
		Texture = Common.Tex.GlowSoft or Common.Tex.Glow,
		LockedToPart = true,
		Rate = 20,
		Color = Common.seq(el.Secondary, el.Primary),
		Size = NumberSequence.new(4),
		Transparency = Common.nseq({ { 0, 0.5 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.1, 0.14),
	})
	if lod > 0.3 then
		Common.light(core, el.Light, 10, 1.4)
	end
	rigs[core] = {
		head = head,
		rim = rim,
		tpl = tpl,
		a0 = a0,
		a1 = a1,
		holder = holder,
		beams = beams,
		braid = braid,
		runes = runes,
		el = el,
		spin = 0,
		taut = false,
		t = 0,
	}
	return core
end

function Harpoon.step(entry, pos: Vector3, dir: Vector3, dt: number)
	local rig = rigs[entry.core]
	entry.origin = entry.origin or pos
	entry.core.CFrame = CFrame.lookAt(pos, pos + dir)
	if not rig then
		return
	end
	rig.spin += dt * 4
	placeRig(rig, HookRig.tip(entry), pos, dir, dt)
	entry.nextArc = (entry.nextArc or 0) - dt
	if entry.nextArc <= 0 then
		entry.nextArc = 0.06
		local tip = HookRig.tip(entry)
		local p = tip:Lerp(pos, 0.1 + math.random() * 0.8)
		Common.arc(p, p + Arcane.randomUnit() * 1.3, entry.el.Core, 0.04, 0.05, nil, 3)
	end
end

function Harpoon.stop(entry, data)
	local core = entry.core
	local rig = rigs[core]
	if not rig then
		core:Destroy()
		return
	end
	rig.taut = data.victim ~= nil or entry.victim ~= nil
	local last = os.clock()
	local hum = 0
	HookRig.stop(entry, data, function(pos: Vector3, facing: Vector3)
		local now = os.clock()
		placeRig(rig, HookRig.tip(entry), pos, facing, now - last)
		last = now
		hum += 1
		if rig.taut and hum % 3 == 0 then -- the taut cable hums: arcs running along it
			local tip = HookRig.tip(entry)
			local p = tip:Lerp(pos, math.random())
			Common.arc(p, p + Arcane.randomUnit() * 0.9, WHITE, 0.035, 0.05, nil, 3)
		end
	end, function()
		local tip = HookRig.tip(entry)
		Kit.starFlash(tip, rig.el.Secondary, 3.5, 2, { pop = false, streak = false })
		for _, b in ipairs(rig.beams) do
			b.Enabled = false
		end
		for _, b in ipairs(rig.braid) do
			b.Enabled = false
		end
		for _, c in ipairs(core:GetDescendants()) do
			if c:IsA("ParticleEmitter") or c:IsA("PointLight") then
				c.Enabled = false
			end
		end
		core:Destroy()
	end)
end

function Harpoon.late(entry, data)
	HookRig.late(entry, data)
	if data.victim and not entry.overlaid then
		entry.overlaid = true
		Kit.hitOverlay(data.victim, TechniqueFx.overlay(Common.element(data.spell)))
	end
end

-- ===== the bite =====

function Harpoon.impact(data, el, entry)
	if data.fizzle then
		return
	end
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local budget = Kit.budget.new(point, Kit.isMine(data.caster, data.victim))
	local _, att = Common.anchor(CFrame.lookAt(point, point + normal), 1.5)
	local rig = entry and rigs[entry.core]
	Kit.starFlash(point, el.Secondary, if data.victim then 9 else 5, if data.victim then 3 else 2)
	if rig and rig.head then -- the barbs flare white-hot for a beat
		local rim = rig.rim
		if rim then
			rim.Color = WHITE
			task.delay(0.12, function()
				if rim.Parent then
					rim.Color = el.Secondary
				end
			end)
		end
	end
	if data.victim then
		if entry and not entry.overlaid then
			entry.overlaid = true
			Kit.hitOverlay(data.victim, TechniqueFx.overlay(el))
		elseif not entry then
			Kit.hitOverlay(data.victim, TechniqueFx.overlay(el))
		end
		local root = data.victim:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root then -- a thin binding ring snapping tight round the waist, held while reeled in
			local ring = Arcane.neon("RingThin", WHITE, 0)
			local glow = Arcane.neon("RingThin", el.Secondary, 0.3)
			if ring and glow then
				local tpl = ring.Size
				local hold = Common.Config.Spells.List[data.spell].Knockback.PushTime
				Kit.every(function(_dt, t)
					local life = hold + 0.15
					if t >= life or not root.Parent then
						ring:Destroy()
						glow:Destroy()
						return false
					end
					local k = math.clamp(t / 0.08, 0, 1)
					local rad = 2.8 - 1.5 * (1 - (1 - k) ^ 3)
					local fade = math.clamp((t - hold) / 0.15, 0, 1)
					local s = rad / (tpl.X / 2)
					ring.Size = Vector3.new(tpl.X * s, tpl.Y * 3 * (1 - fade * 0.9), tpl.Z * s)
					glow.Size = ring.Size * Vector3.new(1.08, 2, 1.08)
					local cf = CFrame.new(root.Position) * CFrame.Angles(0, t * 4, 0)
					ring.CFrame, glow.CFrame = cf, cf
					ring.Transparency = fade
					glow.Transparency = 0.3 + 0.7 * fade
					return true
				end)
			end
		end
		task.delay(0.035, function()
			Kit.flipBurst(att, "ElectricSplash", 2, {
				Color = Common.seq(WHITE, el.Secondary),
				Size = Common.nseq({ { 0, 4 }, { 1, 6 } }),
				Lifetime = NumberRange.new(0.1, 0.13),
				Speed = NumberRange.new(0),
				Brightness = 3,
				ZOffset = 1,
			}, { budget = budget })
		end)
		Kit.floorLight(point, el.Light, 10, 1.8, 0.35, { budget = budget })
		Common.sound("HookGrab", point)
	else
		-- it bites into the surface
		Arcane.crossSlash(point, normal, el, 3)
		if normal.Y > 0.6 then
			Kit.groundMark("gouge", point, normal, 2.5, { el = el, budget = budget, coolTime = 1.2 })
		end
		Common.sound("BoltImpact", point)
	end
	task.delay(0.06, function()
		Kit.sparks(att, if data.victim then 22 else 14, {
			el = el,
			color = el.Secondary,
			dir = normal,
			spread = 70,
			speed = { 25, 55 },
			life = { 0.12, 0.28 },
			gravity = 30,
			budget = budget,
		})
	end)
	Kit.flipBurst(
		att,
		"SmokeRoll",
		2,
		Arcane.smoke(el.Dark, {
			Size = Common.nseq({ { 0, 1 }, { 1, 2.5 } }),
			Speed = NumberRange.new(1, 3),
			Transparency = Common.nseq({ { 0, 0.45 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.5, 0.7),
		}),
		{ budget = budget }
	)
end

return Harpoon
