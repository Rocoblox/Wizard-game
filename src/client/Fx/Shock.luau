-- Lightning's shared look (the element file, Phase C 2026-12-10). Two parts:
--
-- 1. The Shock status look (Lightning's effect: "very short freeze"): for the split second the legs are locked,
--    the body flashes storm-yellow (hit overlay), real electricity runs through it (jagged arcs limb to limb and
--    out to the air), sparks spit off the joints, a dim cold flicker (never a big light: an earlier version washed
--    bodies out), and when it ends a thin dark wisp of smoke rises off the shoulders.
--    Called from ElementFx.status (SpellFx "Status" { victim, effect = "Shock", time }).
--
-- 2. Building blocks every Lightning spell uses, in the fighter reel's two-colour language
--    (Docs/VfxReference/fighter_breakdown.md): gold (el.Primary) = force and impact, blue-white (Shock.ARC) = the
--    current itself, white-hot at every core, storm-dark (el.Dark) next to it.
--      Shock.fork(a, b, width, color, alpha, life, flat?)  one jagged channel (LightningFork mesh) that THINS out
--      Shock.bolt(a, b, width, life, flat?, rim?)          white core + blue-white (or rim) copy round it
--      Shock.chain(a, b, width, life, opts?)               a long bolt laid as a chain of jagged forks
--      Shock.spark(at, size, frames?)                      ArcBurst: a 3D electric starburst for 2-3 frames
--      Shock.ring(pos, normal, r0, r1, time, opts?)        a flat jagged electric shock ring (JaggedRing)
--      Shock.splash(at, size, budget?)                     the ElectricSplash flipbook (white -> blue-white)
--      Shock.burn(pos, normal, size, el, opts?)            the Lichtenberg burn: glows white, cools gold -> ember,
--                                                           a dark scorch stays (physical leftover)
--      Shock.hit(victim, el, opts?)                        hit overlay + current crawling over the struck body
--      Shock.armArc(char, side?)                           one arc crawling up the forearm to the palm
--      Shock.palm(char, spellId, windUp, opts?) -> handle  the charge in the palm: energy is born in the hand
-- Every mesh piece falls back quietly (Common.arc) when the mesh is missing.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Common = require(script.Parent.Common)
local Ground = require(script.Parent.Ground)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Targets = require(ReplicatedStorage:WaitForChild("Shared").Modules.Targets)

local Shock = {}

local WHITE = Color3.new(1, 1, 1)
local ARC = Color3.fromRGB(190, 220, 255) -- blue-white of a real spark (the current)
local EMBER = Color3.fromRGB(150, 60, 12) -- what glowing burns cool to before going dark
local SCORCH = Color3.fromRGB(22, 20, 24)
local FORKS = { "LightningForkA", "LightningForkB", "LightningForkC" }
Shock.ARC = ARC
Shock.EMBER = EMBER

-- ===== one per-frame loop for this module's animations (a job returns true to keep running) =====

local jobs: { (number, number) -> boolean } = {}
local function animate(fn: (number, number) -> boolean)
	table.insert(jobs, fn)
end
Shock.animate = animate
RunService.RenderStepped:Connect(function(dt: number)
	local now = os.clock()
	for i = #jobs, 1, -1 do
		local ok, keep = pcall(jobs[i], now, dt)
		if not ok then
			warn("[Fx.Shock] " .. tostring(keep))
		end
		if not (ok and keep) then
			table.remove(jobs, i)
		end
	end
end)

local function randomUnit(): Vector3
	local v = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5)
	return if v.Magnitude > 1e-3 then v.Unit else Vector3.yAxis
end
Shock.randomUnit = randomUnit

local function neon(name: string, color: Color3, transparency: number?): MeshPart?
	return Mesh.clone(name, { Material = Enum.Material.Neon, Color = color, Transparency = transparency or 0 })
end

-- ===== channels =====

-- A jagged lightning channel from a to b: full width for a third of its life, then THINNER to nothing (look rule 3).
-- width = X/Z multiplier of the ~1.2-stud-wide fork mesh. flat = its branches spread sideways (ground arcs).
function Shock.fork(a: Vector3, b: Vector3, width: number, color: Color3, alpha: number, life: number, flat: boolean?)
	local d = b - a
	local len = d.Magnitude
	if len < 0.05 then
		return
	end
	local p = neon(FORKS[math.random(1, #FORKS)], color, alpha)
	if not p then
		Common.arc(a, b, color, width * 0.12, life, nil, math.clamp(math.floor(len / 1.5), 3, 8))
		return
	end
	local roll = if flat then (if math.random() < 0.5 then 0 else math.pi) else math.random() * math.pi * 2
	p.CFrame = Mesh.along((a + b) / 2, d.Unit, roll)
	local tpl = p.Size
	local full = Vector3.new(tpl.X * width, len, tpl.Z * width * (if flat then 0.35 else 1))
	p.Size = full
	local t0 = os.clock()
	local hold = life * 0.35
	animate(function(now: number)
		local t = now - t0
		if t >= life or not p.Parent then
			p:Destroy()
			return false
		end
		if t > hold then
			local k = (t - hold) / (life - hold)
			local thin = math.max(1 - k * k, 0.04)
			p.Size = Vector3.new(full.X * thin, len, full.Z * thin)
			p.Transparency = alpha + (1 - alpha) * k * k
		end
		return true
	end)
end

-- A bolt: white-hot core inside a softer blue-white (or `rim`) copy.
function Shock.bolt(a: Vector3, b: Vector3, width: number, life: number, flat: boolean?, rim: Color3?)
	Shock.fork(a, b, width, WHITE, 0, life, flat)
	Shock.fork(a, b, width * 1.9, rim or ARC, 0.55, life * 0.85, flat)
end

-- A long bolt laid as a chain of forks with its own big kinks (a 4-stud fork mesh stretched over 40 studs reads
-- as a smooth rope). opts: seg (studs per link, default 7), jit (kink size, default 0.12 of a link), rim, flat.
-- Returns the corner points (for forks branching off it).
function Shock.chain(a: Vector3, b: Vector3, width: number, life: number, opts: any?): { Vector3 }
	local o = opts or {}
	local d = b - a
	local len = d.Magnitude
	local pts = { a }
	if len < 0.1 then
		return pts
	end
	local n = math.clamp(math.ceil(len / (o.seg or 7)), 1, 10)
	local side = d:Cross(Vector3.yAxis)
	if side.Magnitude < 1e-3 then
		side = d:Cross(Vector3.xAxis)
	end
	side = side.Unit
	local up = side:Cross(d).Unit
	local jit = (o.jit or 0.12) * len / n
	for i = 1, n - 1 do
		local k = i / n
		table.insert(pts, a + d * k + (side * (math.random() * 2 - 1) + up * (math.random() * 2 - 1)) * jit)
	end
	table.insert(pts, b)
	for i = 2, #pts do
		Shock.bolt(pts[i - 1], pts[i], width, life, o.flat, o.rim)
	end
	return pts
end

-- a Neon cylinder from a to b (d studs thick): the glow sheath round a channel
local function rod(a: Vector3, b: Vector3, d: number, color: Color3, alpha: number): BasePart
	local len = math.max((b - a).Magnitude, 0.05)
	return Common.part({
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(len, d, d),
		CFrame = CFrame.lookAt((a + b) / 2, b) * CFrame.Angles(0, math.pi / 2, 0),
		Color = color,
		Transparency = alpha,
	})
end
Shock.rod = rod

-- Corner points of a jagged run a -> b: n links, each corner kicked sideways by jit * link length.
function Shock.kinks(a: Vector3, b: Vector3, n: number, jit: number): { Vector3 }
	local d = b - a
	local pts = { a }
	local side = d:Cross(Vector3.yAxis)
	if side.Magnitude < 1e-3 then
		side = d:Cross(Vector3.xAxis)
	end
	if side.Magnitude < 1e-3 then
		return { a, b }
	end
	side = side.Unit
	local up = side:Cross(d).Unit
	local kick = jit * d.Magnitude / n
	for i = 1, n - 1 do
		table.insert(pts, a + d * (i / n) + (side * (math.random() * 2 - 1) + up * (math.random() * 2 - 1)) * kick)
	end
	table.insert(pts, b)
	return pts
end

-- A soft see-through glow that FOLLOWS a jagged line (one thin Neon rod per link, so it zig-zags with the bolt;
-- never one straight tube), fading and thinning over `life` seconds. d = rod thickness.
function Shock.glowPath(pts: { Vector3 }, d: number, life: number, color: Color3?, alpha: number?)
	local a0 = alpha or 0.82
	local rods = {}
	for i = 2, #pts do
		if (pts[i] - pts[i - 1]).Magnitude > 0.05 then
			table.insert(rods, rod(pts[i - 1], pts[i], d, color or ARC, a0))
		end
	end
	local t0 = os.clock()
	animate(function(now: number)
		local k = (now - t0) / life
		if k >= 1 then
			for _, r in ipairs(rods) do
				r:Destroy()
			end
			return false
		end
		local dd = d * (1 - 0.6 * k)
		for _, r in ipairs(rods) do
			r.Size = Vector3.new(r.Size.X, dd, dd)
			r.Transparency = a0 + (1 - a0) * k
		end
		return true
	end)
end

-- A channel that STAYS (playtest fix 2026-12-10). A jagged chain re-strikes down a new path every ~60 ms for
-- `time` seconds, thinner each time. Every stroke gets its own soft, see-through blue-white glow along ITS jagged
-- corners (Shock.glowPath), so the glow zig-zags with the bolt; the white-hot core is only the thin fork meshes.
-- The last stroke's glow lingers as the afterglow. opts: width (fork width, 0.6), time (0.4), every (0.06),
-- sheath (glow rod studs, 1.2), afterglow (0.3), seg, jit, rim, flat, ends (function() -> (Vector3, Vector3)?).
function Shock.channel(a: Vector3, b: Vector3, opts: any?)
	local o = opts or {}
	local width = o.width or 0.6
	local time = o.time or 0.4
	local every = o.every or 0.06
	local sheath = (o.sheath or 1.2) * 0.55
	local after = o.afterglow or 0.3
	local rim = o.rim or ARC
	local function stroke(pa: Vector3, pb: Vector3, w: number, glowLife: number): { Vector3 }
		local len = (pb - pa).Magnitude
		-- at least 3 links, so even a short run zig-zags
		local seg = math.min(o.seg or 7, math.max(len / 3, 0.5))
		local pts = Shock.chain(pa, pb, w, every * 2.4, { seg = seg, jit = o.jit or 0.14, rim = rim, flat = o.flat })
		Shock.glowPath(pts, sheath, glowLife, rim, 0.8)
		return pts
	end
	local first = stroke(a, b, width, every * 3)
	local t0 = os.clock()
	local nextStrike = every
	animate(function(now: number)
		local t = now - t0
		if t >= time then
			return false
		end
		if t >= nextStrike then
			nextStrike = t + every * (0.8 + math.random() * 0.5)
			local ca, cb = a, b
			if o.ends then
				local na, nb = o.ends()
				if na and nb then
					ca, cb = na, nb
				end
			end
			-- the last stroke's glow stays on as the afterglow
			local last = nextStrike >= time
			stroke(ca, cb, width * (1 - 0.45 * t / time), if last then every * 2 + after else every * 3)
		end
		return true
	end)
	return first
end

-- ===== sparks, rings, splashes =====

-- The electric starburst of a strike (ArcBurst mesh): white core + blue-white rim copy, shown for `frames` frames
-- then cut (look rule 2). Turned at random each time. at: Vector3. Fallback: a few short forks.
function Shock.spark(at: Vector3, size: number, frames: number?, rim: Color3?)
	local turn = Mesh.randomTurn()
	local parts = {}
	for i, spec in ipairs({ { WHITE, 0, 1 }, { rim or ARC, 0.5, 1.35 } }) do
		local p = neon("ArcBurst", spec[1], spec[2])
		if p then
			p.Size = p.Size * (size / 1.7) * spec[3]
			p.CFrame = CFrame.new(at) * turn * (if i == 2 then CFrame.Angles(0, 0.4, 0) else CFrame.identity)
			table.insert(parts, p)
		end
	end
	if #parts == 0 then
		for _ = 1, 5 do
			Common.arc(at, at + randomUnit() * size * 0.5, WHITE, 0.06, 0.05, nil, 3)
		end
		return
	end
	local n = math.clamp(frames or 2, 1, 4)
	local count = 0
	animate(function()
		count += 1
		if count >= n then
			for _, p in ipairs(parts) do
				p:Destroy()
			end
			return false
		end
		return true
	end)
end

-- A flat electric shock ring on a surface: grows r0 -> r1 studs at full speed on frame one, gets THINNER and
-- fades. opts: color (default white core), rim (blue-white copy, false = none), dark (Color3: a dark band just
-- outside it, the reel's "dark outer edge"), alpha.
function Shock.ring(pos: Vector3, normal: Vector3, r0: number, r1: number, time: number, opts: any?)
	local o = opts or {}
	local cf = Mesh.up(pos, normal) * CFrame.Angles(0, math.random() * math.pi * 2, 0)
	local name = if Mesh.has("JaggedRing") then "JaggedRing" else "RingThin"
	local layers = {}
	local function layer(color: Color3, material: Enum.Material, a0: number, grow: number, thick: number)
		local p = Mesh.clone(name, { Material = material, Color = color, Transparency = a0, CFrame = cf })
		if p then
			table.insert(layers, { part = p, tpl = p.Size, a0 = a0, grow = grow, thick = thick })
		end
	end
	if o.dark then
		layer(o.dark, Enum.Material.SmoothPlastic, 0.35, 1.06, 1.6)
	end
	if o.rim ~= false then
		layer(o.rim or ARC, Enum.Material.Neon, 0.45, 1.02, 2.2)
	end
	layer(o.color or WHITE, Enum.Material.Neon, o.alpha or 0, 1, 1)
	local t0 = os.clock()
	local function apply(k: number)
		local g = 1 - (1 - k) ^ 3
		local r = r0 + (r1 - r0) * g
		local thin = math.max(1 - k, 0.05)
		for _, l in ipairs(layers) do
			local s = r * l.grow / (l.tpl.X / 2)
			-- the band itself gets thinner: shrink Y, and widen the radius a touch less than the band
			l.part.Size = Vector3.new(l.tpl.X * s, l.tpl.Y * l.thick * thin, l.tpl.Z * s)
			l.part.Transparency = l.a0 + (1 - l.a0) * math.max(0, (k - 0.3) / 0.7) ^ 1.4
		end
	end
	apply(0)
	animate(function(now: number)
		local k = (now - t0) / time
		if k >= 1 then
			for _, l in ipairs(layers) do
				l.part:Destroy()
			end
			return false
		end
		apply(k)
		return true
	end)
end

-- The ElectricSplash flipbook at `at` (a Vector3 or Attachment): branching arcs spraying out for ~0.1 s.
function Shock.splash(at: any, size: number, budget: any?, count: number?)
	Kit.flipBurst(at, "ElectricSplash", count or 2, {
		Color = Common.seq(WHITE, ARC),
		Size = Common.nseq({ { 0, size * 0.8 }, { 1, size * 1.2 } }),
		Lifetime = NumberRange.new(0.1, 0.14),
		Speed = NumberRange.new(0),
		Brightness = 2.5,
		ZOffset = 1,
	}, { budget = budget })
end

-- ===== leftovers =====

-- The burn lightning leaves on the ground: a Lichtenberg figure (ScorchStar) that glows white-hot for a few
-- frames, cools gold -> ember and goes out, over a dark scorch that stays a few seconds.
-- opts: cool (seconds of glow, default 0.9), life (scorch seconds, default 3.5), cracks (true: glowing cracks too).
function Shock.burn(pos: Vector3, normal: Vector3, size: number, el, opts: any?)
	local o = opts or {}
	local look = Ground.find(pos, normal, 3)
	if not look then
		return
	end
	local p, n = look.position, look.normal
	local cf = Mesh.up(p + n * 0.03, n) * CFrame.Angles(0, math.random() * math.pi * 2, 0)
	if Mesh.has("ScorchStar") then
		local s = size / 2.5
		Mesh.play("ScorchStar", { -- the burn that stays
			cf = cf,
			scale = Vector3.new(s, 1, s),
			color = SCORCH,
			material = Enum.Material.SmoothPlastic,
			alpha = { 0.1, 1 },
			time = o.life or 3.5,
			hold = 0.75,
		})
		Mesh.play("ScorchStar", { -- the same tree glowing, cooling to ember (reads on a dark floor)
			cf = cf + n * 0.02,
			scale = Vector3.new(s, 1.5, s),
			color = el.Secondary,
			colorTo = EMBER,
			alpha = { 0, 1 },
			time = o.cool or 0.9,
			hold = 0.2,
		})
	end
	Ground.scorch(p, n, size * 0.9, o.life or 3.5, 0.3)
	if o.cracks then
		Ground.crack(p, n, size * 0.9, { glow = el.Primary, glowCore = WHITE, glowTime = o.cool or 0.9 })
	end
end

-- ===== bodies =====

local TORSO = { "UpperTorso", "Torso", "HumanoidRootPart" }
local function torsoOf(m: Model): BasePart?
	for _, n in ipairs(TORSO) do
		local p = m:FindFirstChild(n)
		if p and p:IsA("BasePart") then
			return p
		end
	end
	return nil
end
Shock.torsoOf = torsoOf

-- A struck body: the storm-yellow overlay (look rule 8), a tiny star on the chest, current crawling over it for
-- a moment. opts: time (overlay seconds, default 0.4), arcs (how many, default 4), color (overlay colour).
function Shock.hit(victim: Model?, el, opts: any?)
	if not victim or not victim.Parent then
		return
	end
	local o = opts or {}
	Kit.hitOverlay(victim, o.color or el.Primary, o.time or 0.4)
	local torso = torsoOf(victim)
	if not torso then
		return
	end
	if o.star ~= false then
		Kit.starFlash(torso.Position, el.Primary, 3.5, 2, { pop = false, streak = false })
	end
	for k = 0, (o.arcs or 4) - 1 do
		task.delay(k * 0.045, function()
			if torso.Parent then
				local c = torso.Position
				local a, b = c + randomUnit() * 1.3, c + randomUnit() * 1.5
				Common.arc(a, b, WHITE, 0.05, 0.06, nil, 3)
				Common.arc(a, b, ARC, 0.12, 0.05, nil, 3)
			end
		end)
	end
end

-- Every body (not the caster) whose root is within `r` of `p`, with its distance.
function Shock.near(p: Vector3, r: number, except: Instance?): { { model: Model, d: number } }
	local out = {}
	for _, v in ipairs(Targets.all()) do
		local root = Targets.root(v)
		if v ~= except and root then
			local d = (root.Position - p).Magnitude
			if d <= r then
				table.insert(out, { model = v, d = d })
			end
		end
	end
	return out
end

-- One arc crawling up the casting forearm to the palm (R15 or R6), white inside blue-white.
function Shock.armArc(char: Model, side: string?)
	local s = side or "Right"
	local pts = {}
	for _, n in ipairs({ s .. "UpperArm", s .. "LowerArm", s .. "Hand", s .. " Arm" }) do
		local p = char:FindFirstChild(n)
		if p and p:IsA("BasePart") then
			table.insert(pts, p.Position)
		end
	end
	if #pts < 2 then
		return
	end
	local i = math.random(1, #pts - 1)
	local p0 = pts[i]:Lerp(pts[i + 1], math.random()) + randomUnit() * 0.25
	local p1 = pts[i + 1] + randomUnit() * 0.3
	Common.arc(p0, p1, WHITE, 0.045, 0.06, nil, 4)
	Common.arc(p0, p1, ARC, 0.11, 0.05, nil, 4)
end

-- ===== the charge in the palm =====

-- The spell is born in the open hand (no wand, W-042): a 2-frame spark, then a white-hot point wrapped in a
-- blue-white halo that swells, sparks sucked in from all round, arcs crawling up the forearm and snapping off the
-- fingers, a modest light (bodies must not wash out). Near the end a small gold glint warns of the release.
-- opts:
--   scale    size of the whole thing (default 1)
--   ball     true: a ball of plasma (PlasmaShell veins + a spinning ArcCage) grows in the palm (Ball Lightning)
--   other    "Left": arcs also jump between both palms (two-handed holds)
--   glint    false: no gold glint at the end
--   point    function(char) -> Vector3?: where the charge sits (default the spell's Source point)
-- Returns { stop(cancelled) } (the shape Charge.luau expects), or nil.
function Shock.palm(char: Model, spellId: string, windUp: number, opts: any?)
	local o = opts or {}
	local el = Common.element(spellId)
	local function where(): Vector3?
		if o.point then
			return o.point(char)
		end
		return Common.castPoint(char, spellId)
	end
	local p0 = where()
	if not p0 then
		return nil
	end
	local scale = o.scale or 1
	local mine = Kit.isMine(char)
	local lod = Kit.budget.lod(p0, mine)
	local t0 = os.clock()
	local done = false

	local holder, att = Common.anchor(CFrame.new(p0), windUp + 2)
	holder.Size = Vector3.one * 2.4 * scale -- the pull-in sparks start on this sphere's surface
	local emitters: { ParticleEmitter } = {}
	local core = Common.emitter(att, { -- the white-hot point
		Texture = Common.Tex.GlowSoft or Common.Tex.Glow,
		Color = ColorSequence.new(WHITE),
		LightEmission = 1,
		Brightness = 3,
		Size = NumberSequence.new(0.3 * scale),
		Transparency = Common.nseq({ { 0, 0.05 }, { 1, 0.5 } }),
		Lifetime = NumberRange.new(0.06, 0.09),
		Rate = 45,
		LockedToPart = true,
		ZOffset = 1.2,
	})
	local halo = Common.emitter(att, { -- blue-white halo round it
		Texture = Common.Tex.Glow,
		Color = ColorSequence.new(ARC),
		LightEmission = 1,
		Size = NumberSequence.new(0.8 * scale),
		Transparency = Common.nseq({ { 0, 0.55 }, { 1, 0.9 } }),
		Lifetime = NumberRange.new(0.08, 0.12),
		Rate = 26,
		LockedToPart = true,
		ZOffset = 1,
	})
	local pull = Common.emitter(holder, { -- streak sparks drawn into the palm
		Texture = Common.Tex.Square,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Squash = Common.nseq({ { 0, 3 }, { 1, 1.5 } }),
		Color = Common.seq(ARC, WHITE),
		LightEmission = 1,
		Size = Common.nseq({ { 0, 0.07 * scale }, { 1, 0.13 * scale } }),
		Transparency = Common.nseq({ { 0, 0.6 }, { 0.5, 0 }, { 1, 0 } }),
		Speed = NumberRange.new(-11 * scale, -8 * scale),
		Shape = Enum.ParticleEmitterShape.Sphere,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		Lifetime = NumberRange.new(0.12, 0.15),
		Rate = 0,
		LockedToPart = true,
	})
	pull.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
	table.insert(emitters, core)
	table.insert(emitters, halo)
	table.insert(emitters, pull)
	local wisp: ParticleEmitter? = nil
	if lod > 0.3 then -- the dark neighbour: a faint storm-dark haze round the hand
		wisp = Common.emitter(
			att,
			Kit.flip("SmokeRoll", {
				Color = ColorSequence.new(el.Dark),
				LightEmission = 0,
				LightInfluence = 0.4,
				Size = Common.nseq({ { 0, 0.5 * scale }, { 1, 1.4 * scale } }),
				Transparency = Common.nseq({ { 0, 1 }, { 0.3, 0.65 }, { 1, 1 } }),
				Speed = NumberRange.new(0.5, 1.5),
				Acceleration = Vector3.new(0, 2, 0),
				Lifetime = NumberRange.new(0.4, 0.6),
				Rate = 8,
				ZOffset = -0.5,
			})
		)
		table.insert(emitters, wisp :: ParticleEmitter)
	end
	local light: PointLight? = nil
	if lod > 0.3 then
		light = Common.light(holder, ARC, 4, 0.2)
	end

	-- the ball of plasma (Ball Lightning): two vein webs and a cage of current, growing in the palm
	local ballParts: { { part: MeshPart, tpl: Vector3, spin: Vector3, alpha: number } } = {}
	if o.ball then
		for _, spec in ipairs({
			{ "PlasmaShell", WHITE, 0.1, Vector3.new(2.3, 1.7, 0.9) },
			{ "PlasmaShell", ARC, 0.4, Vector3.new(-1.6, -1.2, 0.6) },
			{ "ArcCage", el.Primary, 0.25, Vector3.new(1.1, 2.6, 0.4) },
		}) do
			local p = neon(spec[1], spec[2], 1)
			if p then
				table.insert(ballParts, { part = p, tpl = p.Size, spin = spec[4], alpha = spec[3] })
			end
		end
	end

	-- the spawn: a tiny 2-frame spark in the palm
	Kit.starFlash(p0, ARC, 1.4 * scale, 2, { pop = false, streak = false })
	Shock.spark(p0, 0.9 * scale, 2)
	local root = char:FindFirstChild("HumanoidRootPart")
	Common.sound("ZapCharge", root or holder)

	local nextArc, nextSnap, nextBridge = 0, 0.03, 0.05
	local glinted = o.glint == false
	local conn
	conn = RunService.RenderStepped:Connect(function(dt)
		if not char.Parent then
			return
		end
		local t = os.clock() - t0
		local k = math.clamp(t / math.max(windUp, 0.05), 0, 1)
		local e = 1 - (1 - k) ^ 2
		local p = where()
		if not p then
			return
		end
		holder.CFrame = CFrame.new(p)
		local flick = 1 + (math.random() - 0.5) * 0.3
		core.Size = NumberSequence.new((0.3 + 0.55 * e) * scale * flick)
		halo.Size = NumberSequence.new((0.8 + 1.3 * e) * scale * flick)
		pull.Rate = (30 + 110 * k) * lod
		if light then
			light.Range = (4 + 3 * e) * math.min(scale, 1.4)
			light.Brightness = (0.2 + 0.7 * e) * flick -- at most about 1: never a floodlight on the body
		end
		-- the ball grows and churns
		for i, b in ipairs(ballParts) do
			local s = (0.25 + 0.75 * e) * scale * 0.55
			b.part.Size = b.tpl * s * (1 + (math.random() - 0.5) * 0.08)
			b.part.CFrame = CFrame.new(p) * CFrame.Angles(t * b.spin.X, t * b.spin.Y, t * b.spin.Z + i)
			b.part.Transparency = b.alpha + math.random() * 0.2
		end
		-- arcs crawling up the arm
		nextArc -= dt
		if nextArc <= 0 then
			nextArc = 0.06 - 0.025 * k
			Shock.armArc(char, "Right")
		end
		-- snapping off the fingers, longer as it fills
		nextSnap -= dt
		if nextSnap <= 0 then
			nextSnap = 0.07 - 0.035 * k
			local dir = randomUnit()
			local len = (0.5 + 1.3 * e + math.random() * 0.6) * scale
			Shock.fork(p, p + dir * len, (0.1 + 0.08 * e) * scale, WHITE, 0, 0.06)
			Shock.fork(p, p + dir * len * 0.9, (0.22 + 0.1 * e) * scale, ARC, 0.55, 0.05)
		end
		-- two-handed holds: current bridging the palms
		if o.other then
			nextBridge -= dt
			if nextBridge <= 0 then
				nextBridge = 0.06
				local other = char:FindFirstChild(o.other .. "Hand") or char:FindFirstChild(o.other .. " Arm")
				if other and other:IsA("BasePart") then
					local q = other.Position + randomUnit() * 0.15
					Common.arc(q, p, WHITE, 0.05, 0.06, nil, 4)
					Common.arc(q, p, ARC, 0.12, 0.05, nil, 4)
				end
			end
		end
		-- the "about to release" glint
		if not glinted and k >= 0.75 then
			glinted = true
			Kit.starFlash(att, el.Primary, 2.2 * scale, 3, { pop = false })
		end
	end)

	local handle = {}
	function handle.stop(cancelled: boolean)
		if done then
			return
		end
		done = true
		conn:Disconnect()
		local p = holder.Position
		for _, em in ipairs(emitters) do
			em.Enabled = false
			if em ~= wisp then
				em:Clear()
			end
		end
		if light then
			light.Enabled = false
		end
		for _, b in ipairs(ballParts) do
			b.part:Destroy()
		end
		Common.cleanup(holder, 1)
		if cancelled then
			-- the charge chokes out: a last crackle, sparks dropping, a puff of storm-dark smoke
			Shock.fork(p, p + randomUnit() * 1.2 * scale, 0.12, WHITE, 0, 0.06)
			Kit.sparks(p, 10, { color = ARC, speed = { 6, 14 }, gravity = 50, life = { 0.25, 0.45 }, lod = lod })
			Kit.flipBurst(p, "SmokeRoll", 3, {
				Color = ColorSequence.new(el.Dark),
				LightEmission = 0,
				LightInfluence = 0.5,
				Speed = NumberRange.new(1, 3),
				Acceleration = Vector3.new(0, 4, 0),
				Size = Common.nseq({ { 0, 0.6 }, { 1, 2 } }),
				Transparency = Common.nseq({ { 0, 0.35 }, { 1, 1 } }),
				Lifetime = NumberRange.new(0.5, 0.7),
			}, { lod = lod })
			Common.sound("CastFizzle", p)
		end
		-- released: nothing here; the spell's own release takes over on the same frame
	end
	return handle
end

-- ===== the Shock status =====

local PARTS = {
	"Head",
	"UpperTorso",
	"LowerTorso",
	"LeftUpperArm",
	"LeftLowerArm",
	"LeftHand",
	"RightUpperArm",
	"RightLowerArm",
	"RightHand",
	"LeftUpperLeg",
	"LeftLowerLeg",
	"LeftFoot",
	"RightUpperLeg",
	"RightLowerLeg",
	"RightFoot",
	"Torso",
	"Left Arm",
	"Right Arm",
	"Left Leg",
	"Right Leg",
}

-- shocked bodies now, so a new shock on the same body just extends the old one
local active: { [Model]: { untilT: number } } = setmetatable({}, { __mode = "k" }) :: any

local function bodyParts(victim: Model): { BasePart }
	local list = {}
	for _, name in ipairs(PARTS) do
		local p = victim:FindFirstChild(name)
		if p and p:IsA("BasePart") then
			table.insert(list, p)
		end
	end
	return list
end

-- a random point on the surface of a body part
local function onPart(p: BasePart): Vector3
	local s = p.Size * 0.5
	return p.CFrame
		* Vector3.new((math.random() * 2 - 1) * s.X, (math.random() * 2 - 1) * s.Y, (math.random() * 2 - 1) * s.Z)
end

function Shock.apply(victim: Model, time: number)
	local torso = torsoOf(victim)
	if not torso or time <= 0 then
		return
	end
	local el = Common.Config.Spells.Elements.Lightning
	local untilT = os.clock() + time
	local state = active[victim]
	if state then
		state.untilT = math.max(state.untilT, untilT)
		return
	end
	state = { untilT = untilT }
	active[victim] = state
	local parts = bodyParts(victim)
	if #parts == 0 then
		parts = { torso }
	end
	local lod = Kit.budget.lod(torso.Position, Kit.isMine(nil, victim))

	-- the first jolt: the body flashes storm-yellow, a 2-frame spark and an electric splash at the chest
	Kit.hitOverlay(victim, el.Primary, math.min(time, 0.45))
	local att = Instance.new("Attachment")
	att.Parent = torso
	Kit.starFlash(torso.Position, el.Primary, 4, 2, { pop = false })
	Shock.spark(torso.Position, 2.6, 2)
	Shock.splash(att, 4, nil, 1)

	-- a dim cold flicker (brighter washed the body out)
	local light = if lod > 0.3 then Common.light(torso, ARC, 6, 0.6) else nil

	-- sparks spitting off the joints
	local spit = Common.emitter(att, {
		Texture = Common.Tex.Square,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Squash = Common.nseq({ { 0, 2.8 }, { 1, 1.8 } }),
		Color = Common.seq(WHITE, ARC, el.Primary),
		LightEmission = 1,
		Size = Common.nseq({ { 0, 0.18 }, { 1, 0 } }),
		Speed = NumberRange.new(10, 22),
		SpreadAngle = Vector2.new(180, 180),
		Acceleration = Vector3.new(0, -35, 0),
		Drag = 4,
		Lifetime = NumberRange.new(0.12, 0.3),
		Shape = Enum.ParticleEmitterShape.Box,
		Rate = 0,
	})

	task.spawn(function()
		while os.clock() < state.untilT and victim.Parent and torso.Parent do
			-- arcs jumping limb to limb through the body (white core inside a blue-white glow)
			for _ = 1, if lod >= 1 then 3 else 2 do
				local a = parts[math.random(#parts)]
				local b = parts[math.random(#parts)]
				if a ~= b then
					local p0, p1 = onPart(a), onPart(b)
					local n = math.clamp(math.floor((p1 - p0).Magnitude / 0.6), 3, 7)
					Common.arc(p0, p1, WHITE, 0.05, 0.05, nil, n)
					Common.arc(p0, p1, ARC, 0.13, 0.04, nil, n)
				end
			end
			-- a stray arc leaping off the body into the air or down to the ground
			if math.random() < 0.55 then
				local from = onPart(parts[math.random(#parts)])
				local out = Vector3.new(math.random() - 0.5, math.random() - 0.7, math.random() - 0.5).Unit
				Shock.fork(from, from + out * (1.2 + math.random() * 1.6), 0.1, WHITE, 0, 0.06)
			end
			spit:Emit(math.random(2, 4))
			if light then
				-- harsh flicker: almost off, then a hard blink, mostly cold white, sometimes storm yellow
				light.Brightness = if math.random() < 0.7 then 0.4 + math.random() * 0.6 else 0.1
				light.Color = if math.random() < 0.3 then el.Primary else ARC
			end
			task.wait(0.035)
		end
		active[victim] = nil
		if light then
			Common.tween(light, 0.15, { Brightness = 0 })
		end
		-- the last crackle as the current lets go, then a thin dark wisp of smoke off the shoulders
		if torso.Parent then
			for _ = 1, 2 do
				local from = onPart(parts[math.random(#parts)])
				local up = Vector3.new(math.random() - 0.5, math.random(), math.random() - 0.5).Unit
				Common.arc(from, from + up * 1.2, ARC, 0.05, 0.08, nil, 3)
			end
			Kit.flipBurst(att, "SmokeRoll", 3, {
				Color = ColorSequence.new(Color3.fromRGB(60, 58, 66)),
				LightEmission = 0,
				LightInfluence = 0.5,
				Size = Common.nseq({ { 0, 0.6 }, { 1, 1.8 } }),
				Speed = NumberRange.new(0.5, 1.5),
				Acceleration = Vector3.new(0, 3, 0),
				SpreadAngle = Vector2.new(40, 40),
				EmissionDirection = Enum.NormalId.Top,
				Transparency = Common.nseq({ { 0, 0.6 }, { 1, 1 } }),
				Lifetime = NumberRange.new(0.8, 1.1),
			}, { lod = lod })
		end
		task.delay(1.4, function()
			att:Destroy()
			if light then
				light:Destroy()
			end
		end)
	end)
end

return Shock
