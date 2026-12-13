-- Sandstorm look (Rare, Wind + Earth: "a sand cloud that blinds and pushes", Wizard Combo Spells §4 row 19; Blind,
-- Knockback). Server: Forms/Swirl.luau Mode "Gusts" (SpellFx "SpellStep" fx "Sandstorm": cast, land, gust, fade).
-- Phase C/E look rules; colours: Config Elements.Sandstorm (ochre sand, pale sand haze, warm white core, dark dust).
-- Sand is the body of this spell, so particles carry it (self-lit dust, gritty specks); wind shows in thin pale
-- crescents and ribbons whipping round it; the only bright moments are short (the landing flash, the gusts).
--
-- In plain words, phase by phase:
--   charge   (pose "Sandstorm": a wide stance, both hands low and circling each other in front of the hips) sand
--            is torn off the ground and whirls up round the hands: grit and dust pulled in, ochre wind ribbons
--            spinning faster and tighter.
--   cast     the hands sweep out: a rolling wall of sand rushes along the ground to the spot, combing the floor
--            behind it; a thin ochre ring marks the cloud's size where it will stand.
--   land     it slams up into a churning column of sand: a short warm flash, a ring of air and a fan of crescents
--            blasting out, a dense dark-sand core (inside it you can't see: the Blind), clouds of sand circling
--            the edge with grit flying, ochre wind ribbons whipping round. Anyone caught flashes ochre.
--   gust     every gust (once a second) a fan of crescents and a ring tear out of it with a spray of grit; bodies
--            inside flash ochre again (once a second at most).
--   fade     the wind drops: the column sinks, sand rains out of the air, combed streaks stay on the ground.
--
-- Interface: Sandstorm.charge(data, windUp) (Fx/Charge.luau OWN), Sandstorm.cast / land / gust / fade (SpellStep).

local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Wind = require(script.Parent.Wind)

local Sandstorm = {}

local function randomFlat(): Vector3
	local a = math.random() * math.pi * 2
	return Vector3.new(math.cos(a), 0, math.sin(a))
end

local function sandDust(el, props)
	local p = Kit.flip("DustBurst", {
		Color = Common.seq(el.Secondary, el.Primary),
		LightInfluence = 0,
		LightEmission = 0,
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-40, 40),
	})
	for k, v in pairs(props or {}) do
		p[k] = v
	end
	return p
end

local function grit(el, props)
	local p = {
		Texture = Common.Tex.Specs,
		Color = Common.seq(el.Primary, el.Dark),
		LightEmission = 0,
		LightInfluence = 0.5,
		Size = Common.nseq({ { 0, 0.16 }, { 1, 0.08 } }),
		Speed = NumberRange.new(14, 26),
		Drag = 1.5,
		Lifetime = NumberRange.new(0.4, 0.7),
		SpreadAngle = Vector2.new(180, 30),
	}
	for k, v in pairs(props or {}) do
		p[k] = v
	end
	return p
end

local function overlay(victim: Model?, el)
	if victim then
		Kit.hitOverlay(victim, el.Primary, 0.4)
	end
end

-- ===== charge: sand whirling up round the hands =====

function Sandstorm.charge(data, windUp: number)
	local char: Model = data.caster
	local el = Common.element(data.spell)
	local p0 = Common.castPoint(char, data.spell)
	if not p0 then
		return nil
	end
	local lod = Kit.budget.lod(p0, Kit.isMine(char))
	local vortex = Wind.vortex({ n = if lod >= 0.5 then 5 else 3, color = el.Primary, life = windUp + 1 })
	local holder, att = Common.anchor(CFrame.new(p0), windUp + 1.5)
	holder.Size = Vector3.one * 6
	local pull = Common.emitter(
		holder,
		grit(el, {
			Speed = NumberRange.new(-11, -8),
			Shape = Enum.ParticleEmitterShape.Sphere,
			ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
			Lifetime = NumberRange.new(0.3, 0.4),
			Drag = 0,
			Rate = 50 * lod,
			LockedToPart = true,
		})
	)
	local dust = Common.emitter(
		att,
		sandDust(el, {
			Size = Common.nseq({ { 0, 0.8 }, { 1, 2 } }),
			Transparency = Common.nseq({ { 0, 1 }, { 0.2, 0.5 }, { 1, 1 } }),
			Speed = NumberRange.new(1, 3),
			SpreadAngle = Vector2.new(180, 180),
			Lifetime = NumberRange.new(0.4, 0.6),
			Rate = 14 * lod,
		})
	)
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root then -- torn off the ground at the feet
		Wind.dust(root.Position - Vector3.new(0, 2.8, 0), 3, el.Primary, {
			Size = Common.nseq({ { 0, 1.5 }, { 1, 3.5 } }),
			Speed = NumberRange.new(3, 6),
			EmissionDirection = Enum.NormalId.Top,
		}, { lod = lod })
	end
	Common.sound("GustCast", holder)
	local t0 = os.clock()
	local done = false
	Kit.every(function()
		if done or not char.Parent then
			return false
		end
		local p = Common.castPoint(char, data.spell)
		if p then
			local k = math.clamp((os.clock() - t0) / math.max(windUp, 0.05), 0, 1)
			holder.CFrame = CFrame.new(p)
			vortex.update(p, 2.8 - 1.2 * k, 6 + 8 * k, 1.8, 0)
		end
		return true
	end)
	return {
		stop = function(cancelled: boolean)
			if done then
				return
			end
			done = true
			pull.Enabled = false
			dust.Enabled = false
			vortex.stop()
			Common.cleanup(holder, 1)
			if cancelled then
				Common.burst(
					att,
					10,
					grit(el, { Speed = NumberRange.new(2, 6), Acceleration = Vector3.new(0, -30, 0) })
				)
				Common.sound("CastFizzle", holder.Position)
			end
		end,
	}
end

-- ===== cast: a wall of sand rolling out to the spot =====

function Sandstorm.cast(data)
	local caster: Model = data.caster
	local el = Common.element(data.spell)
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local travel: number = data.travel or 0.5
	local radius: number = data.radius or 11
	local from: Vector3 = Common.castPoint(caster, data.spell) or data.from
	local budget = Kit.budget.new(point, Kit.isMine(caster))
	local dir = Wind.flat(point - from)
	if dir == Vector3.zero then
		dir = Vector3.zAxis
	end
	Kit.starFlash(from, el.Secondary, 3, 2, { pop = false })
	Wind.blades(CFrame.lookAt(from, from + dir), { el = el, size = 6, speed = 30, time = 0.25 })
	Common.sound("GustCast", from)
	-- the size of the cloud, marked where it will stand
	Mesh.play("RingThin", {
		cf = Mesh.up(point + normal * 0.08, normal),
		scale = Vector3.new(radius, 2, radius),
		time = travel + 0.2,
		hold = 0.8,
		color = el.Primary,
		alpha = { 0.4, 1 },
		dark = el.Dark,
	})
	-- the rolling wall: a mover along the ground throwing sand
	local start = from - Vector3.new(0, 2, 0)
	local mover =
		Common.part({ Size = Vector3.new(6, 1, 1), CFrame = CFrame.lookAt(start, start + dir), Transparency = 1 })
	Common.cleanup(mover, travel + 1.5)
	local wall = Common.emitter(
		mover,
		sandDust(el, {
			Shape = Enum.ParticleEmitterShape.Box,
			EmissionDirection = Enum.NormalId.Top,
			Size = Common.nseq({ { 0, 2 }, { 1, 5 } }),
			Transparency = Common.nseq({ { 0, 1 }, { 0.12, 0.35 }, { 1, 1 } }),
			Speed = NumberRange.new(3, 7),
			SpreadAngle = Vector2.new(30, 30),
			Lifetime = NumberRange.new(0.6, 0.9),
			Rate = 40 * budget.lod,
		})
	)
	budget:take("emitters", 1)
	local t0 = os.clock()
	Kit.every(function()
		local k = math.clamp((os.clock() - t0) / math.max(travel, 0.05), 0, 1)
		local pos = start:Lerp(point + normal * 0.8, k)
		mover.CFrame = CFrame.lookAt(pos, pos + dir)
		if k >= 1 then
			wall.Enabled = false
			return false
		end
		return true
	end)
	Wind.streaks(from:Lerp(point, 0.5), dir, 7, (point - from).Magnitude * 0.6, { spread = 3, budget = budget })
end

-- ===== the standing storm =====

type StormState = { alive: boolean, holder: BasePart, vortex: any, emitters: { ParticleEmitter } }
local storms: { [Instance]: StormState } = {}

function Sandstorm.land(data)
	local caster: Model = data.caster
	local el, spell = Common.element(data.spell)
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local radius: number = data.radius or spell.Radius or 11
	local height: number = spell.Height or 12
	local duration: number = spell.Duration or 3.5
	local mine = Kit.isMine(caster)
	for _, h in ipairs(data.hits or {}) do
		mine = mine or Kit.isMine(nil, h.victim)
	end
	local budget = Kit.budget.new(point, mine)
	local life = duration + 3

	-- the slam up: a short warm flash, a ring of air and a fan of crescents blasting out, sand thrown out
	Kit.starFlash(point + normal * 2, el.Secondary, 7, 2, { core = el.Core })
	Common.sound("GustCast", point)
	Common.sound("SlamImpact", point)
	Common.shake(if mine then 0.25 else 0.1, 0.2, point, 40)
	Wind.ring(Mesh.up(point + normal * 0.5, normal), 1, radius * 1.4, 0.4, el.Secondary, 0.25)
	Wind.crescentRing(point + normal * 2, normal, if budget.lod >= 0.5 then 6 else 3, radius * 0.8, {
		el = el,
		color = el.Secondary,
		core = true,
		time = 0.32,
		sweep = 1.2,
		budget = budget,
	})
	local _, burstAtt = Common.anchor(CFrame.lookAt(point + normal, point + normal * 3), 3)
	Common.burst(
		burstAtt,
		Kit.budget.count(12, budget.lod),
		sandDust(el, {
			EmissionDirection = Enum.NormalId.Front,
			SpreadAngle = Vector2.new(85, 85),
			Size = Common.nseq({ { 0, 3 }, { 1, 7 } }),
			Transparency = Common.nseq({ { 0, 0.3 }, { 1, 1 } }),
			Speed = NumberRange.new(18, 30),
			Drag = 3,
			Lifetime = NumberRange.new(0.8, 1.2),
		})
	)
	for _, h in ipairs(data.hits or {}) do
		if h.outcome == "hit" then
			overlay(h.victim, el)
		end
	end

	-- the column
	local holder = Common.part({
		Size = Vector3.new(radius * 1.2, height * 0.8, radius * 1.2),
		CFrame = CFrame.new(point + normal * height * 0.45),
		Transparency = 1,
	})
	Common.cleanup(holder, life)
	local emitters = {}
	-- the dense dark-sand core: inside it you can't see
	table.insert(
		emitters,
		Common.emitter(
			holder,
			sandDust(el, {
				Color = Common.seq(el.Primary:Lerp(el.Dark, 0.35), el.Dark),
				Shape = Enum.ParticleEmitterShape.Box,
				Size = Common.nseq({ { 0, radius * 0.6 }, { 1, radius * 0.9 } }),
				Transparency = Common.nseq({ { 0, 1 }, { 0.2, 0.25 }, { 0.8, 0.35 }, { 1, 1 } }),
				Speed = NumberRange.new(0.5, 2),
				SpreadAngle = Vector2.new(180, 180),
				Lifetime = NumberRange.new(1, 1.4),
				Rate = if budget.lod >= 0.5 then 14 else 7,
			})
		)
	)
	-- clouds of sand circling the edge (two emitters riding round), grit flying off one of them
	local riders = {}
	for i = 1, 2 do
		local a = Instance.new("Attachment")
		a.Parent = holder
		table.insert(
			emitters,
			Common.emitter(
				a,
				sandDust(el, {
					Size = Common.nseq({ { 0, 3 }, { 1, 6 } }),
					Transparency = Common.nseq({ { 0, 1 }, { 0.15, 0.3 }, { 1, 1 } }),
					Speed = NumberRange.new(1, 3),
					SpreadAngle = Vector2.new(180, 180),
					Lifetime = NumberRange.new(0.7, 1),
					Rate = 18 * budget.lod,
				})
			)
		)
		if i == 1 then
			table.insert(
				emitters,
				Common.emitter(
					a,
					grit(el, {
						EmissionDirection = Enum.NormalId.Front,
						SpreadAngle = Vector2.new(30, 60),
						Rate = 40 * budget.lod,
					})
				)
			)
		end
		table.insert(riders, { att = a, phase = (i - 1) * math.pi })
	end
	budget:take("emitters", #emitters)
	local vortex = Wind.vortex({ n = if budget.lod >= 0.5 then 7 else 4, color = el.Primary, life = life })
	local state: StormState = { alive = true, holder = holder, vortex = vortex, emitters = emitters }
	storms[caster] = state
	Kit.every(function(_dt, t)
		if not state.alive or not holder.Parent then
			return false
		end
		for _, r in ipairs(riders) do
			local a = t * 3.2 + r.phase
			local h = math.sin(t * 1.3 + r.phase) * height * 0.3
			local pos = Vector3.new(math.cos(a) * radius * 0.75, h, math.sin(a) * radius * 0.75)
			local tangent = Vector3.new(-math.sin(a), 0, math.cos(a))
			r.att.CFrame = CFrame.lookAt(pos, pos + tangent)
		end
		vortex.update(point + normal * height * 0.45, radius * 0.95, 3.4, height * 0.9, 0)
		return true
	end)
	-- safety: the storm never outlives its time if the fade message is lost
	task.delay(duration + 1, function()
		if storms[caster] == state then
			Sandstorm.fade({ caster = caster, spell = data.spell, point = point })
		end
	end)
end

function Sandstorm.gust(data)
	local el, spell = Common.element(data.spell)
	local point: Vector3 = data.point
	local radius: number = data.radius or spell.Radius or 11
	local budget = Kit.budget.new(point, Kit.isMine(data.caster))
	Wind.crescentRing(point + Vector3.new(0, 2.5, 0), Vector3.yAxis, if budget.lod >= 0.5 then 5 else 3, radius * 0.9, {
		el = el,
		color = el.Secondary,
		time = 0.3,
		sweep = 1.3,
		alternate = true,
		budget = budget,
		minor = true,
	})
	Wind.ring(CFrame.new(point + Vector3.new(0, 0.6, 0)), radius * 0.6, radius * 1.3, 0.35, el.Secondary, 0.4)
	Common.sound("GustCast", point)
	for _, h in ipairs(data.hits or {}) do
		if h.outcome == "hit" then
			overlay(h.victim, el)
			local torso = h.victim:FindFirstChild("UpperTorso") or h.victim:FindFirstChild("HumanoidRootPart")
			if torso and torso:IsA("BasePart") then
				local _, a = Common.anchor(CFrame.new(torso.Position), 1.5)
				Common.burst(a, Kit.budget.count(8, budget.lod), grit(el, { SpreadAngle = Vector2.new(180, 180) }))
			end
		end
	end
end

function Sandstorm.fade(data)
	local state = storms[data.caster]
	if not state then
		return
	end
	storms[data.caster] = nil
	state.alive = false
	for _, e in ipairs(state.emitters) do
		e.Enabled = false
	end
	state.vortex.stop()
	local el = Common.element(data.spell)
	local h = state.holder
	if h.Parent then
		-- sand raining out of the air as the wind drops
		Common.burst(h, Kit.budget.count(30, Kit.budget.lod(h.Position)), {
			Texture = Common.Tex.Specs,
			Color = Common.seq(el.Secondary, el.Primary),
			LightInfluence = 0.5,
			Size = Common.nseq({ { 0, 0.14 }, { 1, 0.08 } }),
			Speed = NumberRange.new(0, 2),
			Acceleration = Vector3.new(0, -30, 0),
			Shape = Enum.ParticleEmitterShape.Box,
			Lifetime = NumberRange.new(0.6, 1),
		})
		local base = h.Position - Vector3.new(0, h.Size.Y * 0.55, 0)
		for _ = 1, 3 do
			Wind.streaks(base, randomFlat(), 3, h.Size.X * 0.5, { spread = 2, life = 2.5 })
		end
	end
	Common.cleanup(h, 2)
end

return Sandstorm
