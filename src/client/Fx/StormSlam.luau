-- Storm Slam look (Epic wave 4, Slam + Lightning + Wind: "Ground pound around you, made of Storm"; Shock, Knockback).
-- Server: Forms/Slam.luau with options RingSpeed (the blow travels outward as a ring at RingSpeed studs/s) and Carry
-- (every body the ring reaches is swept up limp into its wind, whirled round and thrown outward, Forms/WindCarry.luau,
-- W-046). Epic waves brief (Docs/VfxReference/EPIC_WAVES_BRIEF.md). Storm's palette and pieces (Fx/StormKit.luau);
-- its own shape: not a cloud over a spot, the caster calls the lightning down onto his own fists and it bursts out
-- along the floor as a racing ring of storm wind with lightning running along its front. Nothing big stays on the
-- caster: the stroke is thin and short, and everything races outward.
--
-- In plain words, phase by phase:
--   charge   (pose "StormSlam": a leap with both fists raised high together over the head) wind swirls in low round
--            the feet, dust combed round, static crawling over the floor and up both arms, a small dark see-through
--            cloud boiling up high overhead with flickers inside it.
--   impact   both fists hit: the cloud fires a thin return stroke straight down onto the fists (a 2-frame star, an
--            electric starburst, a splash), then the ring: a thin wind ring and a jagged shock ring racing out at
--            RingSpeed to the slam's edge, a wall of pale air streaks and dust curling up off its front, lightning
--            running along it; a Lichtenberg burn and glowing cracks under the caster; wind lines combed outward.
--   carry    (the new behaviour) each body the ring reaches flashes steel-blue and gets its own whirl of storm wind
--            (pale streaks, ribbons, lightning crackling round it) while the wind holds it up (Carry.Time s).
--   hit      steel-blue overlay with current crawling over the body (once a second), a crescent of wind past it.
--
-- Interface: StormSlam.charge(data, windUp?) (Fx/Slam.luau Own AND Fx/Charge.luau OWN: the second call returns the
-- same handle), StormSlam.impact(data) (Fx/Slam.luau Own), StormSlam.hit(point, el, data) (BodyHit).

local Common = require(script.Parent.Common)
local Ground = require(script.Parent.Ground)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Shock = require(script.Parent.Shock)
local Wind = require(script.Parent.Wind)
local SK = require(script.Parent.StormKit)

local StormSlam = {}

local WHITE = Color3.new(1, 1, 1)
local CLOUD_UP = 16 -- how high over the caster the little cloud gathers

-- ===== charge =====

local active: { [Instance]: any } = setmetatable({}, { __mode = "k" }) :: any

function StormSlam.charge(data, windUp: number?)
	local char: Model = data.caster
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return nil
	end
	local el, spell = Common.element(data.spell)
	local wu: number = windUp or data.windUp or spell.WindUp or 0.5
	local old = active[char]
	if old and os.clock() - old.t0 < 0.25 then
		return old
	end
	local function feet(): Vector3?
		if not root.Parent then
			return nil
		end
		local g = Ground.find(root.Position, Vector3.yAxis, 8)
		return if g then g.position else root.Position - Vector3.new(0, 3, 0)
	end
	local inner = SK.groundCharge(data, wu, { center = feet, radius = 4, light = 12 })
	-- a small dark cloud boiling up high overhead (see-through, well above the caster)
	local f0 = feet() or root.Position
	local budget = Kit.budget.new(f0, Kit.isMine(char))
	local cloud = SK.cloud({
		el = el,
		pos = f0 + Vector3.new(0, CLOUD_UP, 0),
		radius = 4,
		life = wu + 2,
		budget = budget,
		ribbons = 0,
		thick = 0.8,
	})
	Kit.every(function()
		if not cloud.alive then
			return false
		end
		local f = feet()
		if f then
			cloud.want = f + Vector3.new(0, CLOUD_UP, 0)
		end
		return true
	end)
	local handle = { t0 = os.clock(), cloud = cloud }
	local done = false
	function handle.stop(cancelled: boolean)
		if done then
			return
		end
		done = true
		if active[char] == handle then
			active[char] = nil
		end
		if inner then
			inner.stop(cancelled)
		end
		if cancelled then
			cloud.stop()
		else
			task.delay(0.4, cloud.stop) -- (the impact's stroke comes out of it first)
		end
	end
	active[char] = handle
	return handle
end

-- ===== impact =====

function StormSlam.impact(data)
	local el, spell = Common.element(data.spell)
	local center: Vector3 = data.point
	local n: Vector3 = data.normal or Vector3.yAxis
	local r: number = data.radius or spell.Radius
	local speed: number = spell.RingSpeed or 34
	local travel = r / speed
	local mine = Kit.isMine(data.caster)
	local budget = Kit.budget.new(center, mine)
	local old = data.caster and active[data.caster]
	local top = center + n * CLOUD_UP
	if old then
		if old.cloud and old.cloud.alive then
			top = old.cloud.pos
			old.cloud.flash(10)
		end
		old.stop(false)
	end

	-- frame one: a thin return stroke out of the cloud straight down onto the fists, a small star at the feet
	Shock.channel(top, center + n * 0.5, { width = 0.6, time = 0.18, every = 0.05, sheath = 1, afterglow = 0.15 })
	Kit.starFlash(center + n * 0.8, el.Primary, 5, 2, { pop = false })
	Shock.spark(center + n * 0.8, 2.6, 2, el.Primary)
	task.delay(0.035, function()
		Shock.splash(center + n * 0.8, 4, budget, 1)
	end)
	Kit.floorLight(center, el.Light, r * 1.1, 1.8, travel + 0.4, { budget = budget })
	Shock.burn(center, n, 5, el, { cracks = true })
	Common.sound("SlamImpact", center)
	Common.sound("ZapStrike", center)
	Common.sound("GustCast", center)
	Common.shake(if mine then 0.45 else 0.2, 0.3, center, 50)

	-- the ring racing out: a thin wind ring and a jagged shock ring, timed to the server's RingSpeed
	Wind.ring(Mesh.up(center + n * 0.3, n), 1.5, r, travel, el.Secondary, 0.25)
	Wind.ring(Mesh.up(center + n * 1.4, n, 0.6), 1, r * 0.9, travel * 0.9, WHITE, 0.55)
	Shock.ring(center, n, 1, r, travel + 0.1, { dark = el.Dark, rim = el.Primary, alpha = 0.2 })
	-- its front: emitters riding on the ring, throwing pale air streaks and dust up off it, lightning running along it
	local spokes = if budget.lod >= 1 then 10 elseif budget.lod >= 0.5 then 7 else 4
	local a0 = math.random() * math.pi * 2
	local riders = {}
	for i = 1, spokes do
		local a = a0 + i / spokes * math.pi * 2
		local out = Vector3.new(math.cos(a), 0, math.sin(a))
		local holder, att = Common.anchor(CFrame.lookAt(center, center + out), travel + 1.5)
		local e = Common.emitter(att, {
			Texture = Common.Tex.Square,
			Orientation = Enum.ParticleOrientation.VelocityParallel,
			Squash = Common.nseq({ { 0, 3.5 }, { 1, 2 } }),
			Color = Common.seq(WHITE, el.Secondary),
			LightEmission = 0.6,
			Size = Common.nseq({ { 0, 0.12 }, { 1, 0.05 } }),
			Transparency = Common.nseq({ { 0, 0.3 }, { 1, 1 } }),
			Speed = NumberRange.new(speed * 0.8, speed * 1.3),
			EmissionDirection = Enum.NormalId.Front,
			SpreadAngle = Vector2.new(15, 35),
			Acceleration = Vector3.new(0, 18, 0),
			Drag = 2,
			Lifetime = NumberRange.new(0.25, 0.4),
			Rate = 40 * math.max(budget.lod, 0.4),
		})
		table.insert(riders, { holder = holder, e = e, out = out })
	end
	budget:take("emitters", math.min(#riders, 4))
	local t0 = os.clock()
	local nextFork, nextDust = 0, 0
	Kit.every(function(dt)
		local t = os.clock() - t0
		local k = math.min(t / travel, 1)
		local rr = 1.5 + (r - 1.5) * k
		for _, rd in ipairs(riders) do
			local p = center + n * 0.6 + rd.out * rr
			rd.holder.CFrame = CFrame.lookAt(p, p + rd.out + n * 0.35)
		end
		nextFork -= dt
		if nextFork <= 0 and k < 1 then
			-- lightning running along the front of the ring
			nextFork = 0.04
			local a = math.random() * math.pi * 2
			local b = a + 0.35 + math.random() * 0.3
			local p = center + n * 0.5 + Vector3.new(math.cos(a), 0, math.sin(a)) * rr
			local q = center + n * (0.4 + math.random() * 1.6) + Vector3.new(math.cos(b), 0, math.sin(b)) * rr
			Shock.fork(p, q, 0.22, WHITE, 0, 0.06, true)
			Shock.fork(p, q, 0.45, el.Primary, 0.5, 0.05, true)
		end
		nextDust -= dt
		if nextDust <= 0 and k < 1 and budget.lod >= 0.5 then
			nextDust = 0.06
			local a = math.random() * math.pi * 2
			local out = Vector3.new(math.cos(a), 0, math.sin(a))
			local _, att = Common.anchor(CFrame.lookAt(center + out * rr, center + out * (rr + 1) + n * 0.4), 1.5)
			Wind.dust(att, 1, SK.DUST, {
				EmissionDirection = Enum.NormalId.Front,
				SpreadAngle = Vector2.new(20, 20),
				Speed = NumberRange.new(speed * 0.4, speed * 0.6),
				Size = Common.nseq({ { 0, 1.2 }, { 1, 3.5 } }),
				Lifetime = NumberRange.new(0.4, 0.6),
			})
		end
		if k >= 1 then
			for _, rd in ipairs(riders) do
				rd.e.Enabled = false
			end
			return false
		end
		return true
	end)
	-- wind lines combed outward over the floor
	if budget.lod >= 0.5 then
		for i = 1, 4 do
			local a = a0 + i / 4 * math.pi * 2 + 0.4
			local out = Vector3.new(math.cos(a), 0, math.sin(a))
			Wind.streaks(center + out * r * 0.45, out, 1, r * 0.5, { life = 1, spread = 0.5 })
		end
	end
end

-- ===== a struck body: the ring reached it (BodyHit comes when the server's ring does) =====

function StormSlam.hit(point: Vector3, el, data)
	SK.hit(point, el, data)
	local _, spell = Common.element(data.spell)
	if data.down and spell and spell.Carry then -- swept up into the ring's wind (W-046)
		SK.whirlBody(data.victim, el, spell.Carry.Time + 0.2, Kit.budget.new(point, Kit.isMine(nil, data.victim)))
	end
end

return StormSlam
