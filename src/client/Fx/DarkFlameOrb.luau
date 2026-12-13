-- Dark Flame Orb look (Epic wave 2, Fire + Shadow + Orb: "slow big ball, explodes on impact, made of Dark Flame"; Long
-- Burn). Server: Forms/Bolt.luau (Look Orb, Explode; option Linger: where it bursts, black fire keeps burning on the
-- ground and re-lights Long Burn on whoever stands in it, Forms/Linger.luau). Colours: Config Elements.DarkFlame;
-- family pieces in Fx/DarkFlameKit.luau. Its own shape (W-038): a slow, swollen sun of black fire, heavy enough that
-- its flames drip off it, bursting into a field of black flames that keeps burning.
--
-- In plain words, phase by phase:
--   charge   (pose "DarkFlameOrb": both hands held apart at the chest, cupping a growing ball, the body leaning back)
--            black fire swells between the palms round a pale violet heart, violet sparks drawn in, black smoke
--            curling off it, the floor under the caster cracking violet.
--   release  (both arms shove it forward) a violet star, a rolling puff of black fire and smoke forward.
--   flight   (slow, big) a ball of black fire on a violet edge, licking and rolling; black flames drip off its
--            underside and fall, thin black smoke trails off it, violet embers shed.
--   impact   it bursts: a violet star, a short world dim (0.12 s, world only), black fire on violet blown out to the
--            blast's radius, a violet ring racing over the floor, streak sparks; everyone in the blast flashes violet.
--   field    (the server's Linger) black flames keep burning over a round patch where it burst for Linger.Duration
--            s: low black fire on violet, embers, thin smoke, violet cracks under it; then it gutters out.
--   hit      black fire licks off the body; it flashes violet (once a second at most).
--
-- Interface: charge (Fx/Charge.luau OWN), muzzle / make / step / stop / late / impact (Fx/Bolt.luau Own), hit (BodyHit).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local FR = require(script.Parent.FireReactions)
local DK = require(script.Parent.DarkFlameKit)
local Targets = require(ReplicatedStorage:WaitForChild("Shared").Modules.Targets)

local DarkFlameOrb = {}

local R = 1.6 -- the ball's radius in flight

-- ===== charge =====

function DarkFlameOrb.charge(data, windUp: number)
	local root = data.caster and (data.caster :: Model):FindFirstChild("HumanoidRootPart") :: BasePart?
	local feet = if root then (FR.ground(root.Position, 8)) else nil
	return DK.charge(data, windUp, { size = 2.4, ground = feet })
end

-- ===== release =====

function DarkFlameOrb.muzzle(origin: Vector3, dir: Vector3, el, data)
	local budget = Kit.budget.new(origin, Kit.isMine(data and data.caster, nil))
	local _, att = Common.anchor(CFrame.lookAt(origin, origin + dir), 1.8)
	Kit.starFlash(origin, el.Primary, 5, 2, { core = el.Core })
	DK.flipBurst(
		att,
		DK.FLAME,
		5,
		DK.black(el, {
			EmissionDirection = Enum.NormalId.Front,
			SpreadAngle = Vector2.new(35, 35),
			Speed = NumberRange.new(8, 14),
			Drag = 5,
			Size = Common.nseq({ { 0, 2 }, { 0.4, 3.4 }, { 1, 4 } }),
			Lifetime = NumberRange.new(0.3, 0.45),
		}),
		{ budget = budget }
	)
	DK.flipBurst(
		att,
		"SmokeRoll",
		3,
		DK.smoke(el, {
			EmissionDirection = Enum.NormalId.Front,
			SpreadAngle = Vector2.new(40, 40),
			Speed = NumberRange.new(4, 8),
			Drag = 3,
			Size = Common.nseq({ { 0, 2 }, { 1, 5 } }),
			Lifetime = NumberRange.new(0.6, 0.9),
		}),
		{ budget = budget }
	)
	Common.sound("OrbCast", origin)
	Common.sound("FlameCast", origin)
	Common.shake(0.12, 0.15, origin, 25)
end

-- ===== flight: the ball of black fire =====

function DarkFlameOrb.make(origin: Vector3, _dir: Vector3, el, data)
	local lod = Kit.budget.lod(origin, Kit.isMine(data and data.caster, nil))
	local core = Common.part({
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * R * 0.45,
		Color = el.Core,
		Material = Enum.Material.Neon,
		Transparency = 0.1,
		CFrame = CFrame.new(origin),
	})
	local att = Instance.new("Attachment")
	att.Parent = core
	local under = Instance.new("Attachment")
	under.Position = Vector3.new(0, -R * 0.7, 0)
	under.Parent = core
	-- the ball: violet fire on the edge, black fire over it, both locked so it stays round
	Common.emitter(
		att,
		DK.violet(el, {
			LockedToPart = true,
			Rate = 50,
			Shape = Enum.ParticleEmitterShape.Sphere,
			Size = Common.nseq({ { 0, R * 1.5 }, { 1, R * 1.1 } }),
			Transparency = Common.nseq({ { 0, 0.1 }, { 0.6, 0.3 }, { 1, 1 } }),
			Speed = NumberRange.new(0.3, 1),
			RotSpeed = NumberRange.new(-200, 200),
			Lifetime = NumberRange.new(0.18, 0.26),
		})
	)
	Common.emitter(
		att,
		DK.black(el, {
			LockedToPart = true,
			Rate = 50,
			Shape = Enum.ParticleEmitterShape.Sphere,
			Size = Common.nseq({ { 0, R * 1.25 }, { 1, R * 0.9 } }),
			Transparency = Common.nseq({ { 0, 0.05 }, { 0.6, 0.2 }, { 1, 1 } }),
			Speed = NumberRange.new(0.3, 1),
			RotSpeed = NumberRange.new(-200, 200),
			Lifetime = NumberRange.new(0.18, 0.26),
			ZOffset = 0.3,
		})
	)
	-- flames licking up off it into the air (left behind), thin smoke
	Common.emitter(
		att,
		DK.black(el, {
			Rate = 26 * math.max(lod, 0.5),
			Shape = Enum.ParticleEmitterShape.Sphere,
			EmissionDirection = Enum.NormalId.Top,
			Speed = NumberRange.new(1, 3),
			Acceleration = Vector3.new(0, 6, 0),
			Size = Common.nseq({ { 0, R * 0.9 }, { 1, 0.3 } }),
			Lifetime = NumberRange.new(0.3, 0.45),
		})
	)
	if lod > 0.3 then
		Common.emitter(
			att,
			DK.smoke(el, {
				Rate = 16,
				Speed = NumberRange.new(0.3, 1),
				Acceleration = Vector3.new(0, 3, 0),
				Size = Common.nseq({ { 0, R * 1.4 }, { 1, R * 3 } }),
				Lifetime = NumberRange.new(0.8, 1.2),
				ZOffset = -1,
			})
		)
	end
	-- black fire dripping off its underside and falling
	Common.emitter(
		under,
		DK.black(el, {
			Rate = 10 * math.max(lod, 0.5),
			EmissionDirection = Enum.NormalId.Bottom,
			SpreadAngle = Vector2.new(25, 25),
			Speed = NumberRange.new(2, 4),
			Acceleration = Vector3.new(0, -30, 0),
			Size = Common.nseq({ { 0, 0.6 }, { 1, 0.15 } }),
			Lifetime = NumberRange.new(0.35, 0.5),
		})
	)
	Common.emitter(
		att,
		DK.embers(el, { Rate = 22 * lod, Speed = NumberRange.new(1, 3), Lifetime = NumberRange.new(0.6, 1) })
	)
	if lod > 0.3 then
		Common.light(core, el.Light, 12, 1.2)
	end
	return core
end

function DarkFlameOrb.step(entry, pos: Vector3, _dir: Vector3, _dt: number)
	local t = os.clock()
	entry.core.CFrame = CFrame.new(pos) * CFrame.Angles(t * 1.3, t * 2.1, 0)
	entry.core.Size = Vector3.one * R * 0.45 * (1 + math.sin(t * 19) * 0.1)
end

function DarkFlameOrb.stop(entry, _data)
	entry.core.Transparency = 1
	for _, d in ipairs(entry.core:GetDescendants()) do
		if d:IsA("PointLight") then
			d.Enabled = false
		end
	end
	Common.cleanup(entry.core, 1)
end

-- ===== impact: it bursts, then the field of black flames =====

function DarkFlameOrb.late(entry, data)
	if data.victim and not (entry and entry.overlaid) then
		if entry then
			entry.overlaid = true
		end
		FR.overlay(data.victim, Common.element(data.spell).Primary)
	end
end

function DarkFlameOrb.impact(data, el, _entry)
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local mine = Kit.isMine(data.caster, data.victim)
	local budget = Kit.budget.new(point, mine)
	local spell = Common.Config.Spells.List[data.spell]
	local radius = (spell and spell.Explode and spell.Explode.Radius) or 10
	local g, gn = FR.ground(point, 10)
	if data.fizzle then
		-- (ran out of range: it still bursts, the server explodes it there too)
		point = point + normal * 0.5
	end

	-- frame 1: a violet star, a short world-only dim, black fire on violet blown out to the radius
	Kit.stage({ from = point, hold = 0.12, worldOnly = true, tint = el.Light, world = 0.22 })
	DK.burst(point, normal, el, budget, { size = 1.5, ring = false })
	local _, att = Common.anchor(CFrame.lookAt(point + normal, point + normal * 2), 3)
	local b2 = Kit.budget.new(point, mine)
	DK.flipBurst(
		att,
		DK.FLAME,
		8,
		DK.black(el, {
			EmissionDirection = Enum.NormalId.Front,
			SpreadAngle = Vector2.new(95, 95),
			Speed = NumberRange.new(radius * 0.9, radius * 1.4),
			Drag = 5,
			Acceleration = Vector3.new(0, 5, 0),
			Size = Common.nseq({ { 0, 2.5 }, { 0.4, 4.5 }, { 1, 5.5 } }),
			Lifetime = NumberRange.new(0.5, 0.65),
			ZOffset = 0.3,
		}),
		{ budget = b2 }
	)
	DK.flipBurst(
		att,
		DK.FLAME,
		8,
		DK.violet(el, {
			EmissionDirection = Enum.NormalId.Front,
			SpreadAngle = Vector2.new(95, 95),
			Speed = NumberRange.new(radius * 0.9, radius * 1.4),
			Drag = 5,
			Acceleration = Vector3.new(0, 5, 0),
			Size = Common.nseq({ { 0, 3 }, { 0.4, 5.5 }, { 1, 6.5 } }),
			Lifetime = NumberRange.new(0.5, 0.65),
		}),
		{ budget = b2 }
	)
	-- everyone in the blast flashes violet (the server hit them)
	for _, body in ipairs(Targets.all()) do
		local r = body ~= data.caster and Targets.root(body)
		if r and (r.Position - point).Magnitude <= radius + 1.5 then
			FR.overlay(body, el.Primary)
		end
	end
	Common.sound("OrbImpact", point)
	Common.sound("FlameCast", point)
	Common.shake(if mine then 0.45 else 0.25, 0.3, point, 45)
	task.delay(0.06, function()
		Mesh.play("RingThin", {
			cf = Mesh.up(g + gn * 0.15, gn),
			scale = Vector3.new(radius * 0.15, 4, radius * 0.15),
			grow = Vector3.new(6.5, 0.15, 6.5),
			time = 0.35,
			hold = 0.08,
			color = el.Primary,
			alpha = { 0.1, 1 },
			dark = el.Dark,
		})
	end)

	-- the field: black flames keep burning over a round patch (the server's Linger)
	local l = spell and spell.Linger
	if l then
		task.delay(0.15, function()
			DarkFlameOrb.field(data, g, gn, l.Radius, l.Duration, el, mine)
		end)
	end
end

function DarkFlameOrb.field(_data, g: Vector3, gn: Vector3, r: number, life: number, el, mine: boolean)
	local budget = Kit.budget.new(g, mine)
	local lod = budget.lod
	local pad = Common.part({
		Size = Vector3.new(r * 1.8, 0.4, r * 1.8),
		CFrame = Mesh.up(g + gn * 0.4, gn),
		Transparency = 1,
	})
	Common.cleanup(pad, life + 3)
	local fire = DK.burnOn(pad, el, { size = 1.9, rate = r * r * 0.9, lod = lod, disc = true })
	budget:take("emitters", #fire.emitters)
	-- violet cracks under it, cooling to black by the end
	DK.scorch(g, gn, r * 1.6, el, budget, life)
	for _ = 1, if lod >= 0.75 then 3 else 1 do
		local a = math.random() * math.pi * 2
		local p = g + Vector3.new(math.cos(a), 0, math.sin(a)) * r * (0.3 + math.random() * 0.4)
		DK.mark(p, gn, 3 + math.random() * 2, { el = el, coolTime = life, dark = el.Dark })
	end
	Kit.floorLight(g, el.Light, r * 1.6, 1.2, life, { budget = budget })
	Common.sound("FlameCast", g)
	-- it gutters out at the end: smaller, then gone in a breath of smoke
	task.delay(life * 0.75, function()
		fire.scale(0.6)
	end)
	task.delay(life, function()
		fire.stop()
		DK.flipBurst(
			g + gn,
			"SmokeRoll",
			4,
			DK.smoke(el, {
				Shape = Enum.ParticleEmitterShape.Sphere,
				Speed = NumberRange.new(2, 4),
				SpreadAngle = Vector2.new(180, 20),
				Acceleration = Vector3.new(0, 3, 0),
				Size = Common.nseq({ { 0, 2 }, { 1, 5 } }),
				Lifetime = NumberRange.new(1, 1.4),
			}),
			{ lod = lod }
		)
	end)
end

-- ===== a struck body =====

function DarkFlameOrb.hit(point: Vector3, el, data)
	DK.hit(point, el, data, 1.2)
end

return DarkFlameOrb
