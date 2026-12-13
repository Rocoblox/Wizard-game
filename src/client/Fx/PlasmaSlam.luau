-- Plasma Slam look (Epic wave 1, Fire + Lightning + Slam: "ground pound around you, made of Plasma"; Burn, Shock).
-- Server: Forms/Slam.luau (SlamCharge / SlamImpact) with option AfterBurst (Forms/AfterBurst.luau: SpellStep "dark"
-- then "burst"). Brief: Docs/VfxReference/EPIC_WAVES_BRIEF.md. Plasma's palette and pieces (Fx/PlasmaKit.luau), its
-- own shape: Plasma Bolt is a thrown lance; Plasma Slam is a fist-driven burst of plasma spreading over the ground,
-- that sucks back into the crater and pops a second time.
--
-- In plain words, phase by phase:
--   charge   (pose "PlasmaSlam": a hop with both fists raised high, then driven down) a plasma ball grows on each
--            raised fist with arcs snapping between them and crawling down the arms; on the ground a faint amber
--            ring marks the slam's reach while arcs crawl over the floor round the feet and small star scorches
--            flicker under them; a warm floor light grows.
--   impact   the fists hit: a small white star at the feet (nothing huge at the caster), a short world dim
--            (0.12 s), a flat electric ring and an amber fire front racing out to the edge, lightning forks
--            tearing outward over the ground, glowing cracks, thrown rocks and dust, a star-shaped scorch. A small
--            knot of plasma is left hanging over the crater, crackling.
--   dark     (the new behaviour, AfterBurst.Delay s) the plasma sucks back: arcs crawl inward from the ring to the
--            knot, sparks are drawn in, the knot swells white-hot and the floor light grows.
--   burst    the knot pops a second time: a plasma blast (radius AfterBurst.Radius) with its own forks, ring,
--            droplets and smoke; it leaves embers and a cooling scorch.
--   hit      a struck body: arcs crawl over it with a lick of flame; it flashes amber (once a second).
--
-- Interface: PlasmaSlam.charge(data, windUp?) (Fx/Slam.luau Own AND Fx/Charge.luau OWN: the second call returns the
-- same handle), impact(data) (Fx/Slam.luau Own), dark(data) / burst(data) (SpellStep), hit(point, el, data) (BodyHit).

local Common = require(script.Parent.Common)
local Earth = require(script.Parent.Earth)
local Ground = require(script.Parent.Ground)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local FR = require(script.Parent.FireReactions)
local Shock = require(script.Parent.Shock)
local PK = require(script.Parent.PlasmaKit)

local PlasmaSlam = {}

local randomUnit = PK.randomUnit
local active: { [Instance]: any } = setmetatable({}, { __mode = "k" }) :: any
local knots: { [Instance]: any } = setmetatable({}, { __mode = "k" }) :: any -- the knot left in the crater

local function fistPoint(char: Model, side: string): Vector3?
	local hand = char:FindFirstChild(side .. "Hand") :: BasePart?
	if hand then
		return hand.Position + hand.CFrame.UpVector * -0.4
	end
	return nil
end

-- ===== charge =====

function PlasmaSlam.charge(data, windUp: number?)
	local char: Model = data.caster
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return nil
	end
	local el, spell = Common.element(data.spell)
	local wu: number = windUp or data.windUp or spell.WindUp or 0.55
	local old = active[char]
	if old and os.clock() - old.t0 < 0.25 then
		return old
	end
	if old then
		old.stop(false)
	end
	local radius: number = spell.Radius or 16
	-- a plasma ball on each fist, arcs between them
	local right = PK.palmCharge(data, wu, {
		point = function()
			return fistPoint(char, "Right")
		end,
		r1 = 0.45,
		hands = { "RightHand", "LeftHand" },
		arms = { "Right", "Left" },
		light = false,
		onStep = function(k, p)
			if math.random() < 0.25 + k * 0.3 then
				local l = fistPoint(char, "Left")
				if l then
					PK.crackle(p, l, el, 0.05, 0.05)
				end
			end
		end,
	})
	local left = PK.palmCharge(data, wu, {
		point = function()
			return fistPoint(char, "Left")
		end,
		r1 = 0.45,
		hands = { "LeftHand" },
		arms = {},
		light = false,
		sound = "SlamCharge",
	})
	-- the ground: a faint amber ring at the reach, arcs crawling round the feet, small scorches flickering
	local g = Ground.find(root.Position, Vector3.yAxis, 8)
	local ring = g
		and Mesh.clone("RingThin", { Material = Enum.Material.Neon, Color = el.Primary, Transparency = 0.65 })
	if ring and g then
		local s = ring.Size
		ring.Size = Vector3.new(s.X * radius, s.Y * 2, s.Z * radius)
		ring.CFrame = Mesh.up(g.position + g.normal * 0.08, g.normal)
		Common.cleanup(ring, wu + 1)
	end
	local light = if g then Kit.floorLight(g.position, el.Light, 14, 1.8, 0.4, { grow = wu }) else nil
	local t0 = os.clock()
	local done = false
	local nextGround = 0
	Kit.every(function()
		if done or not root.Parent then
			return false
		end
		local k = math.clamp((os.clock() - t0) / wu, 0, 1)
		if ring then
			ring.Transparency = 0.65 - 0.15 * k + 0.08 * math.sin((os.clock() - t0) * 16)
		end
		if g and os.clock() >= nextGround then
			nextGround = os.clock() + 0.09 - 0.04 * k
			PK.groundArcs(g.position, 3 + k * 2, el, 1, { width = 0.22 })
			if math.random() < 0.4 then
				Shock.burn(g.position + randomUnit() * Vector3.new(2.5, 0, 2.5), g.normal, 1.2, el, {
					cool = 0.3,
					life = 1.2,
				})
			end
		end
		return true
	end)
	local handle = { t0 = t0 }
	function handle.stop(cancelled: boolean)
		if done then
			return
		end
		done = true
		if active[char] == handle then
			active[char] = nil
		end
		if right then
			right.stop(cancelled)
		end
		if left then
			left.stop(cancelled)
		end
		if ring then
			Kit.fade(ring, if cancelled then 0.3 else 0.08, { thin = "XZ" })
		end
		if cancelled then
			Kit.popLight(light, true)
		end
	end
	active[char] = handle
	return handle
end

-- ===== impact: the plasma spreads over the ground =====

function PlasmaSlam.impact(data)
	local el, spell = Common.element(data.spell)
	local center: Vector3 = data.point
	local n: Vector3 = data.normal or Vector3.yAxis
	local r: number = data.radius or spell.Radius
	local budget = Kit.budget.new(center, Kit.isMine(data.caster))
	local lod = budget.lod
	local old = data.caster and active[data.caster]
	if old then
		old.stop(false)
	end
	local look = Ground.find(center + n, n, 4)
		or { position = center, normal = n, color = Earth.ROCK, material = Enum.Material.Slate }

	-- frame one: a small star at the feet, a short dim, a flat electric ring and a fire front racing out
	Kit.starFlash(center + n * 0.8, el.Core, 5, 2)
	Shock.spark(center + n * 0.6, 2.2, 2, el.Secondary)
	Kit.stage({ from = center, worldOnly = true, world = 0.2, hold = 0.12, tint = el.Light })
	Kit.floorLight(center, el.Light, r * 1.1, 2.2, 0.6, { budget = budget })
	Common.sound("SlamImpact", center)
	Common.sound("BoltImpact", center)
	Common.shake(0.6, 0.3, center, 50)
	Shock.ring(center + n * 0.12, n, 1.5, r, 0.3, { rim = el.Secondary })
	Mesh.play("RingThin", {
		cf = Mesh.up(center + n * 0.15, n),
		scale = Vector3.new(1.5, 4, 1.5),
		grow = Vector3.new(r * 0.75, 0.15, r * 0.75),
		time = 0.28,
		hold = 0.15,
		color = el.Primary,
		alpha = { 0, 1 },
	})
	-- the amber fire front: fire bursts thrown outward low over the floor all round
	local fronts = if lod >= 1 then 10 elseif lod >= 0.5 then 6 else 4
	local jobs = {}
	for i = 1, fronts do
		local a = (i / fronts) * math.pi * 2
		local out = Vector3.new(math.cos(a), 0.08, math.sin(a))
		local at = center + n * 0.8 + out * 1.5
		jobs[i] = { at = CFrame.lookAt(at, at + out), n = 1 }
	end
	Kit.emitMany(
		FR.burst({
			Color = Common.seq(el.Secondary, el.Primary),
			EmissionDirection = Enum.NormalId.Front,
			SpreadAngle = Vector2.new(12, 6),
			Speed = NumberRange.new(r * 2.6, r * 3.2),
			Drag = 3,
			Size = Common.nseq({ { 0, 2.5 }, { 0.5, 4.5 }, { 1, 5.5 } }),
			Transparency = Common.nseq({ { 0, 0.05 }, { 0.6, 0.3 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.38, 0.48),
			LightEmission = 0.5,
			Rate = 0,
		}),
		jobs,
		{ lanes = 4, budget = budget }
	)
	-- lightning forks tearing outward over the ground, in two waves
	for wave = 0, 1 do
		task.delay(wave * 0.06, function()
			local arms = if lod >= 0.5 then 7 else 4
			for i = 1, arms do
				local a = (i / arms + wave * 0.07) * math.pi * 2 + math.random() * 0.4
				local out = Vector3.new(math.cos(a), 0, math.sin(a))
				local from = center + n * 0.25 + out * (1 + wave * r * 0.4)
				PK.fork(from, out, r * (0.45 + math.random() * 0.2), el, 0.2)
			end
		end)
	end
	Earth.cracksOut(center, r * 0.7, if lod >= 0.5 then 7 else 4, el, 0.25, { budget = budget })
	Earth.debris(
		center,
		n,
		6,
		{ look = look, size = { 0.4, 0.9 }, speed = { 10, 20 }, up = { 22, 36 }, budget = budget }
	)
	Earth.dustRoll(center, n, r * 0.9, { budget = budget, jets = 6 })
	Kit.sparks(center + n * 0.8, 30, {
		el = el,
		dir = n,
		spread = 80,
		speed = { 40, 80 },
		life = { 0.2, 0.4 },
		gravity = 60,
		budget = budget,
	})
	Kit.groundMark("gouge", center, n, 6, { el = el, budget = budget, coolTime = 2.4 })
	Shock.burn(center, n, 7, el, { cool = 1, life = 4, cracks = true })
	-- the knot of plasma left over the crater (the after-burst's heart)
	if data.caster then
		local k = knots[data.caster]
		if k then
			k.g:off()
		end
		local g = PK.globe(center + n * 2.2, 0.35, el, { flame = 30 })
		local entry = { g = g, center = center, n = n, t0 = os.clock() }
		knots[data.caster] = entry
		Kit.every(function()
			if not g.heart.Parent or g.heart.Transparency >= 1 then
				return false
			end
			if entry.swell then
				return true -- dark() drives it now
			end
			g:place(center + n * (2.2 + math.sin((os.clock() - entry.t0) * 9) * 0.1), 0.35)
			if math.random() < 0.3 then
				PK.crackle(g.heart.Position, center + randomUnit() * Vector3.new(3, 0, 3), el, 0.05, 0.06)
			end
			return true
		end)
		task.delay(2.5, function() -- safety: the server's steps never came
			if knots[data.caster] == entry then
				knots[data.caster] = nil
				g:off()
			end
		end)
	end
end

-- ===== the new behaviour: the plasma sucks back in... =====

function PlasmaSlam.dark(data)
	local el = Common.element(data.spell)
	local point: Vector3 = data.point
	local n: Vector3 = data.normal or Vector3.yAxis
	local radius: number = data.radius or 9
	local delay: number = data.delay or 0.45
	local budget = Kit.budget.new(point, Kit.isMine(data.caster))
	local entry = data.caster and knots[data.caster]
	if not entry then
		local g = PK.globe(point + n * 2.2, 0.35, el, { flame = 30 })
		entry = { g = g, center = point, n = n, t0 = os.clock() }
		if data.caster then
			knots[data.caster] = entry
		end
	end
	entry.swell = true
	local g = entry.g
	local at = point + n * 2.2
	local light = Kit.floorLight(point, el.Light, radius * 1.4, 2.4, delay + 0.1, { grow = delay, budget = budget })
	Common.sound("ZapCharge", at)
	local t0 = os.clock()
	local nextArc = 0
	Kit.every(function()
		local t = os.clock() - t0
		if t > delay or not g.heart.Parent then
			return false
		end
		local k = t / delay
		g:place(at, 0.35 + 0.65 * k * k)
		if os.clock() >= nextArc then -- arcs crawling inward from the edge to the knot
			nextArc = os.clock() + 0.05
			local a = math.random() * math.pi * 2
			local edge = point + Vector3.new(math.cos(a), 0, math.sin(a)) * radius * (1 - 0.6 * k) + n * 0.3
			PK.arc(edge, at, el, 0.25 + 0.15 * k, 0.08)
		end
		return true
	end)
	-- sparks drawn in from the ring
	local jobs = {}
	for i = 1, (if budget.lod >= 0.5 then 12 else 6) do
		local a = (i / 12) * math.pi * 2
		local p = point + Vector3.new(math.cos(a), 0.4, math.sin(a)) * radius
		jobs[i] = { at = CFrame.lookAt(p, at), n = 3 }
	end
	Kit.emitMany({
		Texture = Common.Tex.Square,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Squash = Common.nseq({ { 0, 2.6 }, { 1, 2 } }),
		Rate = 0,
		Color = Common.seq(el.Core, el.Secondary),
		LightEmission = 1,
		Brightness = 2,
		Size = Common.nseq({ { 0, 0.16 }, { 1, 0.05 } }),
		Speed = NumberRange.new(radius / delay * 0.9, radius / delay * 1.1),
		EmissionDirection = Enum.NormalId.Front,
		SpreadAngle = Vector2.new(5, 5),
		Lifetime = NumberRange.new(delay * 0.95),
	}, jobs, { lanes = 4, budget = budget })
	task.delay(delay + 0.05, function()
		if light then
			Kit.popLight(light)
		end
	end)
end

-- ===== ...and pops a second time =====

function PlasmaSlam.burst(data)
	local el = Common.element(data.spell)
	local point: Vector3 = data.point
	local n: Vector3 = data.normal or Vector3.yAxis
	local radius: number = data.radius or 9
	local entry = data.caster and knots[data.caster]
	if entry then
		knots[data.caster] = nil
		entry.g:off()
	end
	local budget = PK.blast(point + n * 1.2, n, el, {
		radius = radius,
		size = 1.2,
		mine = Kit.isMine(data.caster),
		shake = 0.45,
		scorch = false,
	})
	Shock.ring(point + n * 0.15, n, 1, radius, 0.25, { rim = el.Secondary })
	Shock.burn(point, n, 5, el, { cool = 1.2, life = 4 })
	PK.groundArcs(point, radius * 0.8, el, if budget.lod >= 0.5 then 5 else 2, { width = 0.3 })
end

-- ===== a struck body =====

function PlasmaSlam.hit(point: Vector3, el, data)
	PK.body(data and data.victim, point, el)
end

return PlasmaSlam
