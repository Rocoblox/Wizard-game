-- Ball Lightning look (Lightning + Orb, Source "RightHand", pose "BallLightning": both hands cupped at the chest,
-- then shoved out). Phase C rebuild (2026-12-10) to the reel bar (fighter_breakdown.md section 6: the orb with a
-- jagged electric rim, crossed rings like a gyroscope, two-colour language).
--
--   charge   a ball of plasma grows in the right palm (Shock.palm ball): two vein webs and a gold cage of current
--            spinning round a white-hot point, sparks sucked in, current bridging to the cupping left hand, arcs up
--            the arm, a gold glint before the shove. Modest light.
--   release  a 3-frame gold star, a 3D electric starburst, the electric splash, a razor ring and streak sparks.
--   flight   a slow, eerie sphere: white-hot churning core, two crawling vein webs (PlasmaShell) and a spinning gold
--            gyroscope cage (ArcCage) round it, a faint gold skin (Neon, not ForceField: that hides particles),
--            storm-dark wisps trailing behind (the dark neighbour; they vanish with the ball), sparks dropping,
--            short arcs licking off it, and
--            every ~0.25 s a tendril striking the ground (a small burn). Its light is small and flickers.
--   zap      (server "OrbZap") a jagged chain leaps from the orb to the body, strikes twice, star at both ends,
--            the body flashes storm-yellow with current crawling over it.
--   impact   a short world dim (Kit.stage), a 3-frame star, a white shell bursting and cut, a big starburst;
--            a storm of bolts whipping out and down into the ground; a jagged shock ring racing out to the blast
--            radius with a gold ring and a dark band behind it; splash, gold sparks; bodies in the radius flash
--            storm-yellow as the ring reaches them; a burn with glowing cracks, dark rocks, a thin ozone puff; then
--            1.2 s of crackles flickering over the ground and embers drifting.
-- Bolt.luau look interface (muzzle / make / step / stop / impact / late), Charge.luau OWN: charge(data, windUp),
-- and BallLightning.zap(data) for "OrbZap".

local Common = require(script.Parent.Common)
local Ground = require(script.Parent.Ground)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Shock = require(script.Parent.Shock)

local BallLightning = {}

local WHITE = Color3.new(1, 1, 1)
local ARC = Shock.ARC
local OZONE = Color3.fromRGB(92, 92, 104)
local SIZE = 3.2 -- studs across the vein web

local rigs: { [BasePart]: { [string]: any } } = setmetatable({}, { __mode = "k" }) :: any
local rand = Shock.randomUnit

-- ===== charge =====

function BallLightning.charge(data, windUp: number)
	return Shock.palm(data.caster, data.spell, windUp, { scale = 1.6, ball = true, other = "Left" })
end

-- ===== release =====

function BallLightning.muzzle(origin: Vector3, dir: Vector3, el, data)
	local lod = Kit.budget.lod(origin, Kit.isMine(data and data.caster, nil))
	Kit.starFlash(origin, el.Primary, 6, 3)
	Shock.spark(origin, 2.6, 2)
	task.delay(0.035, function()
		Shock.splash(origin, 4, nil, 2)
	end)
	Mesh.play("RingThin", {
		cf = Mesh.up(origin, dir),
		scale = Vector3.new(0.8, 3, 0.8),
		grow = Vector3.new(2.6, 0.2, 2.6),
		time = 0.18,
		hold = 0,
		color = ARC,
		alpha = { 0, 1 },
	})
	Kit.sparks(origin, 16, { el = el, dir = dir, spread = 45, speed = { 25, 50 }, life = { 0.12, 0.3 }, lod = lod })
	Common.sound("OrbCast", origin)
	Common.sound("ZapCharge", origin)
end

-- ===== flight =====

function BallLightning.make(origin: Vector3, dir: Vector3, el, data)
	local lod = Kit.budget.lod(origin, Kit.isMine(data and data.caster, nil))
	local cf = CFrame.lookAt(origin, origin + dir)
	local core = Common.part({ -- the white-hot heart
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * SIZE * 0.3,
		CFrame = cf,
		Color = WHITE,
	})
	local inner = Common.part({ -- a second hot mass churning against it
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * SIZE * 0.42,
		CFrame = cf,
		Color = el.Secondary,
		Transparency = 0.5,
	})
	local skin = Common.part({ -- a faint gold skin (Neon: ForceField would hide the particles behind it)
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * SIZE * 1.0,
		CFrame = cf,
		Color = el.Primary,
		Transparency = 0.9,
	})
	local spinners = {}
	for _, spec in ipairs({
		{ "PlasmaShell", WHITE, 0.1, 0.8, Vector3.new(2.3, 1.7, 0.9) },
		{ "PlasmaShell", ARC, 0.35, 1, Vector3.new(-1.6, -1.2, 0.6) },
		{ "ArcCage", el.Primary, 0.2, 1.12, Vector3.new(1.1, 2.6, 0.5) },
	}) do
		local m = Mesh.clone(spec[1], {
			Color = spec[2],
			Material = Enum.Material.Neon,
			Transparency = spec[3],
			CFrame = cf,
		})
		if m then
			m.Size = m.Size * (SIZE / 2) * spec[4]
			table.insert(spinners, { part = m, alpha = spec[3], spin = spec[5] })
		end
	end
	local att = Instance.new("Attachment")
	att.Parent = core
	Common.emitter(att, { -- a haze of blue-white glow round it
		Texture = Common.Tex.Glow,
		Rate = 16,
		Color = Common.seq(ARC, el.Primary),
		LightEmission = 1,
		Size = Common.nseq({ { 0, SIZE * 1.1 }, { 1, SIZE * 1.5 } }),
		Transparency = Common.nseq({ { 0, 0.78 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.15, 0.25),
	})
	Common.emitter(att, { -- sparks spitting off it and falling
		Texture = Common.Tex.Square,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Squash = Common.nseq({ { 0, 2.8 }, { 1, 1.8 } }),
		Rate = 26 * lod,
		Color = Common.seq(WHITE, el.Primary),
		LightEmission = 1,
		Size = Common.nseq({ { 0, 0.18 }, { 1, 0 } }),
		Speed = NumberRange.new(6, 14),
		SpreadAngle = Vector2.new(180, 180),
		Acceleration = Vector3.new(0, -35, 0),
		Drag = 2,
		Lifetime = NumberRange.new(0.25, 0.5),
	})
	if lod > 0.3 then -- the dark neighbour: storm-dark wisps trailing behind
		Common.emitter(
			att,
			Kit.flip("SmokeRoll", {
				Color = ColorSequence.new(el.Dark),
				LightEmission = 0,
				LightInfluence = 0.4,
				Size = Common.nseq({ { 0, SIZE * 0.5 }, { 1, SIZE * 1.1 } }),
				Transparency = Common.nseq({ { 0, 1 }, { 0.2, 0.6 }, { 1, 1 } }),
				Speed = NumberRange.new(0.5, 1.5),
				Lifetime = NumberRange.new(0.6, 0.9),
				Rate = 10,
				ZOffset = -1,
			})
		)
	end
	local light = if lod > 0.3 then Common.light(core, el.Light, 10, 1) else nil
	rigs[core] = { inner = inner, skin = skin, spinners = spinners, light = light }
	return core
end

function BallLightning.step(entry, pos: Vector3, _dir: Vector3, dt: number)
	entry.t = (entry.t or 0) + dt
	local t = entry.t
	local core = entry.core
	local rig = rigs[core]
	local el = entry.el
	core.CFrame = CFrame.new(pos)
	if not rig then
		return
	end
	-- the core beats: two masses pushing each other about
	local beat = 1 + math.sin(t * 23) * 0.12 + (math.random() - 0.5) * 0.1
	core.Size = Vector3.one * SIZE * 0.3 * beat
	local wob = Vector3.new(math.sin(t * 7), math.cos(t * 9), math.sin(t * 5)) * 0.12
	rig.inner.CFrame = CFrame.new(pos + wob)
	rig.inner.Size = Vector3.one * SIZE * 0.42 * (2 - beat)
	rig.skin.CFrame = CFrame.new(pos)
	for i, s in ipairs(rig.spinners) do
		s.part.CFrame = CFrame.new(pos) * CFrame.Angles(t * s.spin.X, t * s.spin.Y, t * s.spin.Z + i)
		s.part.Transparency = s.alpha + math.random() * 0.25 -- the veins flicker
	end
	if rig.light then
		rig.light.Brightness = 0.7 + math.random() * 0.7
	end
	-- arcs licking over the surface
	entry.nextArc = (entry.nextArc or 0) - dt
	if entry.nextArc <= 0 then
		entry.nextArc = 0.06
		local a = rand()
		local b = (a + rand() * 0.9).Unit
		Common.arc(pos + a * SIZE * 0.5, pos + b * SIZE * 0.55, WHITE, 0.06, 0.06, nil, 4)
		if math.random() < 0.4 then -- a lick of current reaching out off it
			local o = rand()
			Shock.fork(pos + o * SIZE * 0.45, pos + o * (SIZE * 0.5 + 1.5 + math.random() * 1.5), 0.14, ARC, 0.2, 0.08)
		end
	end
	-- now and then a tendril strikes the ground and burns it
	entry.nextTendril = (entry.nextTendril or 0.2) - dt
	if entry.nextTendril <= 0 then
		entry.nextTendril = 0.2 + math.random() * 0.15
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = { Common.Folder, entry.caster }
		local out = Vector3.new(math.random() - 0.5, 0, math.random() - 0.5) * 8
		local hit = workspace:Raycast(pos, Vector3.new(0, -10, 0) + out, params)
		if hit then
			Shock.chain(pos + (hit.Position - pos).Unit * SIZE * 0.4, hit.Position, 0.22, 0.09, { seg = 3, jit = 0.2 })
			Kit.starFlash(hit.Position + hit.Normal * 0.3, ARC, 1.6, 2, { pop = false, streak = false })
			Kit.sparks(hit.Position, 6, { el = el, dir = hit.Normal, spread = 60, speed = { 10, 18 }, gravity = 40 })
			Ground.scorch(hit.Position, hit.Normal, 1.2 + math.random() * 0.8, 2, 0.35)
		end
	end
end

function BallLightning.stop(entry, data)
	local core = entry.core
	local rig = rigs[core]
	rigs[core] = nil
	if rig then
		rig.inner:Destroy()
		rig.skin:Destroy()
		for _, s in ipairs(rig.spinners) do
			s.part:Destroy()
		end
		if rig.light then
			rig.light.Enabled = false
		end
	end
	-- everything goes at once, the storm-dark wisps too (owner 2026-12-10: "the lightning effect leaves instantly but
	-- the black stays with it"): the dark trail already in the air used to play out for up to 0.9 s, and its emitter
	-- kept puffing at the end point after the ball was gone
	for _, c in ipairs(core:GetDescendants()) do
		if c:IsA("ParticleEmitter") then
			c.Enabled = false
			c:Clear()
		elseif c:IsA("PointLight") then
			c.Enabled = false
		end
	end
	core.Transparency = 1
	core.CFrame = CFrame.new(data.point)
	Common.cleanup(core, 0.1)
end

-- ===== impact =====

function BallLightning.impact(data, el, entry)
	local spell = Common.Config.Spells.List[data.spell]
	local r = spell.Explode.Radius
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local center = point + normal * 1
	local mine = Kit.isMine(data.caster, data.victim)
	local budget = Kit.budget.new(center, mine)
	local _, mid = Common.anchor(CFrame.new(center), 3)
	local RACE = 0.22

	-- 1. frame one: a short world dim, a 3-frame star, a white shell bursting (cut), a big starburst
	Kit.stage({ from = center, hold = 0.08, dim = 0.12 })
	Kit.starFlash(center, el.Primary, r * 1.3, 3)
	Shock.spark(center, r * 0.6, 3)
	Mesh.play("PlasmaShell", {
		cf = CFrame.new(center) * Mesh.randomTurn(),
		scale = SIZE * 0.6,
		grow = r * 0.9 / SIZE * 1.6,
		time = 0.2,
		color = WHITE,
		colorTo = ARC,
		hold = 0.3,
		spin = Vector3.new(3, 5, 0),
	})
	Kit.floorLight(point, el.Light, 15, 2.4, 0.5, { budget = budget })

	-- 2. a storm of bolts whipping out, half of them striking down into the ground round it
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { Common.Folder }
	for i = 1, if budget.lod >= 1 then 10 else 5 do
		local d = rand()
		if i % 2 == 0 then
			d = Vector3.new(d.X, -math.abs(d.Y) - 0.4, d.Z).Unit
		end
		local hit = workspace:Raycast(center, d * r, params)
		local e = if hit then hit.Position else center + d * r * (0.6 + math.random() * 0.4)
		task.delay(math.random() * 0.1, function()
			Shock.chain(center, e, 0.4, 0.13, { seg = 4, jit = 0.18 })
			if hit then
				Kit.starFlash(hit.Position + hit.Normal * 0.3, ARC, 2, 2, { pop = false, streak = false })
				Ground.scorch(hit.Position, hit.Normal, 1.5 + math.random(), 3, 0.3)
			end
		end)
	end

	-- 3. hand-off: splash (35 ms), gold streak sparks (60 ms)
	task.delay(0.035, function()
		Shock.splash(mid, r * 0.8, budget, 3)
	end)
	task.delay(0.06, function()
		Kit.sparks(mid, 50, {
			el = el,
			speed = { 35, 70 },
			life = { 0.2, 0.55 },
			gravity = 55,
			drag = 4,
			budget = budget,
		})
	end)

	-- 4. the ground: a jagged shock ring racing to the blast radius, a gold ring behind it with a dark band
	local ground = Ground.find(point + Vector3.new(0, 1, 0), Vector3.yAxis, 6)
	if ground then
		local gp, gn = ground.position, ground.normal
		Shock.ring(gp + gn * 0.1, gn, 1.5, r, RACE + 0.08, { dark = el.Dark })
		Mesh.play("RingThin", {
			cf = Mesh.up(gp + gn * 0.12, gn),
			scale = Vector3.new(1.2, 4, 1.2),
			grow = Vector3.new(r * 0.85, 0.2, r * 0.85),
			time = 0.4,
			hold = 0.1,
			color = el.Primary,
			alpha = { 0, 1 },
			dark = el.Dark,
		})
		-- leftovers: a burn with glowing cracks, dark rocks
		Shock.burn(gp, gn, r * 0.8, el, { cool = 1.2, cracks = true, life = 4 })
		local darkLook = table.clone(ground)
		darkLook.color = ground.color:Lerp(Color3.fromRGB(22, 21, 26), 0.7)
		Mesh.throwRocks(gp, gn, 2, darkLook, math.max(2, math.floor(6 * budget.lod)), 0.9)
		-- the tail: crackles flickering over the ground, less and less often
		local t0 = os.clock()
		local nextCrackle = 0.15
		Shock.animate(function(now: number)
			local t = now - t0
			if t > 1.3 then
				return false
			end
			if t >= nextCrackle then
				nextCrackle = t + 0.05 + t * 0.1
				local a = math.random() * math.pi * 2
				local q = gp + Vector3.new(math.cos(a), 0, math.sin(a)) * math.random() * r * 0.7 + gn * 0.2
				local dd = Vector3.new(math.random() - 0.5, 0, math.random() - 0.5)
				if dd.Magnitude > 1e-3 then
					Shock.bolt(q, q + dd.Unit * (1.5 + math.random() * 2), 0.22, 0.08, true)
				end
			end
			return true
		end)
	end

	-- 5. bodies in the blast flash storm-yellow as the ring reaches them
	for _, v in ipairs(Shock.near(center, r, data.caster)) do
		task.delay(0.03 + v.d / r * RACE, function()
			Shock.hit(v.model, el, { time = 0.45, star = false })
		end)
	end
	if entry then
		entry.overlaid = true
	end

	-- 6. a thin puff of grey ozone, embers drifting. The puff is pale and short: it thins out with the bolts instead of
	-- a dark cloud hanging on after the lightning is gone (owner 2026-12-10)
	task.delay(0.04, function()
		Kit.flipBurst(mid, "SmokeRoll", 4, {
			Color = Common.seq(OZONE, OZONE:Lerp(WHITE, 0.35)),
			LightEmission = 0,
			LightInfluence = 0.5,
			Size = Common.nseq({ { 0, 2.5 }, { 1, 6 } }),
			Transparency = Common.nseq({ { 0, 0.8 }, { 0.2, 0.6 }, { 1, 1 } }),
			Speed = NumberRange.new(4, 8),
			Drag = 2,
			Acceleration = Vector3.new(0, 3, 0),
			Lifetime = NumberRange.new(0.35, 0.5),
			ZOffset = -1,
		}, { budget = budget })
	end)
	task.delay(0.3, function()
		Kit.flipBurst(mid, "EmberSpecks", 14, {
			Color = Common.seq(el.Secondary, el.Primary),
			Size = Common.nseq({ { 0, 0.22 }, { 1, 0 } }),
			Speed = NumberRange.new(3, 9),
			Acceleration = Vector3.new(0, 2, 0),
			Lifetime = NumberRange.new(0.8, 1.5),
		}, { budget = budget })
	end)
	Common.sound("OrbImpact", center)
	Common.sound("ZapStrike", center)
	Common.shake(0.55, 0.3, center, 50)
end

-- the server's BoltEnd arrived after this computer already drew the impact (the blast overlaid everyone in it)
function BallLightning.late(_entry, _data) end

-- ===== the zap on the way (server "OrbZap") =====

function BallLightning.zap(data)
	local victim: Model? = data.victim
	local from: Vector3 = data.from
	if not victim or not from then
		return
	end
	local torso = Shock.torsoOf(victim)
	if not torso then
		return
	end
	local el = Common.element(data.spell)
	local to = torso.Position
	Shock.chain(from, to, 0.4, 0.12, { seg = 4, jit = 0.18 })
	task.delay(0.05, function() -- a second stroke down a new path: real lightning flickers
		if torso.Parent then
			Shock.chain(from, torso.Position, 0.26, 0.09, { seg = 4, jit = 0.18 })
		end
	end)
	Kit.starFlash(from, ARC, 2.6, 2, { pop = false, streak = false })
	Shock.spark(to, 1.8, 2)
	Shock.hit(victim, el, { time = 0.32 })
	Kit.sparks(to, 12, { el = el, speed = { 12, 24 }, gravity = 40, life = { 0.15, 0.35 } })
	Common.sound("ZapStrike", to)
end

return BallLightning
