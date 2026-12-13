-- Shadow Veil look (Shadow + Wall, Source "Ground", Phase E 2026-12-10; look rules in
-- Docs/VfxReference/VFX_OVERHAUL_PLAN.md section 1, Shadow's palette in Fx/Void.luau). A hanging curtain of shadow
-- that unfurls up out of a seam in the ground, rears like a wave (WallMove), advances (W-039) and finally crashes
-- forward (W-040) in a sheet of darkness. Not a panel, flames, ice, stone, wind or water (the other walls), and
-- never a solid black slab: folds of see-through navy cloth with a thin cold edge, smoke pouring off it.
--
-- In plain words, phase by phase:
--   charge   (pose "ShadowVeil": both arms swept low and wide, then lifted as if raising a sheet) the line where it
--            will rise darkens: a seam of darkness opens along the ground in front, navy smoke seeping out of it,
--            cold specks drawn down into it.
--   rise     a cold star at the middle; the veil is full height on frame one: three overlapping hanging drapes
--            (Blender "VeilDrape": soft folds, tattered hem) in see-through navy, a darker copy behind, a thin cold
--            rim copy, a faint violet glow along the seam at its foot; it ripples (the folds sway and breathe),
--            smoke pours up off its top edge and drifts, wisps tear off its hem, cold specks hang in it.
--   advance  it slides forward leaving dark stains on the ground; anyone it touches flashes the cold rim colour.
--   crash    it rears and falls forward; where it lands a cold star, a sheet of darkness rolls over the strip,
--            thin shadow blades flung forward and thinning, cold streak sparks, splinters of void, a long dark
--            stain draining away, a short violet floor light; everyone in the strip flashes; it tears apart into
--            smoke.
--
-- Interface: Fx/Wall.luau's Own (up / crash) and ShadowVeil.charge for Fx/Charge.

local RunService = game:GetService("RunService")

local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Void = require(script.Parent.Void)
local WallMove = require(script.Parent.WallMove)

local ShadowVeil = {}

local COLD = Void.COLD
local PANELS = 3

-- ===== charge: the seam opening on the ground =====

function ShadowVeil.charge(data, windUp: number)
	local char: Model = data.caster
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return nil
	end
	local _, spell = Common.element(data.spell)
	local aim: Vector3? = data.aim
	local look = if aim then Vector3.new(aim.X - root.Position.X, 0, aim.Z - root.Position.Z) else Vector3.zero
	if look.Magnitude < 0.5 then
		look = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
	end
	look = look.Unit
	local center = root.Position + look * (spell.Distance or 7)
	local g = Kit.findGround(center + Vector3.yAxis * 2, Vector3.yAxis, 10)
	local at = if g then g.position else center - Vector3.yAxis * 3
	local w = spell.Width or 14
	local lod = Kit.budget.lod(at, Kit.isMine(char))
	local cf = CFrame.lookAt(at, at + look)
	-- the seam: a thin dark strip that opens from the middle out, with a cold thread along it
	local seam = Common.part({
		Size = Vector3.new(0.1, 0.06, 0.5),
		CFrame = cf * CFrame.new(0, 0.04, 0),
		Color = Void.DEEP,
		Material = Enum.Material.SmoothPlastic,
		Transparency = 0.2,
	})
	local thread = Common.part({
		Size = Vector3.new(0.1, 0.05, 0.08),
		CFrame = cf * CFrame.new(0, 0.07, 0),
		Color = COLD,
		Transparency = 0.2,
	})
	local holder =
		Common.part({ Size = Vector3.new(0.5, 0.2, 0.6), CFrame = cf * CFrame.new(0, 0.2, 0), Transparency = 1 })
	local seep = Common.emitter(
		holder,
		Void.smoke({
			Color = Common.seq(Void.DEEP, Void.MID),
			Shape = Enum.ParticleEmitterShape.Box,
			EmissionDirection = Enum.NormalId.Top,
			Size = Common.nseq({ { 0, 0.8 }, { 1, 2.2 } }),
			Transparency = Common.nseq({ { 0, 1 }, { 0.25, 0.45 }, { 1, 1 } }),
			Speed = NumberRange.new(1, 2.5),
			SpreadAngle = Vector2.new(15, 15),
			Lifetime = NumberRange.new(0.6, 0.9),
			Rate = 30 * lod,
		})
	)
	local specks = Common.emitter(holder, {
		Texture = Common.Tex.Square,
		Shape = Enum.ParticleEmitterShape.Box,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Squash = Common.nseq({ { 0, 2.6 }, { 1, 1.6 } }),
		Color = Common.seq(COLD),
		LightEmission = 1,
		Size = Common.nseq({ { 0, 0.07 }, { 1, 0.02 } }),
		EmissionDirection = Enum.NormalId.Top,
		Speed = NumberRange.new(-9, -6), -- drawn down into the seam
		Lifetime = NumberRange.new(0.25),
		Rate = 20 * lod,
	})
	Kit.starFlash(at + Vector3.yAxis * 0.5, COLD, 2, 2, { pop = false, streak = false })
	local done = false
	Kit.every(function(_dt, t)
		if done then
			return false
		end
		if t > windUp + 2 then
			return false
		end
		local k = math.clamp(t / math.max(windUp, 0.05), 0, 1)
		local e = 1 - (1 - k) ^ 2
		seam.Size = Vector3.new(0.1 + (w - 0.1) * e, 0.06, 0.3 + 0.4 * e)
		thread.Size = Vector3.new(0.1 + (w * 0.98 - 0.1) * e, 0.05, 0.08)
		holder.Size = Vector3.new(math.max(w * e, 0.5), 0.2, 0.6)
		return true
	end)
	return {
		stop = function(cancelled: boolean)
			done = true
			seep.Enabled = false
			specks.Enabled = false
			Common.cleanup(holder, 1)
			Kit.fade({ seam, thread }, if cancelled then 0.3 else 0.12, { thin = "Z" })
			if cancelled then
				Common.sound("CastFizzle", at)
			end
		end,
	}
end

-- ===== the veil =====

function ShadowVeil.up(data)
	local el, spell = Common.element(data.spell)
	local cf: CFrame = data.cframe
	local size: Vector3 = data.size
	local duration: number = data.duration
	local w, h, t = size.X, size.Y, size.Z
	local m = WallMove.new(data)
	local life = duration + 6
	local mine = Kit.isMine(data.caster)
	local budget = Kit.budget.new(cf.Position, mine)
	local lod = budget.lod
	local basePos = (cf * CFrame.new(0, -h / 2, 0)).Position

	Kit.starFlash(basePos + Vector3.new(0, 2, 0), COLD, 10, 2)
	Common.sound("WallUp", cf.Position)
	Common.sound("CloudCast", cf.Position)

	-- the seam at its foot: a dark strip, a cold thread, a faint violet glow
	local seam = m.add(
		Common.part({
			Size = Vector3.new(w, 0.08, t + 0.6),
			CFrame = cf * CFrame.new(0, -h / 2 + 0.05, 0),
			Color = Void.DEEP,
			Material = Enum.Material.SmoothPlastic,
			Transparency = 0.2,
		}),
		true
	)
	local thread = m.add(
		Common.part({
			Size = Vector3.new(w * 0.98, 0.06, 0.1),
			CFrame = cf * CFrame.new(0, -h / 2 + 0.1, 0),
			Color = COLD,
			Transparency = 0.15,
		}),
		true
	)
	local body = m.add(Common.part({ Size = Vector3.new(w, h * 0.9, t), CFrame = cf, Transparency = 1 }))
	local top = m.add(Common.part({
		Size = Vector3.new(w * 0.9, 0.4, t),
		CFrame = cf * CFrame.new(0, h * 0.45, 0),
		Transparency = 1,
	}))
	local hem = m.add(Common.part({
		Size = Vector3.new(w * 0.95, 0.4, t),
		CFrame = cf * CFrame.new(0, -h * 0.35, 0),
		Transparency = 1,
	}))
	for _, p in ipairs({ seam, thread, body, top, hem }) do
		Common.cleanup(p, life)
	end

	-- the drapes: three overlapping panels, each a dark body + a darker copy behind + a thin cold rim copy
	type Drape = { part: BasePart, size: Vector3, seed: number, x: number, z: number }
	local drapes: { Drape } = {}
	if Mesh.has("VeilDrape") then
		local pw = w / PANELS * 1.18
		for i = 1, PANELS do
			local x = ((i - 0.5) / PANELS - 0.5) * w
			local seed = math.random() * 50
			for _, spec in ipairs({
				{ Void.DEEP, Enum.Material.SmoothPlastic, 0.4, 0.18, 1.04 }, -- behind: the darkest
				{ Void.MID, Enum.Material.SmoothPlastic, 0.5, 0, 1 }, -- the cloth
				{ COLD, Enum.Material.Neon, 0.82, -0.08, 1.01 }, -- the thin cold rim
			}) do
				local s = Vector3.new(pw * spec[5], h * spec[5], 0.5)
				local p = Mesh.clone("VeilDrape", {
					Color = spec[1],
					Material = spec[2],
					Transparency = spec[3],
					Size = s,
					CFrame = cf * CFrame.new(x, 0, spec[4] + (i % 2) * 0.12),
				})
				if p then
					m.add(p)
					Common.cleanup(p, life)
					table.insert(drapes, { part = p, size = s, seed = seed, x = x, z = spec[4] })
				end
			end
		end
	else -- no mesh: a see-through dark slab with a cold edge stands in
		local p = m.add(Common.part({
			Size = Vector3.new(w, h, 0.4),
			CFrame = cf,
			Color = Void.MID,
			Material = Enum.Material.SmoothPlastic,
			Transparency = 0.45,
		}))
		Common.cleanup(p, life)
		table.insert(drapes, { part = p, size = p.Size, seed = 0, x = 0, z = 0 })
	end

	-- smoke pouring off the top edge and drifting, wisps torn off the hem, cold specks hanging in it
	local list: { ParticleEmitter } = {}
	table.insert(
		list,
		Common.emitter(
			top,
			Void.smoke({
				Color = Common.seq(Void.MID, Void.EDGE),
				Shape = Enum.ParticleEmitterShape.Box,
				EmissionDirection = Enum.NormalId.Top,
				Size = Common.nseq({ { 0, 1.5 }, { 1, 4 } }),
				Transparency = Common.nseq({ { 0, 1 }, { 0.2, 0.5 }, { 1, 1 } }),
				Speed = NumberRange.new(1.5, 3),
				SpreadAngle = Vector2.new(25, 25),
				Acceleration = Vector3.new(0, 1.5, 0),
				Lifetime = NumberRange.new(1, 1.5),
				Rate = w * 1.6 * math.max(lod, 0.4),
				ZOffset = -1,
			})
		)
	)
	table.insert(
		list,
		Common.emitter(
			hem,
			Void.smoke({
				Color = Common.seq(Void.DEEP, Void.MID),
				Shape = Enum.ParticleEmitterShape.Box,
				Size = Common.nseq({ { 0, 1 }, { 1, 2.6 } }),
				Transparency = Common.nseq({ { 0, 0.6 }, { 1, 1 } }),
				Speed = NumberRange.new(0.5, 1.5),
				SpreadAngle = Vector2.new(180, 180),
				Lifetime = NumberRange.new(0.7, 1),
				Rate = w * 0.9 * math.max(lod, 0.4),
			})
		)
	)
	if lod > 0.3 then
		table.insert(
			list,
			Common.emitter(
				body,
				Void.specks({
					Shape = Enum.ParticleEmitterShape.Box,
					Rate = w * 1.2,
					Speed = NumberRange.new(0.3, 1),
					Lifetime = NumberRange.new(0.6, 1),
				})
			)
		)
	end
	local light = if budget:take("lights", 1) > 0 then Common.light(seam, el.Light, w * 0.9, 0.9) else nil

	-- ripple, stains behind it while it moves, bodies touching it flash
	local nextMark, nextTouch = 0, 0
	local t0 = os.clock()
	local conn
	conn = RunService.RenderStepped:Connect(function(dt)
		local age = os.clock() - t0
		for _, d in ipairs(drapes) do
			if d.part.Parent and not m.crashing then
				local n1 = math.noise(age * 1.3, d.seed)
				local n2 = math.noise(age * 1.9, d.seed + 7)
				-- the folds breathe (depth) and the cloth sways a little sideways
				d.part.Size =
					Vector3.new(d.size.X * (1 + n2 * 0.04), d.size.Y * (1 + n1 * 0.03), d.size.Z * (1 + n1 * 0.6))
			end
		end
		if light then
			light.Brightness = 0.8 + math.sin(age * 3) * 0.15
		end
		nextMark -= dt
		if m.moving() and nextMark <= 0 then
			nextMark = 0.18
			local at = m.cf() * CFrame.new((math.random() - 0.5) * w * 0.8, -h / 2, t / 2 + 0.8)
			Void.stain(at.Position + Vector3.yAxis, Vector3.yAxis, 2.5 + math.random() * 1.5, 2.2)
		end
		nextTouch -= dt
		if nextTouch <= 0 and not m.crashing then
			nextTouch = 1 -- once a second, as the server re-blinds (0.25 kept bodies lit the whole time)
			Void.overlayAround(m.cf().Position, w / 2 + (spell.TouchRange or 2), data.caster)
		end
		if age > duration + 3 and not m.crashing then
			conn:Disconnect()
		end
	end)

	local state = { mover = m }
	function state.crash(d)
		if state.crashed then
			return
		end
		state.crashed = true
		m.crash(d, function()
			conn:Disconnect()
			for _, e in ipairs(list) do
				e.Enabled = false
			end
			for _, dr in ipairs(drapes) do -- the cloth tears apart: thins away
				m.drop(dr.part)
				Kit.fade(dr.part, 0.25, { thin = "Y" })
			end
			Kit.fade({ seam, thread }, 0.4, { thin = "Z" })
			if light then
				Common.tween(light, 0.3, { Brightness = 0 })
			end
			local zone, zw, zl = WallMove.zone(d)
			local cb = Kit.budget.new(zone.Position, mine)
			local _, att = Common.anchor(zone * CFrame.new(0, 0.6, 0), 4)
			local holder = att.Parent :: BasePart
			holder.Size = Vector3.new(zw, 0.6, zl)
			local fwd = zone.LookVector

			Kit.starFlash(zone.Position + Vector3.new(0, 1.5, 0), COLD, 12, 3)
			Kit.floorLight(zone.Position, el.Light, zl * 1.8, 1.6, 0.8, { budget = cb })
			Void.overlayAround(zone.Position, math.max(zw, zl) * 0.6, data.caster)
			-- a sheet of darkness rolls over the whole strip
			local n = cb:take("particles", math.floor(math.min(zw * zl * 0.25, 50)))
			if n > 0 then
				Common.burst(
					holder,
					n,
					Void.smoke({
						Shape = Enum.ParticleEmitterShape.Box,
						Color = Common.seq(Void.DEEP, Void.MID, Void.EDGE),
						Size = Common.nseq({ { 0, h * 0.3 }, { 1, h * 0.55 } }),
						Transparency = Common.nseq({ { 0, 0.2 }, { 0.6, 0.45 }, { 1, 1 } }),
						Speed = NumberRange.new(3, 7),
						EmissionDirection = Enum.NormalId.Top,
						SpreadAngle = Vector2.new(60, 60),
						Acceleration = fwd * 5 + Vector3.yAxis,
						Drag = 1.5,
						Lifetime = NumberRange.new(0.9, 1.3),
					})
				)
			end
			-- thin shadow blades flung forward along the ground
			local nb = if cb.lod >= 1 then 7 elseif cb.lod >= 0.5 then 4 else 2
			for i = 1, nb do
				local x = ((i - 0.5) / nb - 0.5) * zw
				local p = (zone * CFrame.new(x, 0.6, zl * 0.2)).Position
				Kit.slash(CFrame.lookAt(p, p + fwd) * CFrame.Angles(0, 0, math.rad(90 + (math.random() - 0.5) * 30)), {
					color = Void.LILAC,
					core = COLD,
					dark = Void.DEEP,
					size = h * 0.45,
					time = 0.3,
					sweep = 0.5,
					drift = fwd * 26,
				})
			end
			task.delay(0.035, function()
				Kit.sparks(zone.Position + Vector3.new(0, 1, 0), 30, {
					color = COLD,
					core = Color3.new(1, 1, 1),
					dir = (fwd + Vector3.yAxis).Unit,
					spread = 70,
					speed = { 40, 80 },
					life = { 0.18, 0.35 },
					gravity = 40,
					budget = cb,
				})
			end)
			task.delay(0.07, function()
				Void.shards(zone.Position, Vector3.yAxis, if cb.lod >= 1 then 5 elseif cb.lod >= 0.5 then 3 else 1, {
					scale = 0.35,
					speed = { 14, 26 },
				})
			end)
			for i = -1, 1 do
				Void.stain((zone * CFrame.new(i * zw * 0.3, 0, 0)).Position + Vector3.yAxis, Vector3.yAxis, zl * 0.9, 3)
			end
			Common.shake(0.35, 0.28, holder.Position, 45)
			Common.sound("WallBreak", holder.Position)
		end)
	end
	return state
end

function ShadowVeil.crash(data, state)
	if state and state.crash then
		state.crash(data)
	end
end

return ShadowVeil
