-- Firestorm Slam look (Epic wave 1, Fire + Wind + Slam = a Slam made of Firestorm, Wizard Combo Spells §6; Knockback
-- + Burn). Server: Forms/Slam.luau ("SlamCharge" / "SlamImpact", option Carry -> Forms/WindCarry.luau). Colours:
-- Config Elements.Firestorm; shared family pieces in Fx/FirestormKit.luau. Reads as Firestorm but is its own spell
-- (W-038): the Rare Firestorm is a ring-wall racing out; this is a fist blow that erupts a column of fire wind and
-- sweeps everyone round it up into little fire whirls of their own.
--
-- In plain words, phase by phase:
--   charge   (pose "FirestormSlam": both fists raised high, the body rising onto its toes) a rune circle the size of
--            the blast burns onto the ground (the telegraph); flame ribbons spiral up off the floor into a ball of
--            fire wind spinning between the raised fists; ash whirls round the feet; a warm floor light grows.
--   slam     (both fists driven down) a hard star at the feet, the fire explosion (Kit.impact), and a column of
--            spinning fire wind erupts round the caster (see-through: the caster stays visible) and towers up for
--            a moment before it flares apart; a skirt of flame and ash rolls out to the edge with a ring of air and
--            crescents of fire wind; cracked, scorched ground with a spiral scorch; a short world dim.
--   victims  (BodyHit) a body it reaches flashes deep orange and is swallowed by a little fire whirl of its own
--            (flames licking up the body) that lifts it, whirls it round (the server carries it, WindCarry) and spits it outward.
--
-- Interface: charge(data, windUp?) (Fx/Slam.luau Own AND Fx/Charge.luau OWN: the second call returns the same
-- charge), impact(data) (Fx/Slam.luau Own), hit(point, el, data) (BodyHit via Fx/init.luau).

local Common = require(script.Parent.Common)
local Ground = require(script.Parent.Ground)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local FR = require(script.Parent.FireReactions)
local FK = require(script.Parent.FirestormKit)

local FirestormSlam = {}

type ChargeState = { t0: number, stop: (cancelled: boolean) -> () }
local active: { [Instance]: ChargeState } = {}

-- the point between the raised fists (R15 hands), or over the head
local function overHead(char: Model, root: BasePart): Vector3
	local r = char:FindFirstChild("RightHand") :: BasePart?
	local l = char:FindFirstChild("LeftHand") :: BasePart?
	if r and l and r:IsA("BasePart") and l:IsA("BasePart") then
		return (r.Position + l.Position) / 2 + Vector3.new(0, 0.8, 0)
	end
	return root.Position + Vector3.new(0, 4, 0)
end

-- ===== charge: fire wind spiralling up into the raised fists =====

function FirestormSlam.charge(data, windUp: number?)
	local char: Model = data.caster
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return nil
	end
	local el, spell = Common.element(data.spell)
	local wu: number = windUp or data.windUp or spell.WindUp or 0.55
	local old = active[char]
	if old and os.clock() - old.t0 < 0.25 then
		return old
	end
	if old then
		old.stop(false)
	end
	local lod = Kit.budget.lod(root.Position, Kit.isMine(char))
	local feet, normal = FR.ground(root.Position, 10)
	local t0 = os.clock()
	local done = false

	-- 1. the telegraph: a rune circle the size of the blast
	local rune = Kit.groundMark("rune", feet, normal, (spell.Radius or 16) * 2, { el = el, life = wu + 0.5 })
	-- 2. ash whirling round the feet
	local _, footAtt = Common.anchor(CFrame.new(feet + normal * 0.5), wu + 2)
	local dust = Common.emitter(
		footAtt,
		FK.ash({
			Rate = 20 * math.max(lod, 0.5),
			Shape = Enum.ParticleEmitterShape.Cylinder,
			ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
			Speed = NumberRange.new(4, 7),
			SpreadAngle = Vector2.new(20, 20),
			EmissionDirection = Enum.NormalId.Top,
			Size = Common.nseq({ { 0, 1 }, { 1, 3 } }),
			Transparency = Common.nseq({ { 0, 0.5 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.4, 0.6),
			RotSpeed = NumberRange.new(200, 360),
		})
	)
	-- 3. the ball of fire wind between the fists: flames corkscrewing round a white-hot heart (real flame carried
	--    round on the spin, one thin ribbon; no mesh cage)
	local ball = FK.spinFire(el, {
		spin = 15,
		life = wu + 3,
		alpha = 0.55,
		ribbons = if lod >= 0.5 then 1 else 0,
		climb = 2.6,
		rings = {
			{ y = -0.35, r = 0.38, n = 3, props = FK.whirlFlame(el, 1.1, 4, { 0.22, 0.32 }, 10) },
		},
	})
	local heart = Common.part({
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * 0.1,
		Color = el.Core,
		Material = Enum.Material.Neon,
		Transparency = 0.15,
	})
	-- 4. flame tongues spiralling up from the floor into the fists (two orbiting emitters climbing)
	local climbers = {}
	for i = 1, 2 do
		local _, a = Common.anchor(CFrame.new(feet), wu + 2)
		local e = Common.emitter(
			a,
			FR.flame({
				Color = Common.seq(el.Secondary, el.Primary),
				Rate = 36,
				Speed = NumberRange.new(0.5, 1.5),
				SpreadAngle = Vector2.new(30, 30),
				Size = Common.nseq({ { 0, 1.2 }, { 1, 0.3 } }),
				Lifetime = NumberRange.new(0.2, 0.3),
				LightEmission = 0.45,
			})
		)
		climbers[i] = { att = a, em = e, phase = i * math.pi }
	end
	local embers = Common.emitter(
		footAtt,
		FR.embers(el, {
			Rate = 20 * lod,
			Speed = NumberRange.new(6, 12),
			SpreadAngle = Vector2.new(50, 50),
			EmissionDirection = Enum.NormalId.Top,
			Drag = 1.5,
			Lifetime = NumberRange.new(0.5, 0.9),
		})
	)
	local light = Kit.floorLight(feet, el.Light, 14, 2.2, 0.5, { grow = wu })
	Common.sound("SlamCharge", root)
	Common.sound("GustCast", root)

	Kit.every(function(dt)
		if done or not root.Parent then
			return false
		end
		local k = math.clamp((os.clock() - t0) / math.max(wu, 0.05), 0, 1)
		local e = 1 - (1 - k) ^ 2
		local top = overHead(char, root)
		local s = 0.4 + 1.3 * e
		ball.place(CFrame.new(top), s * 1.25, s, dt)
		for _, em in ipairs(ball.emitters) do
			em.Rate = 8 + 22 * e
		end
		heart.Size = Vector3.one * (0.15 + 0.45 * e)
		heart.CFrame = CFrame.new(top)
		local t = os.clock() - t0
		for _, c in ipairs(climbers) do
			-- each climbs the body in a spiral, from the floor to the fists, again and again
			local u = (t * 2.2 + c.phase / math.pi * 0.5) % 1
			local a = t * 11 + c.phase
			local r = 2.2 * (1 - u) + 0.4
			local p = feet:Lerp(top, u) + Vector3.new(math.cos(a) * r, 0, math.sin(a) * r)
			c.att.WorldPosition = p
			c.em.Rate = 20 + 50 * e
		end
		dust.Rate = (12 + 28 * e) * math.max(lod, 0.5)
		return true
	end)

	local state: ChargeState
	state = {
		t0 = t0,
		stop = function(cancelled: boolean)
			if done then
				return
			end
			done = true
			if active[char] == state then
				active[char] = nil
			end
			dust.Enabled = false
			embers.Enabled = false
			for _, c in ipairs(climbers) do
				c.em.Enabled = false
			end
			if rune then
				rune:stop()
			end
			local parts = { heart }
			ball.off()
			if cancelled then
				Common.cleanup(ball.part, 0.3)
			else
				ball.destroy() -- (the slam's own fire takes over)
			end
			if cancelled then
				Kit.popLight(light, true)
				Kit.fade(parts, 0.2, { thin = "XZ" })
				Kit.sparks(
					heart.Position,
					14,
					{ el = el, speed = { 10, 20 }, gravity = 50, life = { 0.2, 0.4 }, lod = lod }
				)
				Common.sound("CastFizzle", root.Position)
			else
				Kit.popLight(light)
				-- the ball is driven down with the fists
				for _, p in ipairs(parts) do
					Common.tween(p, 0.08, { CFrame = CFrame.new(feet + normal), Size = p.Size * 0.4 })
					Common.cleanup(p, 0.09)
				end
			end
		end,
	}
	active[char] = state
	local conn
	conn = Common.Cancelled.Event:Connect(function(caster)
		if caster == char then
			conn:Disconnect()
			state.stop(true)
		end
	end)
	task.delay(wu + 1, function()
		conn:Disconnect()
		state.stop(false)
	end)
	return state
end

-- ===== the slam =====

function FirestormSlam.impact(data)
	local el, spell = Common.element(data.spell)
	local char: Model = data.caster
	local st = active[char]
	if st then
		st.stop(false)
	end
	local center: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local radius: number = data.radius or spell.Radius or 16
	local mine = Kit.isMine(char)

	-- frame 1: the fire explosion at the feet (a hard star, fire, sparks, a ring, embers, smoke)
	local budget = Kit.impact(center, {
		el = el,
		normal = normal,
		size = 1.3,
		mine = mine,
		mark = "magma",
		markSize = 8,
		markOpts = { coolTime = 2.2 },
		sound = "SlamImpact",
		shake = 0.4,
		light = false, -- (the blow-out below lights the floor)
	})
	Kit.stage({ from = center, hold = 0.12, worldOnly = true, tint = el.Light, world = 0.22 })

	-- the column of fire wind erupting round the caster: see-through, towering for a moment, then flaring apart
	local col = FK.whirl(el, {
		where = function()
			return center
		end,
		time = 0.75,
		height = 15,
		width = 7,
		grow = 0.1,
		alpha = 0.7,
		spin = 14,
		lod = budget.lod,
		flames = 1.4,
	})
	task.delay(0.55, col.flare)

	-- the blast of fire wind rolling out to the edge
	FK.blowOut(center, normal, radius, el, budget, { time = 0.32, star = 9, crescents = 6 })
	Common.sound("GustCast", center)

	-- the ground: cracks, a spiral scorch, rocks thrown up
	local look = Ground.find(center + normal, normal, 4)
	Ground.crack(center, normal, 6)
	Ground.scorch(center, normal, radius * 1.1, 3.5, 0.35)
	FK.scorch(center, normal, radius, el, 3)
	if look then
		Mesh.throwRocks(center, normal, 5, look, if budget.lod >= 0.5 then 6 else 3, 0.8)
	end
	-- embers drifting up after
	task.delay(0.3, function()
		local jobs = {}
		for i = 1, 8 do
			local a = (i / 8) * math.pi * 2
			jobs[i] = { at = center + Vector3.new(math.cos(a) * radius * 0.6, 2, math.sin(a) * radius * 0.6), n = 2 }
		end
		Kit.emitMany(
			FR.embers(el, {
				Speed = NumberRange.new(3, 8),
				SpreadAngle = Vector2.new(60, 60),
				EmissionDirection = Enum.NormalId.Top,
				Drag = 1,
				Acceleration = Vector3.new(0, 3, 0),
				Lifetime = NumberRange.new(0.9, 1.5),
			}),
			jobs,
			{ lanes = 2, budget = budget }
		)
	end)
	Common.shake(if mine then 0.5 else 0.3, 0.3, center, 50)
end

-- ===== a body caught: swallowed by a fire whirl of its own =====

local lastHit: { [Instance]: number } = setmetatable({}, { __mode = "k" }) :: any
function FirestormSlam.hit(point: Vector3, el, data)
	FK.hit(point, el, data)
	local victim: Model? = data and data.victim
	if not victim or not data.down then
		return -- (a body that can't be knocked down isn't carried: it only gets the shove)
	end
	local now = os.clock()
	if now - (lastHit[victim] or -10) < 1 then
		return
	end
	lastHit[victim] = now
	local spell = Common.Config.Spells.List[data.spell] or {}
	local carry = spell.Carry or { Time = 0.8, Rise = 6 }
	local root = victim:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	local base = point.Y - 3
	-- (the server carries it limp: WindCarry; this only draws the fire wind round it)
	FK.whirl(el, {
		where = function()
			if not root.Parent then
				return nil
			end
			return Vector3.new(root.Position.X, base, root.Position.Z)
		end,
		time = carry.Time or 0.8,
		height = (carry.Rise or 6) + 5,
		width = 4.5,
		lod = Kit.budget.lod(point, Kit.isMine(nil, victim)),
		alpha = 0.66,
		grow = 0.15,
		body = victim, -- flames licking up the body as it is carried
	})
end

return FirestormSlam
