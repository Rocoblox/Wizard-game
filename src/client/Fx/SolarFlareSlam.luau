-- Solar Flare Slam look (Epic wave 2, Slam + Fire + Light: "ground pound around you, made of Solar Flare"; Burn,
-- Blind). Server: Forms/Slam.luau (SlamCharge / SlamImpact) with option RingSpeed: the flare races OUT over the
-- ground as a wall of sun-fire and each body is hit when it reaches them. Brief: Docs/VfxReference/EPIC_WAVES_BRIEF.md.
-- Solar Flare's palette and pieces (Fx/SolarKit.luau), its own shape: a sun held high over the head and driven into
-- the ground, where it spreads as a racing ring of sun-fire with prominences leaping off its front.
--
-- In plain words, phase by phase:
--   charge   (pose "SolarFlareSlam": a hop, both fists raised high together over the head) a sun grows over the
--            fists, prominence loops circling it; on the ground a faint gold ring marks the reach and embers rise
--            off the floor inside it; a warm floor light grows.
--   impact   the fists come down: a small capped star at the feet (nothing huge at the caster), a short world dim
--            (0.12 s), sun rays snapping out low; then (the new behaviour, RingSpeed) the flare front races out at
--            the server's speed: a ring of gold fire rolling over the floor, a thin gold ring under it, soft
--            prominences (arcs of fire particles, no meshes) leaping up off the front as it passes, streak sparks; a sun-shaped scorch with cooling cracks.
--   tail     embers drifting up out of the circle, thin dark smoke at the edge.
--   hit      a struck body: gold fire licks up it for a moment; it flashes sun orange (once a second).
--
-- Interface: SolarFlareSlam.charge(data, windUp?) (Fx/Slam.luau Own AND Fx/Charge.luau OWN: the second call returns
-- the same handle), impact(data) (Fx/Slam.luau Own), hit(point, el, data) (BodyHit).

local Common = require(script.Parent.Common)
local Ground = require(script.Parent.Ground)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local FR = require(script.Parent.FireReactions)
local SK = require(script.Parent.SolarKit)

local SolarFlareSlam = {}

local active: { [Instance]: any } = setmetatable({}, { __mode = "k" }) :: any

local function overHead(char: Model): Vector3?
	local r = char:FindFirstChild("RightHand") :: BasePart?
	local l = char:FindFirstChild("LeftHand") :: BasePart?
	if r and l then
		return (r.Position + l.Position) / 2 + Vector3.new(0, 1, 0)
	end
	local head = char:FindFirstChild("Head") :: BasePart?
	return head and head.Position + Vector3.new(0, 2.5, 0)
end

-- ===== charge =====

function SolarFlareSlam.charge(data, windUp: number?)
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
	local radius: number = spell.Radius or 18
	local sun = SK.charge(data, wu, {
		point = function()
			return overHead(char)
		end,
		r0 = 0.2,
		r1 = 0.75,
		loops = 3,
		light = false,
		sound = "SlamCharge",
	})
	local g = Ground.find(root.Position, Vector3.yAxis, 8)
	local ring = g
		and Mesh.clone("RingThin", { Material = Enum.Material.Neon, Color = el.Secondary, Transparency = 0.7 })
	if ring and g then
		local s = ring.Size
		ring.Size = Vector3.new(s.X * radius, s.Y * 2, s.Z * radius)
		ring.CFrame = Mesh.up(g.position + g.normal * 0.08, g.normal)
		Common.cleanup(ring, wu + 1)
	end
	local light = if g then Kit.floorLight(g.position, el.Light, 14, 1.8, 0.4, { grow = wu }) else nil
	local emb
	if g then
		local _, att = Common.anchor(CFrame.new(g.position + g.normal * 0.3), wu + 1.5)
		emb = Common.emitter(
			att,
			FR.embers(el, {
				Shape = Enum.ParticleEmitterShape.Disc,
				ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
				Rate = 18,
				EmissionDirection = Enum.NormalId.Top,
				Speed = NumberRange.new(2, 5),
				Lifetime = NumberRange.new(0.6, 1),
			})
		)
		pcall(function()
			(att.Parent :: BasePart).Size = Vector3.new(radius * 0.8, 0.2, radius * 0.8)
		end)
	end
	local t0 = os.clock()
	local done = false
	Kit.every(function()
		if done or not root.Parent then
			return false
		end
		local k = math.clamp((os.clock() - t0) / wu, 0, 1)
		if ring then
			ring.Transparency = 0.7 - 0.15 * k + 0.06 * math.sin((os.clock() - t0) * 14)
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
		if sun then
			sun.stop(cancelled)
		end
		if emb then
			emb.Enabled = false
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

-- ===== impact: the flare races out =====

function SolarFlareSlam.impact(data)
	local el, spell = Common.element(data.spell)
	local center: Vector3 = data.point
	local n: Vector3 = data.normal or Vector3.yAxis
	local r: number = data.radius or spell.Radius or 18
	local speed: number = spell.RingSpeed or 50
	local roll = r / speed -- the same time the server takes to reach the edge
	local budget = Kit.budget.new(center, Kit.isMine(data.caster))
	local lod = budget.lod
	local old = data.caster and active[data.caster]
	if old then
		old.stop(false)
	end

	-- frame one: a small capped star at the feet, a short dim, sun rays low over the ground
	SK.flash(center + n * 0.8, el, 4.5, 2)
	Kit.stage({ from = center, worldOnly = true, world = 0.22, hold = 0.12, tint = el.Light })
	Mesh.play("LightRays", {
		cf = Mesh.up(center + n * 0.6, n, math.random() * 6),
		scale = Vector3.new(2.2, 0.5, 2.2),
		grow = 2.2,
		time = 0.22,
		hold = 0,
		color = el.Secondary,
		spin = Vector3.new(0, 2.5, 0),
		alpha = { 0.2, 1 },
	})
	Common.sound("SlamImpact", center)
	Common.sound("FlashBurst", center)
	Common.shake(0.55, 0.3, center, 50)
	Kit.floorLight(center, el.Light, r * 1.1, 2.4, roll + 0.5, { budget = budget })

	-- the thin gold ring under the front, at the server's speed
	Mesh.play("RingThin", {
		cf = Mesh.up(center + n * 0.15, n),
		scale = Vector3.new(1.5, 4, 1.5),
		grow = Vector3.new(r, 0.2, r),
		time = roll,
		hold = 0.75,
		color = el.Secondary,
		growEase = "linear",
		alpha = { 0, 1 },
	})
	-- the wall of sun-fire rolling over the floor (one emitter moved round the front each frame)
	local holder, lane = Common.anchor(CFrame.new(center), roll + 1.5)
	budget:take("emitters", 1)
	local front = Common.emitter(
		lane,
		FR.burst({
			Color = ColorSequence.new(SK.HOT, el.Primary),
			EmissionDirection = Enum.NormalId.Top,
			SpreadAngle = Vector2.new(15, 15),
			Speed = NumberRange.new(5, 10),
			Acceleration = Vector3.new(0, 6, 0),
			Size = Common.nseq({ { 0, 2.6 }, { 0.5, 4 }, { 1, 5 } }),
			Transparency = Common.nseq({ { 0, 0.05 }, { 0.6, 0.3 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.32, 0.45),
			LightEmission = 0.5,
			Rate = 0,
		})
	)
	local t0 = os.clock()
	local per = if lod >= 1 then 4 elseif lod >= 0.5 then 2 else 1
	local loopsAt = { 0.3, 0.55, 0.8 } -- prominences leap off the front as it passes these parts of the radius
	local nextLoop = 1
	Kit.every(function()
		if not holder.Parent then
			return false
		end
		local k = math.clamp((os.clock() - t0) / roll, 0, 1)
		local rr = 1 + (r - 1) * k
		for _ = 1, per do
			local a = math.random() * math.pi * 2
			lane.WorldPosition = center + Vector3.new(math.cos(a) * rr, 0.8, math.sin(a) * rr)
			front:Emit(1)
		end
		if nextLoop <= #loopsAt and k >= loopsAt[nextLoop] then
			nextLoop += 1
			local count = if lod >= 0.5 then 3 else 1
			for _ = 1, count do
				local a = math.random() * math.pi * 2
				local pos = center + Vector3.new(math.cos(a) * rr, 0, math.sin(a) * rr)
				local tangent = Vector3.new(-math.sin(a), 0, math.cos(a))
				local s = 1.4 + math.random() * 0.8
				SK.prominence(pos - tangent * s, pos + tangent * s, s * 1.2, el, { up = n, lod = lod })
			end
		end
		return k < 1
	end)
	task.delay(0.035, function()
		Kit.sparks(center + n * 0.8, 30, {
			el = el,
			dir = n,
			spread = 85,
			speed = { 40, 75 },
			life = { 0.2, 0.4 },
			gravity = 50,
			budget = budget,
		})
	end)

	-- the ground: a sun scorch with cracks cooling gold to dark
	Mesh.play("ScorchStar", {
		cf = Mesh.up(center + n * 0.06, n, math.random() * 6),
		scale = Vector3.new(r * 0.3, 0.3, r * 0.3),
		time = 3.2,
		hold = 0.6,
		color = el.Dark,
		material = Enum.Material.SmoothPlastic,
		alpha = { 0.15, 1 },
	})
	Kit.groundMark("magma", center, n, 8, { el = el, budget = budget, coolTime = 2.4 })

	-- the tail: embers out of the circle, thin dark smoke at the edge
	task.delay(roll, function()
		local pad = Common.part({
			Size = Vector3.new(r * 1.4, 0.2, r * 1.4),
			CFrame = CFrame.new(center + n * 0.4),
			Transparency = 1,
		})
		Common.cleanup(pad, 3)
		local cnt = budget:take("particles", 30)
		if cnt > 0 then
			Common.burst(
				pad,
				cnt,
				FR.embers(el, {
					EmissionDirection = Enum.NormalId.Top,
					SpreadAngle = Vector2.new(30, 30),
					Speed = NumberRange.new(3, 8),
					Acceleration = Vector3.new(0, 2, 0),
					Lifetime = NumberRange.new(1, 1.8),
				})
			)
		end
		if lod >= 0.5 then
			local jobs = {}
			for i = 1, 8 do
				local a = (i / 8) * math.pi * 2
				jobs[i] = { at = center + Vector3.new(math.cos(a) * r * 0.95, 1.5, math.sin(a) * r * 0.95), n = 1 }
			end
			Kit.emitMany(
				FR.smoke(el.Dark, {
					EmissionDirection = Enum.NormalId.Top,
					Speed = NumberRange.new(2, 4),
					Acceleration = Vector3.new(0, 3, 0),
					Size = Common.nseq({ { 0, 3 }, { 1, 7 } }),
					Transparency = Common.nseq({ { 0, 0.62 }, { 1, 1 } }),
					Lifetime = NumberRange.new(1.1, 1.6),
				}),
				jobs,
				{ lanes = 1, budget = budget }
			)
		end
	end)
end

-- ===== a struck body =====

function SolarFlareSlam.hit(point: Vector3, el, data)
	SK.body(data and data.victim, point, el)
end

return SolarFlareSlam
