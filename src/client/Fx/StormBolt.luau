-- Storm Bolt look (Epic wave 4, Bolt + Lightning + Wind: "Fast, dodgeable projectile, made of Storm"; Shock,
-- Knockback). Server: Forms/Bolt.luau with option Follow (where it strikes a body, a small thundercloud boils up over
-- that body, tails it and strikes the ground under it, Forms/StormFollow.luau: SpellStep "form", "move", "strike",
-- "fade"). Epic waves brief (Docs/VfxReference/EPIC_WAVES_BRIEF.md). Storm's palette and pieces (Fx/StormKit.luau,
-- from the Rare Storm and the pilot Storm Rain); its own shape: not a cloud thrown over someone, a small fast knot of
-- storm: a white-hot spark of lightning inside a knot of dark see-through cloud, wind ribbons spinning tight round
-- it, and the storm it carries breaks loose over whoever it hits and hunts them.
--
-- In plain words, phase by phase:
--   charge   (pose "StormBolt": the right palm cupped at the shoulder, the left hand circling over it) Storm's charge:
--            current crackling in the right palm, a whirl of pale wind ribbons round it, tightening.
--   release  (the right arm flung forward, palm first) a 2-frame star, a gust of air shoved forward, a crack.
--   flight   a white-hot core in a steel-blue glow, crackling: short arcs jump off it every frame; two wind ribbons
--            spin round it; dark storm cloud streams back off it in a see-through tail; a long thin white trail.
--   impact   on a body: a thunderclap (star, electric starburst, splash, a gust ring and crescents of wind) and the
--            body flashes steel-blue. On a wall or the floor: a smaller crack, a scorch.
--   follow   (the new behaviour) a small dark thundercloud boils up over the struck body with a white flash inside
--            it, a thin steel-blue ring on the ground under it; it drifts after them, sheet lightning crawling
--            through it; just before each strike its belly lights up and leaders feel their way down, then the
--            return stroke comes down where they stand, a gust ring blasting out, a burn left on the floor.
--   fade     a last flicker, the wind under it unwinds, it thins away.
--   hit      steel-blue overlay with current crawling over the body (once a second), a crescent of wind past it.
--
-- Interface: StormBolt.charge (Fx/Charge.luau OWN), muzzle / make / step / stop / impact / late (Fx/Bolt.luau Own),
-- form / move / strike / fade (SpellStep), StormBolt.hit(point, el, data) (BodyHit via Fx/init.luau).

local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Shock = require(script.Parent.Shock)
local Wind = require(script.Parent.Wind)
local SK = require(script.Parent.StormKit)

local StormBolt = {}

local WHITE = Color3.new(1, 1, 1)

-- ===== charge =====

function StormBolt.charge(data, windUp: number)
	return SK.palmCharge(data, windUp, { scale = 0.9 })
end

-- ===== release =====

function StormBolt.muzzle(origin: Vector3, dir: Vector3, el, data)
	local budget = Kit.budget.new(origin, Kit.isMine(data and data.caster, nil))
	Kit.starFlash(origin, el.Primary, 3, 2, { pop = false })
	Shock.spark(origin, 1.4, 2, el.Primary)
	SK.gust(origin, dir, el, 0.9, budget, { dust = false })
	Common.sound("BoltCast", origin)
	Common.sound("ZapStrike", origin)
end

-- ===== flight =====

type Flight = { vortex: any, lod: number, nextArc: number }
local flights: { [BasePart]: Flight } = setmetatable({}, { __mode = "k" }) :: any

function StormBolt.make(origin: Vector3, dir: Vector3, el, data)
	local lod = Kit.budget.lod(origin, Kit.isMine(data and data.caster, nil))
	local core = Common.part({ -- the white-hot spark (small Neon: the glow, arcs and cloud carry the size)
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * 0.55,
		CFrame = CFrame.lookAt(origin, origin + dir),
		Color = el.Core,
		Transparency = 0.05,
	})
	local att = Instance.new("Attachment")
	att.Parent = core
	-- 1. a steel-blue glow round it
	Common.emitter(att, {
		Texture = Common.Tex.Glow,
		Color = Common.seq(Shock.ARC, el.Primary),
		LightEmission = 0.9,
		Size = Common.nseq({ { 0, 2.4 }, { 1, 3 } }),
		Transparency = Common.nseq({ { 0, 0.5 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.06, 0.1),
		Rate = 45,
		LockedToPart = true,
	})
	-- 2. dark storm cloud streaming back off it (see-through)
	local back = Instance.new("Attachment")
	back.CFrame = CFrame.lookAt(Vector3.zero, Vector3.new(0, 0, 1)) -- Front = behind the bolt
	back.Parent = core
	Common.emitter(
		back,
		SK.cloudPuff(el, {
			EmissionDirection = Enum.NormalId.Front,
			SpreadAngle = Vector2.new(20, 20),
			Size = Common.nseq({ { 0, 0.8 }, { 1, 2.6 } }),
			Speed = NumberRange.new(4, 8),
			Drag = 3,
			Lifetime = NumberRange.new(0.4, 0.6),
			Rate = 30 * math.max(lod, 0.4),
		})
	)
	-- 3. the long thin white trail (readable from the showcase camera on a dark floor)
	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(0, 0.25, 0)
	a0.Parent = core
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(0, -0.25, 0)
	a1.Parent = core
	local trail = Instance.new("Trail")
	trail.Attachment0, trail.Attachment1 = a0, a1
	trail.Color = Common.seq(WHITE, el.Primary)
	trail.Transparency = Common.nseq({ { 0, 0.1 }, { 1, 1 } })
	trail.LightEmission = 1
	trail.FaceCamera = true
	trail.Lifetime = 0.22
	trail.WidthScale = Common.nseq({ { 0, 1 }, { 1, 0.2 } })
	trail.Parent = core
	if lod > 0.3 then
		Common.light(core, el.Light, 9, 1)
	end
	-- 4. two wind ribbons spinning tight round it
	flights[core] = { vortex = Wind.vortex({ n = 2, color = el.Secondary, life = 4 }), lod = lod, nextArc = 0 }
	return core
end

function StormBolt.step(entry, pos: Vector3, dir: Vector3, dt: number)
	local core = entry.core
	core.CFrame = CFrame.lookAt(pos, pos + dir)
	local f = flights[core]
	if not f then
		return
	end
	f.vortex.update(pos - dir * 0.6, 1.1, 22, 0.6, 0)
	f.nextArc -= dt
	if f.nextArc <= 0 then
		-- it crackles: short arcs jumping off the core, swept back along its flight
		f.nextArc = if f.lod >= 0.5 then 0.035 else 0.07
		local out = Shock.randomUnit()
		Shock.fork(pos, pos + out * (1.2 + math.random() * 1.2) - dir * 1.6, 0.14, WHITE, 0, 0.06)
	end
end

function StormBolt.stop(entry, _data)
	local core = entry.core
	core.Transparency = 1
	local f = flights[core]
	flights[core] = nil
	if f then
		f.vortex.stop()
	end
	for _, c in ipairs(core:GetDescendants()) do
		if c:IsA("PointLight") or c:IsA("Trail") then
			c.Enabled = false
		elseif c:IsA("ParticleEmitter") and c.LockedToPart then
			c:Clear()
		end
	end
	Common.cleanup(core, 1)
end

-- ===== impact: the thunderclap =====

function StormBolt.late(entry, data)
	if data.victim and not (entry and entry.overlaid) then
		if entry then
			entry.overlaid = true
		end
		SK.overlay(data.victim)
	end
end

function StormBolt.impact(data, el, entry)
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local budget = Kit.budget.new(point, Kit.isMine(data.caster, data.victim))
	if data.fizzle then -- out of range: it frays out into a crackle and a wisp of cloud
		Shock.fork(point, point + Shock.randomUnit() * 2, 0.14, WHITE, 0, 0.06)
		local _, att = Common.anchor(CFrame.new(point), 1.5)
		Common.burst(att, 2, SK.cloudPuff(el, { Size = Common.nseq({ { 0, 1 }, { 1, 2.5 } }) }))
		return
	end
	Common.sound("BoltImpact", point)
	Common.sound("ZapStrike", point)
	local victim = data.victim or Wind.bodyAt(point, 3.5, data.caster)
	Kit.starFlash(point + normal * 0.4, el.Primary, if victim then 5 else 3.5, 2, { pop = false })
	Shock.spark(point, if victim then 2.4 else 1.8, 2, el.Primary)
	task.delay(0.035, function()
		Shock.splash(point, if victim then 4 else 3, budget, 1)
	end)
	local g = Kit.findGround(point + Vector3.new(0, 2, 0), Vector3.yAxis, 12)
	local ground = if g then g.position else point - Vector3.new(0, 3, 0)
	if not victim then
		-- a wall or the floor: a gust off the surface and a small scorch
		SK.gust(point + normal * 0.5, normal, el, 0.9, budget)
		Shock.burn(point, normal, 2.5, el)
		return
	end
	if entry then
		entry.overlaid = true
	end
	SK.overlay(victim)
	Common.shake(0.2, 0.15, point, 35)
	-- the thunderclap: a gust ring on the floor round the body, crescents of wind
	Wind.ring(Mesh.up(ground + Vector3.new(0, 0.4, 0), Vector3.yAxis), 1, 6, 0.3, el.Secondary, 0.2)
	Wind.crescentRing(point, Vector3.yAxis, if budget.lod >= 0.5 then 3 else 2, 2.5, {
		el = el,
		color = Wind.AIR,
		time = 0.22,
		sweep = 1.2,
		alpha = 0.5,
		budget = budget,
		minor = true,
	})
end

-- ===== the new behaviour: the thundercloud that tails the struck body (Forms/StormFollow, SpellStep) =====

type Tail = { cloud: any, radius: number, budget: any, mine: boolean }
local tails: { [string]: Tail } = {}

local function key(data): string
	return tostring(data.caster) .. ":" .. tostring(data.id)
end

function StormBolt.form(data)
	local el = Common.element(data.spell)
	local k = key(data)
	local old = tails[k]
	if old then
		old.cloud.stop()
	end
	local cloudPos: Vector3 = data.cloud
	local radius: number = data.radius or 4.5
	local duration: number = data.duration or 2.4
	local mine = Kit.isMine(data.caster, data.target)
	local budget = Kit.budget.new(cloudPos, mine)
	local cloud = SK.cloud({
		el = el,
		pos = cloudPos,
		radius = radius * 0.9,
		life = duration + 1.5,
		budget = budget,
		ring = true,
		ringRadius = radius,
		ribbons = 3,
	})
	local tail: Tail = { cloud = cloud, radius = radius, budget = budget, mine = mine }
	tails[k] = tail
	-- birth: a white flash inside it and a burst of dark cloud rolling out (see-through)
	cloud.flash(radius * 2.6)
	Kit.starFlash(cloudPos, el.Secondary, 5, 2, { pop = false })
	Common.burst(
		cloud.holder,
		if budget.lod >= 0.5 then 5 else 3,
		SK.cloudPuff(el, {
			Size = Common.nseq({ { 0, radius * 0.7 }, { 1, radius * 1.2 } }),
			Speed = NumberRange.new(6, 10),
			Drag = 4,
			SpreadAngle = Vector2.new(180, 20),
		})
	)
	-- a crack of lightning up from the struck body into the newborn cloud (the storm breaks loose off them)
	local g = SK.groundBelow(cloudPos)
	Shock.bolt(g + Vector3.new(0, 3, 0), cloudPos - Vector3.new(0, radius * 0.3, 0), 0.35, 0.12, false, el.Primary)
	Common.sound("CloudCast", cloudPos)
	Common.sound("ZapStrike", cloudPos)
	-- the beat of the strikes (Config): brighten the belly and send leaders down just before each one
	local first: number = data.first or 0.8
	local every: number = data.every or 1
	local t = first
	while t < duration do
		task.delay(math.max(t - 0.22, 0), function()
			if tails[k] ~= tail or not cloud.alive then
				return
			end
			cloud.flash(radius * 2.4)
			local gp = SK.groundBelow(cloud.pos)
			SK.leaders(cloud.pos - Vector3.new(0, radius * 0.25, 0), gp, el, radius)
		end)
		t += every
	end
	-- safety: if the fade never arrives, it still ends
	task.delay(duration + 1.5, function()
		if tails[k] == tail then
			StormBolt.fade(data)
		end
	end)
end

function StormBolt.move(data)
	local tail = tails[key(data)]
	if tail and typeof(data.cloud) == "Vector3" then
		tail.cloud.want = data.cloud
	end
end

function StormBolt.strike(data)
	local el = Common.element(data.spell)
	local tail = tails[key(data)]
	if tail and typeof(data.cloud) == "Vector3" then
		tail.cloud.want = data.cloud
	end
	local cloudPos: Vector3 = if tail then tail.cloud.pos else data.cloud
	local look = Kit.findGround(data.point + Vector3.new(0, 2, 0), Vector3.yAxis, 10)
	local gp = if look then look.position else data.point
	local gn = if look then look.normal else Vector3.yAxis
	local mine = Kit.isMine(data.caster, nil)
	for _, h in ipairs(data.hits or {}) do
		mine = mine or Kit.isMine(nil, h.victim)
	end
	if tail then
		tail.cloud.flash((data.radius or 4.5) * 3)
	end
	SK.strike(cloudPos - Vector3.new(0, 1, 0) + SK.randomFlat() * 1.2, gp, gn, el, {
		radius = data.radius or 4.5,
		size = 0.85,
		mine = mine,
		look = look,
	})
	-- (struck bodies are drawn by BodyHit -> StormBolt.hit)
end

function StormBolt.fade(data)
	local k = key(data)
	local tail = tails[k]
	if not tail then
		return
	end
	tails[k] = nil
	local cloud = tail.cloud
	-- the wind under it unwinds: one last fan of crescents
	Wind.crescentRing(cloud.pos - Vector3.new(0, 2, 0), Vector3.yAxis, 3, tail.radius, {
		color = Wind.AIR,
		time = 0.3,
		sweep = -1.1,
		alpha = 0.6,
	})
	cloud.stop()
end

-- ===== a struck body =====

function StormBolt.hit(point: Vector3, el, data)
	SK.hit(point, el, data)
end

return StormBolt
