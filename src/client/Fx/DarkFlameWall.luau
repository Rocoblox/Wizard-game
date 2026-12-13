-- Dark Flame Wall look (Epic wave 2, Fire + Shadow + Wall = a Wall made of Dark Flame, Wizard Combo Spells §6; Long
-- Burn). Server: Forms/Wall.luau (WallUp; it slides forward, W-039; touching it gives Long Burn, TouchEffects;
-- WallCrash with Crash.Burst: the instant it stops it collapses and its black fire bursts out all round, setting
-- everyone near it alight). Colours: Config Elements.DarkFlame; family pieces in Fx/DarkFlameKit.luau. Its own shape
-- (W-038): not a cone, a tall curtain of black fire standing on a thin violet seam in the floor.
--
-- In plain words, phase by phase:
--   charge   (pose "DarkFlameWall": crouched, both palms pressed toward the floor, then thrown up) a thin violet
--            seam splits open in the floor where the wall will rise, small black flames licking out of it.
--   rise     a violet star at the base; the curtain is full width on frame one and shoots up in a blink: black fire
--            on a violet edge roaring up the whole face, thin black smoke rolling off the top, violet embers.
--   advance  it slides forward, scorching the ground behind it; anyone it runs into catches alight (BodyHit).
--   collapse the instant it stops (W-046) the flames sag and draw down, then the black fire bursts out flat all
--            round: a skirt of black flame on violet rolling out over the floor to Crash.Burst, a thin violet ring,
--            streak sparks, a short world dim; violet cracks under where it stood, cooling to black.
--   hit      black fire licks off the body; it flashes violet (once a second at most).
--
-- Interface: charge(data, windUp) (Fx/Charge.luau OWN), up(data) / crash(data, state) (Fx/Wall.luau Own),
-- hit(point, el, data) (BodyHit via Fx/init.luau).

local Common = require(script.Parent.Common)
local Ground = require(script.Parent.Ground)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local WallMove = require(script.Parent.WallMove)
local DK = require(script.Parent.DarkFlameKit)

local DarkFlameWall = {}

local NEON = Enum.Material.Neon

-- ===== charge: the seam where the wall will rise =====

function DarkFlameWall.charge(data, windUp: number)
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
		Size = Vector3.new(0.3, 0.1, 0.2),
		CFrame = cf * CFrame.new(0, 0.05, 0),
		Color = el.Secondary,
		Material = NEON,
		Transparency = 0.25,
	})
	Common.tween(seam, windUp, { Size = Vector3.new(w, 0.1, 0.3), Color = el.Primary }, Enum.EasingStyle.Linear)
	Common.cleanup(seam, windUp + 2)
	local box = Common.part({ Size = Vector3.new(w, 0.4, 0.8), CFrame = cf * CFrame.new(0, 0.3, 0), Transparency = 1 })
	Common.cleanup(box, windUp + 2)
	local fire = DK.burnOn(box, el, { size = 0.9, rate = 6, lod = lod, embers = false })
	DK.mark(pos, Vector3.yAxis, math.min(w * 0.6, 8), { el = el, coolTime = windUp + 1.5 })
	local light = Kit.floorLight(pos, el.Light, 12, 1.8, 0.4, { grow = windUp })
	Common.sound("CastCharge", pos)
	Common.sound("FlameCast", root)
	local done = false
	Kit.every(function(_dt, t)
		if done then
			return false
		end
		local k = math.clamp(t / math.max(windUp, 0.05), 0, 1)
		for i = 1, 2 do
			local e = fire.emitters[i]
			if e then
				e.Rate = (6 + 40 * k) * math.max(lod, 0.4)
			end
		end
		return true
	end)
	return {
		stop = function(cancelled: boolean)
			if done then
				return
			end
			done = true
			fire.stop()
			Kit.fade(seam, if cancelled then 0.25 else 0.12)
			Kit.popLight(light, cancelled)
			if cancelled then
				Common.sound("CastFizzle", pos)
			end
		end,
	}
end

-- ===== the wall =====

function DarkFlameWall.up(data)
	local el = Common.element(data.spell)
	local cf: CFrame = data.cframe
	local size: Vector3 = data.size
	local duration: number = data.duration or 1.3
	local w, h = size.X, size.Y
	local m = WallMove.new(data)
	local life = duration + 6
	local mine = Kit.isMine(data.caster)
	local budget = Kit.budget.new(cf.Position, mine)
	local lod = math.max(budget.lod, 0.4)
	local basePos = (cf * CFrame.new(0, -h / 2, 0)).Position

	-- frame one: a violet star at the base, a sheet of black fire thrown up
	Kit.starFlash(basePos + Vector3.new(0, 1.2, 0), el.Primary, 8, 2, { core = el.Core })
	local _, upAtt = Common.anchor(CFrame.lookAt(basePos, basePos + Vector3.yAxis), 1.5)
	DK.flipBurst(
		upAtt,
		DK.FLAME,
		6,
		DK.black(el, {
			EmissionDirection = Enum.NormalId.Front,
			SpreadAngle = Vector2.new(60, 8),
			Speed = NumberRange.new(16, 26),
			Drag = 5,
			Size = Common.nseq({ { 0, 2 }, { 1, 4 } }),
			Lifetime = NumberRange.new(0.3, 0.45),
		}),
		{ budget = Kit.budget.new(basePos, mine) }
	)

	-- the thin violet seam along its foot (moves with it)
	local seam = Common.part({
		Size = Vector3.new(w, 0.12, 0.35),
		CFrame = cf * CFrame.new(0, -h / 2 + 0.06, 0),
		Color = el.Primary,
		Material = NEON,
		Transparency = 0.2,
	})
	m.add(seam)
	Common.cleanup(seam, life)
	-- the curtain: violet flames behind, black flames in front, roaring up the whole face (box volumes that move
	-- with the wall)
	local face = Common.part({ Size = Vector3.new(w * 0.95, h * 0.75, 1.2), CFrame = cf, Transparency = 1 })
	-- (placed every frame below from m.vis(), so it can grow up from the floor)
	Common.cleanup(face, life)
	local foot = Common.part({
		Size = Vector3.new(w * 0.95, 1, 1.2),
		CFrame = cf * CFrame.new(0, -h / 2 + 0.5, 0),
		Transparency = 1,
	})
	m.add(foot)
	Common.cleanup(foot, life)
	local topAtt = Instance.new("Attachment")
	topAtt.Position = Vector3.new(0, h * 0.4, 0)
	topAtt.Parent = face
	local fs = math.clamp(h * 0.32, 2.2, 4)
	local list: { ParticleEmitter } = {}
	local function add(parent, props)
		local e = Common.emitter(parent, props)
		table.insert(list, e)
		return e
	end
	add(
		face,
		DK.violet(el, {
			Shape = Enum.ParticleEmitterShape.Box,
			EmissionDirection = Enum.NormalId.Top,
			Rate = w * h * 0.55 * lod,
			Speed = NumberRange.new(6, 10),
			Acceleration = Vector3.new(0, 8, 0),
			Size = Common.nseq({ { 0, fs * 0.8 }, { 0.5, fs * 1.15 }, { 1, fs * 0.3 } }),
			Transparency = Common.nseq({ { 0, 0.12 }, { 0.7, 0.35 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.45, 0.6),
		})
	)
	add(
		face,
		DK.black(el, {
			Shape = Enum.ParticleEmitterShape.Box,
			EmissionDirection = Enum.NormalId.Top,
			Rate = w * h * 0.5 * lod,
			Speed = NumberRange.new(6, 10),
			Acceleration = Vector3.new(0, 8, 0),
			Size = Common.nseq({ { 0, fs * 0.65 }, { 0.5, fs * 0.95 }, { 1, fs * 0.25 } }),
			Transparency = Common.nseq({ { 0, 0.05 }, { 0.7, 0.25 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.45, 0.6),
			ZOffset = 0.3,
		})
	)
	-- the roots: low, fast black flames tearing out of the seam (so the foot of the wall is solid)
	add(
		foot,
		DK.black(el, {
			Shape = Enum.ParticleEmitterShape.Box,
			EmissionDirection = Enum.NormalId.Top,
			Rate = w * 3 * lod,
			Speed = NumberRange.new(8, 12),
			Acceleration = Vector3.new(0, 6, 0),
			Size = Common.nseq({ { 0, 1.6 }, { 1, 2.6 } }),
			Lifetime = NumberRange.new(0.25, 0.35),
			ZOffset = 0.3,
		})
	)
	add(
		topAtt,
		DK.smoke(el, {
			Shape = Enum.ParticleEmitterShape.Box,
			Rate = 8 * lod,
			Speed = NumberRange.new(2, 4),
			Acceleration = Vector3.new(0, 4, 0),
			Size = Common.nseq({ { 0, 2.5 }, { 1, 6 } }),
			Lifetime = NumberRange.new(0.9, 1.3),
			ZOffset = -1,
		})
	)
	add(
		topAtt,
		DK.embers(el, {
			Rate = 22 * budget.lod,
			Speed = NumberRange.new(4, 9),
			SpreadAngle = Vector2.new(60, 60),
			EmissionDirection = Enum.NormalId.Top,
			Drag = 1.5,
			Lifetime = NumberRange.new(0.6, 1),
		})
	)
	budget:take("emitters", #list)
	local light = if budget:take("lights", 1) >= 1 then Common.light(face, el.Light, 16, 1.4) else nil
	Common.sound("WallUp", basePos)
	Common.sound("FlameCast", basePos)

	local crashAt: number? = nil
	local gone = false
	local nextScorch = 0
	Kit.every(function(dt, t)
		if gone then
			return false
		end
		-- shoots up in a blink: the face box grows from the floor over the first 0.12 s
		local grow = math.min(t / 0.12, 1)
		local sag = 1
		if crashAt then -- sagging and drawing down before it bursts
			sag = 1 - 0.5 * math.clamp((os.clock() - crashAt) / 0.2, 0, 1)
		end
		local fh = h * 0.75 * (0.2 + 0.8 * grow) * sag
		face.Size = Vector3.new(w * 0.95, fh, 1.2)
		local v = m.vis()
		face.CFrame = v * CFrame.new(0, -h / 2 + 0.6 + fh / 2, 0)
		topAtt.Position = Vector3.new(0, fh * 0.5, 0)
		if light then
			light.Brightness = 1.4 * (0.85 + math.random() * 0.3) * sag
		end
		nextScorch -= dt
		if m.moving() and nextScorch <= 0 then
			nextScorch = 0.12
			local base = (m.cf() * CFrame.new((math.random() - 0.5) * w * 0.8, -h / 2, 0.8)).Position
			Ground.scorch(base, Vector3.yAxis, 2.5 + math.random() * 1.5, 2.5, 0.35)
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
		local burst: number = d.burst or (spell.Crash and spell.Crash.Burst) or 10
		local fall: number = d.fall or 0.25
		crashAt = os.clock()
		m.stop()
		task.delay(math.max(fall - 0.02, 0), function()
			gone = true
			for _, e in ipairs(list) do
				e.Enabled = false
			end
			if light then
				Kit.fade(light, 0.3)
			end
			Kit.fade(seam, 0.15, { thin = "Y" })
			Common.cleanup(face, 2)
			Common.cleanup(foot, 2)
			local c = if d.cframe then d.cframe else m.cf()
			local floor = (c * CFrame.new(0, -h / 2, 0)).Position
			local g = Ground.find(floor + Vector3.new(0, 2, 0), Vector3.yAxis, 6)
			local p = if g then g.position else floor
			local nrm = if g then g.normal else Vector3.yAxis
			DarkFlameWall.collapse(p, nrm, c, w, burst, el, mine)
		end)
	end
	return state
end

-- the collapse: the black fire bursts out flat all round, from along the whole length of the wall
function DarkFlameWall.collapse(p: Vector3, n: Vector3, c: CFrame, w: number, burst: number, el, mine: boolean)
	local b1 = Kit.budget.new(p, mine)
	Kit.stage({ from = p, hold = 0.1, worldOnly = true, tint = el.Light, world = 0.2 })
	Kit.starFlash(p + n * 1.5, el.Primary, 9, 2, { core = el.Core })
	local roll = {
		EmissionDirection = Enum.NormalId.Front,
		SpreadAngle = Vector2.new(14, 6),
		Speed = NumberRange.new(burst * 1.3, burst * 1.7),
		Drag = 3.5,
		Acceleration = Vector3.new(0, 4, 0),
		Lifetime = NumberRange.new(0.45, 0.6),
	}
	local jobs = {}
	local count = if b1.lod >= 0.75 then 14 elseif b1.lod >= 0.4 then 9 else 6
	for i = 1, count do
		-- spots along the wall's line, each throwing its fire out away from the line (both sides) or off its ends
		local k = (i - 0.5) / count
		local x = (k - 0.5) * w
		local side = if i % 2 == 0 then 1 else -1
		local at = (c * CFrame.new(x, 0, 0)).Position
		at = Vector3.new(at.X, p.Y + 0.8, at.Z)
		local out = c.LookVector * side
		if i == 1 or i == count then
			out = (c.RightVector * math.sign(x) + out * 0.5).Unit
		end
		table.insert(jobs, { at = CFrame.lookAt(at, at + out + n * 0.1), n = 1 })
	end
	local function merged(props)
		local t = table.clone(roll)
		for k, v in pairs(props) do
			t[k] = v
		end
		return t
	end
	Kit.emitMany(
		DK.violet(el, merged({ Size = Common.nseq({ { 0, 2 }, { 0.5, 3.4 }, { 1, 1.4 } }) })),
		jobs,
		{ budget = b1, lanes = 2 }
	)
	Kit.emitMany(
		DK.black(el, merged({ Size = Common.nseq({ { 0, 1.5 }, { 0.5, 2.7 }, { 1, 1 } }), ZOffset = 0.3 })),
		jobs,
		{ budget = b1, lanes = 2 }
	)
	local b2 = Kit.budget.new(p, mine)
	Mesh.play("RingThin", {
		cf = Mesh.up(p + n * 0.12, n),
		scale = Vector3.new(w * 0.07, 3, w * 0.07),
		grow = Vector3.new(burst / (w * 0.07) * 0.85, 0.2, burst / (w * 0.07) * 0.85),
		time = 0.35,
		hold = 0.05,
		color = el.Primary,
		alpha = { 0.15, 1 },
		dark = el.Dark,
	})
	task.delay(0.04, function()
		DK.sparks(p + n * 1.5, 26, { el = el, dir = n, spread = 85, speed = { 25, 55 }, gravity = 40, budget = b2 })
	end)
	task.delay(0.2, function()
		DK.flipBurst(
			p + n * 2,
			"SmokeRoll",
			4,
			DK.smoke(el, {
				Shape = Enum.ParticleEmitterShape.Sphere,
				SpreadAngle = Vector2.new(180, 20),
				Speed = NumberRange.new(3, 6),
				Acceleration = Vector3.new(0, 3, 0),
				Size = Common.nseq({ { 0, 2.5 }, { 1, 6 } }),
				Lifetime = NumberRange.new(1, 1.4),
			}),
			{ budget = b2 }
		)
	end)
	DK.scorch(p, n, math.min(w * 0.7, burst * 1.4), el, b2, 2.5)
	Kit.floorLight(p, el.Light, burst * 1.4, 2, 0.5, { budget = b2 })
	Common.sound("SlamImpact", p)
	Common.sound("WallBreak", p)
	Common.sound("FlameCast", p)
	Common.shake(if mine then 0.45 else 0.25, 0.3, p, 45)
end

function DarkFlameWall.crash(data, state)
	if state and state.crash then
		state.crash(data)
	end
end

-- ===== a struck body =====

function DarkFlameWall.hit(point: Vector3, el, data)
	DK.hit(point, el, data)
end

return DarkFlameWall
