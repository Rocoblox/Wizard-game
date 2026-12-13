-- Turret look (Rare Technique, Bolt + Wall, cast in Arcane, Source "Ground", pose "Turret"; Phase E wave 2).
-- "A small tower that shoots bolts at nearby players" (Wizard Combo Spells §5 row 4). Server: Forms/Turret (rises
-- Distance studs ahead, stands Duration s, shoots the nearest body it can see every Turret.Every s; each bolt is
-- a server-flown shot, Forms/Shot).
--
-- Charge (Charge.luau OWN -> Turret.charge): the wizard crouches and plants the right palm on the floor; energy
--   gathers at the feet (TechniqueFx.groundCharge) and a rune sigil opens on the spot ahead where it will rise,
--   a crack line glowing from the feet to it.
-- Rise (SpellStep "up"): a star, a white ground flash and a thin shock ring; the tower (Blender TurretSpire: a
--   stepped plinth, a tapering dark navy crystal column with buttresses and four claw prongs) shoots up out of the
--   ground in 0.2 s, rocks and dust thrown off, cracks round its foot cooling to navy. Between the prongs hangs
--   the eye: a small white-hot core in a cyan glow, two thin rings spinning round it. A faint cyan copy of the
--   column breathes between the colour and the navy dark; the rune stays under it.
-- Each shot (SpellStep "shots"): the eye flares (a 2-frame star, the rings snap out and back), a thin ring
--   along the shot; the bolt is a short white needle in a cyan rim with a thin trail, quick and small.
-- Each hit (SpellStep "shotEnd"): a small star, sparks, a thin ring, a tiny gouge on the floor; the body the
--   server hit flashes blue (at most every 0.3 s).
-- Down (SpellStep "down"): the column glows white for a beat, then shatters into crystal splinters and stone,
--   dust, a puff of navy smoke; the rune fades.

local Arcane = require(script.Parent.Arcane)
local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local TechniqueFx = require(script.Parent.TechniqueFx)

local Turret = {}

local WHITE = Arcane.WHITE
local STONE = Color3.fromRGB(22, 28, 52) -- the column: dark navy crystal

local towers: { [string]: any } = {}
local function key(data): string
	return tostring(data.caster) .. ":" .. tostring(data.seq)
end

-- ===== charge =====

function Turret.charge(data, windUp: number)
	local char: Model = data.caster
	local el, spell = Common.element(data.spell)
	local base = TechniqueFx.groundCharge(data, windUp, { sigil = 5, cage = 2.4, rings = 2, height = 0.4 })
	if not base then
		return nil
	end
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local mark = nil
	if root then
		local fwd = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
		fwd = if fwd.Magnitude > 1e-3 then fwd.Unit else Vector3.zAxis
		local spot = root.Position + fwd * spell.Distance
		local look = Kit.findGround(spot + Vector3.new(0, 3, 0), Vector3.yAxis, 12)
		if look then
			mark = Arcane.sigil(look.position, look.normal, 4.5, {
				el = el,
				color = el.Secondary,
				life = windUp + 0.3,
				spin = 2,
				alpha = 0.3,
			})
			task.delay(windUp * 0.4, function()
				TechniqueFx.crackLine(base.position(), look.position, look.normal, el, { width = 0.16, life = windUp })
			end)
		end
	end
	return {
		stop = function(cancelled: boolean)
			base.stop(cancelled)
			if mark then
				mark:stop()
			end
		end,
		position = base.position,
	}
end

-- ===== the tower =====

function Turret.up(data)
	local el, spell = Common.element(data.spell)
	local basePos: Vector3 = data.base
	local normal: Vector3 = data.normal or Vector3.yAxis
	local facing: Vector3 = data.facing or Vector3.zAxis
	local duration: number = data.duration or spell.Duration
	local t = spell.Turret
	local budget = Kit.budget.new(basePos, Kit.isMine(data.caster))
	local lod = budget.lod
	local old = towers[key(data)]
	if old then
		old.remove(false)
	end

	-- the eruption at its foot
	Kit.starFlash(basePos + normal * 1.5, el.Secondary, 7, 3)
	Common.disc(basePos + normal * 0.06, normal, WHITE, 1.5, 6, 0.08, 0.15)
	Arcane.shockRings(basePos, normal, 6, el, 0.3)
	local look = Kit.findGround(basePos, normal, 6)
	if look then
		local darkLook = table.clone(look)
		darkLook.color = look.color:Lerp(Arcane.ROCK, 0.6)
		Mesh.throwRocks(basePos, normal, 1.5, darkLook, if lod >= 1 then 6 else 3, 0.8)
		Kit.flipBurst(basePos + normal * 0.6, "DustBurst", 6, {
			Color = ColorSequence.new(look.color:Lerp(Arcane.DUST, 0.6)),
			Speed = NumberRange.new(6, 12),
			Drag = 3,
			Size = Common.nseq({ { 0, 1.5 }, { 1, 4.5 } }),
			Transparency = Common.nseq({ { 0, 1 }, { 0.12, 0.4 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.8, 1.2),
		}, { budget = budget })
	end
	for i = 1, 5 do
		local a = (i / 5) * math.pi * 2 + math.random() * 0.5
		local d = Vector3.new(math.cos(a), 0, math.sin(a))
		TechniqueFx.crackLine(
			basePos + d * 1,
			basePos + d * (2.5 + math.random() * 2),
			normal,
			el,
			{ width = 0.14, life = 1.6 }
		)
	end
	Common.sound("WallUp", basePos)
	Common.shake(0.3, 0.2, basePos, 40)
	local rune =
		Arcane.sigil(basePos, normal, 5.5, { el = el, color = el.Secondary, life = duration, spin = 0.5, alpha = 0.5 })

	-- the column: dark crystal, a faint cyan copy breathing over it
	local body = Mesh.clone("TurretSpire", {
		Material = Enum.Material.Glass,
		Color = STONE,
		Reflectance = 0.1,
		Transparency = 0.05,
	})
	local glow = Arcane.neon("TurretSpire", el.Secondary, 0.75)
	local tpl = body and body.Size
	local height = if tpl then tpl.Y else 4.35
	local turn = CFrame.lookAt(Vector3.zero, Vector3.new(facing.X, 0, facing.Z).Unit)
	local fallback: BasePart? = nil
	if not body then -- no kit: a plain dark column
		fallback = Common.part({
			Size = Vector3.new(1.2, height, 1.2),
			Color = STONE,
			Material = Enum.Material.SmoothPlastic,
		})
	end
	local eyeAt = basePos + normal * t.Height
	local eye = Common.part({
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * 0.6,
		CFrame = CFrame.new(eyeAt),
		Color = el.Core,
	})
	local eyeAtt = Instance.new("Attachment")
	eyeAtt.Parent = eye
	local halo = Common.emitter(eyeAtt, {
		Texture = Common.Tex.GlowSoft or Common.Tex.Glow,
		LockedToPart = true,
		Rate = 20,
		Color = Common.seq(el.Secondary, el.Primary),
		Size = NumberSequence.new(2.6),
		Transparency = Common.nseq({ { 0, 0.5 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.1, 0.14),
	})
	local motes = Common.emitter(eyeAtt, {
		Texture = Common.Tex.Square,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Squash = Common.nseq({ { 0, 2.4 }, { 1, 1.6 } }),
		Rate = 14 * lod,
		Color = Common.seq(el.Core, el.Secondary),
		LightEmission = 1,
		Size = Common.nseq({ { 0, 0.08 }, { 1, 0 } }),
		Speed = NumberRange.new(-5, -3),
		Shape = Enum.ParticleEmitterShape.Sphere,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		Lifetime = NumberRange.new(0.2, 0.3),
		LockedToPart = true,
	})
	motes.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
	local wisp = if lod >= 0.5
		then Common.emitter(
			eyeAtt,
			Arcane.smoke(el.Dark, {
				Rate = 5,
				EmissionDirection = Enum.NormalId.Top,
				Speed = NumberRange.new(0.5, 1.5),
				Size = Common.nseq({ { 0, 0.6 }, { 1, 2 } }),
				Transparency = Common.nseq({ { 0, 1 }, { 0.2, 0.6 }, { 1, 1 } }),
				Lifetime = NumberRange.new(0.6, 0.9),
			})
		)
		else nil
	local radius = { value = 0.8 }
	local cage = Arcane.gyro({
		count = 2,
		colors = { WHITE, el.Secondary },
		radius = 0.8,
		alpha = 0.3,
		spin = 5,
		centre = function()
			return if eye.Parent then eye.Position else nil
		end,
	})

	local tower = { eye = eye, eyeAt = eyeAt, cage = cage, radius = radius, gone = false, budget = budget }
	towers[key(data)] = tower
	local riseTime = 0.2
	Kit.every(function(_dt, tt)
		if tower.gone then
			return false
		end
		local k = math.clamp(tt / riseTime, 0, 1)
		local e = 1 - (1 - k) ^ 3
		-- it rises out of the ground (starts sunk by its full height)
		local lift = -height * (1 - e)
		local cf = CFrame.new(basePos + normal * (height / 2 + lift)) * turn
		if body then
			body.CFrame = cf
		end
		if glow and tpl then
			glow.Size = tpl * 1.04
			glow.CFrame = cf
			-- the steady glow breathes toward the dark, never stays bright
			local b = 0.5 + 0.5 * math.sin(tt * 2.4)
			glow.Color = el.Secondary:Lerp(el.Dark, 0.35 + 0.45 * b)
			glow.Transparency = 0.72 + 0.12 * b
		end
		if fallback then
			fallback.CFrame = cf
		end
		eye.CFrame = CFrame.new(eyeAt + normal * lift)
		local pulse = 1 + math.sin(tt * 6) * 0.08
		eye.Size = Vector3.one * 0.6 * pulse
		cage.radius = radius.value
		radius.value += (0.8 - radius.value) * 0.2
		if tt > duration + 1.5 then -- "down" never came: clean up anyway
			tower.remove(true)
			return false
		end
		return true
	end)

	function tower.remove(shatter: boolean)
		if tower.gone then
			return
		end
		tower.gone = true
		if towers[key(data)] == tower then
			towers[key(data)] = nil
		end
		cage.stop()
		halo.Enabled = false
		motes.Enabled = false
		if wisp then
			wisp.Enabled = false
		end
		if rune then
			rune:stop()
		end
		local mid = basePos + normal * (height * 0.5)
		if shatter then
			-- it glows white for a beat, then breaks apart
			if glow then
				glow.Color = WHITE
				glow.Transparency = 0.4
			end
			task.delay(0.08, function()
				Kit.starFlash(mid, el.Secondary, 5, 2, { pop = false })
				Arcane.shatter(mid, if lod >= 1 then 8 else 4, el, { dir = normal, spread = 1.3, speed = { 10, 22 } })
				local l2 = Kit.findGround(basePos, normal, 6)
				if l2 then
					local stone = table.clone(l2)
					stone.color = STONE
					stone.material = Enum.Material.Glass
					Mesh.throwRocks(mid, normal, 1, stone, if lod >= 1 then 5 else 3, 0.6)
					Kit.flipBurst(mid, "DustBurst", 4, {
						Color = ColorSequence.new(l2.color:Lerp(Arcane.DUST, 0.6)),
						Speed = NumberRange.new(3, 7),
						Size = Common.nseq({ { 0, 1.5 }, { 1, 4 } }),
						Transparency = Common.nseq({ { 0, 1 }, { 0.12, 0.45 }, { 1, 1 } }),
						Lifetime = NumberRange.new(0.8, 1.1),
					}, { budget = budget })
				end
				Kit.flipBurst(
					mid,
					"SmokeRoll",
					3,
					Arcane.smoke(el.Dark, {
						Speed = NumberRange.new(1, 3),
						Size = Common.nseq({ { 0, 1.5 }, { 1, 4 } }),
						Transparency = Common.nseq({ { 0, 0.45 }, { 1, 1 } }),
						Lifetime = NumberRange.new(0.6, 0.9),
					}),
					{ budget = budget }
				)
				Common.sound("WallBreak", mid)
				for _, p in ipairs({ body, glow, fallback }) do
					if p then
						p:Destroy()
					end
				end
				eye.Transparency = 1
				Common.cleanup(eye, 0.6)
			end)
		else
			for _, p in ipairs({ body, glow, fallback }) do
				if p then
					p:Destroy()
				end
			end
			eye:Destroy()
		end
	end
end

function Turret.down(data)
	local tower = towers[key(data)]
	if tower then
		tower.remove(true)
	end
end

-- ===== the shots =====

-- one small bolt: a white needle in a cyan rim with a thin trail
local function makeShot(el)
	return function(from: Vector3, dir: Vector3, _i: number, budget)
		local carrier =
			Common.part({ Size = Vector3.one * 0.2, Transparency = 1, CFrame = CFrame.lookAt(from, from + dir) })
		local core = Arcane.neon("Needle", WHITE, 0)
		local rim = Arcane.neon("Needle", el.Secondary, 0.5)
		for _, p in ipairs({ core, rim }) do
			if p then
				p.Parent = carrier
			end
		end
		local a0 = Instance.new("Attachment")
		a0.Position = Vector3.new(0, 0.15, 0)
		a0.Parent = carrier
		local a1 = Instance.new("Attachment")
		a1.Position = Vector3.new(0, -0.15, 0)
		a1.Parent = carrier
		local tr = Instance.new("Trail")
		tr.Attachment0, tr.Attachment1 = a0, a1
		tr.Lifetime = 0.12
		tr.FaceCamera = true
		tr.LightEmission = 1
		tr.Color = Common.seq(el.Core, el.Secondary, el.Primary)
		tr.Transparency = Common.nseq({ { 0, 0.1 }, { 1, 1 } })
		tr.WidthScale = Common.nseq({ { 0, 1 }, { 1, 0 } })
		tr.Parent = carrier
		local shot = {}
		function shot.place(_self, pos: Vector3, d: Vector3, _dt: number)
			carrier.CFrame = CFrame.lookAt(pos, pos + d)
			local cf = Mesh.along(pos - d * 0.8, d)
			if core then
				core.Size = Vector3.new(0.12, 1.6, 0.12)
				core.CFrame = cf
			end
			if rim then
				rim.Size = Vector3.new(0.4, 1.7, 0.4)
				rim.CFrame = cf
			end
		end
		function shot.stop(_self, point: Vector3, normal: Vector3, victim: Instance?, outcome: string?, b)
			if core then
				core:Destroy()
			end
			if rim then
				rim:Destroy()
			end
			carrier.CFrame = CFrame.new(point)
			Common.cleanup(carrier, 0.3)
			if outcome == "fizzle" then
				Kit.starFlash(point, el.Secondary, 1.5, 2, { pop = false, streak = false })
				return
			end
			local n = if normal.Magnitude > 1e-3 then normal.Unit else Vector3.yAxis
			Kit.starFlash(point + n * 0.3, el.Secondary, if victim then 4 else 2.5, 2)
			Kit.sparks(point, if victim then 12 else 7, {
				el = el,
				color = el.Secondary,
				dir = n,
				spread = 60,
				speed = { 18, 40 },
				life = { 0.1, 0.25 },
				budget = b or budget,
			})
			Arcane.ring(Mesh.up(point + n * 0.1, n), 0.2, 1.6, 0.16, el.Secondary, { thick = 1.2 })
			if not victim and n.Y > 0.6 and (b or budget).lod >= 0.5 then
				Kit.groundMark("gouge", point, n, 1.6, { el = el, coolTime = 0.9 })
			end
		end
		shot:place(from, dir, 0)
		return shot
	end
end

function Turret.shots(data)
	local el, spell = Common.element(data.spell)
	local t = spell.Turret
	local tower = towers[key(data)]
	if tower and not tower.gone and data.list and data.list[1] then
		-- the eye flares and its rings snap out
		local s = data.list[1]
		Kit.starFlash(s.from, el.Secondary, 3, 2, { pop = false })
		Arcane.ring(Mesh.up(s.from + s.dir * 0.6, s.dir), 0.2, 1.4, 0.12, WHITE, { thick = 1.5 })
		tower.radius.value = 1.5
		Common.sound("BoltCast", s.from)
	end
	TechniqueFx.flyShots(data, { speed = t.Speed, range = t.Range + 6, radius = 0.4, make = makeShot(el) })
end

function Turret.shotEnd(data)
	local el = Common.element(data.spell)
	TechniqueFx.endShot(data, TechniqueFx.overlay(el))
end

return Turret
