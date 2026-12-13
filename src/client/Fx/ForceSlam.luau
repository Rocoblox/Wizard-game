-- Force Slam look (Arcane + Slam, Source "Ground", a starter; Phase C 2026-12-10). Fighter reel section 1
-- (power-up burst) and 4 (ground burst): the ground under the caster is marked, then a dome of force bursts out
-- of it. Blue-white energy with white-hot cores; a thin gold rim on the force (fighter reel: gold = force).
--
-- Charge (WindUp, the caster hops): an arcane rune circle draws itself on the floor under the caster with a thin
--   ring marking the edge of the area (the warning, look rule 10). Three thin rings (white, cyan, gold) spin round
--   the body and tighten, streak sparks are pulled in, small arcs crawl over the arms, a cool glow pools on the
--   floor, a star glint just before the landing.
-- Impact: a 3-frame star, a white ground flash, a hex dome of force bursting out to the edge and thinning to
--   nothing, razor-thin shock rings (white fast, cyan slower with a dark twin), an upright air front, an electric
--   splash, streak sparks, crescents rising and curling (blue and gold), every body in the area flashing cyan as
--   the wave reaches it. Physical leftovers: the ground breaks (glowing cracks cooling to navy, slabs, a crater
--   rim), dark rocks thrown up, cool grey dust rolling out. Tail (1.5 s): small arcs flickering over the cracks,
--   cyan embers drifting up.
-- Interface (Fx/Slam.luau Own): charge(data), impact(data). The generic palm charge is switched off for it
-- (Fx/Charge.luau OWN -> Arcane.NoCharge): this module draws the whole charge.

local Arcane = require(script.Parent.Arcane)
local Common = require(script.Parent.Common)
local Ground = require(script.Parent.Ground)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)

local ForceSlam = {}

local WHITE = Arcane.WHITE
local GOLD = Arcane.GOLD

-- a caster's running charge, so the impact can end it
local active: { [Instance]: () -> () } = {}

local function armPoints(char: Model): { Vector3 }
	local pts = {}
	for _, n in ipairs({ "RightUpperArm", "RightLowerArm", "RightHand", "LeftUpperArm", "LeftLowerArm", "LeftHand" }) do
		local p = char:FindFirstChild(n)
		if p and p:IsA("BasePart") then
			table.insert(pts, p.Position)
		end
	end
	return pts
end

-- ===== charge =====

function ForceSlam.charge(data)
	local char: Model = data.caster
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	local el, spell = Common.element(data.spell)
	local windUp: number = data.windUp or spell.WindUp or 0.5
	local r: number = spell.Radius
	local budget = Kit.budget.new(root.Position, Kit.isMine(char))
	local lod = budget.lod
	local old = active[char]
	if old then
		old()
	end

	-- the warning on the floor: a rune circle under the caster, a thin ring at the edge of the area
	local look0 = Ground.find(root.Position, Vector3.yAxis, 8)
	local floor = if look0 then look0.position else root.Position - Vector3.new(0, 3, 0)
	local up = if look0 then look0.normal else Vector3.yAxis
	local rune = Arcane.sigil( -- the RuneSigil mesh (Kit rune decal without it)
		floor,
		up,
		math.min(r * 0.9, 16),
		{ el = el, color = el.Secondary, life = windUp + 0.3, spin = 1.2 }
	)
	local edge = Arcane.neon("RingThin", el.Secondary, 1)
	local edgeSize: Vector3? = nil
	if edge then
		local s = r / (edge.Size.X / 2)
		edgeSize = Vector3.new(edge.Size.X * s, edge.Size.Y * 2, edge.Size.Z * s)
		edge.Size = edgeSize :: Vector3
		edge.CFrame = Mesh.up(floor + up * 0.06, up)
	end

	-- the body: energy pulled in, a cage of thin rings tightening round it, a glow pooled on the floor
	local hub = Common.anchor(CFrame.new(root.Position), windUp + 1.5)
	hub.Size = Vector3.one * 5
	local pull = Common.emitter(hub, {
		Texture = Common.Tex.Square,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Squash = Common.nseq({ { 0, 3 }, { 1, 1.6 } }),
		Color = Common.seq(el.Secondary, WHITE),
		LightEmission = 1,
		Brightness = 2,
		Size = Common.nseq({ { 0, 0.09 }, { 1, 0.16 } }),
		Transparency = Common.nseq({ { 0, 0.6 }, { 0.5, 0 }, { 1, 0 } }),
		Speed = NumberRange.new(-16, -11),
		Shape = Enum.ParticleEmitterShape.Sphere,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		Lifetime = NumberRange.new(0.2, 0.25),
		Rate = math.floor(110 * lod),
		LockedToPart = true,
	})
	pull.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
	local _, floorAtt = Common.anchor(CFrame.lookAt(floor + up * 0.1, floor + up * 2), windUp + 1.5)
	local pool = Common.emitter(floorAtt, {
		Texture = Common.Tex.GlowSoft or Common.Tex.Glow,
		Color = ColorSequence.new(el.Primary),
		LightEmission = 1,
		Orientation = Enum.ParticleOrientation.VelocityPerpendicular,
		EmissionDirection = Enum.NormalId.Front,
		Speed = NumberRange.new(0.01),
		Size = NumberSequence.new(9),
		Transparency = Common.nseq({ { 0, 0.6 }, { 1, 0.85 } }),
		Lifetime = NumberRange.new(0.12, 0.16),
		Rate = 30,
		LockedToPart = true,
	})
	local done = false
	local cage = Arcane.gyro({
		count = if lod >= 1 then 3 else 2,
		colors = { WHITE, el.Secondary, GOLD },
		radius = 4.2,
		alpha = 0.4,
		spin = 5,
		centre = function()
			return if not done and root.Parent then root.Position - Vector3.new(0, 0.4, 0) else nil
		end,
	})
	local light = Common.light(hub, el.Light, 7, 0)
	Common.tween(light, windUp, { Brightness = 1.4, Range = 10 })
	Common.sound("SlamCharge", root)

	local function finish()
		if done then
			return
		end
		done = true
		if active[char] == finish then
			active[char] = nil
		end
		pull.Enabled = false
		pool.Enabled = false
		light:Destroy()
		cage.stop()
		if rune then
			rune:stop()
		end
		if edge then
			edge:Destroy()
		end
		Common.cleanup(hub, 0.4)
	end
	active[char] = finish
	local cancelConn
	cancelConn = Common.Cancelled.Event:Connect(function(who)
		if who == char then
			cancelConn:Disconnect()
			finish()
		end
	end)

	local nextArc = 0
	local glinted = false
	Kit.every(function(dt, t)
		if done or not root.Parent or t > windUp + 0.9 then
			if cancelConn.Connected then
				cancelConn:Disconnect()
			end
			finish()
			return false
		end
		local k = math.clamp(t / windUp, 0, 1)
		hub.CFrame = CFrame.new(root.Position)
		cage.radius = 4.2 - 2 * k
		cage.alpha = 0.4 - 0.3 * k
		pool.Size = NumberSequence.new(8 + 8 * k)
		if edge and edgeSize then
			edge.Transparency = 0.75 - 0.4 * k + math.sin(t * 30) * 0.05
		end
		nextArc -= dt
		if nextArc <= 0 and lod >= 0.5 then
			nextArc = 0.05
			local pts = armPoints(char)
			if #pts >= 2 then
				local i = math.random(1, #pts - 1)
				local a = pts[i] + Arcane.randomUnit() * 0.3
				local b = pts[i + 1] + Arcane.randomUnit() * 0.4
				Common.arc(a, b, WHITE, 0.05, 0.06, nil, 3)
				Common.arc(a, b, el.Secondary, 0.12, 0.05, nil, 3)
			end
		end
		if not glinted and k >= 0.75 then
			glinted = true
			Kit.starFlash(root.Position, el.Secondary, 5, 3, { pop = false })
		end
		return true
	end)
end

-- ===== impact =====

function ForceSlam.impact(data)
	local el = Common.element(data.spell)
	local caster: Model? = data.caster
	local center: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local r: number = data.radius
	local RACE = 0.3
	local budget = Kit.budget.new(center, Kit.isMine(caster))
	local fin = caster and active[caster]
	if fin then
		fin()
	end
	local lift = center + normal * 0.25
	local _, att = Common.anchor(CFrame.lookAt(lift, lift + normal), 4)

	-- 1. frame one: star, white ground flash, the dome of force bursting out to the edge and thinning away
	Kit.starFlash(center + normal * 1.5, el.Secondary, 14, 3)
	Common.disc(center + normal * 0.08, normal, WHITE, 4, 10, 0.07, 0.05)
	Mesh.energy("SpikeBurst", { cf = Mesh.up(lift, normal), scale = 2.2, time = 0.05, cut = true, dark = false }, el)
	local dome = Arcane.neon("HexDome", el.Secondary, 0.15)
	local domeRim = Arcane.neon("HexDome", WHITE, 0.4)
	if dome and domeRim then
		local tpl = dome.Size
		local cf = Mesh.up(center, normal)
		Kit.every(function(_dt, t)
			local k = t / RACE
			if k >= 1 then
				dome:Destroy()
				domeRim:Destroy()
				return false
			end
			local g = 1 - (1 - k) ^ 3
			local rad = 1 + (r - 1) * g
			local s = rad / (tpl.X / 2)
			local flat = 0.55 * (1 - 0.6 * k) -- it flattens as it spreads
			dome.Size = Vector3.new(tpl.X * s, tpl.Y * s * flat, tpl.Z * s)
			domeRim.Size = dome.Size * 1.01
			dome.CFrame = cf * CFrame.new(0, dome.Size.Y / 2 - 0.2, 0)
			domeRim.CFrame = dome.CFrame
			dome.Transparency = 0.15 + 0.85 * k ^ 1.5
			domeRim.Transparency = 0.4 + 0.6 * k
			return true
		end)
	end
	Kit.floorLight(center, el.Light, 16, 2.6, 0.6, { budget = budget, reach = 4 })

	-- 2. shock: thin rings racing out (white fast, cyan slower with a dark twin outside), a gold rim, an air front
	Arcane.shockRings(center, normal, r, el, 0.32)
	Arcane.ring(Mesh.up(center + normal * 0.12, normal), 1, r * 0.7, 0.4, GOLD, { thick = 2, alpha = 0.1 })
	Mesh.play("ShockFront", {
		cf = Mesh.up(lift, normal),
		scale = Vector3.new(r * 0.1, 4, r * 0.1),
		grow = Vector3.new(9, 0.4, 9),
		time = 0.34,
		hold = 0,
		color = el.Secondary,
		alpha = { 0.45, 1 },
	})

	-- 3. hand-off: splash (35 ms), sparks (60 ms), crescents rising
	task.delay(0.035, function()
		Kit.flipBurst(att, "ElectricSplash", 3, {
			Color = Common.seq(WHITE, el.Secondary),
			Size = Common.nseq({ { 0, 6 }, { 1, 9 } }),
			Lifetime = NumberRange.new(0.1, 0.14),
			Speed = NumberRange.new(0),
			Brightness = 3,
			ZOffset = 1,
		}, { budget = budget })
	end)
	task.delay(0.06, function()
		Kit.sparks(att, 40, {
			el = el,
			color = el.Secondary,
			dir = normal,
			spread = 60,
			speed = { 45, 95 },
			life = { 0.2, 0.45 },
			gravity = 70,
			drag = 5,
			budget = budget,
		})
		Kit.sparks(lift + normal * 0.5, 16, { color = GOLD, speed = { 30, 60 }, life = { 0.15, 0.3 }, budget = budget })
	end)
	Arcane.risingSlashes(center, el, if budget.lod >= 1 then 5 else 3, { el.Secondary, GOLD, WHITE })

	-- 4. the bodies in the area flash as the wave reaches them
	Arcane.overlayNear(center, r, caster, el.Secondary, RACE)

	-- 5. physical leftovers: broken ground, crater rim, dark rocks, cool dust
	if data.grounded then
		local look = Ground.impact(center, normal, r * 0.7, {
			glow = el.Primary,
			glowCore = WHITE,
			glowTime = 1.2,
			crackScale = 1.4,
			slabs = if budget.lod >= 1 then 12 else 6,
			pebbleCount = if budget.lod >= 1 then 10 else 4,
		})
		Mesh.rock("Crater", {
			cf = Mesh.up(center + normal * 0.05, normal),
			scale = Vector3.new(r * 0.2, 1.2, r * 0.2),
			grow = Vector3.new(1.2, 1.1, 1.2),
			time = 3,
			hold = 0.85,
		}, look)
		if look then
			local darkLook = table.clone(look)
			darkLook.color = look.color:Lerp(Arcane.ROCK, 0.7)
			Mesh.throwRocks(center, normal, r * 0.4, darkLook, math.max(3, math.floor(9 * budget.lod)), 1.1)
		end
		-- faceted arcane crystal splinters thrown up out of the slam with the rocks (Blender LanceShard set)
		Arcane.shatter(center + normal * 0.6, math.max(3, math.floor(8 * budget.lod)), el, {
			dir = normal,
			spread = 0.9,
			speed = { 18, 36 },
			scale = 0.9,
		})
		local dustColor = if look then look.color:Lerp(Arcane.DUST, 0.6) else Arcane.DUST
		local _, dustAtt = Common.anchor(CFrame.lookAt(lift + normal * 0.4, lift + normal * 2), 3)
		Kit.flipBurst(dustAtt, "DustBurst", 16, {
			Color = ColorSequence.new(dustColor),
			EmissionDirection = Enum.NormalId.Front,
			SpreadAngle = Vector2.new(88, 88),
			Speed = NumberRange.new(r * 1.2, r * 1.8),
			Drag = 3.5,
			Acceleration = Vector3.new(0, 1, 0),
			Size = Common.nseq({ { 0, 3 }, { 1, 8 } }),
			Transparency = Common.nseq({ { 0, 1 }, { 0.12, 0.4 }, { 1, 1 } }),
			Lifetime = NumberRange.new(1.1, 1.6),
			LightInfluence = 0,
			LightEmission = 0,
		}, { budget = budget })
	end
	if budget.lod >= 0.5 then
		Kit.flipBurst(
			att,
			"SmokeRoll",
			4,
			Arcane.smoke(el.Dark, { -- the dark neighbour right at the core
				Size = Common.nseq({ { 0, 3 }, { 1, 6 } }),
				Speed = NumberRange.new(2, 5),
				Transparency = Common.nseq({ { 0, 0.4 }, { 1, 1 } }),
				Lifetime = NumberRange.new(0.8, 1.1),
			}),
			{ budget = budget }
		)
	end

	-- 6. the tail: small arcs flickering over the ground (less and less often), embers drifting up
	task.delay(0.3, function()
		Kit.flipBurst(
			att,
			"EmberSpecks",
			16,
			Arcane.embers(el, {
				EmissionDirection = Enum.NormalId.Front,
				SpreadAngle = Vector2.new(70, 70),
				Speed = NumberRange.new(4, 10),
				Acceleration = Vector3.new(0, 3, 0),
				Lifetime = NumberRange.new(0.8, 1.5),
			}),
			{ budget = budget }
		)
	end)
	local nextCrackle = 0.25
	Kit.every(function(_dt, t)
		if t > 1.5 then
			return false
		end
		if t >= nextCrackle and budget.lod >= 0.5 then
			nextCrackle = t + 0.05 + t * 0.1
			local a = math.random() * math.pi * 2
			local d = math.random() * r * 0.5
			local q = center + Vector3.new(math.cos(a), 0, math.sin(a)) * d + normal * 0.2
			local dir = Vector3.new(math.random() - 0.5, 0, math.random() - 0.5)
			if dir.Magnitude > 1e-3 then
				local q2 = q + dir.Unit * (1.5 + math.random() * 2)
				Common.arc(q, q2, WHITE, 0.06, 0.07, 0.4, 3)
				Common.arc(q, q2, el.Secondary, 0.14, 0.06, 0.4, 3)
			end
		end
		return true
	end)

	Common.sound("SlamImpact", center)
	Common.shake(0.7, 0.35, center, 50)
end

return ForceSlam
