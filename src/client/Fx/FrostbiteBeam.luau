-- Frostbite Beam look (Epic wave 3, Frost + Shadow + Beam = a Beam made of Frostbite, Wizard Combo Spells §6; Slow +
-- Blind). Server: Forms/Beam.luau with option Ramp (Forms/FrostbiteMist.luau: each tick the beam holds the SAME body
-- bites harder; SpellStep "bite" carries how many ticks it has held). Colours: Config Elements.Frostbite; family
-- pieces in Fx/FrostbiteKit.luau. Its own shape (W-038): a stream of cold darkness pouring along a pale ice core.
--
-- In plain words, phase by phase:
--   charge   (pose "FrostbiteBeam": both palms cupped together at the mouth, head bowed into them, as the Rare; then
--            both arms thrust straight out together) cold darkness gathers between the palms, frost drawn in.
--   fire     a thin white core, a pale ice rim, a wide soft cold-blue glow (visible on the dark floor); dark navy
--            mist streams along it from the palms (see-through, so the target stays visible), frost glints falling
--            out of it; where it lands, frost and dark mist spray off and the ground frosts over.
--   the ramp the longer it holds one body, the deeper the bite: every bite (server level) crusts more frost needles on
--            the body, and the beam's core and glow grow brighter and wider and its frost thicker; when it loses the
--            body the beam drops back to its first look.
--   end      the beam thins out, a puff of dark breath at the palms.
--   hit      dark mist and ice streaks off the body; it flashes cold indigo (once a second at most).
--
-- Interface: charge (Fx/Charge.luau OWN), cast (Fx/Beam.luau Own), bite (SpellStep), hit (BodyHit).

local Common = require(script.Parent.Common)
local BeamRig = require(script.Parent.BeamRig)
local Frost = require(script.Parent.Frost)
local Kit = require(script.Parent.Kit)
local FK = require(script.Parent.FrostbiteKit)

local FrostbiteBeam = {}

-- the beam's current bite level per caster (from the server's "bite" steps), and when it was set
local levels: { [Instance]: { level: number, at: number } } = setmetatable({}, { __mode = "k" }) :: any

local function between(char: Model, spellId: string): Vector3?
	local rh = char:FindFirstChild("RightHand") :: BasePart?
	local lh = char:FindFirstChild("LeftHand") :: BasePart?
	if rh and lh and rh:IsA("BasePart") and lh:IsA("BasePart") then
		return rh.Position:Lerp(lh.Position, 0.5)
	end
	return Common.castPoint(char, spellId)
end

function FrostbiteBeam.charge(data, windUp: number)
	return FK.charge(data, windUp, {
		size = 1.1,
		where = function()
			return between(data.caster, data.spell)
		end,
	})
end

function FrostbiteBeam.cast(data)
	local el, spell = Common.element(data.spell)
	local caster: Model = data.caster
	local root = caster:FindFirstChild("HumanoidRootPart")
	if root then
		Common.sound("BeamCharge", root)
	end
	levels[caster] = nil
	local mine = Kit.isMine(caster)
	local maxLevel = math.max(((spell.MaxDamage or 7) - (spell.Damage or 3)) / math.max(spell.Ramp or 1, 0.1), 1)
	local beams = {}
	local startPart, endPart, endAtt, streamAtt
	local emitters: { ParticleEmitter } = {}
	local nextFrost = 0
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
			-- a thin white core, the pale ice rim, a wide soft cold-blue glow (readable on the dark floor)
			for _, w in ipairs({
				{ 0.18, FK.WHITE, 0, 1, nil },
				{ 0.6, el.Secondary, 0.35, 1, nil },
				{ 3, el.Primary, 0.78, 0.8, Common.Tex.Glow },
			}) do
				local b = Instance.new("Beam")
				b.Attachment0 = a0
				b.Attachment1 = a1
				b.FaceCamera = true
				b.LightEmission = w[4]
				b.LightInfluence = 0
				b.Segments = 1
				b.Width0, b.Width1 = w[1] * 0.7, w[1]
				b.Color = Common.seq(w[2])
				b.Transparency = NumberSequence.new(w[3])
				if w[5] then
					b.Texture = w[5]
					b.TextureMode = Enum.TextureMode.Stretch
				end
				b.Parent = startPart
				table.insert(beams, { beam = b, width = w[1], alpha = w[3] })
			end
			-- dark navy mist streaming along the core from the palms (thin: the target stays visible), glints in it
			streamAtt = Instance.new("Attachment")
			streamAtt.Parent = startPart
			local lod = math.max(budget.lod, 0.4)
			table.insert(
				emitters,
				Common.emitter(
					streamAtt,
					FK.mist(el, {
						Rate = 40 * lod,
						EmissionDirection = Enum.NormalId.Front,
						SpreadAngle = Vector2.new(5, 5),
						Speed = NumberRange.new(40, 52),
						Size = Common.nseq({ { 0, 0.8 }, { 1, 2.6 } }),
						Transparency = Common.nseq({ { 0, 0.3 }, { 0.7, 0.4 }, { 1, 1 } }),
						RotSpeed = NumberRange.new(-60, 60),
						Lifetime = NumberRange.new(0.3, 0.45),
					})
				)
			)
			table.insert(
				emitters,
				Common.emitter(
					streamAtt,
					FK.rim(el, {
						Rate = 22 * lod,
						EmissionDirection = Enum.NormalId.Front,
						SpreadAngle = Vector2.new(3, 3),
						Speed = NumberRange.new(44, 56),
						Size = Common.nseq({ { 0, 0.5 }, { 1, 1.4 } }),
						Lifetime = NumberRange.new(0.3, 0.45),
					})
				)
			)
			table.insert(
				emitters,
				Common.emitter(
					streamAtt,
					FK.glints(el, {
						Rate = 30 * lod,
						EmissionDirection = Enum.NormalId.Front,
						SpreadAngle = Vector2.new(6, 6),
						Speed = NumberRange.new(30, 46),
						Acceleration = Vector3.new(0, -8, 0),
						Lifetime = NumberRange.new(0.3, 0.5),
					})
				)
			)
			-- where it lands: frost and dark mist spraying off the surface, pale streaks
			table.insert(
				emitters,
				Common.emitter(
					endAtt,
					FK.mist(el, {
						Rate = 12,
						EmissionDirection = Enum.NormalId.Front,
						SpreadAngle = Vector2.new(70, 70),
						Speed = NumberRange.new(4, 9),
						Acceleration = Vector3.new(0, -2, 0),
						Size = Common.nseq({ { 0, 1.2 }, { 1, 3 } }),
						Lifetime = NumberRange.new(0.4, 0.6),
					})
				)
			)
			table.insert(
				emitters,
				Common.emitter(endAtt, {
					Texture = Common.Tex.Square,
					Orientation = Enum.ParticleOrientation.VelocityParallel,
					Squash = Common.nseq({ { 0, 2.6 }, { 1, 1.4 } }),
					Color = Common.seq(FK.WHITE, el.Secondary),
					LightEmission = 1,
					Size = Common.nseq({ { 0, 0.12 }, { 1, 0.04 } }),
					Rate = 30,
					Speed = NumberRange.new(14, 28),
					SpreadAngle = Vector2.new(75, 75),
					EmissionDirection = Enum.NormalId.Front,
					Acceleration = Vector3.new(0, -25, 0),
					Drag = 3,
					Lifetime = NumberRange.new(0.2, 0.35),
				})
			)
			budget:take("emitters", #emitters)
			FK.star(s, el, 5)
			Kit.flipBurst(
				s,
				"SmokeRoll",
				3,
				FK.mist(el, {
					Speed = NumberRange.new(6, 12),
					Drag = 6,
					Size = Common.nseq({ { 0, 1 }, { 1, 2.8 } }),
					Lifetime = NumberRange.new(0.35, 0.5),
				}),
				{ budget = Kit.budget.new(s, mine) }
			)
			Kit.floorLight(
				s:Lerp(e, 0.3),
				el.Light,
				14,
				1.5,
				data.beamTime or spell.BeamTime or 1.8,
				{ budget = budget }
			)
			if hit then
				Kit.groundMark("frost", e, n, 4, { el = el, coolDark = true })
			end
			Common.sound("BeamFire", s)
			Common.sound("CloudCast", s)
		end,
		step = function(dt, t, s, e, n, hit)
			startPart.CFrame = CFrame.lookAt(s, e)
			endPart.CFrame = CFrame.lookAt(e, e + n)
			-- the deeper the bite on the held body, the brighter and wider the beam (drops back when it loses it)
			local lv = levels[caster]
			local level = if lv and os.clock() - lv.at < 0.5 then lv.level else 0
			local k = math.clamp(level / maxLevel, 0, 1)
			local flick = 0.9 + math.random() * 0.2
			for i, b in ipairs(beams) do
				local grow = if i == 3 then 1 + 0.6 * k else 1 + 0.35 * k
				b.beam.Width0 = b.width * 0.7 * flick * grow
				b.beam.Width1 = b.width * flick * grow
				if i == 3 then
					b.beam.Transparency = NumberSequence.new(b.alpha - 0.18 * k)
				end
			end
			-- the stream only flows as far as the beam reaches
			local len = (e - s).Magnitude
			local reach = if len > 1 then math.clamp(len / 50, 0.1, 1) else 0.1
			for i = 1, 3 do
				local em = emitters[i]
				if em then
					em.Lifetime = NumberRange.new(reach * 0.8, reach * 1)
				end
			end
			-- frost spreading where it lands (more of it the deeper the bite)
			nextFrost -= dt
			if hit and nextFrost <= 0 then
				nextFrost = 0.22 - 0.1 * k
				Frost.frostSheet(e, n, 3 + 2 * k, 1.6, el)
				if k > 0.3 and budget.lod >= 0.5 then
					FK.streaks(e, 4, { el = el, dir = n, spread = 60, speed = { 12, 24 }, lod = budget.lod })
				end
			end
			if t < 0.05 then
				Common.shake(0.2, 0.1, s, 30)
			end
		end,
		stop = function(s, _e, _n, fired)
			levels[caster] = nil
			if not fired then
				return
			end
			for _, em in ipairs(emitters) do
				em.Enabled = false
			end
			for _, b in ipairs(beams) do
				Kit.fade(b.beam, 0.2)
			end
			Common.cleanup(startPart, 1.5)
			Common.cleanup(endPart, 1.5)
			Kit.flipBurst(
				s,
				"SmokeRoll",
				2,
				FK.mist(el, {
					Speed = NumberRange.new(1, 3),
					Acceleration = Vector3.new(0, -1, 0),
					Size = Common.nseq({ { 0, 0.8 }, { 1, 2.4 } }),
					Lifetime = NumberRange.new(0.5, 0.7),
				})
			)
		end,
	})
end

-- SpellStep "bite" (Forms/FrostbiteMist.beamHit): the held body's frost grows; the beam remembers the level
function FrostbiteBeam.bite(data)
	local hits = data.hits or {}
	local h = hits[1]
	if h and typeof(data.caster) == "Instance" then
		levels[data.caster] = { level = h.level or 1, at = os.clock() }
	end
	FK.bite(data)
end

-- BodyHit: the held body (every tick)
function FrostbiteBeam.hit(point: Vector3, el, data)
	FK.hit(point, el, data, 0.85)
end

return FrostbiteBeam
