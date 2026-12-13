-- Blizzard look (Rare reaction Frost + Wind, Wizard Combo Spells §4 row 9: "a snowstorm area that slows heavily").
-- Source "BothHands", pose "Blizzard". Server: Forms/IceField.luau (Field "Storm"), which sends SpellStep cast and
-- tick to this module. Colours: Elements.Blizzard (pale snow blue, white snow, grey storm cloud).
--
--   charge  both hands whirl overhead: thin white wind ribbons (Wind.vortex) spin round a knot of snow between the
--           palms and tighten, snow specks are sucked in, cold mist spills down; a modest cold light grows.
--   release frame one: a white star between the hands and a pale crescent along the throw; a ball of driven snow
--           flies to the spot. The warning: a frost rune marks the storm's edge, snow starts to swirl in low
--           over it and the light dims (the world dims a little: Kit.stage, world only).
--   storm   the storm hits at once at full size: a grey cloud deck spins overhead, wind ribbons race round the
--           column at three heights, driven snow streaks whip round it (sideways, fast, thin), big soft snow mist
--           rolls inside, the ground frosts over with snow glitter; a short cold floor light. Bodies inside flash
--           ice blue (once a second) and snow bursts off them.
--   end     the wind drops: a last ring of gust races out along the ground, the cloud and mist thin away, a frost
--           sheet and a little drifting snow stay, then fade.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Common = require(script.Parent.Common)
local Frost = require(script.Parent.Frost)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Wind = require(script.Parent.Wind)
local Targets = require(ReplicatedStorage:WaitForChild("Shared").Modules.Targets)

local Blizzard = {}

local WHITE = Color3.new(1, 1, 1)
-- the hit overlay: a saturated ice blue (a pale fill reads as a white ghost: review 2026-12-10)
local OVERLAY = Color3.fromRGB(80, 170, 245)

local lastOverlay: { [Instance]: number } = {}

local function overlay(victim: Model?)
	if not victim then
		return false
	end
	local t = os.clock()
	if t - (lastOverlay[victim] or -9) < 1 then
		return false
	end
	lastOverlay[victim] = t
	Kit.hitOverlay(victim, OVERLAY, 0.35)
	return true
end

-- ===== charge =====

function Blizzard.charge(data, windUp: number)
	local char: Model = data.caster
	local el = Common.element(data.spell)
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local p0 = char and Common.castPoint(char, data.spell)
	if not root or not p0 then
		return nil
	end
	local mine = Kit.isMine(char)
	local budget = Kit.budget.new(p0, mine)
	-- between the hands, raised overhead (the pose lifts both hands; follow the hands when they exist)
	local function knot(): Vector3?
		if not char.Parent then
			return nil
		end
		local rh = char:FindFirstChild("RightHand") :: BasePart?
		local lh = char:FindFirstChild("LeftHand") :: BasePart?
		if rh and lh and rh:IsA("BasePart") and lh:IsA("BasePart") then
			return rh.Position:Lerp(lh.Position, 0.5) + Vector3.new(0, 0.4, 0)
		end
		return Common.castPoint(char, data.spell)
	end
	local holder, att = Common.anchor(CFrame.new(p0), windUp + 1.5)
	local vortex = Wind.vortex({ n = 5, color = el.Primary, life = windUp + 1 })
	local snow = Common.emitter(att, {
		Texture = Common.Tex.Spark4,
		Color = Common.seq(WHITE, el.Secondary),
		LightEmission = 0.8,
		Size = Common.nseq({ { 0, 0 }, { 0.3, 0.2 }, { 1, 0.05 } }),
		Speed = NumberRange.new(-12, -7),
		Shape = Enum.ParticleEmitterShape.Sphere,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		Lifetime = NumberRange.new(0.25, 0.3),
		Rate = math.max(budget:take("particles", 36) / math.max(windUp, 0.1), 1),
		LockedToPart = true,
	})
	snow.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
	local spill = Common.emitter(
		att,
		Frost.mist({
			LightEmission = 0.2,
			LightInfluence = 0.5,
			Size = Common.nseq({ { 0, 0.8 }, { 1, 2.4 } }),
			Transparency = Common.nseq({ { 0, 1 }, { 0.3, 0.6 }, { 1, 1 } }),
			Speed = NumberRange.new(0.5, 1.5),
			Acceleration = Vector3.new(0, -6, 0),
			Lifetime = NumberRange.new(0.6, 0.8),
			Rate = 10,
		})
	)
	local light = Kit.floorLight(root.Position, el.Light, 10, 1.6, 0.4, { budget = budget, grow = windUp })
	Common.sound("GustCast", holder)

	local done = false
	Kit.every(function(_dt, t)
		if done then
			return false
		end
		local p = knot()
		if not p then
			return true
		end
		holder.CFrame = CFrame.new(p)
		local k = math.min(t / windUp, 1)
		vortex.update(p, 2.6 - 1.6 * k, 7 + 9 * k, 1.4 - 0.6 * k, 0)
		return true
	end)
	local function stop(cancelled: boolean)
		if done then
			return
		end
		done = true
		snow.Enabled = false
		spill.Enabled = false
		vortex.stop()
		if cancelled then
			Kit.popLight(light, true)
			Frost.puff(holder.Position, 3, 0.9, budget)
			Common.sound("CastFizzle", holder)
		else
			Kit.popLight(light)
		end
	end
	return { stop = stop }
end

local storm: (any, Vector3, Vector3, number, number, number, any, boolean, any) -> () -- (below)

-- ===== release + warning =====

-- the thrown snowball: a white core streaking along an arc with a snow trail and mist behind it
local function throwBall(from: Vector3, to: Vector3, time: number, el)
	local holder, att = Common.anchor(CFrame.new(from), time + 1)
	local tr = Frost.trail(holder, 0.7, 0.18, 0)
	local mist = Common.emitter(
		att,
		Frost.mist({
			Size = Common.nseq({ { 0, 1 }, { 1, 2.2 } }),
			Transparency = Common.nseq({ { 0, 0.4 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.3, 0.45),
			Rate = 40,
		})
	)
	local core = Common.emitter(att, {
		Texture = Common.Tex.Spark4,
		Color = Common.seq(WHITE, el.Secondary),
		LightEmission = 1,
		Size = Common.nseq({ { 0, 1.4 }, { 1, 0 } }),
		Lifetime = NumberRange.new(0.06),
		Rate = 60,
		Speed = NumberRange.new(0),
		LockedToPart = true,
	})
	local mid = from:Lerp(to, 0.5) + Vector3.new(0, (to - from).Magnitude * 0.2 + 2, 0)
	Kit.every(function(_dt, t)
		if not holder.Parent then
			return false
		end
		local k = math.min(t / time, 1)
		holder.CFrame = CFrame.new(from:Lerp(mid, k):Lerp(mid:Lerp(to, k), k))
		if k >= 1 then
			tr.Enabled = false
			mist.Enabled = false
			core.Enabled = false
			return false
		end
		return true
	end)
end

-- data: caster, spell, origin, point, normal, warning, duration
function Blizzard.cast(data)
	local el, spell = Common.element(data.spell)
	local caster: Model? = data.caster
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local warning: number = data.warning or 0.5
	local duration: number = data.duration or spell.Duration or 4.5
	local radius: number = spell.Radius or 12
	local height: number = spell.Height or 14
	local mine = Kit.isMine(caster)

	-- the release between the hands
	local from = (caster and Common.castPoint(caster, data.spell)) or data.origin
	if from then
		local aim = (point - from)
		aim = if aim.Magnitude > 1e-3 then aim.Unit else Vector3.zAxis
		Kit.starFlash(from, el.Primary, 4, 2, { pop = false })
		Kit.slash(CFrame.lookAt(from, from + aim) * CFrame.Angles(0, 0, math.rad(-20)), {
			el = el,
			size = 5,
			time = 0.18,
			sweep = 0.9,
		})
		throwBall(from, point + normal * 3, math.min(warning * 0.7, 0.35), el)
	end
	Common.sound("GustCast", point)

	-- the warning: a rune at the storm's edge and snow swirling in low over the area
	Kit.groundMark("rune", point, normal, radius * 2, { el = el, life = warning + 0.1 })
	local lowSwirl = Wind.vortex({ n = 4, color = el.Primary, life = warning + 0.6 })
	Kit.every(function(_dt, t)
		local k = math.min(t / warning, 1)
		lowSwirl.update(point + normal * 1.2, radius * (1.15 - 0.25 * k), 3 + 4 * k, 2, 0)
		if t >= warning then
			lowSwirl.stop()
			return false
		end
		return true
	end)
	-- the world dims a little for the storm (world only: the snow keeps its full brightness)
	local stage = Kit.stage({
		manual = true,
		from = point,
		range = 160,
		worldOnly = true,
		world = 0.3,
		tint = el.Light,
		desaturate = 0.15,
	})
	task.delay(warning, function()
		storm(data, point, normal, radius, height, duration, el, mine, stage)
	end)
end

-- ===== the storm =====

function storm(data, point: Vector3, normal: Vector3, r: number, h: number, duration: number, el, mine: boolean, stage)
	local caster: Model? = data.caster
	local budget = Kit.budget.new(point, mine)
	local base = point + normal * 0.2

	-- frame one: the hit lands at full size
	Kit.starFlash(point + normal * 3, WHITE, 10, 2, { pop = false })
	Wind.ring(Mesh.up(base + normal * 0.4, normal), r * 0.3, r * 1.15, 0.3, el.Secondary, 0.1)
	Kit.floorLight(point, el.Light, r * 1.2, 1.6, 0.8, { budget = budget })
	Common.sound("CloudCast", point)
	Common.shake(0.25, 0.3, point, 50)
	stage:pulse(2, 3)
	for _, b in ipairs(Targets.all()) do
		local br = b ~= caster and Targets.root(b)
		if br and (br.Position - point).Magnitude <= r + 1 then
			overlay(b)
		end
	end

	-- the ground frosts over (cracks, a white frost glow, a dark-blue stain) and glitters
	Kit.groundMark("frost", point, normal, r * 2.2, { el = el, life = duration + 1.6 })
	Frost.frostSheet(point, normal, r * 2.3, duration + 2.5, el)

	-- the column's volume: one invisible part the size of the storm that every volume emitter fills
	local vol = Common.part({
		Size = Vector3.new(r * 1.7, h * 0.85, r * 1.7),
		CFrame = Mesh.up(base + normal * h * 0.45, normal),
		Transparency = 1,
	})
	Common.cleanup(vol, duration + 2.5)
	local cloudPart = Common.part({
		Size = Vector3.new(r * 2, 1, r * 2),
		CFrame = Mesh.up(base + normal * h, normal),
		Transparency = 1,
	})
	Common.cleanup(cloudPart, duration + 3)

	-- the grey cloud deck overhead, spinning (self-lit a little so it reads against a dark sky)
	local cloud = Common.emitter(
		cloudPart,
		Kit.flip("SmokeRoll", {
			Color = Common.seq(el.Dark, el.Dark:Lerp(el.Primary, 0.25)),
			LightEmission = 0.05,
			LightInfluence = 0.3,
			Size = Common.nseq({ { 0, 6 }, { 1, 10 } }),
			Transparency = Common.nseq({ { 0, 1 }, { 0.2, 0.35 }, { 0.8, 0.45 }, { 1, 1 } }),
			Speed = NumberRange.new(0.5, 1.5),
			Rotation = NumberRange.new(0, 360),
			RotSpeed = NumberRange.new(30, 60),
			Lifetime = NumberRange.new(1.8, 2.4),
			Rate = math.max(budget:take("particles", 30) / duration, 2),
		})
	)
	-- soft snow mist rolling inside the column
	local inner = Common.emitter(
		vol,
		Frost.mist({
			Color = ColorSequence.new(el.Secondary),
			LightEmission = 0.35,
			Size = Common.nseq({ { 0, 3 }, { 1, 6 } }),
			Transparency = Common.nseq({ { 0, 1 }, { 0.25, 0.72 }, { 0.75, 0.78 }, { 1, 1 } }),
			Speed = NumberRange.new(1, 3),
			Lifetime = NumberRange.new(1, 1.4),
			Rate = math.max(budget:take("particles", 40) / duration, 2),
		})
	)
	-- snow glitter hanging in it
	local glitter = Common.emitter(
		vol,
		Frost.glitterProps({
			Rate = math.max(budget:take("particles", 30) / duration, 2),
			Lifetime = NumberRange.new(0.5, 1),
		})
	)

	-- driven snow: thin streaks thrown sideways round the column from spinning spokes (each emitter's Front is the
	-- tangent of its circle, and the spokes turn, so the streaks whip round)
	local spokes = {}
	local streakRate = math.max(budget:take("particles", 110) / duration / 3, 4)
	for i = 1, 3 do
		local holder, att = Common.anchor(CFrame.new(base), duration + 1.5)
		local e = Common.emitter(att, {
			Texture = Common.Tex.Square,
			Orientation = Enum.ParticleOrientation.VelocityParallel,
			Color = Common.seq(WHITE, el.Secondary),
			LightEmission = 0.9,
			LightInfluence = 0,
			Squash = Common.nseq({ { 0, 2.5 }, { 1, 1.5 } }),
			Size = Common.nseq({ { 0, 0.14 }, { 1, 0.05 } }),
			Speed = NumberRange.new(30, 48),
			Drag = 1.2,
			Acceleration = Vector3.new(0, -4, 0),
			SpreadAngle = Vector2.new(18, 30),
			EmissionDirection = Enum.NormalId.Front,
			Lifetime = NumberRange.new(0.35, 0.55),
			Rate = streakRate,
		})
		table.insert(spokes, {
			holder = holder,
			e = e,
			phase = i / 3 * math.pi * 2,
			rad = r * (0.35 + 0.25 * i),
			y = h * (0.15 + 0.22 * i),
		})
	end
	-- wind ribbons racing round the column at three heights
	local ribbons = {}
	for i = 1, 3 do
		table.insert(ribbons, {
			v = Wind.vortex({ n = 4, color = el.Primary, life = duration + 1.5 }),
			y = h * (0.12 + 0.3 * (i - 1)),
			rad = r * (0.95 - 0.18 * (i - 1)),
			speed = 4.5 + i,
		})
	end

	local alive = true
	local ending = false
	Kit.every(function(_dt, t)
		if not alive then
			return false
		end
		for _, sp in ipairs(spokes) do
			local a = sp.phase + t * 3.2
			local pos = base + Vector3.new(math.cos(a) * sp.rad, sp.y, math.sin(a) * sp.rad)
			local tangent = Vector3.new(-math.sin(a), -0.08, math.cos(a))
			sp.holder.CFrame = CFrame.lookAt(pos, pos + tangent)
		end
		if not ending then
			for _, rb in ipairs(ribbons) do
				rb.v.update(base + Vector3.new(0, rb.y, 0), rb.rad, rb.speed, h * 0.25, 0)
			end
		end
		return true
	end)

	-- the end: the wind drops, a last gust ring races out along the ground, the ribbons widen and thin away
	task.delay(duration, function()
		ending = true
		for _, sp in ipairs(spokes) do
			sp.e.Enabled = false
		end
		cloud.Enabled = false
		inner.Enabled = false
		glitter.Enabled = false
		Wind.ring(Mesh.up(base + normal * 0.5, normal), r * 0.8, r * 1.6, 0.45, el.Secondary, 0.25)
		Frost.puff(base + normal * 1.5, 4, 3, Kit.budget.new(point, mine))
		stage:release()
		local t0 = os.clock()
		Kit.every(function()
			local k = math.min((os.clock() - t0) / 0.6, 1)
			for _, rb in ipairs(ribbons) do
				rb.v.update(base + Vector3.new(0, rb.y, 0), rb.rad * (1 + 0.3 * k), rb.speed, h * 0.25, k)
			end
			if k >= 1 then
				alive = false
				for _, rb in ipairs(ribbons) do
					rb.v.stop()
				end
				return false
			end
			return true
		end)
	end)
	-- safety: the stage always comes back
	task.delay(duration + 1, function()
		stage:release()
	end)
end

-- ===== ticks: bodies inside =====

-- data: caster, spell, point, hits = { { victim, level, damage } }
function Blizzard.tick(data)
	local el = Common.element(data.spell)
	for _, h in ipairs(data.hits or {}) do
		local victim: Model? = h.victim
		local vr = victim and Targets.root(victim)
		if vr and overlay(victim) then
			-- snow bursting off the body, blown round
			local _, att = Common.anchor(CFrame.new(vr.Position), 1.2)
			Frost.chips(att, 6, {
				Texture = Common.Tex.Spark4,
				Color = Common.seq(WHITE, el.Secondary),
				Size = Common.nseq({ { 0, 0.3 }, { 1, 0 } }),
				SpreadAngle = Vector2.new(180, 180),
				Speed = NumberRange.new(6, 12),
			})
			Frost.puff(vr.Position, 2, 1.2, Kit.budget.new(vr.Position, false))
		end
	end
end

return Blizzard
