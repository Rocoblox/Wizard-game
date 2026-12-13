-- Dark Flame look (Rare, Fire + Shadow: "black-purple fire that burns for longer", Wizard Combo Spells §4; Long
-- Burn). Server: Forms/Stream.luau (a cone in front of the right palm, like Flame Burst). Phase C/E look rules.
-- Black fire can't glow, so every black flame rides on a wider violet flame behind it: the violet is the "rim",
-- pale violet specks and streaks are the hot core, and the black is the fire itself.
--
-- In plain words, phase by phase:
--   charge   black fire catches in the open right palm: a tight pale-violet heart, black flames rolling round it
--            with a violet rim, violet sparks sucked in, black smoke curling up, a cold violet floor light.
--   release  a 2-frame violet star, two thin violet flame slashes fanning out of the palm, a dark puff.
--   pour     (the server's StreamTime) a cone of black-violet fire pours from the palm toward the aim: violet
--            flames widening behind black flames, pale violet streak sparks, black smoke curling off the top,
--            violet flame tongues (Blender mesh) licking forward; the ground under the cone scorches dark with
--            violet cracks that cool to black.
--   tail     a few black flames keep burning on the ground for a moment, then gutter out into smoke.
--   status   Long Burn on a body: black flames with violet edges and drifting black smoke for the whole burn
--            (7 s; Fx/ElementFx calls DarkFlame.status; refreshed, never stacked).
--   hit      black fire licks the struck body; it flashes violet (once a second at most).
--
-- Interface: DarkFlame.charge(data, windUp) (Fx/Charge.luau OWN), DarkFlame.cast(data) (Fx/init.luau StreamCast
-- and Fx.predict "Stream"), DarkFlame.hit(point, el, data) (BodyHit), DarkFlame.status(victim, time).

local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local FR = require(script.Parent.FireReactions)

local DarkFlame = {}

-- black flames (the fire itself: no glow, drawn exactly in the dark colour) and their violet rim
local function blackFlame(el, props)
	local p = {
		Color = Common.seq(el.Dark, el.Dark:Lerp(el.Primary, 0.25)),
		LightEmission = 0,
		LightInfluence = 0,
		Brightness = 1,
	}
	for k, v in pairs(props) do
		p[k] = v
	end
	return FR.flame(p)
end

local function violetFlame(el, props)
	local p = {
		Color = Common.seq(el.Secondary, el.Primary),
		LightEmission = 0.6,
		Brightness = 1.4,
		ZOffset = -0.4,
	}
	for k, v in pairs(props) do
		p[k] = v
	end
	return FR.flame(p)
end

-- ===== charge: black fire in the palm =====

local R0, R1 = 0.12, 0.5

function DarkFlame.charge(data, windUp: number)
	local char: Model = data.caster
	local el = Common.element(data.spell)
	local p0 = FR.palm(char, data.spell, R0)
	if not p0 then
		return nil
	end
	local lod = Kit.budget.lod(p0, Kit.isMine(char, nil))
	local t0 = os.clock()
	local done = false
	local heart = Common.part({
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * R0,
		CFrame = CFrame.new(p0),
		Color = el.Core,
	})
	local att = Instance.new("Attachment")
	att.Parent = heart
	local up = Instance.new("Attachment")
	up.Parent = heart

	local rim = Common.emitter(
		att,
		violetFlame(el, {
			LockedToPart = true,
			Rate = 40,
			Size = NumberSequence.new(0.9),
			Transparency = Common.nseq({ { 0, 0.15 }, { 0.6, 0.35 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.16, 0.22),
			Speed = NumberRange.new(0.2, 0.6),
			RotSpeed = NumberRange.new(-260, 260),
		})
	)
	local black = Common.emitter(
		att,
		blackFlame(el, {
			LockedToPart = true,
			Rate = 40,
			Size = NumberSequence.new(0.7),
			Transparency = Common.nseq({ { 0, 0.1 }, { 0.6, 0.25 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.16, 0.22),
			Speed = NumberRange.new(0.2, 0.6),
			RotSpeed = NumberRange.new(-260, 260),
		})
	)
	local tongues = Common.emitter(
		up,
		blackFlame(el, {
			Rate = 14,
			EmissionDirection = Enum.NormalId.Top,
			SpreadAngle = Vector2.new(20, 20),
			Speed = NumberRange.new(2, 4),
			Acceleration = Vector3.new(0, 6, 0),
			Size = Common.nseq({ { 0, 0.5 }, { 1, 0.1 } }),
			Lifetime = NumberRange.new(0.25, 0.35),
		})
	)
	local pull = Common.emitter(att, {
		Texture = Common.Tex.Square,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Squash = Common.nseq({ { 0, 2.6 }, { 1, 2 } }),
		Rate = 40 * lod,
		Color = Common.seq(el.Core, el.Secondary),
		LightEmission = 1,
		Brightness = 2,
		Size = Common.nseq({ { 0, 0.11 }, { 1, 0.03 } }),
		Speed = NumberRange.new(-12, -8),
		Shape = Enum.ParticleEmitterShape.Sphere,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		Lifetime = NumberRange.new(0.14),
		LockedToPart = true,
	})
	pull.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
	local wisp = Common.emitter(
		up,
		FR.smoke(el.Dark, {
			Rate = if lod > 0.3 then 14 else 0,
			EmissionDirection = Enum.NormalId.Top,
			SpreadAngle = Vector2.new(15, 15),
			Speed = NumberRange.new(2, 3),
			Acceleration = Vector3.new(0, 3, 0),
			Size = Common.nseq({ { 0, 0.4 }, { 1, 1.5 } }),
			Transparency = Common.nseq({ { 0, 1 }, { 0.2, 0.35 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.5, 0.7),
		})
	)
	Kit.starFlash(p0, el.Primary, 1.6, 2, { pop = false, streak = false })
	local light = Kit.floorLight(p0, el.Light, 9, 1.6, 0.35, { grow = windUp })
	Common.sound("FlameCast", heart)

	Kit.every(function()
		if done or not char.Parent then
			return false
		end
		local k = math.clamp((os.clock() - t0) / math.max(windUp, 0.05), 0, 1)
		local e = 1 - (1 - k) ^ 2
		local r = R0 + (R1 - R0) * e
		local p = FR.palm(char, data.spell, r)
		if not p then
			return true
		end
		heart.CFrame = CFrame.new(p)
		heart.Size = Vector3.one * r * 0.6
		rim.Size = Common.nseq({ { 0, r * 2.4 }, { 1, r * 3 } })
		black.Size = Common.nseq({ { 0, r * 1.8 }, { 1, r * 2.3 } })
		tongues.Size = Common.nseq({ { 0, r * 1.6 }, { 1, r * 0.4 } })
		pull.Rate = (25 + 70 * k) * lod
		up.WorldCFrame = CFrame.new(p + Vector3.new(0, r * 0.6, 0))
		return true
	end)

	local handle = {}
	function handle.stop(cancelled: boolean)
		if done then
			return
		end
		done = true
		local p = heart.Position
		for _, d in ipairs(heart:GetDescendants()) do
			if d:IsA("ParticleEmitter") then
				d.Enabled = false
				if d ~= wisp then
					d:Clear()
				end
			end
		end
		heart.Transparency = 1
		Common.cleanup(heart, 1)
		if cancelled then
			Kit.popLight(light, true)
			Kit.sparks(p, 12, { el = el, speed = { 6, 14 }, gravity = 50, life = { 0.25, 0.45 }, lod = lod })
			Kit.flipBurst(
				p,
				"SmokeRoll",
				3,
				FR.smoke(el.Dark, {
					Speed = NumberRange.new(1, 3),
					Acceleration = Vector3.new(0, 4, 0),
					Size = Common.nseq({ { 0, 0.6 }, { 1, 2.2 } }),
					Lifetime = NumberRange.new(0.5, 0.7),
				})
			)
			Common.sound("CastFizzle", p)
		end
	end
	return handle
end

-- ===== the pour =====

local function pour(data, el, spell)
	local char: Model = data.caster
	local tip0 = FR.palm(char, data.spell, 0.4)
	if not tip0 then
		return
	end
	local dir: Vector3 = data.dir or Vector3.zAxis
	local budget = Kit.budget.new(tip0, Kit.isMine(char, nil))
	local lod = budget.lod
	local life: number = spell.StreamTime or 0.9
	local range: number = spell.Range or 22
	local half: number = (spell.ConeAngle or 40) / 2

	-- release: a violet star, two thin flame slashes fanning out, a dark puff
	Kit.starFlash(tip0, el.Primary, 5, 2)
	for i = -1, 1, 2 do
		Kit.slash(CFrame.lookAt(tip0, tip0 + dir) * CFrame.Angles(0, 0, math.rad(90 + i * 25)), {
			el = el,
			size = 6,
			time = 0.18,
			sweep = 0.9 * i,
		})
	end
	Kit.flipBurst(
		tip0,
		"SmokeRoll",
		3,
		FR.smoke(el.Dark, {
			Speed = NumberRange.new(1, 3),
			Acceleration = Vector3.new(0, 4, 0),
			Size = Common.nseq({ { 0, 0.8 }, { 1, 2.6 } }),
			Lifetime = NumberRange.new(0.6, 0.8),
		}),
		{ budget = budget }
	)
	Common.sound("FlameCast", tip0)

	local mover = Common.part({ Size = Vector3.one * 0.2, Transparency = 1, CFrame = CFrame.lookAt(tip0, tip0 + dir) })
	local att = Instance.new("Attachment")
	att.Parent = mover
	Common.cleanup(mover, life + 2.4)
	local speed = NumberRange.new(range * 1.5, range * 1.8)
	-- 1. the violet flames (the rim), wide, behind
	local violet = Common.emitter(
		att,
		violetFlame(el, {
			EmissionDirection = Enum.NormalId.Front,
			SpreadAngle = Vector2.new(half * 0.75, half * 0.55),
			Speed = speed,
			Drag = 2.2,
			Acceleration = Vector3.new(0, 4, 0),
			Size = Common.nseq({ { 0, 1.2 }, { 0.5, 5 }, { 1, 7.5 } }),
			Transparency = Common.nseq({ { 0, 0.1 }, { 0.65, 0.35 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.5, 0.62),
			Rate = 55 * math.max(lod, 0.5),
		})
	)
	-- 2. the black fire itself, a little smaller, in front of the violet
	local blackE = Common.emitter(
		att,
		blackFlame(el, {
			EmissionDirection = Enum.NormalId.Front,
			SpreadAngle = Vector2.new(half * 0.7, half * 0.5),
			Speed = speed,
			Drag = 2.2,
			Acceleration = Vector3.new(0, 4, 0),
			Size = Common.nseq({ { 0, 0.9 }, { 0.5, 3.8 }, { 1, 5.6 } }),
			Transparency = Common.nseq({ { 0, 0.05 }, { 0.65, 0.25 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.48, 0.6),
			Rate = 50 * math.max(lod, 0.5),
			ZOffset = 0.2,
		})
	)
	-- 3. pale violet streak sparks (the hot core)
	local sparks = Common.emitter(
		att,
		FR.streaks(Common.seq(el.Core, el.Secondary, el.Primary), {
			EmissionDirection = Enum.NormalId.Front,
			SpreadAngle = Vector2.new(half, half * 0.7),
			Speed = NumberRange.new(range * 1.6, range * 2.4),
			Drag = 3,
			Acceleration = Vector3.new(0, 6, 0),
			Lifetime = NumberRange.new(0.3, 0.5),
			Rate = 50 * lod,
		})
	)
	-- 4. black smoke curling off the top of the cone
	local smoke = Common.emitter(
		att,
		FR.smoke(el.Dark, {
			EmissionDirection = Enum.NormalId.Front,
			SpreadAngle = Vector2.new(half * 0.6, half * 0.4),
			Speed = NumberRange.new(range * 0.8, range * 1.1),
			Drag = 2.5,
			Acceleration = Vector3.new(0, 7, 0),
			Size = Common.nseq({ { 0, 1.5 }, { 1, 7 } }),
			Transparency = Common.nseq({ { 0, 1 }, { 0.25, 0.4 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.9, 1.2),
			Rate = if lod > 0.3 then 16 else 0,
			ZOffset = -1,
		})
	)
	local light = Kit.floorLight(tip0 + dir * range * 0.35, el.Light, 16, 1.6, life + 0.3, { budget = budget })

	-- the scorched ground under the cone: violet cracks cooling to black
	local marks = { 0.35, 0.7 }
	for i, f in ipairs(marks) do
		task.delay(0.1 + i * 0.12, function()
			Kit.groundMark("magma", tip0 + dir * range * f, Vector3.yAxis, 4 + f * 6, {
				el = el,
				budget = budget,
				reach = 10,
				coolTime = 2.2,
			})
		end)
	end

	local t0 = os.clock()
	local nextLick = 0
	Kit.every(function()
		local t = os.clock() - t0
		local hum = char:FindFirstChildOfClass("Humanoid")
		local stopped = char.Parent == nil or not hum or hum.Health <= 0 or char:GetAttribute("Ragdolled")
		local now = FR.palm(char, data.spell, 0.4)
		if now and not stopped then
			mover.CFrame = CFrame.lookAt(now, now + dir)
		end
		if t >= life or stopped then
			for _, e in ipairs({ violet, blackE, sparks, smoke }) do
				e.Enabled = false
			end
			return false
		end
		-- violet flame tongues (Blender mesh) licking forward down the cone every so often
		if os.clock() >= nextLick then
			nextLick = os.clock() + 0.12
			local p = mover.Position
			local side = dir:Cross(Vector3.yAxis)
			local d = (dir + side * (math.random() - 0.5) * 0.5 + Vector3.yAxis * math.random() * 0.15).Unit
			Mesh.energy("FlameTongue", {
				cf = Mesh.along(p + d * 3, d, math.random() * 6),
				scale = Vector3.new(1.2, 2.4, 1.2),
				vel = d * range * 1.2,
				drag = 0.9,
				grow = Vector3.new(1.8, 1.6, 1.8),
				time = 0.3,
				hold = 0.2,
				alpha = { 0.15, 1 },
				dark = el.Dark,
			}, el)
		end
		return true
	end)
	if light then
		task.delay(life, function()
			Kit.fade(light, 0.3)
		end)
	end

	-- the tail: a few black flames left burning on the ground, guttering into smoke
	task.delay(life * 0.6, function()
		local p0 = FR.ground(tip0 + dir * range * 0.5, 10)
		local pad = Common.part({
			Size = Vector3.new(range * 0.35, 0.2, range * 0.5),
			CFrame = CFrame.lookAt(
				p0 + Vector3.new(0, 0.3, 0),
				p0 + Vector3.new(0, 0.3, 0) + Vector3.new(dir.X, 0, dir.Z)
			),
			Transparency = 1,
		})
		Common.cleanup(pad, 3.5)
		if budget:take("emitters", 1) > 0 then
			local e = Common.emitter(
				pad,
				blackFlame(el, {
					EmissionDirection = Enum.NormalId.Top,
					SpreadAngle = Vector2.new(5, 5),
					Speed = NumberRange.new(1, 2),
					Acceleration = Vector3.new(0, 4, 0),
					Size = Common.nseq({ { 0, 0.8 }, { 0.5, 1.5 }, { 1, 0.3 } }),
					Lifetime = NumberRange.new(0.5, 0.8),
					Rate = 12,
				})
			)
			local v = Common.emitter(
				pad,
				violetFlame(el, {
					EmissionDirection = Enum.NormalId.Top,
					SpreadAngle = Vector2.new(5, 5),
					Speed = NumberRange.new(1, 2),
					Acceleration = Vector3.new(0, 4, 0),
					Size = Common.nseq({ { 0, 1 }, { 0.5, 1.9 }, { 1, 0.4 } }),
					Lifetime = NumberRange.new(0.5, 0.8),
					Rate = 12,
				})
			)
			task.delay(1.6, function()
				e.Enabled = false
				v.Enabled = false
				Kit.flipBurst(
					p0 + Vector3.new(0, 0.6, 0),
					"SmokeRoll",
					3,
					FR.smoke(el.Dark, {
						EmissionDirection = Enum.NormalId.Top,
						Speed = NumberRange.new(1, 3),
						Size = Common.nseq({ { 0, 1 }, { 1, 3.5 } }),
						Lifetime = NumberRange.new(0.9, 1.3),
					}),
					{ lod = lod }
				)
			end)
		end
	end)
end

function DarkFlame.cast(data)
	local el, spell = Common.element(data.spell)
	-- the charge in the palm is drawn by DarkFlame.charge; the cone pours out when it is full
	Common.afterCharge(data.caster, spell.WindUp or 0, function()
		pour(data, el, spell)
	end)
end

-- ===== Long Burn on a body (Fx/ElementFx "LongBurn") =====

function DarkFlame.status(victim: Model, time: number)
	local el = Common.Config.Spells.Elements.DarkFlame
	FR.lasting("LongBurn", victim, time, function(torso: BasePart)
		return {
			Common.emitter(
				torso,
				violetFlame(el, {
					Size = Common.nseq({ { 0, 1.2 }, { 1, 2.4 } }),
					Transparency = Common.nseq({ { 0, 0.2 }, { 0.7, 0.35 }, { 1, 1 } }),
					Speed = NumberRange.new(1, 2),
					Acceleration = Vector3.new(0, 6, 0),
					Lifetime = NumberRange.new(0.5, 0.6),
					EmissionDirection = Enum.NormalId.Top,
					Rate = 10,
				})
			),
			Common.emitter(
				torso,
				blackFlame(el, {
					Size = Common.nseq({ { 0, 0.9 }, { 1, 1.9 } }),
					Transparency = Common.nseq({ { 0, 0.15 }, { 0.7, 0.3 }, { 1, 1 } }),
					Speed = NumberRange.new(1, 2),
					Acceleration = Vector3.new(0, 6, 0),
					Lifetime = NumberRange.new(0.5, 0.6),
					EmissionDirection = Enum.NormalId.Top,
					Rate = 10,
				})
			),
			Common.emitter(
				torso,
				FR.smoke(el.Dark, {
					Rate = 4,
					EmissionDirection = Enum.NormalId.Top,
					Speed = NumberRange.new(2, 3),
					Size = Common.nseq({ { 0, 1 }, { 1, 3 } }),
					Transparency = Common.nseq({ { 0, 1 }, { 0.3, 0.45 }, { 1, 1 } }),
					Lifetime = NumberRange.new(1, 1.2),
				})
			),
		}
	end)
end

-- ===== a struck body (each tick of the pour) =====

function DarkFlame.hit(point: Vector3, el, data)
	local budget = Kit.budget.new(point, false)
	Kit.starFlash(point, el.Primary, 2.2, 2, { pop = false })
	Kit.flipBurst(
		point,
		"FireLoop",
		3,
		violetFlame(el, {
			Size = Common.nseq({ { 0, 1.4 }, { 1, 3 } }),
			Speed = NumberRange.new(1, 3),
			Acceleration = Vector3.new(0, 6, 0),
			Lifetime = NumberRange.new(0.4, 0.55),
			SpreadAngle = Vector2.new(40, 40),
		}),
		{ budget = budget }
	)
	Kit.sparks(point, 8, { el = el, speed = { 18, 36 }, gravity = 30, life = { 0.15, 0.35 }, budget = budget })
	FR.overlay(data and data.victim, el.Primary)
end

return DarkFlame
