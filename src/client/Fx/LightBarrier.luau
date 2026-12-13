-- Light Barrier look (Light + Wall, Source "Ground", pose "Wall"; Phase E 2026-12-10, look rules in
-- Docs/VfxReference/VFX_OVERHAUL_PLAN.md section 1). A curtain of sunbeams rising out of a line of light in the
-- ground; on the caster's side a warm pool of light marks where you heal (the Combo Spells twist: "heals you a
-- little while you stand behind it"; the server does the heal, Forms/Wall.luau Wall.shelter, and every screen draws
-- the heal glow on the caster, Fx/Heal.luau). Not a crystal panel (Arcane Wall), fire, ice, rock, wind or water.
-- The solid wall, its advance (W-039), damage and crash hit are the server's; WallMove carries the parts.
--
-- In plain words, phase by phase:
--   charge   a line of light traces itself across the floor from the middle out where the wall will rise, small
--            glints running along it, light pulled down into it, a warm glow pooling on the caster's side.
--   rise     three sun-flares along the line, the ground under it scorched; the curtain is full height in 0.16 s:
--            two rows of tall thin god-ray blades (Blender "LightCurtain", white cores in gold rims) standing on a
--            white-hot foot line, a faint warm glassy face, soft glow breathing over it, dust motes rising up
--            through the beams and small glints; behind it, on the caster's side, a soft gold pool of light on the
--            floor with motes rising out of it (the shelter).
--   advance  it slides forward with the server's wall; the shelter pool follows behind it.
--   crash    it rears and falls forward; where it lands three flares along the line, the blades burst into a spray
--            of streak sparks and lit motes, short shafts of light standing up out of the ground and thinning, a
--            white halo racing out with a dark twin, a long scorched strip, a warm haze, anyone under it flashing
--            gold; the motes drift for a second.

local Arcane = require(script.Parent.Arcane)
local Common = require(script.Parent.Common)
local Ground = require(script.Parent.Ground)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Radiance = require(script.Parent.Radiance)
local WallMove = require(script.Parent.WallMove)

local LightBarrier = {}

local WHITE = Radiance.WHITE

-- ===== charge: the line of light on the floor =====

function LightBarrier.charge(data, windUp: number)
	local char: Model = data.caster
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return nil
	end
	local el, spell = Common.element(data.spell)
	local lv = root.CFrame.LookVector
	local fwd = Vector3.new(lv.X, 0, lv.Z)
	fwd = if fwd.Magnitude > 1e-3 then fwd.Unit else Vector3.zAxis
	local at = root.Position + fwd * spell.Distance
	local look = Ground.find(at, Vector3.yAxis, 8)
	local base = if look then look.position else at - Vector3.new(0, 3, 0)
	local cf = CFrame.lookAt(base + Vector3.new(0, 0.06, 0), base + Vector3.new(0, 0.06, 0) + fwd)
	local w = spell.Width
	local line = Common.part({ Size = Vector3.new(0.05, 0.06, 0.1), CFrame = cf, Color = WHITE })
	local glow =
		Common.part({ Size = Vector3.new(0.05, 0.04, 0.7), CFrame = cf, Color = el.Primary, Transparency = 0.5 })
	local holder, att = Common.anchor(cf * CFrame.new(0, 1.5, 0), windUp + 1)
	holder.Size = Vector3.new(w, 3, 1.5)
	local pull = Common.emitter(att, {
		Texture = Common.Tex.Square,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Squash = Common.nseq({ { 0, 2.6 }, { 1, 1.6 } }),
		Color = Common.seq(el.Core, el.Secondary),
		LightEmission = 1,
		Size = Common.nseq({ { 0, 0.07 }, { 1, 0.12 } }),
		Speed = NumberRange.new(-8, -5),
		Shape = Enum.ParticleEmitterShape.Box,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		Lifetime = NumberRange.new(0.22),
		Rate = 55,
	})
	pull.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
	-- the warm glow pooling on the caster's side (where the shelter will be)
	local pool = Common.part({
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.05, 0.5, 0.5),
		CFrame = (cf * CFrame.new(0, 0, 3.5)) * CFrame.Angles(0, 0, math.pi / 2),
		Color = el.Primary,
		Transparency = 0.85,
	})
	local done = false
	local nextGlint = 0
	Kit.every(function(dt, t)
		if done then
			return false
		end
		local k = math.clamp(t / math.max(windUp * 0.7, 0.05), 0, 1)
		local e = 1 - (1 - k) ^ 2
		line.Size = Vector3.new(math.max(w * e, 0.05), 0.06, 0.1)
		glow.Size = Vector3.new(math.max(w * e, 0.05), 0.04, 0.7 + 0.3 * math.sin(t * 20))
		pool.Size = Vector3.new(0.05, 6 * e + 0.5, w * 0.8 * e + 0.5)
		nextGlint -= dt
		if nextGlint <= 0 then
			nextGlint = 0.07
			local x = (math.random() - 0.5) * w * e
			Kit.starFlash((cf * CFrame.new(x, 0.25, 0)).Position, el.Secondary, 1.4, 2, { pop = false, streak = false })
		end
		if t > windUp + 1 then
			done = true
		end
		return true
	end)
	local function clear()
		done = true
		pull.Enabled = false
		for _, p in ipairs({ line, glow, pool }) do
			Kit.fade(p, 0.15)
		end
	end
	task.delay(windUp + 1.2, clear)
	return {
		stop = function(cancelled: boolean)
			if done then
				return
			end
			clear()
			if cancelled then
				Common.sound("CastFizzle", base)
			end
		end,
	}
end

-- ===== the wall =====

function LightBarrier.up(data)
	local el = Common.element(data.spell)
	local cf: CFrame = data.cframe
	local size: Vector3 = data.size
	local duration: number = data.duration
	local budget = Kit.budget.new(cf.Position, Kit.isMine(data.caster))
	local lod = budget.lod
	local m = WallMove.new(data)
	local w, h, t = size.X, size.Y, size.Z
	local bottom = cf * CFrame.new(0, -h / 2, 0)
	local life = duration + 4
	local state = { mover = m }

	-- the rise: three flares along the line, the ground scorched under it
	for _, x in ipairs({ -w * 0.33, 0, w * 0.33 }) do
		Radiance.flare((bottom * CFrame.new(x, 0.8, 0)).Position, el, 6, { frames = 3, rays = x == 0, pop = x == 0 })
	end
	for _, x in ipairs({ -w * 0.25, w * 0.25 }) do
		local look = Ground.find((bottom * CFrame.new(x, 0, 0)).Position, Vector3.yAxis, 4)
		if look then
			Ground.scorch(look.position, look.normal, w * 0.4, duration, 0.35)
		end
	end
	local line = Common.part({ Size = Vector3.new(w, 0.12, 0.3), CFrame = bottom, Color = WHITE })
	m.add(line, true)
	Common.cleanup(line, life)

	-- the shelter: a soft gold pool of light on the caster's side (+Z), motes rising out of it
	local poolCf = bottom * CFrame.new(0, 0.05, 4.5)
	local pool = Common.part({
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.05, 7, w * 0.85),
		CFrame = poolCf * CFrame.Angles(0, 0, math.pi / 2),
		Color = el.Primary,
		Transparency = 0.82,
	})
	m.add(pool, true)
	Common.cleanup(pool, life)
	local poolMotes = Common.emitter(pool, {
		Texture = Common.Tex.Specs,
		Color = Common.seq(el.Core, el.Secondary),
		LightEmission = 1,
		Size = Common.nseq({ { 0, 0 }, { 0.15, 0.12 }, { 1, 0 } }),
		Speed = NumberRange.new(0.5, 1.5),
		EmissionDirection = Enum.NormalId.Right, -- (a Cylinder's axis is X; Right = up here)
		SpreadAngle = Vector2.new(20, 20),
		Acceleration = Vector3.new(0, 2, 0),
		Lifetime = NumberRange.new(1, 1.6),
		Rate = 26 * lod,
	})

	-- the curtain: a faint warm glassy face, two rows of god-ray blades, a white-hot foot line
	local face = Common.part({
		Size = Vector3.new(w, 0.1, t * 0.5),
		CFrame = bottom,
		Color = el.Secondary,
		Material = Enum.Material.SmoothPlastic,
		Transparency = 0.88,
	})
	local rows = {}
	for i = 1, (if lod >= 0.5 then 2 else 1) do
		local pair = Radiance.pair("LightCurtain", el, if i == 1 then 0.05 else 0.3, if i == 1 then 0.5 else 0.65, 1.12)
		if pair.tpl then
			table.insert(rows, { pair = pair, turn = if i == 1 then CFrame.identity else CFrame.Angles(0, math.pi, 0) })
		else
			pair.destroy()
		end
	end
	local fallback = nil
	if #rows == 0 then -- no kit mesh: a few plain shafts
		fallback = {}
		for i = 1, 9 do
			local x = ((i - 0.5) / 9 - 0.5) * w * 0.95
			table.insert(fallback, { part = Common.part({ Size = Vector3.new(0.25, 1, 0.1), Color = WHITE }), x = x })
		end
	end
	local all = { face }
	for _, r in ipairs(rows) do
		for _, p in ipairs({ r.pair.core, r.pair.rim }) do
			if p then
				table.insert(all, p)
			end
		end
	end
	for _, f in ipairs(fallback or {}) do
		table.insert(all, f.part)
	end
	for _, p in ipairs(all) do
		Common.cleanup(p, life)
	end
	local function setHeight(k: number)
		local hh = math.max(h * k, 0.1)
		bottom = m.vis() * CFrame.new(0, -h / 2, 0)
		local mid = bottom * CFrame.new(0, hh / 2, 0)
		face.Size = Vector3.new(w, hh, t * 0.5)
		face.CFrame = mid
		for i, r in ipairs(rows) do
			local sx = (if i == 1 then w else w * 0.9) / r.pair.tpl.X
			local sy = hh * (if i == 1 then 1.05 else 0.9) / r.pair.tpl.Y
			r.pair.place(
				mid * r.turn * CFrame.new(0, (sy * r.pair.tpl.Y - hh) / 2, 0),
				Vector3.new(r.pair.tpl.X * sx, r.pair.tpl.Y * sy, r.pair.tpl.Z * 3)
			)
		end
		for _, f in ipairs(fallback or {}) do
			f.part.Size = Vector3.new(0.25, hh, 0.1)
			f.part.CFrame = mid * CFrame.new(f.x, 0, 0)
		end
	end
	setHeight(0)

	-- dust motes rising up through the beams, small glints, a breathing glow
	local rising = Common.emitter(face, {
		Texture = Common.Tex.Specs,
		Rate = 34 * lod,
		Color = Common.seq(el.Core, el.Secondary),
		LightEmission = 1,
		Size = Common.nseq({ { 0, 0.16 }, { 1, 0 } }),
		Speed = NumberRange.new(0.5, 1.5),
		Acceleration = Vector3.new(0, 3, 0),
		Lifetime = NumberRange.new(0.8, 1.4),
		SpreadAngle = Vector2.new(180, 180),
	})
	local glints = Common.emitter(face, {
		Texture = Common.Tex.StarFlash4 or Common.Tex.Spark4,
		Rate = 7 * lod,
		Color = Common.seq(WHITE, el.Secondary),
		LightEmission = 1,
		Size = Common.nseq({ { 0, 0 }, { 0.3, 0.8 }, { 1, 0 } }),
		Lifetime = NumberRange.new(0.25, 0.4),
		Rotation = NumberRange.new(-10, 10),
	})
	local breath = Common.emitter(face, {
		Texture = Common.Tex.GlowSoft or Common.Tex.Glow,
		Rate = 4,
		Color = Common.seq(el.Secondary, el.Primary),
		LightEmission = 1,
		Size = NumberSequence.new(math.min(w, h) * 0.7),
		Transparency = Common.nseq({ { 0, 1 }, { 0.4, 0.86 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.8, 1.1),
		Speed = NumberRange.new(0),
	})
	local light = Common.light(face, el.Light, math.min(w, 12), 1.1)

	local grown = false
	Kit.every(function(_dt, age)
		if not face.Parent then
			return false
		end
		if not grown then
			local k = math.clamp(age / 0.16, 0, 1)
			setHeight(1 - (1 - k) ^ 3)
			if k >= 1 then
				grown = true
				for _, p in ipairs(all) do
					m.add(p, false, true)
				end
				Kit.sparks((bottom * CFrame.new(0, h, 0)).Position, 16, {
					el = el,
					dir = Vector3.yAxis,
					spread = 60,
					speed = { 20, 45 },
					life = { 0.15, 0.3 },
					gravity = 30,
					budget = budget,
				})
			end
		end
		if not state.crashed then
			local hum = math.sin(age * 5)
			light.Brightness = 0.9 + hum * 0.15
			for i, r in ipairs(rows) do -- the beams shimmer a little
				r.pair.alpha(math.max(0, 0.08 + math.sin(age * (7 + i * 3) + i) * 0.08))
			end
		end
		return true
	end)
	Common.sound("WallUp", cf.Position)

	function state.crash(d)
		if state.crashed then
			return
		end
		state.crashed = true
		if not grown then
			grown = true
			setHeight(1)
			for _, p in ipairs(all) do
				m.add(p, false, true)
			end
		end
		poolMotes.Enabled = false
		Kit.fade(pool, 0.3)
		m.crash(d, function()
			rising.Enabled = false
			glints.Enabled = false
			breath.Enabled = false
			local zone, zw, zl = WallMove.zone(d)
			local g = Ground.find(zone.Position + Vector3.new(0, 1, 0), Vector3.yAxis, 5)
			local up = if g then g.normal else Vector3.yAxis
			local at = if g then g.position + up * 0.1 else zone.Position
			for _, x in ipairs({ -zw * 0.3, 0, zw * 0.3 }) do
				Radiance.flare(
					(zone * CFrame.new(x, 0.8, 0)).Position,
					el,
					8,
					{ frames = 3, rays = x == 0, pop = x == 0 }
				)
			end
			Radiance.halo(Mesh.up(at, up, 0), 1, math.max(zw, zl) * 0.75, 0.32, el, { color = WHITE, thick = 2.5 })
			Arcane.ring(Mesh.up(at - up * 0.02, up, 0), 1, math.max(zw, zl) * 0.65, 0.4, el.Dark, {
				name = "RingBand",
				thick = 0.7,
				alpha = 0.4,
				material = Enum.Material.SmoothPlastic,
			})
			Kit.floorLight(at, el.Light, 14, 2, 0.5, { budget = budget })
			Arcane.overlayNear(at, math.max(zw, zl) * 0.6, data.caster, el.Primary, 0)
			-- the blades burst into streak sparks and lit motes, short shafts standing up out of the ground
			local _, att = Common.anchor(zone * CFrame.new(0, 0.4, 0) * CFrame.Angles(-math.pi / 2, 0, 0), 2.5)
			task.delay(0.035, function()
				Kit.sparks(att, 34, {
					el = el,
					spread = 70,
					dir = up,
					speed = { 30, 65 },
					life = { 0.2, 0.4 },
					gravity = 40,
					budget = budget,
				})
			end)
			task.delay(0.06, function()
				local nS = if lod >= 1 then 8 elseif lod >= 0.5 then 5 else 2
				for i = 1, nS do
					local p = (zone * CFrame.new(((i - 0.5) / nS - 0.5) * zw, 0, (math.random() - 0.5) * zl * 0.6)).Position
					local gg = Ground.find(p + up * 2, up, 5)
					if gg then
						local hgt = 3 + math.random() * 4
						local shaft = Common.part({
							Size = Vector3.new(0.16, hgt, 0.16),
							CFrame = CFrame.new(gg.position + gg.normal * hgt / 2),
							Color = WHITE,
						})
						local sg = Common.part({
							Size = Vector3.new(0.6, hgt, 0.6),
							CFrame = shaft.CFrame,
							Color = el.Primary,
							Transparency = 0.6,
						})
						Kit.fade({ shaft, sg }, 0.3 + math.random() * 0.25, { thin = "XZ" })
					end
				end
			end)
			Radiance.motes(zone.Position + up * 1.5, 46, el, { speed = { 4, 10 }, life = { 1, 1.8 }, budget = budget })
			Radiance.haze(att, 4, el, { budget = budget, size = Common.nseq({ { 0, 2 }, { 1, 5 } }) })
			if g then
				Ground.scorch(at, up, math.max(zw, zl) * 0.5, 3, 0.4)
			end
			for _, p in ipairs(all) do
				p:Destroy() -- gone on the landing frame, under the flares and sparks
			end
			Kit.fade(line, 0.3, { thin = "Y" })
			Common.shake(0.45, 0.3, zone.Position, 45)
			Common.sound("WallBreak", zone.Position)
		end)
	end
	return state
end

function LightBarrier.crash(data, state)
	if state and state.crash then
		state.crash(data)
	end
end

return LightBarrier
