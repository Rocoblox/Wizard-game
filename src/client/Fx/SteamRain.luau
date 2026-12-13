-- Steam Rain look (Epic wave 1, Fire + Frost + Rain: "Falls on the aimed spot after a warning, made of Steam"; Burn,
-- Blind). Server: Forms/Rain.luau ("RainCast"; option Linger: after the last drop the circle stays a burning steam
-- bank, Forms/Linger.luau). Epic waves brief (Docs/VfxReference/EPIC_WAVES_BRIEF.md). Steam's palette and recipe
-- (Fx/SteamKit.luau), its own shape: a boiling white cloud over the circle, lit orange from inside, that pours down
-- scalding rain: each heavy drop a white-hot gob trailing vapour that bursts into steam where it lands; when the
-- rain stops the steam it made settles over the whole circle as a low scalding fog.
--
-- In plain words, phase by phase:
--   charge   (pose "SteamRain": both hands raised high in front, fire in the right, frost in the left) the Rare
--            Steam's knot of steam swelling between the hands; on the release it is flung straight up into the sky
--            (a white needle) with a hiss.
--   warning  a warm thin ring marks the circle (dark twin outside it); overhead a boiling white cloud rolls in low,
--            its belly flickering orange with heat; wisps of steam start rising off the floor inside the circle and
--            a fine drizzle of droplets begins.
--   rain     the cloud opens: a rain of white-hot streaks over the circle, and each heavy drop (the server's hits)
--            falls as a white-hot gob trailing vapour and bursts where it lands: a small star and heat flash, a puff
--            of steam, jets hissing out along the ground, droplets, a dark wet mark; anyone close flashes the heat
--            orange.
--   end      the rain stops and the cloud thins away; the steam settles over the circle as a low bank of scalding
--            fog (the server's Linger) for Linger.Duration seconds, with the white fog for whoever stands in it.
-- Landing spots and timing come from the server, shared plumbing in Fx/SkyRain.luau. Interface: SteamRain.charge
-- (Charge.luau OWN), SteamRain.cast(data) (Fx/Rain.luau Own), SteamRain.hit(point, el, data) (BodyHit).

local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local Ground = require(script.Parent.Ground)
local SkyRain = require(script.Parent.SkyRain)
local FR = require(script.Parent.FireReactions)
local Steam = require(script.Parent.Steam)
local SK = require(script.Parent.SteamKit)

local SteamRain = {}

local HIGH = 22 -- studs above the circle where the cloud hangs

-- ===== charge =====

function SteamRain.charge(data, windUp: number)
	local h = Steam.charge(data, windUp)
	if not h then
		return nil
	end
	local el = Common.element(data.spell)
	local inner = h.stop
	function h.stop(cancelled: boolean)
		inner(cancelled)
		if cancelled then
			return
		end
		local char: Model? = data.caster
		local p = char and Common.castPoint(char, data.spell)
		if not p then
			return
		end
		SK.jet(p, Vector3.yAxis, el, 1.4, 1)
		SkyRain.skyCall(char, data.spell, el, el.Light, { height = HIGH + 4, width = 0.22 })
		Common.sound("CloudCast", p)
	end
	return h
end

-- ===== the cast =====

function SteamRain.cast(data)
	local R = SkyRain.begin(data)
	local el = R.el
	Common.sound("RainWarn", R.point)
	Common.sound("CloudCast", R.point)
	local edge = SkyRain.edge(R, el.Light, { alpha = 0.3 })

	-- the boiling cloud, and the heat flickering in its belly
	local cloud = SkyRain.deck(
		R,
		HIGH + 2,
		SK.vapour(el, {
			Color = Common.seq(el.Secondary, el.Dark:Lerp(el.Secondary, 0.6)),
			LightInfluence = 0.5,
			Size = Common.nseq({ { 0, R.r * 0.8 }, { 1, R.r * 1.5 } }),
			Transparency = Common.nseq({ { 0, 1 }, { 0.2, 0.2 }, { 0.8, 0.35 }, { 1, 1 } }),
			Speed = NumberRange.new(0.5, 1.5),
			SpreadAngle = Vector2.new(180, 180),
			RotSpeed = NumberRange.new(-20, 20),
			Lifetime = NumberRange.new(1.6, 2),
			Rate = if R.lod >= 0.5 then 20 else 9,
		}),
		2.4
	)
	local belly = SkyRain.deck(R, HIGH, {
		Texture = Common.Tex.Glow,
		Color = Common.seq(el.Light, el.Primary),
		LightEmission = 1,
		Size = Common.nseq({ { 0, R.r * 0.5 }, { 1, R.r * 0.8 } }),
		Transparency = Common.nseq({ { 0, 1 }, { 0.3, 0.7 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.3, 0.5),
		Rate = 6,
		ZOffset = -2,
	}, 1.6)
	-- the drizzle, then the rain of white-hot streaks
	local rain = SkyRain.deck(R, HIGH, {
		Texture = Common.Tex.Square,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Squash = NumberSequence.new(5),
		Color = Common.seq(el.Core, el.Light),
		LightEmission = 0.6,
		LightInfluence = 0.2,
		Size = NumberSequence.new(0.08),
		Transparency = Common.nseq({ { 0, 0.35 }, { 1, 0.5 } }),
		Speed = NumberRange.new(60, 75),
		EmissionDirection = Enum.NormalId.Bottom,
		SpreadAngle = Vector2.new(4, 4),
		Lifetime = NumberRange.new(HIGH / 70, HIGH / 65),
		Rate = 20,
	}, 1.9)
	-- wisps of steam rising off the floor inside the circle
	local floor = Common.part({
		Size = Vector3.new(R.r * 1.7, 0.2, R.r * 1.7),
		CFrame = CFrame.new(R.base + R.up * 0.4),
		Transparency = 1,
	})
	Common.cleanup(floor, R.total + 3)
	local wisps = Common.emitter(
		floor,
		SK.vapour(el, {
			Shape = Enum.ParticleEmitterShape.Box,
			Rate = 6 * math.max(R.lod, 0.5),
			EmissionDirection = Enum.NormalId.Top,
			SpreadAngle = Vector2.new(15, 15),
			Speed = NumberRange.new(1.5, 3),
			Size = Common.nseq({ { 0, 1 }, { 1, 3.5 } }),
			Transparency = Common.nseq({ { 0, 1 }, { 0.25, 0.6 }, { 1, 1 } }),
			Lifetime = NumberRange.new(1, 1.4),
		})
	)
	R.budget:take("emitters", 4)

	local lit = false
	SkyRain.run(R, {
		form = function(i: number)
			if i == 1 then
				Kit.starFlash(R.base + Vector3.new(0, HIGH, 0), el.Light, 5, 2, { pop = false })
			end
		end,
		fall = function(i: number, at: Vector3)
			if i == 1 then -- the cloud opens
				rain.Rate = 160 * math.max(R.lod, 0.3)
				belly.Rate = 12
				Common.sound("FlameCast", R.point)
			end
			-- the heavy drop: a white-hot gob trailing vapour, falling from the cloud onto its spot
			local g = SkyRain.ground(at, 6)
			local from = g.position + Vector3.new((math.random() - 0.5) * 2, HIGH, (math.random() - 0.5) * 2)
			local gob = Common.part({
				Shape = Enum.PartType.Ball,
				Size = Vector3.one * 0.7,
				CFrame = CFrame.new(from),
				Color = el.Core,
				Transparency = 0.1,
			})
			local att = Instance.new("Attachment")
			att.Parent = gob
			Common.emitter(
				att,
				SK.vapour(el, {
					Rate = 40,
					Speed = NumberRange.new(0.5, 1.5),
					SpreadAngle = Vector2.new(180, 180),
					Size = Common.nseq({ { 0, 0.8 }, { 1, 2.4 } }),
					Transparency = Common.nseq({ { 0, 0.4 }, { 1, 1 } }),
					Lifetime = NumberRange.new(0.3, 0.45),
				})
			)
			SK.heatGlow(att, el, 2.2, 12, true)
			SkyRain.slide(gob, from, g.position + g.normal * 0.3, R.fall, 0)
			Common.cleanup(gob, R.fall + 0.05)
		end,
		land = function(i: number, at: Vector3, g)
			local db = SkyRain.dropBudget(R, at)
			local gp, gn = g.position, g.normal
			if not lit then
				lit = true
				Kit.floorLight(R.base, el.Light, R.r * 1.4, 1.2, R.rainTime + 0.3, { budget = R.budget })
			end
			if i % 2 == 1 then
				Common.sound("RainDrop", gp)
			end
			SK.pop(gp + gn * 0.6, gn, el, 3.2, db)
			local a0 = math.random() * math.pi * 2
			for k = 1, (if db.lod >= 0.5 then 3 else 1) do
				local a = a0 + k / 3 * math.pi * 2
				SK.jet(gp + gn * 0.4, (Vector3.new(math.cos(a), 0, math.sin(a)) + gn * 0.2).Unit, el, 0.9, db.lod)
			end
			Ground.scorch(gp, gn, 2.6 + math.random(), 3, 0.55)
			for _, v in ipairs(SkyRain.struck(R, at)) do
				FR.overlay(v, el.Primary)
			end
		end,
		finish = function()
			edge.stop()
			rain.Rate = 0
			belly.Rate = 0
			wisps.Enabled = false
			cloud.Enabled = false
			-- the steam it made settles over the circle (the server's Linger)
			local l = R.spell.Linger
			if l then
				SK.bank(el, R.base, { radius = l.Radius, height = l.Height, duration = l.Duration, budget = R.budget })
			end
		end,
	})
end

-- ===== a struck body =====

function SteamRain.hit(point: Vector3, el, data)
	SK.hit(point, el, data)
end

return SteamRain
