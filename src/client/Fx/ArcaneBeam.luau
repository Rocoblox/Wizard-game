-- Arcane Beam look (Arcane + Beam, Source "BothHands", pose "Beam"; Phase C 2026-12-10). Fighter reel section 4
-- (the light pillar: white core, blue edges) laid on its side and held: a lance of arcane light out of both palms.
--
-- Charge (Fx/Charge.luau OWN -> ArcaneBeam.charge): a white-hot heart forms between the palms, three thin rings
--   (white, cyan, gold) close in on it, streak sparks pulled in, a star glint just before it fires.
-- Fire: a 3-frame star at the hands and a thin ring snapping out. The beam: a needle-thin white Neon rod inside a
--   cyan glow and a faint blue haze, a flowing streak texture running along it and thin white strands twisting
--   round it; thin rings ride out along the beam one after another (the pulse of the spell); two thin rings spin
--   at the palms like a sight. Where it lands: a small star re-flashing every few frames, electric splashes,
--   streak sparks spraying off the surface, pressure rings on it, navy smoke boiling off, a gouge burnt into the
--   floor, one small light, and any body it touches flashing cyan.
-- End: it thins to a line and snaps off (look rule 3), a last star at the hands, a navy puff.
-- Each computer measures the beam itself (it stops at the first thing in its way, like Forms/Beam.luau).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Arcane = require(script.Parent.Arcane)
local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Targets = require(ReplicatedStorage:WaitForChild("Shared").Modules.Targets)

local ArcaneBeam = {}

local WHITE = Arcane.WHITE

-- ===== charge =====

local function betweenHands(char: Model, spellId: string): Vector3?
	local rh = char:FindFirstChild("RightHand") :: BasePart?
	local lh = char:FindFirstChild("LeftHand") :: BasePart?
	if rh and lh and rh:IsA("BasePart") and lh:IsA("BasePart") then
		return (rh.Position + lh.Position) / 2
	end
	return Common.castPoint(char, spellId)
end

function ArcaneBeam.charge(data, windUp: number)
	return Arcane.palmCharge(data, windUp, {
		size = 0.5,
		rings = 3,
		cage = 2,
		point = function(char: Model, _r: number)
			return betweenHands(char, data.spell)
		end,
	})
end

-- ===== the beam =====

local function newBeam(
	a0: Attachment,
	a1: Attachment,
	parent: Instance,
	width: number,
	color: ColorSequence,
	alpha: number
)
	local b = Instance.new("Beam")
	b.Attachment0 = a0
	b.Attachment1 = a1
	b.Width0, b.Width1 = width, width
	b.FaceCamera = true
	b.LightEmission = 1
	b.LightInfluence = 0
	b.Brightness = 2
	b.Segments = 1
	b.Color = color
	b.Transparency = NumberSequence.new(alpha)
	b.Parent = parent
	return b
end

function ArcaneBeam.cast(data)
	local el, spell = Common.element(data.spell)
	local char: Model = data.caster
	local dir: Vector3 = data.dir
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	local budget = Kit.budget.new(root.Position, Kit.isMine(char))
	local lod = budget.lod
	local function startPos(): Vector3
		return Common.castPoint(char, data.spell) or root.Position
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { char, Common.Folder }
	local t0 = os.clock()
	Common.sound("BeamCharge", root)

	local firing = false
	local ended = false
	local startPart, endPart, endAtt
	local beams: { { b: Beam, w: number } } = {}
	local rod: MeshPart?, rodRim: MeshPart?, helix: MeshPart?
	local sights: { { part: MeshPart, tpl: Vector3 } } = {}
	local endEmitters: { ParticleEmitter } = {}
	local light: PointLight? = nil
	local nextRing, nextStar, nextSplash, nextOverlay, nextPressure = 0, 0, 0, 0, 0
	local gouged = false
	local lastEnd: Vector3 = startPos()

	local function fire(s: Vector3)
		firing = true
		startPart = Common.part({ Size = Vector3.one * 0.2, Transparency = 1, CFrame = CFrame.new(s) })
		endPart = Common.part({ Size = Vector3.one * 0.2, Transparency = 1, CFrame = CFrame.new(s) })
		local a0 = Instance.new("Attachment")
		a0.Parent = startPart
		local a1 = Instance.new("Attachment")
		a1.Parent = endPart
		endAtt = Instance.new("Attachment")
		endAtt.Parent = endPart
		table.insert(
			beams,
			{ b = newBeam(a0, a1, startPart, 1.5, Common.seq(el.Secondary, el.Primary), 0.35), w = 1.5 }
		)
		table.insert(beams, { b = newBeam(a0, a1, startPart, 3.4, ColorSequence.new(el.Primary), 0.8), w = 3.4 })
		local glow = newBeam(a0, a1, startPart, 2.2, Common.seq(WHITE, el.Secondary), 0.35)
		glow.Texture = Common.Tex.GlowSoft or Common.Tex.Glow
		glow.TextureMode = Enum.TextureMode.Stretch
		table.insert(beams, { b = glow, w = 2.2 })
		local flow = newBeam(a0, a1, startPart, 1.8, Common.seq(WHITE, el.Secondary), 0.4)
		flow.Texture = Common.Tex.SlashGradient or Common.Tex.Swoosh
		flow.TextureMode = Enum.TextureMode.Wrap
		flow.TextureLength = 6
		flow.TextureSpeed = 5
		table.insert(beams, { b = flow, w = 1.8 })
		rod = Arcane.neon("BeamCore", WHITE, 0)
		rodRim = Arcane.neon("BeamCore", el.Secondary, 0.5)
		if lod >= 0.5 then
			helix = Arcane.neon("HelixStrands", WHITE, 0.35)
		end
		for i = 1, 2 do -- the sight at the palms: two thin rings spinning across the beam
			local p = Arcane.neon("RingThin", if i == 1 then WHITE else el.Secondary, if i == 1 then 0.1 else 0.3)
			if p then
				table.insert(sights, { part = p, tpl = p.Size })
			end
		end
		if budget:take("emitters", 3) >= 3 then
			table.insert(
				endEmitters,
				Common.emitter(endAtt, { -- streak sparks spraying off the surface
					Texture = Common.Tex.Square,
					Orientation = Enum.ParticleOrientation.VelocityParallel,
					Squash = Common.nseq({ { 0, 2.8 }, { 1, 1.8 } }),
					Rate = 80 * lod,
					Color = Common.seq(el.Core, el.Secondary, el.Primary),
					LightEmission = 1,
					Brightness = 2,
					Size = Common.nseq({ { 0, 0.18 }, { 1, 0 } }),
					Speed = NumberRange.new(20, 45),
					Acceleration = Vector3.new(0, -45, 0),
					Drag = 4,
					Lifetime = NumberRange.new(0.15, 0.35),
					SpreadAngle = Vector2.new(70, 70),
					EmissionDirection = Enum.NormalId.Front,
				})
			)
			table.insert(
				endEmitters,
				Common.emitter(endAtt, { -- the hot glow at the end
					Texture = Common.Tex.GlowSoft or Common.Tex.Glow,
					Rate = 26,
					Color = Common.seq(el.Secondary, el.Primary),
					Size = NumberSequence.new(5),
					Transparency = Common.nseq({ { 0, 0.4 }, { 1, 1 } }),
					Lifetime = NumberRange.new(0.1, 0.14),
					LockedToPart = true,
				})
			)
			table.insert(
				endEmitters,
				Common.emitter(
					endAtt,
					Arcane.smoke(el.Dark, { -- navy smoke boiling off
						Rate = if lod > 0.3 then 12 else 0,
						Size = Common.nseq({ { 0, 1.5 }, { 1, 4.5 } }),
						Transparency = Common.nseq({ { 0, 0.45 }, { 1, 1 } }),
						Speed = NumberRange.new(3, 6),
						Acceleration = Vector3.new(0, 3, 0),
						Lifetime = NumberRange.new(0.6, 0.9),
						SpreadAngle = Vector2.new(50, 50),
						EmissionDirection = Enum.NormalId.Front,
					})
				)
			)
		end
		if budget:take("lights", 1) > 0 then
			light = Common.light(endPart, el.Light, 12, 2.2)
		end
		Kit.starFlash(s, el.Secondary, 7, 3)
		Arcane.ring(Mesh.up(s, dir), 0.6, 3.5, 0.18, WHITE, { thick = 2 })
		Kit.sparks(s, 16, {
			el = el,
			color = el.Secondary,
			dir = dir,
			spread = 25,
			speed = { 40, 80 },
			life = { 0.1, 0.2 },
			budget = budget,
		})
		Common.sound("BeamFire", root)
	end

	local function finish(s: Vector3)
		ended = true
		for _, e in ipairs(endEmitters) do
			e.Enabled = false
		end
		if light then
			Common.tween(light, 0.2, { Brightness = 0 })
		end
		if firing then
			Kit.starFlash(s, el.Secondary, 3, 2, { pop = false })
			Kit.flipBurst(
				s,
				"SmokeRoll",
				3,
				Arcane.smoke(el.Dark, {
					Size = Common.nseq({ { 0, 1 }, { 1, 3 } }),
					Speed = NumberRange.new(1, 3),
					Transparency = Common.nseq({ { 0, 0.4 }, { 1, 1 } }),
					Lifetime = NumberRange.new(0.6, 0.8),
				}),
				{ budget = budget }
			)
			-- thin to a line and snap off
			local widths = {}
			for i, e in ipairs(beams) do
				widths[i] = e.w
			end
			local rods = { rod, rodRim, helix }
			local rodW = {}
			for i, m in ipairs(rods) do
				if m then
					rodW[i] = m.Size
				end
			end
			Kit.every(function(_dt, t)
				local k = math.clamp(t / 0.14, 0, 1)
				local thin = (1 - k) ^ 2
				for i, e in ipairs(beams) do
					e.b.Width0 = widths[i] * thin * 0.8
					e.b.Width1 = widths[i] * thin
				end
				for i, m in ipairs(rods) do
					if m and rodW[i] then
						m.Size =
							Vector3.new(rodW[i].X * math.max(thin, 0.02), rodW[i].Y, rodW[i].Z * math.max(thin, 0.02))
					end
				end
				if k >= 1 then
					for _, m in ipairs(rods) do
						if m then
							m:Destroy()
						end
					end
					return false
				end
				return true
			end)
			for _, sg in ipairs(sights) do
				sg.part:Destroy()
			end
			Common.cleanup(startPart, 0.5)
			Common.cleanup(endPart, 1.2)
		end
	end

	Kit.every(function(dt, t)
		if ended then
			return false
		end
		local hum = char:FindFirstChildOfClass("Humanoid")
		local stopped = char.Parent == nil
			or not hum
			or hum.Health <= 0
			or char:GetAttribute("Ragdolled")
			or Common.cancelledSince(char, t0) -- hit while charging (W-037)
		local s = startPos()
		if not firing and t >= spell.WindUp and not stopped then
			fire(s)
		end
		if t >= spell.WindUp + spell.BeamTime or stopped then
			finish(if firing then s else lastEnd)
			return false
		end
		if not firing then
			return true
		end
		local hit = workspace:Spherecast(s, spell.Radius * 0.5, dir * spell.Range, params)
		local e = if hit then hit.Position else s + dir * spell.Range
		local n = if hit then hit.Normal else -dir
		lastEnd = e
		local len = (e - s).Magnitude
		local pulse = 1 + math.sin(t * 40) * 0.1
		startPart.CFrame = CFrame.lookAt(s, e)
		endPart.CFrame = CFrame.lookAt(e, e + n)
		for _, entry in ipairs(beams) do
			entry.b.Width0, entry.b.Width1 = entry.w * 0.8 * pulse, entry.w * pulse
		end
		local along = Mesh.along((s + e) / 2, dir)
		if rod then
			rod.Size = Vector3.new(0.3 * pulse, len, 0.3 * pulse)
			rod.CFrame = along
		end
		if rodRim then
			rodRim.Size = Vector3.new(0.65 * pulse, len, 0.65 * pulse)
			rodRim.CFrame = along
		end
		if helix then
			helix.Size = Vector3.new(1.3, len, 1.3)
			helix.CFrame = along * CFrame.Angles(0, t * 12, 0)
		end
		for i, sg in ipairs(sights) do
			local rad = (if i == 1 then 1.1 else 1.5) + math.sin(t * 20 + i) * 0.05
			local sc = rad / (sg.tpl.X / 2)
			sg.part.Size = Vector3.new(sg.tpl.X * sc, sg.tpl.Y * 2, sg.tpl.Z * sc)
			sg.part.CFrame = Mesh.up(s + dir * (0.4 + i * 0.25), dir, t * (if i == 1 then 5 else -7))
		end
		-- rings riding out along the beam, one after another
		nextRing -= dt
		if nextRing <= 0 and lod >= 0.5 then
			nextRing = 0.1
			local ring = Arcane.neon("RingThin", WHITE, 0.1)
			if ring then
				local tpl = ring.Size
				local speed = 90
				Kit.every(function(_dt2, u)
					local d = u * speed
					local s2 = startPos()
					local hit2 = (lastEnd - s2).Magnitude
					if d >= hit2 or ended or not ring.Parent then
						ring:Destroy()
						return false
					end
					local k = d / math.max(hit2, 1)
					local rad = 0.9 + 0.4 * k
					local sc = rad / (tpl.X / 2)
					ring.Size = Vector3.new(tpl.X * sc, tpl.Y * 2.5 * (1 - k * 0.7), tpl.Z * sc)
					ring.CFrame = Mesh.up(s2 + dir * d, dir, 0)
					ring.Transparency = 0.1 + 0.6 * k
					return true
				end)
			end
		end
		-- the end: a star re-flashing, electric splashes, pressure rings, a gouge burnt into the floor
		nextStar -= dt
		if nextStar <= 0 then
			nextStar = 0.09
			Kit.starFlash(e + n * 0.3, el.Secondary, 3 + math.random() * 1.5, 2, { pop = false, streak = false })
		end
		nextSplash -= dt
		if nextSplash <= 0 and hit and lod >= 0.5 then
			nextSplash = 0.16
			Kit.flipBurst(endAtt, "ElectricSplash", 1, {
				Color = Common.seq(WHITE, el.Secondary),
				Size = Common.nseq({ { 0, 3.5 }, { 1, 5 } }),
				Lifetime = NumberRange.new(0.1, 0.12),
				Speed = NumberRange.new(0),
				Brightness = 3,
			}, { lod = lod })
		end
		nextPressure -= dt
		if nextPressure <= 0 and hit then
			nextPressure = 0.12
			Arcane.ring(Mesh.up(e + n * 0.1, n), 0.4, 2.8, 0.2, el.Secondary, { thick = 1.5, alpha = 0.1 })
		end
		if hit and not gouged and hit.Normal.Y > 0.6 then
			gouged = true
			Kit.groundMark(
				"gouge",
				e,
				hit.Normal,
				4.5,
				{ el = el, dir = dir, coolTime = spell.BeamTime, budget = budget }
			)
		end
		nextOverlay -= dt
		if hit and nextOverlay <= 0 then
			local victim = Targets.fromPart(hit.Instance)
			if victim and victim ~= char then
				nextOverlay = 0.3
				Kit.hitOverlay(victim, el.Secondary, 0.35)
			end
		end
		if light then
			light.Brightness = 1.8 + math.sin(t * 30) * 0.4
		end
		return true
	end)
	Common.shake(0.12, spell.WindUp + spell.BeamTime, root.Position, 25)
end

return ArcaneBeam
