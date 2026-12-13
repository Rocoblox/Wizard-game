-- Lightning Strikes look (Lightning + Rain, Source "RightHand", pose "LightningStrikes"; Phase E 2026-12-10, look
-- rules in Docs/VfxReference/VFX_OVERHAUL_PLAN.md section 1, the fighter reel's two colours: gold = force and impact,
-- blue-white = the current, white-hot at every core, storm-dark next to it). Real forked lightning out of a dark
-- thundercloud, one strike after another.
--
--   charge   current is born in the raised palm (Shock.palm): a spark, a white-hot point in a blue-white halo,
--            arcs crawling up the forearm.
--   release  the hand chops down and a bolt cracks from the palm straight up into the sky (a gold star at the palm).
--   warning  a thin gold ring marks the area (dark twin outside it). A near-black storm cloud boils overhead with
--            sheet lightning flickering inside it (flat forks crawling through it, its belly lighting up). Under
--            each strike spot static crawls over the ground (small gold arcs), and just before the strike faint
--            stepped leaders feel their way down from the cloud while a short streamer reaches up from the ground.
--   strike   the return stroke: a white-hot forked channel from the cloud to the ground at full length at once,
--            re-striking down new paths and thinning (Shock.channel), side forks splitting off it; at the ground a
--            3-frame star, a 3D electric starburst, then (35 ms) the electric splash, (60 ms) gold streak sparks
--            and a jagged shock ring, stones kicked up, a puff of dust, and a Lichtenberg burn that glows, cools
--            gold -> ember and stays dark. Anyone struck flashes storm-yellow with current crawling over them.
--   end      a last flicker in the cloud, then it thins away; the burns stay a moment.
-- Landing spots and timing come from the server (server/Forms/Rain.luau), shared plumbing in Fx/SkyRain.luau.

local Common = require(script.Parent.Common)
local Earth = require(script.Parent.Earth)
local Kit = require(script.Parent.Kit)
local Shock = require(script.Parent.Shock)
local SkyRain = require(script.Parent.SkyRain)

local LightningStrikes = {}

local HIGH = 34 -- studs above the area where the cloud's belly hangs
local STORM = Color3.fromRGB(30, 30, 44) -- the cloud: near-black, a cold blue in it
local DUST = Color3.fromRGB(200, 190, 172)

-- ===== charge =====

function LightningStrikes.charge(data, windUp: number)
	local h = Shock.palm(data.caster, data.spell, windUp, { scale = 1 })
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
		Kit.starFlash(p, el.Primary, 4, 2, { pop = false })
		Shock.bolt(p, p + Vector3.new((math.random() - 0.5) * 3, HIGH + 6, (math.random() - 0.5) * 3), 0.5, 0.16)
		Common.sound("ZapCharge", p)
	end
	return h
end

-- ===== the cast =====

local function randomFlat(): Vector3
	local a = math.random() * math.pi * 2
	return Vector3.new(math.cos(a), 0, math.sin(a))
end

function LightningStrikes.cast(data)
	local R = SkyRain.begin(data)
	local el = R.el
	Common.sound("RainWarn", R.point)
	local edge = SkyRain.edge(R, el.Primary)
	local sky = R.base + Vector3.new(0, HIGH, 0)

	-- the thundercloud: boiling near-black cloud, and its belly lit from inside by the sheet lightning
	local cloud, deckBox = SkyRain.deck(R, HIGH + 2, {
		Texture = Common.Tex.SmokeSim,
		FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4,
		FlipbookMode = Enum.ParticleFlipbookMode.OneShot,
		Color = Common.seq(STORM, el.Dark),
		LightEmission = 0,
		LightInfluence = 0.4,
		Size = Common.nseq({ { 0, R.r * 0.9 }, { 1, R.r * 1.7 } }),
		Transparency = Common.nseq({ { 0, 1 }, { 0.2, 0.12 }, { 0.8, 0.25 }, { 1, 1 } }),
		Speed = NumberRange.new(0.5, 1.5),
		SpreadAngle = Vector2.new(180, 180),
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-30, 30),
		Lifetime = NumberRange.new(1.5, 1.9),
		Rate = if R.lod >= 0.5 then 22 else 10,
	}, 2.6)
	local belly = Instance.new("Attachment")
	belly.Position = Vector3.new(0, -1.5, 0)
	belly.Parent = deckBox
	local flickering = true
	local nextFlicker = 0
	Kit.every(function(_dt, t)
		if not flickering then
			return false
		end
		if t < nextFlicker then
			return true
		end
		nextFlicker = t + 0.08 + math.random() * 0.14
		-- a flat fork crawling through the cloud, and the cloud's belly lighting up for a frame or two
		local a = sky + randomFlat() * R.r * (0.2 + math.random() * 0.8) + Vector3.new(0, 1 + math.random() * 2, 0)
		local b = a + randomFlat() * (4 + math.random() * 7)
		Shock.fork(a, b, 0.35, Shock.ARC, 0.25, 0.08, true)
		if R.lod >= 0.5 and math.random() < 0.5 then
			Common.burst(belly, 1, {
				Texture = Common.Tex.GlowSoft or Common.Tex.Glow,
				Color = ColorSequence.new(Shock.ARC),
				LightEmission = 1,
				Size = NumberSequence.new(R.r * (1.5 + math.random())),
				Transparency = Common.nseq({ { 0, 0.55 }, { 1, 1 } }),
				Speed = NumberRange.new(0.01),
				Lifetime = NumberRange.new(0.08, 0.12),
			})
		end
		return true
	end)

	local lit = false
	SkyRain.run(R, {
		formShare = 0.7,
		form = function(i: number, at: Vector3)
			local g = SkyRain.ground(at, 6)
			local gp = g.position
			-- static crawling over the ground where it will strike, until it does
			local strikeAt = R.warning + (i - 1) * R.gap + R.fall
			local formedAt = (i - 1) / #R.drops * R.warning * 0.7
			local left = strikeAt - formedAt
			Kit.every(function(_dt, t)
				if t >= left then
					return false
				end
				if math.random() < 0.35 then
					local p = gp + randomFlat() * math.random() * R.spell.DropRadius * 0.8 + g.normal * 0.1
					Common.arc(p, p + randomFlat() * (0.8 + math.random() * 1.2), el.Primary, 0.06, 0.06, nil, 3)
				end
				return true
			end)
			Shock.ring(gp, g.normal, R.spell.DropRadius * 0.9, R.spell.DropRadius, 0.25, { alpha = 0.5 })
			-- stepped leaders feeling their way down, and a streamer reaching up to meet them
			task.delay(math.max(left - 0.24, 0), function()
				local top = Vector3.new(gp.X, sky.Y, gp.Z) + randomFlat() * 2
				local p = top
				for k = 1, 3 do
					task.delay((k - 1) * 0.06, function()
						local q = p:Lerp(gp, 0.22) + randomFlat() * 1.5
						Shock.fork(p, q, 0.18, Shock.ARC, 0.55, 0.07)
						p = q
					end)
				end
				task.delay(0.14, function()
					Shock.fork(gp, gp + g.normal * 2.5 + randomFlat() * 0.5, 0.15, Color3.new(1, 1, 1), 0.4, 0.08)
				end)
			end)
		end,
		land = function(_i: number, at: Vector3, g)
			local db = SkyRain.dropBudget(R, at)
			local gp, gn = g.position, g.normal
			local top = Vector3.new(gp.X, sky.Y, gp.Z) + randomFlat() * 2.5
			if not lit then
				lit = true
				Kit.floorLight(R.base, el.Light, 18, 2, R.rainTime + 0.3, { budget = R.budget })
			end
			-- the return stroke and its forks
			local pts =
				Shock.channel(top, gp, { width = 0.9, time = 0.32, every = 0.06, sheath = 1.5, afterglow = 0.3 })
			for _ = 1, if db.lod >= 0.5 then 2 else 1 do
				local from = pts[math.random(2, math.max(2, #pts - 1))] or top:Lerp(gp, 0.5)
				local to = from + randomFlat() * (3 + math.random() * 4) - Vector3.new(0, 3 + math.random() * 5, 0)
				Shock.bolt(from, to, 0.35, 0.12)
			end
			Kit.starFlash(gp + gn * 1.2, el.Primary, 9, 3)
			Shock.spark(gp + gn * 1, 3, 3)
			Common.sound("ZapStrike", gp)
			Common.shake(if R.mine then 0.3 else 0.15, 0.2, gp, 40)
			for _, v in ipairs(SkyRain.struck(R, at)) do
				Shock.hit(v, el)
			end
			task.delay(0.035, function()
				Shock.splash(gp + gn * 0.8, 5, db)
			end)
			task.delay(0.06, function()
				Kit.sparks(gp + gn * 0.5, 26, {
					el = el,
					dir = gn,
					spread = 75,
					speed = { 35, 70 },
					life = { 0.18, 0.4 },
					gravity = 60,
					budget = db,
				})
				Shock.ring(gp, gn, 0.6, 6, 0.3, { dark = el.Dark })
				Earth.debris(gp, gn, 3, { look = g, size = { 0.3, 0.7 }, up = { 18, 30 }, budget = db })
			end)
			Shock.burn(gp, gn, 4.5, el, { cracks = true })
			task.delay(0.1, function()
				Kit.flipBurst(gp + gn * 0.3, "DustBurst", 3, {
					Color = ColorSequence.new(DUST),
					EmissionDirection = Enum.NormalId.Top,
					SpreadAngle = Vector2.new(60, 60),
					Speed = NumberRange.new(3, 6),
					Drag = 2,
					Size = Common.nseq({ { 0, 1.5 }, { 1, 4 } }),
					Transparency = Common.nseq({ { 0, 0.45 }, { 1, 1 } }),
					Lifetime = NumberRange.new(0.6, 0.9),
				}, { budget = db })
			end)
		end,
		finish = function()
			edge.stop()
			task.delay(0.3, function()
				flickering = false
				cloud.Enabled = false
				Shock.fork(sky + randomFlat() * R.r * 0.5, sky + randomFlat() * R.r, 0.4, Shock.ARC, 0.2, 0.1, true)
			end)
		end,
	})
	-- safety: the flicker never outlives the cast
	task.delay(R.total + 2, function()
		flickering = false
	end)
end

return LightningStrikes
