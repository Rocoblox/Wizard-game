-- Shared pieces of Shadow's look for the Shadow row of Element + Form spells (Phase E, 2026-12-10): Shadow Bolt,
-- Shadow Burst, Void Beam, Dark Orb, Shadow Veil, Nightfall, Shadow Grab, Shadow Step. Each spell module builds its
-- own shapes; this only keeps the palette and the building blocks the same.
--
-- Shadow's look (Shadow Cloud's fix, Fx/Shadow.luau): deep navy-violet smoke and void, see-through at the edges so
-- it has depth, darkest in the core, with a THIN cold rim of pale blue-white light (COLD) and violet only as a faint
-- glow at the edges. Never an opaque black blob, never occult symbols (no pentagrams; the RuneSigil has none).
-- The look rules' "white-hot core" becomes a void core with a cold-white rim; every spawn and hit still gets a
-- 2-3 frame cold star.
--
--   Void.smoke(props)                      navy smoke emitter preset (SmokeRoll flipbook, falls back)
--   Void.palm(char, out)                   a point resting on the open right palm (R15), else the Source
--   Void.knot(at, size, opts) -> handle    a void knot: a near-black ball with a cold see-through rim, smoke and cold
--                                          specks pulled into it; handle:set(pos, size), handle:stop(cancelled)
--   Void.rift(pos, normal, size, opts)     the torn ring of void on the ground (Blender "VoidRift"); handle:stop()
--   Void.stain(pos, normal, size, life)    a dark stain on the ground that drains away (the physical leftover)
--   Void.shards(point, normal, n, opts)    splinters of void (Blender "VoidShard") thrown out, cold rim cooling away
--   Void.burst(point, size, opts)          the standard hit: cold star, dark puff, cold streaks, violet glow, wisps
--   Void.overlay(body) / Void.overlayAround(center, radius, caster)   the struck body flashes the cold rim colour
--   Void.blind(victim, time)               Blind on a body: a band of shadow over the eyes, wisps curling off the head

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Targets = require(ReplicatedStorage:WaitForChild("Shared").Modules.Targets)

local Void = {}

local ELEMENTS = Common.Config.Spells.Elements
local EL = ELEMENTS.Shadow
-- the cold rim: pale ice mixed with Shadow's pale core (as Shadow Cloud)
Void.COLD = ELEMENTS.Frost.Secondary:Lerp(EL.Core, 0.45)
-- the smoke itself: deep cold navy-greys, never pure black
Void.DEEP = Color3.fromRGB(16, 17, 26)
Void.MID = Color3.fromRGB(34, 38, 54)
Void.EDGE = Color3.fromRGB(62, 72, 96)
Void.VIOLET = EL.Primary
Void.LILAC = EL.Secondary
Void.EL = EL

local COLD = Void.COLD

function Void.smoke(props)
	local base = Kit.flip("SmokeRoll", {})
	base.LightEmission = 0
	base.LightInfluence = 0.45
	base.Rotation = NumberRange.new(0, 360)
	base.RotSpeed = NumberRange.new(-15, 15)
	for k, v in pairs(props) do
		base[k] = v
	end
	return base
end

-- cold specks (tiny glints in the dark)
function Void.specks(props)
	local base = {
		Texture = Common.Tex.Specs,
		Color = Common.seq(COLD, EL.Secondary),
		LightEmission = 1,
		LightInfluence = 0,
		Size = Common.nseq({ { 0, 0.18 }, { 1, 0 } }),
		Speed = NumberRange.new(0.5, 2),
		SpreadAngle = Vector2.new(180, 180),
		Lifetime = NumberRange.new(0.25, 0.4),
	}
	for k, v in pairs(props) do
		base[k] = v
	end
	return base
end

function Void.palm(char: Model, out: number, spellId: string?): Vector3?
	local hand = char:FindFirstChild("RightHand") :: BasePart?
	if hand and hand:IsA("BasePart") then
		local cf = hand.CFrame
		local dir = (-cf.RightVector + Vector3.yAxis * 0.5).Unit
		return cf.Position - cf.UpVector * 0.15 + dir * (hand.Size.X * 0.5 + out)
	end
	return Common.castPoint(char, spellId)
end

-- ===== the void knot (charges and projectile hearts) =====

-- opts: suck (true: smoke and specks pulled in), lod, rim (transparency of the cold rim, 0.75), violet (glow 0..1)
function Void.knot(at: Vector3, size: number, opts: any?)
	local o = opts or {}
	local lod = o.lod or 1
	local knot = Common.part({
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * size,
		CFrame = CFrame.new(at),
		Color = Color3.fromRGB(6, 6, 12),
		Material = Enum.Material.SmoothPlastic,
	})
	local rim = Common.part({ -- the thin cold rim: a see-through shell just outside the void
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * size * 1.18,
		CFrame = CFrame.new(at),
		Color = COLD,
		Transparency = o.rim or 0.78,
		Parent = knot,
	})
	local att = Instance.new("Attachment")
	att.Parent = knot
	local list: { ParticleEmitter } = {}
	if o.violet ~= 0 then
		table.insert(
			list,
			Common.emitter(att, { -- a faint violet glow round it (the colour lives on the edge only)
				Texture = Common.Tex.Glow,
				LockedToPart = true,
				Color = Common.seq(EL.Primary),
				Size = NumberSequence.new(size * 2.6),
				Transparency = Common.nseq({ { 0, 1 - 0.45 * (o.violet or 1) }, { 1, 1 } }),
				Lifetime = NumberRange.new(0.12, 0.16),
				Rate = 24,
			})
		)
	end
	if o.suck ~= false then
		local suck = Common.emitter(
			att,
			Void.smoke({ -- dark smoke drawn into it from all round
				Color = Common.seq(Void.MID, Void.DEEP),
				Rate = 26 * lod,
				Size = Common.nseq({ { 0, size * 2.2 }, { 1, size * 0.4 } }),
				Transparency = Common.nseq({ { 0, 1 }, { 0.3, 0.3 }, { 1, 0.65 } }),
				Speed = NumberRange.new(-size * 9, -size * 6),
				Shape = Enum.ParticleEmitterShape.Sphere,
				ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
				Lifetime = NumberRange.new(0.3, 0.35),
				LockedToPart = true,
			})
		)
		suck.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
		table.insert(list, suck)
		local specks = Common.emitter(att, { -- cold streaks pulled in
			Texture = Common.Tex.Square,
			Orientation = Enum.ParticleOrientation.VelocityParallel,
			Squash = Common.nseq({ { 0, 2.6 }, { 1, 1.6 } }),
			Color = Common.seq(COLD),
			LightEmission = 1,
			Size = Common.nseq({ { 0, 0.07 }, { 1, 0.03 } }),
			Speed = NumberRange.new(-size * 16, -size * 12),
			Shape = Enum.ParticleEmitterShape.Sphere,
			ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
			Lifetime = NumberRange.new(0.15),
			Rate = 30 * lod,
			LockedToPart = true,
		})
		specks.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
		table.insert(list, specks)
	end
	local h = { part = knot, rim = rim, att = att, emitters = list, done = false }
	function h.set(_self, pos: Vector3, s: number)
		knot.CFrame = CFrame.new(pos)
		knot.Size = Vector3.one * s
		rim.CFrame = knot.CFrame
		rim.Size = Vector3.one * s * 1.18
	end
	function h.stop(_self, cancelled: boolean?)
		if h.done then
			return
		end
		h.done = true
		for _, e in ipairs(list) do
			e.Enabled = false
			e:Clear()
		end
		local p = knot.Position
		knot.Transparency = 1
		rim.Transparency = 1
		Common.cleanup(knot, 0.6)
		if cancelled then -- the darkness thins out into a puff
			Common.burst(
				att,
				3,
				Void.smoke({
					Color = Common.seq(Void.MID),
					Size = Common.nseq({ { 0, 0.5 }, { 1, 2 } }),
					Transparency = Common.nseq({ { 0, 0.35 }, { 1, 1 } }),
					Speed = NumberRange.new(1, 3),
					Lifetime = NumberRange.new(0.5, 0.7),
				})
			)
			Common.sound("CastFizzle", p)
		end
	end
	return h
end

-- ===== on the ground =====

-- The torn ring of void (Blender "VoidRift"): a cold neon outline over a darker copy, lying on the ground, with a
-- see-through dark pool inside. opts: life (s, default 1), spin (rad/s), grow ({from, to} scale), alpha (rim).
-- Without the mesh: a thin ring mark. Returns { stop() } or nil.
function Void.rift(pos: Vector3, normal: Vector3?, size: number, opts: any?)
	local o = opts or {}
	local look = Kit.findGround(pos + Vector3.yAxis * 0.5, normal or Vector3.yAxis, o.reach or 8)
	local at = if look then look.position else pos
	local up = if look then look.normal else (normal or Vector3.yAxis)
	local life = o.life or 1
	local spin = o.spin or 0.6
	local grow = o.grow or { 0.6, 1 }
	local parts = {}
	local sizes = {}
	local function add(name: string, color: Color3, mat: Enum.Material, alpha: number, k: number)
		local p = Mesh.clone(name, { Color = color, Material = mat, Transparency = alpha })
		if p then
			table.insert(parts, p)
			table.insert(sizes, { tpl = p.Size, k = k, a = alpha })
		end
		return p
	end
	add("VoidRift", Void.DEEP, Enum.Material.SmoothPlastic, 0.2, 1.06)
	add("VoidRift", COLD, Enum.Material.Neon, o.alpha or 0.15, 1)
	local pool = Common.part({ -- the dark see-through pool inside (it never hides the ground completely)
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.05, size * 0.8, size * 0.8),
		CFrame = CFrame.lookAt(at + up * 0.04, at + up * 1.04) * CFrame.Angles(0, math.rad(90), 0),
		Color = Void.DEEP,
		Material = Enum.Material.SmoothPlastic,
		Transparency = 0.45,
	})
	if #parts == 0 then
		Kit.groundMark("rune", at, up, size, { color = COLD, life = life, el = EL })
	end
	local cf0 = Mesh.up(at + up * 0.06, up)
	local stopped: number? = nil
	local handle = {}
	function handle.stop(_self)
		if not stopped then
			stopped = os.clock()
		end
	end
	Kit.every(function(_dt, t)
		local k = math.clamp(t / 0.18, 0, 1)
		local g = grow[1] + (grow[2] - grow[1]) * (1 - (1 - k) ^ 3)
		local out = if stopped then (os.clock() - stopped) / 0.3 elseif t > life then (t - life) / 0.3 else 0
		if out >= 1 then
			for _, p in ipairs(parts) do
				p:Destroy()
			end
			pool:Destroy()
			return false
		end
		local cf = cf0 * CFrame.Angles(0, t * spin, 0)
		for i, p in ipairs(parts) do
			local s = sizes[i]
			local sc = size / math.max(s.tpl.X, 1e-3) * s.k * g * (1 + 0.1 * out)
			p.Size = Vector3.new(s.tpl.X * sc, s.tpl.Y * sc * (1 - out * 0.9), s.tpl.Z * sc)
			p.CFrame = cf
			p.Transparency = s.a + (1 - s.a) * out
		end
		pool.Size = Vector3.new(0.05, size * 0.8 * g, size * 0.8 * g)
		pool.Transparency = 0.45 + 0.55 * out
		return true
	end)
	return handle
end

-- A dark stain on the ground that slowly drains away (no glow: weight without colour).
function Void.stain(pos: Vector3, normal: Vector3?, size: number, life: number?)
	local look = Kit.findGround(pos + Vector3.yAxis * 0.5, normal or Vector3.yAxis, 8)
	if not look then
		return
	end
	local l = life or 2.5
	local disc = Common.part({
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.04, size, size),
		CFrame = CFrame.lookAt(look.position + look.normal * 0.03, look.position + look.normal)
			* CFrame.Angles(0, math.rad(90), 0),
		Color = Void.DEEP,
		Material = Enum.Material.SmoothPlastic,
		Transparency = 0.35,
	})
	local s0 = disc.Size
	Kit.every(function(_dt, t)
		local k = t / l
		if k >= 1 or not disc.Parent then
			disc:Destroy()
			return false
		end
		local fade = math.max(0, (k - 0.4) / 0.6)
		disc.Transparency = 0.35 + 0.65 * fade
		disc.Size = Vector3.new(s0.X, s0.Y * (1 - 0.35 * fade), s0.Z * (1 - 0.35 * fade))
		return true
	end)
end

-- Splinters of void thrown out of a hit (Blender "VoidShard"): dark glassy slivers with a cold rim that cools away.
-- opts: speed ({min, max}), scale, up (extra upward speed), time
function Void.shards(point: Vector3, normal: Vector3, n: number, opts: any?)
	if n <= 0 or not Mesh.has("VoidShard") then
		return
	end
	local o = opts or {}
	local sp = o.speed or { 18, 34 }
	for _ = 1, n do
		local out = (normal + Vector3.new(math.random() - 0.5, math.random() * 0.5, math.random() - 0.5) * 1.8).Unit
		local s = (o.scale or 0.3) * (0.6 + math.random() * 0.6)
		local cf = CFrame.new(point + normal * 0.4) * Mesh.randomTurn()
		local vel = out * (sp[1] + math.random() * (sp[2] - sp[1])) + Vector3.new(0, o.up or 6, 0)
		local spin = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 14
		local time = (o.time or 0.9) + math.random() * 0.4
		Mesh.play("VoidShard", {
			cf = cf,
			scale = s,
			vel = vel,
			gravity = 70,
			drag = 0.5,
			spin = spin,
			time = time,
			hold = 0.6,
			color = Color3.fromRGB(14, 13, 24),
			material = Enum.Material.Glass,
			alpha = { 0.1, 1 },
		})
		Mesh.play("VoidShard", { -- the cold edge glow, cooling to violet then gone
			cf = cf,
			scale = s * 1.08,
			vel = vel,
			gravity = 70,
			drag = 0.5,
			spin = spin,
			time = time * 0.6,
			hold = 0.1,
			color = COLD,
			colorTo = EL.Primary:Lerp(Void.DEEP, 0.5),
			alpha = { 0.55, 1 },
		})
	end
end

-- The standard Shadow hit: a cold star, a dark puff that blooms out, cold streak sparks, a faint violet glow,
-- wisps curling away. opts: el, size (1 = a bolt), dir, victim, budget, sound, normal.
function Void.burst(point: Vector3, opts: any?)
	local o = opts or {}
	local s = o.size or 1
	local budget = o.budget or Kit.budget.new(point, true)
	local normal = o.normal or Vector3.yAxis
	local _, att = Common.anchor(CFrame.lookAt(point, point + normal), 3)
	Kit.starFlash(point, COLD, 6 * s, 2)
	if budget:take("emitters", 1) > 0 then
		Common.burst(att, 2, { -- the violet edge glow behind the darkness (painted glow, quick)
			Texture = Common.Tex.Glow,
			Color = Common.seq(EL.Secondary, EL.Primary),
			Size = Common.nseq({ { 0, 5 * s }, { 1, 8 * s } }),
			Transparency = Common.nseq({ { 0, 0.35 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.22),
			ZOffset = -0.5,
		})
	end
	local n = budget:take("particles", math.floor(9 * s + 0.5))
	if n > 0 and budget:take("emitters", 1) > 0 then
		Common.burst(
			att,
			n,
			Void.smoke({ -- the darkness bursting out, see-through at the edges, slowing fast
				Color = Common.seq(Void.DEEP, Void.MID, Void.EDGE),
				Size = Common.nseq({ { 0, 2 * s }, { 1, 5.5 * s } }),
				Transparency = Common.nseq({ { 0, 0.15 }, { 0.5, 0.4 }, { 1, 1 } }),
				Speed = NumberRange.new(8 * s, 16 * s),
				Drag = 5,
				SpreadAngle = Vector2.new(180, 180),
				Acceleration = Vector3.new(0, 1.5, 0),
				RotSpeed = NumberRange.new(-60, 60),
				Lifetime = NumberRange.new(0.7, 1.1),
			})
		)
	end
	task.delay(0.035, function()
		Kit.sparks(point, math.floor(18 * s + 0.5), {
			color = COLD,
			core = Color3.new(1, 1, 1),
			dir = o.dir,
			spread = if o.dir then 70 else 180,
			speed = { 30 * s, 70 * s },
			life = { 0.15, 0.32 },
			budget = budget,
		})
	end)
	task.delay(0.08, function()
		local w = budget:take("particles", math.floor(10 * s + 0.5))
		if w > 0 and budget:take("emitters", 1) > 0 then
			Common.burst(att, w, Void.specks({ Speed = NumberRange.new(3 * s, 9 * s), Drag = 2 }))
		end
	end)
	if o.victim then
		Void.overlay(o.victim)
	end
	if o.sound then
		Common.sound(o.sound, point)
	end
	return budget
end

-- ===== hit overlay =====

-- violet, not the cold rim: a near-white fill made struck bodies read as white ghosts (review 2026-12-10)
Void.OVERLAY = EL.Primary:Lerp(EL.Secondary, 0.4)

function Void.overlay(body: Model?)
	if body then
		Kit.hitOverlay(body, Void.OVERLAY)
	end
end

-- every body (not the caster) within radius of center flashes
function Void.overlayAround(center: Vector3, radius: number, caster: Instance?)
	for _, body in ipairs(Targets.all()) do
		if body ~= caster then
			local r = Targets.root(body)
			if r and (r.Position - center).Magnitude <= radius then
				Void.overlay(body)
			end
		end
	end
end

-- ===== Blind on a body (others see it; the victim's own screen goes dark: client/ShadowVision.luau) =====

function Void.blind(victim: Model, time: number)
	local head = victim:FindFirstChild("Head") :: BasePart?
	if not head or not head:IsA("BasePart") or time <= 0 then
		return
	end
	if head:FindFirstChild("VoidBlind") then -- already blinded: the timer below just restarts
		local att = head:FindFirstChild("VoidBlind") :: Attachment
		att:SetAttribute("Until", os.clock() + time)
		return
	end
	local att = Instance.new("Attachment")
	att.Name = "VoidBlind"
	att.Position = Vector3.new(0, 0.1, -0.1)
	att:SetAttribute("Until", os.clock() + time)
	att.Parent = head
	-- a band of shadow wrapped over the eyes: dark smoke streaming sideways round the head
	local band = Common.emitter(
		att,
		Void.smoke({
			Color = Common.seq(Void.DEEP, Void.MID),
			LockedToPart = true,
			Size = Common.nseq({ { 0, 0.9 }, { 1, 1.4 } }),
			Transparency = Common.nseq({ { 0, 0.6 }, { 0.3, 0.2 }, { 1, 1 } }),
			Speed = NumberRange.new(1.5, 2.5),
			SpreadAngle = Vector2.new(15, 70),
			EmissionDirection = Enum.NormalId.Right,
			Lifetime = NumberRange.new(0.3, 0.45),
			Rate = 26,
			Squash = NumberSequence.new(-0.6), -- wide and flat: a band, not a ball
		})
	)
	-- wisps curling up off the head, and a few cold glints in the dark
	local wisps = Common.emitter(
		att,
		Void.smoke({
			Color = Common.seq(Void.MID, Void.EDGE),
			Size = Common.nseq({ { 0, 0.4 }, { 1, 1.3 } }),
			Transparency = Common.nseq({ { 0, 1 }, { 0.2, 0.5 }, { 1, 1 } }),
			Speed = NumberRange.new(1.5, 3),
			EmissionDirection = Enum.NormalId.Top,
			SpreadAngle = Vector2.new(30, 30),
			Acceleration = Vector3.new(0, 2, 0),
			Lifetime = NumberRange.new(0.6, 0.9),
			Rate = 8,
		})
	)
	local glints = Common.emitter(att, Void.specks({ Rate = 6, Size = Common.nseq({ { 0, 0.12 }, { 1, 0 } }) }))
	Kit.every(function()
		local untilT = att:GetAttribute("Until") or 0
		if not att.Parent or os.clock() >= untilT then
			for _, e in ipairs({ band, wisps, glints }) do
				e.Enabled = false
			end
			if att.Parent then
				att.Name = "VoidBlindEnding" -- a new Blind makes a new band
			end
			Common.cleanup(att, 1)
			return false
		end
		return true
	end)
end

return Void
