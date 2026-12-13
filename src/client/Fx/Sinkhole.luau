-- Sinkhole look (Rare Reaction Earth + Shadow, Form Pillar, Source Ground, Phase E wave 2; look rules in
-- Docs/VfxReference/VFX_OVERHAUL_PLAN.md section 1). "The ground opens and the target gets stuck" (Root).
-- Colours: Config Elements.Sinkhole (near-black soil, a cold violet glow down in the cracks).
-- Called through Fx/Earth.luau (PillarOwn: PillarCast -> warn, PillarRise -> rise) and Fx/Charge.luau (OWN).
--
-- In plain words, phase by phase:
--   charge   (pose "Sinkhole": crouched, the right hand clawed high, then driven down at the floor) the ground under
--            the caster answers: violet cracks creep out from the foot, stones lift and tremble (Earth.groundCharge).
--   warning  (0.6 s) at the aimed spot the ground starts to give: violet cracks race out to the edge of the area, a
--            thin violet ring marks it, a dark stain spreads from the middle, grit and pebbles trickle DOWN into
--            the middle, and the ground rumbles.
--   rise     frame one: a low cold-violet star and the ground caves in: a ring of broken plates (Blender "SinkRim",
--            in the ground's own rock colour) tips down into a deep black funnel (Blender "SinkFunnel") with a
--            violet glow far down in it; stones on the edge slide and drop into the hole, dust is sucked down and
--            then puffs back up as a dark column, a thin violet ring snaps out, streak sparks, a short violet floor
--            light; the bodies caught flash violet, and their feet are gripped by stone (Root look, Fx/Root.luau).
--   tail     the hole stays while the victims are stuck (Effects.Root.Time), the glow dims, then the plates sink
--            back flat, the funnel closes and a dark scar of cracks is left.
-- Visual only: the server roots people (Forms/Pillar.luau, StatusService Root).

local Common = require(script.Parent.Common)
local Earth = require(script.Parent.Earth)
local Ground = require(script.Parent.Ground)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Targets = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").Modules.Targets)

local Sinkhole = {}

local ROCKS = { "Rock1", "Rock2", "Rock3", "Rock4" }

-- the warning's running bits, so the rise can switch them off
local warnings: { [string]: { emitters: { ParticleEmitter } } } = {}

local function key(data): string
	return tostring(data.caster) .. ":" .. math.floor(data.point.X) .. ":" .. math.floor(data.point.Z)
end

local function holdTime(): number
	local root = Common.Config.Spells.Effects.Root
	return (root and root.Time or 1.5) + 0.3
end

-- the overlay: violet (the element's glow), never the pale rim
local function overlayColor(el): Color3
	return el.Primary:Lerp(el.Secondary, 0.3)
end

-- ===== charge =====

function Sinkhole.charge(data, windUp: number)
	return Earth.groundCharge(data, windUp, { stones = 5, reach = 3.4 })
end

-- ===== warning =====

function Sinkhole.warn(data)
	local el, spell = Common.element(data.spell)
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local warning: number = data.warning or 0.6
	local r: number = spell.Radius
	local budget = Kit.budget.new(point, Kit.isMine(data.caster))
	local look = Ground.find(point, normal, 4)

	-- violet cracks racing out to the edge, and the thin ring marking the area
	Earth.cracksOut(point, r * 1.25, if budget.lod >= 1 then 8 else 5, el, warning * 0.8, {
		cool = warning + holdTime() + 0.6,
		life = warning + holdTime() + 2.5,
		width = 0.22,
		start = 0.3,
	})
	Mesh.play("RingThin", {
		cf = Mesh.up(point + normal * 0.08, normal),
		scale = Vector3.new(r * 1.1, 3, r * 1.1),
		grow = Vector3.new(0.9, 1, 0.9),
		time = warning + 0.1,
		hold = 0.85,
		color = el.Primary,
		alpha = { 0.1, 1 },
		spin = Vector3.new(0, -0.7, 0),
	})
	-- a dark stain spreading from the middle
	local stain = Common.part({
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.04, 1, 1),
		CFrame = CFrame.lookAt(point + normal * 0.04, point + normal) * CFrame.Angles(0, math.rad(90), 0),
		Color = el.Dark,
		Material = Enum.Material.SmoothPlastic,
		Transparency = 0.25,
	})
	Common.tween(stain, warning, { Size = Vector3.new(0.04, r * 1.7, r * 1.7) }, Enum.EasingStyle.Quad)
	Common.cleanup(stain, warning + 0.3)
	-- grit and pebbles trickling DOWN into the middle, a violet glow pooling deep in it
	local emitters: { ParticleEmitter } = {}
	local holder, att = Common.anchor(CFrame.lookAt(point + normal * 0.2, point + normal * 2), warning + 2)
	holder.Size = Vector3.new(r * 1.8, 0.2, r * 1.8)
	if budget:take("emitters", 3) >= 3 then
		table.insert(
			emitters,
			Common.emitter(att, {
				Texture = Common.Tex.Glow,
				Color = Common.seq(el.Primary),
				Orientation = Enum.ParticleOrientation.VelocityPerpendicular,
				EmissionDirection = Enum.NormalId.Front,
				Speed = NumberRange.new(0.01),
				Size = Common.nseq({ { 0, r * 0.6 }, { 1, r * 1.1 } }),
				Transparency = Common.nseq({ { 0, 0.7 }, { 1, 0.9 } }),
				Lifetime = NumberRange.new(0.12, 0.16),
				Rate = 30,
				LockedToPart = true,
			})
		)
		table.insert(
			emitters,
			Common.emitter(holder, { -- pebbles hop and fall back into the middle (pulled in by the acceleration)
				Texture = Common.Tex.Rocks,
				FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2,
				FlipbookMode = Enum.ParticleFlipbookMode.Random,
				Color = Common.seq(if look then look.color else Earth.ROCK),
				LightEmission = 0,
				LightInfluence = 1,
				Rate = 36 * budget.lod,
				Size = Common.nseq({ { 0, 0.4 }, { 1, 0.25 } }),
				Speed = NumberRange.new(3, 6),
				Acceleration = Vector3.new(0, -50, 0),
				Lifetime = NumberRange.new(0.3, 0.45),
				SpreadAngle = Vector2.new(20, 20),
				EmissionDirection = Enum.NormalId.Top,
				Rotation = NumberRange.new(0, 360),
				RotSpeed = NumberRange.new(-300, 300),
			})
		)
		table.insert(
			emitters,
			Common.emitter(
				holder,
				Earth.dustProps({ -- dust drifting low, sinking
					Color = ColorSequence.new(Earth.DUST:Lerp(el.Dark, 0.45)),
					Rate = 10 * budget.lod,
					EmissionDirection = Enum.NormalId.Top,
					SpreadAngle = Vector2.new(60, 60),
					Speed = NumberRange.new(1, 2),
					Acceleration = Vector3.new(0, -1.5, 0),
					Size = Common.nseq({ { 0, 1.5 }, { 1, 3 } }),
					Transparency = Common.nseq({ { 0, 1 }, { 0.2, 0.55 }, { 1, 1 } }),
					Lifetime = NumberRange.new(0.6, 0.9),
				})
			)
		)
	end
	local k = key(data)
	warnings[k] = { emitters = emitters }
	task.delay(warning + 0.3, function()
		local w = warnings[k]
		if w then
			warnings[k] = nil
			for _, e in ipairs(w.emitters) do
				e.Enabled = false
			end
		end
	end)
	Common.sound("PillarWarn", point)
	Common.shake(0.25, warning, point, 30)
end

-- ===== rise: the ground caves in =====

-- a stone on the rim that slides and drops into the hole, then is gone
local function dropIn(point: Vector3, n: Vector3, r: number, look, delay: number)
	local a = math.random() * math.pi * 2
	local out = Vector3.new(math.cos(a), 0, math.sin(a))
	local mat, col = Earth.rockLook(look)
	local p = Mesh.clone(ROCKS[math.random(1, #ROCKS)], { Material = mat, Color = col })
	if not p then
		return
	end
	p.Size *= 0.5 + math.random() * 0.5
	local from = point + out * r * (0.75 + math.random() * 0.2) + n * 0.3
	local to = point - n * (2.5 + math.random() * 1.5) + out * 0.4
	p.CFrame = CFrame.new(from) * CFrame.Angles(math.random() * 6, math.random() * 6, 0)
	task.delay(delay, function()
		if p.Parent then
			Common.tween(
				p,
				0.35,
				{ CFrame = CFrame.new(to) * CFrame.Angles(math.random() * 6, math.random() * 6, 0) },
				Enum.EasingStyle.Quad,
				Enum.EasingDirection.In
			)
		end
	end)
	Common.cleanup(p, delay + 0.4)
end

function Sinkhole.rise(data)
	local el, spell = Common.element(data.spell)
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local r: number = spell.Radius
	local budget = Kit.budget.new(point, Kit.isMine(data.caster))
	local look = Ground.find(point, normal, 4)
		or { position = point, normal = normal, color = Earth.ROCK, material = Enum.Material.Slate }
	local n: Vector3 = look.normal
	local hold = holdTime()

	local w = warnings[key(data)]
	if w then
		warnings[key(data)] = nil
		for _, e in ipairs(w.emitters) do
			e.Enabled = false
		end
	end

	-- 1. frame one: a low violet star, the funnel opening and the rim tipping in
	Kit.starFlash(point + n * 1.2, el.Primary, 13, 3, { core = el.Core })
	Kit.floorLight(point, el.Light, 14, 1.8, 0.6, { budget = budget })
	local mat, col = Earth.rockLook(look)
	local rimCol = col:Lerp(el.Dark, 0.25)
	local funnelDepth = r * 0.9
	local funnel = Mesh.clone("SinkFunnel", { Material = Enum.Material.SmoothPlastic, Color = el.Dark })
	local glow = Mesh.clone("SinkFunnel", { Material = Enum.Material.Neon, Color = el.Primary, Transparency = 0.35 })
	local rim = Mesh.clone("SinkRim", { Material = mat, Color = rimCol })
	local parts: { BasePart } = {}
	local function place(p: BasePart?, width: number, height: number, depthOffset: number)
		if not p then
			return
		end
		local tpl = p.Size
		p.Size = Vector3.new(width, 0.05, width * tpl.Z / tpl.X)
		p.CFrame = Mesh.up(point + n * depthOffset, n, math.random() * 6.28)
		table.insert(parts, p)
		-- opens in 3 frames: deepens from flat to full height (anchored at its top for the funnel)
		local t0 = os.clock()
		local cf0 = p.CFrame
		Kit.every(function()
			if not p.Parent then
				return false
			end
			local k = math.clamp((os.clock() - t0) / 0.06, 0, 1)
			local h = math.max(height * k, 0.05)
			p.Size = Vector3.new(p.Size.X, h, p.Size.Z)
			p.CFrame = cf0 * CFrame.new(0, -h / 2, 0)
			return k < 1
		end)
	end
	if funnel then
		place(funnel, r * 1.75, funnelDepth, 0.06)
	end
	if glow then
		-- the violet glow far down: a smaller copy deep inside the black funnel
		place(glow, r * 0.7, funnelDepth * 0.4, -funnelDepth * 0.55)
	end
	if rim then
		place(rim, r * 2.15, r * 0.45, 0.35)
		rim.CastShadow = true
	end
	if not funnel then -- without the kit mesh: a dark pit disc
		local pit = Common.part({
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(0.05, r * 1.7, r * 1.7),
			CFrame = CFrame.lookAt(point + n * 0.05, point + n) * CFrame.Angles(0, math.rad(90), 0),
			Color = el.Dark,
			Material = Enum.Material.SmoothPlastic,
		})
		table.insert(parts, pit)
	end

	-- 2. +35 ms: a thin violet ring snapping out, sparks; dust sucked down and puffing back up
	local _, att = Common.anchor(CFrame.lookAt(point + n * 0.6, point + n * 3), 3)
	task.delay(0.035, function()
		Mesh.play("RingThin", {
			cf = Mesh.up(point + n * 0.15, n),
			scale = Vector3.new(r * 0.6, 4, r * 0.6),
			grow = Vector3.new(3.2, 0.15, 3.2),
			time = 0.3,
			hold = 0.1,
			color = el.Secondary,
			alpha = { 0, 1 },
		})
		Kit.sparks(att, 26, {
			el = el,
			color = el.Primary,
			dir = n,
			spread = 60,
			speed = { 35, 70 },
			life = { 0.15, 0.35 },
			gravity = 60,
			budget = budget,
		})
	end)
	-- the rim stones slide in, one after another
	for i = 1, if budget.lod >= 1 then 7 else 3 do
		dropIn(point, n, r, look, 0.04 + i * 0.05)
	end
	task.delay(0.12, function()
		Earth.dustColumn(
			point,
			n,
			2.6,
			{ count = 10, spread = 25, color = Earth.DUST:Lerp(el.Dark, 0.5), budget = budget }
		)
		-- dark smoke welling up out of the hole
		Kit.flipBurst(att, "SmokeRoll", 10, {
			Color = Common.seq(el.Dark, el.Dark:Lerp(el.Primary, 0.25)),
			LightEmission = 0,
			LightInfluence = 0.3,
			Size = Common.nseq({ { 0, 2 }, { 1, r * 0.8 } }),
			Transparency = Common.nseq({ { 0, 0.4 }, { 0.6, 0.6 }, { 1, 1 } }),
			Speed = NumberRange.new(3, 7),
			SpreadAngle = Vector2.new(25, 25),
			EmissionDirection = Enum.NormalId.Front,
			Drag = 2,
			Lifetime = NumberRange.new(0.9, 1.3),
		}, { budget = budget })
	end)
	Ground.rubble(point, n, r * 1.3, look, if budget.lod >= 1 then 8 else 4)

	-- 3. the bodies caught flash violet (their feet are gripped by the Root look from the server's Status)
	for _, victim in ipairs(Targets.all()) do
		local vr = Targets.root(victim)
		if victim ~= data.caster and vr then
			local o = vr.Position - point
			if Vector3.new(o.X, 0, o.Z).Magnitude <= r + 1 and o.Y > -2 and o.Y < 7 then
				Kit.hitOverlay(victim, overlayColor(el), 0.45)
			end
		end
	end

	-- 4. tail: the glow dims while they're stuck; then the hole closes and a dark scar stays
	if glow then
		task.delay(0.3, function()
			if glow.Parent then
				Common.tween(glow, hold, { Transparency = 0.8, Color = el.Primary:Lerp(el.Dark, 0.6) })
			end
		end)
	end
	task.delay(hold, function()
		for _, p in ipairs(parts) do
			if p.Parent then
				local s = p.Size
				Common.tween(
					p,
					0.45,
					{ Size = Vector3.new(s.X, 0.05, s.Z), CFrame = p.CFrame * CFrame.new(0, s.Y / 2, 0) },
					Enum.EasingStyle.Quad,
					Enum.EasingDirection.In
				)
				Kit.fade(p, 0.3, { delay = 0.4 })
			end
		end
		Earth.dustColumn(point, n, 1.6, { count = 5, spread = 60, color = Earth.DUST:Lerp(el.Dark, 0.4) })
		Common.sound("PillarWarn", point)
	end)

	Common.sound("PillarRise", point)
	Common.sound("SlamImpact", point)
	Common.shake(0.7, 0.3, point, 45)
end

-- the hit message for a body (Fx/init.luau BodyHit): the overlay is drawn in rise; nothing more here
function Sinkhole.hit(_point: Vector3, el, data)
	if data and data.victim then
		Kit.hitOverlay(data.victim, overlayColor(el), 0.45)
	end
end

return Sinkhole
