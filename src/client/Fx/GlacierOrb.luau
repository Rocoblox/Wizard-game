-- Glacier Orb look (Epic wave 3, Frost + Earth + Orb: "slow big ball, explodes on impact, made of Glacier"; Launch,
-- Slow). Server: Forms/Bolt.luau (Look Orb, Explode, option Linger: a frozen field stays where it bursts and slows
-- whoever stands on it, Forms/Linger.luau). Epic waves brief (Docs/VfxReference/EPIC_WAVES_BRIEF.md). Glacier's
-- palette and pieces (Fx/GlacierKit.luau), its own shape: a heavy boulder of glacier ice bristling with spikes,
-- tumbling slowly through the air, that bursts into a CROWN of spikes thrusting out of the ground and leaves the
-- ground frozen.
--
-- In plain words, phase by phase:
--   charge   (pose "GlacierOrb": both hands apart low at the hip, heaving) a chunk of glacier ice grows between the
--            hands, cold motes drawn in, mist sinking off it, stones circling it.
--   release  (both arms heave it forward) a star, a cone of ice chips, a frost puff.
--   flight   a tumbling boulder of blue-white glacier ice with spikes sticking out of it (see-through, faint inner
--            light, not Neon), a pale soft glow round it so it reads on the dark floor, frost mist trailing, chips
--            falling off it.
--   burst    a white ground flash, a short world dim, then a crown of glacier spikes thrusts out of the ground in a
--            ring round the blast, leaning outward, rock and dirt thrown up at every foot, the boulder shattering
--            into chunks, dust rolling out to the blast's reach.
--   field    (the new behaviour, the server's Linger) the ground stays frozen for Linger.Duration s: frost and broken
--            plates of ice on it, a thin cold mist low over it (see-through), snow glitter; whoever stands on it is
--            slowed. The crown stands ~1.3 s, then heats and bursts.
--   hit      ice chips and frost burst off the body; it flashes glacier blue.
--
-- Interface: charge (Fx/Charge.luau OWN), muzzle / make / step / stop / late / impact (Fx/Bolt.luau Own), hit
-- (BodyHit via Fx/init.luau).

local Common = require(script.Parent.Common)
local Earth = require(script.Parent.Earth)
local Frost = require(script.Parent.Frost)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local FR = require(script.Parent.FireReactions)
local GK = require(script.Parent.GlacierKit)

local GlacierOrb = {}

local BODY = 3.2 -- studs, the ice boulder
local HOLD = 1.3 -- seconds the crown of spikes stands

-- ===== charge =====

function GlacierOrb.charge(data, windUp: number)
	return GK.heldCharge(data, windUp, {
		point = function(ch: Model): Vector3?
			return GK.between(ch, data.spell)
		end,
		size = 2.4,
		from = 0.3,
		stones = 4,
	})
end

-- ===== release =====

function GlacierOrb.muzzle(origin: Vector3, dir: Vector3, el, data)
	local lod = Kit.budget.lod(origin, Kit.isMine(data and data.caster, nil))
	local _, att = Common.anchor(CFrame.lookAt(origin, origin + dir), 1.5)
	Kit.starFlash(origin, el.Core, 4, 2)
	Frost.chips(att, Kit.budget.count(18, lod), {
		SpreadAngle = Vector2.new(30, 30),
		Speed = NumberRange.new(10, 20),
	})
	Frost.puff(origin + dir, 3, 1.4, nil)
	Common.sound("OrbCast", origin)
	Common.sound("ShardCast", origin)
end

-- ===== flight: the spiked ice boulder =====

type Boulder = { pieces: { { c: any, rel: CFrame } }, spin: Vector3, t0: number }
local boulders: { [BasePart]: Boulder } = setmetatable({}, { __mode = "k" }) :: any

function GlacierOrb.make(origin: Vector3, _dir: Vector3, el, data)
	local lod = Kit.budget.lod(origin, Kit.isMine(data and data.caster, nil))
	local core = Common.part({ Size = Vector3.one * 0.4, Transparency = 1, CFrame = CFrame.new(origin) })
	local pieces = {}
	-- the boulder itself, centred on the core
	local body = Frost.crystal("IceChunk", CFrame.new(origin), BODY, 1.1)
	if body then
		Frost.flashIn(body)
		table.insert(pieces, { c = body, rel = CFrame.new(0, -BODY * 0.5, 0) })
	end
	-- spikes sticking out of it in every direction
	local n = if lod >= 0.5 then 7 else 4
	for i = 1, n do
		local y = 1 - (i - 0.5) / n * 2
		local rr = math.sqrt(1 - y * y)
		local a = i * 2.4
		local out = Vector3.new(math.cos(a) * rr, y, math.sin(a) * rr)
		local spike = Frost.crystal(
			if i % 3 == 0 then "CrystalSpireB" else "GlacierSpike",
			CFrame.new(origin),
			1.7 + math.random() * 0.8,
			0.7
		)
		if spike then
			Frost.flashIn(spike)
			table.insert(pieces, { c = spike, rel = Mesh.along(out * BODY * 0.25, out, math.random() * 6) })
		end
	end
	task.delay(0.26, function()
		for _, p in ipairs(pieces) do
			GK.settle(p.c)
		end
	end)
	local att = Instance.new("Attachment")
	att.Parent = core
	-- a pale soft glow round it (reads on the dark floor without a bright shell)
	Common.emitter(att, {
		Texture = Common.Tex.Glow,
		LockedToPart = true,
		Rate = 16,
		Color = Common.seq(el.Secondary, el.Light),
		LightEmission = 0.6,
		Size = NumberSequence.new(BODY * 2.2),
		Transparency = Common.nseq({ { 0, 0.72 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.12, 0.16),
		ZOffset = -1,
	})
	-- frost mist trailing and chips falling off it
	Common.emitter(
		att,
		Frost.mist({
			Rate = 14,
			LightEmission = 0.25,
			Speed = NumberRange.new(0.5, 1.5),
			Size = Common.nseq({ { 0, 1.5 }, { 1, 3.5 } }),
			Transparency = Common.nseq({ { 0, 0.6 }, { 0.5, 0.8 }, { 1, 1 } }),
			Acceleration = Vector3.new(0, -2, 0),
			Lifetime = NumberRange.new(0.5, 0.8),
		})
	)
	Common.emitter(att, {
		Texture = Common.Tex.Shard,
		Color = Common.seq(Frost.EDGE, Frost.ICE),
		LightEmission = 0.4,
		LightInfluence = 0.4,
		Rate = 22 * lod,
		Speed = NumberRange.new(1, 4),
		SpreadAngle = Vector2.new(180, 180),
		Acceleration = Vector3.new(0, -30, 0),
		Size = Common.nseq({ { 0, 0.45 }, { 1, 0.12 } }),
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-200, 200),
		Lifetime = NumberRange.new(0.5, 0.8),
	})
	if lod > 0.3 then
		Common.light(core, el.Light, 12, 0.9)
	end
	boulders[core] = {
		pieces = pieces,
		spin = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5).Unit,
		t0 = os.clock(),
	}
	return core
end

function GlacierOrb.step(entry, pos: Vector3, _dir: Vector3, _dt: number)
	local core = entry.core
	core.CFrame = CFrame.new(pos)
	local b = boulders[core]
	if not b then
		return
	end
	local t = os.clock() - b.t0
	local turn = CFrame.fromAxisAngle(b.spin, t * 2.2)
	local cf = CFrame.new(pos) * turn
	for _, p in ipairs(b.pieces) do
		if p.c.part.Parent then
			p.c.setBase(cf * p.rel)
		end
	end
end

function GlacierOrb.stop(entry, _data)
	local core = entry.core
	local b = boulders[core]
	boulders[core] = nil
	if b then
		for _, p in ipairs(b.pieces) do
			p.c.part:Destroy()
		end
	end
	for _, c in ipairs(core:GetDescendants()) do
		if c:IsA("PointLight") then
			c.Enabled = false
		elseif c:IsA("ParticleEmitter") then
			c.Enabled = false
			if c.LockedToPart then
				c:Clear()
			end
		end
	end
	Common.cleanup(core, 1.2)
end

-- ===== the burst: a crown of spikes, then the frozen field =====

function GlacierOrb.late(entry, data)
	if data.victim and not (entry and entry.overlaid) then
		if entry then
			entry.overlaid = true
		end
		FR.overlay(data.victim, Common.element(data.spell).Primary)
	end
end

-- the frozen field (the server's Linger): frost, broken ice plates, a thin low mist, glitter
local function field(ground: Vector3, up: Vector3, el, radius: number, duration: number, budget)
	Kit.groundMark("frost", ground, up, radius * 2, { el = el, life = duration + 0.6, budget = budget })
	Frost.frostSheet(ground, up, radius * 2.2, duration + 0.6, el)
	-- broken plates of ice lying on the ground (irregular, different sizes, never a pattern)
	local plates: { BasePart } = {}
	local n = if budget.lod >= 0.5 then 7 else 4
	for i = 1, n do
		local a = i / n * math.pi * 2 + math.random() * 0.6
		local d = radius * (0.25 + math.random() * 0.6)
		local p = ground + Frost.outDir(up, a) * d
		local plate = Mesh.clone(if i % 2 == 0 then "IceCrust" else "IceSheet", {
			Material = Enum.Material.Glass,
			Color = Color3.fromRGB(196, 228, 242),
			Transparency = 0.45,
		})
		if plate then
			local s = 0.5 + math.random() * 0.5
			plate.Size = Vector3.new(plate.Size.X * s, plate.Size.Y * 0.25, plate.Size.Z * s)
			plate.CFrame = Mesh.up(p + up * 0.05, up, math.random() * 6.28)
				* CFrame.Angles((math.random() - 0.5) * 0.08, 0, (math.random() - 0.5) * 0.08)
			table.insert(plates, plate)
		end
	end
	local box = Common.part({
		Size = Vector3.new(radius * 1.6, 1, radius * 1.6),
		CFrame = Mesh.up(ground + up * 0.6, up),
		Transparency = 1,
	})
	Common.cleanup(box, duration + 2)
	local low = Common.emitter(
		box,
		Frost.mist({
			LightEmission = 0.2,
			Size = Common.nseq({ { 0, 2 }, { 1, 4 } }),
			Transparency = Common.nseq({ { 0, 1 }, { 0.3, 0.8 }, { 1, 1 } }),
			Speed = NumberRange.new(0.2, 0.6),
			Acceleration = Vector3.new(0, -0.5, 0),
			Lifetime = NumberRange.new(1.2, 1.8),
			Rate = math.max(budget:take("particles", 24) / duration, 2),
		})
	)
	local glit =
		Common.emitter(box, Frost.glitterProps({ Rate = math.max(6 * budget.lod, 2), Speed = NumberRange.new(0.2, 1) }))
	task.delay(duration, function()
		low.Enabled = false
		glit.Enabled = false
		for _, plate in ipairs(plates) do
			Common.tween(plate, 0.8, { Transparency = 1 })
			Common.cleanup(plate, 0.9)
		end
	end)
end

function GlacierOrb.impact(data, el, entry)
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local mine = Kit.isMine(data.caster, data.victim)
	local budget = Kit.budget.new(point, mine)
	local spell = Common.Config.Spells.List[data.spell]
	local radius = (spell and spell.Explode and spell.Explode.Radius) or 11
	local ground, up = FR.ground(point, 8)
	GlacierOrb.late(entry or {}, data)

	-- f0: the boulder shatters: a white flash on the ground, a star, a short dim, chunks flung out
	Frost.groundFlash(ground, up, radius * 1.2)
	Kit.starFlash(point + normal * 1.5, el.Core, 9, 3)
	Kit.stage({ from = ground, hold = 0.12, worldOnly = true, world = 0.22, tint = el.Light, desaturate = 0.1 })
	Kit.floorLight(ground, el.Light, radius * 1.6, 2, 0.8, { budget = budget })
	Frost.shatter(point + normal * 1, normal, if budget.lod >= 0.5 then 8 else 4, 0.9, 26)
	Frost.puff(point + normal * 1, 4, 2.4, budget)
	Common.sound("OrbImpact", point)
	Common.sound("PillarRise", point)
	Common.shake(if mine then 0.45 else 0.2, 0.3, point, 45)

	-- f1-f2: the crown: glacier spikes thrusting out of the ground in a ring, leaning outward
	local made = {}
	local tips = {}
	local spin = math.random() * math.pi * 2
	local n = if budget.lod >= 1 then 10 elseif budget.lod >= 0.5 then 7 else 5
	Kit.afterFrames(1, function()
		for i = 1, n do
			local a = spin + i / n * math.pi * 2 + (math.random() - 0.5) * 0.25
			local out = Frost.outDir(up, a)
			local spot = ground + out * radius * (0.32 + math.random() * 0.12)
			local g, gn = Frost.groundUnder(spot + up * 4, nil, 10)
			local e = math.rad(52 + math.random() * 14)
			local c = GK.spike(
				if i % 3 == 0 then "CrystalSpireB" else "GlacierSpike",
				Mesh.along(g - gn * 0.6, (out * math.cos(e) + gn * math.sin(e)).Unit, math.random() * 6.28),
				5 + math.random() * 2.2,
				0.95
			)
			if c then
				table.insert(made, c)
				table.insert(tips, { pos = c.tip(), out = out })
			end
		end
	end)
	Kit.afterFrames(2, function()
		local calls = {}
		for i = 1, n, 2 do
			local a = spin + i / n * math.pi * 2
			local out = Frost.outDir(up, a)
			local spot = ground + out * radius * 0.36
			table.insert(calls, function()
				GK.foot(spot, up, 1, el, budget, { dir = out, mark = false })
			end)
		end
		Kit.spread(calls, 2)
		Earth.dustRoll(ground, up, radius, { color = GK.DUST, budget = budget })
		Kit.groundMark("gouge", ground, up, radius * 0.6, { el = el, coolTime = 1.4, budget = budget })
	end)
	Kit.afterFrames(4, function()
		local calls = {}
		for i, tp in ipairs(tips) do
			if i % 2 == 0 then
				table.insert(calls, function()
					Frost.streaks(tp.pos, 3, { dir = (tp.out + up).Unit, spread = 30, budget = budget })
				end)
			end
		end
		Kit.spread(calls, 3)
	end)
	GK.release(made, HOLD, el, ground, mine)

	-- the frozen field that stays (the server's Linger)
	local l = spell and spell.Linger
	if l then
		task.delay(0.1, function()
			field(ground, up, el, l.Radius, l.Duration - 0.1, Kit.budget.new(ground, mine))
		end)
	end
end

-- ===== a struck body =====

function GlacierOrb.hit(point: Vector3, el, data)
	GK.hit(point, el, data)
end

return GlacierOrb
