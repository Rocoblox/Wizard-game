-- Plasma Rain look (Epic wave 1, Fire + Lightning + Rain: "falls on the aimed spot after a warning, made of Plasma";
-- Burn, Shock). Server: Forms/Rain.luau ("RainCast": the circle, the drop spots, warning, gap, fall) with option
-- Linger (Forms/Linger.luau: after the last drop the circle stays a burning field). Brief:
-- Docs/VfxReference/EPIC_WAVES_BRIEF.md. Plasma's palette and pieces (Fx/PlasmaKit.luau), its own shape: a knot of
-- plasma hung in the sky over the spot that rains globes of plasma, and the ground left crackling under it.
--
-- In plain words, phase by phase:
--   charge   (pose "PlasmaRain": both hands raised over the head, palms up, then flung at the sky) a plasma ball
--            swells between the raised palms, arcs snapping to both hands, current crawling up both arms.
--   warning  a streak of plasma shoots up from the hands; high over the aimed circle a knot of plasma swells,
--            crackling, arcs flickering inside it; on the ground the circle is marked by a faint amber ring with
--            arcs running round its edge and a warm glow; now and then a thin arc licks down from the knot.
--   drops    globes of plasma fall one after another from the knot onto their spots (each with a white-hot
--            streak), and each bursts in a small plasma blast with forks and a star scorch.
--   field    (the new behaviour, Linger.Duration s) the circle stays scorched and alive: arcs crawl over the
--            ground, small flames lick up, embers and soot rise, the ring glows; then it cools and fades. The
--            knot shrinks into the field as the last drop falls.
--   hit      a struck body: arcs crawl over it with a lick of flame; it flashes amber (once a second).
--
-- Interface: PlasmaRain.charge(data, windUp) (Fx/Charge.luau OWN), cast(data) (Fx/Rain.luau Own), hit (BodyHit).

local Common = require(script.Parent.Common)
local Ground = require(script.Parent.Ground)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local FR = require(script.Parent.FireReactions)
local Shock = require(script.Parent.Shock)
local PK = require(script.Parent.PlasmaKit)

local PlasmaRain = {}

local randomUnit = PK.randomUnit
local KNOT_UP = 22 -- studs the knot hangs over the circle

local function overHead(char: Model, spellId: string): Vector3?
	local r = FR.palm(char, spellId, 0.2)
	local l = FR.leftPalm(char, 0.2)
	if r and l then
		return (r + l) / 2 + Vector3.new(0, 0.6, 0)
	end
	return r
end

-- ===== charge =====

function PlasmaRain.charge(data, windUp: number)
	local char: Model = data.caster
	return PK.palmCharge(data, windUp, {
		point = function()
			return overHead(char, data.spell)
		end,
		r0 = 0.2,
		r1 = 0.7,
		hands = { "RightHand", "LeftHand" },
		arms = { "Right", "Left" },
	})
end

-- ===== the cast =====

function PlasmaRain.cast(data)
	local el, spell = Common.element(data.spell)
	local point: Vector3 = data.point
	local r: number = spell.Radius
	local warning: number = data.warning or spell.Warning
	local gap: number = data.gap or spell.DropGap
	local fall: number = data.fall or spell.FallTime
	local drops: { Vector3 } = data.drops or {}
	local linger = spell.Linger
	local lingerTime: number = if linger then linger.Duration else 0
	local budget = Kit.budget.new(point, Kit.isMine(data.caster))
	local lod = budget.lod
	local ground = Ground.find(point + Vector3.yAxis * 2, Vector3.yAxis, 8)
	local base = if ground then ground.position else point
	local n = if ground then ground.normal else Vector3.yAxis
	local knotAt = base + Vector3.yAxis * KNOT_UP
	local rainEnd = warning + math.max(#drops - 1, 0) * gap + fall
	local fieldEnd = rainEnd + lingerTime
	local t0 = os.clock()
	Common.sound("RainWarn", base)

	-- 1. a streak of plasma flung up from the hands to where the knot will be
	local root = data.caster and (data.caster :: Model):FindFirstChild("HumanoidRootPart") :: BasePart?
	local from = (data.caster and overHead(data.caster, data.spell)) or (root and root.Position) or base
	PK.arc(from, knotAt, el, 0.5, 0.18)
	Kit.starFlash(from, el.Core, 3.5, 2, { pop = false, streak = false })
	Common.sound("ZapStrike", from)

	-- 2. the knot swelling over the circle
	local knot = PK.globe(knotAt, 0.4, el, { flame = 70 })
	local knotLight = Common.light(knot.heart, el.Light, 30, 1.2)
	local soot = if lod > 0.3
		then Common.emitter(
			knot.att,
			FR.smoke(el.Dark, {
				Rate = 12,
				SpreadAngle = Vector2.new(180, 180),
				Speed = NumberRange.new(1, 3),
				Size = Common.nseq({ { 0, 3 }, { 1, 7 } }),
				Transparency = Common.nseq({ { 0, 1 }, { 0.2, 0.65 }, { 1, 1 } }),
				Lifetime = NumberRange.new(1, 1.4),
			})
		)
		else nil

	-- 3. the circle on the ground: a faint amber ring, a warm glow
	local ring = Mesh.clone("RingThin", { Material = Enum.Material.Neon, Color = el.Primary, Transparency = 1 })
	if ring then
		local s = ring.Size
		ring.Size = Vector3.new(s.X * r, s.Y * 2, s.Z * r)
		ring.CFrame = Mesh.up(base + n * 0.08, n)
		Common.cleanup(ring, fieldEnd + 1.5)
	end
	local floor = Kit.floorLight(base, el.Light, r * 1.6, 1.4, fieldEnd + 0.6, { grow = warning, budget = budget })

	-- 4. the field's own emitters (off until the rain ends)
	local fieldHolder = Common.part({
		Size = Vector3.new(r * 1.6, 0.2, r * 1.6),
		CFrame = Mesh.up(base + n * 0.3, n),
		Transparency = 1,
	})
	Common.cleanup(fieldHolder, fieldEnd + 3)
	local fAtt = Instance.new("Attachment")
	fAtt.Parent = fieldHolder
	local fieldFlame = Common.emitter(
		fAtt,
		FR.flame({
			Enabled = false,
			Shape = Enum.ParticleEmitterShape.Box,
			Color = Common.seq(el.Secondary, el.Primary),
			Rate = 20 * math.max(lod, 0.4),
			EmissionDirection = Enum.NormalId.Top,
			Speed = NumberRange.new(2, 5),
			Size = Common.nseq({ { 0, 1 }, { 0.5, 1.6 }, { 1, 0.3 } }),
			Transparency = Common.nseq({ { 0, 0.2 }, { 0.6, 0.4 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.4, 0.6),
			LightEmission = 0.4,
		})
	)
	local fieldEmbers = Common.emitter(
		fAtt,
		FR.embers(el, {
			Enabled = false,
			Shape = Enum.ParticleEmitterShape.Box,
			Rate = 18 * lod,
			EmissionDirection = Enum.NormalId.Top,
			Speed = NumberRange.new(2, 5),
			Acceleration = Vector3.new(0, 2, 0),
			Lifetime = NumberRange.new(1, 1.6),
		})
	)
	local fieldSoot = if lod > 0.3
		then Common.emitter(
			fAtt,
			FR.smoke(el.Dark, {
				Enabled = false,
				Shape = Enum.ParticleEmitterShape.Box,
				Rate = 5,
				EmissionDirection = Enum.NormalId.Top,
				Speed = NumberRange.new(1, 3),
				Acceleration = Vector3.new(0, 3, 0),
				Size = Common.nseq({ { 0, 2 }, { 1, 5 } }),
				Transparency = Common.nseq({ { 0, 1 }, { 0.2, 0.7 }, { 1, 1 } }),
				Lifetime = NumberRange.new(1.2, 1.6),
			})
		)
		else nil
	budget:take("emitters", 4)

	-- the warning and the field, frame by frame
	local nextEdge, nextLick, nextField = 0, 0.2, 0
	local fieldOn = false
	Kit.every(function()
		local t = os.clock() - t0
		if t > fieldEnd + 0.1 then
			return false
		end
		-- the knot: swells through the warning, holds while it rains, shrinks away after the last drop
		local kr
		if t < warning then
			kr = 0.4 + 1.6 * math.min(t / warning, 1)
		elseif t < rainEnd then
			kr = 2
		else
			kr = math.max(2 * (1 - (t - rainEnd) / 0.35), 0)
		end
		if kr > 0.05 then
			knot:place(knotAt + randomUnit() * 0.08, kr)
			if math.random() < 0.35 then
				PK.crackle(knotAt + randomUnit() * kr * 0.5, knotAt + randomUnit() * kr * 1.4, el, 0.08, 0.06)
			end
		elseif knot.heart.Transparency < 1 then
			knot:off()
			if knotLight then
				knotLight.Enabled = false
			end
			if soot then
				soot.Enabled = false
			end
		end
		if ring then
			local k = math.min(t / math.max(warning * 0.5, 0.1), 1)
			ring.Transparency = 1 - 0.35 * k + 0.08 * math.sin(t * 14)
			if t > fieldEnd - 0.6 then
				ring.Transparency = math.max(ring.Transparency, 0.65 + (t - (fieldEnd - 0.6)) / 0.6 * 0.35)
			end
		end
		-- arcs running round the circle's edge (the warning)
		if t < rainEnd and t >= nextEdge then
			nextEdge = t + 0.09
			PK.groundArcs(base + n * 0.05, r, el, 1, { rim = true, width = 0.25 })
		end
		-- a thin arc licking down from the knot now and then
		if t < warning and t >= nextLick then
			nextLick = t + 0.25 + math.random() * 0.2
			local a = math.random() * math.pi * 2
			local to = base + Vector3.new(math.cos(a), 0.2, math.sin(a)) * r * math.sqrt(math.random())
			PK.arc(knotAt, to, el, 0.25, 0.09)
		end
		-- the field after the rain (the new behaviour): arcs crawling, flames, embers, soot
		if linger and t >= rainEnd then
			if not fieldOn then
				fieldOn = true
				fieldFlame.Enabled = true
				fieldEmbers.Enabled = true
				if fieldSoot then
					fieldSoot.Enabled = true
				end
				for _ = 1, if lod >= 0.5 then 5 else 2 do
					local a = math.random() * math.pi * 2
					local p = base + Vector3.new(math.cos(a), 0, math.sin(a)) * r * 0.8 * math.sqrt(math.random())
					Shock.burn(
						p + n,
						n,
						3 + math.random() * 2,
						el,
						{ cool = lingerTime * 0.8, life = lingerTime + 1.5 }
					)
				end
			end
			if t >= nextField then
				nextField = t + (if lod >= 0.5 then 0.08 else 0.16)
				PK.groundArcs(base + n * 0.05, r * 0.95, el, 1, { width = 0.28 })
			end
			if t > fieldEnd - 0.5 then
				fieldFlame.Enabled = false
				fieldEmbers.Enabled = false
				if fieldSoot then
					fieldSoot.Enabled = false
				end
			end
		end
		return true
	end)
	task.delay(fieldEnd + 0.2, function()
		if knot.heart.Transparency < 1 then
			knot:off()
		end
		if floor then
			Kit.fade(floor, 0.4)
		end
	end)

	-- 5. the drops: globes of plasma falling from the knot onto their spots
	for i, at in ipairs(drops) do
		local start = warning + (i - 1) * gap
		task.delay(start, function()
			local g = Ground.find(at + Vector3.yAxis * 3, Vector3.yAxis, 10)
			local land = if g then g.position else at
			local ln = if g then g.normal else Vector3.yAxis
			local top = knotAt + randomUnit() * 1.2
			local globe = PK.globe(top, 0.55, el, { flame = 40, glow = true })
			local a0 = Instance.new("Attachment")
			a0.Position = Vector3.new(0, 0.3, 0)
			a0.Parent = globe.heart
			local a1 = Instance.new("Attachment")
			a1.Position = Vector3.new(0, -0.3, 0)
			a1.Parent = globe.heart
			local trail = Instance.new("Trail")
			trail.Attachment0 = a0
			trail.Attachment1 = a1
			trail.Lifetime = 0.12
			trail.FaceCamera = true
			trail.LightEmission = 1
			trail.Color = Common.seq(el.Core, el.Secondary, el.Primary)
			trail.Transparency = Common.nseq({ { 0, 0 }, { 1, 1 } })
			trail.WidthScale = Common.nseq({ { 0, 1.6 }, { 1, 0.2 } })
			trail.Parent = globe.heart
			Kit.starFlash(top, el.Secondary, 2.5, 2, { pop = false, streak = false })
			local f0 = os.clock()
			Kit.every(function()
				local k = math.clamp((os.clock() - f0) / math.max(fall, 0.05), 0, 1)
				globe:place(top:Lerp(land + ln * 0.6, k * k), 0.55)
				if k >= 1 then
					globe:off()
					PK.blast(land, ln, el, {
						radius = spell.DropRadius or 4,
						size = 0.85,
						budget = budget,
						sound = i % 2 == 1,
						shake = 0.15,
					})
					Common.sound("RainDrop", land)
					return false
				end
				return true
			end)
		end)
	end
end

-- ===== a struck body =====

function PlasmaRain.hit(point: Vector3, el, data)
	PK.body(data and data.victim, point, el)
end

return PlasmaRain
