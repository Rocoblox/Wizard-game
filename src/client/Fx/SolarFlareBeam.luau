-- Solar Flare Beam look (Epic wave 2, Beam + Fire + Light: "straight beam held ~1.5 s, made of Solar Flare"; Burn,
-- Blind). Server: Forms/Beam.luau with option Chain (rays of sun-fire leap off the held body to the bodies near it,
-- Forms/Chain.luau; SpellStep step "jump"). Brief: Docs/VfxReference/EPIC_WAVES_BRIEF.md. Solar Flare's palette and
-- pieces (Fx/SolarKit.luau), its own shape: a column of focused sunlight poured from a small sun held between the
-- palms, gold fire roaring along it, a burning sun-spot where it lands.
--
-- In plain words, phase by phase:
--   charge   (pose "SolarFlareBeam": both palms cupped together in front of the chest, then thrust out) a sun forms
--            between the palms, its corona spinning, prominence loops circling, streaks of light drawn in.
--   fire     frame one: a short capped star at the palms and the full-length beam at once: a white-gold core, a gold
--            rim and a wide soft orange halo (readable on the dark floor); the small sun stays at the palms, spinning;
--            gold fire tongues stream along the beam; slow sun rays turn round its mouth. Where it lands: a burning
--            sun-spot (a flickering star, fire licking up, sparks, a scorch dragged over the ground); a held body
--            burns gold and flashes sun orange (once a second).
--   jump     (the new behaviour, every Chain.Every s) a ray of sun-fire leaps from the held body to the nearest other
--            body (and on, Chain.Jumps times), which bursts into gold fire.
--   stop     the beam thins out, the sun at the palms gutters into sparks, a puff of dark smoke.
-- Built on BeamRig (Fx/Beam.luau Own). Interface: SolarFlareBeam.charge (Charge.luau OWN), cast (Beam.luau Own),
-- jump (SpellStep), hit (BodyHit).

local Common = require(script.Parent.Common)
local BeamRig = require(script.Parent.BeamRig)
local FR = require(script.Parent.FireReactions)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local SK = require(script.Parent.SolarKit)

local SolarFlareBeam = {}

local function bodyOf(inst: Instance?): Model?
	local m = inst and inst:FindFirstAncestorOfClass("Model")
	if m and m:FindFirstChildOfClass("Humanoid") then
		return m
	end
	return nil
end

local function between(char: Model, spellId: string): Vector3?
	local r = FR.palm(char, spellId, 0.15)
	local l = FR.leftPalm(char, 0.15)
	if r and l then
		return (r + l) / 2
	end
	return r
end

local function torsoOf(victim: Model?): BasePart?
	if not victim then
		return nil
	end
	return (victim:FindFirstChild("UpperTorso") or victim:FindFirstChild("HumanoidRootPart")) :: BasePart?
end

-- Charge.luau OWN: the sun between the palms
function SolarFlareBeam.charge(data, windUp: number)
	local char: Model = data.caster
	return SK.charge(data, windUp, {
		point = function()
			return between(char, data.spell)
		end,
		r0 = 0.15,
		r1 = 0.6,
	})
end

function SolarFlareBeam.cast(data)
	local el = Common.element(data.spell)
	local root = (data.caster :: Model):FindFirstChild("HumanoidRootPart")
	if root then
		Common.sound("BeamCharge", root)
	end
	local mine = Kit.isMine(data.caster)
	local beams = {}
	local startPart, endPart, endAtt, flowAtt, endLight
	local emitters: { ParticleEmitter } = {}
	local sun
	local rays
	local nextBurn = 0
	local lastBurn: Vector3? = nil
	local budget

	BeamRig.run(data, {
		start = function(s, e, n, hit)
			budget = Kit.budget.new(e, mine)
			startPart = Common.part({ Size = Vector3.one * 0.2, Transparency = 1, CFrame = CFrame.lookAt(s, e) })
			endPart = Common.part({ Size = Vector3.one * 0.2, Transparency = 1, CFrame = CFrame.new(e) })
			local a0 = Instance.new("Attachment")
			a0.Parent = startPart
			local a1 = Instance.new("Attachment")
			a1.Parent = endPart
			endAtt = Instance.new("Attachment")
			endAtt.Parent = endPart
			-- the white-gold core, the gold rim, the orange body, the wide soft halo
			for _, w in ipairs({
				{ 0.35, el.Core, 0, 1, nil },
				{ 0.95, el.Secondary, 0.4, 1, nil },
				{ 1.8, el.Primary, 0.6, 0.8, nil },
				{ 4, el.Primary, 0.84, 0.7, Common.Tex.Glow },
			}) do
				local b = Instance.new("Beam")
				b.Attachment0 = a0
				b.Attachment1 = a1
				b.FaceCamera = true
				b.LightEmission = w[4]
				b.LightInfluence = 0
				b.Segments = 1
				b.Width0, b.Width1 = w[1] * 0.8, w[1]
				b.Color = Common.seq(w[2])
				b.Transparency = NumberSequence.new(w[3])
				if w[5] then
					b.Texture = w[5]
					b.TextureMode = Enum.TextureMode.Stretch
				end
				b.Parent = startPart
				table.insert(beams, { beam = b, width = w[1] })
			end
			-- the small sun staying at the palms, and slow sun rays turning round the beam's mouth
			sun = SK.sun(s, 0.6, el, { loops = 2, flame = 40 })
			rays = Mesh.clone("LightRays", {
				Material = Enum.Material.Neon,
				Color = el.Secondary,
				Transparency = 0.55,
			})
			if rays then
				rays.Size *= 0.9
				rays.Parent = startPart
			end
			-- gold fire tongues streaming along the beam
			flowAtt = Instance.new("Attachment")
			flowAtt.Parent = startPart
			table.insert(
				emitters,
				Common.emitter(
					flowAtt,
					FR.flame({
						Color = Common.seq(el.Secondary, el.Primary),
						Rate = 60 * math.max(budget.lod, 0.4),
						EmissionDirection = Enum.NormalId.Front,
						SpreadAngle = Vector2.new(3, 3),
						Speed = NumberRange.new(45, 60),
						Orientation = Enum.ParticleOrientation.VelocityParallel,
						Squash = Common.nseq({ { 0, 1.5 }, { 1, 2.5 } }),
						RotSpeed = NumberRange.new(0),
						Rotation = NumberRange.new(-5, 5),
						Size = Common.nseq({ { 0, 1 }, { 0.5, 1.4 }, { 1, 0.5 } }),
						Transparency = Common.nseq({ { 0, 0.15 }, { 0.6, 0.35 }, { 1, 1 } }),
						Lifetime = NumberRange.new(0.25, 0.4),
						LightEmission = 0.5,
					})
				)
			)
			endLight = if budget.lod > 0.3 then Common.light(endPart, el.Light, 10, 1.2) else nil
			-- the burning sun-spot where it lands: a flickering star, fire licking up, sparks
			table.insert(
				emitters,
				Common.emitter(endAtt, {
					Texture = Common.Tex.StarFlash4 or Common.Tex.Starburst,
					Rate = 22,
					Color = Common.seq(el.Core, el.Secondary),
					LightEmission = 1,
					Size = Common.nseq({ { 0, 2.4 }, { 1, 1.1 } }),
					Rotation = NumberRange.new(-20, 20),
					Lifetime = NumberRange.new(0.04, 0.06),
				})
			)
			table.insert(
				emitters,
				Common.emitter(
					endAtt,
					FR.flame({
						Color = Common.seq(el.Secondary, el.Primary),
						Rate = 30,
						EmissionDirection = Enum.NormalId.Front,
						SpreadAngle = Vector2.new(50, 50),
						Speed = NumberRange.new(4, 9),
						Acceleration = Vector3.new(0, 8, 0),
						Size = Common.nseq({ { 0, 1.2 }, { 1, 2.6 } }),
						Transparency = Common.nseq({ { 0, 0.1 }, { 0.6, 0.35 }, { 1, 1 } }),
						Lifetime = NumberRange.new(0.3, 0.45),
						LightEmission = 0.5,
					})
				)
			)
			table.insert(
				emitters,
				Common.emitter(
					endAtt,
					FR.streaks(Common.seq(el.Core, el.Secondary, el.Primary), {
						Rate = 40,
						Speed = NumberRange.new(14, 28),
						SpreadAngle = Vector2.new(75, 75),
						EmissionDirection = Enum.NormalId.Front,
						Acceleration = Vector3.new(0, -40, 0),
						Drag = 3,
						Lifetime = NumberRange.new(0.2, 0.4),
					})
				)
			)
			budget:take("emitters", #emitters)
			SK.flash(s, el, 4, 2)
			Kit.floorLight(s, el.Light, 10, 1.5, 0.4, { budget = budget })
			task.delay(0.035, function()
				Kit.flipBurst(e + n * 0.5, "FireBurstHD", 3, {
					Color = ColorSequence.new(SK.HOT, el.Primary),
					Size = Common.nseq({ { 0, 2.5 }, { 1, 4.5 } }),
					Speed = NumberRange.new(4, 10),
					Lifetime = NumberRange.new(0.3, 0.45),
					LightEmission = 0.5,
				}, { budget = budget })
			end)
			if hit then
				Kit.sparks(e, 16, { el = el, dir = n, spread = 70, speed = { 20, 45 }, gravity = 55, budget = budget })
			end
			Common.sound("BeamFire", s)
			Common.sound("FlameCast", s)
		end,
		step = function(dt, t, s, e, n, hit)
			startPart.CFrame = CFrame.lookAt(s, e)
			endPart.CFrame = CFrame.lookAt(e, e + n)
			local flick = 0.85 + math.random() * 0.3
			for _, b in ipairs(beams) do
				b.beam.Width0 = b.width * 0.8 * flick
				b.beam.Width1 = b.width * flick
			end
			if sun then
				sun:place(s, 0.6)
			end
			if rays then
				rays.CFrame = CFrame.lookAt(s, e) * CFrame.Angles(math.pi / 2, t * 2, 0)
			end
			if endLight then
				endLight.Brightness = (if hit then 1.3 else 0.7) * flick
			end
			local victim = hit and bodyOf(hit.Instance)
			if victim then
				FR.overlay(victim, el.Primary)
			elseif hit then -- a scorch dragged over the ground
				nextBurn -= dt
				if nextBurn <= 0 and (not lastBurn or (e - lastBurn).Magnitude > 1.5) then
					nextBurn = 0.15
					lastBurn = e
					Kit.groundMark("magma", e, n, 2.5 + math.random(), { el = el, coolTime = 1.6 })
				end
			end
			if t < 0.05 then
				Common.shake(0.2, 0.1, s, 30)
			end
		end,
		stop = function(s, _e, _n, fired)
			if sun then
				sun:off()
				sun = nil
			end
			if rays then
				Kit.fade(rays, 0.15)
				rays = nil
			end
			if not fired then
				return
			end
			for _, em in ipairs(emitters) do
				em.Enabled = false
			end
			local list = {}
			for _, b in ipairs(beams) do
				table.insert(list, b.beam)
			end
			Kit.fade(list, 0.18)
			if endLight then
				Common.tween(endLight, 0.3, { Brightness = 0 })
			end
			Common.cleanup(startPart, 1.5)
			Common.cleanup(endPart, 1.5)
			Kit.sparks(s, 10, { el = el, speed = { 8, 18 }, gravity = 40, life = { 0.15, 0.3 } })
			local _, puff = Common.anchor(CFrame.new(s), 1.5)
			Common.burst(
				puff,
				3,
				FR.smoke(el.Dark, {
					Speed = NumberRange.new(1, 3),
					Acceleration = Vector3.new(0, 4, 0),
					Size = Common.nseq({ { 0, 0.6 }, { 1, 2 } }),
					Transparency = Common.nseq({ { 0, 0.4 }, { 1, 1 } }),
					Lifetime = NumberRange.new(0.5, 0.7),
				})
			)
		end,
	})
end

-- SpellStep "jump" (Forms/Chain.luau via the Beam's Chain option): a ray of sun-fire leaps from the held body to the
-- next one
function SolarFlareBeam.jump(data)
	local el = Common.element(data.spell)
	local from: Vector3 = data.from
	local to: Vector3 = data.to
	if not from or not to then
		return
	end
	local ft = torsoOf(data.fromBody)
	local tt = torsoOf(data.victim)
	local a = if ft then ft.Position else from
	local b = if tt then tt.Position else to
	SK.ray(a, b, el, { width = 0.4, life = 0.22 })
	SK.flash(a, el, 2.4, 2, { pop = false, streak = false })
	if data.outcome == "hit" then
		SK.body(data.victim, b, el)
	end
	Common.sound("FlameCast", b)
end

-- BodyHit: the beam's own tick (the held body) and the jumps
function SolarFlareBeam.hit(point: Vector3, el, data)
	SK.body(data and data.victim, point, el)
end

return SolarFlareBeam
