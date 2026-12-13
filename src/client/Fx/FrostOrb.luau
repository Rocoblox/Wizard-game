-- Frost Orb look (Frost + Bolt with Explode, Source RightHand; VFX overhaul phase C, frost reel "Frost orb +
-- shatter impact": Docs/VfxReference/frost_breakdown.md section 4). No wand: the orb is cupped and grown in the
-- right palm, then thrown (CastPose "FrostOrb").
--
-- In plain words, phase by phase:
--   charge   motes pulled into the palm, a cold breath; a small orb forms on the palm (white flash, then the
--            orb look) and swells until the throw.
--   release  a star flash, a razor ring and lavender streaks at the hand, a puff of mist.
--   flight   a slow orb that grows as it flies: a deep-teal swirling inside (a Neon ball with a turning vortex
--            sprite), a bright white rim that always faces the camera (a ring sprite: the reel's fresnel edge),
--            a white-hot heart, a long smoky frost-mist trail, glitter, and every 0.3 s a thin white-lavender
--            crescent of wind curling in front of it.
--   impact   the orb is gone on one frame: a 3-frame star, a flat white flash on the ground, a short floor light;
--            next frame a clump of solid crystals bursts out of the spot (hemisphere, two waves) and a thin white
--            shock ring races out to the blast's reach while ice chunks tumble outward and shrink; frost mist rolls
--            out low, a frost mark and sheen cover the ground, everyone in the blast flashes frost blue.
--            ~1.3 s later the crystals glow white and pop one by one (Kit.removeInOrder).
--
-- Interface (Fx/Bolt.luau Own + Fx/Charge.luau OWN): charge / muzzle / make / step / stop / impact / late.

local Common = require(script.Parent.Common)
local Frost = require(script.Parent.Frost)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)

local FrostOrb = {}

local WHITE, ICE, EDGE, LAVENDER, DEEP = Frost.WHITE, Frost.ICE, Frost.EDGE, Frost.LAVENDER, Frost.DEEP
local D0, D1 = 1.8, 3.2 -- flight diameter at the hand / after GROW_TIME
local GROW_TIME = 1
local HOLD = 1.3
local SLASH_EVERY = 0.3

-- ===== the orb (palm and flight share it) =====

type Orb = { root: BasePart, set: (cf: CFrame, d: number) -> (), rim: ParticleEmitter, swirl: ParticleEmitter }

local function makeOrb(cf: CFrame, d: number, lod: number): Orb
	local body = Common.part({ -- the swirling deep-teal inside
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * d * 0.92,
		CFrame = cf,
		Color = DEEP:Lerp(ICE, 0.3),
		Transparency = 0.2,
	})
	local heart = Common.part({
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * d * 0.34,
		CFrame = cf,
		Color = WHITE,
		Parent = body,
	})
	local att = Instance.new("Attachment")
	att.Parent = body
	-- the rim: a thin bright ring sprite facing the camera, drawn just in front of the ball
	local rim = Common.emitter(att, {
		Texture = Common.Tex.RingSharp,
		Color = Common.seq(EDGE),
		LightEmission = 1,
		Size = NumberSequence.new(d * 1.02),
		Transparency = Common.nseq({ { 0, 0.1 }, { 1, 0.25 } }),
		Rotation = NumberRange.new(0, 360),
		Lifetime = NumberRange.new(0.08, 0.1),
		Rate = 24,
		LockedToPart = true,
		ZOffset = 0.6,
	})
	-- the swirl bands inside: a turning vortex sprite, darker teal to ice
	local swirl = Common.emitter(att, {
		Texture = Common.Tex.Vortex,
		Color = Common.seq(ICE, DEEP),
		LightEmission = 0.7,
		Size = NumberSequence.new(d * 0.85),
		Transparency = Common.nseq({ { 0, 0.5 }, { 0.5, 0.35 }, { 1, 1 } }),
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(160, 240),
		Lifetime = NumberRange.new(0.3, 0.4),
		Rate = math.max(math.floor(12 * lod + 0.5), 4),
		LockedToPart = true,
		ZOffset = 0.3,
	})
	local orb = { root = body, rim = rim, swirl = swirl } :: any
	function orb.set(c: CFrame, dd: number)
		body.CFrame = c
		heart.CFrame = c
		body.Size = Vector3.one * dd * 0.92
		heart.Size = Vector3.one * dd * 0.34
		rim.Size = NumberSequence.new(dd * 1.02)
		swirl.Size = NumberSequence.new(dd * 0.85)
	end
	return orb :: Orb
end

local function hideOrb(orb: Orb)
	orb.rim.Enabled = false
	orb.rim:Clear()
	orb.swirl.Enabled = false
	orb.swirl:Clear()
	for _, p in ipairs({ orb.root, orb.root:FindFirstChildWhichIsA("BasePart") }) do
		if p then
			(p :: BasePart).Transparency = 1
		end
	end
end

-- ===== charge: the orb grows in the palm =====

function FrostOrb.charge(data, windUp: number)
	local char: Model = data.caster
	local base = Frost.palmCharge(data, windUp, { pieces = {}, motes = 30 })
	if not base then
		return nil
	end
	local p0 = Frost.palm(char, data.spell, 0.5)
	if not p0 then
		return base
	end
	local lod = Kit.budget.lod(p0, Kit.isMine(char))
	local orb: Orb? = nil
	local done = false
	local formAt = windUp * 0.2
	Frost.everyFrame(function(_dt, t)
		if done then
			return false
		end
		local k = math.clamp((t - formAt) / math.max(windUp - formAt, 0.05), 0, 1)
		local d = 0.5 + 0.9 * k
		local p = Frost.palm(char, data.spell, d * 0.5 + 0.05)
		if not p then
			return true
		end
		if not orb and t >= formAt then
			orb = makeOrb(CFrame.new(p), d, lod)
			Kit.starFlash(p, data and Common.element(data.spell).Primary or ICE, 1.6, 2, { pop = false })
		end
		if orb then
			orb.set(CFrame.new(p) * CFrame.Angles(0, t * 4, 0), d)
		end
		return true
	end)
	local handle = {}
	function handle.stop(cancelled: boolean)
		done = true
		base.stop(cancelled)
		if orb then
			local pos = orb.root.Position
			hideOrb(orb)
			Common.cleanup(orb.root, 0.3)
			if cancelled then
				Frost.puff(pos, 3, 1, nil)
			end
		end
	end
	return handle
end

-- ===== release =====

function FrostOrb.muzzle(origin: Vector3, dir: Vector3, el, data)
	local budget = Kit.budget.new(origin, Kit.isMine(data and data.caster))
	Kit.starFlash(origin, el.Primary, 4.5, 2)
	Mesh.play("RingThin", {
		cf = Mesh.up(origin, dir),
		scale = Vector3.new(0.6, 3, 0.6),
		grow = Vector3.new(2.6, 0.2, 2.6),
		time = 0.18,
		hold = 0,
		color = EDGE,
		alpha = { 0, 1 },
	})
	Frost.streaks(origin, 14, { dir = dir, spread = 30, speed = { 30, 60 }, budget = budget })
	Frost.puff(origin, 4, 1.2, budget, { Speed = NumberRange.new(2, 6), Lifetime = NumberRange.new(0.6, 0.9) })
	Common.sound("OrbCast", origin)
end

-- ===== flight =====

local orbs: { [BasePart]: Orb } = setmetatable({}, { __mode = "k" }) :: any

function FrostOrb.make(origin: Vector3, dir: Vector3, _el, data)
	local lod = Kit.budget.lod(origin, Kit.isMine(data and data.caster))
	local orb = makeOrb(CFrame.lookAt(origin, origin + dir), D0, lod)
	local core = orb.root
	orbs[core] = orb
	-- the smoky frost-mist trail and a white streak, glitter left hanging
	local att = Instance.new("Attachment")
	att.Parent = core
	Common.emitter(
		att,
		Frost.mist({
			Rate = math.floor(30 * lod + 0.5),
			LightEmission = 0.35,
			Size = Common.nseq({ { 0, D0 * 0.8 }, { 1, D1 * 1.1 } }),
			Transparency = Common.nseq({ { 0, 0.4 }, { 0.5, 0.65 }, { 1, 1 } }),
			Speed = NumberRange.new(0.3, 1.2),
			Acceleration = Vector3.new(0, -1.5, 0),
			Lifetime = NumberRange.new(0.6, 0.9),
		})
	)
	local tr = Frost.trail(core, D0 * 0.6, 0.3, 0.25)
	tr.Color = ColorSequence.new(WHITE, EDGE)
	tr.Name = "Streak"
	Common.emitter(att, Frost.glitterProps({ Rate = math.floor(14 * lod + 0.5), Lifetime = NumberRange.new(0.5, 0.9) }))
	return core
end

function FrostOrb.step(entry, pos: Vector3, dir: Vector3, dt: number)
	entry.t = (entry.t or 0) + dt
	local t = entry.t
	local orb = orbs[entry.core]
	if not orb then
		return
	end
	local k = math.min(t / GROW_TIME, 1)
	local d = D0 + (D1 - D0) * (1 - (1 - k) ^ 2)
	orb.set(CFrame.lookAt(pos, pos + dir) * CFrame.Angles(0, 0, t * 2), d)
	entry.d = d
	-- a thin crescent of wind curling in front of / under the orb
	entry.nextSlash = (entry.nextSlash or 0.05) - dt
	if entry.nextSlash <= 0 then
		entry.nextSlash = SLASH_EVERY
		local roll = math.rad(-40 + math.random() * 80)
		Kit.slash(
			CFrame.lookAt(pos + dir * d * 0.35, pos + dir * 2) * CFrame.Angles(0, 0, roll) * CFrame.new(0, -d * 0.25, 0),
			{
				color = LAVENDER,
				core = WHITE,
				size = d * 1.5,
				time = 0.2,
				sweep = 0.6,
				darkCopy = false,
				drift = dir * 20,
			}
		)
	end
end

function FrostOrb.stop(entry, _data)
	local core = entry.core
	local orb = orbs[core]
	orbs[core] = nil
	if orb then
		hideOrb(orb)
	end
	for _, d in ipairs(core:GetDescendants()) do
		if d:IsA("ParticleEmitter") or d:IsA("Trail") then
			d.Enabled = false
		end
	end
	Common.cleanup(core, 1.2)
end

-- ===== impact =====

function FrostOrb.late(entry, data)
	if data.victim and not (entry and entry.overlaid) then
		if entry then
			entry.overlaid = true
		end
		Kit.hitOverlay(data.victim, Common.element(data.spell).Primary)
	end
end

function FrostOrb.impact(data, el, entry)
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local caster = data.caster
	local mine = Kit.isMine(caster, data.victim)
	local budget = Kit.budget.new(point, mine)

	if data.fizzle then -- melted out at the end of its range: a white blink and a last cold puff
		Kit.starFlash(point, EDGE, 2.5, 2, { streak = false, pop = false })
		Frost.puff(point, 4, 1.6, budget)
		return
	end

	local spell = Common.Config.Spells.List[data.spell]
	local r = (spell and spell.Explode and spell.Explode.Radius) or 10
	local d = (entry and entry.d) or D1
	-- on the ground if the blast is near it, else out of what it hit
	local gp, gn, found = Frost.groundUnder(point + normal * 0.5, nil, r * 0.6)
	local onGround = found and (point - gp).Magnitude < r * 0.6
	local from = if onGround then gp else point
	local up = if onGround then gn else normal

	-- f0: star, ground flash, floor light
	Kit.starFlash(from + up * 1.5, el.Primary, 9, 3)
	if onGround then
		Frost.groundFlash(from, up, d * 2)
	end
	Kit.floorLight(from, el.Light, r * 1.2, 2.2, 0.6, { budget = budget, reach = 8 })
	Common.sound("OrbImpact", from)
	Common.sound("ShardImpact", from)
	Common.shake(0.35, 0.25, from, 40)

	-- f1/f2: the clump of crystals bursting out (hemisphere round `up`), two waves a frame apart
	local made: { Frost.Crystal } = {}
	local spin = math.random() * math.pi * 2
	for wave = 1, 2 do
		Frost.afterFrames(wave, function()
			local n = if wave == 1 then 5 else 6
			for i = 1, n do
				local a = spin + (i / n) * math.pi * 2 + wave * 0.5 + (math.random() - 0.5) * 0.3
				local o = Frost.outDir(up, a)
				local elev = math.rad(if wave == 1 then 50 + math.random() * 25 else 22 + math.random() * 14)
				local dir = (o * math.cos(elev) + up * math.sin(elev)).Unit
				local len = r * (if wave == 1 then 0.38 + math.random() * 0.1 else 0.28 + math.random() * 0.08)
				local name = if wave == 1
					then (if i % 2 == 0 then "CrystalSpireB" else "CrystalArm")
					else "CrystalShardC"
				local c = Frost.crystal(
					name,
					Mesh.along(from + o * (0.6 + wave * 0.4) - up * 0.25, dir, (math.random() - 0.5) * 0.6),
					len,
					if name == "CrystalShardC" then 1.6 elseif name == "CrystalArm" then 1.2 else 0.9
				)
				if c then
					Frost.grow(c)
					table.insert(made, c)
				end
			end
			if wave == 1 then
				Kit.starFlash(from + up * 2, EDGE, 6, 2, { pop = false })
				-- the thin white shock ring racing out to the blast's reach, cooling to ice
				Mesh.play("RingThin", {
					cf = Mesh.up(from + up * 0.12, up),
					scale = Vector3.new(d * 0.5, 3, d * 0.5),
					grow = Vector3.new(r * 2 / d, 0.3, r * 2 / d),
					time = 0.36,
					hold = 0.2,
					color = WHITE,
					colorTo = ICE,
					alpha = { 0, 1 },
				})
			end
		end)
	end

	-- f2: ice chunks thrown out, tumbling, shrinking; chips and glitter
	Frost.afterFrames(2, function()
		local nChunks = math.max(math.floor(8 * budget.lod + 0.5), 3)
		for _ = 1, nChunks do
			local o = Frost.outDir(up, math.random() * math.pi * 2)
			local v = (o * (14 + math.random() * 12) + up * (12 + math.random() * 14))
			Mesh.play(if Mesh.has("IceChunk") then "IceChunk" else "CrystalShardC", {
				cf = CFrame.new(from + up * 1.2) * Mesh.randomTurn(),
				scale = 0.35 + math.random() * 0.3,
				grow = 0.3,
				growEase = "in",
				vel = v,
				gravity = 55,
				drag = 0.4,
				spin = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 14,
				time = 0.9 + math.random() * 0.4,
				hold = 0.85,
				material = Enum.Material.SmoothPlastic,
				color = EDGE,
				colorTo = ICE,
				alpha = { 0, 1 },
			})
		end
		local _, att = Common.anchor(CFrame.lookAt(from, from + up), 2)
		Frost.chips(
			att,
			budget:take("particles", 20),
			{ SpreadAngle = Vector2.new(80, 80), Speed = NumberRange.new(10, 22) }
		)
		Frost.streaks(from + up, 16, { dir = up, spread = 80, speed = { 35, 70 }, budget = budget })
	end)

	-- the ground: frost mark + sheen, cold mist rolling out low all round
	task.delay(0.04, function()
		if onGround then
			Kit.groundMark("frost", from, up, r * 1.5, { el = el, budget = budget, life = HOLD + 1.8 })
			Frost.frostSheet(from, up, r * 1.8, HOLD + 2, el)
		end
		local _, jet = Common.anchor(Mesh.up(from + up * 0.6, up, 0), 3)
		local roll = Common.emitter(
			jet,
			Frost.mist({
				Size = Common.nseq({ { 0, 2.5 }, { 1, 6 } }),
				Transparency = Common.nseq({ { 0, 0.35 }, { 0.5, 0.6 }, { 1, 1 } }),
				Speed = NumberRange.new(r * 1.2, r * 1.8),
				Drag = 3,
				EmissionDirection = Enum.NormalId.Front,
				SpreadAngle = Vector2.new(0, 180),
				Lifetime = NumberRange.new(1, 1.4),
			})
		)
		roll:Emit(math.max(budget:take("particles", 22), 0))
		Frost.puff(from + up * 1.5, 4, 2, budget, { Lifetime = NumberRange.new(0.9, 1.3) })
	end)

	-- struck bodies flash frost blue
	if data.victim then
		FrostOrb.late(entry, data)
	end
	Frost.hitNear(from, r + 1.5, caster, el)

	-- the end: the crystals pop one by one in the order they appeared
	task.delay(HOLD, function()
		Frost.popInOrder(made, 0.025, el, Kit.budget.new(from, mine))
		Common.sound("WallBreak", from)
	end)
	task.delay(HOLD + 3, function() -- safety
		for _, c in ipairs(made) do
			if c.part.Parent then
				c.part:Destroy()
			end
		end
	end)
end

return FrostOrb
