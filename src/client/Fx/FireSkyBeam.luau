-- Pillar of Flame look (Epic batch 2, Fire + Sky Beam = Beam + Fire + Rain; Source "RightHand", pose "SkyBeam").
-- "Call down a pillar of fire from the sky and steer it. The ground it touches keeps burning." Server: Forms/SkyBeam
-- with the option Crater (a burning patch every few studs along its path). Effect: Burn. Shape word: PILLAR.
-- The halo, beam and steering are Heaven's Ray's (Fx/LightSkyBeam.luau) in fire colours (a ring of fire opening in
-- the sky, an orange column, dimmer than the holy one so it reads as fire); on top: real flames roaring up the
-- bottom of the column, and every few
-- studs it leaves a scorched patch of low fire that burns as long as the server's Crater.

local Common = require(script.Parent.Common)
local FireEpic = require(script.Parent.FireEpic)
local FR = require(script.Parent.FireReactions)
local Flame = require(script.Parent.Flame)
local Kit = require(script.Parent.Kit)
local LightSkyBeam = require(script.Parent.LightSkyBeam)

local FireSkyBeam = {}
FireSkyBeam.OwnSteps = true

local function key(data): string
	return tostring(data.caster) .. ":" .. tostring(data.seq)
end
local last: { [string]: Vector3 } = {}
local footFx: { [string]: { holder: BasePart, fx: { ParticleEmitter } } } = {}

-- real flames roaring up the bottom of the column, following it as it is steered
local function footFire(data, at: Vector3, el)
	local f = footFx[key(data)]
	if not f then
		local holder = Common.part({ Size = Vector3.new(3, 0.5, 3), Transparency = 1, CFrame = CFrame.new(at) })
		f = {
			holder = holder,
			fx = {
				Common.emitter(
					holder,
					Flame.fire({
						Shape = Enum.ParticleEmitterShape.Box,
						Color = Flame.HOT,
						Size = Common.nseq({ { 0, 3 }, { 0.5, 5 }, { 1, 3.5 } }),
						Transparency = Common.nseq({ { 0, 0.05 }, { 0.7, 0.3 }, { 1, 1 } }),
						Speed = NumberRange.new(12, 18),
						EmissionDirection = Enum.NormalId.Top,
						SpreadAngle = Vector2.new(8, 8),
						Lifetime = NumberRange.new(0.5, 0.7),
						Rate = 30,
						LightEmission = 0.5,
					})
				),
				Common.emitter(
					holder,
					Flame.fire({
						Shape = Enum.ParticleEmitterShape.Box,
						Color = Flame.OWN,
						Size = Common.nseq({ { 0, 2.5 }, { 1, 4 } }),
						Transparency = Common.nseq({ { 0, 0.15 }, { 0.7, 0.4 }, { 1, 1 } }),
						Speed = NumberRange.new(4, 8),
						EmissionDirection = Enum.NormalId.Top,
						SpreadAngle = Vector2.new(40, 40),
						Lifetime = NumberRange.new(0.4, 0.6),
						Rate = 20,
					})
				),
				Common.emitter(holder, FR.embers(el, { Rate = 12, Speed = NumberRange.new(6, 14) })),
			},
		}
		footFx[key(data)] = f
	end
	local g = FR.ground(at + Vector3.new(0, 2, 0), 10)
	f.holder.CFrame = CFrame.new(g + Vector3.new(0, 0.3, 0))
end

local function endFeet(data)
	local f = footFx[key(data)]
	footFx[key(data)] = nil
	if f then
		for _, e in ipairs(f.fx) do
			e.Enabled = false
		end
		Common.cleanup(f.holder, 1)
	end
end

FireSkyBeam.charge = LightSkyBeam.charge

local patch = FireEpic.patch -- a scorched patch of low fire for the Crater's life

function FireSkyBeam.warn(data)
	local el = Common.element(data.spell)
	-- fire, not holy light: a yellow-orange centre instead of white, and less glow so it reads orange
	LightSkyBeam.warn(data, { coreColor = el.Primary, brightness = 0.6, alpha = 0.35, ringColor = el.Secondary })
	last[key(data)] = nil
end

function FireSkyBeam.move(data)
	LightSkyBeam.move(data)
	local el, spell = Common.element(data.spell)
	local c = spell.Crater
	local p: Vector3? = data.point
	if typeof(p) ~= "Vector3" then
		return
	end
	footFire(data, p, el)
	if not c then
		return
	end
	local prev = last[key(data)]
	if not prev or (Vector3.new(p.X - prev.X, 0, p.Z - prev.Z)).Magnitude >= c.Radius * 1.2 then
		last[key(data)] = p
		patch(p, el, c)
		Kit.flipBurst(
			p + Vector3.new(0, 1, 0),
			"FireBurstHD",
			3,
			FR.burst({
				Color = Common.seq(el.Core, el.Secondary, el.Primary),
				Speed = NumberRange.new(8, 14),
				EmissionDirection = Enum.NormalId.Top,
				SpreadAngle = Vector2.new(30, 30),
				Size = Common.nseq({ { 0, 3 }, { 1, 1 } }),
				Lifetime = NumberRange.new(0.35, 0.5),
			})
		)
	end
end

function FireSkyBeam.stop(data)
	LightSkyBeam.stop(data)
	last[key(data)] = nil
	endFeet(data)
end

function FireSkyBeam.hit(point: Vector3, el, data)
	FR.overlay(data and data.victim, el.Primary:Lerp(el.Secondary, 0.25))
	Kit.starFlash(point, el.Secondary, 3, 2, { pop = false })
end

return FireSkyBeam
