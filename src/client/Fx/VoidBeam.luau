-- Void Beam look (Shadow + Beam, Source "BothHands", Phase E 2026-12-10; look rules in
-- Docs/VfxReference/VFX_OVERHAUL_PLAN.md section 1, Shadow's palette in Fx/Void.luau). A beam of nothing: where every
-- other beam is light, this one is a straight line of dark void edged by two thin cold threads, with dark rings
-- racing along it like a tunnel and the darkness tearing a hole where it lands. No fire, ice, wind, stone or water.
--
-- In plain words, phase by phase:
--   charge   (pose "VoidBeam": the hands brought together at the hip, one cupped over the other) a void knot forms
--            between the palms and swells: navy smoke and cold streaks sucked in, a faint violet glow, a cold glint.
--   release  a cold 2-frame star between the hands, a thin cold ring and a dark band ring snapping forward.
--   stream   for BeamTime: a navy-black core line (not lit, see-through at the very end) inside a faint violet glow,
--            two thin cold threads running along its edges, dark band rings with a cold rim racing along it from the
--            hands to the end (a tunnel), navy smoke shed off it and drifting, cold specks streaming toward the
--            hands. Where it hits: a torn ring of void (Blender "VoidRift") turning on the surface, darkness boiling
--            off it, cold streaks; a body in the beam flashes the cold rim colour.
--   end      the beam thins out from the hands (the threads first), a puff of navy smoke at the hands, the rift at the
--            end closes and leaves a dark stain.
-- Each computer measures the beam itself (it stops at the first thing in its way, like Forms/Beam.luau).
-- Drawn from BeamCast (Fx/Beam.luau Own).

local RunService = game:GetService("RunService")

local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Void = require(script.Parent.Void)

local VoidBeam = {}

local COLD = Void.COLD
local RING_SPEED = 55 -- studs/s the dark rings race along the beam
local RING_EVERY = 0.07

-- between the two palms (R15), else the spell's Source point
local function between(char: Model, spellId: string): Vector3?
	local r = char:FindFirstChild("RightHand") :: BasePart?
	local l = char:FindFirstChild("LeftHand") :: BasePart?
	if r and l and r:IsA("BasePart") and l:IsA("BasePart") then
		local look = char:FindFirstChild("HumanoidRootPart") :: BasePart?
		local fwd = if look then look.CFrame.LookVector else Vector3.zero
		return (r.Position + l.Position) / 2 + fwd * 0.4
	end
	return Common.castPoint(char, spellId)
end

-- ===== charge =====

function VoidBeam.charge(data, windUp: number)
	local char: Model = data.caster
	local p0 = between(char, data.spell)
	if not p0 then
		return nil
	end
	local lod = Kit.budget.lod(p0, Kit.isMine(char))
	local knot = Void.knot(p0, 0.2, { lod = lod })
	Kit.starFlash(p0, COLD, 1.4, 2, { pop = false, streak = false })
	Common.sound("BeamCharge", p0)
	local done = false
	local glinted = false
	Kit.every(function(_dt, t)
		if done then
			return false
		end
		if not char.Parent or t > windUp + 2 then
			return false
		end
		local k = math.clamp(t / math.max(windUp, 0.05), 0, 1)
		local r = 0.12 + 0.38 * (1 - (1 - k) ^ 2)
		local p = between(char, data.spell)
		if p then
			knot:set(p, r * 2 * (1 + math.sin(t * 21) * 0.05))
		end
		if not glinted and k >= 0.75 and p then
			glinted = true
			Kit.starFlash(p, COLD, 2.6, 2, { pop = false })
		end
		return true
	end)
	return {
		stop = function(cancelled: boolean)
			done = true
			knot:stop(cancelled)
		end,
	}
end

-- ===== the beam =====

function VoidBeam.cast(data)
	local _el, spell = Common.element(data.spell)
	local char: Model = data.caster
	local dir: Vector3 = data.dir
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	local function startPos(): Vector3
		return Common.castPoint(char, data.spell) or root.Position
	end
	local budget = Kit.budget.new(root.Position, Kit.isMine(char, nil))
	local lod = budget.lod
	local startPart = Common.part({ Size = Vector3.one * 0.2, Transparency = 1, CFrame = CFrame.new(startPos()) })
	local endPart = Common.part({ Size = Vector3.one * 0.2, Transparency = 1, CFrame = CFrame.new(startPos()) })
	local body = Common.part({ Size = Vector3.new(1.4, 1.4, 2), Transparency = 1, CFrame = CFrame.new(startPos()) })
	local a0 = Instance.new("Attachment")
	a0.Parent = startPart
	local a1 = Instance.new("Attachment")
	a1.Parent = endPart
	-- the two cold threads ride the edges of the core (offset across the beam)
	local e0u, e1u, e0d, e1d =
		Instance.new("Attachment"), Instance.new("Attachment"), Instance.new("Attachment"), Instance.new("Attachment")
	e0u.Parent, e0d.Parent = startPart, startPart
	e1u.Parent, e1d.Parent = endPart, endPart
	local endAtt = Instance.new("Attachment")
	endAtt.Parent = endPart
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { char, Common.Folder }

	local beams: { Beam } = {}
	local widths: { number } = {}
	local emitters: { ParticleEmitter } = {}
	local rings: { { part: BasePart, t0: number, size: Vector3 } } = {}
	local firing = false
	local rift: any = nil
	local riftAt: Vector3? = nil
	local nextRing = 0
	local light: PointLight? = nil
	local t0 = os.clock()
	local conn

	local function beam(
		at0: Attachment,
		at1: Attachment,
		width: number,
		color: ColorSequence,
		alpha: NumberSequence,
		emission: number
	)
		local b = Instance.new("Beam")
		b.Attachment0 = at0
		b.Attachment1 = at1
		b.FaceCamera = true
		b.LightEmission = emission
		b.LightInfluence = 0
		b.Segments = 1
		b.Width0 = width * 0.6
		b.Width1 = width
		b.Color = color
		b.Transparency = alpha
		b.Parent = startPart
		table.insert(beams, b)
		table.insert(widths, width)
		return b
	end
	local function add(e: ParticleEmitter)
		table.insert(emitters, e)
		return e
	end

	local function startFiring(s: Vector3)
		firing = true
		Kit.starFlash(s, COLD, 6, 2)
		Mesh.play("RingThin", {
			cf = Mesh.up(s, dir),
			scale = Vector3.new(0.6, 3, 0.6),
			grow = Vector3.new(2.6, 0.2, 2.6),
			time = 0.16,
			hold = 0,
			color = COLD,
			alpha = { 0, 1 },
		})
		Mesh.play("RingBand", {
			cf = Mesh.up(s + dir * 0.5, dir),
			scale = Vector3.new(0.8, 1.5, 0.8),
			grow = Vector3.new(2.2, 0.3, 2.2),
			vel = dir * 20,
			time = 0.22,
			hold = 0,
			color = Void.DEEP,
			material = Enum.Material.SmoothPlastic,
			alpha = { 0.2, 1 },
		})
		-- layers: a faint violet glow, the navy-black core (unlit: it is darkness), two thin cold threads
		beam(a0, a1, 4.2, Common.seq(Void.LILAC, Void.VIOLET), Common.nseq({ { 0, 0.45 }, { 1, 0.75 } }), 1) -- was 0.72/0.9: hard to see
		beam(
			a0,
			a1,
			1.5,
			Common.seq(Color3.fromRGB(8, 8, 14), Void.DEEP),
			Common.nseq({ { 0, 0.05 }, { 0.85, 0.15 }, { 1, 0.6 } }),
			0
		)
		beam(e0u, e1u, 0.12, Common.seq(Color3.new(1, 1, 1), COLD), Common.nseq({ { 0, 0 }, { 1, 0.5 } }), 1)
		beam(e0d, e1d, 0.12, Common.seq(Color3.new(1, 1, 1), COLD), Common.nseq({ { 0, 0 }, { 1, 0.5 } }), 1)
		-- navy smoke shed off the beam and drifting; cold specks streaming back toward the hands
		add(Common.emitter(
			body,
			Void.smoke({
				Color = Common.seq(Void.MID, Void.EDGE),
				Shape = Enum.ParticleEmitterShape.Box,
				Size = Common.nseq({ { 0, 1 }, { 1, 3 } }),
				Transparency = Common.nseq({ { 0, 1 }, { 0.2, 0.55 }, { 1, 1 } }),
				Speed = NumberRange.new(0.5, 2),
				SpreadAngle = Vector2.new(180, 180),
				Acceleration = Vector3.new(0, 1.5, 0),
				Lifetime = NumberRange.new(0.8, 1.2),
				Rate = 26 * math.max(lod, 0.4),
				ZOffset = -1,
			})
		))
		if lod > 0.3 then
			add(Common.emitter(body, {
				Texture = Common.Tex.Square,
				Shape = Enum.ParticleEmitterShape.Box,
				Orientation = Enum.ParticleOrientation.VelocityParallel,
				Squash = Common.nseq({ { 0, 3 }, { 1, 2 } }),
				Color = Common.seq(COLD),
				LightEmission = 1,
				Size = Common.nseq({ { 0, 0.08 }, { 1, 0 } }),
				EmissionDirection = Enum.NormalId.Back,
				Speed = NumberRange.new(30, 45),
				SpreadAngle = Vector2.new(3, 3),
				Lifetime = NumberRange.new(0.2, 0.35),
				Rate = 40,
			}))
		end
		-- darkness boiling off the spot it hits, cold streaks spraying
		add(Common.emitter(
			endAtt,
			Void.smoke({
				Color = Common.seq(Void.DEEP, Void.MID),
				Size = Common.nseq({ { 0, 1.5 }, { 1, 4 } }),
				Transparency = Common.nseq({ { 0, 0.25 }, { 0.6, 0.5 }, { 1, 1 } }),
				Speed = NumberRange.new(5, 10),
				SpreadAngle = Vector2.new(70, 70),
				EmissionDirection = Enum.NormalId.Front,
				Drag = 3,
				Lifetime = NumberRange.new(0.5, 0.8),
				Rate = 22 * math.max(lod, 0.5),
			})
		))
		add(Common.emitter(endAtt, {
			Texture = Common.Tex.Square,
			Orientation = Enum.ParticleOrientation.VelocityParallel,
			Squash = Common.nseq({ { 0, 2.8 }, { 1, 1.6 } }),
			Color = Common.seq(Color3.new(1, 1, 1), COLD),
			LightEmission = 1,
			Size = Common.nseq({ { 0, 0.18 }, { 1, 0 } }),
			Speed = NumberRange.new(20, 40),
			SpreadAngle = Vector2.new(75, 75),
			EmissionDirection = Enum.NormalId.Front,
			Drag = 6,
			Lifetime = NumberRange.new(0.15, 0.3),
			Rate = 40 * lod,
		}))
		if budget:take("lights", 1) > 0 then
			light = Common.light(endPart, Void.VIOLET, 14, 1)
		end
		Common.sound("BeamFire", root)
	end

	local function spawnRing(s: Vector3)
		local p =
			Mesh.clone("RingBand", { Color = Void.DEEP, Material = Enum.Material.SmoothPlastic, Transparency = 0.25 })
		if not p then
			return
		end
		local tpl = p.Size
		local sc = 1.1 / (tpl.X / 2)
		local size = Vector3.new(tpl.X * sc, tpl.Y * 1.2, tpl.Z * sc)
		p.Size = size
		p.CFrame = Mesh.up(s, dir)
		local rim = Mesh.clone("RingThin", { Color = COLD, Material = Enum.Material.Neon, Transparency = 0.3 })
		if rim then
			local rs = rim.Size
			local k = 1.2 / (rs.X / 2)
			rim.Size = Vector3.new(rs.X * k, rs.Y * 2, rs.Z * k)
			rim.Name = "Rim"
			rim.Parent = p
		end
		table.insert(rings, { part = p, t0 = os.clock(), size = size })
	end

	conn = RunService.RenderStepped:Connect(function(dt)
		local t = os.clock() - t0
		local hum = char:FindFirstChildOfClass("Humanoid")
		local stopped = char.Parent == nil
			or not hum
			or hum.Health <= 0
			or char:GetAttribute("Ragdolled")
			or Common.cancelledSince(char, t0)
		local s = startPos()
		if not firing and t >= spell.WindUp and not stopped then
			startFiring(s)
		end
		local e = s
		local len = 0
		if firing then
			local hit = workspace:Spherecast(s, spell.Radius * 0.5, dir * spell.Range, params)
			e = if hit then hit.Position else s + dir * spell.Range
			local n = if hit then hit.Normal else -dir
			len = math.max((e - s).Magnitude, 0.5)
			local cf = CFrame.lookAt(s, e)
			startPart.CFrame = cf
			endPart.CFrame = CFrame.lookAt(e, e + n)
			-- the threads: across the beam (perpendicular to it and to the camera view, so they show as edges)
			local cam = workspace.CurrentCamera
			local view = if cam then (s - cam.CFrame.Position) else Vector3.yAxis
			local across = (e - s).Unit:Cross(view)
			across = if across.Magnitude > 1e-3 then across.Unit else cf.UpVector
			e0u.WorldPosition, e0d.WorldPosition = s + across * 0.35, s - across * 0.35
			e1u.WorldPosition, e1d.WorldPosition = e + across * 0.6, e - across * 0.6
			body.Size = Vector3.new(1.4, 1.4, len * 0.9)
			body.CFrame = cf * CFrame.new(0, 0, -len * 0.5)
			local hum2 = 1 + math.sin(t * 27) * 0.06
			for i, b in ipairs(beams) do
				b.Width0, b.Width1 = widths[i] * 0.6 * hum2, widths[i] * hum2
			end
			-- the tunnel of dark rings racing along it
			nextRing -= dt
			if nextRing <= 0 and lod > 0.3 then
				nextRing = RING_EVERY / math.max(lod, 0.5)
				spawnRing(s)
			end
			-- the rift where it lands: opens on first contact, follows the end
			if hit then
				if not rift or (riftAt and (e - riftAt).Magnitude > 3) then
					if rift then
						rift:stop()
					else
						Kit.starFlash(e, COLD, 4, 2, { pop = false })
					end
					rift = Void.rift(e, hit.Normal, 3.2, { life = spell.WindUp + spell.BeamTime - t + 0.3, spin = 2.2 })
					riftAt = e
				end
				local hitModel = hit.Instance:FindFirstAncestorOfClass("Model")
				if hitModel and hitModel:FindFirstChildOfClass("Humanoid") then
					Void.overlay(hitModel)
				end
			end
			if light then
				light.Brightness = (if hit then 1.2 else 0.6) * (0.85 + math.random() * 0.3)
			end
		end
		for i = #rings, 1, -1 do
			local r = rings[i]
			local age = os.clock() - r.t0
			local d = age * RING_SPEED
			if d >= len or not firing then
				Kit.fade(r.part, 0.1, { thin = "Y" })
				local rim = r.part:FindFirstChild("Rim")
				if rim then
					Kit.fade(rim, 0.1, { thin = "Y" })
				end
				table.remove(rings, i)
			else
				local k = d / math.max(len, 1)
				local at = s + (e - s).Unit * d
				r.part.Size = r.size * Vector3.new(1 + k * 0.6, 1, 1 + k * 0.6)
				r.part.CFrame = Mesh.up(at, (e - s).Unit)
				local rim = r.part:FindFirstChild("Rim") :: BasePart?
				if rim then
					rim.CFrame = r.part.CFrame
				end
			end
		end
		if t >= spell.WindUp + spell.BeamTime or stopped then
			conn:Disconnect()
			for _, em in ipairs(emitters) do
				em.Enabled = false
			end
			for _, r in ipairs(rings) do
				Kit.fade(r.part, 0.12, { thin = "Y" })
			end
			-- it thins out from the hands: threads first, then the core
			local fadeStart = os.clock()
			Kit.every(function()
				local k = math.clamp((os.clock() - fadeStart) / 0.25, 0, 1)
				for i, b in ipairs(beams) do
					local kk = if widths[i] < 0.5 then math.min(1, k * 2) else k
					b.Width0 = widths[i] * 0.6 * (1 - kk)
					b.Width1 = widths[i] * (1 - kk * 0.7)
				end
				if k >= 1 then
					for _, b in ipairs(beams) do
						b:Destroy()
					end
					return false
				end
				return true
			end)
			if rift then
				rift:stop()
			end
			if firing and riftAt then
				Void.stain(riftAt, Vector3.yAxis, 4, 2.4)
			end
			if firing then
				Common.burst(
					startPart,
					Kit.budget.count(4, lod),
					Void.smoke({
						Color = Common.seq(Void.MID, Void.EDGE),
						Size = Common.nseq({ { 0, 1 }, { 1, 3 } }),
						Transparency = Common.nseq({ { 0, 0.4 }, { 1, 1 } }),
						Speed = NumberRange.new(1, 3),
						SpreadAngle = Vector2.new(180, 180),
						Lifetime = NumberRange.new(0.7, 1),
					})
				)
			end
			if light then
				Common.tween(light, 0.3, { Brightness = 0 })
			end
			for _, p in ipairs({ startPart, endPart, body }) do
				Common.cleanup(p, 2)
			end
		end
	end)
	Common.shake(0.12, spell.WindUp + spell.BeamTime, root.Position, 25)
end

return VoidBeam
