-- Shared pieces for the Plasma family (Epic wave 1: Plasma Slam, Beam, Orb, Wall, Rain, Hook, Dash), so the family
-- looks like one Reaction. Plasma's palette (Config Elements.Plasma: white-hot core, amber fire, pale electric-yellow
-- arcs, storm-soot dark) and pieces (PlasmaFilaments / PlasmaShell meshes, lightning forks, amber fire, star scorch)
-- come from the pilot (Fx/Plasma.luau, Fx/PlasmaBolt.luau). Each spell still draws its own shapes (W-038); this only
-- holds what they all reuse:
--   PlasmaKit.arc(a, b, el, width?, life?, flat?)     a jagged arc: white-hot core in a pale-yellow rim (Shock.bolt)
--   PlasmaKit.crackle(a, b, el, width?, life?)        a thin crackle (two Common.arc strokes, cheap)
--   PlasmaKit.globe(pos, r, el, opts?)                a ball of plasma (white heart, two spinning filament meshes,
--                                                     an amber fire skin, a glow): :place(pos, r), :off(cancelled?)
--   PlasmaKit.palmCharge(data, windUp, opts?)         a plasma ball forming at a point (palm, between palms...),
--                                                     arcs to the hands, sparks sucked in -> { stop(cancelled) }
--   PlasmaKit.groundArcs(center, radius, el, n, opts?) arcs crawling over the ground round a point
--   PlasmaKit.blast(point, normal, el, opts?)         a plasma blast (star, shell, fire + electric flipbooks,
--                                                     ground forks, ring, molten droplets, smoke, star scorch;
--                                                     opts.second: the collapse and second pop of Plasma Bolt)
--   PlasmaKit.body(victim, point, el, opts?)          a struck body: arcs crawling over it, a lick of flame, amber
--                                                     flash (once a second at most)

local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local FR = require(script.Parent.FireReactions)
local Shock = require(script.Parent.Shock)

local PlasmaKit = {}

local WHITE = Color3.new(1, 1, 1)
local randomUnit = Shock.randomUnit
PlasmaKit.randomUnit = randomUnit

-- ===== arcs =====

function PlasmaKit.arc(a: Vector3, b: Vector3, el, width: number?, life: number?, flat: boolean?)
	Shock.bolt(a, b, width or 0.35, life or 0.12, flat, el.Secondary)
end

function PlasmaKit.crackle(a: Vector3, b: Vector3, el, width: number?, life: number?)
	local w = width or 0.05
	local l = life or 0.06
	Common.arc(a, b, WHITE, w, l, nil, 4)
	Common.arc(a, b, el.Secondary, w * 2.4, l * 0.85, nil, 4)
end

-- a lightning fork laid flat on the ground from `from` outward (`out` flat unit), `len` studs
function PlasmaKit.fork(from: Vector3, out: Vector3, len: number, el, hold: number?)
	local name = "LightningFork" .. ({ "A", "B", "C" })[math.random(1, 3)]
	if Mesh.has(name) then
		Mesh.play(name, {
			cf = Mesh.along(from + out * len * 0.5, out, math.random() * 6),
			scale = Vector3.new(0.6, len / 2, 0.6),
			time = 0.12 + math.random() * 0.06,
			hold = hold or 0.15,
			color = el.Secondary,
			alpha = { 0, 1 },
		})
	else
		Common.arc(from, from + out * len, el.Secondary, 0.08, 0.1)
	end
end

-- ===== the ball of plasma =====

export type Globe = {
	heart: BasePart,
	att: Attachment,
	r: number,
	place: (self: Globe, pos: Vector3, r: number?) -> (),
	off: (self: Globe, cancelled: boolean?) -> (),
}

-- opts: flame (fire skin rate, default 50), glow (true), lod
function PlasmaKit.globe(pos: Vector3, r: number, el, opts: any?): Globe
	local o = opts or {}
	local heart = Common.part({
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * r * 0.8,
		CFrame = CFrame.new(pos),
		Color = el.Core,
	})
	local fil = Mesh.clone("PlasmaFilaments", {
		Size = Vector3.one * r * 2.2,
		CFrame = CFrame.new(pos),
		Material = Enum.Material.Neon,
		Color = el.Secondary,
		Transparency = 0.08,
		Parent = heart,
	})
	local fil2 = Mesh.clone("PlasmaFilaments", {
		Size = Vector3.one * r * 1.7,
		CFrame = CFrame.new(pos) * CFrame.Angles(1.2, 0.4, 2),
		Material = Enum.Material.Neon,
		Color = el.Core,
		Transparency = 0.18,
		Parent = heart,
	})
	local att = Instance.new("Attachment")
	att.Parent = heart
	local skin = Common.emitter(
		att,
		FR.flame({
			LockedToPart = true,
			Rate = o.flame or 50,
			Color = Common.seq(el.Secondary, el.Primary),
			Size = NumberSequence.new(r * 2),
			Transparency = Common.nseq({ { 0, 0.15 }, { 0.6, 0.35 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.14, 0.2),
			Speed = NumberRange.new(0.2, 0.6),
			RotSpeed = NumberRange.new(-300, 300),
			LightEmission = 0.3,
		})
	)
	local glow = if o.glow ~= false
		then Common.emitter(att, {
			Texture = Common.Tex.Glow,
			LockedToPart = true,
			Rate = 18,
			Color = Common.seq(el.Core, el.Secondary),
			Size = NumberSequence.new(r * 4),
			Transparency = Common.nseq({ { 0, 0.5 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.1, 0.14),
		})
		else nil
	local g = { heart = heart, att = att, r = r } :: any
	function g.place(self, p: Vector3, rr: number?)
		local radius = rr or self.r
		self.r = radius
		local t = os.clock()
		heart.CFrame = CFrame.new(p)
		heart.Size = Vector3.one * radius * 0.8 * (1 + (math.random() - 0.5) * 0.12)
		if fil then
			fil.CFrame = CFrame.new(p) * CFrame.Angles(t * 5, t * 9, t * 3)
			fil.Size = Vector3.one * radius * 2.2
		end
		if fil2 then
			fil2.CFrame = CFrame.new(p) * CFrame.Angles(-t * 7, -t * 4, t * 6)
			fil2.Size = Vector3.one * radius * 1.7
		end
		skin.Size = Common.nseq({ { 0, radius * 1.8 }, { 1, radius * 2.4 } })
		if glow then
			glow.Size = NumberSequence.new(radius * 4)
		end
	end
	function g.off(_self, _cancelled: boolean?)
		for _, d in ipairs(heart:GetDescendants()) do
			if d:IsA("ParticleEmitter") then
				d.Enabled = false
				d:Clear()
			elseif d:IsA("BasePart") then
				d.Transparency = 1
			elseif d:IsA("PointLight") then
				d.Enabled = false
			end
		end
		heart.Transparency = 1
		Common.cleanup(heart, 1)
	end
	return g :: Globe
end

-- ===== the charge =====

-- A plasma ball forming at a point. opts:
--   point   function() -> Vector3?: where it sits (default the right palm, FR.palm)
--   r0, r1  start / full radius (0.15, 0.6)
--   hands   list of hand names the arcs snap to (default { "RightHand" })
--   arms    list of sides whose forearms crackle ("Right" by default; {} = none)
--   light   false: no floor light;  sound (default "ZapCharge")
--   onStep  function(k, p, lod): extra drawing each frame of the charge
--   onStop  function(cancelled): extra cleanup
function PlasmaKit.palmCharge(data, windUp: number, opts: any?)
	local o = opts or {}
	local char: Model = data.caster
	local el = Common.element(data.spell)
	local r0, r1 = o.r0 or 0.15, o.r1 or 0.6
	local function where(r: number): Vector3?
		if o.point then
			return o.point()
		end
		return FR.palm(char, data.spell, r)
	end
	local p0 = where(r0)
	if not p0 then
		return nil
	end
	local lod = Kit.budget.lod(p0, Kit.isMine(char, nil))
	local t0 = os.clock()
	local done = false
	local g = PlasmaKit.globe(p0, r0, el)
	local pull = Common.emitter(g.att, {
		Texture = Common.Tex.Square,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Squash = Common.nseq({ { 0, 2.6 }, { 1, 2 } }),
		Rate = 40 * lod,
		Color = Common.seq(el.Core, el.Secondary),
		LightEmission = 1,
		Brightness = 2,
		Size = Common.nseq({ { 0, 0.11 }, { 1, 0.03 } }),
		Speed = NumberRange.new(-12, -8),
		Shape = Enum.ParticleEmitterShape.Sphere,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		Lifetime = NumberRange.new(0.14),
		LockedToPart = true,
	})
	pull.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
	Common.emitter(
		g.att,
		FR.smoke(el.Dark, {
			Rate = if lod > 0.3 then 8 else 0,
			EmissionDirection = Enum.NormalId.Top,
			SpreadAngle = Vector2.new(15, 15),
			Speed = NumberRange.new(2, 3),
			Acceleration = Vector3.new(0, 3, 0),
			Size = Common.nseq({ { 0, 0.3 }, { 1, 1.2 } }),
			Transparency = Common.nseq({ { 0, 1 }, { 0.2, 0.55 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.5, 0.7),
		})
	)
	Kit.starFlash(p0, el.Secondary, 1.6, 2, { pop = false, streak = false })
	local light = if o.light ~= false then Kit.floorLight(p0, el.Light, 10, 1.8, 0.35, { grow = windUp }) else nil
	Common.sound(o.sound or "ZapCharge", g.heart)
	local hands = o.hands or { "RightHand" }
	local arms = o.arms or { "Right" }

	local nextArc, nextArm = 0, 0
	Kit.every(function()
		if done or not char.Parent then
			return false
		end
		local k = math.clamp((os.clock() - t0) / math.max(windUp, 0.05), 0, 1)
		local e = 1 - (1 - k) ^ 2
		local r = r0 + (r1 - r0) * e
		local p = where(r)
		if not p then
			return true
		end
		g:place(p, r)
		pull.Rate = (25 + 70 * k) * lod
		local now = os.clock()
		if now >= nextArc then -- arcs snapping from the ball to the hands and the air round it
			nextArc = now + 0.05 + math.random() * 0.06
			local hand = char:FindFirstChild(hands[math.random(1, #hands)]) :: BasePart?
			local to = if hand and math.random() < 0.6
				then hand.Position + randomUnit() * 0.4
				else p + randomUnit() * (r * 2.5 + 0.6)
			Common.arc(p, to, el.Secondary, 0.06, 0.05, nil, 4)
		end
		if #arms > 0 and now >= nextArm and k > 0.25 then
			nextArm = now + 0.09
			Shock.armArc(char, arms[math.random(1, #arms)])
		end
		if o.onStep then
			o.onStep(k, p, lod)
		end
		return true
	end)

	local handle = { t0 = t0 }
	function handle.stop(cancelled: boolean)
		if done then
			return
		end
		done = true
		local p = g.heart.Position
		g:off(cancelled)
		if o.onStop then
			o.onStop(cancelled)
		end
		if cancelled then
			Kit.popLight(light, true)
			Kit.sparks(p, 14, { el = el, speed = { 8, 18 }, gravity = 50, life = { 0.2, 0.4 }, lod = lod })
			for _ = 1, 3 do
				Common.arc(p, p + randomUnit() * 2, el.Secondary, 0.05, 0.06, nil, 3)
			end
			Common.sound("CastFizzle", p)
		end
	end
	return handle
end

-- n short arcs crawling over the ground near `center` (inside `radius`), each with a spark scorch where it lands.
-- opts: rim (true: they run round the edge instead), lift (0.25), width (0.3)
function PlasmaKit.groundArcs(center: Vector3, radius: number, el, n: number, opts: any?)
	local o = opts or {}
	for _ = 1, n do
		local a = math.random() * math.pi * 2
		local r = if o.rim then radius else radius * math.sqrt(math.random())
		local p = center + Vector3.new(math.cos(a) * r, o.lift or 0.25, math.sin(a) * r)
		local b = a + (if o.rim then (0.25 + math.random() * 0.35) else (math.random() - 0.5) * 2)
		local r2 = if o.rim then radius else math.clamp(r + (math.random() - 0.5) * 4, 0, radius)
		local q = center + Vector3.new(math.cos(b) * r2, o.lift or 0.25, math.sin(b) * r2)
		PlasmaKit.arc(p, q, el, o.width or 0.3, 0.1 + math.random() * 0.05, true)
	end
end

-- ===== the blast =====

-- opts: radius (studs the blast reaches, default 6), size (look scale, 1 = Plasma Bolt's blast), second (the
-- collapse back to a white point and a second pop), budget / mine, sound (false = none), shake (default 0.3),
-- scorch (false = no ground scorch), dim (true: a short world dim, Kit.stage worldOnly)
function PlasmaKit.blast(point: Vector3, normal: Vector3, el, opts: any?)
	local o = opts or {}
	local radius: number = o.radius or 6
	local s: number = o.size or 1
	local budget = o.budget or Kit.budget.new(point, o.mine)
	local center = point + normal * 0.8 * s
	local _, att = Common.anchor(CFrame.lookAt(center, center + normal), 3)
	-- frame 1: the peak
	Kit.starFlash(center, el.Core, 8 * s, 3)
	Kit.starFlash(center, el.Secondary, 11 * s, 2, { streak = false })
	Mesh.energy(
		"SpikeBurst",
		{ cf = Mesh.up(center, normal), scale = 2.2 * s, time = 0.05, cut = true, dark = false },
		el
	)
	Mesh.energy("PlasmaShell", {
		cf = Mesh.up(center, normal, math.random() * 6),
		scale = 1.3 * s,
		grow = 2.4,
		time = 0.13,
		hold = 0,
		alpha = { 0.05, 1 },
		dark = false,
	}, el)
	Kit.flipBurst(att, "FireBurstHD", 6, {
		Color = ColorSequence.new(WHITE, Color3.fromRGB(255, 200, 150)),
		EmissionDirection = Enum.NormalId.Front,
		SpreadAngle = Vector2.new(80, 80),
		Speed = NumberRange.new(8 * s, 16 * s),
		Drag = 8,
		Size = Common.nseq({ { 0, 4 * s }, { 0.4, 6 * s }, { 1, 7 * s } }),
		Transparency = Common.nseq({ { 0, 0 }, { 0.6, 0.2 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.4, 0.55),
		LightEmission = 0.55,
		Brightness = 1.5,
		ZOffset = 0.5,
	}, { budget = budget })
	Kit.flipBurst(att, "ElectricSplash", 2, {
		Color = Common.seq(el.Core, el.Secondary),
		Size = NumberSequence.new(math.min(radius * 1.4, 12 * s)),
		Lifetime = NumberRange.new(0.1, 0.14),
		LightEmission = 1,
		ZOffset = 1,
	}, { budget = budget })
	Kit.floorLight(point, el.Light, 10 + radius, 2.2, 0.6, { budget = budget })
	if o.dim then
		Kit.stage({ from = point, worldOnly = true, world = 0.2, hold = 0.12, tint = el.Light })
	end
	if o.sound ~= false then
		Common.sound("BoltImpact", point)
		Common.sound("OrbImpact", point)
	end
	Common.shake(o.shake or 0.3, 0.2, point, 35)

	-- +35 ms: streak sparks, forks racing over the ground
	task.delay(0.035, function()
		Kit.sparks(center, math.floor(30 * s), {
			el = el,
			dir = normal,
			spread = 80,
			speed = { 50 * s, 95 * s },
			life = { 0.15, 0.32 },
			gravity = 50,
			size = 0.2,
			budget = budget,
		})
		local ground = if normal.Y > 0.6 then point else FR.ground(point, 6)
		local n = if budget.lod >= 0.5 then 7 else 3
		for i = 1, n do
			local a = (i / n) * math.pi * 2 + math.random() * 0.5
			local out = Vector3.new(math.cos(a), 0, math.sin(a))
			PlasmaKit.fork(ground + Vector3.yAxis * 0.25, out, radius * (0.55 + math.random() * 0.45), el, 0.2)
		end
	end)
	-- +60 ms: a thin ring, molten droplets
	task.delay(0.06, function()
		Mesh.play("RingThin", {
			cf = Mesh.up(point + normal * 0.15, normal),
			scale = Vector3.new(1, 4, 1),
			grow = Vector3.new(radius * 0.9, 0.15, radius * 0.9),
			time = 0.24,
			hold = 0.1,
			color = el.Secondary,
			alpha = { 0, 1 },
		})
		if Mesh.has("EmberChunk") then
			for _ = 1, (if budget.lod >= 1 then 6 elseif budget.lod >= 0.5 then 3 else 1) do
				local out = (normal + Vector3.new(math.random() - 0.5, math.random() * 0.4, math.random() - 0.5) * 1.8).Unit
				Mesh.play("EmberChunk", {
					cf = CFrame.new(point + normal * 0.5) * Mesh.randomTurn(),
					scale = (0.2 + math.random() * 0.25) * s,
					vel = out * (20 + math.random() * 18) * s,
					gravity = 90,
					drag = 0.6,
					spin = randomUnit() * 16,
					time = 0.6 + math.random() * 0.4,
					hold = 0.7,
					color = el.Secondary,
					colorTo = el.Primary:Lerp(el.Dark, 0.65),
					alpha = { 0, 1 },
				})
			end
		end
	end)
	if o.second then
		-- +150 ms: the plasma sucks back into a white point...
		task.delay(0.15, function()
			local jobs = {}
			for i = 1, (if budget.lod >= 0.5 then 12 else 6) do
				local p = center + randomUnit() * radius * 0.8
				jobs[i] = { at = CFrame.lookAt(p, center), n = 2 }
			end
			Kit.emitMany({
				Texture = Common.Tex.Square,
				Orientation = Enum.ParticleOrientation.VelocityParallel,
				Squash = Common.nseq({ { 0, 2.6 }, { 1, 2 } }),
				Rate = 0,
				Color = Common.seq(el.Core, el.Secondary),
				LightEmission = 1,
				Brightness = 2,
				Size = Common.nseq({ { 0, 0.16 }, { 1, 0.04 } }),
				Speed = NumberRange.new(radius * 6, radius * 7.5),
				EmissionDirection = Enum.NormalId.Front,
				SpreadAngle = Vector2.new(6, 6),
				Lifetime = NumberRange.new(0.11),
			}, jobs, { lanes = 4, budget = budget })
		end)
		-- ...+270 ms: and pops again, smaller and white, arcs snapping out
		task.delay(0.27, function()
			Kit.starFlash(center, el.Core, 4.5 * s, 2)
			Shock.spark(center, 1.6 * s, 2, el.Secondary)
			for _ = 1, 4 do
				PlasmaKit.crackle(center, center + randomUnit() * radius * (0.5 + math.random() * 0.4), el, 0.07, 0.08)
			end
			Common.sound("ZapStrike", center)
		end)
	end
	-- +300 ms: storm-soot smoke curling up
	task.delay(0.3, function()
		Kit.flipBurst(
			point + normal * 1.5,
			"SmokeRoll",
			5,
			FR.smoke(el.Dark, {
				EmissionDirection = Enum.NormalId.Top,
				SpreadAngle = Vector2.new(25, 25),
				Speed = NumberRange.new(4, 8),
				Drag = 1.2,
				Acceleration = Vector3.new(0, 4, 0),
				Size = Common.nseq({ { 0, 2 * s }, { 1, 5.5 * s } }),
				Transparency = Common.nseq({ { 0, 0.7 }, { 0.25, 0.4 }, { 1, 1 } }),
				Lifetime = NumberRange.new(1, 1.4),
				ZOffset = -1,
			}),
			{ budget = budget }
		)
	end)
	if o.scorch ~= false then
		if normal.Y > 0.6 then
			Kit.groundMark("gouge", point, normal, 4.5 * s, { el = el, budget = budget, coolTime = 2 })
			Shock.burn(point, normal, 4 * s, el, { cool = 0.8, life = 3 })
		else
			Kit.groundMark("magma", point, Vector3.yAxis, 4 * s, { el = el, budget = budget, reach = 8, coolTime = 2 })
		end
	end
	task.delay(0.2, function()
		local n = budget:take("particles", 16)
		if n > 0 and budget:take("emitters", 1) > 0 then
			local _, a = Common.anchor(CFrame.lookAt(point + Vector3.yAxis * 0.3, point + Vector3.yAxis * 2), 2.4)
			Common.burst(
				a,
				n,
				FR.embers(el, {
					EmissionDirection = Enum.NormalId.Front,
					SpreadAngle = Vector2.new(50, 50),
					Speed = NumberRange.new(3, 8),
					Acceleration = Vector3.new(0, 3, 0),
					Lifetime = NumberRange.new(0.9, 1.5),
				})
			)
		end
	end)
	return budget
end

-- ===== a struck body =====

-- opts: arcs (default 4), flame (false = no flame lick)
function PlasmaKit.body(victim: Model?, point: Vector3, el, opts: any?)
	local o = opts or {}
	local budget = Kit.budget.new(point, Kit.isMine(nil, victim))
	local torso = victim and Shock.torsoOf(victim)
	local c = if torso then torso.Position else point
	for k = 0, (o.arcs or 4) - 1 do
		task.delay(k * 0.04, function()
			local at = if torso and torso.Parent then torso.Position else c
			PlasmaKit.crackle(at + randomUnit() * 1.2, at + randomUnit() * 1.6, el, 0.05, 0.07)
		end)
	end
	if o.flame ~= false then
		Kit.flipBurst(c, "FireBurstHD", 2, {
			Color = Common.seq(el.Secondary, el.Primary),
			Size = Common.nseq({ { 0, 1 }, { 1, 2.2 } }),
			Speed = NumberRange.new(1, 3),
			Acceleration = Vector3.new(0, 6, 0),
			Lifetime = NumberRange.new(0.3, 0.45),
		}, { budget = budget })
	end
	Kit.sparks(c, 8, { el = el, speed = { 16, 30 }, gravity = 30, life = { 0.12, 0.3 }, budget = budget })
	FR.overlay(victim, el.Primary)
end

return PlasmaKit
