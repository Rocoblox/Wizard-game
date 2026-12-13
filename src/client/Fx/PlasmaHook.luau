-- Plasma Hook look (Epic wave 1, Fire + Hook + Lightning: "grabs a target and pulls them to you, made of Plasma";
-- Burn, Shock). Server: Forms/Bolt.luau (Look Hook, Pull StopAt: the victim stops in front of the caster, W-046;
-- option Splatter: when it catches, the plasma discharges round the victim, Forms/Splatter.luau). Brief:
-- Docs/VfxReference/EPIC_WAVES_BRIEF.md. Plasma's palette and pieces (Fx/PlasmaKit.luau), its own shape: a claw of
-- white-hot plasma on a crackling tether of lightning, big and bright enough to read on the dark floor from ~25 studs.
--
-- In plain words, phase by phase:
--   charge   (pose "PlasmaHook": the right arm drawn back at the shoulder, fingers hooked like a claw, the left
--            hand forward) a plasma ball grows in the clawed right palm, arcs snapping off the fingers, current up
--            the forearm, sparks sucked in.
--   release  (the arm whips forward) an amber star, a thin ring punched forward, sparks and a fire puff.
--   flight   a white-hot claw (HookHead in an amber rim, 2x size) with a small plasma ball at its root, fire
--            tongues and sparks trailing; behind it the tether: two jagged channels (white core, pale-yellow rim)
--            re-struck every 2 frames inside a soft amber glow line, swinging and twisting from the palm.
--   catch    on a body: a hard star, the claw clamps on, then (the new behaviour, Splatter) the plasma
--            DISCHARGES: a flat electric ring thrown out to Splatter.Radius, arcs leaping from the victim to the
--            ground all round, a burst of fire, a star scorch at their feet. On a wall or the floor: sparks, a
--            scorch, and the claw comes back empty.
--   pull     the claw holds on while the tether drags the victim in (they stop in front of the caster), the
--            channels crackling harder; then it lets go and the tether snaps back into the palm with a spark.
--   hit      a struck body: arcs crawl over it with a lick of flame; it flashes amber (once a second).
--
-- Interface (Fx/Bolt.luau Own + Fx/Charge.luau OWN): charge / muzzle / make / step / stop / impact / late, hit.

local Common = require(script.Parent.Common)
local HookRig = require(script.Parent.HookRig)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local FR = require(script.Parent.FireReactions)
local Shock = require(script.Parent.Shock)
local PK = require(script.Parent.PlasmaKit)

local PlasmaHook = {}

local WHITE = Color3.new(1, 1, 1)
local randomUnit = PK.randomUnit
local SEGS = 10
local CLAW = 2 -- HookHead scale (big enough to read at ~25 studs)

-- ===== charge =====

function PlasmaHook.charge(data, windUp: number)
	return PK.palmCharge(data, windUp, { r1 = 0.5, arms = { "Right" } })
end

-- ===== release =====

function PlasmaHook.muzzle(origin: Vector3, dir: Vector3, el, data)
	local lod = Kit.budget.lod(origin, Kit.isMine(data and data.caster, nil))
	local _, att = Common.anchor(CFrame.lookAt(origin, origin + dir), 1.5)
	Kit.starFlash(origin, el.Secondary, 3.5, 2)
	Mesh.play("RingThin", {
		cf = Mesh.up(origin + dir * 0.8, dir),
		scale = Vector3.new(0.5, 3, 0.5),
		grow = Vector3.new(2.4, 0.2, 2.4),
		time = 0.14,
		hold = 0,
		color = el.Core,
		alpha = { 0, 1 },
	})
	Kit.sparks(att, 16, { el = el, dir = dir, spread = 20, speed = { 40, 75 }, life = { 0.08, 0.18 }, lod = lod })
	Common.burst(
		att,
		Kit.budget.count(3, lod),
		FR.burst({
			Color = Common.seq(el.Secondary, el.Primary),
			EmissionDirection = Enum.NormalId.Front,
			SpreadAngle = Vector2.new(15, 15),
			Speed = NumberRange.new(14, 24),
			Drag = 8,
			Size = Common.nseq({ { 0, 1 }, { 1, 1.8 } }),
			Transparency = Common.nseq({ { 0, 0 }, { 0.6, 0.3 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.16, 0.24),
			LightEmission = 0.45,
		})
	)
	if data and data.caster then
		Shock.armArc(data.caster, "Right")
	end
	Common.sound("HookCast", origin)
	Common.sound("ZapStrike", origin)
end

-- ===== flight: the claw on its tether =====

local rigs: { [BasePart]: any } = setmetatable({}, { __mode = "k" }) :: any

local function newChannel(color: Color3, width: number)
	local parts = table.create(SEGS)
	for i = 1, SEGS do
		parts[i] = Common.part({ Size = Vector3.new(width, width, 1), Color = color, Transparency = 1 })
	end
	return { parts = parts, width = width }
end

local function layChannel(ch, pts: { Vector3 }, jit: number, alpha: number)
	local n = #pts - 1
	local prev = pts[1]
	for i = 1, SEGS do
		local seg = ch.parts[i]
		if i <= n then
			local pt = pts[i + 1]
			if i < n then
				pt += randomUnit() * jit
			end
			local sl = (pt - prev).Magnitude
			local w = ch.width * (0.75 + math.random() * 0.5)
			seg.Size = Vector3.new(w, w, sl + w * 0.6)
			seg.CFrame = CFrame.lookAt((prev + pt) / 2, pt)
			seg.Transparency = alpha + math.random() * 0.15
			prev = pt
		else
			seg.Transparency = 1
		end
	end
end

function PlasmaHook.make(origin: Vector3, dir: Vector3, el, data)
	local lod = Kit.budget.lod(origin, Kit.isMine(data and data.caster, nil))
	-- an invisible carrier part (Bolt keeps it as entry.core); the claw and the glow hang off it
	local core =
		Common.part({ Size = Vector3.one * 0.4, CFrame = CFrame.lookAt(origin, origin + dir), Transparency = 1 })
	local head = Mesh.clone("HookHead", { Material = Enum.Material.Neon, Color = WHITE, Transparency = 0 })
	local rim = Mesh.clone("HookHead", { Material = Enum.Material.Neon, Color = el.Primary, Transparency = 0.45 })
	if head then
		head.Size *= CLAW
		head.Parent = core
	end
	if rim then
		rim.Size = (if head then head.Size else rim.Size * CLAW) * 1.2
		rim.Parent = core
	end
	local ball = PK.globe(origin, 0.45, el, { flame = 40 })
	ball.heart.Parent = core
	if not head then -- no kit: the plasma ball alone, bigger
		ball:place(origin, 0.8)
	end
	local att = Instance.new("Attachment")
	att.Parent = core
	Common.emitter(
		att,
		FR.flame({
			Color = Common.seq(el.Secondary, el.Primary),
			Rate = 50 * math.max(lod, 0.5),
			EmissionDirection = Enum.NormalId.Back,
			SpreadAngle = Vector2.new(15, 15),
			Speed = NumberRange.new(3, 6),
			Size = Common.nseq({ { 0, 1.2 }, { 0.5, 0.9 }, { 1, 0.2 } }),
			Transparency = Common.nseq({ { 0, 0.1 }, { 0.6, 0.35 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.14, 0.2),
			LightEmission = 0.4,
		})
	)
	Common.emitter(
		att,
		FR.streaks(Common.seq(el.Core, el.Secondary), {
			Rate = 30 * lod,
			Speed = NumberRange.new(4, 10),
			SpreadAngle = Vector2.new(180, 180),
			Acceleration = Vector3.new(0, -25, 0),
			Lifetime = NumberRange.new(0.15, 0.3),
		})
	)
	-- the tether: two jagged channels and a soft amber glow line from the palm to the claw
	local holder = Common.part({ Size = Vector3.one * 0.2, Transparency = 1, CFrame = CFrame.new(origin) })
	local a0 = Instance.new("Attachment")
	a0.Parent = holder
	local a1 = Instance.new("Attachment")
	a1.Parent = core
	local beams = {}
	for _, spec in ipairs({ { 0.5, el.Secondary, 0.55 }, { 2.2, el.Primary, 0.78 } }) do
		local b = Instance.new("Beam")
		b.Attachment0 = a0
		b.Attachment1 = a1
		b.Width0, b.Width1 = spec[1], spec[1]
		b.FaceCamera = true
		b.LightEmission = 1
		b.LightInfluence = 0
		b.Segments = 1
		b.Color = ColorSequence.new(spec[2])
		b.Transparency = NumberSequence.new(spec[3])
		b.Texture = if spec[1] > 1 then Common.Tex.Glow else ""
		b.TextureMode = Enum.TextureMode.Stretch
		b.Parent = holder
		table.insert(beams, b)
	end
	local light = if lod > 0.3 then Common.light(core, el.Light, 10, 1.2) else nil
	rigs[core] = {
		head = head,
		rim = rim,
		ball = ball,
		holder = holder,
		beams = beams,
		light = light,
		channels = { newChannel(WHITE, 0.14), newChannel(el.Secondary, 0.28) },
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
	local cf = CFrame.lookAt(pos, pos + facing) * CFrame.Angles(0, 0, t * 4)
	core.CFrame = cf
	local hcf = cf * CFrame.Angles(math.pi / 2, 0, 0) * CFrame.new(0, 0.5, 0)
	if rig.head then
		rig.head.CFrame = hcf
	end
	if rig.rim then
		rig.rim.CFrame = hcf
	end
	rig.ball:place(pos - facing * 0.9, if rig.head then 0.45 else 0.8)
	local tip = HookRig.tip(entry)
	rig.holder.CFrame = CFrame.new(tip)
	local root = pos - facing * 1.2
	local len = (root - tip).Magnitude
	rig.redraw -= 1
	if rig.redraw <= 0 then
		rig.redraw = 2
		local n = math.clamp(math.ceil(len / 3), 2, SEGS)
		local pts = HookRig.rope(tip, root, n, math.min(len * 0.05, 1.2), 1.5, t * 7, 0.5)
		local jit = if hard then 0.5 else 0.3
		layChannel(rig.channels[1], pts, jit, 0)
		layChannel(rig.channels[2], pts, jit * 1.4, 0.15)
		for i, b in ipairs(rig.beams) do
			local w = (if i == 1 then 0.5 else 2.2) * (0.8 + math.random() * 0.4)
			b.Width0, b.Width1 = w, w
		end
	end
	if rig.light then
		rig.light.Brightness = 0.9 + math.random() * 0.6
	end
	if hard and math.random() < 0.3 then -- the tether crackling harder while it drags
		local k = math.random()
		local p = tip:Lerp(root, k)
		PK.crackle(p, p + randomUnit() * 1.5, entry.el, 0.06, 0.06)
	end
end

function PlasmaHook.step(entry, pos: Vector3, dir: Vector3, _dt: number)
	draw(entry, pos, dir)
end

function PlasmaHook.stop(entry, data)
	HookRig.stop(entry, data, function(pos, facing)
		draw(entry, pos, facing, entry.victim ~= nil)
	end, function()
		local core = entry.core
		local rig = rigs[core]
		rigs[core] = nil
		local at = HookRig.tip(entry)
		if rig then
			for _, ch in ipairs(rig.channels) do
				for _, p in ipairs(ch.parts) do
					p:Destroy()
				end
			end
			rig.ball:off()
			rig.holder:Destroy()
		end
		core:Destroy()
		-- the tether snaps back into the palm with a spark
		Shock.spark(at, 1.2, 2, entry.el.Secondary)
		Kit.sparks(at, 10, { el = entry.el, speed = { 8, 18 }, gravity = 40, life = { 0.15, 0.3 } })
	end)
end

-- ===== the catch =====

function PlasmaHook.late(entry, data)
	HookRig.late(entry, data)
end

function PlasmaHook.impact(data, el, entry)
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local budget = Kit.budget.new(point, Kit.isMine(data.caster, data.victim))
	if data.fizzle then
		Kit.starFlash(point, el.Secondary, 2.5, 2, { pop = false })
		Kit.sparks(point, 12, { el = el, speed = { 10, 22 }, gravity = 40, budget = budget })
		return
	end
	Kit.starFlash(point, el.Core, 4.5, 2)
	Shock.spark(point, 1.8, 2, el.Secondary)
	Common.sound("HookGrab", point)
	Common.sound("BoltImpact", point)
	Common.shake(0.2, 0.15, point, 25)
	if data.victim then
		if entry then
			HookRig.late(entry, data)
		end
		PK.body(data.victim, point, el)
		-- the discharge (the new behaviour): a ring thrown out to the splatter's reach, arcs to the ground all round
		local _, spell = Common.element(data.spell)
		local radius = (spell and spell.Splatter and spell.Splatter.Radius) or 7
		local gp, gn = FR.ground(point, 8)
		task.delay(0.04, function()
			Shock.ring(gp + gn * 0.12, gn, 1, radius, 0.25, { rim = el.Secondary })
			local n = if budget.lod >= 0.5 then 6 else 3
			for i = 1, n do
				local a = (i / n) * math.pi * 2 + math.random() * 0.6
				local to = gp + Vector3.new(math.cos(a), 0.2, math.sin(a)) * radius * (0.6 + math.random() * 0.4)
				PK.arc(point, to, el, 0.35, 0.12)
			end
			Kit.flipBurst(point, "FireBurstHD", 4, {
				Color = ColorSequence.new(WHITE, Color3.fromRGB(255, 200, 150)),
				Size = Common.nseq({ { 0, 3 }, { 1, 5.5 } }),
				Speed = NumberRange.new(6, 12),
				Drag = 6,
				Lifetime = NumberRange.new(0.35, 0.5),
				LightEmission = 0.5,
			}, { budget = budget })
			Kit.sparks(point, 24, { el = el, speed = { 30, 60 }, gravity = 50, life = { 0.15, 0.3 }, budget = budget })
			Kit.floorLight(gp, el.Light, radius * 2, 2, 0.5, { budget = budget })
			Shock.burn(gp, gn, 4, el, { cool = 0.8, life = 3 })
			Common.sound("ZapStrike", point)
		end)
	else
		-- a wall or the floor: sparks and a scorch
		Kit.sparks(point, 18, { el = el, dir = normal, spread = 70, speed = { 20, 45 }, gravity = 50, budget = budget })
		Shock.burn(point, normal, 3, el, { cool = 0.6, life = 2.5 })
	end
end

-- ===== a struck body (the caught one, and those the discharge hits) =====

function PlasmaHook.hit(point: Vector3, el, data)
	PK.body(data and data.victim, point, el)
end

return PlasmaHook
