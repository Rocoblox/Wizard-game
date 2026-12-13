-- Firestorm Wall look (Epic wave 1, Fire + Wind + Wall = a Wall made of Firestorm, Wizard Combo Spells §6; Knockback
-- + Burn). Server: Forms/Wall.luau (WallUp, WallCrash with Crash.Burst: it blows apart all round). Colours: Config
-- Elements.Firestorm; shared family pieces in Fx/FirestormKit.luau. Reads as Firestorm (the Rare's twisting flame
-- ribbons and grey ash) but is its own spell (W-038): not a curtain of flame (Fire Wall) and not a ring round the
-- caster, a straight rank of spinning fire whirls marching forward as one wall.
--
-- In plain words, phase by phase:
--   charge   (pose "FirestormWall": arms swept low and wide, then hurled up) along the line where it will rise, ash
--            whirls up and small flames lick out of a thin glowing seam that runs from the middle to both ends;
--            a warm floor light grows.
--   rise     a star at the base; the wall is full width on frame one and shoots up to full height in a blink: a
--            rank of fire whirls (real flame corkscrewing up each on its own axis, a thin flame ribbon climbing every
--            other one; no mesh cage), flames streaming up the face, ash smoke rolling off the
--            top, embers.
--   advance  it rolls forward spinning, scorching the ground behind it; anyone it runs into flashes (BodyHit).
--   blow     the instant it stops (W-046) the whirls draw in tight for a moment, then the wall blows
--            apart outward: the whirls flare and tear away, a skirt of flame and ash smoke rolls out all round, a
--            ring of air, crescents of fire wind, embers, a spiral scorch; a short world dim.
--   hit      flames and a wind streak rip past the body; it flashes deep orange.
--
-- Interface: charge(data, windUp) (Fx/Charge.luau OWN), up(data) / crash(data, state) (Fx/Wall.luau Own),
-- hit(point, el, data) (BodyHit via Fx/init.luau).

local Common = require(script.Parent.Common)
local Ground = require(script.Parent.Ground)
local Kit = require(script.Parent.Kit)
local WallMove = require(script.Parent.WallMove)
local FR = require(script.Parent.FireReactions)
local FK = require(script.Parent.FirestormKit)

local FirestormWall = {}

local NEON = Enum.Material.Neon

-- ===== charge: the seam where the wall will rise =====

function FirestormWall.charge(data, windUp: number)
	local char: Model = data.caster
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return nil
	end
	local el, spell = Common.element(data.spell)
	local aim: Vector3? = data.aim
	local look = if aim then Vector3.new(aim.X - root.Position.X, 0, aim.Z - root.Position.Z) else Vector3.zero
	if look.Magnitude < 0.5 then
		look = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
	end
	look = look.Unit
	local center = root.Position + look * spell.Distance
	local g = Ground.find(center + Vector3.new(0, 3, 0), Vector3.yAxis, 12)
	local pos = if g then g.position else center - Vector3.new(0, 3, 0)
	local cf = CFrame.lookAt(pos, pos + look)
	local w = spell.Width
	local lod = Kit.budget.lod(pos, Kit.isMine(char))
	local seam = Common.part({
		Size = Vector3.new(0.3, 0.12, 0.35),
		CFrame = cf * CFrame.new(0, 0.06, 0),
		Color = el.Core,
		Material = NEON,
		Transparency = 0.2,
	})
	Common.tween(seam, windUp, { Size = Vector3.new(w, 0.12, 0.45), Color = el.Primary }, Enum.EasingStyle.Linear)
	Common.cleanup(seam, windUp + 2)
	local box = Common.part({ Size = Vector3.new(w, 0.5, 1.2), CFrame = cf * CFrame.new(0, 0.4, 0), Transparency = 1 })
	Common.cleanup(box, windUp + 2)
	local licks = Common.emitter(
		box,
		FR.flame({
			Color = Common.seq(el.Secondary, el.Primary),
			Shape = Enum.ParticleEmitterShape.Box,
			EmissionDirection = Enum.NormalId.Top,
			Rate = 10,
			Speed = NumberRange.new(2, 5),
			Acceleration = Vector3.new(0, 6, 0),
			Size = Common.nseq({ { 0, 1.4 }, { 1, 0.3 } }),
			Lifetime = NumberRange.new(0.25, 0.4),
			LightEmission = 0.45,
		})
	)
	local dust = Common.emitter(
		box,
		FK.ash({
			Shape = Enum.ParticleEmitterShape.Box,
			Rate = 14 * math.max(lod, 0.5),
			Speed = NumberRange.new(3, 6),
			SpreadAngle = Vector2.new(30, 30),
			EmissionDirection = Enum.NormalId.Top,
			Size = Common.nseq({ { 0, 1 }, { 1, 3 } }),
			Transparency = Common.nseq({ { 0, 0.55 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.4, 0.7),
			RotSpeed = NumberRange.new(200, 360),
		})
	)
	local light = Kit.floorLight(pos, el.Light, 12, 2, 0.4, { grow = windUp })
	Common.sound("CastCharge", pos)
	Common.sound("GustCast", root)
	local done = false
	Kit.every(function(_dt, t)
		if done then
			return false
		end
		local k = math.clamp(t / math.max(windUp, 0.05), 0, 1)
		licks.Rate = 10 + 50 * k
		return true
	end)
	return {
		stop = function(cancelled: boolean)
			if done then
				return
			end
			done = true
			licks.Enabled = false
			dust.Enabled = false
			Kit.fade(seam, if cancelled then 0.2 else 0.1)
			Kit.popLight(light, cancelled)
			if cancelled then
				Common.sound("CastFizzle", pos)
			end
		end,
	}
end

-- ===== the wall =====

function FirestormWall.up(data)
	local el = Common.element(data.spell)
	local cf: CFrame = data.cframe
	local size: Vector3 = data.size
	local duration: number = data.duration or 1.3
	local w, h = size.X, size.Y
	local m = WallMove.new(data)
	local life = duration + 6
	local mine = Kit.isMine(data.caster)
	local budget = Kit.budget.new(cf.Position, mine)
	local lod = budget.lod
	local basePos = (cf * CFrame.new(0, -h / 2, 0)).Position

	-- frame one: a star at the base, a cone of flame thrown up
	Kit.starFlash(basePos + Vector3.new(0, 1.5, 0), el.Primary, 9, 2, { core = el.Core })
	local _, up = Common.anchor(CFrame.lookAt(basePos, basePos + Vector3.yAxis), 1.5)
	Kit.flipBurst(up, "FireBurstHD", 6, {
		Color = Common.seq(el.Secondary, el.Primary),
		EmissionDirection = Enum.NormalId.Front,
		SpreadAngle = Vector2.new(60, 10),
		Speed = NumberRange.new(14, 24),
		Drag = 5,
		Size = Common.nseq({ { 0, 2 }, { 1, 4 } }),
		Lifetime = NumberRange.new(0.3, 0.45),
	}, { budget = budget })

	-- the rank of fire whirls, each turning on its own axis: real flame corkscrewing up it and a thin flame ribbon
	-- climbing it (no mesh cage: the ribbon meshes read as a wire net along the wall, review 2026-12-10)
	local n = math.max(4, math.ceil(w / 2.4))
	local cw = w / n * 1.35 -- a little overlap so the wall is closed
	local cols = {}
	for i = 1, n do
		local x = -w / 2 + (i - 0.5) * (w / n)
		local sp = FK.spinFire(el, {
			spin = (9 + math.random() * 5) * (if i % 2 == 0 then 1 else -1),
			life = life,
			alpha = 0.6,
			ribbons = if lod >= 0.5 and i % 2 == 1 then 1 else 0,
			climb = 1.4 + math.random() * 0.4,
			rings = {
				{
					y = -0.46,
					r = 0.26,
					n = if lod >= 0.5 then 2 else 1,
					props = FK.whirlFlame(el, cw * 0.85, h * 1.1, { 0.5, 0.7 }, 14 * math.max(lod, 0.4)),
				},
				{ -- thinner flames from mid height to the top, so the whole whirl burns
					y = -0.05,
					r = 0.18,
					n = if lod >= 0.5 then 1 else 0,
					props = FK.whirlFlame(el, cw * 0.6, h * 0.9, { 0.4, 0.55 }, 12 * math.max(lod, 0.4)),
				},
			},
		})
		budget:take("emitters", #sp.emitters)
		table.insert(cols, { sp = sp, x = x })
	end

	-- flames streaming up the face, ash smoke rolling off the top, embers (on a box that moves with the wall)
	local face = Common.part({ Size = Vector3.new(w * 0.9, h * 0.8, 1), CFrame = cf, Transparency = 1 })
	m.add(face)
	Common.cleanup(face, life)
	local topAtt = Instance.new("Attachment")
	topAtt.Position = Vector3.new(0, h * 0.45, 0)
	topAtt.Parent = face
	local list: { ParticleEmitter } = {}
	table.insert(
		list,
		Common.emitter(
			face,
			FR.flame({
				Color = Common.seq(el.Secondary, el.Primary),
				Shape = Enum.ParticleEmitterShape.Box,
				EmissionDirection = Enum.NormalId.Top,
				Rate = w * 4 * math.max(lod, 0.4),
				Speed = NumberRange.new(5, 9),
				Acceleration = Vector3.new(0, 8, 0),
				Size = Common.nseq({ { 0, 2.2 }, { 1, 0.6 } }),
				Transparency = Common.nseq({ { 0, 0.15 }, { 0.7, 0.35 }, { 1, 1 } }),
				Lifetime = NumberRange.new(0.3, 0.45),
				LightEmission = 0.45,
			})
		)
	)
	table.insert(
		list,
		Common.emitter(
			topAtt,
			FR.smoke(el.Dark:Lerp(FK.ASH, 0.5), {
				Rate = 10 * math.max(lod, 0.4),
				Shape = Enum.ParticleEmitterShape.Box,
				Speed = NumberRange.new(2, 5),
				Acceleration = Vector3.new(0, 4, 0),
				Size = Common.nseq({ { 0, 2.5 }, { 1, 6 } }),
				Transparency = Common.nseq({ { 0, 0.55 }, { 1, 1 } }),
				Lifetime = NumberRange.new(0.8, 1.2),
			})
		)
	)
	table.insert(
		list,
		Common.emitter(
			topAtt,
			FR.embers(el, {
				Rate = 26 * lod,
				Speed = NumberRange.new(4, 10),
				SpreadAngle = Vector2.new(60, 60),
				EmissionDirection = Enum.NormalId.Top,
				Drag = 1.5,
				Lifetime = NumberRange.new(0.6, 1),
			})
		)
	)
	budget:take("emitters", 3)
	local light = if budget:take("lights", 1) >= 1 then Common.light(face, el.Light, 16, 1.6) else nil
	Common.sound("WallUp", basePos)
	Common.sound("FlameCast", basePos)
	Common.sound("GustCast", basePos)

	local crashAt: number? = nil -- when it started drawing in for the blow
	local gone = false
	local nextScorch = 0
	Kit.every(function(dt, t)
		if gone then
			return false
		end
		local grow = math.min(t / 0.15, 1)
		grow = 1 - (1 - grow) ^ 2
		local v = m.vis()
		local squeeze = 1
		if crashAt then -- drawing in tight before it blows
			local k = math.clamp((os.clock() - crashAt) / 0.2, 0, 1)
			squeeze = 1 - 0.35 * k
		end
		for _, c in ipairs(cols) do
			local ch = h * (0.15 + 0.85 * grow) * (1 + (1 - squeeze) * 0.3)
			c.sp.place(v * CFrame.new(c.x, -h / 2 + ch / 2, 0), ch, cw * squeeze, dt)
		end
		-- scorching the ground behind it while it rolls
		nextScorch -= dt
		if m.moving() and nextScorch <= 0 then
			nextScorch = 0.12
			local base = (m.cf() * CFrame.new((math.random() - 0.5) * w * 0.8, -h / 2, 0.8)).Position
			Ground.scorch(base, Vector3.yAxis, 2.5 + math.random() * 1.5, 2.5, 0.4)
		end
		if t > life then
			gone = true
			return false
		end
		return true
	end)

	local state = { mover = m }
	function state.crash(d)
		if state.crashed then
			return
		end
		state.crashed = true
		local spell = Common.Config.Spells.List[d.spell or data.spell] or {}
		local burst: number = d.burst or (spell.Crash and spell.Crash.Burst) or 11
		local fall: number = d.fall or 0.2
		crashAt = os.clock()
		m.stop()
		Common.sound("FlameCast", (m.cf()).Position)
		task.delay(math.max(fall - 0.02, 0), function()
			gone = true
			for _, e in ipairs(list) do
				e.Enabled = false
			end
			if light then
				Kit.fade(light, 0.3)
			end
			local c = if d.cframe then d.cframe else m.cf()
			local floor = (c * CFrame.new(0, -h / 2, 0)).Position
			local g = Ground.find(floor + Vector3.new(0, 2, 0), Vector3.yAxis, 6)
			local p = if g then g.position else floor
			local nrm = if g then g.normal else Vector3.yAxis
			local b2 = Kit.budget.new(p, mine)
			-- the whirls flare and tear away outward: each throws a gout of flame off its spin and is gone
			for i, col in ipairs(cols) do
				col.sp.off()
				local at = col.sp.part.Position
				local out = (at - p) * Vector3.new(1, 0, 1)
				out = if out.Magnitude > 0.1 then out.Unit else c.LookVector
				if i % 2 == 1 or b2.lod >= 0.75 then
					local _, a = Common.anchor(CFrame.lookAt(at, at + out), 1.2)
					Kit.flipBurst(a, "FireBurstHD", 3, {
						Color = Common.seq(el.Secondary, el.Primary),
						EmissionDirection = Enum.NormalId.Front,
						SpreadAngle = Vector2.new(35, 35),
						Speed = NumberRange.new(burst * 1.2, burst * 1.8),
						Drag = 5,
						Acceleration = Vector3.new(0, 8, 0),
						Size = Common.nseq({ { 0, cw * 0.5 }, { 1, cw * 1.1 } }),
						Lifetime = NumberRange.new(0.3, 0.45),
					}, { budget = b2 })
				end
				Common.cleanup(col.sp.part, 0.12)
			end
			Common.cleanup(face, 2)
			Kit.stage({ from = p, hold = 0.1, worldOnly = true, tint = el.Light, world = 0.2 })
			FK.blowOut(p, nrm, burst, el, b2, { time = 0.3, star = 10, crescents = 6 })
			FK.scorch(p, nrm, burst, el, 3)
			Ground.scorch(p, nrm, burst * 1.2, 3, 0.4)
			Kit.groundMark("magma", p, nrm, 6, { el = el, budget = b2, coolTime = 2 })
			Common.sound("SlamImpact", p)
			Common.sound("WallBreak", p)
			Common.shake(if mine then 0.45 else 0.25, 0.3, p, 45)
		end)
	end
	return state
end

function FirestormWall.crash(data, state)
	if state and state.crash then
		state.crash(data)
	end
end

-- ===== a struck body =====

function FirestormWall.hit(point: Vector3, el, data)
	FK.hit(point, el, data)
end

return FirestormWall
