-- Plasma Orb look (Epic wave 1, Fire + Lightning + Orb: "slow big ball, explodes on impact, made of Plasma"; Burn,
-- Shock). Server: Forms/Bolt.luau (Look Orb, Explode, option Zap: arcs leap from the orb to the nearest body in
-- reach as it flies; client "OrbZap" routed here by Fx/init.luau). Brief: Docs/VfxReference/EPIC_WAVES_BRIEF.md.
-- Plasma's palette and pieces (Fx/PlasmaKit.luau), its own shape: the Rare Plasma is a palm-sized crackling ball;
-- Plasma Orb is a slow, heavy sun of plasma held between both hands, wrapped in a see-through cage of arcs that
-- lashes out at anyone it rolls past.
--
-- In plain words, phase by phase:
--   charge   (pose "PlasmaOrb": both palms facing each other at the chest, pulled apart as the ball swells) a
--            ball of plasma grows between the palms, arcs snapping from it to both hands, current crawling up
--            both arms, sparks sucked in, soot curling off it; the floor light grows.
--   release  (a two-handed shove) an amber star, two thin rings punched forward, a cone of fire and sparks, a
--            soot puff.
--   flight   a big slow globe: white-hot heart, spinning filaments, an amber fire skin, a see-through plasma
--            shell and a cage of arcs turning round it (both Transparency >= 0.6), arcs snapping off it every few
--            frames, fire tongues and soot trailing, sparks dropping; low over the ground it scorches a line.
--   zap      (the new behaviour, server Zap) a thick forked arc lashes from the orb to a body near it (re-struck
--            once), the body bursts into a lick of flame and flashes amber.
--   impact   (radius Explode.Radius) a big plasma blast with its collapse and second pop (PlasmaKit.blast), a
--            short world dim, a flat electric ring, a star scorch with cooling cracks and embers.
--   hit      a struck body: arcs crawl over it with a lick of flame; it flashes amber (once a second).
--
-- Interface: charge (Fx/Charge.luau OWN), muzzle / make / step / stop / impact / late (Fx/Bolt.luau Own), zap
-- (OrbZap), hit (BodyHit).

local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local FR = require(script.Parent.FireReactions)
local Shock = require(script.Parent.Shock)
local PK = require(script.Parent.PlasmaKit)

local PlasmaOrb = {}

local randomUnit = PK.randomUnit
local R = 1.3 -- the flying globe's radius (studs)

local function between(char: Model, spellId: string): Vector3?
	local r = FR.palm(char, spellId, 0.1)
	local l = FR.leftPalm(char, 0.1)
	if r and l then
		return (r + l) / 2
	end
	return r
end

-- ===== charge: the ball swelling between the palms =====

function PlasmaOrb.charge(data, windUp: number)
	local char: Model = data.caster
	return PK.palmCharge(data, windUp, {
		point = function()
			return between(char, data.spell)
		end,
		r0 = 0.2,
		r1 = 0.85,
		hands = { "RightHand", "LeftHand" },
		arms = { "Right", "Left" },
	})
end

-- ===== release =====

function PlasmaOrb.muzzle(origin: Vector3, dir: Vector3, el, data)
	local lod = Kit.budget.lod(origin, Kit.isMine(data and data.caster, nil))
	local _, att = Common.anchor(CFrame.lookAt(origin, origin + dir), 1.5)
	Kit.starFlash(origin, el.Secondary, 4.5, 2)
	for i = 0, 1 do
		task.delay(i * 0.04, function()
			Mesh.play("RingThin", {
				cf = Mesh.up(origin + dir * (0.8 + i * 1.8), dir),
				scale = Vector3.new(0.6 + i * 0.3, 3, 0.6 + i * 0.3),
				grow = Vector3.new(2.6, 0.2, 2.6),
				time = 0.16,
				hold = 0,
				color = if i == 0 then el.Core else el.Secondary,
				alpha = { 0, 1 },
			})
		end)
	end
	Kit.sparks(att, 20, { el = el, dir = dir, spread = 30, speed = { 40, 70 }, life = { 0.1, 0.22 }, lod = lod })
	Common.burst(
		att,
		Kit.budget.count(5, lod),
		FR.burst({
			Color = Common.seq(el.Secondary, el.Primary),
			EmissionDirection = Enum.NormalId.Front,
			SpreadAngle = Vector2.new(22, 22),
			Speed = NumberRange.new(14, 24),
			Drag = 7,
			Size = Common.nseq({ { 0, 1.6 }, { 1, 3 } }),
			Transparency = Common.nseq({ { 0, 0 }, { 0.6, 0.3 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.22, 0.3),
			LightEmission = 0.45,
		})
	)
	Common.burst(
		att,
		Kit.budget.count(3, lod),
		FR.smoke(el.Dark, {
			Speed = NumberRange.new(1, 3),
			Acceleration = Vector3.new(0, 4, 0),
			Size = Common.nseq({ { 0, 0.9 }, { 1, 2.6 } }),
			Transparency = Common.nseq({ { 0, 0.35 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.5, 0.7),
		})
	)
	if data and data.caster then
		Shock.armArc(data.caster, "Right")
		Shock.armArc(data.caster, "Left")
	end
	Common.sound("OrbCast", origin)
	Common.sound("ZapStrike", origin)
end

-- ===== flight =====

local globes: { [BasePart]: any } = setmetatable({}, { __mode = "k" }) :: any

function PlasmaOrb.make(origin: Vector3, _dir: Vector3, el, data)
	local lod = Kit.budget.lod(origin, Kit.isMine(data and data.caster, nil))
	local g = PK.globe(origin, R, el, { flame = 60 })
	local heart = g.heart
	-- a see-through plasma shell and a cage of arcs turning round it (never solid: Transparency >= 0.6)
	local shell = Mesh.clone("PlasmaShell", {
		Size = Vector3.one * R * 2.6,
		CFrame = CFrame.new(origin),
		Material = Enum.Material.Neon,
		Color = el.Primary,
		Transparency = 0.72,
		Parent = heart,
	})
	local cage = Mesh.clone("ArcCage", {
		Size = Vector3.one * R * 2.9,
		CFrame = CFrame.new(origin),
		Material = Enum.Material.Neon,
		Color = el.Secondary,
		Transparency = 0.6,
		Parent = heart,
	})
	local back = Instance.new("Attachment")
	back.Parent = heart
	-- fire tongues and soot trailing, sparks dropping
	Common.emitter(
		back,
		FR.flame({
			Color = Common.seq(el.Secondary, el.Primary),
			Rate = 60 * math.max(lod, 0.5),
			Speed = NumberRange.new(1, 3),
			SpreadAngle = Vector2.new(180, 180),
			Size = Common.nseq({ { 0, R * 1.6 }, { 0.5, R * 1.3 }, { 1, 0.3 } }),
			Transparency = Common.nseq({ { 0, 0.1 }, { 0.6, 0.35 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.35, 0.5),
			Acceleration = Vector3.new(0, 4, 0),
			LightEmission = 0.4,
		})
	)
	if lod > 0.3 then
		Common.emitter(
			back,
			FR.smoke(el.Dark, {
				Rate = 18,
				Speed = NumberRange.new(0.5, 1.5),
				Acceleration = Vector3.new(0, 3, 0),
				Size = Common.nseq({ { 0, 1.2 }, { 1, 3.4 } }),
				Transparency = Common.nseq({ { 0, 1 }, { 0.15, 0.55 }, { 1, 1 } }),
				Lifetime = NumberRange.new(0.7, 1),
			})
		)
	end
	Common.emitter(
		g.att,
		FR.streaks(Common.seq(el.Core, el.Secondary, el.Primary), {
			Rate = 30 * lod,
			Speed = NumberRange.new(6, 14),
			SpreadAngle = Vector2.new(180, 180),
			Drag = 4,
			Acceleration = Vector3.new(0, -25, 0),
			Lifetime = NumberRange.new(0.2, 0.35),
		})
	)
	local light = if lod > 0.3 then Common.light(heart, el.Light, 14, 1.2) else nil
	globes[heart] = { g = g, shell = shell, cage = cage, light = light, lod = lod }
	return heart
end

local GROUND = RaycastParams.new()
GROUND.FilterType = Enum.RaycastFilterType.Exclude

function PlasmaOrb.step(entry, pos: Vector3, _dir: Vector3, _dt: number)
	local s = globes[entry.core]
	if not s then
		return
	end
	local el = entry.el
	local t = os.clock()
	s.g:place(pos, R)
	if s.shell then
		s.shell.CFrame = CFrame.new(pos) * CFrame.Angles(t * 1.3, t * 2.1, 0)
	end
	if s.cage then
		s.cage.CFrame = CFrame.new(pos) * CFrame.Angles(0, -t * 3, t * 0.7)
		s.cage.Transparency = 0.6 + math.random() * 0.2
	end
	if s.light then
		s.light.Brightness = 0.9 + math.random() * 0.6
	end
	-- arcs snapping off the globe
	if t >= (entry.nextArc or 0) then
		entry.nextArc = t + 0.05 + math.random() * 0.04
		local out = randomUnit()
		PK.crackle(
			pos + out * R * 0.8,
			pos + out * (R * 2.2 + math.random() * 1.6) + randomUnit() * 0.6,
			el,
			0.07,
			0.07
		)
	end
	-- low over the ground: a scorched line and arcs licking down to it
	if t >= (entry.nextGround or 0) then
		entry.nextGround = t + 0.12
		GROUND.FilterDescendantsInstances = { entry.caster, Common.Folder }
		local hit = workspace:Raycast(pos, Vector3.new(0, -8, 0), GROUND)
		if hit and s.lod >= 0.5 then
			if math.random() < 0.6 then
				PK.arc(pos - Vector3.yAxis * R * 0.6, hit.Position, el, 0.3, 0.1)
			end
			Shock.burn(hit.Position, hit.Normal, 2 + math.random(), el, { cool = 0.5, life = 2 })
		end
	end
end

function PlasmaOrb.stop(entry, _data)
	local s = globes[entry.core]
	globes[entry.core] = nil
	if s then
		s.g:off()
	else
		entry.core.Transparency = 1
		Common.cleanup(entry.core, 1)
	end
end

-- ===== the new behaviour: an arc lashes out from the orb (server Zap, "OrbZap") =====

function PlasmaOrb.zap(data)
	local victim: Model? = data.victim
	local from: Vector3 = data.from
	if not victim or not from then
		return
	end
	local torso = Shock.torsoOf(victim)
	if not torso then
		return
	end
	local el = Common.element(data.spell)
	local to = torso.Position
	local a = from + (to - from).Unit * R
	PK.arc(a, to, el, 0.6, 0.14)
	task.delay(0.05, function() -- re-struck down a new path, like real lightning
		if torso.Parent then
			PK.arc(a, torso.Position, el, 0.4, 0.1)
		end
	end)
	Kit.starFlash(a, el.Secondary, 2.8, 2, { pop = false, streak = false })
	Shock.spark(to, 1.8, 2, el.Secondary)
	PK.body(victim, to, el)
	Common.sound("ZapStrike", to)
end

-- ===== impact: the big blast =====

function PlasmaOrb.late(entry, data)
	if data.victim and not (entry and entry.overlaid) then
		if entry then
			entry.overlaid = true
		end
		FR.overlay(data.victim, Common.element(data.spell).Primary)
	end
end

function PlasmaOrb.impact(data, el, entry)
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local _, spell = Common.element(data.spell)
	local radius = (spell and spell.Explode and spell.Explode.Radius) or 11
	local mine = Kit.isMine(data.caster, data.victim)
	if data.fizzle then -- spent at the end of its range: it still bursts (Explode), a little smaller
		PK.blast(point, normal, el, { radius = radius, size = 1.1, mine = mine, second = true })
		return
	end
	PK.blast(point, normal, el, { radius = radius, size = 1.35, mine = mine, second = true, dim = true, shake = 0.45 })
	Shock.ring(point + normal * 0.15, normal, 1.5, radius, 0.3, { rim = el.Secondary })
	PlasmaOrb.late(entry or {}, data)
end

-- ===== a struck body =====

function PlasmaOrb.hit(point: Vector3, el, data)
	PK.body(data and data.victim, point, el)
end

return PlasmaOrb
