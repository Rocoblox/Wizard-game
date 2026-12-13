-- Shock Whip look (Lightning + Hook, Source "RightHand", pose "ShockWhip": the hand swung back high behind the
-- head, then cracked down overhead and yanked back). Phase C pass (2026-12-10) to the reel bar.
--
--   charge   current gathers in the raised palm (Shock.palm): white-hot point, blue-white halo, arcs up the arm.
--   release  a gold star and a 2-frame electric starburst at the palm, a thin gold crescent along the overhead crack.
--   flight   a whip of living lightning: a jagged lash whose corners jump every frame, a white-hot cord inside a
--            blue-white glow and a faint gold sheath, a blazing star tip spitting sparks, arcs dancing off it.
--   latch    the crack of a discharge: a curled strike (WhipLash) and a 3D starburst cut after 2-3 frames, a gold
--            star, then the electric splash (35 ms) and streak sparks (60 ms), a small jagged ring on the surface,
--            a short floor light; the caught body flashes storm-yellow with current crawling over it, and pulses
--            of current run down the lash from the palm to the victim while it drags them in.
-- No flames, chain or claw (Fire Whip, Ice Chain, Arcane Hook). Lights kept small (bodies must not wash out).

local Common = require(script.Parent.Common)
local HookRig = require(script.Parent.HookRig)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Shock = require(script.Parent.Shock)

local ShockWhip = {}

local N = 12 -- rope segments
local JAG = 0.35 -- studs the corners jump off the rope line
local WHITE = Color3.new(1, 1, 1)
local ARC = Shock.ARC

-- head -> { parts (rope points), segs (beams per segment), el }
local rigs: { [BasePart]: { [string]: any } } = setmetatable({}, { __mode = "k" }) :: any

local function rand(): Vector3
	return Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5).Unit
end

function ShockWhip.charge(data, windUp: number)
	return Shock.palm(data.caster, data.spell, windUp, { scale = 0.9 })
end

function ShockWhip.muzzle(origin: Vector3, dir: Vector3, el, data)
	local lod = Kit.budget.lod(origin, Kit.isMine(data and data.caster, nil))
	Kit.starFlash(origin, el.Primary, 3.5, 2, { pop = false })
	Shock.spark(origin, 1.4, 2)
	-- a thin gold crescent along the overhead crack (upright, bulging toward the target)
	local side = dir:Cross(Vector3.yAxis)
	side = if side.Magnitude > 1e-3 then side.Unit else Vector3.xAxis
	Kit.slash(CFrame.fromMatrix(origin + dir * 1.2, dir:Cross(side), side, -dir), {
		el = el,
		size = 4,
		time = 0.15,
		hold = 0.15,
		sweep = 0.9,
	})
	Kit.sparks(origin, 10, { color = ARC, dir = dir, spread = 35, speed = { 20, 40 }, life = { 0.1, 0.22 }, lod = lod })
	Common.sound("HookCast", origin)
	Common.sound("ZapCharge", origin)
end

function ShockWhip.make(origin: Vector3, dir: Vector3, el, _data)
	local head =
		Common.part({ Size = Vector3.one * 0.4, CFrame = CFrame.lookAt(origin, origin + dir), Transparency = 1 })
	local tipAtt = Instance.new("Attachment")
	tipAtt.Parent = head
	Common.emitter(tipAtt, { -- the blazing tip
		Texture = Common.Tex.StarFlash4 or Common.Tex.Starburst,
		Rate = 40,
		Color = Common.seq(WHITE, ARC),
		LightEmission = 1,
		Size = Common.nseq({ { 0, 1.5 }, { 1, 0.5 } }),
		Rotation = NumberRange.new(-15, 15),
		Lifetime = NumberRange.new(0.04, 0.06),
	})
	Common.emitter(tipAtt, { -- sparks spitting off the tip
		Texture = Common.Tex.Square,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Squash = Common.nseq({ { 0, 2.6 }, { 1, 2.2 } }),
		Rate = 45,
		Color = Common.seq(WHITE, el.Primary),
		LightEmission = 1,
		Size = Common.nseq({ { 0, 0.18 }, { 1, 0 } }),
		Speed = NumberRange.new(6, 14),
		SpreadAngle = Vector2.new(180, 180),
		Acceleration = Vector3.new(0, -35, 0),
		Drag = 2,
		Lifetime = NumberRange.new(0.15, 0.35),
	})
	Common.light(head, ARC, 7, 0.9) -- small: an earlier, stronger one washed bodies out
	local parts, atts, segs = {}, {}, {}
	for i = 0, N do
		local p = Common.part({ Size = Vector3.one * 0.2, CFrame = CFrame.new(origin), Transparency = 1 })
		local a = Instance.new("Attachment")
		a.Parent = p
		table.insert(atts, a)
		table.insert(parts, p)
		if i > 0 then
			local seg = {}
			for _, w in ipairs({
				-- wider than before (playtest: the lash was too thin to read at 25 studs)
				{ 0.3, WHITE, 0, 1 },
				{ 0.95, ARC, 0.35, 1 },
				{ 2.2, el.Primary, 0.82, 0.8 },
			}) do
				local b = Instance.new("Beam")
				b.Attachment0 = atts[i]
				b.Attachment1 = a
				local taper = 1 - (i - 1) / N * 0.45
				b.Width0, b.Width1 = w[1] * taper, w[1] * taper
				b.FaceCamera = true
				b.LightEmission = w[4]
				b.LightInfluence = 0
				b.Segments = 1
				b.Color = Common.seq(w[2])
				b.Transparency = NumberSequence.new(w[3])
				b.Parent = p
				table.insert(seg, { beam = b, width = w[1] * taper, a0 = w[3] })
			end
			table.insert(segs, seg)
		end
	end
	Common.emitter(atts[math.floor(N / 2)], { -- a faint haze of specks round the middle of the lash
		Texture = Common.Tex.Specs,
		Rate = 20,
		Color = Common.seq(el.Secondary),
		Size = Common.nseq({ { 0, 0.14 }, { 1, 0.02 } }),
		Speed = NumberRange.new(1, 3),
		SpreadAngle = Vector2.new(180, 180),
		Lifetime = NumberRange.new(0.3, 0.5),
	})
	rigs[head] = { parts = parts, segs = segs, el = el, pulse = -1 }
	return head
end

local function draw(entry, pos: Vector3, facing: Vector3, dt: number)
	local head = entry.core
	local rig = rigs[head]
	head.CFrame = CFrame.lookAt(pos, pos + facing)
	if not rig then
		return
	end
	entry.phase = (entry.phase or 0) + dt * 18
	local tip = HookRig.tip(entry)
	local len = (pos - tip).Magnitude
	local amp = math.min(len * 0.07, 1.3)
	local pts = HookRig.rope(tip, pos, N, amp, 1.8, entry.phase, 0.5)
	-- the corners jump every frame (not every corner every frame: some hold for a beat, like real arcs)
	for i, p in ipairs(rig.parts) do
		local pt = pts[i]
		if i > 1 and i < #rig.parts and math.random() < 0.7 then
			pt += rand() * JAG * math.random()
		end
		p.CFrame = CFrame.new(pt)
	end
	-- pulses of current running from the wand down the lash while it pulls someone in
	local pulse = rig.pulse
	if entry.victim then
		rig.pulse = (pulse + dt * 3.5) % 1
	end
	local flick = 0.8 + math.random() * 0.4
	for i, seg in ipairs(rig.segs) do
		local k = i / N
		local boost = 1
		if rig.pulse >= 0 then
			local d = math.abs(k - rig.pulse)
			boost = 1 + math.max(0, 1 - d * 8) * 1.4
		end
		for _, s in ipairs(seg) do
			s.beam.Width0 = s.width * flick * boost
			s.beam.Width1 = s.width * flick * boost
		end
	end
	-- small arcs dancing off the lash
	entry.nextArc = (entry.nextArc or 0) - dt
	if entry.nextArc <= 0 and len > 2 then
		entry.nextArc = 0.05
		local i = math.random(2, N)
		local at = rig.parts[i].Position
		Common.arc(at, at + rand() * (0.8 + math.random() * 1.2), ARC, 0.04, 0.06, nil, 3)
	end
end

function ShockWhip.step(entry, pos: Vector3, dir: Vector3, dt: number)
	draw(entry, pos, dir, dt)
end

function ShockWhip.stop(entry, data)
	local last = os.clock()
	HookRig.stop(entry, data, function(pos, facing)
		local now = os.clock()
		draw(entry, pos, facing, now - last)
		last = now
	end, function()
		local rig = rigs[entry.core]
		rigs[entry.core] = nil
		if rig then
			-- the lash dies as an afterglow: thinner and fainter over 0.3 s (it used to vanish in one frame)
			local t0 = os.clock()
			Shock.animate(function(now: number)
				local k = (now - t0) / 0.3
				if k >= 1 then
					for _, p in ipairs(rig.parts) do
						p:Destroy()
					end
					return false
				end
				for _, seg in ipairs(rig.segs) do
					for _, sb in ipairs(seg) do
						local w = sb.width * (1 - 0.8 * k)
						sb.beam.Width0, sb.beam.Width1 = w, w
						sb.beam.Transparency = NumberSequence.new(math.min(1, sb.a0 + (1 - sb.a0) * k))
					end
				end
				return true
			end)
		end
		entry.core:Destroy()
	end)
end

local function overlay(entry, data, el)
	if data.victim and not (entry and entry.overlaid) then
		if entry then
			entry.overlaid = true
		end
		Shock.hit(data.victim, el, { time = 0.45, arcs = 5 })
	end
end

function ShockWhip.late(entry, data)
	HookRig.late(entry, data)
	overlay(entry, data, Common.element(data.spell))
end

function ShockWhip.impact(data, el, entry)
	if data.fizzle then
		return
	end
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local mine = Kit.isMine(data.caster, data.victim)
	local budget = Kit.budget.new(point, mine)
	-- the crack: a curled strike and a 3D starburst round the point, cut after 2-3 frames, a gold star
	for i = 1, 2 do
		Mesh.play("WhipLash", {
			cf = CFrame.lookAt(point, point + normal)
				* CFrame.Angles(math.pi / 2, math.random() * math.pi * 2, (i - 1) * 0.6),
			scale = 1.1 + i * 0.35,
			grow = 1.25,
			time = 0.08,
			color = if i == 1 then WHITE else ARC,
			hold = 0.5,
			cut = true,
			spin = Vector3.new(0, 14, 0),
		})
	end
	Kit.starFlash(point, el.Primary, 5.5, 3)
	Shock.spark(point, 2.6, 2)
	Kit.floorLight(point, el.Light, 9, 1.5, 0.3, { budget = budget })
	Shock.ring(point, normal, 0.5, 3.5, 0.2, { dark = el.Dark })
	-- the discharge stays: a channel palm -> point re-striking for 0.4 s in a glow sheath, then an afterglow
	local caster = data.caster
	local from = (caster and Common.castPoint(caster, data.spell)) or (point + normal * 8)
	Shock.channel(from, point, {
		width = 0.6,
		time = 0.4,
		sheath = 1.1,
		afterglow = 0.3,
		seg = 6,
		ends = function()
			local torso = data.victim and Shock.torsoOf(data.victim)
			return (caster and Common.castPoint(caster, data.spell)) or from, if torso then torso.Position else point
		end,
	})
	overlay(entry, data, el)
	task.delay(0.035, function()
		Shock.splash(point, 3.5, budget)
	end)
	task.delay(0.06, function()
		Kit.sparks(point, 26, {
			el = el,
			dir = normal,
			spread = 85,
			speed = { 25, 55 },
			life = { 0.15, 0.4 },
			gravity = 55,
			budget = budget,
		})
	end)
	for _ = 1, 4 do -- arcs spitting off the point
		Shock.fork(point, point + (normal + rand()).Unit * (1.5 + math.random() * 2), 0.14, WHITE, 0.05, 0.08)
	end
	if not data.victim and normal.Y > 0.6 then
		Shock.burn(point, normal, 4, el, { cool = 1.4, cracks = true, life = 4 })
	end
	Common.sound("HookGrab", point)
	Common.sound("ZapStrike", point)
	Common.shake(0.3, 0.15, point, 30)
end

return ShockWhip
