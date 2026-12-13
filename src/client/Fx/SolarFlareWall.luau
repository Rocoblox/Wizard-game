-- Solar Flare Wall look (Epic wave 2, Wall + Fire + Light: "wall that stops spells and players, made of Solar Flare";
-- Burn, Blind). Server: Forms/Wall.luau (WallUp, then WallCrash with Crash.Burst: the instant it stops (W-046) it
-- does not topple, it FLARES OUT, hitting everyone within Crash.Burst studs). Brief:
-- Docs/VfxReference/EPIC_WAVES_BRIEF.md. Solar Flare's palette and pieces (Fx/SolarKit.luau), its own shape: not a
-- panel of light (nothing big and bright next to the caster) but a curtain of gold sun-fire roaring up off a glowing
-- seam, with solar prominences arching along its top like the rim of the sun.
--
-- In plain words, phase by phase:
--   charge   (pose "SolarFlareWall": a wide stance, both palms pressed down at the ground, then flung up) a small sun
--            on each palm; on the ground where the wall will rise a gold seam spreads from the middle to both ends,
--            embers lifting off it.
--   rise     a short capped star at the base; on frame one the wall stands: a gold seam on the ground, sheets of
--            gold flame roaring up the whole height (particles, see-through), only a very faint uneven haze between
--            them (no panel, no outline), soft prominences (arcs of fire particles and a fading trail, low opacity)
--            thrown up off the top edge and falling back, embers and dark smoke rising off it, a warm light.
--   advance  it walks forward (WallMove), leaving scorch marks on the ground behind it; anyone it runs into burns.
--   crash    (the new behaviour, Crash.Burst) the instant it stops, the fire is sucked toward the middle and the
--            prominences stop (Crash.Fall s), then it FLARES: a big flare at its centre out to Crash.Burst (short world
--            dim, capped star, sun rays, a ring of fire racing out, prominences arching up) and two small flares at
--            its ends.
--   hit      a struck body: gold fire licks up it for a moment; it flashes sun orange (once a second).
--
-- Interface: SolarFlareWall.charge(data, windUp) (Fx/Charge.luau OWN), up(data) / crash(data, state) (Fx/Wall.luau
-- Own), SolarFlareWall.hit(point, el, data) (BodyHit via Fx/init.luau).

local RunService = game:GetService("RunService")

local Common = require(script.Parent.Common)
local Ground = require(script.Parent.Ground)
local Kit = require(script.Parent.Kit)
local WallMove = require(script.Parent.WallMove)
local FR = require(script.Parent.FireReactions)
local SK = require(script.Parent.SolarKit)

local SolarFlareWall = {}

-- ===== charge: the seam spreading where the wall will rise =====

function SolarFlareWall.charge(data, windUp: number)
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
	local done = false

	local seam = Common.part({
		Size = Vector3.new(0.3, 0.1, 0.3),
		CFrame = cf * CFrame.new(0, 0.06, 0),
		Color = el.Secondary,
	})
	Common.tween(seam, windUp, { Size = Vector3.new(w, 0.1, 0.35) }, Enum.EasingStyle.Linear)
	Common.cleanup(seam, windUp + 0.4)
	local _, emAtt = Common.anchor(cf * CFrame.new(0, 0.3, 0), windUp + 1.5)
	local emb = Common.emitter(
		emAtt,
		FR.embers(el, {
			Rate = 20,
			EmissionDirection = Enum.NormalId.Top,
			SpreadAngle = Vector2.new(20, 20),
			Speed = NumberRange.new(2, 5),
			Lifetime = NumberRange.new(0.5, 0.9),
		})
	)
	local light = Kit.floorLight(pos, el.Light, w * 0.9, 1.6, 0.4, { grow = windUp })
	local right = SK.charge(data, windUp, { r1 = 0.35, loops = 1, light = false })
	local left = SK.charge(data, windUp, {
		point = function()
			return FR.leftPalm(char, 0.3)
		end,
		r1 = 0.35,
		loops = 1,
		light = false,
		sound = "WallUp",
	})
	local t0 = os.clock()
	Kit.every(function()
		if done then
			return false
		end
		local k = math.clamp((os.clock() - t0) / math.max(windUp, 0.05), 0, 1)
		emAtt.WorldPosition = (cf * CFrame.new((math.random() * 2 - 1) * w * 0.5 * math.max(k, 0.1), 0.3, 0)).Position
		return true
	end)
	return {
		stop = function(cancelled: boolean)
			if done then
				return
			end
			done = true
			emb.Enabled = false
			if right then
				right.stop(cancelled)
			end
			if left then
				left.stop(cancelled)
			end
			if cancelled then
				Kit.popLight(light, true)
				Kit.fade(seam, 0.25, { thin = "X" })
			end
		end,
	}
end

-- ===== the wall =====

function SolarFlareWall.up(data)
	local el, spell = Common.element(data.spell)
	local cf: CFrame = data.cframe
	local size: Vector3 = data.size
	local duration: number = data.duration
	local w, h = size.X, size.Y
	local m = WallMove.new(data)
	local life = duration + 6
	local mine = Kit.isMine(data.caster)
	local budget = Kit.budget.new(cf.Position, mine)
	local lod = budget.lod
	local basePos = (cf * CFrame.new(0, -h / 2, 0)).Position
	local parts: { BasePart } = {}
	local emitters: { ParticleEmitter } = {}
	local function keep(p: BasePart?, onGround: boolean?): BasePart?
		if p then
			m.add(p, onGround)
			Common.cleanup(p, life)
			table.insert(parts, p)
		end
		return p
	end

	-- frame one: a short capped star at the base
	SK.flash(basePos + Vector3.new(0, 1.5, 0), el, 5, 2)
	Common.sound("WallUp", basePos)
	Common.sound("FlameCast", basePos)
	Common.shake(0.25, 0.2, basePos, 35)

	-- an invisible frame in the wall's plane (holds the light)
	local sheet =
		keep(Common.part({ Size = Vector3.new(w * 0.98, h * 0.95, 0.15), CFrame = cf, Transparency = 1 })) :: BasePart
	-- a very faint, uneven gold haze between the flames: soft blobs kept off the edges (never a panel)
	local hazeBox = keep(Common.part({
		Size = Vector3.new(w * 0.7, h * 0.55, 0.3),
		CFrame = cf * CFrame.new(0, -h * 0.08, 0),
		Transparency = 1,
	})) :: BasePart
	table.insert(
		emitters,
		Common.emitter(hazeBox, {
			Shape = Enum.ParticleEmitterShape.Box,
			Texture = Common.Tex.Glow,
			LockedToPart = true,
			Rate = math.clamp(w * h * 0.02, 3, 7),
			Color = Common.seq(el.Secondary, el.Primary),
			LightEmission = 1,
			EmissionDirection = Enum.NormalId.Top,
			Speed = NumberRange.new(0.5, 2),
			Size = Common.nseq({ { 0, 2.5 }, { 0.5, 4.5 }, { 1, 3.5 } }),
			Transparency = Common.nseq({ { 0, 1 }, { 0.35, 0.88 }, { 0.65, 0.9 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.8, 1.2),
			Rotation = NumberRange.new(0, 360),
			ZOffset = -1,
		})
	)
	-- the glowing seam on the ground (a thin accent)
	keep(Common.part({
		Size = Vector3.new(w, 0.18, 0.35),
		CFrame = cf * CFrame.new(0, -h / 2 + 0.09, 0),
		Color = el.Secondary,
	}))
	-- sheets of gold flame roaring up the whole height, from emitters along the base
	local flames = math.clamp(math.floor(w / 2.6), 4, 7)
	for i = 1, flames do
		local x = ((i - 0.5) / flames - 0.5) * w
		local holder = keep(Common.part({
			Size = Vector3.new(w / flames, 0.2, 0.6),
			CFrame = cf * CFrame.new(x, -h / 2 + 0.3, 0),
			Transparency = 1,
		})) :: BasePart
		local att = Instance.new("Attachment")
		att.Parent = holder
		table.insert(
			emitters,
			Common.emitter(
				att,
				FR.flame({
					Color = Common.seq(el.Core, el.Secondary, el.Primary),
					Rate = 24 * math.max(lod, 0.5),
					EmissionDirection = Enum.NormalId.Top,
					SpreadAngle = Vector2.new(6, 6),
					Shape = Enum.ParticleEmitterShape.Box,
					Speed = NumberRange.new(h * 0.9, h * 1.25),
					Drag = 1.2,
					Size = Common.nseq({ { 0, 2.4 }, { 0.5, 3.2 }, { 1, 1.2 } }),
					Transparency = Common.nseq({ { 0, 0.2 }, { 0.6, 0.4 }, { 1, 1 } }),
					Lifetime = NumberRange.new(0.6, 0.85),
					LightEmission = 0.5,
				})
			)
		)
	end
	-- embers and dark smoke rising off the top
	local top = keep(
		Common.part({ Size = Vector3.new(w, 0.2, 0.3), CFrame = cf * CFrame.new(0, h / 2, 0), Transparency = 1 })
	) :: BasePart
	local topAtt = Instance.new("Attachment")
	topAtt.Parent = top
	table.insert(
		emitters,
		Common.emitter(
			topAtt,
			FR.embers(el, {
				Rate = 26 * lod,
				Shape = Enum.ParticleEmitterShape.Box,
				EmissionDirection = Enum.NormalId.Top,
				SpreadAngle = Vector2.new(35, 35),
				Speed = NumberRange.new(4, 9),
				Lifetime = NumberRange.new(0.6, 1.1),
			})
		)
	)
	if lod > 0.3 then
		table.insert(
			emitters,
			Common.emitter(
				topAtt,
				FR.smoke(el.Dark, {
					Rate = 9,
					Shape = Enum.ParticleEmitterShape.Box,
					EmissionDirection = Enum.NormalId.Top,
					Speed = NumberRange.new(2, 4),
					Acceleration = Vector3.new(0, 3, 0),
					Size = Common.nseq({ { 0, 1.5 }, { 1, 4 } }),
					Transparency = Common.nseq({ { 0, 1 }, { 0.2, 0.62 }, { 1, 1 } }),
					Lifetime = NumberRange.new(0.9, 1.3),
				})
			)
		)
	end
	budget:take("emitters", #emitters)
	local light = if lod > 0.3 then Common.light(sheet, el.Light, math.max(w, h) * 0.9, 1.3) else nil

	-- solar prominences: every so often a soft arc of fire is thrown up off the top edge and falls back (particles and
	-- a fading trail at low opacity: review 2026-12-10, the old neon loop meshes read as cartoon "^^^" arches)
	local promEvery = if lod >= 0.5 then 0.3 else 0.6
	local nextProm = 0.1

	local squeeze = 1 -- 1 = full; the crash pulls it to 0
	local t0 = os.clock()
	local nextScorch = 0
	local conn
	conn = RunService.RenderStepped:Connect(function(dt)
		local age = os.clock() - t0
		if age > duration + 4 then
			conn:Disconnect()
			return
		end
		local v = m.vis()
		nextProm -= dt
		if nextProm <= 0 and squeeze > 0.9 then
			nextProm = promEvery * (0.7 + math.random() * 0.6)
			local x = (math.random() - 0.5) * w * 0.75
			local span = 1.2 + math.random() * 1.4
			local a = (v * CFrame.new(x - span, h / 2 - 0.4, 0)).Position
			local b = (v * CFrame.new(x + span, h / 2 - 0.4, 0)).Position
			SK.prominence(a, b, span * (0.9 + math.random() * 0.6), el, { time = 0.5, width = 0.8, lod = lod })
		end
		if light then
			light.Brightness = 1 + math.random() * 0.5
		end
		nextScorch -= dt
		if nextScorch <= 0 and m.moving() and not m.crashing then -- scorches left behind as it walks
			nextScorch = 0.18
			local at = m.cf() * CFrame.new((math.random() - 0.5) * w * 0.8, -h / 2, 0.8)
			Kit.groundMark("magma", at.Position + Vector3.yAxis, Vector3.yAxis, 2 + math.random(), {
				el = el,
				coolTime = 1.6,
			})
		end
	end)

	local state = { mover = m }
	function state.crash(d)
		if state.crashed then
			return
		end
		state.crashed = true
		local fall = math.max(d.fall or 0.25, 0.1)
		local burst: number = d.burst or (spell.Crash and spell.Crash.Burst) or math.max(w, h)
		local final: CFrame = d.cframe or m.cf()
		m.stop()
		-- the fire is sucked toward the middle (no more prominences)
		for _, e in ipairs(emitters) do
			e.Enabled = false
		end
		local c0 = os.clock()
		Kit.every(function()
			local k = math.clamp((os.clock() - c0) / fall, 0, 1)
			squeeze = 1 - 0.85 * k * k
			return k < 1
		end)
		local mid = final.Position
		local jobs = {}
		for i = 1, (if lod >= 0.5 then 8 else 4) do
			local side = if i % 2 == 0 then -1 else 1
			local p = (final * CFrame.new(side * w * 0.5 * math.random(), (math.random() - 0.5) * h, 0)).Position
			jobs[i] = { at = CFrame.lookAt(p, mid), n = 2 }
		end
		Kit.emitMany(
			FR.flame({
				Color = Common.seq(el.Secondary, el.Primary),
				EmissionDirection = Enum.NormalId.Front,
				SpreadAngle = Vector2.new(5, 5),
				Speed = NumberRange.new(w / fall * 0.45, w / fall * 0.55),
				Size = Common.nseq({ { 0, 2 }, { 1, 0.6 } }),
				Transparency = Common.nseq({ { 0, 0.2 }, { 1, 1 } }),
				Lifetime = NumberRange.new(fall * 0.95),
				LightEmission = 0.5,
				Rate = 0,
			}),
			jobs,
			{ lanes = 2, budget = budget }
		)
		Common.sound("CastCharge", mid)
		task.delay(fall, function()
			conn:Disconnect()
			for _, p in ipairs(parts) do
				p:Destroy()
			end
			if light then
				light:Destroy()
			end
			-- the flare: one big at the centre, two small at the ends
			local g = Ground.find(mid, Vector3.yAxis, h)
			local gp = if g then g.position else (final * CFrame.new(0, -h / 2, 0)).Position
			local gn = if g then g.normal else Vector3.yAxis
			local b = SK.flare(gp + gn * 1.5, gn, el, {
				radius = burst,
				size = 1.4,
				mine = mine,
				dim = true,
				shake = 0.5,
			})
			for _, sx in ipairs({ -1, 1 }) do
				task.delay(0.06, function()
					local p = (final * CFrame.new(sx * w * 0.38, -h / 2 + 1.2, 0)).Position
					SK.flare(p, gn, el, {
						radius = burst * 0.35,
						size = 0.7,
						budget = b,
						sound = false,
						shake = 0.1,
						scorch = false,
						light = false,
						loops = 2,
					})
				end)
			end
			Common.sound("WallBreak", gp)
		end)
	end
	return state
end

-- ===== the crash (server "WallCrash") =====

function SolarFlareWall.crash(data, state)
	if state and state.crash then
		state.crash(data)
		return
	end
	-- no wall drawn here (joined late): just the flare
	local el = Common.element(data.spell)
	local cf: CFrame = data.cframe
	local size: Vector3 = data.size
	local p = (cf * CFrame.new(0, -size.Y / 2 + 1.5, 0)).Position
	task.delay(data.fall or 0.25, function()
		SK.flare(p, Vector3.yAxis, el, { radius = data.burst or 11, size = 1.4, mine = Kit.isMine(data.caster) })
	end)
end

-- ===== a struck body =====

function SolarFlareWall.hit(point: Vector3, el, data)
	SK.body(data and data.victim, point, el)
end

return SolarFlareWall
