-- Steam Beam look (Epic wave 1, Fire + Frost + Beam: "straight beam held ~1.5 s, made of Steam"; Burn, Blind).
-- Server: Forms/Beam.luau with option Linger (the steam piled up where the beam last struck stays as a burning cloud,
-- Forms/Linger.luau). Epic waves brief (Docs/VfxReference/EPIC_WAVES_BRIEF.md). Steam's palette and recipe
-- (Fx/SteamKit.luau), its own shape: not a cloud or a ball, a roaring jet of superheated steam blasted from between
-- the palms like a burst boiler pipe, widening as it goes and piling up into a cloud where it hits.
--
-- In plain words, phase by phase:
--   charge   (pose "SteamBeam": both palms facing each other in front of the chest, fire in the right, frost in the
--            left) the Rare Steam's charge: a knot of steam swelling between the hands (Fx/Steam.luau).
--   fire     frame one: a star and a hard puff at the hands, the full-length jet at once. The jet is a thin white-hot
--            core inside a warm orange heat line and a wide soft white halo, with dense white vapour roaring along
--            it and widening into a plume, pressure streaks racing in it and scalding droplets falling off it.
--            Where it lands: steam bursting out along the surface every few frames, a heat glow, wet dark marks,
--            and a cloud that visibly piles up the longer it is held; a held body flashes the heat orange (once a
--            second) with steam boiling off it.
--   stop     the jet thins and is gone, a last cough of steam at the hands; the piled-up steam stays where it hit
--            as a low burning bank (the server's Linger), with the white fog for whoever stands in it.
-- Built on BeamRig (Fx/Beam.luau Own). Interface: SteamBeam.charge (Charge.luau OWN), cast (Beam.luau Own), hit
-- (BodyHit).

local Common = require(script.Parent.Common)
local BeamRig = require(script.Parent.BeamRig)
local FR = require(script.Parent.FireReactions)
local Kit = require(script.Parent.Kit)
local Ground = require(script.Parent.Ground)
local Steam = require(script.Parent.Steam)
local SK = require(script.Parent.SteamKit)

local SteamBeam = {}

local WHITE = Color3.new(1, 1, 1)

local function bodyOf(inst: Instance?): Model?
	local m = inst and inst:FindFirstAncestorOfClass("Model")
	if m and m:FindFirstChildOfClass("Humanoid") then
		return m
	end
	return nil
end

-- Charge.luau OWN: the Rare Steam's knot of steam between the palms
function SteamBeam.charge(data, windUp: number)
	return Steam.charge(data, windUp)
end

function SteamBeam.cast(data)
	local el, spell = Common.element(data.spell)
	local root = (data.caster :: Model):FindFirstChild("HumanoidRootPart")
	if root then
		Common.sound("BeamCharge", root)
	end
	local mine = Kit.isMine(data.caster)
	local beams = {}
	local startPart, endPart, jetAtt, endAtt, endLight, pile
	local emitters: { ParticleEmitter } = {}
	local nextBurst, nextMark, nextJet = 0, 0, 0.1
	local lastMark: Vector3? = nil
	local lastHit = false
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
			-- the white-hot core, the warm heat line, the wide soft white halo (visible on the dark floor)
			for _, w in ipairs({
				{ 0.22, WHITE, 0, 1, nil },
				{ 0.8, el.Primary, 0.55, 1, nil },
				{ 3.2, el.Secondary, 0.8, 0.5, Common.Tex.Glow },
			}) do
				local b = Instance.new("Beam")
				b.Attachment0 = a0
				b.Attachment1 = a1
				b.FaceCamera = true
				b.LightEmission = w[4]
				b.LightInfluence = 0
				b.Segments = 1
				b.Width0, b.Width1 = w[1] * 0.7, w[1] * 1.4 -- the jet widens as it goes
				b.Color = Common.seq(w[2])
				b.Transparency = NumberSequence.new(w[3])
				if w[5] then
					b.Texture = w[5]
					b.TextureMode = Enum.TextureMode.Stretch
				end
				b.Parent = startPart
				table.insert(beams, { beam = b, width = w[1] })
			end
			-- the roaring vapour: a plume streaming along the beam from the hands, widening as it goes
			jetAtt = Instance.new("Attachment")
			jetAtt.Parent = startPart
			local len = (e - s).Magnitude
			table.insert(
				emitters,
				Common.emitter(
					jetAtt,
					SK.vapour(el, {
						Rate = 70 * math.max(budget.lod, 0.4),
						EmissionDirection = Enum.NormalId.Front,
						SpreadAngle = Vector2.new(3, 3),
						Speed = NumberRange.new(70, 85),
						Size = Common.nseq({ { 0, 0.6 }, { 0.5, 2.2 }, { 1, 3.6 } }),
						Transparency = Common.nseq({ { 0, 0.8 }, { 0.1, 0.35 }, { 0.8, 0.55 }, { 1, 1 } }),
						RotSpeed = NumberRange.new(-120, 120),
						Lifetime = NumberRange.new(math.clamp(len / 80, 0.1, 0.8)),
					})
				)
			)
			table.insert( -- pressure streaks racing in the jet
				emitters,
				Common.emitter(jetAtt, {
					Texture = Common.Tex.SmokeSim or Common.Tex.Smoke,
					Orientation = Enum.ParticleOrientation.VelocityParallel,
					Squash = NumberSequence.new(3),
					Color = Common.seq(el.Core, el.Secondary),
					LightEmission = 0.3,
					LightInfluence = 0.2,
					Rate = 30 * math.max(budget.lod, 0.4),
					EmissionDirection = Enum.NormalId.Front,
					SpreadAngle = Vector2.new(2, 2),
					Speed = NumberRange.new(100, 120),
					Size = Common.nseq({ { 0, 0.4 }, { 1, 1 } }),
					Transparency = Common.nseq({ { 0, 0.4 }, { 1, 1 } }),
					Lifetime = NumberRange.new(math.clamp(len / 110, 0.08, 0.5)),
				})
			)
			table.insert( -- scalding droplets falling off it
				emitters,
				Common.emitter(
					jetAtt,
					SK.droplets(el, {
						Rate = 35 * budget.lod,
						EmissionDirection = Enum.NormalId.Front,
						SpreadAngle = Vector2.new(6, 6),
						Speed = NumberRange.new(35, 60),
						Acceleration = Vector3.new(0, -40, 0),
					})
				)
			)
			table.insert(emitters, SK.heatGlow(endAtt, el, 4, 14, false))
			-- the cloud piling up where it lands (grows the longer it is held)
			pile = Common.emitter(
				endAtt,
				SK.vapour(el, {
					Rate = 4,
					Speed = NumberRange.new(1, 3),
					SpreadAngle = Vector2.new(180, 180),
					Acceleration = Vector3.new(0, 1.5, 0),
					Size = Common.nseq({ { 0, 2 }, { 1, 5 } }),
					Transparency = Common.nseq({ { 0, 1 }, { 0.2, 0.5 }, { 1, 1 } }),
					Lifetime = NumberRange.new(1.2, 1.6),
				})
			)
			table.insert(emitters, pile)
			budget:take("emitters", #emitters)
			endLight = if budget:take("lights", 1) > 0 then Common.light(endPart, el.Light, 10, 1) else nil
			Kit.starFlash(s, el.Light, 4, 2)
			SK.jet(s, (e - s).Unit, el, 1.2, budget.lod)
			Kit.floorLight(s, el.Light, 9, 1.3, 0.4, { budget = budget })
			if hit then
				Kit.starFlash(e + n * 0.5, el.Light, 3, 2, { pop = false })
			end
			Common.sound("BeamFire", s)
			Common.sound("CloudCast", s)
			Common.sound("FlameCast", s)
		end,
		step = function(dt, t, s, e, n, hit)
			startPart.CFrame = CFrame.lookAt(s, e)
			endPart.CFrame = CFrame.lookAt(e, e + n)
			lastHit = hit ~= nil
			local flick = 0.85 + math.random() * 0.3
			for _, b in ipairs(beams) do
				b.beam.Width0 = b.width * 0.7 * flick
				b.beam.Width1 = b.width * 1.4 * flick
			end
			if endLight then
				endLight.Brightness = (if hit then 1.1 else 0.5) * flick
			end
			pile.Rate = if hit then 4 + t * 10 else 0
			-- steam bursting out along the surface where it lands
			nextBurst -= dt
			if hit and nextBurst <= 0 then
				nextBurst = 0.1
				local _, att = Common.anchor(CFrame.lookAt(e + n * 0.4, e + n * 2), 1.5)
				Common.burst(
					att,
					Kit.budget.count(3, budget.lod),
					SK.vapour(el, {
						EmissionDirection = Enum.NormalId.Front,
						SpreadAngle = Vector2.new(80, 80),
						Speed = NumberRange.new(10, 18),
						Drag = 3,
						Size = Common.nseq({ { 0, 1.2 }, { 1, 3.8 } }),
						Lifetime = NumberRange.new(0.4, 0.6),
					})
				)
			end
			nextJet -= dt
			if nextJet <= 0 then -- a hiss off the jet near the hands
				nextJet = 0.2 + math.random() * 0.1
				local d = (e - s).Unit
				SK.jet(s + d * 2, (SK.randomUnit() + d).Unit, el, 0.5, budget.lod)
			end
			-- a held body flashes the heat orange (once a second: FR.overlay)
			local victim = hit and bodyOf(hit.Instance)
			if victim then
				FR.overlay(victim, el.Primary)
			elseif hit then
				nextMark -= dt
				if nextMark <= 0 and (not lastMark or (e - lastMark).Magnitude > 2) then
					nextMark = 0.2
					lastMark = e
					Ground.scorch(e, n, 2.5 + math.random(), 3, 0.55) -- wet, dark
				end
			end
			if t < 0.05 then
				Common.shake(0.15, 0.1, s, 30)
			end
		end,
		stop = function(s, e, _n, fired)
			if not fired then
				return
			end
			for _, em in ipairs(emitters) do
				em.Enabled = false
			end
			for _, b in ipairs(beams) do
				Kit.fade(b.beam, 0.15)
			end
			if endLight then
				Common.tween(endLight, 0.3, { Brightness = 0 })
			end
			Common.cleanup(startPart, 2)
			Common.cleanup(endPart, 2)
			-- a last cough of steam at the hands
			Kit.flipBurst(
				s,
				"SmokeRoll",
				3,
				SK.vapour(el, {
					Speed = NumberRange.new(2, 5),
					Acceleration = Vector3.new(0, 4, 0),
					Size = Common.nseq({ { 0, 1 }, { 1, 2.6 } }),
					Lifetime = NumberRange.new(0.5, 0.7),
				}),
				{ budget = budget }
			)
			-- the piled-up steam stays where it hit (the server's Linger)
			local l = spell.Linger
			if l and lastHit then
				local ground = FR.ground(e, 10)
				SK.bank(el, ground, { radius = l.Radius, height = l.Height, duration = l.Duration, budget = budget })
			end
		end,
	})
end

-- BodyHit: the held body is drawn by cast; this adds steam boiling off it
function SteamBeam.hit(point: Vector3, el, data)
	SK.hit(point, el, data)
end

return SteamBeam
