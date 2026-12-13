-- Fire Wall look (Fire + Wall, Source "Ground"; VFX overhaul Phase C, look rules in
-- Docs/VfxReference/VFX_OVERHAUL_PLAN.md section 1). No panel at all: a curtain of real fire erupts out of the
-- ground, rears up like a wave (WallMove), advances (W-039) and finally crashes forward (W-040).
--
-- In plain words, phase by phase:
--   charge   the line where the wall will rise is marked on the ground: a white-hot fuse runs from the middle out
--            to both ends, the ground along it cracks and glows, sparks spit off the fuse, smoke starts to seep.
--   rise     a star flash at the middle and a floor light; the curtain is full height on frame one: a white-hot
--            base line, a row of tall thin flame blades (Blender "FlameBlade", flickering, white core + orange
--            rim) standing along it with real flames (FireBurstHD) rolling up through them, a crest of smaller
--            blades licking off the top, dark soot rising above (drawn behind) and embers drifting up.
--   advance  it slides forward leaving burning scorch marks; anyone it touches flashes fire orange.
--   crash    it rears and falls forward; where it lands a hard star and a carpet of fire bursts over the strip,
--            flame blades thrown forward and thinning, streak sparks, molten chunks, magma burns with glowing
--            cracks, a black smoke wall rising, a short floor light; everyone in the strip flashes orange; then
--            it dies into embers and smoke.

local RunService = game:GetService("RunService")

local Common = require(script.Parent.Common)
local Flame = require(script.Parent.Flame)
local Ground = require(script.Parent.Ground)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local WallMove = require(script.Parent.WallMove)

local FireWall = {}

-- ===== charge: the fuse on the ground where the wall will rise =====

function FireWall.charge(data, windUp: number)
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
	local normal = if g then g.normal else Vector3.yAxis
	local cf = CFrame.lookAt(pos, pos + look)
	local w = spell.Width
	local lod = Kit.budget.lod(pos, Kit.isMine(char))
	local done = false

	-- the fuse: a thin white-hot line growing from the middle out to both ends over the charge
	local fuse = Common.part({
		Size = Vector3.new(0.2, 0.12, 0.25),
		CFrame = cf * CFrame.new(0, 0.06, 0),
		Color = el.Core,
	})
	Common.tween(fuse, windUp, { Size = Vector3.new(w, 0.12, 0.25) }, Enum.EasingStyle.Linear)
	Common.tween(fuse, windUp, { Color = el.Secondary }, Enum.EasingStyle.Linear)
	Common.cleanup(fuse, windUp + 0.4)
	-- the ground along it cracks and glows, cooling as the fire takes over
	for _, x in ipairs({ -w * 0.3, 0, w * 0.3 }) do
		local p = (cf * CFrame.new(x, 0, 0)).Position
		Ground.crack(p, normal, 4.5, { glow = el.Primary, glowCore = el.Core, glowTime = windUp + 0.8, life = 2.5 })
	end
	-- sparks spitting off the two running ends of the fuse, smoke seeping out of the line
	local ends = {}
	for _, side in ipairs({ -1, 1 }) do
		local h, att = Common.anchor(cf * CFrame.new(0, 0.3, 0), windUp + 1)
		local e = Common.emitter(
			att,
			Flame.streaks(el, {
				Rate = 70 * lod,
				SpreadAngle = Vector2.new(70, 70),
				EmissionDirection = Enum.NormalId.Top,
				Speed = NumberRange.new(6, 14),
				Acceleration = Vector3.new(0, -25, 0),
				Lifetime = NumberRange.new(0.2, 0.4),
			})
		)
		Common.tween(h, windUp, { CFrame = cf * CFrame.new(side * w / 2, 0.3, 0) }, Enum.EasingStyle.Linear)
		table.insert(ends, e)
	end
	local seep = Common.emitter(
		fuse,
		Flame.smoke(el.Dark, {
			Shape = Enum.ParticleEmitterShape.Box,
			Rate = if lod > 0.3 then 10 else 0,
			EmissionDirection = Enum.NormalId.Top,
			SpreadAngle = Vector2.new(15, 15),
			Speed = NumberRange.new(1, 3),
			Acceleration = Vector3.new(0, 3, 0),
			Size = Common.nseq({ { 0, 1 }, { 1, 3 } }),
			Transparency = Common.nseq({ { 0, 1 }, { 0.3, 0.6 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.6, 0.9),
		})
	)
	Kit.starFlash(pos + normal * 0.4, el.Secondary, 1.8, 2, { pop = false, streak = false })
	Common.sound("FlameCast", pos)

	local handle = {}
	function handle.stop(cancelled: boolean)
		if done then
			return
		end
		done = true
		for _, e in ipairs(ends) do
			e.Enabled = false
		end
		seep.Enabled = false
		if cancelled then -- the fuse gutters out
			Common.tween(fuse, 0.3, { Color = el.Dark, Transparency = 1 })
			Common.burst(
				fuse,
				4,
				Flame.smoke(el.Dark, {
					Shape = Enum.ParticleEmitterShape.Box,
					Speed = NumberRange.new(1, 3),
					Acceleration = Vector3.new(0, 3, 0),
					Size = Common.nseq({ { 0, 1.2 }, { 1, 3.5 } }),
					Transparency = Common.nseq({ { 0, 0.4 }, { 1, 1 } }),
					Lifetime = NumberRange.new(0.6, 0.8),
				})
			)
			Common.sound("CastFizzle", pos)
		else
			fuse.Transparency = 1 -- the wall's own base line takes over on the same frame
		end
	end
	return handle
end

-- ===== the wall =====

function FireWall.up(data)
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

	-- frame one: a star at the middle (the wall's own firelight below lights the floor)
	Kit.starFlash(basePos + Vector3.new(0, 1.5, 0), el.Primary, 9, 2)

	-- the white-hot base line on the ground
	local base = m.add(
		Common.part({
			Size = Vector3.new(w, 0.3, t + 0.4),
			CFrame = cf * CFrame.new(0, -h / 2 + 0.15, 0),
			Color = el.Core,
			Transparency = 0.1,
		}),
		true
	)
	Common.tween(base, 0.6, { Color = el.Secondary })
	local body = m.add(Common.part({
		Size = Vector3.new(w, h * 0.85, t),
		CFrame = cf * CFrame.new(0, -h * 0.05, 0),
		Transparency = 1,
	}))
	local top = m.add(Common.part({
		Size = Vector3.new(w * 0.9, 0.4, t),
		CFrame = cf * CFrame.new(0, h * 0.4, 0),
		Transparency = 1,
	}))
	Common.cleanup(base, life)
	Common.cleanup(body, life)
	Common.cleanup(top, life)

	-- the curtain of flame blades: tall ones along the base, smaller ones licking off the crest. Full size on
	-- frame one; each flickers (height / width noise) and is registered with the mover so it leans and falls.
	local blades: { { part: BasePart, w: number, h: number, seed: number, hot: boolean } } = {}
	local count = if lod >= 1 then 9 elseif lod >= 0.5 then 6 else 3
	if Mesh.has("FlameBlade") then
		for i = 1, count do
			local x = ((i - 0.5) / count - 0.5) * w * 0.95
			for _, hot in ipairs({ false, true }) do
				local bh = h * (if hot then 0.55 else 0.85) * (0.85 + math.random() * 0.3)
				local bw = if hot then 0.9 else 1.8
				local blade = Mesh.clone("FlameBlade", {
					Material = Enum.Material.Neon,
					Color = if hot then el.Core else el.Secondary,
					Transparency = if hot then 0.35 else 0.45,
					Size = Vector3.new(bw, bh, 0.05),
					CFrame = cf * CFrame.new(x + (math.random() - 0.5) * 0.6, -h / 2 + bh / 2, if hot then -0.1 else 0),
				})
				if blade then
					m.add(blade)
					Common.cleanup(blade, life)
					table.insert(blades, { part = blade, w = bw, h = bh, seed = math.random() * 50, hot = hot })
				end
			end
		end
	end

	-- the fire itself: tongues up from the line, the body rolling up through the height, a crest licking off the
	-- top, soot above (behind), embers
	local rate = math.max(lod, 0.5)
	local list = {}
	table.insert(
		list,
		Common.emitter(
			base,
			Flame.fire({
				Shape = Enum.ParticleEmitterShape.Box,
				Color = Flame.HOT,
				Size = Common.nseq({ { 0, h * 0.25 }, { 0.5, h * 0.42 }, { 1, h * 0.3 } }),
				Transparency = Common.nseq({ { 0, 0.05 }, { 0.7, 0.25 }, { 1, 1 } }),
				Speed = NumberRange.new(h * 0.6, h * 0.95),
				EmissionDirection = Enum.NormalId.Top,
				SpreadAngle = Vector2.new(6, 6),
				Acceleration = Vector3.new(0, 6, 0),
				Lifetime = NumberRange.new(0.5, 0.65),
				Rate = w * 2 * rate,
				LightEmission = 0.5,
			})
		)
	)
	table.insert(
		list,
		Common.emitter(
			body,
			Flame.fire({
				Shape = Enum.ParticleEmitterShape.Box,
				Color = Flame.OWN,
				Size = Common.nseq({ { 0, h * 0.24 }, { 0.5, h * 0.4 }, { 1, h * 0.44 } }),
				Transparency = Common.nseq({ { 0, 0.15 }, { 0.7, 0.35 }, { 1, 1 } }),
				Speed = NumberRange.new(3, 6),
				EmissionDirection = Enum.NormalId.Top,
				SpreadAngle = Vector2.new(12, 12),
				Acceleration = Vector3.new(0, 6, 0),
				Lifetime = NumberRange.new(0.6, 0.8),
				Rate = w * 1.6 * rate,
			})
		)
	)
	table.insert(
		list,
		Common.emitter(
			top,
			Flame.fire({
				Shape = Enum.ParticleEmitterShape.Box,
				Size = Common.nseq({ { 0, 1.4 }, { 0.5, 2.2 }, { 1, 0.6 } }),
				Transparency = Common.nseq({ { 0, 0.15 }, { 0.6, 0.4 }, { 1, 1 } }),
				Speed = NumberRange.new(2, 5),
				EmissionDirection = Enum.NormalId.Top,
				SpreadAngle = Vector2.new(20, 20),
				Acceleration = Vector3.new(0, 8, 0),
				Lifetime = NumberRange.new(0.35, 0.5),
				Rate = w * 1.2 * rate,
			})
		)
	)
	if lod > 0.3 then
		table.insert(
			list,
			Common.emitter(
				top,
				Flame.smoke(el.Dark, {
					Shape = Enum.ParticleEmitterShape.Box,
					Color = Common.seq(el.Dark, Flame.SMOKE_GREY),
					Size = Common.nseq({ { 0, h * 0.3 }, { 1, h * 0.75 } }),
					Transparency = Common.nseq({ { 0, 1 }, { 0.3, 0.45 }, { 1, 1 } }),
					Speed = NumberRange.new(h * 0.4, h * 0.7),
					EmissionDirection = Enum.NormalId.Top,
					Acceleration = Vector3.new(0, 3, 0),
					Lifetime = NumberRange.new(1.1, 1.5),
					Rate = w * 0.4,
					ZOffset = -2,
				})
			)
		)
	end
	table.insert(
		list,
		Common.emitter(
			body,
			Flame.embers(el, {
				Shape = Enum.ParticleEmitterShape.Box,
				Speed = NumberRange.new(4, 9),
				EmissionDirection = Enum.NormalId.Top,
				SpreadAngle = Vector2.new(35, 35),
				Acceleration = Vector3.new(0, 4, 0),
				Drag = 1,
				Lifetime = NumberRange.new(1, 1.6),
				Rate = w * 1.2 * lod,
			})
		)
	)
	local light = if budget:take("lights", 1) > 0 then Common.light(body, el.Light, w * 1.1, 1.8) else nil
	Common.sound("FlameCast", cf.Position)

	-- flicker, burning scorch marks behind it while it moves, bodies touching it flash orange
	local nextMark, nextTouch = 0, 0
	local t0 = os.clock()
	local conn
	conn = RunService.RenderStepped:Connect(function(dt)
		local age = os.clock() - t0
		if light then
			light.Brightness = 1.6 + math.sin(age * 23) * 0.3 + math.sin(age * 37) * 0.2
		end
		for _, b in ipairs(blades) do
			if b.part.Parent then
				local n1 = math.noise(age * 5, b.seed)
				local n2 = math.noise(age * 7, b.seed + 9)
				b.part.Size = Vector3.new(b.w * (1 + n2 * 0.35), b.h * (1 + n1 * 0.15), 0.05)
			end
		end
		nextMark -= dt
		if m.moving() and nextMark <= 0 then
			nextMark = 0.14
			local at = m.cf() * CFrame.new(0, -h / 2, t / 2 + 0.5) -- just behind it
			for _, x in ipairs({ -w * 0.3, 0, w * 0.3 }) do
				local p = (at * CFrame.new(x + (math.random() - 0.5) * 2, 0, 0)).Position
				local gl = Ground.find(p + Vector3.new(0, 1, 0), Vector3.yAxis, 4)
				if gl then
					Ground.scorch(gl.position, gl.normal, 2.5 + math.random(), 4, 0.25)
				end
			end
		end
		nextTouch -= dt
		if nextTouch <= 0 and not m.crashing then
			nextTouch = 0.2
			local c = m.cf()
			Flame.overlayAround(c.Position, w / 2 + (spell.TouchRange or 2), data.caster, el, 0.8)
		end
		if age > duration + 3 and not m.crashing then
			conn:Disconnect()
		end
	end)

	local state = { mover = m }
	-- the crash: the curtain rears and falls forward, and a carpet of fire bursts over the ground in front
	function state.crash(d)
		if state.crashed then
			return
		end
		state.crashed = true
		list[1].Enabled = false -- the tongues stay on the ground line; the body of the fire falls
		m.crash(d, function()
			conn:Disconnect()
			for _, e in ipairs(list) do
				e.Enabled = false
			end
			for _, b in ipairs(blades) do -- the blades are flung forward and thin away
				m.drop(b.part)
				Common.tween(b.part, 0.2, { Size = Vector3.new(0.05, b.h * 1.2, 0.05), Transparency = 1 })
				Common.cleanup(b.part, 0.3)
			end
			local zone, zw, zl = WallMove.zone(d)
			local cb = Kit.budget.new(zone.Position, mine)
			local _, att = Common.anchor(zone * CFrame.new(0, 0.6, 0), 4)
			local holder = att.Parent :: BasePart
			holder.Size = Vector3.new(zw, 0.6, zl)
			local fwd = zone.LookVector -- the way it fell (the zone's -Z)

			-- frame 1: a hard star at the middle of the strip, the floor light
			Kit.starFlash(zone.Position + Vector3.new(0, 1.5, 0), el.Primary, 12, 3)
			Kit.floorLight(zone.Position, el.Light, zl * 1.8, 2.4, 0.9, { budget = cb })
			Flame.overlayAround(zone.Position, math.max(zw, zl) * 0.6, data.caster, el, 0)
			-- the flames splash over the whole strip, rolling forward
			Common.burst(
				holder,
				cb:take("particles", math.floor(math.min(zw * zl * 0.3, 60))),
				Flame.fire({
					Shape = Enum.ParticleEmitterShape.Box,
					Color = Flame.OWN,
					Size = Common.nseq({ { 0, h * 0.3 }, { 0.5, h * 0.5 }, { 1, h * 0.35 } }),
					Transparency = Common.nseq({ { 0, 0 }, { 0.7, 0.25 }, { 1, 1 } }),
					Speed = NumberRange.new(4, 10),
					EmissionDirection = Enum.NormalId.Top,
					SpreadAngle = Vector2.new(40, 40),
					Acceleration = Vector3.new(0, 8, 0) + fwd * 6,
					Lifetime = NumberRange.new(0.55, 0.8),
					LightEmission = 0.5,
				})
			)
			-- flame blades thrown forward along the ground, thinning away
			local nb = if cb.lod >= 1 then 8 elseif cb.lod >= 0.5 then 5 else 2
			for i = 1, nb do
				local x = ((i - 0.5) / nb - 0.5) * zw
				local p = (zone * CFrame.new(x, 0.2, zl * 0.3)).Position
				local d2 = (fwd + Vector3.yAxis * 0.5).Unit
				Flame.blade(p, d2, el, {
					len = h * 0.5,
					width = 1.8,
					vel = fwd * 30,
					drag = 4,
					time = 0.3,
					alpha = 0.2,
				})
			end
			task.delay(0.035, function()
				Kit.sparks(zone.Position + Vector3.new(0, 1, 0), 36, {
					el = el,
					dir = (fwd + Vector3.yAxis).Unit,
					spread = 70,
					speed = { 40, 85 },
					life = { 0.2, 0.4 },
					gravity = 50,
					budget = cb,
				})
			end)
			task.delay(0.06, function()
				if Mesh.has("EmberChunk") then
					for _ = 1, (if cb.lod >= 1 then 7 elseif cb.lod >= 0.5 then 4 else 2) do
						local p = (zone * CFrame.new((math.random() - 0.5) * zw, 0.5, (math.random() - 0.5) * zl)).Position
						local out = (
							Vector3.yAxis
							+ fwd * 0.6
							+ Vector3.new(math.random() - 0.5, 0, math.random() - 0.5)
						)
						Mesh.play("EmberChunk", {
							cf = CFrame.new(p) * Mesh.randomTurn(),
							scale = 0.4 + math.random() * 0.45,
							vel = out.Unit * (20 + math.random() * 18),
							gravity = 90,
							drag = 0.6,
							spin = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 16,
							time = 0.7 + math.random() * 0.4,
							hold = 0.75,
							color = el.Secondary,
							colorTo = el.Primary:Lerp(el.Dark, 0.65),
							alpha = { 0, 1 },
						})
					end
				end
			end)
			-- a fire carpet that keeps burning a moment
			local carpet = nil
			if cb:take("emitters", 1) > 0 then
				carpet = Common.emitter(
					holder,
					Flame.fire({
						Shape = Enum.ParticleEmitterShape.Box,
						Size = Common.nseq({ { 0, 1.2 }, { 0.5, 2.4 }, { 1, 0.8 } }),
						Transparency = Common.nseq({ { 0, 0.15 }, { 0.7, 0.4 }, { 1, 1 } }),
						Speed = NumberRange.new(1, 4),
						EmissionDirection = Enum.NormalId.Top,
						Acceleration = Vector3.new(0, 5, 0),
						Lifetime = NumberRange.new(0.5, 0.7),
						Rate = math.min(zw * zl * 0.4, 50) * cb.lod,
					})
				)
				task.delay(1.1, function()
					carpet.Enabled = false
				end)
			end
			-- +200 ms: the black smoke wall rising, drawn behind; embers
			task.delay(0.2, function()
				Common.burst(
					holder,
					cb:take("particles", math.floor(zw * 0.8)),
					Flame.smoke(el.Dark, {
						Shape = Enum.ParticleEmitterShape.Box,
						Color = Common.seq(el.Dark, Flame.SMOKE_GREY),
						Size = Common.nseq({ { 0, 3 }, { 1, 8 } }),
						Transparency = Common.nseq({ { 0, 0.7 }, { 0.25, 0.35 }, { 1, 1 } }),
						Speed = NumberRange.new(4, 9),
						EmissionDirection = Enum.NormalId.Top,
						Acceleration = Vector3.new(0, 3, 0),
						Lifetime = NumberRange.new(1.4, 1.9),
						ZOffset = -1.5,
					})
				)
				Common.burst(
					holder,
					cb:take("particles", math.floor(zw * 2)),
					Flame.embers(el, {
						Shape = Enum.ParticleEmitterShape.Box,
						Speed = NumberRange.new(5, 14),
						SpreadAngle = Vector2.new(60, 60),
						EmissionDirection = Enum.NormalId.Top,
						Acceleration = Vector3.new(0, 2, 0),
						Drag = 1,
						Lifetime = NumberRange.new(1, 1.8),
					})
				)
			end)
			-- magma burns where it landed, scorched ground round them
			for i = -1, 1 do
				local p = (zone * CFrame.new(i * zw * 0.32, 0, 0)).Position
				Kit.groundMark("magma", p + Vector3.new(0, 1, 0), Vector3.yAxis, math.min(zl, zw / 3) * 1.1, {
					el = el,
					budget = cb,
					coolTime = 2,
				})
			end
			for _ = 1, 4 do
				local p = (zone * CFrame.new((math.random() - 0.5) * zw, 0, (math.random() - 0.5) * zl)).Position
				local gl = Ground.find(p + Vector3.new(0, 1, 0), Vector3.yAxis, 4)
				if gl then
					Ground.scorch(gl.position, gl.normal, 3 + math.random() * 2, 5, 0.2)
				end
			end
			if light then
				Common.tween(light, 0.4, { Brightness = 0 })
			end
			Common.tween(base, 1.2, { Color = el.Dark, Transparency = 1 })
			Common.shake(0.4, 0.3, holder.Position, 45)
			Common.sound("FlameCast", holder.Position)
		end)
	end
	return state
end

function FireWall.crash(data, state)
	if state and state.crash then
		state.crash(data)
	end
end

return FireWall
