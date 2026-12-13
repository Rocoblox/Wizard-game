-- Storm look (Rare, Lightning + Wind: "a thundercloud that follows the target and strikes", Wizard Combo Spells §4
-- row 14; Shock, Knockback). Server: Forms/Storm.luau (SpellFx "SpellStep" fx "Storm": form, move, strike, fade).
-- Phase C/E look rules; Storm's colours: Config Elements.Storm (steel-blue lightning, pale electric white-blue,
-- slate thundercloud). Different from Lightning Strikes (gold strikes out of a wide sky deck): a small, low, angry
-- cloud that is ALIVE: it spins on its own wind and hunts one person.
--
-- In plain words, phase by phase:
--   charge   (pose "Storm": both hands raised and circling over the head) current crackles between the palms and a
--            whirl of pale wind ribbons spins round the hands, tightening and speeding up.
--   form     a bolt cracks from the hands straight up into the sky (a star at the hands). Over the target a slate
--            thundercloud boils into being with a white flash inside it: dark rolling cloud, a ring of pale wind
--            ribbons spinning under its belly, sheet lightning crawling through it. Under it a thin steel-blue ring
--            on the ground shows where it will strike; it slides along under the cloud.
--   hunt     the cloud drifts after the target (server positions, smoothed). Just before each strike the cloud's
--            belly brightens and stepped leaders feel their way down.
--   strike   the return stroke: a white-hot forked channel from the cloud to the ground at full length at once,
--            re-striking and thinning (Shock.channel) with side forks; at the ground a 3-frame star, a 3D electric
--            starburst, then (35 ms) the electric splash, (60 ms) a gust ring of air blasting outward with dust and
--            steel-blue streak sparks, a jagged shock ring, kicked-up stones, and a Lichtenberg burn that cools and
--            stays. Anyone struck flashes steel-blue with current crawling over them.
--   fade     a last flicker; the wind under it unwinds, the cloud thins away; the burns stay a moment.
--
-- Interface: Storm.charge(data, windUp) (Fx/Charge.luau OWN), Storm.form / move / strike / fade (SpellStep).

local Common = require(script.Parent.Common)
local Earth = require(script.Parent.Earth)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Shock = require(script.Parent.Shock)
local Wind = require(script.Parent.Wind)

local Storm = {}

local WHITE = Color3.new(1, 1, 1)
local CLOUD = Color3.fromRGB(46, 52, 66) -- slate, a cold blue in it
local DUST = Color3.fromRGB(196, 190, 176)

local function randomFlat(): Vector3
	local a = math.random() * math.pi * 2
	return Vector3.new(math.cos(a), 0, math.sin(a))
end

-- ===== charge: current between the raised palms, a whirl of wind round them =====

function Storm.charge(data, windUp: number)
	local char: Model = data.caster
	local el = Common.element(data.spell)
	local h = Shock.palm(char, data.spell, windUp, { scale = 1.1, other = "Left" })
	if not h then
		return nil
	end
	local p0 = Common.castPoint(char, data.spell)
	local lod = Kit.budget.lod(p0, Kit.isMine(char))
	local vortex = Wind.vortex({ n = if lod >= 0.5 then 5 else 3, color = el.Secondary, life = windUp + 1 })
	local t0 = os.clock()
	local done = false
	Kit.every(function()
		if done or not char.Parent then
			return false
		end
		local p = Common.castPoint(char, data.spell)
		if p then
			local k = math.clamp((os.clock() - t0) / math.max(windUp, 0.05), 0, 1)
			vortex.update(p, 2.6 - 1.2 * k, 7 + 9 * k, 1.6, 0)
		end
		return true
	end)
	local inner = h.stop
	function h.stop(cancelled: boolean)
		if done then
			return
		end
		done = true
		vortex.stop()
		inner(cancelled)
	end
	return h
end

-- ===== the cloud =====

type Cloud = {
	holder: BasePart,
	body: ParticleEmitter,
	belly: Attachment,
	vortex: any,
	ring: BasePart?,
	ringDark: BasePart?,
	pos: Vector3,
	want: Vector3,
	height: number,
	radius: number,
	alive: boolean,
	t0: number,
	lod: number,
}
local clouds: { [Instance]: Cloud } = {}

local function groundBelow(pos: Vector3): (Vector3, Vector3)
	local g = Kit.findGround(pos, Vector3.yAxis, 60)
	if g then
		return g.position, g.normal
	end
	return pos - Vector3.new(0, 20, 0), Vector3.yAxis
end

local function bellyFlash(c: Cloud, size: number)
	Common.burst(c.belly, 1, {
		Texture = Common.Tex.GlowSoft or Common.Tex.Glow,
		Color = ColorSequence.new(Shock.ARC),
		LightEmission = 1,
		Size = NumberSequence.new(size),
		Transparency = Common.nseq({ { 0, 0.45 }, { 1, 1 } }),
		Speed = NumberRange.new(0.01),
		Lifetime = NumberRange.new(0.08, 0.12),
	})
end

function Storm.form(data)
	local caster: Model = data.caster
	local el, spell = Common.element(data.spell)
	if clouds[caster] then
		Storm.fade({ caster = caster }) -- a new cast replaces an old cloud
	end
	local cloudPos: Vector3 = data.cloud
	local height: number = data.height or spell.Height or 22
	local radius: number = data.strikeRadius or spell.StrikeRadius or 5
	local budget = Kit.budget.new(cloudPos, Kit.isMine(caster, data.target))
	local life = (data.duration or spell.Duration or 4) + 3

	-- release: a bolt from the hands up into the sky
	local from = Common.castPoint(caster, data.spell) or data.from
	if from then
		Kit.starFlash(from, el.Primary, 4.5, 2, { pop = false })
		Shock.bolt(
			from,
			from + Vector3.new((math.random() - 0.5) * 3, height + 10, (math.random() - 0.5) * 3),
			0.5,
			0.16,
			false,
			el.Primary
		)
		Common.sound("ZapStrike", from)
	end

	-- the cloud: boiling slate smoke, a belly lit from inside
	local holder = Common.part({
		Size = Vector3.new(radius * 2.6, 2.5, radius * 2.6),
		CFrame = CFrame.new(cloudPos),
		Transparency = 1,
	})
	Common.cleanup(holder, life)
	local body = Common.emitter(holder, {
		Texture = Common.Tex.SmokeSim,
		FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4,
		FlipbookMode = Enum.ParticleFlipbookMode.OneShot,
		Color = Common.seq(CLOUD, el.Dark),
		LightEmission = 0,
		LightInfluence = 0.35,
		Size = Common.nseq({ { 0, radius * 0.9 }, { 1, radius * 1.6 } }),
		Transparency = Common.nseq({ { 0, 1 }, { 0.2, 0.1 }, { 0.8, 0.2 }, { 1, 1 } }),
		Speed = NumberRange.new(0.5, 1.5),
		SpreadAngle = Vector2.new(180, 180),
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-40, 40),
		Lifetime = NumberRange.new(1.2, 1.6),
		Shape = Enum.ParticleEmitterShape.Box,
		Rate = if budget.lod >= 0.5 then 20 else 9,
	})
	budget:take("emitters", 1)
	local belly = Instance.new("Attachment")
	belly.Position = Vector3.new(0, -1.5, 0)
	belly.Parent = holder
	-- birth: a white flash inside the cloud and a burst of dark cloud rolling out
	Kit.starFlash(cloudPos, el.Secondary, 7, 2, { pop = false })
	bellyFlash({ belly = belly } :: any, radius * 3)
	Common.burst(holder, if budget.lod >= 0.5 then 8 else 4, {
		Texture = Common.Tex.SmokeSim,
		FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4,
		FlipbookMode = Enum.ParticleFlipbookMode.OneShot,
		Color = Common.seq(CLOUD, el.Dark),
		LightInfluence = 0.35,
		Size = Common.nseq({ { 0, radius * 0.8 }, { 1, radius * 1.4 } }),
		Transparency = Common.nseq({ { 0, 0.25 }, { 1, 1 } }),
		Speed = NumberRange.new(8, 14),
		Drag = 4,
		SpreadAngle = Vector2.new(180, 30),
		EmissionDirection = Enum.NormalId.Top,
		Lifetime = NumberRange.new(0.8, 1.1),
	})
	local vortex = Wind.vortex({ n = if budget.lod >= 0.5 then 6 else 3, color = el.Secondary, life = life })

	-- where it strikes: a thin steel-blue ring on the ground (and a dark twin just outside it)
	local g = groundBelow(cloudPos)
	local ring, ringDark = nil, nil
	if Mesh.has("RingThin") then
		ring = Mesh.clone("RingThin", { Material = Enum.Material.Neon, Color = el.Primary, Transparency = 0.45 })
		ringDark =
			Mesh.clone("RingThin", { Material = Enum.Material.SmoothPlastic, Color = el.Dark, Transparency = 0.5 })
		if ring and ringDark then
			local s = ring.Size
			ring.Size = Vector3.new(s.X * radius, s.Y * 2, s.Z * radius)
			ringDark.Size = Vector3.new(s.X * radius * 1.06, s.Y * 3, s.Z * radius * 1.06)
			Common.cleanup(ring, life)
			Common.cleanup(ringDark, life)
		end
	end
	local light = Kit.floorLight(g, el.Light, 14, 1.2, life - 2.5, { budget = budget })

	local c: Cloud = {
		holder = holder,
		body = body,
		belly = belly,
		vortex = vortex,
		ring = ring,
		ringDark = ringDark,
		pos = cloudPos,
		want = cloudPos,
		height = height,
		radius = radius,
		alive = true,
		t0 = os.clock(),
		lod = budget.lod,
	}
	clouds[caster] = c

	-- the strikes come on a beat (Config): brighten the belly and send leaders down just before each one
	local first = spell.FirstStrike or 0.9
	local every = spell.StrikeEvery or 1.1
	local duration = data.duration or spell.Duration or 4
	local tStrike = first
	while tStrike < duration do
		local at = tStrike
		task.delay(math.max(at - 0.22, 0), function()
			if not c.alive then
				return
			end
			bellyFlash(c, radius * 2.5)
			local gp = groundBelow(c.pos)
			local top = c.pos - Vector3.new(0, 1.5, 0)
			local p = top
			for k = 1, 3 do
				task.delay((k - 1) * 0.05, function()
					local q = p:Lerp(gp, 0.25) + randomFlat() * 1.2
					Shock.fork(p, q, 0.16, Shock.ARC, 0.55, 0.07)
					p = q
				end)
			end
			-- static on the ground under it
			for _ = 1, 3 do
				local s = gp + randomFlat() * math.random() * radius * 0.8 + Vector3.new(0, 0.1, 0)
				Common.arc(s, s + randomFlat() * (0.8 + math.random()), el.Primary, 0.06, 0.07, nil, 3)
			end
		end)
		tStrike += every
	end

	-- every frame: drift toward the server's position, spin the wind, crawl sheet lightning through the cloud
	local nextFlicker = 0
	Kit.every(function(dt, t)
		if not c.alive and t > 0 then
			return false
		end
		if not holder.Parent then
			c.alive = false
			return false
		end
		c.pos = c.pos:Lerp(c.want, math.min(dt * 6, 1))
		holder.CFrame = CFrame.new(c.pos)
		local gp, gn = groundBelow(c.pos)
		vortex.update(c.pos - Vector3.new(0, 2.5, 0), radius * 1.1, 4.5, 2.4, 0)
		if ring and ringDark then
			local cf = Mesh.up(gp + gn * 0.08, gn) * CFrame.Angles(0, t * 0.6, 0)
			ring.CFrame = cf
			ringDark.CFrame = cf - gn * 0.02
		end
		local lp = light and light.Parent
		if lp and lp:IsA("BasePart") then
			lp.CFrame = CFrame.new(gp + Vector3.new(0, 2, 0))
		end
		if t >= nextFlicker then
			nextFlicker = t + 0.09 + math.random() * 0.16
			local a = c.pos
				+ randomFlat() * radius * (0.2 + math.random() * 0.8)
				+ Vector3.new(0, math.random() * 1.5, 0)
			Shock.fork(a, a + randomFlat() * (3 + math.random() * 5), 0.32, Shock.ARC, 0.3, 0.08, true)
			if c.lod >= 0.5 and math.random() < 0.4 then
				bellyFlash(c, radius * (1.4 + math.random()))
			end
		end
		return true
	end)
end

function Storm.move(data)
	local c = clouds[data.caster]
	if c and c.alive and typeof(data.cloud) == "Vector3" then
		c.want = data.cloud
	end
end

-- ===== a strike =====

function Storm.strike(data)
	local el = Common.element(data.spell)
	local c = clouds[data.caster]
	if c and typeof(data.cloud) == "Vector3" then
		c.want = data.cloud
	end
	local cloudPos: Vector3 = if c then c.pos else data.cloud
	local look = Kit.findGround(data.point + Vector3.new(0, 2, 0), Vector3.yAxis, 10)
	local gp = if look then look.position else data.point
	local gn = if look then look.normal else Vector3.yAxis
	local radius: number = data.radius or 5
	local victims = {}
	for _, h in ipairs(data.hits or {}) do
		table.insert(victims, h.victim)
	end
	local mine = Kit.isMine(data.caster, nil)
	for _, v in ipairs(victims) do
		mine = mine or Kit.isMine(nil, v)
	end
	local budget = Kit.budget.new(gp, mine)
	local top = cloudPos - Vector3.new(0, 1.5, 0) + randomFlat() * 1.5

	-- the return stroke: white-hot channel, steel-blue rim, re-striking and thinning; forks off it
	local pts = Shock.channel(
		top,
		gp,
		{ width = 1, time = 0.34, every = 0.06, sheath = 1.6, afterglow = 0.3, rim = el.Primary }
	)
	for _ = 1, if budget.lod >= 0.5 then 3 else 1 do
		local from = pts[math.random(2, math.max(2, #pts - 1))] or top:Lerp(gp, 0.5)
		Shock.bolt(
			from,
			from + randomFlat() * (3 + math.random() * 4) - Vector3.new(0, 3 + math.random() * 5, 0),
			0.35,
			0.12,
			false,
			el.Primary
		)
	end
	if c then
		bellyFlash(c, radius * 3.2)
	end
	Kit.starFlash(gp + gn * 1.2, el.Primary, 9, 3)
	Shock.spark(gp + gn, 3.2, 3, el.Primary)
	Common.sound("ZapStrike", gp)
	Common.sound("GustCast", gp)
	Common.shake(if mine then 0.35 else 0.15, 0.22, gp, 45)
	for _, h in ipairs(data.hits or {}) do
		if h.outcome == "hit" then
			Shock.hit(h.victim, el, { color = el.Primary })
		end
	end
	task.delay(0.035, function()
		Shock.splash(gp + gn * 0.8, 5.5, budget)
	end)
	task.delay(0.06, function()
		-- the gust: a ring of air blasting outward, dust thrown with it
		Wind.ring(Mesh.up(gp + gn * 0.4, gn), 0.8, radius * 2.4, 0.38, el.Secondary, 0.2)
		Wind.crescentRing(gp + gn * 0.9, gn, if budget.lod >= 0.5 then 4 else 2, radius * 0.9, {
			el = el,
			color = Wind.AIR,
			time = 0.28,
			sweep = 1.2,
			budget = budget,
			minor = true,
		})
		Kit.sparks(gp + gn * 0.5, 24, {
			el = el,
			dir = gn,
			spread = 80,
			speed = { 35, 70 },
			life = { 0.18, 0.4 },
			gravity = 60,
			budget = budget,
		})
		Shock.ring(gp, gn, 0.6, radius * 1.3, 0.3, { dark = el.Dark, rim = el.Primary })
		Earth.debris(gp, gn, 3, { look = look, size = { 0.3, 0.7 }, up = { 18, 30 }, budget = budget })
	end)
	Shock.burn(gp, gn, 4.5, el, { cracks = true })
	task.delay(0.1, function()
		local _, att = Common.anchor(CFrame.lookAt(gp + gn * 0.4, gp + gn * 2), 2)
		Wind.dust(att, 4, DUST, {
			EmissionDirection = Enum.NormalId.Front,
			SpreadAngle = Vector2.new(80, 80),
			Speed = NumberRange.new(8, 14),
			Size = Common.nseq({ { 0, 1.5 }, { 1, 4.5 } }),
			Lifetime = NumberRange.new(0.6, 0.9),
		}, { budget = budget })
	end)
end

-- ===== the end =====

function Storm.fade(data)
	local c = clouds[data.caster]
	if not c then
		return
	end
	clouds[data.caster] = nil
	c.alive = false
	c.body.Enabled = false
	Shock.fork(c.pos + randomFlat() * c.radius * 0.5, c.pos + randomFlat() * c.radius, 0.35, Shock.ARC, 0.25, 0.1, true)
	-- the wind under it unwinds: one last fan of crescents, then the ribbons go
	Wind.crescentRing(c.pos - Vector3.new(0, 2.5, 0), Vector3.yAxis, 3, c.radius, {
		color = WHITE,
		time = 0.3,
		sweep = -1.1,
		alpha = 0.55,
	})
	c.vortex.stop()
	for _, p in ipairs({ c.ring, c.ringDark }) do
		if p then
			Kit.fade(p, 0.3, { thin = "XZ" })
		end
	end
	Common.cleanup(c.holder, 2)
end

return Storm
