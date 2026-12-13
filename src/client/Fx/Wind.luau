-- The Wind element's shared look (Phase C, Docs/VfxReference/PHASE_C_BRIEF.md; look rules in VFX_OVERHAUL_PLAN.md
-- section 1). Wind is invisible, so it reads through how it bends and what it carries:
--   crescent  a pale grey-cyan wind crescent (mesh WindWisp: frayed inner edge) that sweeps round its own curve
--             and fades by getting THINNER; a dark dust copy behind it, optionally a white-hot core line
--   blades    layered razor crescents of compressed air (mesh WindBlades) flying forward, white core + pale rim
--   cone      a compressed-air shock cone (mesh PressureCone) snapping out and thinning
--   ring      a razor-thin ring (RingThin) racing out, getting flatter as it goes
--   vortex    curved Beam ribbons (white core in a pale rim) circling a centre: the frost reel's wind charge
--   leaves    real leaves (mesh Leaf) and grit swept along by the gust
--   streaks   the ground combed by the wind: thin pale lines lying on the floor, fading
--   dust      grey-beige ground dust (DustBurst flipbook, the dark neighbour), coloured by the floor
--   victims   who stands in an area (for the hit overlay; the server's messages don't list them)
-- Wind colours (Spells.Elements.Wind): Core white, Secondary white air, Primary pale storm teal, Dark grey dust.
-- Everything here is look only.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Common = require(script.Parent.Common)
local Ground = require(script.Parent.Ground)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Targets = require(ReplicatedStorage:WaitForChild("Shared").Modules.Targets)

local Wind = {}

local WHITE = Color3.new(1, 1, 1)
local PLAIN = Enum.Material.SmoothPlastic
Wind.EL = Common.Config.Spells.Elements.Wind
Wind.LEAF = { Color3.fromRGB(104, 112, 62), Color3.fromRGB(138, 116, 66), Color3.fromRGB(86, 96, 52) }
Wind.DUST = Color3.fromRGB(176, 168, 152) -- neutral grey-beige (the reels' dust)
-- the pale grey-cyan of a wind crescent (between white air and the storm teal, a touch of grey)
Wind.AIR = Color3.fromRGB(205, 228, 230)

-- ===== one per-frame loop for this element's animations (a job returns true to keep running) =====
local jobs: { (number, number) -> boolean } = {}
function Wind.animate(fn: (number, number) -> boolean)
	table.insert(jobs, fn)
end
RunService.RenderStepped:Connect(function(dt: number)
	local now = os.clock()
	for i = #jobs, 1, -1 do
		local ok, keep = pcall(jobs[i], now, dt)
		if not ok then
			warn("[Fx.Wind] " .. tostring(keep))
		end
		if not (ok and keep) then
			table.remove(jobs, i)
		end
	end
end)

local function easeOut(k: number): number
	return 1 - (1 - k) ^ 3
end

function Wind.randomUnit(): Vector3
	local v = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5)
	return if v.Magnitude > 1e-3 then v.Unit else Vector3.yAxis
end

-- the flat direction (no Y); falls back to Z
function Wind.flat(v: Vector3): Vector3
	local f = Vector3.new(v.X, 0, v.Z)
	return if f.Magnitude > 1e-3 then f.Unit else Vector3.zAxis
end

-- ===== Wind.crescent =====

-- cf: the crescent lies flat in cf's XZ plane, bulging toward cf.LookVector; cf.Y is its face normal.
-- opts:
--   el        element colours (default Wind)
--   size      studs across (default 7)
--   time      seconds (default 0.3);  hold: part of the life at full thickness (default 0.15)
--   sweep     radians it turns round its own curve (default 0.9, negative = other way)
--   drift     Vector3 studs/s it moves;  drag: 0..1 speed lost per second (default 0)
--   alpha     transparency of the pale body at its thickest (default 0.35)
--   color     body colour (default Wind.AIR);  core: true = a white Neon core line inside it (the peak)
--   dark      false = no dark dust copy behind it
--   budget    a Kit budget: skipped (returns nil) when the cast is far and lod is minimal and `minor` is set
--   minor     true: a detail layer, dropped at lod 0.25
function Wind.crescent(cf: CFrame, opts: any?): MeshPart?
	local o = opts or {}
	if o.minor and o.budget and o.budget.lod < 0.5 then
		return nil
	end
	local el = o.el or Wind.EL
	local name = if Mesh.has("WindWisp") then "WindWisp" else nil
	if not name then -- older place without the wind meshes: the kit's crescent
		Kit.slash(cf, {
			el = el,
			color = o.color or Wind.AIR,
			size = o.size or 7,
			time = o.time or 0.3,
			sweep = o.sweep or 0.9,
			drift = o.drift,
			darkCopy = o.dark ~= false,
		})
		return nil
	end
	local size = o.size or 7
	local life = o.time or 0.3
	local hold = o.hold or 0.15
	local sweep = o.sweep or 0.9
	local drift: Vector3 = o.drift or Vector3.zero
	local drag = o.drag or 0
	local a0 = o.alpha or 0.35
	local layers = {}
	local function layer(color: Color3, material: Enum.Material, scale: number, alpha: number, back: number)
		local p = Mesh.clone(name, { Material = material, Color = color, Transparency = alpha })
		if not p then
			return
		end
		local tpl = p.Size
		local s = size / math.max(tpl.X, 1e-3) * scale
		local full = Vector3.new(tpl.X * s, tpl.Y * s * 0.6, tpl.Z * s)
		p.Size = full
		table.insert(layers, { part = p, full = full, a0 = alpha, back = back, scale = scale })
	end
	if o.dark ~= false then
		layer(el.Dark, PLAIN, 1.06, math.max(a0 + 0.3, 0.6), 0.15)
	end
	layer(o.color or Wind.AIR, PLAIN, 1, a0, 0)
	if o.core then
		layer(WHITE, Enum.Material.Neon, 0.97, 0.15, -0.05)
	end
	if #layers == 0 then
		return nil
	end
	-- the arc centre: half the template depth behind the centre (WindWisp pivot), at this size
	local pivotBack = size * 0.25
	local cam = workspace.CurrentCamera
	local away = -cf.LookVector
	if cam and (cf.Position - cam.CFrame.Position).Magnitude > 1e-3 then
		away = (cf.Position - cam.CFrame.Position).Unit
	end
	local t0 = os.clock()
	local pos = Vector3.zero
	local vel = drift
	Wind.animate(function(now: number, dt: number)
		local t = now - t0
		if t >= life then
			for _, l in ipairs(layers) do
				l.part:Destroy()
			end
			return false
		end
		local k = t / life
		vel *= math.max(0, 1 - drag * dt)
		pos += vel * dt
		-- thinning: the band squashes toward a line (Z) and its sheet gets thinner (Y)
		local thin = if k <= hold then 1 else 1 - ((k - hold) / (1 - hold)) ^ 1.5
		thin = math.max(thin, 0.03)
		local fade = if k <= hold then 0 else ((k - hold) / (1 - hold)) ^ 2
		local pivot = cf * CFrame.new(0, 0, pivotBack)
		local frame = pivot * CFrame.Angles(0, sweep * easeOut(k), 0) * CFrame.new(0, 0, -pivotBack) + pos
		for _, l in ipairs(layers) do
			local f = l.full
			l.part.Size = Vector3.new(f.X, f.Y * (0.4 + 0.6 * thin), f.Z * thin)
			l.part.CFrame = frame + away * l.back
			l.part.Transparency = l.a0 + (1 - l.a0) * fade
		end
		return true
	end)
	return layers[#layers].part
end

-- A fan of crescents round an axis (the reels' "ring slashes" and standing wind wisps).
-- center: where they turn round; up: the axis; n crescents, radius r, each turned so it lies on the circle.
function Wind.crescentRing(center: Vector3, up: Vector3, n: number, r: number, opts: any?)
	local o = opts or {}
	local base = Mesh.up(center, up, math.random() * math.pi * 2)
	for i = 1, n do
		task.delay((i - 1) * (o.stagger or 0.03), function()
			local a = (i / n) * math.pi * 2 + (math.random() - 0.5) * 0.4
			local tilt = (o.tilt or 0) * (math.random() - 0.5)
			-- each crescent's own frame: Y = the axis (it lies flat round it), bulging outward
			local cf = base
				* CFrame.Angles(0, a, 0)
				* CFrame.Angles(tilt, 0, 0)
				* CFrame.new(0, (o.rise or 0) * i, -r * 0.5)
			local c = table.clone(o)
			c.sweep = (o.sweep or 1.1) * (if o.alternate and i % 2 == 0 then -1 else 1)
			c.size = (o.size or r * 1.4) * (0.85 + math.random() * 0.3)
			Wind.crescent(cf, c)
		end)
	end
end

-- ===== Wind.blades: layered crescents of compressed air flying forward =====

-- cf: lying flat, bulging toward cf.LookVector. opts: el, size (default 6), time (0.25), speed (studs/s along
-- cf.LookVector, default 0), drag (default 3), alpha (0.15).
function Wind.blades(cf: CFrame, opts: any?)
	local o = opts or {}
	local el = o.el or Wind.EL
	local name = if Mesh.has("WindBlades") then "WindBlades" elseif Mesh.has("SlashThinB") then "SlashThinB" else nil
	if not name then
		return
	end
	local size = o.size or 6
	local life = o.time or 0.25
	local layers = {}
	for i, spec in ipairs({
		{ el.Dark, PLAIN, 1.08, 0.6, 0.18 },
		{ Wind.AIR, Enum.Material.Neon, 1.03, 0.45, 0.06 },
		{ WHITE, Enum.Material.Neon, 1, o.alpha or 0.15, 0 },
	}) do
		local p = Mesh.clone(name, { Material = spec[2], Color = spec[1], Transparency = spec[4] })
		if p then
			local tpl = p.Size
			local s = size / math.max(tpl.X, 1e-3) * spec[3]
			local full = Vector3.new(tpl.X * s, tpl.Y * s * 0.5, tpl.Z * s)
			p.Size = full
			layers[i] = { part = p, full = full, a0 = spec[4], back = spec[5] }
		end
	end
	local t0 = os.clock()
	local dist = 0
	local speed = o.speed or 0
	local drag = o.drag or 3
	Wind.animate(function(now: number, dt: number)
		local t = now - t0
		if t >= life then
			for _, l in pairs(layers) do
				l.part:Destroy()
			end
			return false
		end
		local k = t / life
		speed *= math.max(0, 1 - drag * dt)
		dist += speed * dt
		local thin = if k <= 0.15 then 1 else math.max(1 - ((k - 0.15) / 0.85) ^ 1.4, 0.03)
		local grow = 1 + 0.35 * easeOut(k)
		local frame = cf * CFrame.new(0, 0, -dist)
		for _, l in pairs(layers) do
			local f = l.full
			l.part.Size = Vector3.new(f.X * grow, f.Y, f.Z * thin * grow)
			l.part.CFrame = frame * CFrame.new(0, 0, l.back)
			l.part.Transparency = l.a0 + (1 - l.a0) * math.max(0, (k - 0.3) / 0.7) ^ 2
		end
		return true
	end)
end

-- ===== Wind.cone: a compressed-air shock cone =====

-- pos, dir: the cone's tip points along dir. opts: size (studs across at the end, default 4), length (default
-- size * 0.8), time (0.2), alpha (0.4), speed (studs/s along dir), white (true: a white Neon inner copy).
function Wind.cone(pos: Vector3, dir: Vector3, opts: any?)
	local o = opts or {}
	if not Mesh.has("PressureCone") then
		Mesh.play("ShockFront", {
			cf = Mesh.up(pos, dir),
			scale = Vector3.new(0.6, 2, 0.6),
			grow = Vector3.new((o.size or 4) / 1.2, 0.5, (o.size or 4) / 1.2),
			time = o.time or 0.2,
			hold = 0,
			color = Wind.AIR,
			material = PLAIN,
			alpha = { o.alpha or 0.4, 1 },
		})
		return
	end
	local size = o.size or 4
	local len = o.length or size * 0.8
	local life = o.time or 0.2
	local parts = {}
	for i, spec in ipairs({ { Wind.AIR, PLAIN, o.alpha or 0.4, 1 }, { WHITE, Enum.Material.Neon, 0.55, 0.8 } }) do
		if i == 2 and not o.white then
			break
		end
		local p = Mesh.clone("PressureCone", { Material = spec[2], Color = spec[1], Transparency = spec[3] })
		if p then
			parts[i] = { part = p, tpl = p.Size, a0 = spec[3], s = spec[4] }
		end
	end
	local t0 = os.clock()
	local d = 0
	Wind.animate(function(now: number, dt: number)
		local t = now - t0
		if t >= life then
			for _, c in pairs(parts) do
				c.part:Destroy()
			end
			return false
		end
		local k = t / life
		d += (o.speed or 0) * dt * (1 - k)
		local g = 0.45 + 0.55 * easeOut(k)
		local thin = math.max(1 - k * k, 0.05)
		for _, c in pairs(parts) do
			local w = size * c.s * g
			c.part.Size = Vector3.new(w, len * c.s * (0.6 + 0.4 * g) * thin, w)
			c.part.CFrame = Mesh.up(pos + dir * (d + len * 0.4 * g), dir, t * 6)
			c.part.Transparency = c.a0 + (1 - c.a0) * k ^ 1.5
		end
		return true
	end)
end

-- ===== Wind.ring: a razor-thin ring racing out =====

-- cf: the ring lies flat in cf's XZ plane. r0 -> r1 studs (radius) over time, alpha a0, colour, material.
function Wind.ring(
	cf: CFrame,
	r0: number,
	r1: number,
	time: number,
	color: Color3?,
	a0: number?,
	material: Enum.Material?,
	thick: number?
)
	local name = if Mesh.has("RingThin") then "RingThin" else "ThinRing"
	local p = Mesh.clone(
		name,
		{ Material = material or Enum.Material.Neon, Color = color or Wind.AIR, Transparency = a0 or 0.2, CFrame = cf }
	)
	if not p then
		return
	end
	local tpl = p.Size
	local h = tpl.Y * (thick or 1)
	local alpha = a0 or 0.2
	local t0 = os.clock()
	p.Size = Vector3.new(tpl.X * r0, h, tpl.Z * r0)
	Wind.animate(function(now: number)
		local k = (now - t0) / time
		if k >= 1 or not p.Parent then
			p:Destroy()
			return false
		end
		local r = r0 + (r1 - r0) * easeOut(k)
		p.Size = Vector3.new(tpl.X * r, h * math.max(1 - k, 0.05), tpl.Z * r)
		p.Transparency = alpha + (1 - alpha) * math.max(0, (k - 0.25) / 0.75) ^ 1.5
		return true
	end)
end

-- ===== Wind.vortex: wind ribbons circling a centre (charges) =====

type Ribbon = {
	a0: Attachment,
	a1: Attachment,
	beams: { Beam },
	phase: number,
	tilt: CFrame,
	height: number,
	span: number,
	start: number,
}

-- opts: n ribbons (default 5), color (rim, default Wind.AIR), life (safety, seconds).
-- Returns a handle: handle.update(center: Vector3, radius: number, speed: number, height: number, fade: number),
-- handle.stop().
function Wind.vortex(opts: any?)
	local o = opts or {}
	local hub = Common.anchor(CFrame.new(), o.life or 4)
	local ribbons: { Ribbon } = {}
	local n = o.n or 5
	for i = 1, n do
		local a0 = Instance.new("Attachment")
		local a1 = Instance.new("Attachment")
		a0.Parent = hub
		a1.Parent = hub
		local beams = {}
		for j, spec in ipairs({ { o.color or Wind.AIR, 0.5, 0.35 }, { WHITE, 0.12, 0.05 } }) do
			local b = Instance.new("Beam")
			b.Attachment0, b.Attachment1 = a0, a1
			b.Color = ColorSequence.new(spec[1])
			b.LightEmission = if j == 2 then 1 else 0.4
			b.LightInfluence = if j == 2 then 0 else 0.4
			b.Brightness = if j == 2 then 2 else 1
			b.FaceCamera = true
			b.Segments = 16
			b.Width0 = spec[2] * 0.1
			b.Width1 = spec[2]
			b.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1),
				NumberSequenceKeypoint.new(0.45, 0.45 + spec[3]),
				NumberSequenceKeypoint.new(0.9, spec[3]),
				NumberSequenceKeypoint.new(1, 0.7),
			})
			b.ZOffset = j
			b.Parent = hub
			table.insert(beams, b)
		end
		ribbons[i] = {
			a0 = a0,
			a1 = a1,
			beams = beams,
			phase = (i - 1) * math.pi * 2 / n + (math.random() - 0.5) * 0.6,
			tilt = CFrame.Angles(math.rad(math.random(-18, 18)), 0, math.rad(math.random(-18, 18))),
			height = (i / n - 0.5),
			span = math.rad(120 + math.random() * 70),
			start = (i - 1) * 0.04,
		}
	end
	local t0 = os.clock()
	local handle = {}
	function handle.update(center: Vector3, radius: number, speed: number, height: number, fade: number)
		local t = os.clock() - t0
		hub.CFrame = CFrame.new(center)
		for _, r in ipairs(ribbons) do
			local on = t >= r.start
			local a = t * speed + r.phase
			local b = a + r.span
			local function at(angle: number): CFrame
				local pos = Vector3.new(math.cos(angle) * radius, r.height * height, math.sin(angle) * radius)
				local tangent = Vector3.new(-math.sin(angle), 0, math.cos(angle))
				return r.tilt * CFrame.fromMatrix(pos, tangent, Vector3.yAxis)
			end
			r.a0.CFrame = at(a)
			r.a1.CFrame = at(b)
			local curve = 4 / 3 * math.tan(r.span / 4) * radius
			for j, beam in ipairs(r.beams) do
				beam.Enabled = on
				beam.CurveSize0 = curve
				beam.CurveSize1 = curve
				beam.Width1 = (if j == 1 then 0.5 else 0.12) * (1 - fade)
				beam.Width0 = beam.Width1 * 0.1
			end
		end
	end
	function handle.stop()
		hub:Destroy()
	end
	return handle
end

-- ===== Wind.leaves: real leaves (and grit) swept along =====

-- n leaves from pos, blown along dir (any length = speed). opts: spread (0..1 sideways scatter, default 0.6),
-- up (studs/s upward), time (default 0.9), budget.
function Wind.leaves(pos: Vector3, vel: Vector3, n: number, opts: any?)
	local o = opts or {}
	local count = if o.budget then math.max(1, math.floor(n * o.budget.lod + 0.5)) else n
	if not Mesh.has("Leaf") then
		return
	end
	local speed = vel.Magnitude
	for _ = 1, count do
		local v = vel + Wind.randomUnit() * speed * (o.spread or 0.6) + Vector3.new(0, o.up or 4, 0)
		Mesh.play("Leaf", {
			cf = CFrame.new(pos + Wind.randomUnit() * (o.scatter or 1.2)) * Mesh.randomTurn(),
			scale = 0.8 + math.random() * 0.7,
			vel = v,
			drag = o.drag or 1.6,
			gravity = o.gravity or 6,
			spin = Wind.randomUnit() * (10 + math.random() * 10),
			time = (o.time or 0.9) * (0.75 + math.random() * 0.5),
			hold = 0.7,
			color = Wind.LEAF[math.random(1, #Wind.LEAF)],
			material = PLAIN,
			alpha = { 0, 1 },
		})
	end
end

-- ===== Wind.streaks: the ground combed by the wind =====

-- n thin pale lines lying on the floor along dir, starting round pos, each `len` studs. opts: width (0.12),
-- life (1.2), spread (studs sideways, default 3), budget.
function Wind.streaks(pos: Vector3, dir: Vector3, n: number, len: number, opts: any?)
	local o = opts or {}
	local look = Ground.find(pos + Vector3.new(0, 1.5, 0), Vector3.yAxis, 8)
	if not look then
		return
	end
	local count = if o.budget then math.max(1, math.floor(n * o.budget.lod + 0.5)) else n
	local d = Wind.flat(dir)
	local side = d:Cross(Vector3.yAxis)
	local light = look.color:Lerp(Wind.AIR, 0.45) -- the combed grass / blown floor shows paler
	local life = o.life or 1.2
	for _ = 1, count do
		local off = side * (math.random() - 0.5) * 2 * (o.spread or 3) + d * (math.random() - 0.3) * len * 0.5
		local l = len * (0.5 + math.random() * 0.6)
		local g = Ground.find(look.position + off + Vector3.new(0, 1.5, 0), Vector3.yAxis, 4)
		local base = if g then g.position else look.position + off
		local up = if g then g.normal else look.normal
		local w = (o.width or 0.12) * (0.6 + math.random() * 0.8)
		local p = Common.part({
			Size = Vector3.new(w, 0.02, 0.1),
			CFrame = CFrame.lookAt(base + up * 0.03, base + up * 0.03 + d),
			Color = if math.random() < 0.3 then look.color:Lerp(Wind.EL.Dark, 0.4) else light,
			Material = PLAIN,
			Transparency = 0.35,
		})
		local t0 = os.clock()
		local grow = 0.12 + math.random() * 0.08
		local start = p.CFrame
		Wind.animate(function(now: number)
			local t = now - t0
			if t >= life or not p.Parent then
				p:Destroy()
				return false
			end
			local k = math.min(t / grow, 1) -- the line draws itself along the gust
			local cur = 0.1 + (l - 0.1) * easeOut(k)
			p.Size = Vector3.new(w * math.max(1 - math.max(t - life * 0.4, 0) / (life * 0.6), 0.05), 0.02, cur)
			p.CFrame = start * CFrame.new(0, 0, -cur / 2)
			p.Transparency = 0.35 + 0.65 * math.max(0, (t - life * 0.5) / (life * 0.5)) ^ 2
			return true
		end)
	end
end

-- ===== Wind.dust: grey-beige ground dust (the dark neighbour of every wind effect) =====

-- at: Vector3 or Attachment (an Attachment's Front is the throw direction). opts: budget; props override.
function Wind.dustColor(pos: Vector3): Color3
	local g = Ground.find(pos + Vector3.new(0, 1.5, 0), Vector3.yAxis, 8)
	return if g then g.color:Lerp(Wind.DUST, 0.55) else Wind.DUST
end

function Wind.dust(at: any, count: number, color: Color3, props: any?, opts: any?)
	local p = {
		Color = ColorSequence.new(color, color:Lerp(Wind.EL.Dark, 0.35)),
		LightInfluence = 0, -- self-lit: lit dust vanishes on dark floors (ThunderSlam, checked in Studio)
		LightEmission = 0,
		Size = Common.nseq({ { 0, 2 }, { 1, 6 } }),
		Transparency = Common.nseq({ { 0, 1 }, { 0.12, 0.45 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.8, 1.3),
		Drag = 3,
	}
	for k, v in pairs(props or {}) do
		p[k] = v
	end
	return Kit.flipBurst(at, "DustBurst", count, p, opts)
end

-- grit: small hard dark specks (Specs) thrown with the dust
function Wind.grit(att: Attachment | BasePart, count: number, color: Color3, props: any?)
	local p = {
		Texture = Common.Tex.Specs,
		Color = ColorSequence.new(color:Lerp(Wind.EL.Dark, 0.5)),
		LightEmission = 0,
		LightInfluence = 0.6,
		Size = Common.nseq({ { 0, 0.18 }, { 1, 0.1 } }),
		Speed = NumberRange.new(14, 28),
		Drag = 2,
		Acceleration = Vector3.new(0, -35, 0),
		Lifetime = NumberRange.new(0.5, 0.9),
		EmissionDirection = Enum.NormalId.Front,
		SpreadAngle = Vector2.new(60, 60),
	}
	for k, v in pairs(props or {}) do
		p[k] = v
	end
	return Common.burst(att, count, p)
end

-- ===== Wind.peak: the white flash at the peak of a gust (small: wind is not fire) =====

function Wind.peak(at: any, size: number, frames: number?, budget: any?)
	Kit.starFlash(at, Wind.EL.Primary, size, frames or 2, { pop = false })
	if budget then
		Kit.floorLight(
			if typeof(at) == "Vector3" then at else (at :: Attachment).WorldPosition,
			Wind.EL.Light,
			math.min(size * 2.5, 14),
			1.1,
			0.3,
			{ budget = budget }
		)
	end
end

-- ===== Wind.victims / Wind.overlay =====

-- bodies (not the caster) whose root is within `radius` of `center` (flat distance when flat = true)
function Wind.victims(center: Vector3, radius: number, caster: Instance?, flat: boolean?): { Model }
	local out = {}
	for _, v in ipairs(Targets.all()) do
		local r = v ~= caster and Targets.root(v)
		if r then
			local d = r.Position - center
			if flat then
				d = Vector3.new(d.X, 0, d.Z)
			end
			if d.Magnitude <= radius then
				table.insert(out, v)
			end
		end
	end
	return out
end

-- the body nearest a point (within reach), for messages that give a hit point but no body
function Wind.bodyAt(point: Vector3, reach: number?, caster: Instance?): Model?
	local best, bestD = nil, reach or 4
	for _, v in ipairs(Targets.all()) do
		local r = v ~= caster and Targets.root(v)
		if r then
			local d = (r.Position - point).Magnitude
			if d < bestD then
				best, bestD = v, d
			end
		end
	end
	return best
end

-- the wind hit on a body: overlay in the storm teal, a small crescent wrapping round it, dust off it
function Wind.hitBody(victim: Model?, dir: Vector3?, budget: any?)
	if not victim then
		return
	end
	local r = Targets.root(victim)
	Kit.hitOverlay(victim, Wind.EL.Primary, 0.4)
	if not r then
		return
	end
	local d = Wind.flat(dir or r.CFrame.LookVector)
	local p = r.Position
	-- two crescents wrapping round the body as the air hits it, sweeping past
	for i = 0, 1 do
		local cf =
			CFrame.lookAt(p + Vector3.new(0, 0.6 - i * 1.2, 0) - d * 0.8, p + Vector3.new(0, 0.6 - i * 1.2, 0) + d)
		Wind.crescent(cf * CFrame.Angles(0, 0, (math.random() - 0.5) * 0.6), {
			size = 4.5,
			time = 0.22,
			sweep = if i == 0 then 1.2 else -1.2,
			drift = d * 18,
			core = i == 0,
			budget = budget,
		})
	end
	Kit.sparks(p, 10, {
		color = Wind.AIR,
		dir = d,
		spread = 45,
		speed = { 30, 55 },
		life = { 0.08, 0.18 },
		size = 0.14,
		budget = budget,
	})
end

return Wind
