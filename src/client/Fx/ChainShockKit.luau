-- Chain Shock family kit (Epic wave 4: Chain Shock = Lightning + Water + a Form). The shared look pieces of
-- Fx/ChainShockBolt / Slam / Orb / Wall / Hook / Dash, built on the Rare's pieces (Fx/ChainShock.luau: link, the
-- palm charge) and the approved pilot (Fx/ChainShockBeam.luau). Chain Shock's palette (Config Elements.ChainShock):
-- aqua current, pale spray, white core, deep-water dark. Real lightning on water: a white-hot forked channel with an
-- aqua rim, a wet sheen on the ground, droplets kicked off every body it passes through.
--
--   CK.palmCharge(data, windUp)              the Rare's ball of charged water on the palm (Bolt, Hook)
--   CK.orbCharge(data, windUp, o?)           a ball of water forming between the palms, current crawling over it
--                                            and up both arms (Orb)
--   CK.groundCharge(data, windUp, o)         water welling up out of the floor, a wet sheen spreading, droplets
--                                            leaping, arcs skittering over it faster and faster (Slam, Wall, Dash)
--   CK.ball(origin, dir, el, size, budget)   a flying knot of churning charged water -> core part
--   CK.crackle(entry, pos, dir, size)        the current crawling over that knot (call every frame)
--   CK.stopBall(entry)                       end a knot: emitters off, cleaned up
--   CK.link(a, b, el, o?)                    one jump of chained lightning (ChainShock.link + a wet glint)
--   CK.wetBody(victim, el, budget, k?)       the water bursting off a body the current runs through
--   CK.arc(data, o?)                         SpellStep "arc" from server Forms/Conduct.luau: one jump drawn
--   CK.hit(point, el, data)                  BodyHit: the body flashes aqua (once a second), current over it

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Common = require(script.Parent.Common)
local ChainShock = require(script.Parent.ChainShock)
local FR = require(script.Parent.FireReactions)
local Ground = require(script.Parent.Ground)
local Kit = require(script.Parent.Kit)
local Shock = require(script.Parent.Shock)
local Water = require(script.Parent.Water)
local Targets = require(ReplicatedStorage:WaitForChild("Shared").Modules.Targets)

local CK = {}

CK.WHITE = Color3.new(1, 1, 1)
CK.ARC = Shock.ARC
CK.G = 70 -- droplets' gravity (studs/s²)
local WHITE = CK.WHITE
local ARC = CK.ARC

CK.randomUnit = Shock.randomUnit

-- the torso of a body (nil when gone)
function CK.torso(body: Model?): Vector3?
	local t = body and body.Parent and Shock.torsoOf(body)
	return t and t.Position
end

-- the floor under p (its point and normal; a little below p when there's none)
function CK.ground(p: Vector3, reach: number?): (Vector3, Vector3)
	local g = Ground.find(p + Vector3.new(0, 1, 0), Vector3.yAxis, (reach or 8) + 1)
	if g then
		return g.position, g.normal
	end
	return p - Vector3.new(0, 3, 0), Vector3.yAxis
end

-- one small arc: white core inside an aqua-white copy
function CK.spark(a: Vector3, b: Vector3, life: number?, segs: number?)
	Common.arc(a, b, WHITE, 0.05, life or 0.06, nil, segs or 3)
	Common.arc(a, b, ARC, 0.12, (life or 0.06) * 0.85, nil, segs or 3)
end

-- ===== charges =====

function CK.palmCharge(data, windUp: number)
	return ChainShock.charge(data, windUp)
end

-- A ball of water forming between both palms (Water.orb), current crawling over it and up both arms.
function CK.orbCharge(data, windUp: number, o: any?)
	local opt = o or {}
	local char: Model = data.caster
	local size = opt.size or 2.2
	local h = Water.orb(data, windUp, { r0 = 0.4, r1 = size, leap = true, wet = 4, skin = 0.35 })
	if not h then
		return nil
	end
	local el = Common.element(data.spell)
	local done = false
	local nextArc, nextArm = 0, 0
	local t0 = os.clock()
	Kit.every(function(_dt, t)
		if done or not char.Parent then
			return false
		end
		local p = Common.castPoint(char, data.spell)
		if not p then
			return true
		end
		local k = math.clamp((os.clock() - t0) / math.max(windUp, 0.05), 0, 1)
		local r = (0.4 + (size - 0.4) * k) * 0.5
		if t >= nextArc then
			nextArc = t + 0.09 - 0.05 * k
			CK.spark(p + CK.randomUnit() * r * 0.8, p + CK.randomUnit() * r * 1.1, 0.06, 3)
			if math.random() < 0.3 + k * 0.4 then -- a bright arc snapping off it
				CK.spark(p + CK.randomUnit() * r, p + CK.randomUnit() * (r + 1 + k), 0.05, 4)
			end
		end
		if t >= nextArm then
			nextArm = t + 0.12 - 0.06 * k
			Shock.armArc(char, if math.random() < 0.5 then "Right" else "Left")
		end
		if k >= 0.95 and math.random() < 0.08 then
			Water.glint(p, el, 2.4, 2)
		end
		return true
	end)
	local inner = h.stop
	function h.stop(cancelled: boolean)
		if done then
			return
		end
		done = true
		inner(cancelled)
		if cancelled then
			local p = Common.castPoint(char, data.spell)
			if p then
				Shock.spark(p, 1.4, 2, el.Primary)
			end
		end
	end
	return h
end

-- Water welling up out of the floor round o.points() (ground points, re-read each time), a wet sheen spreading,
-- droplets leaping, arcs skittering between the points faster and faster, a floor light growing.
-- o: points() -> { Vector3 }, light (Vector3), lightRange, sheen (studs across, default 6).
function CK.groundCharge(data, windUp: number, o)
	local char: Model = data.caster
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return nil
	end
	local el = Common.element(data.spell)
	local budget = Kit.budget.new(root.Position, Kit.isMine(char, nil))
	local pts0 = o.points()
	for i, p in ipairs(pts0) do
		if i <= 3 then
			Water.sheen(p, Vector3.yAxis, (o.sheen or 6) * (0.6 + math.random() * 0.4), windUp + 1.2, el)
		end
	end
	local light = Kit.floorLight(o.light, el.Light, o.lightRange or 10, 1.1, windUp + 0.25, { budget = budget })
	local done = false
	local nextArc, nextDrop = 0, 0.05
	Kit.every(function(_dt, t)
		if done or not char.Parent then
			return false
		end
		local k = math.clamp(t / math.max(windUp, 0.05), 0, 1)
		local pts = o.points()
		if #pts < 2 then
			return true
		end
		if t >= nextArc then
			nextArc = t + 0.12 - 0.08 * k
			local a = pts[math.random(1, #pts)]
			local b = pts[math.random(1, #pts)]
			if (a - b).Magnitude > 0.5 then
				CK.spark(a + Vector3.new(0, 0.15, 0), b + Vector3.new(0, 0.15, 0), 0.07, 4)
			end
		end
		if t >= nextDrop then
			nextDrop = t + 0.1 - 0.05 * k
			local p = pts[math.random(1, #pts)]
			Water.drops(p + Vector3.new(0, 0.3, 0), 3, el, {
				Speed = NumberRange.new(4 + 4 * k, 8 + 6 * k),
				SpreadAngle = Vector2.new(25, 25),
				Lifetime = NumberRange.new(0.3, 0.5),
			}, budget)
		end
		return true
	end)
	return {
		stop = function(cancelled: boolean)
			if done then
				return
			end
			done = true
			if light then
				Kit.fade(light, 0.2)
			end
			if cancelled then
				for _, p in ipairs(o.points()) do
					Shock.spark(p + Vector3.new(0, 0.4, 0), 1, 2, el.Primary)
					break
				end
			end
		end,
	}
end

-- ===== a flying knot of charged water =====

local knots: { [BasePart]: any } = setmetatable({}, { __mode = "k" }) :: any

-- A churning knot of water `size` studs across: a small white foam heart (the spray carries the size), tumbling
-- spray round it, a soft aqua glow (reads on the dark floor), droplets shed with gravity, a white-to-aqua streak
-- behind it, a light. Returns the core part (move its CFrame; CK.crackle each frame; CK.stopBall at the end).
function CK.ball(origin: Vector3, dir: Vector3, el, size: number, budget)
	local lod = budget.lod
	local core = Common.part({
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * size * 0.42,
		CFrame = CFrame.lookAt(origin, origin + dir),
		Color = el.Core,
		Transparency = 0.12,
	})
	local att = Instance.new("Attachment")
	att.Parent = core
	Common.emitter(
		att,
		Kit.flip("WaterSplash", { -- the churning body
			LockedToPart = true,
			Shape = Enum.ParticleEmitterShape.Sphere,
			Color = Common.seq(el.Core, el.Secondary),
			LightEmission = 0.35,
			LightInfluence = 0.4,
			Rate = 22 + size * 8,
			Speed = NumberRange.new(0.3, 1.2),
			Size = Common.nseq({ { 0, size * 0.8 }, { 1, size * 1.2 } }),
			Transparency = Common.nseq({ { 0, 0.3 }, { 0.7, 0.5 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.16, 0.24),
			Rotation = NumberRange.new(0, 360),
			RotSpeed = NumberRange.new(-220, 220),
		})
	)
	Common.emitter(att, { -- the soft aqua glow carrying its size
		Texture = Common.Tex.Glow,
		LockedToPart = true,
		Rate = 18,
		Color = Common.seq(el.Light, el.Primary),
		LightEmission = 0.9,
		Size = NumberSequence.new(size * 2.1),
		Transparency = Common.nseq({ { 0, 0.5 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.1, 0.15),
		ZOffset = -0.6,
	})
	Common.emitter(att, { -- droplets shed
		Texture = Common.Tex.Specs,
		Color = Common.seq(el.Core, el.Secondary),
		LightEmission = 0.5,
		LightInfluence = 0.4,
		Rate = (18 + size * 10) * math.max(lod, 0.4),
		Shape = Enum.ParticleEmitterShape.Sphere,
		Speed = NumberRange.new(1, 3),
		Acceleration = Vector3.new(0, -CK.G, 0),
		Size = Common.nseq({ { 0, 0.22 }, { 1, 0.12 } }),
		Lifetime = NumberRange.new(0.4, 0.7),
	})
	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(0, size * 0.22, 0)
	a0.Parent = core
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(0, -size * 0.22, 0)
	a1.Parent = core
	local trail = Instance.new("Trail")
	trail.Attachment0 = a0
	trail.Attachment1 = a1
	trail.FaceCamera = true
	trail.LightEmission = 1
	trail.LightInfluence = 0
	trail.Lifetime = 0.18
	trail.WidthScale = Common.nseq({ { 0, 1 }, { 1, 0.2 } })
	trail.Color = Common.seq(WHITE, ARC, el.Primary)
	trail.Transparency = Common.nseq({ { 0, 0.2 }, { 1, 1 } })
	trail.Parent = core
	budget:take("emitters", 3)
	if lod > 0.3 and budget:take("lights", 1) > 0 then
		Common.light(core, el.Light, 8 + size * 3, 1.2)
	end
	knots[core] = { size = size, el = el }
	return core
end

-- The current over the knot: short arcs crawling on its skin every few frames, sometimes one snapping out.
function CK.crackle(entry, pos: Vector3, dir: Vector3, size: number?)
	local k = knots[entry.core]
	local s = size or (k and k.size) or 1
	local t = os.clock()
	if t < (entry.nextCrackle or 0) then
		return
	end
	entry.nextCrackle = t + 0.035 + math.random() * 0.04
	local r = s * 0.45
	CK.spark(pos + CK.randomUnit() * r, pos + CK.randomUnit() * r * 1.2, 0.05, 3)
	if math.random() < 0.35 then
		local out = (CK.randomUnit() - dir * 0.7).Unit
		CK.spark(pos + out * r, pos + out * (r + 0.8 + math.random() * s * 0.8), 0.06, 4)
	end
end

function CK.stopBall(entry)
	local core: BasePart = entry.core
	knots[core] = nil
	core.Transparency = 1
	for _, c in ipairs(core:GetDescendants()) do
		if c:IsA("PointLight") or c:IsA("Trail") then
			c.Enabled = false
		elseif c:IsA("ParticleEmitter") then
			c.Enabled = false
			if c.LockedToPart then
				c:Clear()
			end
		end
	end
	Common.cleanup(core, 1)
end

-- ===== links and bodies =====

-- One jump of chained lightning a -> b: the Rare's channel (white-hot core, aqua rim, droplets sprayed off its
-- corners, a star at b) plus a wet glint where it lands. o: width (0.8), time (0.24), budget.
function CK.link(a: Vector3, b: Vector3, el, o: any?)
	local opt = o or {}
	local pts = ChainShock.link(a, b, el, { width = opt.width or 0.8, time = opt.time or 0.24, budget = opt.budget })
	Water.glint(b, el, 1.6 + (opt.width or 0.8), 2)
	return pts
end

-- The water bursting off a body the current runs through (no overlay: BodyHit does that once a second): a splash
-- off the chest, droplets and real drops kicked out, a wet sheen spreading under the feet. k scales it (default 1).
function CK.wetBody(victim: Model?, el, budget, k: number?)
	local c = CK.torso(victim)
	if not c then
		return
	end
	local s = k or 1
	Water.splash(c - Vector3.new(0, 0.8, 0), 1, el, { Size = Common.nseq({ { 0, 2 * s }, { 1, 3 * s } }) }, budget)
	Water.drops(c, math.floor(8 * s), el, { Speed = NumberRange.new(6, 14), SpreadAngle = Vector2.new(80, 80) }, budget)
	if budget.lod >= 0.5 then
		Water.dropMeshes(c, if s >= 1 then 4 else 2, el, Vector3.yAxis, 16)
	end
	local g, n = CK.ground(c, 6)
	Water.sheen(g, n, 3.5 * s, 2, el)
end

-- the zap sound, not more often than every 0.07 s per spell (a pulse into five bodies is one crack)
local lastZap: { [string]: number } = {}
function CK.zapSound(spell: string, at: Vector3, name: string?)
	local now = os.clock()
	if now - (lastZap[spell] or 0) < 0.07 then
		return
	end
	lastZap[spell] = now
	Common.sound(name or "ZapStrike", at)
end

-- SpellStep "arc" (server Forms/Conduct.luau): one jump. Ends are the bodies' torsos when they are still there.
-- o: width, time, fromFeet (start at the ground under `from`), toFeet (end at the ground under `to`), splash (k).
-- Returns a, b, budget (nil when there's nothing to draw).
function CK.arc(data, o: any?)
	local opt = o or {}
	local el = Common.element(data.spell)
	local a: Vector3 = data.from
	local b: Vector3 = data.to
	if not opt.fromFeet then
		a = CK.torso(data.fromBody) or a
	end
	b = CK.torso(data.victim) or b
	if opt.fromFeet then
		a = CK.ground(a, 6) + Vector3.new(0, 0.3, 0)
	end
	if opt.toFeet then
		b = CK.ground(b, 6) + Vector3.new(0, 0.3, 0)
	end
	if not a or not b or (a - b).Magnitude < 0.3 then
		return nil
	end
	local budget = Kit.budget.new(b, Kit.isMine(data.caster, data.victim))
	CK.link(a, b, el, { width = opt.width, time = opt.time, budget = budget })
	CK.zapSound(data.spell, b)
	if data.victim and data.outcome == "hit" then
		CK.wetBody(data.victim, el, budget, opt.splash)
	end
	return a, b, budget
end

-- BodyHit: the body flashes aqua (FR.overlay: once a second at most), current crawls over it, water off it.
function CK.hit(point: Vector3, el, data)
	local victim: Model? = data and data.victim
	FR.overlay(victim, el.Primary)
	local c = CK.torso(victim) or point
	for i = 0, 2 do
		task.delay(i * 0.05, function()
			local p = CK.torso(victim) or c
			CK.spark(p + CK.randomUnit() * 1.3, p + CK.randomUnit() * 1.5, 0.06, 3)
		end)
	end
	Water.drops(c, 6, el, { Speed = NumberRange.new(5, 11), SpreadAngle = Vector2.new(90, 90) })
end

-- a body still standing where its root is (for loops that follow it)
function CK.alive(body: Model?): boolean
	return body ~= nil and body.Parent ~= nil and Targets.isAlive(body)
end

-- a flat water ring on the floor (foam), with a thin electric ring racing over it
function CK.ringOut(pos: Vector3, normal: Vector3, r0: number, r1: number, time: number, el)
	Water.foamRing(pos, normal, r0, r1, time * 1.3, el, 0.2)
	Shock.ring(pos + normal * 0.12, normal, r0, r1, time, { color = WHITE, rim = el.Primary, dark = el.Dark })
end

return CK
