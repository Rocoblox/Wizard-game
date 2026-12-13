-- Sunray look (Light + Beam, Source "BothHands", pose "Beam"; Phase E 2026-12-10, look rules in
-- Docs/VfxReference/VFX_OVERHAUL_PLAN.md section 1). No wand: sunlight gathered between both palms and focused
-- into a broad shaft, like sunlight through a lens. Soft and warm with dust glittering inside it, NOT a laser
-- (that is Lightning + Light) and not the arcane lance (Arcane Beam).
--
-- In plain words, phase by phase:
--   charge   a small sun forms between the palms: white-hot core, gold skin, a turning corona of needle rays
--            (Blender "StarCorona"), streaks of light pulled in, a growing warm light, a glint before it fires
--            (Radiance.charge, called by Fx/Charge.luau).
--   fire     a sun-flare at the hands (star, ray disc, lens streak), a halo ring snapping out.
--   shaft    for BeamTime: a thin white-hot core line inside a gold beam inside a wide, soft, faint shaft of
--            sunlight (a soft glow stretched along it, brightest near the hands); warm light rippling along it;
--            dust motes glittering and drifting slowly INSIDE the shaft (the signature); a slowly turning ray disc
--            and a spoked halo (Blender "HaloRing") at the palms like a lens. Where it lands, the light is focused
--            into a white-hot burning spot: a re-flashing small star, a gold glow, sparks spitting off, thin warm
--            smoke curling up, the ground scorched with a sun etching burnt in; one modest light; any body in it
--            flashes gold.
--   end      it thins to a line and is gone, a last star at the hands; the dust it lit keeps hanging and drifting
--            along where it was for a second.
-- Each computer measures the beam itself (it stops at the first thing in its way, like Forms/Beam.luau).
-- Drawn from BeamCast (Fx/Beam.luau Own).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Common = require(script.Parent.Common)
local Ground = require(script.Parent.Ground)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Radiance = require(script.Parent.Radiance)
local Targets = require(ReplicatedStorage:WaitForChild("Shared").Modules.Targets)

local Sunray = {}

local WHITE = Radiance.WHITE

local function betweenHands(char: Model, spellId: string): Vector3?
	local rh = char:FindFirstChild("RightHand") :: BasePart?
	local lh = char:FindFirstChild("LeftHand") :: BasePart?
	if rh and lh and rh:IsA("BasePart") and lh:IsA("BasePart") then
		return (rh.Position + lh.Position) / 2
	end
	return Common.castPoint(char, spellId)
end

function Sunray.charge(data, windUp: number)
	return Radiance.charge(data, windUp, {
		size = 0.45,
		point = function(char: Model)
			return betweenHands(char, data.spell)
		end,
	})
end

local function newBeam(a0: Attachment, a1: Attachment, parent: Instance, width: number, color: ColorSequence, alpha)
	local b = Instance.new("Beam")
	b.Attachment0 = a0
	b.Attachment1 = a1
	b.Width0, b.Width1 = width, width
	b.FaceCamera = true
	b.LightEmission = 1
	b.LightInfluence = 0
	b.Brightness = 1.6
	b.Segments = 1
	b.Color = color
	b.Transparency = if typeof(alpha) == "number" then NumberSequence.new(alpha) else alpha
	b.Parent = parent
	return b
end

function Sunray.cast(data)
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

	local firing, ended = false, false
	local startPart, endPart, endAtt, dustBox
	local beams: { { b: Beam, w: number } } = {}
	local endEmitters: { ParticleEmitter } = {}
	local dust: ParticleEmitter? = nil
	local lens: MeshPart?, lensTpl: Vector3 = nil, Vector3.one
	local rays: MeshPart?, raysTpl: Vector3 = nil, Vector3.one
	local light: PointLight? = nil
	local nextStar, nextOverlay, nextSpit = 0, 0, 0
	local marked = false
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
		-- core line, gold beam, the wide soft shaft (glow stretched along it, brightest at the hands), a ripple
		table.insert(beams, { b = newBeam(a0, a1, startPart, 0.3, ColorSequence.new(WHITE), 0), w = 0.3 })
		table.insert(beams, { b = newBeam(a0, a1, startPart, 1.3, Common.seq(el.Secondary, el.Primary), 0.3), w = 1.3 })
		local shaft = newBeam(
			a0,
			a1,
			startPart,
			5,
			Common.seq(el.Secondary, el.Primary),
			Common.nseq({ { 0, 0.55 }, { 0.6, 0.75 }, { 1, 0.85 } })
		)
		shaft.Texture = Common.Tex.GlowSoft or Common.Tex.Glow
		shaft.TextureMode = Enum.TextureMode.Stretch
		table.insert(beams, { b = shaft, w = 5 })
		local haze =
			newBeam(a0, a1, startPart, 8, ColorSequence.new(el.Light), Common.nseq({ { 0, 0.82 }, { 1, 0.93 } }))
		haze.Texture = Common.Tex.GlowSoft or Common.Tex.Glow
		haze.TextureMode = Enum.TextureMode.Stretch
		table.insert(beams, { b = haze, w = 8 })
		local ripple = newBeam(a0, a1, startPart, 2.2, Common.seq(WHITE, el.Secondary), 0.7)
		ripple.Texture = Common.Tex.SlashGradient or Common.Tex.Swoosh
		ripple.TextureMode = Enum.TextureMode.Wrap
		ripple.TextureLength = 9
		ripple.TextureSpeed = 2.5
		table.insert(beams, { b = ripple, w = 2.2 })
		-- the dust glittering inside the shaft: an invisible box along the beam, emitting through its volume
		dustBox = Common.part({ Size = Vector3.new(2.6, 2.6, 2), Transparency = 1, CFrame = CFrame.new(s) })
		if budget:take("emitters", 1) > 0 then
			dust = Common.emitter(dustBox, {
				Texture = Common.Tex.Specs,
				Color = Common.seq(el.Core, el.Secondary),
				LightEmission = 1,
				LightInfluence = 0,
				Brightness = 1.5,
				Size = Common.nseq({ { 0, 0 }, { 0.15, 0.1 }, { 0.8, 0.07 }, { 1, 0 } }),
				Shape = Enum.ParticleEmitterShape.Box,
				ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
				Speed = NumberRange.new(0.2, 0.8),
				SpreadAngle = Vector2.new(180, 180),
				Acceleration = Vector3.new(0, 0.5, 0),
				Drag = 1,
				Lifetime = NumberRange.new(0.8, 1.5),
				Rate = 60 * lod,
			})
		end
		-- the lens at the palms: a spoked halo across the beam and a slowly turning ray disc
		lens = Radiance.neon("HaloRing", el.Secondary, 0.25)
		if lens then
			lensTpl = lens.Size
		end
		rays = Radiance.neon("LightRays", el.Secondary, 0.35)
		if rays then
			raysTpl = rays.Size
		end
		if budget:take("emitters", 2) >= 2 then
			table.insert(
				endEmitters,
				Common.emitter(endAtt, { -- the white-hot focused spot
					Texture = Common.Tex.GlowSoft or Common.Tex.Glow,
					Rate = 30,
					Color = Common.seq(WHITE, el.Secondary),
					LightEmission = 1,
					Size = NumberSequence.new(4),
					Transparency = Common.nseq({ { 0, 0.3 }, { 1, 1 } }),
					Lifetime = NumberRange.new(0.08, 0.12),
					LockedToPart = true,
				})
			)
			table.insert(
				endEmitters,
				Common.emitter(
					endAtt,
					Kit.flip("SmokeRoll", { -- thin warm smoke curling up off the burning spot (the dark neighbour)
						Color = Common.seq(el.Dark, Color3.fromRGB(90, 80, 70)),
						LightEmission = 0,
						LightInfluence = 0.4,
						Rate = if lod > 0.3 then 8 else 0,
						Size = Common.nseq({ { 0, 0.6 }, { 1, 2.6 } }),
						Transparency = Common.nseq({ { 0, 0.6 }, { 0.4, 0.55 }, { 1, 1 } }),
						Speed = NumberRange.new(1, 2),
						Acceleration = Vector3.new(0, 4, 0),
						Lifetime = NumberRange.new(0.8, 1.2),
						SpreadAngle = Vector2.new(20, 20),
						EmissionDirection = Enum.NormalId.Front,
						ZOffset = -1,
					})
				)
			)
		end
		if budget:take("lights", 1) > 0 then
			light = Common.light(endPart, el.Light, 10, 1.6)
		end
		Radiance.flare(s, el, 7, { frames = 3 })
		Radiance.halo(Mesh.up(s, dir, 0), 0.4, 3.2, 0.2, el, { color = WHITE, thick = 2 })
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
		if not firing then
			return
		end
		Kit.starFlash(s, el.Secondary, 3.5, 2, { pop = false })
		if dust then
			dust.Enabled = false -- the dust it lit keeps hanging for a second
		end
		local widths = {}
		for i, e in ipairs(beams) do
			widths[i] = e.w
		end
		Kit.every(function(_dt, t)
			local k = math.clamp(t / 0.16, 0, 1)
			local thin = (1 - k) ^ 2
			for i, e in ipairs(beams) do
				e.b.Width0 = widths[i] * thin * 0.9
				e.b.Width1 = widths[i] * thin
			end
			return k < 1
		end)
		for _, m in ipairs({ lens, rays }) do
			if m then
				Kit.fade(m, 0.15, { thin = "Y" })
			end
		end
		Common.cleanup(startPart, 0.5)
		Common.cleanup(endPart, 1.4)
		Common.cleanup(dustBox, 1.8)
	end

	Common.sound("BeamCharge", root)
	Kit.every(function(dt, t)
		if ended then
			return false
		end
		local hum = char:FindFirstChildOfClass("Humanoid")
		local stopped = char.Parent == nil
			or not hum
			or hum.Health <= 0
			or char:GetAttribute("Ragdolled")
			or Common.cancelledSince(char, t0)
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
		local breathe = 1 + math.sin(t * 9) * 0.06 + math.sin(t * 23) * 0.03
		startPart.CFrame = CFrame.lookAt(s, e)
		endPart.CFrame = CFrame.lookAt(e, e + n)
		for _, entry in ipairs(beams) do
			entry.b.Width0, entry.b.Width1 = entry.w * 0.85 * breathe, entry.w * breathe
		end
		if dustBox then
			dustBox.Size = Vector3.new(2.6, 2.6, math.max(len, 0.5))
			dustBox.CFrame = CFrame.lookAt((s + e) / 2, e)
			if dust then
				dust.Rate = math.clamp(len * 1.6, 10, 90) * lod
			end
		end
		if lens then
			local sc = (1.3 + math.sin(t * 12) * 0.06) / (lensTpl.X / 2.44)
			lens.Size = Vector3.new(lensTpl.X * sc, lensTpl.Y * 2, lensTpl.Z * sc)
			lens.CFrame = Mesh.up(s + dir * 0.5, dir, t * 2)
		end
		if rays then
			local sc = 2.4 / (raysTpl.X / 2)
			rays.Size = Vector3.new(raysTpl.X * sc, raysTpl.Y, raysTpl.Z * sc)
			rays.CFrame = Mesh.up(s + dir * 0.2, dir, -t * 0.8)
		end
		-- the focused spot: a re-flashing small star, sparks spitting off, the sun etching burnt in once
		nextStar -= dt
		if nextStar <= 0 then
			nextStar = 0.1
			Kit.starFlash(e + n * 0.3, el.Secondary, 2.6 + math.random(), 2, { pop = false, streak = false })
		end
		nextSpit -= dt
		if nextSpit <= 0 and hit then
			nextSpit = 0.14
			Kit.sparks(e + n * 0.2, 5, {
				el = el,
				dir = n,
				spread = 60,
				speed = { 15, 35 },
				life = { 0.15, 0.3 },
				gravity = 40,
				lod = lod,
			})
		end
		if hit and not marked and hit.Normal.Y > 0.6 and not Targets.fromPart(hit.Instance) then
			marked = true
			Ground.scorch(e, hit.Normal, 3, spell.BeamTime + 2, 0.4)
			Radiance.sunMark(e, hit.Normal, 3.5, el, { life = spell.BeamTime + 0.8 })
		end
		nextOverlay -= dt
		if hit and nextOverlay <= 0 then
			local victim = Targets.fromPart(hit.Instance)
			if victim and victim ~= char then
				nextOverlay = 0.3
				Kit.hitOverlay(victim, el.Primary, 0.35)
			end
		end
		if light then
			light.Brightness = 1.4 + math.sin(t * 17) * 0.25
		end
		return true
	end)
	Common.shake(0.08, spell.WindUp + spell.BeamTime, root.Position, 25)
end

return Sunray
